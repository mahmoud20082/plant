from app.schemas.prediction import IrrigationRequest, IrrigationResponse


def recommend(request: IrrigationRequest) -> IrrigationResponse:
    missing = []
    if request.soil_moisture_pct is None:
        missing.append("Current soil moisture measurement")
    if request.target_moisture_pct is None:
        missing.append("Crop- and stage-specific target moisture")
    if request.rainfall_mm_next_24h is None:
        missing.append("Local rainfall forecast")
    if request.growth_stage is None:
        missing.append("Crop growth stage")
    if missing:
        return IrrigationResponse(
            irrigation_status="Needs monitoring", soil_moisture=request.soil_moisture_pct,
            recommendation="Collect the missing crop and field measurements before deciding whether or how much to irrigate.",
            data_quality="insufficient" if request.soil_moisture_pct is None or request.target_moisture_pct is None else "partial",
            missing_information=missing,
        )
    moisture = request.soil_moisture_pct
    target = request.target_moisture_pct
    rain = request.rainfall_mm_next_24h
    if moisture < target:
        status = "Check irrigation plan"
        advice = ("Soil moisture is below the target supplied for this crop and growth stage. Check the field and local irrigation plan. "
                  "Rain is forecast, so reassess before watering." if rain > 0 else
                  "Soil moisture is below the target supplied for this crop and growth stage. Check the field and follow the local irrigation plan.")
    else:
        status = "No immediate action indicated"
        advice = "The supplied soil reading is at or above the target. Recheck the sensor and field before the next irrigation decision."
    return IrrigationResponse(
        irrigation_status=status, soil_moisture=moisture, recommendation=advice,
        data_quality="sufficient", missing_information=[],
    )
