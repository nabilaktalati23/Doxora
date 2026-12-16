"""Requests and responses of the document assistant."""

from __future__ import annotations

from typing import Literal

from pydantic import BaseModel, Field

Language = Literal["ar", "tr", "en"]


class ChatTurn(BaseModel):
    role: Literal["user", "assistant"]
    text: str = Field(min_length=1, max_length=8000)


class SummaryRequest(BaseModel):
    # The text of the document, pages marked "[Page n]". The service keeps none of it.
    text: str = Field(min_length=1)
    language: Language = "en"
    title: str | None = Field(default=None, max_length=300)


class AskRequest(BaseModel):
    text: str = Field(min_length=1)
    question: str = Field(min_length=1, max_length=4000)
    history: list[ChatTurn] = Field(default_factory=list, max_length=30)
    language: Language = "en"
    title: str | None = Field(default=None, max_length=300)


class SummaryResponse(BaseModel):
    summary: str


class AnswerResponse(BaseModel):
    answer: str


class HealthResponse(BaseModel):
    status: Literal["ok"] = "ok"
    model: str
    # Models tried, in order, when `model` is busy or gone.
    fallback_models: list[str] = Field(default_factory=list)
    # Whether a Gemini key is set on the server (the key itself is never shown).
    configured: bool
    # Whether requests need the access token (the token itself is never shown).
    protected: bool = False
    # Only for `?deep=true`: whether Gemini accepted the key and knows the model.
    gemini_reachable: bool | None = None


class ErrorBody(BaseModel):
    code: str
    message: str
