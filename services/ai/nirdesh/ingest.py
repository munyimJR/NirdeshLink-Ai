import asyncio
import hashlib
import io
import json
import os
from urllib.parse import urljoin, urlsplit
from urllib.robotparser import RobotFileParser

import httpx
from bs4 import BeautifulSoup, Tag
from pypdf import PdfReader
from pypdf.errors import PyPdfError

from .providers import CompatibleProvider, ProviderUnavailable

AGENT = "NirdeshLinkMonitor/0.1"
MAX_BYTES = 4_000_000
MAX_REDIRECTS = 3
# After a failed run wait 5 minutes, doubling each time up to 6 hours.
RETRY_FIRST = 300
RETRY_CAP = 21600
# Expected failures of one source or passage: network, parsing or provider.
ITEM_ERRORS = (
    httpx.HTTPError,
    PyPdfError,
    ProviderUnavailable,
    ValueError,
    KeyError,
    IndexError,
    OSError,
    RuntimeError,
)


class ManualReview(Exception):
    pass


class Disallowed(Exception):
    pass


class Redirected(Exception):
    def __init__(self, location):
        super().__init__(location)
        self.location = location


def official(url):
    """Only HTTPS pages on a Bangladesh government domain may be fetched."""
    try:
        parts = urlsplit(url)
        return (
            parts.scheme == "https"
            and (parts.hostname or "").endswith(".gov.bd")
            and not parts.username
            and not parts.password
            and not parts.port
        )
    except ValueError:
        return False


def retry_delay(failures):
    """Seconds to wait after this many failed runs in a row."""
    return min(RETRY_FIRST * 2 ** min(failures - 1, 16), RETRY_CAP)


def extract(data: bytes, kind: str):
    if kind == "pdf":
        reader = PdfReader(io.BytesIO(data))
        if reader.is_encrypted or len(reader.pages) > 100:
            raise ManualReview()
        pages = []
        for i, page in enumerate(reader.pages, 1):
            text = (page.extract_text() or "").strip()
            if not text:
                raise ManualReview()
            pages.append(f"Page {i}\n{text}")
        text = "\n\n".join(pages)
    elif kind == "api":
        text = json.dumps(json.loads(data), ensure_ascii=False, indent=2)
    else:
        soup = BeautifulSoup(data, "html.parser")
        for tag in soup(
            ["script", "style", "nav", "footer", "header", "form", "noscript"]
        ):
            tag.decompose()
        body = soup.find("main") or soup.find("article") or soup.body or soup
        parts = []
        for element in body.find_all(["h1", "h2", "h3", "h4", "p", "li", "table"]):
            if not isinstance(element, Tag) or element.find_parent(
                ["table", "li", "p"]
            ):
                continue
            if element.name == "table":
                rows = [
                    " | ".join(
                        cell.get_text(" ", strip=True)
                        for cell in tr.find_all(["td", "th"])
                    )
                    for tr in element.find_all("tr")
                ]
                parts.append("\n".join(rows))
            else:
                parts.append(element.get_text(" ", strip=True))
        text = "\n\n".join(parts) or body.get_text("\n", strip=True)
    if not 25 <= len(text.strip()) <= 60000:
        raise ManualReview()
    return text.strip()


async def bounded_fetch(client, url, limit, follow=False):
    async with client.stream("GET", url, headers={"User-Agent": AGENT}) as response:
        if response.is_redirect:
            location = response.headers.get("location")
            if follow and location:
                raise Redirected(location)
            raise Disallowed()
        if response.status_code in (401, 403, 429):
            raise Disallowed()
        response.raise_for_status()
        result = bytearray()
        async for part in response.aiter_bytes():
            if len(result) + len(part) > limit:
                raise ManualReview()
            result.extend(part)
        return bytes(result)


async def wait_for_robots(client, url):
    """Honour the host's robots.txt and crawl delay before fetching a page."""
    robots_url = f"https://{urlsplit(url).netloc}/robots.txt"
    rules = RobotFileParser()
    try:
        robots = await bounded_fetch(client, robots_url, 524288)
        rules.parse(robots.decode("utf-8", errors="replace").splitlines())
    except httpx.HTTPStatusError as e:
        if e.response.status_code != 404:
            raise
        rules.parse([])
    if not rules.can_fetch(AGENT, url):
        raise Disallowed()
    delay = max(rules.crawl_delay(AGENT) or 0, rules.crawl_delay("*") or 0, 1)
    if delay > 120:
        raise ManualReview()
    await asyncio.sleep(delay)


