"""The service with a fake Gemini (an `httpx.MockTransport`): no network, no key."""

from __future__ import annotations

import json

import httpx
import pytest
from fastapi.testclient import TestClient

from app.api.deps import get_gemini
from app.core.config import Settings, get_settings
from app.main import app
from app.schemas.assistant import ChatTurn
from app.services.document_assistant import normalize_history
from app.services.gemini import GeminiClient

KEY = "fake-gemini-key-must-never-leak"


@pytest.fixture(autouse=True)
def _fresh_security():
    from app.api import security

    security.reset()
    yield
    security.reset()


@pytest.fixture(autouse=True)
def _fresh_cooling():
    from app.services import gemini

    gemini._cooling_until.clear()
    yield
    gemini._cooling_until.clear()


@pytest.fixture(autouse=True)
def _no_sleep(monkeypatch):
    async def instant(_seconds):
        return None

    monkeypatch.setattr("app.services.gemini.asyncio.sleep", instant)


def settings(
    key: str = KEY,
    limit: int = 1000,
    fallbacks: tuple[str, ...] = (),
    token: str = "",
    require_token: bool = False,
    rate: int = 1000,
    cap: int = 100000,
) -> Settings:
    return Settings(
        gemini_api_key=key,
        gemini_model="test-model",
        max_document_chars=limit,
        gemini_timeout_seconds=5,
        gemini_fallback_models=fallbacks,
        gemini_thinking_level="low",
        assistant_access_token=token,
        require_access_token=require_token,
        rate_limit_per_minute=rate,
        daily_request_cap=cap,
        gemini_base_url="https://gemini.test/v1beta",
    )


def answer(text: str) -> dict:
    return {"candidates": [{"content": {"parts": [{"text": text}]}, "finishReason": "STOP"}]}


class Fake:
    """A Gemini that records the requests and answers with `handler`."""

    def __init__(self, handler=None, cfg: Settings | None = None) -> None:
        self.requests: list[httpx.Request] = []
        self.handler = handler or (lambda request: httpx.Response(200, json=answer("fine")))
        self.cfg = cfg or settings()

    def client(self) -> TestClient:
        def route(request: httpx.Request) -> httpx.Response:
            self.requests.append(request)
            return self.handler(request)

        gemini = GeminiClient(self.cfg, transport=httpx.MockTransport(route))
        app.dependency_overrides[get_settings] = lambda: self.cfg
        app.dependency_overrides[get_gemini] = lambda: gemini
        return TestClient(app, raise_server_exceptions=False)

    def body(self, index: int = -1) -> dict:
        return json.loads(self.requests[index].content)


@pytest.fixture(autouse=True)
def _clean():
    yield
    app.dependency_overrides.clear()


def test_health_says_whether_a_key_is_set_and_never_shows_it() -> None:
    client = Fake().client()
    reply = client.get("/v1/health")
    assert reply.status_code == 200
    assert reply.json() == {
        "status": "ok",
        "model": "test-model",
        "fallback_models": [],
        "configured": True,
        "protected": False,
        "gemini_reachable": None,
    }
    assert KEY not in reply.text
    assert Fake(cfg=settings(key="")).client().get("/v1/health").json()["configured"] is False


def test_deep_health_asks_gemini_about_the_model() -> None:
    fake = Fake(lambda request: httpx.Response(200, json={"name": "models/test-model"}))
    reply = fake.client().get("/v1/health", params={"deep": "true"})
    assert reply.json()["gemini_reachable"] is True
    assert str(fake.requests[0].url) == "https://gemini.test/v1beta/models/test-model"


def test_summary_sends_the_document_with_the_key_in_a_header_only() -> None:
    fake = Fake(lambda request: httpx.Response(200, json=answer("A lease of a flat.")))
    reply = fake.client().post(
        "/v1/assistant/summary",
        json={"text": "[Page 1]\nRent: 15,000 lira.", "language": "en", "title": "lease"},
    )
    assert reply.status_code == 200
    assert reply.json() == {"summary": "A lease of a flat."}
    request = fake.requests[0]
    assert request.headers["x-goog-api-key"] == KEY
    assert KEY not in str(request.url)
    sent = fake.body()
    assert "Rent: 15,000 lira." in sent["contents"][0]["parts"][0]["text"]
    assert "ONLY what the document says" in sent["systemInstruction"]["parts"][0]["text"]
    assert "English" in sent["systemInstruction"]["parts"][0]["text"]


