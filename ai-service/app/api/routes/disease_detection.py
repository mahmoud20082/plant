import asyncio
import logging

from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile
from app.api.dependencies import require_service_auth
from app.core.config import settings
from app.models.disease_model import DiseaseModelUnavailable, disease_classifier
from app.schemas.prediction import DiseaseResponse
from app.services.disease_service import analyze
from app.services.vision_review_service import review_leaf_image
from app.utils.image_processing import ImageInputError, assess_image_quality, decode_image

router = APIRouter(tags=["plant analysis"])
logger = logging.getLogger(__name__)


async def _analyze_upload(upload: UploadFile, crop_name: str | None, language: str) -> DiseaseResponse:
    raw = await upload.read(settings.max_image_bytes + 1)
    try:
        image = decode_image(raw, upload.content_type, settings.max_image_bytes)
        quality, _score = assess_image_quality(image, settings.blur_threshold)
        if quality == "blurry":
            raise ImageInputError("The image looks blurry. Upload a sharp, well-lit close-up of one leaf.", 422, quality)
        if quality == "low_resolution":
            raise ImageInputError("The image resolution is too low. Upload a clearer photo of one leaf.", 422, quality)
        if not disease_classifier.ready:
            if settings.gemini_image_review_enabled and settings.gemini_api_key:
                try:
                    review = await asyncio.to_thread(
                        review_leaf_image, image, crop_name, "ar" if language == "ar" else "en"
                    )
                    return DiseaseResponse(
                        supported=False,
                        message=(
                            "تم تحليل الصورة عبر Gemini كمراجعة بصرية احتمالية. لا يوجد نموذج محلي متاح، لذلك لا توجد درجة تصنيف."
                            if language == "ar" else
                            "Gemini provided a visual screening. The local classifier is unavailable, so no classifier score is available."
                        ),
                        plant="غير محدد" if language == "ar" else "Uncertain",
                        plant_type="غير محدد" if language == "ar" else "Uncertain",
                        model_backend="gemini-vision",
                        predicted_disease="مراجعة بصرية احتمالية" if language == "ar" else "Uncertain visual review",
                        confidence=0,
                        top_predictions=[],
                        vision_review=review,
                        vision_review_status="ready",
                        explanation=review,
                        recommendations=[
                            "استشر مهندسًا زراعيًا قبل استخدام أي علاج."
                            if language == "ar" else
                            "Confirm with an agricultural specialist before applying treatment."
                        ],
                        preventive_actions=[],
                        symptoms=[],
                        image_quality_status=quality,
                        warning=(
                            "النتيجة مراجعة احتمالية بالذكاء الاصطناعي وليست تشخيصًا مؤكدًا."
                            if language == "ar" else
                            "This is a probabilistic AI image review, not a confirmed diagnosis."
                        ),
                        disclaimer=(
                            "لا تعتمد على النتيجة وحدها لتحديد العلاج."
                            if language == "ar" else
                            "Do not rely on this result alone to choose treatment."
                        ),
                    )
                except Exception as exc:
                    logger.warning("Gemini fallback unavailable error_type=%s", type(exc).__name__)
            raise DiseaseModelUnavailable(disease_classifier.load_error or "Disease model is not ready")
        result = await asyncio.to_thread(analyze, image, quality, crop_name)
        if not result.supported:
            if not settings.gemini_image_review_enabled:
                result.vision_review_status = "disabled"
            elif not settings.gemini_api_key:
                result.vision_review_status = "unavailable"
                result.vision_review = (
                    "مراجعة الصورة غير متاحة: مفتاح Gemini غير مضبوط في خدمة AI."
                    if language == "ar" else
                    "Image review unavailable: Gemini key is not configured in the AI service."
                )
            else:
                try:
                    result.vision_review = await asyncio.to_thread(
                        review_leaf_image, image, crop_name, "ar" if language == "ar" else "en"
                    )
                    result.vision_review_status = "ready"
                except Exception as exc:
                    # Keep the local uncertain result visible; never leak the key or provider response.
                    result.vision_review_status = "unavailable"
                    status = getattr(getattr(exc, "response", None), "status_code", None)
                    status = status or getattr(exc, "status_code", None)
                    logger.warning(
                        "Gemini image review unavailable error_type=%s status=%s",
                        type(exc).__name__, status,
                    )
                    if status in (401, 403):
                        reason_en = "Gemini rejected the API key or its permissions."
                        reason_ar = "رفض Gemini المفتاح أو صلاحياته؛ راجع المفتاح وقيوده."
                    elif status == 404:
                        reason_en = "Gemini model was not found; check GEMINI_MODEL."
                        reason_ar = "موديل Gemini غير موجود؛ راجع إعداد GEMINI_MODEL."
                    elif status == 429:
                        reason_en = "Gemini quota or rate limit was reached."
                        reason_ar = "تم الوصول إلى حد الاستخدام أو سرعة الطلبات في Gemini."
                    else:
                        reason_en = "Check internet access from the AI service and Gemini API availability."
                        reason_ar = "تحقق من اتصال الإنترنت لخدمة AI وتوفر Gemini API."
                    result.vision_review = (
                        f"تعذرت مراجعة الصورة عبر Gemini. {reason_ar}"
                        if language == "ar" else
                        f"Gemini could not review this image. {reason_en}"
                    )
        return result
    except ImageInputError as exc:
        raise HTTPException(status_code=exc.status_code, detail={"error": exc.message, "image_quality_status": exc.quality_status})
    except DiseaseModelUnavailable as exc:
        raise HTTPException(status_code=503, detail={"error": str(exc), "status": "model_not_available"})


@router.post("/api/v1/plant/disease-detection", response_model=DiseaseResponse, dependencies=[Depends(require_service_auth)])
async def disease_detection(
    image: UploadFile = File(...),
    crop_name: str | None = Form(default=None),
    growth_stage: str | None = Form(default=None),
    language: str = Form(default="en"),
) -> DiseaseResponse:
    del growth_stage  # retained as a forward-compatible API field
    return await _analyze_upload(image, crop_name, language)


@router.post("/predict", response_model=DiseaseResponse, dependencies=[Depends(require_service_auth)])
async def predict_legacy(
    file: UploadFile | None = File(default=None),
    image: UploadFile | None = File(default=None),
    crop_name: str | None = Form(default=None),
    growth_stage: str | None = Form(default=None),
    language: str = Form(default="en"),
) -> DiseaseResponse:
    """Compatibility route used by the current Spring ScanController and Flutter preview."""
    del growth_stage
    upload = file or image
    if upload is None:
        raise HTTPException(status_code=400, detail={"error": "No image was attached. Send multipart field 'file' or 'image'."})
    return await _analyze_upload(upload, crop_name, language)
