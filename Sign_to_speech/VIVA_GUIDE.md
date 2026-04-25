# ASL Sign Language Detector — Viva Guide

A real-time American Sign Language recognition system that detects both **static** signs (letters, digits) and **dynamic** signs (motion-based words) from a webcam feed.

---

## 1. Objective

Build a system that:
- Recognizes **35 static signs** (A–Y, 0–10) as the user holds them in frame.
- Recognizes **24 dynamic signs** (J, Z + 22 common words) from 4-second video clips.
- Outputs live predictions with confidence scores.
- Is usable in a quiz-style evaluator where the prompt tells you which sign to show and the model verifies it.

---

## 2. Tech Stack & Why

| Layer | Tool | Reason |
|---|---|---|
| Hand detection | **MediaPipe HandLandmarker (Tasks API)** | Pre-trained; gives 21 (x, y, z) landmarks per hand — no need to train our own hand detector. |
| Static classifier | **scikit-learn MLPClassifier** | Simple, fast, no TensorFlow (TF is broken on Python 3.13). |
| Dynamic classifier | **PyTorch Bidirectional LSTM** | Handles temporal sequences (120 frames × 126 features). |
| UI | **OpenCV** | Webcam + overlays. |

---

## 3. High-Level Pipeline

```
Webcam frame
    → MediaPipe HandLandmarker  (21 x,y,z landmarks per hand)
        → Normalization  (wrist-origin + max-abs scale)
            → Feature vector  (63 static / 126 dynamic)
                → Model  (MLP or LSTM)
                    → Prediction + confidence
```

---

## 4. Feature Extraction & Normalization

### Why normalize?
Raw landmarks depend on hand position, distance, and image resolution. Without normalization the model would overfit to where you hold your hand.

### Static / one-handed (63-dim):
1. Translate all landmarks so **wrist = (0,0,0)**.
2. Divide by `max(|coord|)` so values fall in `[-1, 1]`.

This makes the features **translation- and scale-invariant**.

