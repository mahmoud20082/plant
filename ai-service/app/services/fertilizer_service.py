from app.schemas.prediction import FertilizerRequest, FertilizerResponse


def recommend(request: FertilizerRequest) -> FertilizerResponse:
    missing = []
    for field, label in [("growth_stage", "Plant growth stage"), ("soil_n", "Soil nitrogen (N) lab result"),
                         ("soil_p", "Soil phosphorus (P) lab result"), ("soil_k", "Soil potassium (K) lab result"),
                         ("soil_ph", "Soil pH lab result"), ("soil_type", "Soil type"),
                         ("farm_area_ha", "Farm area")]:
        if getattr(request, field) is None:
            missing.append(label)
    if request.lab_recommendation is None:
        missing.append("Region-specific soil-lab or extension recommendation")
        recommendations = []
        status = "needs_soil_confirmation"
    else:
        recommendations = [{
            "nutrient": "Soil laboratory guidance",
            "reason": request.lab_recommendation,
            "priority": "medium",
        }]
        status = "based_on_supplied_lab_guidance"
    return FertilizerResponse(
        success=True, crop=request.crop_type,
        recommendations=recommendations, missing_information=missing,
        status=status,
        warning="No fertilizer rate or chemical recommendation is generated without a crop- and region-specific soil laboratory/extension recommendation. Confirm locally before application.",
    )
