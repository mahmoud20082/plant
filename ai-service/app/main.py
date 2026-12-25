from __future__ import annotations

import asyncio
import logging
import os
from contextlib import asynccontextmanager

# Avoid indefinite Hugging Face metadata/download waits when the device is offline.
os.environ.setdefault("HF_HUB_ETAG_TIMEOUT", "10")
os.environ.setdefault("HF_HUB_DOWNLOAD_TIMEOUT", "45")

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.encoders import jsonable_encoder
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from starlette.exceptions import HTTPException as StarletteHTTPException

from app.api.routes import chatbot, disease_detection, fertilizer, health, irrigation, nutrient_analysis, yield_prediction
from app.core.config import settings
from app.core.logging_config import configure_logging
from app.models.disease_model import disease_classifier
from app.services.yield_service import yield_model

logger = logging.getLogger(__name__)


@asynccontextmanager
async def lifespan(application: FastAPI):
    configure_logging(settings.log_level)
    logger.info("Starting %s environment=%s", settings.service_name, settings.environment)
    if settings.auto_load_models and settings.disease_model_backend != "gemini":
        await asyncio.gather(
            asyncio.to_thread(disease_classifier.load_once),
            asyncio.to_thread(yield_model.load_once),
        )
    elif settings.auto_load_models:
        await asyncio.to_thread(disease_classifier.load_once)
        await asyncio.to_thread(yield_model.load_once)
    yield
    logger.info("Stopping %s", settings.service_name)


app = FastAPI(
    title=settings.service_name,
    version="2.0.0",
    description="FarmMind AI inference and cautious agricultural recommendations. No user/farm database is stored here.",
    lifespan=lifespan,
)
origins = [value.strip() for value in os.getenv(
    "CORS_ORIGINS", "http://localhost:5173,http://127.0.0.1:5173,http://localhost:8080,http://127.0.0.1:8080"
).split(",") if value.strip()]
app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_methods=["GET", "POST"],
    allow_headers=["Authorization", "Content-Type", "X-FarmMind-Service-Token"],
)


@app.exception_handler(StarletteHTTPException)
async def http_error(_request: Request, exc: StarletteHTTPException):
    detail = exc.detail
    return JSONResponse(status_code=exc.status_code, content={"success": False, "detail": detail})


@app.exception_handler(RequestValidationError)
async def validation_error(_request: Request, exc: RequestValidationError):
    return JSONResponse(status_code=422, content={"success": False, "detail": jsonable_encoder(exc.errors())})


@app.exception_handler(Exception)
async def unexpected_error(request: Request, exc: Exception):
    logger.exception("Unhandled request error path=%s", request.url.path)
    return JSONResponse(status_code=500, content={"success": False, "detail": {"error": "Internal AI service error"}})


app.include_router(health.router)
app.include_router(disease_detection.router)
app.include_router(nutrient_analysis.router)
app.include_router(chatbot.router)
app.include_router(yield_prediction.router)
app.include_router(fertilizer.router)
app.include_router(irrigation.router)
