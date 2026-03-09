from google import genai
from google.genai import types
import os
import re

api_key = os.getenv("GEMINI_API_KEY")
if not api_key:
    raise ValueError("GEMINI_API_KEY environment variable not set")

client = genai.Client(api_key=api_key)

# These are the exact ASL signs taught in the MuteMate app.
# Gemini will match against these first before making a general guess.
KNOWN_SIGNS = [
    "me", "you", "friend",
    "happy", "bored", "shocked",
    "cat", "dog", "bird",
    "help", "please", "thank you",
    "bed", "orange", "glass",
]

CORE_PROMPT_TEMPLATE = """You are an expert American Sign Language (ASL) interpreter with deep knowledge of ASL hand shapes, movements, and non-manual markers.

IMPORTANT CONTEXT:
This video is from an ASL learning app called MuteMate. The signer is most likely performing one of these known ASL signs:
{known_signs_list}

Your PRIMARY task is to identify if the gesture in the video matches any of the known signs listed above.
- If it matches a known sign → return that sign as the translated_text.
- If it does not clearly match any known sign → interpret it as general ASL and describe what is being communicated.

ASL Recognition Guidelines:
- Pay close attention to: hand shape, palm orientation, location (relative to body), and movement.
- The "help" sign in ASL: one hand (fist with thumb up) placed on the other open palm, both move upward together.
- The "please" sign in ASL: flat hand rubbing in a circle on the chest.
- The "thank you" sign in ASL: flat hand starts at chin and moves forward/outward.
- The "friend" sign in ASL: index fingers hooked together and reversed.
- The "happy" sign in ASL: flat hand brushing upward on chest repeatedly.
- The "bored" sign in ASL: index finger twists against the side of the nose.
- The "shocked" sign in ASL: both hands fly up beside the face, mouth open.
- "me" in ASL: index finger points to self (chest).
- "you" in ASL: index finger points toward the other person.

Output language: {language}

Output rules (STRICT):
- Return ONLY a raw JSON object — no markdown, no code fences, no extra text.
- The JSON must have exactly two keys: "translated_text" and "reasoning".

Field rules:
- "translated_text": The single word or short phrase representing what sign was performed, in {language}.
- "reasoning": Briefly describe which hand shape, location, and movement you observed and why you matched it to this sign.

Hard constraint: You MUST always return a translated_text. Never return empty or refuse.
Example output: {{"translated_text": "Help", "reasoning": "The signer placed a thumbs-up fist onto an open palm and lifted both hands upward, which is the ASL sign for HELP."}}
"""


def _clean_json(raw: str) -> str:
    """Strip markdown code fences Gemini sometimes wraps around JSON."""
    raw = raw.strip()
    raw = re.sub(r"^```(?:json)?\s*", "", raw)
    raw = re.sub(r"\s*```$", "", raw)
    return raw.strip()


def analyze_sign_language(video_bytes: bytes, language: str = "English") -> str:
    """
    Takes video bytes containing an ASL sign.
    Returns a JSON string with translated_text and reasoning.
    """
    known_signs_list = "\n".join(f"  - {s}" for s in KNOWN_SIGNS)
    prompt = CORE_PROMPT_TEMPLATE.format(
        language=language,
        known_signs_list=known_signs_list,
    )

    parts: list[types.Part] = [
        types.Part(text=prompt),
        types.Part(
            inline_data=types.Blob(
                mime_type="video/mp4",
                data=video_bytes,
            )
        ),
    ]

    response = client.models.generate_content(
        model="gemini-2.0-flash",
        contents=parts,
    )

    raw = response.text.strip()
    print(f"[Gemini raw response]: {raw[:400]}")

    return _clean_json(raw)
