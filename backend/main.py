from __future__ import annotations

import json
import logging
import os
import re
from dataclasses import dataclass
from datetime import date as date_type
from datetime import time as time_type
from pathlib import Path
from typing import Any, Dict, List, Optional

import httpx
import uvicorn
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field, ValidationError, field_validator, model_validator


ENV_PATH = Path(__file__).with_name(".env")
PROMPT_PATH = Path(__file__).with_name("prompt.txt")
DEFAULT_TIMEOUT_SECONDS = 30.0
DEFAULT_MAX_OUTPUT_TOKENS = 1200

load_dotenv(ENV_PATH)


class ParseEventsRequest(BaseModel):
    ocr_text: str = Field(..., min_length=1, max_length=50_000)
    target_person: str = Field(..., min_length=1, max_length=200)

    @field_validator("ocr_text", "target_person")
    @classmethod
    def strip_required_text(cls, value: str) -> str:
        value = value.strip()
        if not value:
            raise ValueError("must not be blank")
        return value


class CalendarEvent(BaseModel):
    title: str = "Work"
    date: Optional[str] = None
    start_time: Optional[str] = None
    end_time: Optional[str] = None
    is_all_day: bool = False
    location: Optional[str] = None
    notes: Optional[str] = None

    @field_validator("title", mode="before")
    @classmethod
    def normalize_title(cls, value: Any) -> str:
        if value is None:
            return "Work"
        if not isinstance(value, str):
            raise ValueError("title must be a string")
        return value.strip() or "Work"

    @field_validator("date", "start_time", "end_time", "location", "notes", mode="before")
    @classmethod
    def normalize_optional_string(cls, value: Any) -> Optional[str]:
        if value is None:
            return None
        if not isinstance(value, str):
            raise ValueError("field must be a string or null")
        stripped = value.strip()
        return stripped or None

    @field_validator("date")
    @classmethod
    def normalize_date(cls, value: Optional[str]) -> Optional[str]:
        if value is None:
            return None
        try:
            return date_type.fromisoformat(value).isoformat()
        except ValueError:
            return None

    @field_validator("start_time", "end_time")
    @classmethod
    def normalize_time(cls, value: Optional[str]) -> Optional[str]:
        if value is None:
            return None

        match = re.fullmatch(r"(\d{1,2}):(\d{2})(?::\d{2})?", value)
        if not match:
            return None

        hour = int(match.group(1))
        minute = int(match.group(2))
        try:
            return time_type(hour=hour, minute=minute).strftime("%H:%M")
        except ValueError:
            return None

    @model_validator(mode="after")
    def normalize_all_day(self) -> "CalendarEvent":
        if self.start_time or self.end_time:
            self.is_all_day = False
        elif self.date:
            self.is_all_day = True
        return self


class ParseEventsResponse(BaseModel):
    events: List[CalendarEvent]


class LLMResponseError(Exception):
    pass


@dataclass(frozen=True)
class Settings:
    llm_provider: str
    model_name: str
    openai_api_key: Optional[str]
    anthropic_api_key: Optional[str]
    api_host: str
    api_port: int
    log_level: str
    allowed_origins: List[str]


def load_settings() -> Settings:
    openai_key = os.getenv("OPENAI_API_KEY")
    anthropic_key = os.getenv("ANTHROPIC_API_KEY")
    provider = os.getenv("LLM_PROVIDER", "").strip().lower()

    if not provider:
        provider = "openai" if openai_key else "anthropic" if anthropic_key else "openai"

    model_name = os.getenv("MODEL_NAME", "").strip()
    if not model_name:
        model_name = "gpt-4.1-mini" if provider == "openai" else "claude-3-5-haiku-latest"

    origins = [
        origin.strip()
        for origin in os.getenv("ALLOWED_ORIGINS", "").split(",")
        if origin.strip()
    ]

    return Settings(
        llm_provider=provider,
        model_name=model_name,
        openai_api_key=openai_key,
        anthropic_api_key=anthropic_key,
        api_host=os.getenv("API_HOST", "127.0.0.1"),
        api_port=int(os.getenv("API_PORT", "8000")),
        log_level=os.getenv("LOG_LEVEL", "INFO").upper(),
        allowed_origins=origins,
    )


settings = load_settings()
logging.basicConfig(level=settings.log_level)
logger = logging.getLogger("snapcal")

app = FastAPI(title="SnapCal API", version="0.1.0")

if settings.allowed_origins:
    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.allowed_origins,
        allow_methods=["POST", "GET"],
        allow_headers=["*"],
    )


@app.get("/health")
async def health() -> Dict[str, str]:
    return {"status": "ok"}


@app.post("/parse-events", response_model=ParseEventsResponse)
async def parse_events(request: ParseEventsRequest) -> ParseEventsResponse:
    prompt = PROMPT_PATH.read_text(encoding="utf-8")
    user_message = build_user_message(request)

    try:
        model_output = await call_llm(prompt, user_message, settings)
        events = parse_model_events(model_output)
        return ParseEventsResponse(events=events)
    except ValueError as error:
        raise HTTPException(status_code=500, detail=str(error)) from error
    except httpx.TimeoutException as error:
        raise HTTPException(status_code=504, detail="The LLM provider timed out.") from error
    except httpx.HTTPStatusError as error:
        status_code = error.response.status_code
        logger.warning("LLM provider returned HTTP %s: %s", status_code, error.response.text)
        raise HTTPException(
            status_code=502,
            detail=f"The LLM provider returned HTTP {status_code}.",
        ) from error
    except httpx.HTTPError as error:
        logger.warning("LLM provider request failed: %s", error)
        raise HTTPException(status_code=502, detail="The LLM provider request failed.") from error
    except LLMResponseError as error:
        logger.warning("Malformed LLM response: %s", error)
        raise HTTPException(status_code=502, detail=str(error)) from error


