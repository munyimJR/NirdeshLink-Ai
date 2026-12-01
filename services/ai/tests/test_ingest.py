import asyncio

import httpx
import pytest
from nirdesh.ingest import Disallowed, ManualReview, extract, fetch_source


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