async def fetch_source(client, source):
    url = source["url"]
    # Official pages often redirect (http to https, www, a trailing slash).
    # Follow a few hops, but vet each one exactly like the first, so a redirect
    # can neither leave the government domains nor skip a host's robots rules.
    for _ in range(MAX_REDIRECTS + 1):
        if not official(url):
            raise Disallowed()
        await wait_for_robots(client, url)
        try:
            data = await bounded_fetch(client, url, MAX_BYTES, follow=True)
        except Redirected as redirect:
            url = urljoin(url, redirect.location)
            continue
        return extract(data, source["kind"])
    raise Disallowed()


async def check_videos(public, post, key, videos):
    for start in range(0, len(videos), 50):
        group = videos[start : start + 50]
        try:
            # Keep credentials in headers and disable access logging for the worker.
            res = await public.get(
                "https://www.googleapis.com/youtube/v3/videos",
                params={
                    "part": "status",
                    "id": ",".join(v["youtube_id"] for v in group),
                },
                headers={"X-Goog-Api-Key": key},
            )
            res.raise_for_status()
            available = {
                v["id"]
                for v in res.json()["items"]
                if v["status"].get("privacyStatus") in ("public", "unlisted")
                and v["status"].get("uploadStatus") == "processed"
            }
        except ITEM_ERRORS as e:
            # An exhausted quota or an outage must not fail the run: that would
            # crawl every government source again minutes later. Leave the
            # recorded availability as it was and try again on the next run.
            print("Video check failed:", type(e).__name__, flush=True)
            return
        for item in group:
            await post(
                "video",
                {
                    "id": item["id"],
                    "availability": "available"
                    if item["youtube_id"] in available
                    else "unavailable",
                },
            )


async def monitor_once():
    gateway = os.getenv("GATEWAY_URL", "http://127.0.0.1:4100")
    headers = {"Authorization": "Bearer " + os.environ["INTERNAL_KEY"]}
    async with (
        httpx.AsyncClient(base_url=gateway, headers=headers, timeout=60) as api,
        httpx.AsyncClient(timeout=20, follow_redirects=False) as public,
    ):

        async def post(path, payload):
            res = await api.post("/internal/" + path, json=payload)
            res.raise_for_status()

        jobs = await api.get("/internal/jobs")
        jobs.raise_for_status()
        work = jobs.json()["data"]
        for source in work["sources"]:
            outcome = "failed"
            try:
                text = await fetch_source(public, source)
                digest = hashlib.sha256(text.encode()).hexdigest()
                if digest != source.get("last_digest"):
                    bangla = (
                        sum("\u0980" <= c <= "\u09ff" for c in text) > len(text) * 0.15
                    )
                    await post(
                        "snapshot",
                        {
                            "source_id": source["id"],
                            "digest": digest,
                            "body_en": "" if bangla else text,
                            "body_bn": text if bangla else "",
                        },
                    )
                    outcome = "changed"
                else:
                    outcome = "checked"
            except (Disallowed, ManualReview) as e:
                outcome = "blocked" if isinstance(e, Disallowed) else "manual_required"
            except ITEM_ERRORS as e:
                # One unreadable source must not stop the remaining checks.
                print("Source check failed:", type(e).__name__, flush=True)
            await post("check", {"source_id": source["id"], "outcome": outcome})
        provider = CompatibleProvider()
        for chunk in work["chunks"]:
            try:
                vector = (await provider.embed([chunk["body"]]))[0]
                await post(
                    "embedding",
                    {
                        "id": chunk["id"],
                        "model": os.environ["EMBEDDING_MODEL"],
                        "vector": vector,
                    },
                )
            except ITEM_ERRORS as e:
                # Unindexed passages are retried next run. Video checks continue.
                print("Embedding failed:", type(e).__name__, flush=True)
                break
        key = os.getenv("YOUTUBE_API_KEY")
        if key:
            await check_videos(public, post, key, work["videos"])


async def main():
    import sys

    failures = 0
    while True:
        try:
            await monitor_once()
        except (httpx.HTTPError, ValueError, OSError, RuntimeError, KeyError) as exc:
            failures += 1
            print("Monitor run failed:", type(exc).__name__, flush=True)
            if "--once" in sys.argv:
                raise SystemExit(1) from None
            # A run crawls every source, so wait longer after each repeat.
            await asyncio.sleep(retry_delay(failures))
            continue
        failures = 0
        if "--once" in sys.argv:
            return
        await asyncio.sleep(86400)


if __name__ == "__main__":
    from dotenv import load_dotenv

    load_dotenv()
    asyncio.run(main())
