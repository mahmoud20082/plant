from fastapi import APIRouter, Depends
from app.api.dependencies import require_service_auth
from app.schemas.prediction import IrrigationRequest, IrrigationResponse
from app.services.irrigation_service import recommend

router = APIRouter(tags=["recommendations"])


@router.post("/api/v1/irrigation/recommendations", response_model=IrrigationResponse, dependencies=[Depends(require_service_auth)])
def irrigation_recommendations(request: IrrigationRequest) -> IrrigationResponse:
    return recommend(request)
