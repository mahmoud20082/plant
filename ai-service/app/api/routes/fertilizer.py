from fastapi import APIRouter, Depends
from app.api.dependencies import require_service_auth
from app.schemas.prediction import FertilizerRequest, FertilizerResponse
from app.services.fertilizer_service import recommend

router = APIRouter(tags=["recommendations"])


@router.post("/api/v1/fertilizer/recommendations", response_model=FertilizerResponse, dependencies=[Depends(require_service_auth)])
def fertilizer_recommendations(request: FertilizerRequest) -> FertilizerResponse:
    return recommend(request)
