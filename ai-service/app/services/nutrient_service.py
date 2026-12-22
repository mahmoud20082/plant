from app.models.nutrient_model import nutrient_model


def nutrient_status() -> dict:
    return {"available": nutrient_model.available, "status": nutrient_model.status}