def test_arabic_and_turkish_set_the_default_language() -> None:
    fake = Fake()
    client = fake.client()
    client.post("/v1/assistant/summary", json={"text": "x", "language": "ar"})
    assert "Arabic" in fake.body()["systemInstruction"]["parts"][0]["text"]
    client.post("/v1/assistant/summary", json={"text": "x", "language": "tr"})
    assert "Turkish" in fake.body()["systemInstruction"]["parts"][0]["text"]


def test_ask_carries_the_history_in_alternating_turns() -> None:
    fake = Fake(lambda request: httpx.Response(200, json=answer("15,000 lira (p. 1).")))
    reply = fake.client().post(
        "/v1/assistant/ask",
        json={
            "text": "[Page 1]\nRent: 15,000 lira.",
            "question": "How much is the rent?",
            "history": [
                {"role": "user", "text": "What is it?"},
                {"role": "assistant", "text": "A lease."},
            ],
            "language": "en",
        },
    )
    assert reply.json() == {"answer": "15,000 lira (p. 1)."}
    roles = [c["role"] for c in fake.body()["contents"]]
    assert roles == ["user", "model", "user", "model", "user"]
    assert fake.body()["contents"][-1]["parts"][0]["text"] == "How much is the rent?"


def test_history_is_normalized() -> None:
    turns = normalize_history(
        [
            ChatTurn(role="assistant", text="stray"),
            ChatTurn(role="user", text="a"),
            ChatTurn(role="user", text="b"),
            ChatTurn(role="assistant", text="c"),
        ]
    )
    assert turns == [("user", "a\nb"), ("model", "c")]


def test_a_document_over_the_limit_is_refused_with_413() -> None:
    fake = Fake(cfg=settings(limit=10))
    reply = fake.client().post("/v1/assistant/summary", json={"text": "x" * 11})
    assert reply.status_code == 413
    assert reply.json()["code"] == "too_large"
    assert fake.requests == []


def test_a_request_without_text_is_invalid_and_the_text_is_not_echoed() -> None:
    reply = Fake().client().post("/v1/assistant/ask", json={"text": "SECRET DOCUMENT", "question": ""})
    assert reply.status_code == 422
    assert reply.json()["code"] == "invalid_request"
    assert "SECRET DOCUMENT" not in reply.text


def test_no_key_is_a_clear_503() -> None:
    reply = Fake(cfg=settings(key="")).client().post("/v1/assistant/summary", json={"text": "x"})
    assert reply.status_code == 503
    assert reply.json()["code"] == "not_configured"


@pytest.mark.parametrize(
    ("status", "expected_status", "code"),
    [
        (429, 429, "upstream_busy"),
        (503, 429, "upstream_busy"),
        (401, 502, "upstream_rejected"),
        (400, 502, "upstream_rejected"),
        (404, 502, "model_gone"),
        (500, 502, "upstream_unavailable"),
    ],
)
def test_gemini_errors_become_stable_codes_with_googles_message_and_never_the_key(
    status: int, expected_status: int, code: str
) -> None:
    google = {"error": {"code": status, "message": f"Google says no. Key {KEY} was seen.", "status": "X"}}
    fake = Fake(lambda request: httpx.Response(status, json=google))
    reply = fake.client().post("/v1/assistant/summary", json={"text": "x"})
    assert reply.status_code == expected_status
    body = reply.json()
    assert body["code"] == code
    # What Google really said is kept, with the status; the key is removed.
    assert f"HTTP {status}" in body["message"]
    assert "Google says no." in body["message"]
    assert KEY not in reply.text
    assert "<key>" in body["message"]


def test_google_message_is_shortened() -> None:
    long = {"error": {"message": "x" * 900}}
    reply = Fake(lambda r: httpx.Response(400, json=long)).client().post("/v1/assistant/summary", json={"text": "x"})
    assert len(reply.json()["message"]) < 400


