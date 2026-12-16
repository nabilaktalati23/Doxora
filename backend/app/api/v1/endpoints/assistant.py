from fastapi import APIRouter, Depends

from app.api.security import guard

from app.api.deps import get_assistant
from app.core import errors
from app.core.config import Settings, get_settings
from app.schemas.assistant import (
    AnswerResponse,
    AskRequest,
    SummaryRequest,
    SummaryResponse,
)
from app.services.document_assistant import DocumentAssistant

router = APIRouter(prefix="/assistant", dependencies=[Depends(guard)])


def _check_size(text: str, settings: Settings) -> None:
    if len(text) > settings.max_document_chars:
        raise errors.too_large(settings.max_document_chars)


@router.post("/summary", response_model=SummaryResponse)
async def summary(
    request: SummaryRequest,
    settings: Settings = Depends(get_settings),
    assistant: DocumentAssistant = Depends(get_assistant),
) -> SummaryResponse:
    """A summary of the document that came with the request."""
    _check_size(request.text, settings)
    text = await assistant.summarize(request.text, request.language, request.title)
    return SummaryResponse(summary=text)


@router.post("/ask", response_model=AnswerResponse)
async def ask(
    request: AskRequest,
    settings: Settings = Depends(get_settings),
    assistant: DocumentAssistant = Depends(get_assistant),
) -> AnswerResponse:
    """An answer to a question about the document that came with the request."""
    _check_size(request.text, settings)
    text = await assistant.answer(
        request.text,
        request.question,
        request.history,
        request.language,
        request.title,
    )
    return AnswerResponse(answer=text)
