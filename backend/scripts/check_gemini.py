"""Checks the Gemini key in `backend/.env`: lists the models it can use for
`generateContent`, checks the configured one, and asks it for one short answer.

Run from `backend/`:  .venv\\Scripts\\python.exe scripts\\check_gemini.py
The key is never printed.
"""

from __future__ import annotations

import asyncio
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import httpx  # noqa: E402

from app.core.config import load_settings  # noqa: E402
from app.services.gemini import GeminiClient  # noqa: E402


async def main() -> int:
    settings = load_settings()
    if not settings.configured:
        print("No GEMINI_API_KEY: copy .env.example to .env and put the key in it.")
        return 1
    headers = {"x-goog-api-key": settings.gemini_api_key}
    async with httpx.AsyncClient(base_url=settings.gemini_base_url, headers=headers, timeout=30) as client:
        response = await client.get("/models", params={"pageSize": 200})
    if response.status_code != 200:
        print(f"Listing the models failed: status {response.status_code} (is the key right?).")
        return 1
    usable = [
        m["name"].removeprefix("models/")
        for m in response.json().get("models", [])
        if "generateContent" in m.get("supportedGenerationMethods", [])
    ]
    print("Models that can answer:", ", ".join(sorted(usable)) or "none")
    print(f"Configured model: {settings.gemini_model} ->", "available" if settings.gemini_model in usable else "NOT in the list, set GEMINI_MODEL")
    client = GeminiClient(settings)
    try:
        answer = await client.generate("Answer in one short sentence.", [("user", "Say that the connection works.")], max_output_tokens=60)
    except Exception as e:  # noqa: BLE001
        print("A test answer failed:", getattr(e, "message", type(e).__name__))
        return 1
    print("Test answer:", answer)
    return 0


if __name__ == "__main__":
    raise SystemExit(asyncio.run(main()))
