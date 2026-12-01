import os
import secrets
from typing import Literal

import httpx
from fastapi import Depends, FastAPI, Header, HTTPException, Response
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from pydantic import BaseModel, Field

from .assistant import Question, development_answer, grounded_answer
from .providers import CompatibleProvider, ProviderUnavailable, decode_pcm


def authenticate(authorization: str = Header(default="")):
    token = os.getenv("INTERNAL_KEY", "")
    if len(token) < 32 or not secrets.compare_digest(
        authorization.encode(), ("Bearer " + token).encode()
    ):
        raise HTTPException(401, "Private service credential required")


app = FastAPI(
    title="NirdeshLink private AI service",
    dependencies=[Depends(authenticate)],
    docs_url=None,
    redoc_url=None,
    openapi_url=None,
)
provider = CompatibleProvider()


@app.exception_handler(RequestValidationError)
async def invalid_input(request, exc):
    return JSONResponse(status_code=422, content={"error": "Invalid input"})


async def failed_provider(request, exc):
    return JSONResponse(status_code=503, content={"error": "Provider unavailable"})


for exception in (
    ProviderUnavailable,
    httpx.HTTPError,
    ValueError,
    KeyError,
    IndexError,
):
    app.add_exception_handler(exception, failed_provider)


class Speech(BaseModel):
    text: str = Field(min_length=1, max_length=4000)
    language: Literal["bn", "en"]


class Recording(BaseModel):
    pcm: str = Field(max_length=2666672)
    language: Literal["bn", "en"]


class Embed(BaseModel):
    kind: Literal["passage", "query"] = "query"
    texts: list[str] = Field(min_length=1, max_length=32)


@app.post("/chat")
async def chat(question: Question):
    if os.getenv("LLM_MODEL") and os.getenv("LLM_ANSWER_MODE") == "extractive":
        from .selection import select_reviewed

        return await select_reviewed(question, provider)
    if os.getenv("LLM_MODEL"):
        return await grounded_answer(question, provider)
    if os.getenv("NODE_ENV") == "production":
        raise ProviderUnavailable()
    return development_answer(question)


@app.post("/embed")
async def embedding(req: Embed):
    if any(len(t) > 60000 for t in req.texts):
        raise HTTPException(422, "Passage too long")
    return {"vectors": await provider.embed(req.texts, req.kind)}


@app.post("/transcribe")
async def transcribe(req: Recording):
    try:
        pcm = decode_pcm(req.pcm)
    except ValueError:
        raise HTTPException(422, "Invalid audio") from None
    return {"text": await provider.transcribe(pcm, req.language)}


@app.post("/speak")
async def speak(req: Speech):
    data = await provider.speak(req.text, req.language)
    return Response(
        content=data, media_type="audio/mpeg", headers={"Cache-Control": "no-store"}
    )
