# import pyttsx3
# import tempfile
# import os

# engine = pyttsx3.init()

# def text_to_speech(text: str) -> bytes:
#     with tempfile.NamedTemporaryFile(delete=False, suffix=".wav") as tmp:
#         tmp_path = tmp.name

#     engine.save_to_file(text, tmp_path)
#     engine.runAndWait()

#     with open(tmp_path, "rb") as f:
#         audio_bytes = f.read()

#     os.remove(tmp_path)
#     return audio_bytes

# audio = text_to_speech("Hello, this is a local text to speech test.")
# with open("output.wav", "wb") as f:
#     f.write(audio)





from google.cloud import texttospeech
import os

client = texttospeech.TextToSpeechClient()

def text_to_speech(text: str, language: str = "English") -> bytes:
    """
    Convert input text to speech using Google Cloud TTS
    language: "English" or "Urdu"
    Returns WAV audio bytes
    """
    language_map = {
        "English": "en-US",
        "Urdu": "ur-PK"
    }
    lang_code = language_map.get(language, "en-US")


    synthesis_input = texttospeech.SynthesisInput(text=text)

    voice = texttospeech.VoiceSelectionParams(
        language_code=lang_code,
        ssml_gender=texttospeech.SsmlVoiceGender.NEUTRAL
    )


    audio_config = texttospeech.AudioConfig(
        audio_encoding=texttospeech.AudioEncoding.LINEAR16
    )

    response = client.synthesize_speech(
        input=synthesis_input,
        voice=voice,
        audio_config=audio_config
    )

    return response.audio_content



# text = "Hello, this is a test in English."
# audio = text_to_speech(text, language="English")
# with open("output_english.wav", "wb") as f:
#         f.write(audio)

# urdu_text = "ہیلو، یہ اردو میں ایک ٹیسٹ ہے۔"
# audio_urdu = text_to_speech(urdu_text, language="Urdu")
# with open("output_urdu.wav", "wb") as f:
#     f.write(audio_urdu)

# print("Audio saved for both English and Urdu!")

