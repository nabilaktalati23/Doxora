"""The connection to the Gemini API (the REST `generateContent` method).

The key goes in the `x-goog-api-key` header, never in the address, so no
log of a URL and no exception that shows one can leak it.

When the configured model is overloaded (HTTP 503, 5xx, no answer in time) or no
longer served (404), the request goes on to the models of `GEMINI_FALLBACK_MODELS`
in order, so a busy model does not stop the assistant. The model that answered is
logged. What Google says about a failure is kept in the error (the key removed),
never hidden behind a general sentence.
"""

from __future__ import annotations

import asyncio
import logging
import re
import time

import httpx

from app.core import errors
from app.core.config import Settings

log = logging.getLogger("doxora.gemini")

# One turn of a conversation: ("user" or "model", text).
Turn = tuple[str, str]

# These models spend part of the output budget on their own thinking, so the
# budget is generous: a summary must not be cut short.
DEFAULT_MAX_OUTPUT_TOKENS = 8192

# The time one model gets to answer before the next one is tried.
PER_MODEL_TIMEOUT = 25.0

# A model that was busy or silent is left alone for this long (seconds) and the
# next one is used at once, so one overloaded model does not slow every request.
# It is tried again afterwards. Kept in this process only.
COOLDOWN_SECONDS = 300.0
_cooling_until: dict[str, float] = {}


def _cooling(model: str) -> bool:
    return _cooling_until.get(model, 0.0) > time.monotonic()

# Failures after which the next model is tried (the same key and request would
# not fare better with a 400 or 401, so those stop at once).
_FALLBACK_CODES = {"upstream_busy", "upstream_unavailable", "upstream_timeout", "model_gone"}


class GeminiClient:
    def __init__(self, settings: Settings, transport: httpx.AsyncBaseTransport | None = None) -> None:
        self._settings = settings
        self._transport = transport
        self.model_used: str | None = None

    def _client(self, timeout: float | None = None) -> httpx.AsyncClient:
        limit = timeout if timeout is not None else self._settings.gemini_timeout_seconds
        return httpx.AsyncClient(
            base_url=self._settings.gemini_base_url,
            headers={"x-goog-api-key": self._settings.gemini_api_key},
            timeout=httpx.Timeout(limit, connect=10.0),
            transport=self._transport,
        )

    @property
    def models(self) -> list[str]:
        """The configured model first, then the fallbacks."""
        out = [self._settings.gemini_model]
        for name in self._settings.gemini_fallback_models:
            if name not in out:
                out.append(name)
        return out

    async def generate(
        self, system: str, turns: list[Turn], *, max_output_tokens: int = DEFAULT_MAX_OUTPUT_TOKENS
    ) -> str:
        if not self._settings.configured:
            raise errors.not_configured()
        body = {
            "systemInstruction": {"parts": [{"text": system}]},
            "contents": [{"role": role, "parts": [{"text": text}]} for role, text in turns],
            "generationConfig": {"temperature": 0.2, "maxOutputTokens": max_output_tokens},
        }
        if self._settings.gemini_thinking_level:
            body["generationConfig"]["thinkingConfig"] = {
                "thinkingLevel": self._settings.gemini_thinking_level
            }
        last: errors.AssistantError | None = None
        models = self.models
        for index, model in enumerate(models):
            if _cooling(model) and index < len(models) - 1:
                continue  # recently busy or silent: the next model, at once
            try:
                text = await self._ask_model(model, body, has_next=index < len(models) - 1)
            except errors.AssistantError as error:
                last = error
                if error.code in _FALLBACK_CODES:
                    _cooling_until[model] = time.monotonic() + COOLDOWN_SECONDS
                if error.code in _FALLBACK_CODES and index < len(models) - 1:
                    log.warning("Model %s failed (%s); trying %s", model, error.code, models[index + 1])
                    continue
                raise
            _cooling_until.pop(model, None)
            self.model_used = model
            log.info("Answered by %s", model)
            return text
        assert last is not None
        raise last

    async def _ask_model(self, model: str, body: dict, *, has_next: bool) -> str:
        # With a model to fall back to, a slow one is given a short time.
        timeout = PER_MODEL_TIMEOUT if has_next else None
        for attempt in range(3):
            try:
                async with self._client(timeout) as client:
                    response = await client.post(f"/models/{model}:generateContent", json=body)
            except httpx.TimeoutException:
                raise errors.upstream_timeout() from None
            except httpx.HTTPError:
                raise errors.upstream_unavailable() from None
            if response.status_code == 503 and attempt == 0:
                # A demand spike: once more after a moment before giving this model up.
                await asyncio.sleep(1.5)
                continue
            if (
                response.status_code == 400
                and "thinking" in self._google_message(response).lower()
                and "thinkingConfig" in body["generationConfig"]
            ):
                # This model does not take that thinking level: ask it again
                # without one (it then thinks as it does by default).
                log.warning("Model %s refused the thinking level; asking without it", model)
                body = {**body, "generationConfig": {k: v for k, v in body["generationConfig"].items() if k != "thinkingConfig"}}
                continue
            return self._answer_of(response, model)
        raise errors.upstream_busy()  # not reached

    async def check(self) -> bool:
        """Whether Gemini accepts the key and knows the configured model."""
        if not self._settings.configured:
            return False
        try:
            async with self._client(20) as client:
                response = await client.get(f"/models/{self._settings.gemini_model}")
        except httpx.HTTPError:
            return False
        return response.status_code == 200

    def _redact(self, text: str) -> str:
        """Removes the key (and anything shaped like one) from a text."""
        key = self._settings.gemini_api_key
        if key:
            text = text.replace(key, "<key>")
        return re.sub(r"AIza[0-9A-Za-z_\-]{20,}", "<key>", text)

    def _google_message(self, response: httpx.Response) -> str:
        """What Google said about a failed call: its own message, shortened."""
        try:
            message = (response.json().get("error") or {}).get("message") or ""
        except ValueError:
            message = response.text
        return self._redact(" ".join(str(message).split()))[:300]

    def _answer_of(self, response: httpx.Response, model: str) -> str:
        status = response.status_code
        if status >= 400:
            detail = f"Gemini ({model}) answered HTTP {status}: {self._google_message(response)}"
            log.warning(detail)
            if status in (429, 503):
                raise errors.upstream_busy(detail)
            if status >= 500:
                raise errors.upstream_unavailable(detail)
            if status == 404:
                raise errors.model_gone(detail)
            raise errors.upstream_rejected(detail)
        try:
            data = response.json()
        except ValueError:
            raise errors.upstream_rejected("Gemini sent an answer that is not JSON.") from None
        if (data.get("promptFeedback") or {}).get("blockReason"):
            raise errors.blocked()
        candidates = data.get("candidates") or []
        if not candidates:
            raise errors.empty_answer()
        candidate = candidates[0]
        if candidate.get("finishReason") in ("SAFETY", "PROHIBITED_CONTENT", "BLOCKLIST"):
            raise errors.blocked()
        parts = (candidate.get("content") or {}).get("parts") or []
        text = "".join(part.get("text", "") for part in parts if not part.get("thought")).strip()
        if not text:
            raise errors.empty_answer()
        return text
