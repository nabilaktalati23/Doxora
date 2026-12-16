"""Protection of the assistant endpoints when the service is on the internet.

The Gemini key is on the server and never leaves it, but anyone who knew the
address could spend its quota. So, when `ASSISTANT_ACCESS_TOKEN` is set, a request
must carry it (the app is built with it), and one address may only ask so often.
The state is kept in this process (nothing is written anywhere).
"""

from __future__ import annotations

import hmac
import time
from collections import defaultdict, deque

from fastapi import Depends, Request

from app.core import errors
from app.core.config import Settings, get_settings

_recent: dict[str, deque[float]] = defaultdict(deque)
_day = {"stamp": "", "count": 0}


def reset() -> None:
    """Forgets the counts (for the tests)."""
    _recent.clear()
    _day.update(stamp="", count=0)


def client_address(request: Request) -> str:
    """The caller, as a proxy in front of the service reports it."""
    for header in ("cf-connecting-ip", "x-forwarded-for"):
        value = request.headers.get(header)
        if value:
            return value.split(",")[0].strip()
    return request.client.host if request.client else "unknown"


async def guard(request: Request, settings: Settings = Depends(get_settings)) -> None:
    token = settings.assistant_access_token
    if settings.require_access_token and not token:
        raise errors.token_not_configured()
    if token:
        sent = request.headers.get("x-doxora-token", "")
        if not hmac.compare_digest(sent.encode(), token.encode()):
            raise errors.unauthorized()

    now = time.monotonic()
    window = _recent[client_address(request)]
    while window and now - window[0] > 60:
        window.popleft()
    if len(window) >= settings.rate_limit_per_minute:
        raise errors.rate_limited()

    today = time.strftime("%Y-%m-%d")
    if _day["stamp"] != today:
        _day.update(stamp=today, count=0)
    if _day["count"] >= settings.daily_request_cap:
        raise errors.daily_cap()

    window.append(now)
    _day["count"] += 1
