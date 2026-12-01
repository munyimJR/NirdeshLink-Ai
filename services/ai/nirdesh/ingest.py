import asyncio
import hashlib
import io
import json
import os
from urllib.parse import urlsplit
from urllib.robotparser import RobotFileParser

import httpx
from bs4 import BeautifulSoup, Tag
from pypdf import PdfReader
from pypdf.errors import PyPdfError

from .providers import CompatibleProvider, ProviderUnavailable

AGENT = "NirdeshLinkMonitor/0.1"
MAX_BYTES = 4_000_000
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


async def bounded_fetch(client, url, limit):
    async with client.stream("GET", url, headers={"User-Agent": AGENT}) as response:
        if response.status_code in (401, 403, 429) or response.is_redirect:
            raise Disallowed()
        response.raise_for_status()
        result = bytearray()
        async for part in response.aiter_bytes():
            if len(result) + len(part) > limit:
                raise ManualReview()
            result.extend(part)
        return bytes(result)


async def fetch_source(client, source):
    url = source["url"]
    parts = urlsplit(url)
    if (
        parts.scheme != "https"
        or not (parts.hostname or "").endswith(".gov.bd")
        or parts.username
        or parts.password
        or parts.port
    ):
        raise Disallowed()
    robots_url = f"https://{parts.netloc}/robots.txt"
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
    return extract(await bounded_fetch(client, url, MAX_BYTES), source["kind"])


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
            for start in range(0, len(work["videos"]), 50):
                group = work["videos"][start : start + 50]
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


async def main():
    import sys

    while True:
        try:
            await monitor_once()
        except (httpx.HTTPError, ValueError, OSError, RuntimeError, KeyError) as exc:
            print("Monitor run failed:", type(exc).__name__, flush=True)
            if "--once" in sys.argv:
                raise SystemExit(1) from None
            await asyncio.sleep(300)
            continue
        if "--once" in sys.argv:
            return
        await asyncio.sleep(86400)


if __name__ == "__main__":
    from dotenv import load_dotenv

    load_dotenv()
    asyncio.run(main())
