"""Compatibility import for the existing `uvicorn main:app` run command."""
from app.main import app

__all__ = ["app"]
