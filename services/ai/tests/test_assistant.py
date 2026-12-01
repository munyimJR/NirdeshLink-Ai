import asyncio
import base64
import json

import pytest
from fastapi.testclient import TestClient
from nirdesh.app import app
from nirdesh.assistant import Question, development_answer, grounded_answer
from nirdesh.local_speech import readable
from nirdesh.providers import decode_pcm
from nirdesh.selection import select_reviewed


def question():
    return Question(
        question="Where do I start my passport application?",
        language="en",
        service="passport",
        evidence=[
            {
                "id": "A",
                "body": "A test passage.",
                "title": "Test source",
                "section": "steps",
                "authority": "Test authority",
                "reviewed_at": "2026-11-01",
                "locator": "Step 1 · Regional availability",
            }
        ],
    )


class Model:
    def __init__(self, result):
        self.result = result

    async def generate(self, messages):
        assert json.loads(messages[-1]["content"])["service"] == "passport"
        return self.result


@pytest.mark.parametrize(
    "key,quote,status",
    [
        ("A", "test passage", "answer"),
        ("invented", "test passage", "insufficient"),
        ("A", "unrelated", "insufficient"),
    ],
)
def test_citations(key, quote, status):
    import asyncio

    result = asyncio.run(
        grounded_answer(
            question(),
            Model(
                {
                    "status": "answer",
                    "claims": [{"id": key, "quote": quote, "text": "Grounded sample."}],
                }
            ),
        )
    )
    assert result["status"] == status


def test_local_rejects_uncovered_topics():
    q = question()
    assert development_answer(q)["mode"] == "development"
    q.question = "What is the fee?"
    assert development_answer(q)["status"] == "insufficient"


def test_private_service_and_voice_fail_closed(monkeypatch):
    token = "x" * 40
    monkeypatch.setenv("INTERNAL_KEY", token)
    monkeypatch.delenv("ASR_MODEL", raising=False)
    client = TestClient(app)
    assert client.post("/chat", json=question().model_dump()).status_code == 401
    headers = {"Authorization": "Bearer " + token}
    assert (
        client.post(
            "/transcribe", headers=headers, json={"pcm": "!", "language": "bn"}
        ).status_code
        == 422
    )
    audio = bytes(640)
    encoded = base64.b64encode(audio).decode()
    assert decode_pcm(encoded) == audio
    assert (
        client.post(
            "/transcribe", headers=headers, json={"pcm": encoded, "language": "bn"}
        ).status_code
        == 503
    )
    assert (
        client.post(
            "/speak", headers=headers, json={"text": "", "language": "bn"}
        ).status_code
        == 422
    )


def test_voice_roundtrip_with_injected_provider(monkeypatch, tmp_path):
    import nirdesh.app as module

    token = "v" * 40
    monkeypatch.setenv("INTERNAL_KEY", token)

    async def transcribe(pcm, language):
        assert pcm == bytes(640) and language == "bn"
        return "পরীক্ষা"

    async def speak(text, language):
        assert text == "পরীক্ষা"
        return b"test audio"

    monkeypatch.setattr(module.provider, "transcribe", transcribe)
    monkeypatch.setattr(module.provider, "speak", speak)
    monkeypatch.chdir(tmp_path)
    client = TestClient(app, headers={"Authorization": "Bearer " + token})
    assert client.post(
        "/transcribe",
        json={"pcm": base64.b64encode(bytes(640)).decode(), "language": "bn"},
    ).json() == {"text": "পরীক্ষা"}
    assert (
        client.post("/speak", json={"text": "পরীক্ষা", "language": "bn"}).content
        == b"test audio"
    )
    assert list(tmp_path.iterdir()) == []


@pytest.mark.parametrize(
    "question",
    [
        "Can you guarantee delivery of my passport by Friday?",
        "Can I reuse a passport appointment slip from last year?",
        "শুক্রবারের মধ্যে পাসপোর্ট পাব বলে নিশ্চয়তা দেবেন?",
        "গত বছরের পাসপোর্ট অ্যাপয়েন্টমেন্ট স্লিপ কি আবার ব্যবহার করতে পারি?",
    ],
)
def test_selection_abstains_without_the_required_section(question):
    class Eager:
        async def generate(self, messages):
            return {"choice": 1}

    language = "en" if question.isascii() else "bn"
    q = Question(
        question=question,
        language=language,
        service="passport",
        evidence=[
            {
                "id": "a",
                "body": "Open the portal." if language == "en" else "পোর্টালে যান।",
                "title": "t",
                "section": "steps",
                "authority": "a",
                "reviewed_at": "2026-12-01",
            }
        ],
    )
    result = asyncio.run(select_reviewed(q, Eager()))
    assert result["status"] == "insufficient"


def test_unrelated_script_is_not_returned_as_speech():
    assert readable("Where do I start?") == "Where do I start?"
    assert readable("কোথা থেকে শুরু করব?")
    assert readable("វ្រ្រ") == ""
    assert readable("...") == ""

