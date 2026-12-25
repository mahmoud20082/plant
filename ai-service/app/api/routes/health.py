from fastapi import APIRouter
from app.core.config import settings
from app.models.disease_model import disease_classifier
from app.services.nutrient_service import nutrient_status
from app.services.yield_service import yield_model

router = APIRouter(tags=["health"])


@router.get("/health")
def health() -> dict:
    return {
        "status": "ok",
        "service": settings.service_name,
        "disease_model": disease_classifier.backend or ("unavailable" if disease_classifier.load_error else "loading"),
        "disease_model_loaded": disease_classifier.ready,
        "disease_analysis_available": disease_classifier.ready or (
            settings.disease_model_backend == "gemini"
            and settings.gemini_image_review_enabled
            and bool(settings.gemini_api_key)
        ),
        "disease_model_message": disease_classifier.load_error,
        "nutrient_model": nutrient_status()["status"],
        "yield_model": "ready" if yield_model.pipeline is not None else "model_not_available",
        "gemini_configured": bool(settings.gemini_api_key),
        "gemini_image_review_enabled": settings.gemini_image_review_enabled,
        "gemini_model": settings.gemini_model if settings.gemini_api_key else None,
        "internal_auth_enabled": bool(settings.internal_api_token),
    }


@router.get("/ready")
def ready() -> dict:
    # API process readiness is separate from optional feature-model availability.
    return {"status": "ready", "service": settings.service_name}
