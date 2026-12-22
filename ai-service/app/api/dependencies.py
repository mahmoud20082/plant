import hmac
from typing import Annotated
from fastapi import Header, HTTPException
from app.core.config import settings


def require_service_auth(token: Annotated[str | None, Header(alias="X-FarmMind-Service-Token")] = None) -> None:
    expected = settings.internal_api_token
    if expected and not hmac.compare_digest(token or "", expected):
        raise HTTPException(status_code=401, detail={"error": "Invalid internal service credentials"})