def build_user_message(request: ParseEventsRequest) -> str:
    return (
        f'TARGET_PERSON: "{request.target_person}"\n\n'
        "OCR_TEXT:\n"
        f"{request.ocr_text}"
    )


async def call_llm(prompt: str, user_message: str, current_settings: Settings) -> str:
    provider = current_settings.llm_provider

    if provider == "openai":
        return await call_openai(prompt, user_message, current_settings)
    if provider == "anthropic":
        return await call_anthropic(prompt, user_message, current_settings)

    raise ValueError("LLM_PROVIDER must be either 'openai' or 'anthropic'.")


async def call_openai(prompt: str, user_message: str, current_settings: Settings) -> str:
    if not current_settings.openai_api_key:
        raise ValueError("OPENAI_API_KEY is required when LLM_PROVIDER=openai.")

    payload = {
        "model": current_settings.model_name,
        "instructions": prompt,
        "input": user_message,
        "max_output_tokens": DEFAULT_MAX_OUTPUT_TOKENS,
    }
    headers = {
        "Authorization": f"Bearer {current_settings.openai_api_key}",
        "Content-Type": "application/json",
    }

    async with httpx.AsyncClient(timeout=DEFAULT_TIMEOUT_SECONDS) as client:
        response = await client.post(
            "https://api.openai.com/v1/responses",
            headers=headers,
            json=payload,
        )
        response.raise_for_status()
        return extract_openai_text(response.json())


def extract_openai_text(data: Dict[str, Any]) -> str:
    output_text = data.get("output_text")
    if isinstance(output_text, str) and output_text.strip():
        return output_text

    chunks: List[str] = []
    for item in data.get("output", []):
        if not isinstance(item, dict):
            continue
        for content in item.get("content", []):
            if not isinstance(content, dict):
                continue
            text = content.get("text")
            if isinstance(text, str):
                chunks.append(text)

    text = "".join(chunks).strip()
    if not text:
        raise LLMResponseError("The OpenAI response did not contain text output.")
    return text


async def call_anthropic(prompt: str, user_message: str, current_settings: Settings) -> str:
    if not current_settings.anthropic_api_key:
        raise ValueError("ANTHROPIC_API_KEY is required when LLM_PROVIDER=anthropic.")

    payload = {
        "model": current_settings.model_name,
        "max_tokens": DEFAULT_MAX_OUTPUT_TOKENS,
        "system": prompt,
        "messages": [{"role": "user", "content": user_message}],
    }
    headers = {
        "x-api-key": current_settings.anthropic_api_key,
        "anthropic-version": "2023-06-01",
        "Content-Type": "application/json",
    }

    async with httpx.AsyncClient(timeout=DEFAULT_TIMEOUT_SECONDS) as client:
        response = await client.post(
            "https://api.anthropic.com/v1/messages",
            headers=headers,
            json=payload,
        )
        response.raise_for_status()
        return extract_anthropic_text(response.json())


def extract_anthropic_text(data: Dict[str, Any]) -> str:
    chunks: List[str] = []
    for content in data.get("content", []):
        if isinstance(content, dict) and isinstance(content.get("text"), str):
            chunks.append(content["text"])

    text = "".join(chunks).strip()
    if not text:
        raise LLMResponseError("The Anthropic response did not contain text output.")
    return text


def parse_model_events(model_output: str) -> List[CalendarEvent]:
    try:
        parsed = json.loads(strip_markdown_fences(model_output))
    except json.JSONDecodeError as error:
        raise LLMResponseError("The LLM response was not valid JSON.") from error

    if isinstance(parsed, dict) and "events" in parsed:
        parsed = parsed["events"]

    if not isinstance(parsed, list):
        raise LLMResponseError("The LLM response was not a JSON array.")

    try:
        response = ParseEventsResponse(events=parsed)
    except ValidationError as error:
        raise LLMResponseError("The LLM response did not match the event schema.") from error

    return deduplicate_events(response.events)


def strip_markdown_fences(text: str) -> str:
    stripped = text.strip()
    if not stripped.startswith("```"):
        return stripped

    lines = stripped.splitlines()
    if lines and lines[0].startswith("```"):
        lines = lines[1:]
    if lines and lines[-1].strip() == "```":
        lines = lines[:-1]
    return "\n".join(lines).strip()


def deduplicate_events(events: List[CalendarEvent]) -> List[CalendarEvent]:
    seen = set()
    deduped: List[CalendarEvent] = []

    for event in events:
        key = event.model_dump_json()
        if key in seen:
            continue
        seen.add(key)
        deduped.append(event)

    return deduped


if __name__ == "__main__":
    uvicorn.run("main:app", host=settings.api_host, port=settings.api_port, reload=True)
