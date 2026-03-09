from fastapi import FastAPI, UploadFile, File, Form
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
from pathlib import Path
import tempfile
import json
import os
import base64
from dotenv import load_dotenv

# Load environment variables BEFORE importing modules that use them
load_dotenv(dotenv_path="../.env")

from analyzer import analyze_sign_language
from tss import text_to_speech

app = FastAPI(title="MuteMate Backend")

# Allow Flutter (desktop / web / emulator) to reach this API
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

# Serve lecture videos as static files so Flutter web can stream them via HTTP.
# Use pathlib.Path(__file__).resolve() to get the true absolute path regardless
# of how uvicorn resolves __file__ at startup.
_lectures_dir = (Path(__file__).resolve().parent / ".." / ".." / ".." / "assets" / "lectures").resolve()
print(f"[lectures] Looking for lectures at: {_lectures_dir}")
if _lectures_dir.is_dir():
    app.mount("/lectures", StaticFiles(directory=str(_lectures_dir)), name="lectures")
    print(f"[lectures] Serving {len(list(_lectures_dir.glob('*.mp4')))} videos OK")
else:
    print(f"[lectures] WARNING: directory not found — videos will not stream")


@app.get("/health")
async def health():
    return {"status": "ok"}


@app.post("/analyze")
async def analyze(
    video: UploadFile = File(...),
    language: str = Form("English"),
):
    language = language.strip().capitalize()  # "urdu" → "Urdu"
    print(f"[/analyze] language={language}, filename={video.filename}, "
          f"content_type={video.content_type}")

    video_bytes = await video.read()
    print(f"[/analyze] video size = {len(video_bytes)} bytes")

    # ── Step 1: Gemini analysis ────────────────────────────────────────────
    try:
        analysis_result = analyze_sign_language(
            video_bytes=video_bytes,
            language=language,
        )
    except Exception as e:
        print(f"[/analyze] Gemini error: {e}")
        return JSONResponse(status_code=500, content={"error": f"Gemini error: {str(e)}"})

    print(f"[/analyze] cleaned analysis: {analysis_result[:300]}")

    # ── Step 2: Parse JSON ─────────────────────────────────────────────────
    try:
        analysis_json = json.loads(analysis_result)
    except json.JSONDecodeError as e:
        print(f"[/analyze] JSON parse error: {e}\nRaw: {analysis_result}")
        return JSONResponse(
            status_code=500,
            content={"error": f"Could not parse Gemini response as JSON. Raw: {analysis_result[:200]}"},
        )

    translated_text = analysis_json.get("translated_text", "").strip()
    reasoning = analysis_json.get("reasoning", "").strip()

    if not translated_text:
        return JSONResponse(
            status_code=400,
            content={"error": "Gemini returned empty translated_text"},
        )

    print(f"[/analyze] translated_text: {translated_text}")

    # ── Step 3: Text-to-speech ─────────────────────────────────────────────
    try:
        audio_bytes = text_to_speech(translated_text, language=language)
    except Exception as e:
        print(f"[/analyze] TTS error: {e}")
        # Return translation without audio rather than failing completely
        return JSONResponse({
            "translated_text": translated_text,
            "reasoning": reasoning,
            "audio_base64": None,
            "language": language,
            "tts_error": str(e),
        })

    audio_base64 = base64.b64encode(audio_bytes).decode("utf-8")

    # Keep temp file for Streamlit backward compatibility
    with tempfile.NamedTemporaryFile(delete=False, suffix=".wav") as tmp:
        tmp.write(audio_bytes)
        audio_path = tmp.name

    return JSONResponse({
        "translated_text": translated_text,
        "reasoning": reasoning,
        "audio_base64": audio_base64,
        "audio_path": audio_path,
        "language": language,
    })