def test_a_demand_spike_is_tried_once_more_on_the_same_model() -> None:
    answers = [httpx.Response(503, json={"error": {"message": "high demand"}}), httpx.Response(200, json=answer("ok"))]
    fake = Fake(lambda request: answers.pop(0))
    reply = fake.client().post("/v1/assistant/summary", json={"text": "x"})
    assert reply.json() == {"summary": "ok"}
    assert len(fake.requests) == 2
    assert all("/models/test-model:" in str(r.url) for r in fake.requests)


def test_a_busy_model_falls_back_to_the_next_one_and_both_endpoints_use_the_same_chain() -> None:
    def handler(request: httpx.Request) -> httpx.Response:
        if "/models/test-model:" in str(request.url):
            return httpx.Response(503, json={"error": {"message": "high demand"}})
        return httpx.Response(200, json=answer("from the fallback"))

    fake = Fake(handler, cfg=settings(fallbacks=("backup-1", "backup-2")))
    client = fake.client()
    assert client.post("/v1/assistant/summary", json={"text": "x"}).json() == {"summary": "from the fallback"}
    assert client.post("/v1/assistant/ask", json={"text": "x", "question": "q"}).json() == {"answer": "from the fallback"}
    models = [str(r.url).split("/models/")[1].split(":")[0] for r in fake.requests]
    # The first call: the primary twice (the retry), then the first fallback. The
    # primary is now cooling, so the second endpoint goes straight to the fallback.
    assert models == ["test-model", "test-model", "backup-1", "backup-1"]


def test_a_model_that_is_gone_or_silent_falls_back_but_a_bad_key_does_not() -> None:
    def gone(request: httpx.Request) -> httpx.Response:
        if "/models/test-model:" in str(request.url):
            return httpx.Response(404, json={"error": {"message": "no longer available"}})
        return httpx.Response(200, json=answer("fallback"))

    assert Fake(gone, cfg=settings(fallbacks=("b",))).client().post("/v1/assistant/summary", json={"text": "x"}).json() == {"summary": "fallback"}

    def silent(request: httpx.Request) -> httpx.Response:
        if "/models/test-model:" in str(request.url):
            raise httpx.ReadTimeout("slow", request=request)
        return httpx.Response(200, json=answer("fallback"))

    assert Fake(silent, cfg=settings(fallbacks=("b",))).client().post("/v1/assistant/summary", json={"text": "x"}).json() == {"summary": "fallback"}

    bad_key = Fake(lambda r: httpx.Response(403, json={"error": {"message": "key rejected"}}), cfg=settings(fallbacks=("b",)))
    reply = bad_key.client().post("/v1/assistant/summary", json={"text": "x"})
    assert reply.json()["code"] == "upstream_rejected"
    assert len(bad_key.requests) == 1  # no pointless second call with the same key


def test_the_output_budget_leaves_room_for_the_thinking_of_the_model() -> None:
    fake = Fake()
    fake.client().post("/v1/assistant/summary", json={"text": "x"})
    assert fake.body()["generationConfig"]["maxOutputTokens"] >= 8192


def test_thinking_parts_are_not_part_of_the_answer() -> None:
    data = {"candidates": [{"content": {"parts": [{"text": "private thoughts", "thought": True}, {"text": "The answer."}]}}]}
    reply = Fake(lambda r: httpx.Response(200, json=data)).client().post("/v1/assistant/summary", json={"text": "x"})
    assert reply.json() == {"summary": "The answer."}


def test_the_models_prefix_is_dropped_from_the_configuration(tmp_path) -> None:
    from app.core.config import load_settings

    env = tmp_path / ".env"
    env.write_text("GEMINI_API_KEY=k" + chr(10) + "GEMINI_MODEL=models/gemini-3.8-flash" + chr(10) + "GEMINI_FALLBACK_MODELS=models/a, b ," + chr(10), encoding="utf-8")
    loaded = load_settings(env)
    assert loaded.gemini_model == "gemini-3.8-flash"
    assert loaded.gemini_fallback_models == ("a", "b")


