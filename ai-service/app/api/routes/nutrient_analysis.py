from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile
from pydantic import BaseModel, Field
from app.api.dependencies import require_service_auth
from app.core.config import settings
from app.services.nutrient_service import nutrient_status
from app.utils.image_processing import ImageInputError, decode_image

router = APIRouter(tags=["plant analysis"])


class NutrientUnavailableResponse(BaseModel):
    success: bool = False
    status: str = "model_not_available"
    crop: str
    possible_deficiency: None = None
    confidence: None = None
    observations: list[str] = Field(default_factory=list)
    recommendations: list[str] = Field(default_factory=list)
    requires_soil_confirmation: bool = True
    missing_information: list[str] = Field(default_factory=list)
    message: str


@router.post("/api/v1/plant/nutrient-analysis", dependencies=[Depends(require_service_auth)])
async def nutrient_analysis(
    image: UploadFile = File(...),
    crop_name: str = Form(..., min_length=1, max_length=100),
    growth_stage: str | None = Form(default=None, max_length=100),
    soil_n: float | None = Form(default=None, ge=0),
    soil_p: float | None = Form(default=None, ge=0),
    soil_k: float | None = Form(default=None, ge=0),
    soil_ph: float | None = Form(default=None, ge=0, le=14),
) -> NutrientUnavailableResponse:
    raw = await image.read(settings.max_image_bytes + 1)
    try:
        decode_image(raw, image.content_type, settings.max_image_bytes)
    except ImageInputError as exc:
        raise HTTPException(status_code=exc.status_code, detail={"error": exc.message})
    missing = [name for name, value in [("growth_stage", growth_stage), ("soil_n", soil_n),
              ("soil_p", soil_p), ("soil_k", soil_k), ("soil_ph", soil_ph)] if value is None]
    # The project has no separately trained/validated nutrient-deficiency model.
    # Never repurpose the disease model or fabricate an observation.
    raise HTTPException(status_code=503, detail=NutrientUnavailableResponse(
        crop=crop_name, missing_information=missing,
        message="Nutrient analysis is unavailable until a separate model is trained and validated on a nutrient-deficiency dataset.",
    ).model_dump())
