from fastapi import APIRouter, Depends, HTTPException
from app.api.dependencies import require_service_auth
from app.schemas.prediction import YieldRequest, YieldResponse
from app.services.yield_service import yield_model

router = APIRouter(tags=["yield"])


@router.post("/api/v1/yield/predict", response_model=YieldResponse, dependencies=[Depends(require_service_auth)])
def predict_yield(request: YieldRequest) -> YieldResponse:
    if yield_model.pipeline is None:
        raise HTTPException(status_code=503, detail={"error": yield_model.load_error or "No trained yield model is installed.", "status": "model_not_available"})
    try:
        value = yield_model.predict(request)
    except Exception as exc:
        raise HTTPException(status_code=422, detail={"error": str(exc)})
    return YieldResponse(crop=request.crop_type, predicted_yield=value, factors=[
        "Crop and farm area", "Soil conditions", "Temperature and humidity",
        "Rainfall and irrigation", "Fertilizer and historical yield data",
    ])