def test_a_timeout_and_a_lost_connection() -> None:
    def timeout(request: httpx.Request) -> httpx.Response:
        raise httpx.ReadTimeout("slow", request=request)

    def refused(request: httpx.Request) -> httpx.Response:
        raise httpx.ConnectError("down", request=request)

    assert Fake(timeout).client().post("/v1/assistant/summary", json={"text": "x"}).json()["code"] == "upstream_timeout"
    assert Fake(refused).client().post("/v1/assistant/summary", json={"text": "x"}).json()["code"] == "upstream_unavailable"


def test_a_blocked_or_empty_answer() -> None:
    blocked = Fake(lambda r: httpx.Response(200, json={"promptFeedback": {"blockReason": "SAFETY"}}))
    assert blocked.client().post("/v1/assistant/summary", json={"text": "x"}).json()["code"] == "blocked"
    empty = Fake(lambda r: httpx.Response(200, json={"candidates": []}))
    assert empty.client().post("/v1/assistant/summary", json={"text": "x"}).json()["code"] == "empty_answer"


def test_a_huge_body_is_refused_before_it_is_read() -> None:
    client = Fake().client()
    reply = client.post(
        "/v1/assistant/summary",
        content=b"{}",
        headers={"content-length": str(5 * 1024 * 1024), "content-type": "application/json"},
    )
    assert reply.status_code == 413


def test_the_request_asks_for_a_low_thinking_level() -> None:
    fake = Fake()
    fake.client().post("/v1/assistant/summary", json={"text": "x"})
    assert fake.body()["generationConfig"]["thinkingConfig"] == {"thinkingLevel": "low"}


def test_a_model_that_refuses_the_thinking_level_is_asked_again_without_it() -> None:
    def handler(request: httpx.Request) -> httpx.Response:
        sent = json.loads(request.content)
        if "thinkingConfig" in sent["generationConfig"]:
            return httpx.Response(400, json={"error": {"message": "Thinking level LOW is not supported for this model."}})
        return httpx.Response(200, json=answer("fine without"))

    fake = Fake(handler)
    reply = fake.client().post("/v1/assistant/summary", json={"text": "x"})
    assert reply.json() == {"summary": "fine without"}
    assert len(fake.requests) == 2
    assert "thinkingConfig" not in fake.body()["generationConfig"]


def test_a_model_that_just_failed_is_skipped_at_once_then_tried_again(monkeypatch) -> None:
    from app.services import gemini

    clock = [1000.0]
    monkeypatch.setattr(gemini.time, "monotonic", lambda: clock[0])
    state = {"primary_up": False}

    def handler(request: httpx.Request) -> httpx.Response:
        if "/models/test-model:" in str(request.url):
            if state["primary_up"]:
                return httpx.Response(200, json=answer("from the primary"))
            raise httpx.ReadTimeout("silent", request=request)
        return httpx.Response(200, json=answer("from the fallback"))

    fake = Fake(handler, cfg=settings(fallbacks=("backup",)))
    client = fake.client()
    assert client.post("/v1/assistant/summary", json={"text": "x"}).json() == {"summary": "from the fallback"}
    first = len(fake.requests)
    # Right after: the silent model is not even called.
    assert client.post("/v1/assistant/summary", json={"text": "x"}).json() == {"summary": "from the fallback"}
    assert len(fake.requests) == first + 1
    assert all("/models/backup:" in str(r.url) for r in fake.requests[first:])
    # After the cool-down it is tried again, and when it answers it is the primary again.
    clock[0] += gemini.COOLDOWN_SECONDS + 1
    state["primary_up"] = True
    assert client.post("/v1/assistant/summary", json={"text": "x"}).json() == {"summary": "from the primary"}
    assert client.post("/v1/assistant/summary", json={"text": "x"}).json() == {"summary": "from the primary"}


def test_the_last_model_is_always_tried_even_when_it_was_cooling() -> None:
    from app.services import gemini

    gemini._cooling_until["only"] = 10**12
    fake = Fake(cfg=settings(fallbacks=()))
    fake.cfg = Settings(**{**fake.cfg.__dict__, "gemini_model": "only"})
    assert fake.client().post("/v1/assistant/summary", json={"text": "x"}).json() == {"summary": "fine"}


