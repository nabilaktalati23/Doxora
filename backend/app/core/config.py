"""Settings of the service, read from the environment and from `backend/.env`.

The key of the Gemini API is read here and nowhere else. It is never part of
a response, a log line or an error message.
"""

from __future__ import annotations

import os
from dataclasses import dataclass
from functools import lru_cache
from pathlib import Path

_ENV_FILE = Path(__file__).resolve().parents[2] / ".env"


def _read_env_file(path: Path) -> dict[str, str]:
    """`KEY=value` lines of a `.env` file; comments and blank lines are skipped."""
    values: dict[str, str] = {}
    if not path.is_file():
        return values
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, _, value = line.partition("=")
        values[key.strip()] = value.strip().strip('"').strip("'")
    return values


@dataclass(frozen=True)
class Settings:
    gemini_api_key: str
    gemini_model: str
    max_document_chars: int
    gemini_timeout_seconds: float
    gemini_fallback_models: tuple[str, ...] = ()
    # How long the model thinks before it answers ("low", "medium", "high"); empty
    # leaves the model's own default, which can take a minute on a long document.
    gemini_thinking_level: str = "low"
    # When set, every assistant request must carry it in `x-doxora-token`.
    assistant_access_token: str = ""
    # On a public host: refuse every assistant request while no token is set, so a
    # forgotten secret never leaves the service open (it fails closed).
    require_access_token: bool = False
    # Requests one address may make in a minute, and all together in a day.
    rate_limit_per_minute: int = 20
    daily_request_cap: int = 500
    gemini_base_url: str = "https://generativelanguage.googleapis.com/v1beta"

    @property
    def configured(self) -> bool:
        return bool(self.gemini_api_key)


def load_settings(env_file: Path | None = None) -> Settings:
    file_values = _read_env_file(env_file or _ENV_FILE)

    def get(name: str, default: str) -> str:
        # A real environment variable wins over the file.
        return os.environ.get(name) or file_values.get(name) or default

    return Settings(
        gemini_api_key=get("GEMINI_API_KEY", ""),
        gemini_model=get("GEMINI_MODEL", "gemini-3.5-flash-lite").removeprefix("models/"),
        max_document_chars=int(get("MAX_DOCUMENT_CHARS", "300000")),
        gemini_timeout_seconds=float(get("GEMINI_TIMEOUT_SECONDS", "90")),
        gemini_fallback_models=tuple(
            name.strip().removeprefix("models/")
            for name in get(
                "GEMINI_FALLBACK_MODELS",
                "gemini-3.1-flash-lite,gemini-3.6-flash,gemini-3.5-flash,gemini-3.8-flash",
            ).split(",")
            if name.strip()
        ),
        gemini_thinking_level=get("GEMINI_THINKING_LEVEL", "low").strip().lower(),
        assistant_access_token=get("ASSISTANT_ACCESS_TOKEN", ""),
        require_access_token=get("REQUIRE_ACCESS_TOKEN", "").strip().lower() in ("1", "true", "yes", "on"),
        rate_limit_per_minute=int(get("RATE_LIMIT_PER_MINUTE", "20")),
        daily_request_cap=int(get("DAILY_REQUEST_CAP", "500")),
    )


@lru_cache
def get_settings() -> Settings:
    return load_settings()
