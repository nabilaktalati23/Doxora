"""The Doxora document assistant service.

Stateless: a request brings the text of one document, the service hands it to
Gemini and forgets it. Run it from `backend/` with
`python -m uvicorn app.main:app --host 0.0.0.0 --port 8000`.
"""

from __future__ import annotations

import logging

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse

from app.api.v1.router import api_router
from app.core.errors import AssistantError

# A request over this size is refused before it is read (about 300,000 Arabic
# characters in UTF-8, with the JSON around them).
MAX_BODY_BYTES = 2 * 1024 * 1024

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s: %(message)s")


def create_app() -> FastAPI:
    # No interactive docs and no OpenAPI file: nothing describes the service to a stranger.
    # There is no CORS middleware on purpose: the app is not a web page, so no
    # browser origin is allowed to call the service.
    app = FastAPI(
        title="Doxora document assistant",
        version="1.0.0",
        docs_url=None,
        redoc_url=None,
        openapi_url=None,
    )

    @app.middleware("http")
    async def limit_body(request: Request, call_next):
        length = request.headers.get("content-length")
        if length and length.isdigit() and int(length) > MAX_BODY_BYTES:
            return JSONResponse(
                status_code=413,
                content={"code": "too_large", "message": "The request is too large."},
            )
        return await call_next(request)

    @app.exception_handler(AssistantError)
    async def assistant_error(_: Request, error: AssistantError) -> JSONResponse:
        return JSONResponse(
            status_code=error.status_code,
            content={"code": error.code, "message": error.message},
        )

    @app.exception_handler(RequestValidationError)
    async def invalid_request(_: Request, error: RequestValidationError) -> JSONResponse:
        # Only where the problem is, never the value (it can be the document).
        fields = ", ".join(".".join(str(p) for p in e["loc"][1:]) for e in error.errors())
        return JSONResponse(
            status_code=422,
            content={"code": "invalid_request", "message": f"Invalid fields: {fields}."},
        )

    @app.exception_handler(Exception)
    async def unexpected(_: Request, error: Exception) -> JSONResponse:
        logging.getLogger("doxora").error("Unexpected %s", type(error).__name__)
        return JSONResponse(
            status_code=500,
            content={"code": "server_error", "message": "The service failed."},
        )

    app.include_router(api_router)
    return app


app = create_app()
