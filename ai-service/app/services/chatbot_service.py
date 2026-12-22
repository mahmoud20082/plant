from __future__ import annotations

import asyncio
import json
from app.core.config import settings
from app.schemas.prediction import ChatRequest


SYSTEM = """You are FarmMind, a cautious agricultural information assistant. Respond in the requested language (Arabic or English) using clear, simple wording. Use only facts supplied in the user's context; do not invent weather, soil measurements, crop symptoms, or field conditions. Ask concise follow-up questions when important facts are missing. Never present image model output as a confirmed diagnosis, never prescribe a pesticide or dosage, and do not invent fertilizer rates. Explain uncertainty and advise a local agronomist or soil laboratory when needed. You do not replace a qualified agricultural specialist."""


def _prompt(request: ChatRequest) -> str:
    context = request.context.model_dump(exclude_none=True)
    history = "\\n".join(f"{m.role}: {m.content}" for m in request.conversation_history)
    return (
        f"Language: {request.language}\\n"
        f"Context provided by the backend: {json.dumps(context, ensure_ascii=False)}\\n"
        f"Conversation history:\\n{history or '(none)'}\\n"
        f"Farmer question: {request.message}\\n"
        "Answer the question, then provide up to three short suggested follow-up questions in the same language."
    )


def _ask_gemini(request: ChatRequest) -> str:
    from google import genai
    with genai.Client(api_key=settings.gemini_api_key) as client:
        interaction = client.interactions.create(
            model=settings.gemini_model,
            system_instruction=SYSTEM,
            input=_prompt(request),
            generation_config={"temperature": 0.25, "max_output_tokens": 800},
        )
        return (interaction.output_text or "").strip()


async def answer(request: ChatRequest) -> str:
    return await asyncio.to_thread(_ask_gemini, request)
