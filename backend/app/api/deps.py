from fastapi import Depends

from app.core.config import Settings, get_settings
from app.services.document_assistant import DocumentAssistant
from app.services.gemini import GeminiClient


def get_gemini(settings: Settings = Depends(get_settings)) -> GeminiClient:
    return GeminiClient(settings)


def get_assistant(gemini: GeminiClient = Depends(get_gemini)) -> DocumentAssistant:
    return DocumentAssistant(gemini)
