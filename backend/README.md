# SnapCal Backend

Minimal FastAPI service that accepts OCR text and returns structured calendar events.

## Setup

```sh
cd backend
uv sync
```

Create a local `.env` file:

```sh
cp .env.example .env
```

Set one provider key in `.env`:

```dotenv
LLM_PROVIDER=openai
OPENAI_API_KEY=...
MODEL_NAME=gpt-4.1-mini
```

For Anthropic, use `LLM_PROVIDER=anthropic`, `ANTHROPIC_API_KEY=...`, and a Claude model name.

## Run Locally

```sh
uv run uvicorn main:app --reload --host 127.0.0.1 --port 8000
```

Health check:

```sh
curl http://127.0.0.1:8000/health
```

Parse events:

```sh
curl -X POST http://127.0.0.1:8000/parse-events \
  -H "Content-Type: application/json" \
  -d '{
    "target_person": "Miranda",
    "ocr_text": "March 2026\n17\n7:30AM-Ana, Melanie\n8:00AM-Miranda"
  }'
```

Response shape:

```json
{
  "events": [
    {
      "title": "Work",
      "date": "2026-03-17",
      "start_time": "08:00",
      "end_time": null,
      "is_all_day": false,
      "location": null,
      "notes": "8:00AM-Miranda"
    }
  ]
}
```
