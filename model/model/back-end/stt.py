import whisper
import tempfile
import os

model = whisper.load_model("base")

def speech_to_text(audio_bytes: bytes) -> str:
    with tempfile.NamedTemporaryFile(delete=False, suffix=".wav") as tmp:
        tmp.write(audio_bytes)
        tmp_path = tmp.name

    result = model.transcribe(tmp_path)
    os.remove(tmp_path)

    return result["text"]

# import whisper
# model = whisper.load_model("base")
# result = model.transcribe("harvard.mp3")
# print(result["text"])