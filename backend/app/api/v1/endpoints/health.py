from fastapi import APIRouter, Depends

from app.api.deps import get_gemini
from app.core.config import Settings, get_settings
from app.schemas.assistant import HealthResponse
from app.services.gemini import GeminiClient

router = APIRouter()


@router.get("/health", response_model=HealthResponse)
async def health(
    deep: bool = False,
    settings: Settings = Depends(get_settings),
    gemini: GeminiClient = Depends(get_gemini),
) -> HealthResponse:
    """The state of the service. `deep=true` also asks Gemini whether it accepts
    the key and knows the model (a free call that generates nothing)."""
    reachable = await gemini.check() if deep else None
    return HealthResponse(
        model=settings.gemini_model,
        fallback_models=list(settings.gemini_fallback_models),
        configured=settings.configured,
        protected=bool(settings.assistant_access_token),
        gemini_reachable=reachable,
    )
