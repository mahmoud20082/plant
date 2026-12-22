from typing import Literal
from pydantic import BaseModel, Field


class ClassPrediction(BaseModel):
    plant: str
    disease: str
    confidence: float = Field(ge=0, le=1)


class DiseaseResponse(BaseModel):
    success: bool = True
    supported: bool = True
    message: str | None = None
    plant: str
    model_backend: str
    predicted_disease: str
    confidence: float = Field(ge=0, le=1, description="Model score; not a calibrated probability of a correct diagnosis")
    top_predictions: list[ClassPrediction]
    vision_review: str | None = None
    vision_review_status: Literal["not_needed", "ready", "unavailable", "disabled"] = "not_needed"
    explanation: str
    recommendations: list[str]
    image_quality_status: Literal["acceptable", "low_resolution", "blurry"]
    warning: str
    # Backward-compatible fields expected by the current Spring ScanController.
    plant_type: str | None = None
    symptoms: list[str] = Field(default_factory=list)
    preventive_actions: list[str] = Field(default_factory=list)
    disclaimer: str = "AI prediction only. Confirm with a qualified local agricultural specialist before treatment decisions."


class FeatureUnavailable(BaseModel):
    success: bool = False
    status: str
    message: str
    missing_information: list[str] = Field(default_factory=list)


class ChatMessage(BaseModel):
    role: Literal["user", "assistant"]
    content: str = Field(min_length=1, max_length=4000)


class ChatContext(BaseModel):
    crop: str | None = Field(default=None, max_length=100)
    growth_stage: str | None = Field(default=None, max_length=100)
    soil_ph: float | None = Field(default=None, ge=0, le=14)
    soil_n: float | None = Field(default=None, ge=0)
    soil_p: float | None = Field(default=None, ge=0)
    soil_k: float | None = Field(default=None, ge=0)
    soil_moisture: float | None = Field(default=None, ge=0, le=100)
    weather_summary: str | None = Field(default=None, max_length=500)


class ChatRequest(BaseModel):
    message: str = Field(min_length=1, max_length=4000)
    language: Literal["en", "ar"] = "en"
    context: ChatContext = Field(default_factory=ChatContext)
    conversation_history: list[ChatMessage] = Field(default_factory=list, max_length=20)


class ChatResponse(BaseModel):
    success: bool = True
    reply: str
    language: Literal["en", "ar"]
    suggested_questions: list[str] = Field(default_factory=list)


class YieldRequest(BaseModel):
    crop_type: str = Field(min_length=1, max_length=100)
    farm_area_ha: float = Field(gt=0, le=1_000_000)
    soil_type: str = Field(min_length=1, max_length=100)
    soil_ph: float = Field(ge=0, le=14)
    temperature_c: float
    humidity_pct: float = Field(ge=0, le=100)
    rainfall_mm: float = Field(ge=0)
    irrigation_count: float = Field(default=0, ge=0)
    fertilizer_n: float = Field(default=0, ge=0)
    fertilizer_p: float = Field(default=0, ge=0)
    fertilizer_k: float = Field(default=0, ge=0)
    historical_yield_tons_per_ha: float | None = Field(default=None, ge=0)


class YieldResponse(BaseModel):
    success: bool = True
    crop: str
    predicted_yield: float = Field(ge=0)
    unit: str = "tons_per_hectare"
    model_confidence: None = None
    factors: list[str]
    warning: str = "Estimate depends on the quality and coverage of the training data; it is not a guaranteed harvest."


class FertilizerRequest(BaseModel):
    crop_type: str = Field(min_length=1, max_length=100)
    growth_stage: str | None = Field(default=None, max_length=100)
    soil_n: float | None = Field(default=None, ge=0)
    soil_p: float | None = Field(default=None, ge=0)
    soil_k: float | None = Field(default=None, ge=0)
    soil_ph: float | None = Field(default=None, ge=0, le=14)
    soil_type: str | None = Field(default=None, max_length=100)
    farm_area_ha: float | None = Field(default=None, gt=0)
    region: str | None = Field(default=None, max_length=100)
    lab_recommendation: str | None = Field(default=None, max_length=1000)


class FertilizerItem(BaseModel):
    nutrient: str
    reason: str
    priority: Literal["low", "medium", "high"]


class FertilizerResponse(BaseModel):
    success: bool
    crop: str
    recommendations: list[FertilizerItem]
    missing_information: list[str]
    warning: str
    status: str = "needs_confirmation"


class IrrigationRequest(BaseModel):
    crop_type: str = Field(min_length=1, max_length=100)
    growth_stage: str | None = Field(default=None, max_length=100)
    soil_moisture_pct: float | None = Field(default=None, ge=0, le=100)
    target_moisture_pct: float | None = Field(default=None, ge=0, le=100)
    temperature_c: float | None = None
    humidity_pct: float | None = Field(default=None, ge=0, le=100)
    rainfall_mm_next_24h: float | None = Field(default=None, ge=0)
    soil_type: str | None = Field(default=None, max_length=100)
    farm_area_ha: float | None = Field(default=None, gt=0)


class IrrigationResponse(BaseModel):
    success: bool = True
    irrigation_status: Literal["Needs monitoring", "Check irrigation plan", "No immediate action indicated"]
    soil_moisture: float | None
    recommendation: str
    data_quality: Literal["sufficient", "partial", "insufficient"]
    missing_information: list[str] = Field(default_factory=list)
    warning: str = "This advisory depends on sensor accuracy, crop-specific targets, and local field conditions."
