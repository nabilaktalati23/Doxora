"""The errors the service answers with. Every one has a stable `code` the app
translates; the message is for a log or a developer, never carries the key and
never repeats the text of a document."""

from __future__ import annotations


class AssistantError(Exception):
    def __init__(self, code: str, status_code: int, message: str) -> None:
        super().__init__(message)
        self.code = code
        self.status_code = status_code
        self.message = message


def not_configured() -> AssistantError:
    return AssistantError(
        "not_configured", 503, "The server has no Gemini key set (GEMINI_API_KEY)."
    )


def too_large(limit: int) -> AssistantError:
    return AssistantError(
        "too_large", 413, f"The document is longer than {limit} characters."
    )


def upstream_unavailable(detail: str = "Gemini could not be reached.") -> AssistantError:
    return AssistantError("upstream_unavailable", 502, detail)


def upstream_timeout() -> AssistantError:
    return AssistantError("upstream_timeout", 504, "Gemini took too long to answer.")


def upstream_busy(
    detail: str = "Gemini is busy or the quota of the key is used up.",
) -> AssistantError:
    return AssistantError("upstream_busy", 429, detail)


def upstream_rejected(detail: str) -> AssistantError:
    return AssistantError("upstream_rejected", 502, detail)


def model_gone(detail: str) -> AssistantError:
    """The configured model is not served any more (HTTP 404 with Google's reason)."""
    return AssistantError("model_gone", 502, detail)


def blocked() -> AssistantError:
    return AssistantError(
        "blocked", 422, "Gemini declined to answer this content."
    )


def empty_answer() -> AssistantError:
    return AssistantError("empty_answer", 502, "Gemini returned no text.")


def unauthorized() -> AssistantError:
    return AssistantError("unauthorized", 401, "The access token is missing or wrong.")


def rate_limited() -> AssistantError:
    return AssistantError("rate_limited", 429, "Too many requests. Wait a moment and try again.")


def daily_cap() -> AssistantError:
    return AssistantError("daily_cap", 429, "The service reached its limit for today.")


def token_not_configured() -> AssistantError:
    return AssistantError(
        "not_configured",
        503,
        "The server requires an access token (ASSISTANT_ACCESS_TOKEN) and none is set.",
    )