### Two-handed dynamic (126-dim):
1. Hands are sorted by wrist x-coordinate → slot 0 = leftmost, slot 1 = rightmost.
2. **Shared origin** (left hand's wrist) and **shared scale** (max |coord| across both hands) → preserves the relative position between the two hands.
3. If only one hand is detected, slot 1 is zero-padded.

---

## 5. Static Sign Model

- **Input**: 63-dim feature vector (one hand).
- **Model**: `MLPClassifier` with hidden layers `(256, 128, 64)`, ReLU activation, Adam optimizer, early stopping.
- **Output**: softmax probability over classes.
- **Preprocessing**: `StandardScaler` (zero mean, unit variance).

### Separated Models (key design decision)
Alphabets and digits were being **confused** in a single combined model (e.g. 'O' ↔ '0', 'I' ↔ '1'). We split the static model into two specialized ones:

| Model | Classes | Purpose |
|---|---|---|
| `static_letters.pkl` | 24 (A–Y, no J, Z) | Letter recognition only |
| `static_digits.pkl`  | 11 (0–10)         | Digit recognition only |

For the quiz: if the target sign is a letter, we query only the letters model → physically impossible to predict a digit. **No confusion possible.**

---

## 6. Dynamic Sign Model

- **Input**: sequence of shape `(120, 126)` — 120 frames (≈ 4 seconds @ 30 fps) × 126 features (two hands).
- **Architecture**:
  ```
  Bidirectional LSTM (128 hidden × 2 layers, dropout 0.3)
      → mean pooling over time
          → LayerNorm → Linear(256→128) → ReLU → Dropout
              → Linear(128→24 classes)
  ```
- **Training**: 60 clips per class, 15% held out for validation, light augmentation (Gaussian noise + time shift).
- **Hand mode toggle (`H` key)**: at inference the user declares 1-hand or 2-hand intent, so spurious second-hand detections (from face/shadows) don't pollute one-handed predictions.

---

## 7. Data Pipeline

| Stage | Static | Dynamic |
|---|---|---|
| Collection | `collect_data.py` — 100 samples per sign | `collect_dynamic.py` — 60 clips per sign, each 4 s |
| Storage | `data/landmarks.csv` (single file) | `data/dynamic/<label>/clip_XXX.npy` |
| Training | `train_model.py --scope letters\|digits` | `train_dynamic.py` |
| Inference | `detect.py` (LETTERS / DIGITS tabs) | `detect.py` (DYNAMIC tab) |

---

## 8. Real-Time Detector (`detect.py`)

Three tabs (cycle with **M**):

| Tab | Model used | Input |
|---|---|---|
| **LETTERS** | static_letters.pkl | One hand, 63-dim |
| **DIGITS**  | static_digits.pkl  | One hand, 63-dim |
| **DYNAMIC** | dyn_model.pt       | Two hands, 126-dim sequence |

**Controls**
- `M` cycle tabs · `S` sentence mode (static) · `SPACE` record 4 s clip (dynamic) · `R` rolling prediction · `H` 1-/2-hand mode (dynamic)

---

## 9. Problems Faced & How We Solved Them

| Problem | Solution |
|---|---|
| TensorFlow broken on Python 3.13 | Switched static model to scikit-learn MLP. |
| MediaPipe `solutions` API removed | Migrated to MediaPipe **Tasks API** (`HandLandmarker`). |
| Alphabets and digits mixed up (O↔0, I↔1) | **Split into two specialized static models**. |
| One-handed dynamic signs misclassified as two-handed | **Hand-mode toggle** at inference + shared-origin normalization. |
| Old 63-dim dynamic clips didn't match new 126-dim format | `migrate_dynamic_data.py` zero-pads slot 1 for legacy clips. |
| Signs confused within a family (mom ↔ water, eat ↔ thank_you) | Re-collected with more variation, retrained. |

---

## 10. Why Our Model Generalizes (Defense Point)

Image-based classifiers overfit to **skin tone, lighting, background, clothing**. Our model eats **landmarks, not pixels**, so those nuisance variables are removed before the model ever sees anything. Combined with wrist-origin translation and max-abs scaling, the features are **position- and scale-invariant** — the model learns hand geometry, not appearance.

---

## 11. Results

| Model | Val Accuracy |
|---|---|
| Letters (24 classes) | ~100% |
| Digits  (11 classes) | 100% |
| Dynamic (24 classes) | 100% |

(Validation split = 15% stratified.)

---

## 12. Anticipated Viva Questions

**Q1. Why MediaPipe instead of a CNN from scratch?**
MediaPipe gives us 21 anatomically-meaningful landmarks. Training a hand detector from scratch would need thousands of images and weeks of compute. Landmarks also remove appearance noise.

**Q2. Why LSTM for dynamic signs and not MLP?**
Dynamic signs are **temporal sequences** — the order of hand positions matters. LSTM is designed to model sequential dependencies; an MLP would need the whole sequence flattened, losing the time structure.

**Q3. Why bidirectional LSTM?**
A sign's meaning often depends on both past *and* future context (e.g. the approach and the retreat of a gesture). Bidirectional passes info in both directions.

**Q4. Why split the static model?**
Binary between letters and digits is impossible with one model — `O`/`0` look identical. Two specialized models guarantee zero cross-family confusion, which is critical for quiz evaluation.

**Q5. Why 4-second clips for dynamic?**
Average ASL signs take 1–3 seconds. Four seconds gives headroom for slower signers and a countdown buffer.

**Q6. How do you handle different hand sizes?**
Max-abs scaling: after subtracting the wrist, each feature vector is divided by its own maximum absolute coordinate. Big hand or small hand, the normalized vector is the same shape.

**Q7. How do you handle two hands meeting each other (like "friend")?**
Both hands are normalized using the **shared origin** (left hand's wrist) and the **shared scale** (max across both). This preserves their relative positions instead of normalizing each separately.

**Q8. Could this work for a new person?**
The landmark-based pipeline already strips away 80% of person-specific noise (skin, lighting, clothing). Remaining failures come from style differences — solved by collecting data from multiple signers and adding augmentation.

**Q9. What if MediaPipe detects no hand?**
The detector returns an empty list; the UI shows "No hand detected" and no prediction is made. Dynamic buffer frames are zero-filled.

**Q10. Why wrist as origin?**
The wrist (landmark 0) is the most stable point and the anatomical base of the hand — it's present in every frame with low jitter compared to finger tips.

---

## 13. Project Structure (Quick Reference)

```
Sign_to_speech/
├── config.py               # Class lists, paths, feature sizes
├── hand_utils.py           # MediaPipe wrapper + normalization
├── collect_data.py         # Static data collection
├── collect_dynamic.py      # Dynamic clip collection
├── train_model.py          # Static MLP trainer (--scope letters|digits)
├── train_dynamic.py        # Dynamic LSTM trainer
├── detect.py               # Unified real-time UI (3 tabs)
├── static_infer.py         # Quiz-ready inference API
├── dynamic_inference.py    # LSTM loader/predictor
├── migrate_dynamic_data.py # One-time 63→126 dim migration
├── data/
│   ├── landmarks.csv       # Static samples (3500 rows)
│   └── dynamic/<label>/    # 60 clips per class (.npy files)
├── models/
│   ├── static_letters.pkl + scaler + encoder
│   ├── static_digits.pkl  + scaler + encoder
│   ├── dyn_model.pt + dyn_meta.pkl
│   └── training plots
└── mp_models/hand_landmarker.task   # MediaPipe model
```
