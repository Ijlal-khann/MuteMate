# ASL Sign Language Detector — Phase 1 (Static Signs)

Real-time American Sign Language static sign recognition using **MediaPipe** hand landmarks + a **scikit-learn MLP Neural Network**.

## Classes (75 total)
| Category | Signs |
|---|---|
| Letters | A–Z (26) |
| Digits | 0–9 (10) |
| Words | angry, apple, book, bread, come, cookie, dad, drink, eat, friend, give, go, goodbye, happy, hello, help, home, i, love, milk, mom, more, no, outside, play, please, sad, scared, school, sleep, sorry, stop, thank_you, tired, want, wash, water, yes, you (39) |

---

## Setup

```bash
pip install -r requirements.txt
```

The MediaPipe HandLandmarker model is bundled at `mp_models/hand_landmarker.task` (already downloaded). If missing, fetch it from:
<https://storage.googleapis.com/mediapipe-models/hand_landmarker/hand_landmarker/float16/latest/hand_landmarker.task>

---

## Step 1 — Collect Training Data

```bash
python collect_data.py
```

- The webcam opens and walks you through each sign one by one.
- **Show the hand sign** on screen, then press **SPACE** to start capturing.
- 100 samples are auto-captured per sign (takes ~5 seconds per sign).
- Press **S** to skip a sign, **Q** to quit and save progress.
- Data is saved incrementally to `data/landmarks.csv` — you can resume any time.

**Resume from where you left off:**
```bash
python collect_data.py --start_idx 20
```

**Recollect a single sign:**
```bash
python collect_data.py --class_name hello
```

---

## Step 2 — Train the Model

```bash
python train_model.py
```

- Reads `data/landmarks.csv`.
- Trains a 4-layer Dense NN with dropout and early stopping.
- Saves `models/asl_model.pkl`, `models/scaler.pkl`, and `models/label_encoder.pkl`.
- Generates `models/training_plot.png` showing the training loss curve.

Expected accuracy with 100 samples/class: **90–97%** validation accuracy.

---

## Step 3 — Run the Detector

```bash
python detect.py
```

| Key | Action |
|---|---|
| **Q** | Quit |
| **S** | Toggle sentence-building mode |
| **C** | Clear current sentence |
| **Backspace** | Remove last word from sentence |

In **sentence mode**, hold a sign steady for 1.5 seconds and it gets appended to the sentence at the bottom of the screen.

---

## Project Structure

```
Sign_to_speech/
├── config.py          # Class labels & paths
├── hand_utils.py      # MediaPipe HandLandmarker wrapper + helpers
├── collect_data.py    # Webcam data collection
├── train_model.py     # Model training (sklearn MLPClassifier)
├── detect.py          # Real-time detection
├── data/
│   └── landmarks.csv  # Collected training data
├── models/
│   ├── asl_model.pkl
│   ├── scaler.pkl
│   ├── label_encoder.pkl
│   └── training_plot.png
├── mp_models/
│   └── hand_landmarker.task   # MediaPipe hand model
└── requirements.txt
```

---

## How It Works

1. **MediaPipe** detects 21 hand landmarks (x, y, z) in each frame.
2. Landmarks are **normalized** relative to the wrist and hand scale — making the model position and size invariant.
3. The 63-feature vector is fed into a **Dense NN** that outputs a probability over 75 classes.
4. Predictions above **70% confidence** are displayed with the class name and a confidence bar.
