import asyncio

import httpx
import pytest
from nirdesh import ingest
from nirdesh.ingest import (
    Disallowed,
    ManualReview,
    extract,
    fetch_source,
    retry_delay,
)
from pypdf.errors import PyPdfError


def test_extract_keeps_table_and_omits_navigation():
    data = b"<main><h2>Test conditions</h2><table><tr><th>Category</th><th>Condition</th></tr><tr><td>A</td><td>Special case</td></tr></table><nav>Ignore me</nav></main>"
    text = extract(data, "html")
    assert "Category | Condition\nA | Special case" in text
    assert "Ignore me" not in text
    with pytest.raises(ManualReview):
        extract(b"<p>Empty</p>", "html")


def test_respects_robots():
    async def check():
        def transport(req):
            assert req.url.path == "/robots.txt"
            return httpx.Response(200, text="User-agent: *\nDisallow: /")

        async with httpx.AsyncClient(
            transport=httpx.MockTransport(transport)
        ) as client:
            with pytest.raises(Disallowed):
                await fetch_source(
                    client,
                    {"url": "https://epassport.gov.bd/onboarding", "kind": "html"},
                )

    asyncio.run(check())


def test_one_failure_does_not_stop_the_run(monkeypatch):
    posted = []
    jobs = {
        "sources": [{"id": "s1", "url": "https://epassport.gov.bd/a", "kind": "pdf"}],
        "chunks": [{"id": "c1", "body": "text"}],
        "videos": [{"id": "v1", "youtube_id": "TESTvideo01"}],
    }

    def transport(request):
        if request.url.path == "/internal/jobs":
            return httpx.Response(200, json={"data": jobs})
        if request.url.host == "www.googleapis.com":
            return httpx.Response(200, json={"items": []})
        posted.append(request.url.path)
        return httpx.Response(200, json={"data": {}})

    client = httpx.AsyncClient

    def mocked(**options):
        return client(transport=httpx.MockTransport(transport), **options)

    async def broken_pdf(*_):
        raise PyPdfError("damaged file")

    monkeypatch.setattr(ingest.httpx, "AsyncClient", mocked)
    monkeypatch.setattr(ingest, "fetch_source", broken_pdf)
    monkeypatch.setenv("INTERNAL_KEY", "k" * 32)
    monkeypatch.setenv("YOUTUBE_API_KEY", "test")
    # No embedding provider is configured, so indexing fails too.
    monkeypatch.delenv("PROVIDER_BASE_URL", raising=False)
    monkeypatch.delenv("E5_MODEL_DIR", raising=False)
    asyncio.run(ingest.monitor_once())
    assert posted == ["/internal/check", "/internal/video"]


GUIDE = b"<main><h2>Guide</h2><p>Official guidance text for applicants.</p></main>"


def fetch(monkeypatch, pages, seen, url="https://epassport.gov.bd/a"):
    """Fetch a page through a fake network.

    `pages` maps (host, path) to a function returning the response. Every
    request is recorded in `seen`. robots.txt is absent everywhere.
    """

    def transport(request):
        key = (request.url.host, request.url.path)
        seen.append(key)
        if key in pages:
            return pages[key]()
        return httpx.Response(404)

    async def instant(_):
        pass

    async def go():
        async with httpx.AsyncClient(
            transport=httpx.MockTransport(transport)
        ) as client:
            return await fetch_source(client, {"url": url, "kind": "html"})

    monkeypatch.setattr(ingest.asyncio, "sleep", instant)
    return asyncio.run(go())


def test_redirects_inside_the_government_domains_are_followed(monkeypatch):
    seen = []
    pages = {
        ("epassport.gov.bd", "/a"): lambda: httpx.Response(
            301, headers={"location": "https://www.epassport.gov.bd/a/"}
        ),
        ("www.epassport.gov.bd", "/a/"): lambda: httpx.Response(200, content=GUIDE),
    }
    text = fetch(monkeypatch, pages, seen)
    assert "Official guidance text" in text
    # The new host's robots rules are read before its page is fetched.
    assert seen.index(("www.epassport.gov.bd", "/robots.txt")) < seen.index(
        ("www.epassport.gov.bd", "/a/")
    )


