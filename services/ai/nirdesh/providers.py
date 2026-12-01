import base64
import io
import json
import os
import wave
from typing import Protocol
from urllib.parse import urlsplit

import httpx


class LLMProvider(Protocol):
    async def generate(self, messages: list[dict]) -> dict: ...


class EmbeddingProvider(Protocol):
    async def embed(
        self, texts: list[str], kind: str = "passage"
    ) -> list[list[float]]: ...


class SpeechToTextProvider(Protocol):
    async def transcribe(self, pcm: bytes, language: str) -> str: ...


class TextToSpeechProvider(Protocol):
    async def speak(self, text: str, language: str) -> bytes: ...


class ProviderUnavailable(Exception):
    pass


class CompatibleProvider:
    """HTTP adapter for self-hosted or hosted OpenAI-compatible endpoints."""

    async def request(self, path, **kwargs):
        base = os.getenv("PROVIDER_BASE_URL", "").rstrip("/")
        hostname = urlsplit(base).hostname
        if not hostname or (
            not base.startswith("https://")
            and hostname not in {"localhost", "127.0.0.1", "::1"}
        ):
            raise ProviderUnavailable()
        token = os.getenv("PROVIDER_API_KEY")
        headers = {"Authorization": f"Bearer {token}"} if token else {}
        async with httpx.AsyncClient(timeout=45) as client:
            response = await client.post(base + path, headers=headers, **kwargs)
            response.raise_for_status()
            return response

    def model(self, name):
        model = os.getenv(name)
        if not model:
            raise ProviderUnavailable()
        return model

    async def generate(self, messages):
        res = await self.request(
            "/chat/completions",
            json={
                "model": self.model("LLM_MODEL"),
                "messages": messages,
                "response_format": {"type": "json_object"},
                "temperature": 0,
                "max_tokens": 500,
            },
        )
        return json.loads(res.json()["choices"][0]["message"]["content"])

    async def embed(self, texts, kind="passage"):
        if os.getenv("E5_MODEL_DIR"):
            import asyncio

            from .local_embedding import encode

            return await asyncio.to_thread(encode, texts, kind)
        res = await self.request(
            "/embeddings", json={"model": self.model("EMBEDDING_MODEL"), "input": texts}
        )
        items = sorted(res.json()["data"], key=lambda x: x["index"])
        if len(items) != len(texts):
            raise ProviderUnavailable()
        return [item["embedding"] for item in items]

    async def transcribe(self, pcm, language):
        if os.getenv("WHISPER_MODEL_DIR"):
            import asyncio

            from .local_speech import recognize

            return await asyncio.to_thread(recognize, pcm, language)
        buffer = io.BytesIO()
        with wave.open(buffer, "wb") as wav:
            wav.setparams((1, 2, 16000, 0, "NONE", "not compressed"))
            wav.writeframes(pcm)
        result = await self.request(
            "/audio/transcriptions",
            data={"model": self.model("ASR_MODEL"), "language": language},
            files={"file": ("question.wav", buffer.getvalue(), "audio/wav")},
        )
        return result.json()["text"]

    async def speak(self, text, language):
        if os.getenv("TTS_BACKEND") == "espeak":
            import asyncio

            from .local_speech import synthesize

            return await asyncio.to_thread(synthesize, text, language)
        res = await self.request(
            "/audio/speech",
            json={
                "model": self.model("TTS_MODEL"),
                "voice": self.model("TTS_VOICE"),
                "input": text,
                "response_format": "mp3",
            },
        )
        return res.content


def decode_pcm(encoded):
    pcm = base64.b64decode(encoded, validate=True)
    if not 320 <= len(pcm) <= 2000000 or len(pcm) % 2:
        raise ValueError("Invalid PCM")
    return pcm
