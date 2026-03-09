import streamlit as st
import requests


st.set_page_config(page_title="MuteMate", layout="centered")
st.title("🤟 Sign Language → Speech")


language = st.radio("Choose language for output:", ("English", "Urdu"))

uploaded_video = st.file_uploader(
    "Upload a sign language video",
    type=["mp4", "mov", "avi"]
)

if uploaded_video:
    st.video(uploaded_video)

    if st.button("Translate"):
        with st.spinner("Analyzing video and generating audio..."):
            # Send video to backend
            files = {
                "video": (
                    uploaded_video.name,
                    uploaded_video.getvalue(),
                    "video/mp4"
                )
            }

         
            data = {"language": language.lower()}  
            res = requests.post(
                "http://localhost:8008/analyze",
                files=files,
                data=data
            )

        if res.status_code == 200:
            response_data = res.json()

           
            st.subheader("📝 Translated Text")
            st.write(response_data["translated_text"])

            st.subheader("🧠 Reasoning")
            st.write(response_data["reasoning"])

            st.subheader("🔊 Audio Output")
            with open(response_data["audio_path"], "rb") as f:
                st.audio(f.read(), format="audio/wav")

        else:
            st.error("Backend error occurred")
