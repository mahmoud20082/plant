import logging
from fastapi import APIRouter, Depends, HTTPException
from app.api.dependencies import require_service_auth
from app.core.config import settings
from app.schemas.prediction import ChatRequest, ChatResponse
from app.services.chatbot_service import answer

router = APIRouter(tags=["assistant"])
logger = logging.getLogger(__name__)


@router.post("/api/v1/chat", response_model=ChatResponse, dependencies=[Depends(require_service_auth)])
async def chat(request: ChatRequest) -> ChatResponse:
    if not settings.gemini_api_key:
        raise HTTPException(status_code=503, detail={"error": "Gemini is not configured. Set GEMINI_API_KEY in the environment.", "status": "provider_not_configured"})
    try:
        reply = await answer(request)
    except Exception:
        logger.exception("Gemini request failed")
        raise HTTPException(status_code=502, detail={"error": "The Gemini provider did not complete the response."})
    if not reply:
        raise HTTPException(status_code=502, detail={"error": "Gemini returned an empty response."})
    questions = (["What details should I check next?", "How can I confirm this locally?"] if request.language == "en"
                 else ["ما التفاصيل التي أتحقق منها بعد ذلك؟", "كيف أتأكد من الحالة محليًا؟"])
    return ChatResponse(reply=reply, language=request.language, suggested_questions=questions)