@pytest.mark.parametrize(
    "target",
    [
        "https://evil.example/a",
        "//evil.example/a",
        "http://www.epassport.gov.bd/a",
        "https://user@www.epassport.gov.bd/a",
        "https://www.epassport.gov.bd:8443/a",
    ],
)
def test_redirects_leaving_the_government_domains_are_refused(monkeypatch, target):
    seen = []
    pages = {
        ("epassport.gov.bd", "/a"): lambda: httpx.Response(
            302, headers={"location": target}
        )
    }
    with pytest.raises(Disallowed):
        fetch(monkeypatch, pages, seen)
    # Nothing but the original host was ever contacted.
    assert {host for host, _ in seen} == {"epassport.gov.bd"}


def test_a_redirect_loop_gives_up(monkeypatch):
    seen = []
    pages = {
        ("epassport.gov.bd", "/a"): lambda: httpx.Response(
            301, headers={"location": "https://epassport.gov.bd/a"}
        )
    }
    with pytest.raises(Disallowed):
        fetch(monkeypatch, pages, seen)
    # The first request and three redirects, no more.
    assert seen.count(("epassport.gov.bd", "/a")) == ingest.MAX_REDIRECTS + 1


def test_a_video_quota_error_does_not_fail_the_run(monkeypatch):
    posted = []
    jobs = {
        "sources": [{"id": "s1", "url": "https://epassport.gov.bd/a", "kind": "html"}],
        "chunks": [],
        "videos": [{"id": "v1", "youtube_id": "TESTvideo01"}],
    }

    def transport(request):
        if request.url.path == "/internal/jobs":
            return httpx.Response(200, json={"data": jobs})
        if request.url.host == "www.googleapis.com":
            return httpx.Response(403, json={"error": {"message": "quota"}})
        posted.append(request.url.path)
        return httpx.Response(200, json={"data": {}})

    client = httpx.AsyncClient

    def mocked(**options):
        return client(transport=httpx.MockTransport(transport), **options)

    async def fetched(*_):
        return "Official guidance text for applicants."

    monkeypatch.setattr(ingest.httpx, "AsyncClient", mocked)
    monkeypatch.setattr(ingest, "fetch_source", fetched)
    monkeypatch.setenv("INTERNAL_KEY", "k" * 32)
    monkeypatch.setenv("YOUTUBE_API_KEY", "test")
    # Before the fix this raised, so main() re-crawled every source shortly after.
    asyncio.run(ingest.monitor_once())
    assert posted == ["/internal/snapshot", "/internal/check"]


def test_the_wait_after_a_failure_doubles_up_to_a_cap():
    assert [retry_delay(n) for n in (1, 2, 3, 4)] == [300, 600, 1200, 2400]
    assert retry_delay(30) == ingest.RETRY_CAP == 21600
    assert retry_delay(10_000) == ingest.RETRY_CAP


class Stop(Exception):
    pass


def loop_waits(monkeypatch, outcomes, stop_after):
    """Run main() against scripted runs and return the waits between them."""
    waits = []
    script = iter(outcomes)

    async def run_once():
        if next(script) == "fail":
            raise httpx.ConnectError("gateway down")

    async def record(seconds):
        waits.append(seconds)
        if len(waits) == stop_after:
            raise Stop

    monkeypatch.setattr(ingest, "monitor_once", run_once)
    monkeypatch.setattr(ingest.asyncio, "sleep", record)
    with pytest.raises(Stop):
        asyncio.run(ingest.main())
    return waits


def test_repeated_failures_wait_longer_each_time(monkeypatch):
    assert loop_waits(monkeypatch, ["fail"] * 6, 6) == [
        300,
        600,
        1200,
        2400,
        4800,
        9600,
    ]


def test_a_good_run_resets_the_wait_and_sleeps_a_day(monkeypatch):
    waits = loop_waits(monkeypatch, ["fail", "fail", "ok", "fail"], 4)
    assert waits == [300, 600, 86400, 300]
