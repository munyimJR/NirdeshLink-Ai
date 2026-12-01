import asyncio

import httpx
import pytest
from nirdesh import ingest
from nirdesh.ingest import Disallowed, ManualReview, extract, fetch_source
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