def test_with_a_token_set_a_request_without_it_or_with_a_wrong_one_is_refused() -> None:
    fake = Fake(cfg=settings(token="s3cret-token"))
    client = fake.client()
    body = {"text": "x"}
    assert client.post("/v1/assistant/summary", json=body).status_code == 401
    assert client.post("/v1/assistant/summary", json=body, headers={"x-doxora-token": "wrong"}).json()["code"] == "unauthorized"
    assert fake.requests == []  # nothing reached Gemini
    ok = client.post("/v1/assistant/summary", json=body, headers={"x-doxora-token": "s3cret-token"})
    assert ok.status_code == 200


def test_the_health_check_stays_open_without_the_token() -> None:
    assert Fake(cfg=settings(token="s3cret-token")).client().get("/v1/health").status_code == 200


def test_one_address_may_only_ask_so_often_and_proxies_are_told_apart() -> None:
    fake = Fake(cfg=settings(rate=2))
    client = fake.client()
    body = {"text": "x"}
    for _ in range(2):
        assert client.post("/v1/assistant/summary", json=body, headers={"cf-connecting-ip": "1.1.1.1"}).status_code == 200
    third = client.post("/v1/assistant/summary", json=body, headers={"cf-connecting-ip": "1.1.1.1"})
    assert third.status_code == 429 and third.json()["code"] == "rate_limited"
    # Another caller behind the same proxy is not affected.
    assert client.post("/v1/assistant/summary", json=body, headers={"cf-connecting-ip": "2.2.2.2"}).status_code == 200


def test_a_daily_cap_protects_the_quota() -> None:
    fake = Fake(cfg=settings(cap=2))
    client = fake.client()
    for _ in range(2):
        assert client.post("/v1/assistant/summary", json={"text": "x"}).status_code == 200
    capped = client.post("/v1/assistant/summary", json={"text": "x"})
    assert capped.status_code == 429 and capped.json()["code"] == "daily_cap"


def test_a_public_host_fails_closed_when_the_token_was_forgotten() -> None:
    fake = Fake(cfg=settings(require_token=True, token=""))
    reply = fake.client().post("/v1/assistant/summary", json={"text": "x"})
    assert reply.status_code == 503 and reply.json()["code"] == "not_configured"
    assert fake.requests == []
    # And with the token set it works, but only with the right one.
    ok = Fake(cfg=settings(require_token=True, token="tok"))
    assert ok.client().post("/v1/assistant/summary", json={"text": "x"}).status_code == 401
    assert ok.client().post("/v1/assistant/summary", json={"text": "x"}, headers={"x-doxora-token": "tok"}).status_code == 200


def test_health_says_whether_the_service_is_protected_and_never_shows_the_token() -> None:
    reply = Fake(cfg=settings(token="the-secret-token")).client().get("/v1/health")
    assert reply.json()["protected"] is True
    assert "the-secret-token" not in reply.text


def test_no_browser_origin_is_allowed_and_nothing_describes_the_service() -> None:
    client = Fake().client()
    reply = client.get("/v1/health", headers={"origin": "https://evil.example"})
    assert "access-control-allow-origin" not in {k.lower() for k in reply.headers}
    preflight = client.options(
        "/v1/assistant/summary",
        headers={"origin": "https://evil.example", "access-control-request-method": "POST"},
    )
    assert "access-control-allow-origin" not in {k.lower() for k in preflight.headers}
    for path in ("/docs", "/redoc", "/openapi.json"):
        assert client.get(path).status_code == 404


def test_a_key_shaped_text_is_removed_even_when_it_is_not_the_configured_key() -> None:
    other = "AIza" + "x" * 35
    fake = Fake(lambda r: httpx.Response(400, json={"error": {"message": f"bad key {other} here"}}))
    reply = fake.client().post("/v1/assistant/summary", json={"text": "x"})
    assert other not in reply.text and "<key>" in reply.json()["message"]
