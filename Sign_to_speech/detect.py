"""
Unified real-time ASL detector with Letters / Digits / Dynamic sections.

Usage:
    python detect.py                 # opens with Letters section active
    python detect.py --mode digits   # start in Digits section
    python detect.py --mode dynamic  # start in Dynamic section

Global controls:
    M          - Cycle through sections (Letters -> Digits -> Dynamic -> ...)
    Q          - Quit
    C          - Clear sentence
    Backspace  - Remove last word

Static modes (Letters / Digits):
    - Per-frame prediction using a dedicated MLP classifier
    - Letters model only predicts A-Y, Digits model only predicts 0-10
    - S   toggle sentence mode (hold a sign for 1.5s to append)

Dynamic mode:
    - Rolling 4-second window of landmarks passed to the LSTM
    - SPACE  start a one-shot 4-second recording and predict once at the end
    - R      toggle continuous rolling prediction (predicts every N frames)
    - H      toggle hand mode: 1-HAND (for J, Z, hello, yes, no, ...) or
             2-HAND (for want, stop, help, goodbye, friend, play, go, school)
"""

import argparse
import collections
import os
import pickle
import time

import cv2
import numpy as np

from config import (
    DIGITS_ENCODER_PATH,
    DIGITS_MODEL_PATH,
    DIGITS_SCALER_PATH,
    FEATURE_SIZE,
    FEATURE_SIZE_DYNAMIC,
    LETTERS_ENCODER_PATH,
    LETTERS_MODEL_PATH,
    LETTERS_SCALER_PATH,
    NUM_LANDMARKS,
    SEQUENCE_LENGTH,
    TARGET_FPS,
)
from hand_utils import (
    HandDetector,
    draw_hands,
    normalize_landmarks,
    normalize_two_hands,
)

STATIC_CONF_THRESH = 0.55
SENTENCE_HOLD_SECS = 1.5
DYNAMIC_CONF_THRESH = 0.60
ROLLING_STRIDE = 15  # re-predict every N new frames when rolling mode is on

# ---------------- Drawing helpers ----------------

def draw_panel(img, x1, y1, x2, y2, color=(20, 20, 20), alpha=0.55):
    overlay = img.copy()
    cv2.rectangle(overlay, (x1, y1), (x2, y2), color, -1)
    cv2.addWeighted(overlay, alpha, img, 1 - alpha, 0, img)


def draw_conf_bar(frame, x, y, conf, w=220, h=14, thresh=0.7):
    cv2.rectangle(frame, (x, y), (x + w, y + h), (50, 50, 50), -1)
    bar_len = int(w * max(0.0, min(1.0, conf)))
    color = (0, 255, 80) if conf >= thresh else (0, 165, 255)
    cv2.rectangle(frame, (x, y), (x + bar_len, y + h), color, -1)
    cv2.rectangle(frame, (x, y), (x + w, y + h), (150, 150, 150), 1)


TAB_ORDER = [("LETTERS", "letters"), ("DIGITS", "digits"), ("DYNAMIC", "dynamic")]


def draw_tabs(frame, mode):
    tab_w = 130
    tab_h = 42
    x0 = 20
    y0 = 15

    for i, (label, key) in enumerate(TAB_ORDER):
        x1 = x0 + i * (tab_w + 8)
        y1 = y0
        x2 = x1 + tab_w
        y2 = y1 + tab_h
        active = (mode == key)

        bg = (60, 130, 60) if active else (40, 40, 40)
        fg = (0, 255, 120) if active else (180, 180, 180)
        cv2.rectangle(frame, (x1, y1), (x2, y2), bg, -1)
        cv2.rectangle(frame, (x1, y1), (x2, y2), fg, 2)
        size = cv2.getTextSize(label, cv2.FONT_HERSHEY_SIMPLEX, 0.65, 2)[0]
        tx = x1 + (tab_w - size[0]) // 2
        ty = y1 + (tab_h + size[1]) // 2
        cv2.putText(frame, label, (tx, ty), cv2.FONT_HERSHEY_SIMPLEX, 0.65, fg, 2)

    cv2.putText(frame, "[M] cycle mode",
                (x0 + len(TAB_ORDER) * (tab_w + 8) + 8, y0 + 28),
                cv2.FONT_HERSHEY_SIMPLEX, 0.5, (150, 150, 150), 1)


# ---------------- Static mode loop ----------------

class StaticSection:
    """
    Generic static-sign section. Used for both the letters-only and
    digits-only specialized models; pass the right model/scaler/encoder paths.
    """

    def __init__(self, name, model_path, scaler_path, encoder_path):
        self.name = name
        self.available = False
        self.clf = None
        self.scaler = None
        self.le = None

        self.sentence = []
        self.sentence_mode = False
        self.last_prediction = None
        self.hold_start = None
        self.word_appended = False

        if not (os.path.exists(model_path) and os.path.exists(scaler_path)
                and os.path.exists(encoder_path)):
            print(f"[{name}] model files missing. Run "
                  f"`python train_model.py --scope {name}` first.")
            return
        try:
            with open(model_path, "rb") as f:
                self.clf = pickle.load(f)
            with open(scaler_path, "rb") as f:
                self.scaler = pickle.load(f)
            with open(encoder_path, "rb") as f:
                self.le = pickle.load(f)
            self.available = True
            print(f"[{name}] model loaded. Classes: {list(self.le.classes_)}")
        except Exception as exc:
            print(f"[{name}] failed to load model: {exc}")

    def reset(self):
        self.last_prediction = None
        self.hold_start = None
        self.word_appended = False

    def handle_key(self, key):
        if key == ord("s"):
            self.sentence_mode = not self.sentence_mode
            print(f"[{self.name}] sentence mode: "
                  f"{'ON' if self.sentence_mode else 'OFF'}")
        elif key == ord("c"):
            self.sentence.clear()
        elif key == 8 and self.sentence:  # backspace
            self.sentence.pop()

    def predict(self, landmarks):
        """Return (label, confidence) or (None, 0.0)."""
        if not self.available or landmarks is None or len(landmarks) != NUM_LANDMARKS:
            return None, 0.0
        features = normalize_landmarks(landmarks).reshape(1, -1)
        features_scaled = self.scaler.transform(features)
        probs = self.clf.predict_proba(features_scaled)[0]
        idx = int(np.argmax(probs))
        return self.le.classes_[idx], float(probs[idx])

    def step(self, frame, landmarks):
        h, w = frame.shape[:2]

        if not self.available:
            draw_panel(frame, 0, 70, w, 200)
            cv2.putText(frame, f"{self.name.title()} model not trained yet.",
                        (20, 120), cv2.FONT_HERSHEY_SIMPLEX, 0.9, (100, 160, 255), 2)
            cv2.putText(frame, f"Run:  python train_model.py --scope {self.name}",
                        (20, 158), cv2.FONT_HERSHEY_SIMPLEX, 0.6, (200, 200, 200), 1)
            return

        prediction, confidence = self.predict(landmarks)

        if prediction is not None:
            if self.sentence_mode and confidence >= STATIC_CONF_THRESH:
                if prediction == self.last_prediction:
                    if (not self.word_appended and self.hold_start is not None
                            and (time.time() - self.hold_start) >= SENTENCE_HOLD_SECS):
                        self.sentence.append(prediction)
                        self.word_appended = True
                else:
                    self.last_prediction = prediction
                    self.hold_start = time.time()
                    self.word_appended = False
        else:
            self.reset()

        # Main prediction panel
        draw_panel(frame, 0, 70, w, 170)
        scope_label = f"[{self.name.upper()} only]"
        cv2.putText(frame, scope_label, (w - 240, 100),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.55, (150, 220, 255), 1)

        if prediction and confidence >= STATIC_CONF_THRESH:
            cv2.putText(frame, prediction.upper(), (20, 135),
                        cv2.FONT_HERSHEY_SIMPLEX, 2.2, (0, 255, 80), 3)
            cv2.putText(frame, f"{confidence * 100:.1f}%", (240, 135),
                        cv2.FONT_HERSHEY_SIMPLEX, 1.1, (200, 200, 200), 2)
            draw_conf_bar(frame, 20, 148, confidence, thresh=STATIC_CONF_THRESH)
        elif prediction:
            cv2.putText(frame,
                        f"{prediction}  (low: {confidence * 100:.0f}%)",
                        (20, 125), cv2.FONT_HERSHEY_SIMPLEX, 1.0, (0, 140, 255), 2)
        else:
            cv2.putText(frame, "No hand detected",
                        (20, 125), cv2.FONT_HERSHEY_SIMPLEX, 1.0, (100, 100, 100), 2)

        # Sentence mode status
        mode_color = (0, 255, 80) if self.sentence_mode else (80, 80, 80)
        cv2.putText(frame,
                    f"Sentence mode: {'ON' if self.sentence_mode else 'OFF'}  [S]",
                    (w - 330, 40), cv2.FONT_HERSHEY_SIMPLEX, 0.6, mode_color, 1)

        if (self.sentence_mode and self.last_prediction
                and not self.word_appended and self.hold_start is not None):
            progress = min(1.0, (time.time() - self.hold_start) / SENTENCE_HOLD_SECS)
            cv2.rectangle(frame, (20, 162), (20 + int(220 * progress), 170),
                          (0, 200, 255), -1)
            cv2.rectangle(frame, (20, 162), (240, 170), (100, 100, 100), 1)

        # Bottom sentence bar
        draw_panel(frame, 0, h - 70, w, h)
        sentence_text = " ".join(self.sentence) if self.sentence else "(sentence will appear here)"
        cv2.putText(frame, sentence_text, (15, h - 25),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.85, (255, 255, 255), 2)
        cv2.putText(frame, "S:sentence  C:clear  BkSp:del  M:mode  Q:quit",
                    (w - 430, h - 8), cv2.FONT_HERSHEY_SIMPLEX, 0.5, (150, 150, 150), 1)


# ---------------- Dynamic mode loop ----------------

class DynamicSection:
    def __init__(self):
        self.available = False
        self.predictor = None
        self.sentence = []
        self.buffer = collections.deque(maxlen=SEQUENCE_LENGTH)
        self.rolling = False
        self.last_pred_label = None
        self.last_pred_conf = 0.0
        self.frames_since_pred = 0
        self.recording = False
        self.rec_start = None
        self.rec_seq = None
        self.rec_idx = 0
        # One-handed signs (J, Z, hello, yes, etc.) were trained with slot 1
        # always zero. If a spurious second hand is detected at inference, the
        # features look two-handed and predictions go wrong. This toggle lets
        # the user declare their intent so we force the correct feature shape.
        self.hand_mode = "1-hand"  # "1-hand" | "2-hand"

        try:
            from dynamic_inference import DynamicPredictor
            if os.path.exists("models/dyn_model.pt"):
                self.predictor = DynamicPredictor()
                self.available = True
                print(f"[dynamic] model loaded. Classes: "
                      f"{len(self.predictor.classes_)}")
            else:
                print("[dynamic] No trained model yet. Run "
                      "`python train_dynamic.py`.")
        except Exception as exc:
            print(f"[dynamic] Failed to load model: {exc}")

    def reset(self):
        self.buffer.clear()
        self.last_pred_label = None
        self.last_pred_conf = 0.0
        self.frames_since_pred = 0
        self.recording = False
        self.rec_start = None
        self.rec_seq = None
        self.rec_idx = 0

    def handle_key(self, key):
        if not self.available:
            return
        if key == ord("r"):
            self.rolling = not self.rolling
            print(f"[dynamic] rolling prediction: "
                  f"{'ON' if self.rolling else 'OFF'}")
        elif key == ord("h"):
            self.hand_mode = "2-hand" if self.hand_mode == "1-hand" else "1-hand"
            self.buffer.clear()
            print(f"[dynamic] hand mode: {self.hand_mode}")
        elif key == ord(" "):
            self.recording = True
            self.rec_start = time.time()
            self.rec_seq = np.zeros(
                (SEQUENCE_LENGTH, self.predictor.feature_size), dtype=np.float32
            )
            self.rec_idx = 0
        elif key == ord("c"):
            self.sentence.clear()
        elif key == 8 and self.sentence:
            self.sentence.pop()

    def step(self, frame, hands):
        h, w = frame.shape[:2]

        if not self.available:
            draw_panel(frame, 0, 70, w, 200)
            cv2.putText(frame, "Dynamic model not trained yet.",
                        (20, 120), cv2.FONT_HERSHEY_SIMPLEX, 0.9, (100, 160, 255), 2)
            cv2.putText(frame, "1) python collect_dynamic.py",
                        (20, 155), cv2.FONT_HERSHEY_SIMPLEX, 0.6, (200, 200, 200), 1)
            cv2.putText(frame, "2) python train_dynamic.py",
                        (20, 180), cv2.FONT_HERSHEY_SIMPLEX, 0.6, (200, 200, 200), 1)
            return

        if self.hand_mode == "1-hand":
            active_hands = hands[:1] if hands else []
        else:
            active_hands = hands

        feat = normalize_two_hands(active_hands) if active_hands else np.zeros(
            self.predictor.feature_size, dtype=np.float32
        )

        if self.recording:
            elapsed = time.time() - self.rec_start
            frame_target = int(elapsed * TARGET_FPS)
            while self.rec_idx < min(frame_target, SEQUENCE_LENGTH):
                self.rec_seq[self.rec_idx] = feat
                self.rec_idx += 1

            cv2.circle(frame, (w - 60, 40), 14, (0, 0, 255), -1)
            cv2.putText(frame, "REC", (w - 105, 46),
                        cv2.FONT_HERSHEY_SIMPLEX, 0.7, (0, 0, 255), 2)
            prog = self.rec_idx / SEQUENCE_LENGTH
            cv2.rectangle(frame, (0, 68), (int(w * prog), 75), (0, 255, 80), -1)

            draw_panel(frame, 0, 80, w, 170)
            cv2.putText(frame, f"Recording clip... {self.rec_idx}/{SEQUENCE_LENGTH}",
                        (20, 125), cv2.FONT_HERSHEY_SIMPLEX, 0.9, (0, 255, 80), 2)
            cv2.putText(frame, f"{elapsed:.1f}s / 4.0s  -  Perform the sign",
                        (20, 155), cv2.FONT_HERSHEY_SIMPLEX, 0.6, (200, 200, 200), 1)

            if self.rec_idx >= SEQUENCE_LENGTH:
                label, conf, _probs = self.predictor.predict(self.rec_seq)
                self.last_pred_label = label
                self.last_pred_conf = conf
                if conf >= DYNAMIC_CONF_THRESH:
                    self.sentence.append(label)
                print(f"[dynamic] one-shot: {label}  ({conf*100:.1f}%)")
                self.recording = False
            return

        self.buffer.append(feat)
        self.frames_since_pred += 1
        if (self.rolling and len(self.buffer) == SEQUENCE_LENGTH
                and self.frames_since_pred >= ROLLING_STRIDE):
            seq = np.stack(list(self.buffer))
            label, conf, _probs = self.predictor.predict(seq)
            self.last_pred_label = label
            self.last_pred_conf = conf
            self.frames_since_pred = 0

        buf_pct = len(self.buffer) / SEQUENCE_LENGTH
        cv2.rectangle(frame, (0, 68), (int(w * buf_pct), 72),
                      (80, 160, 255), -1)

        draw_panel(frame, 0, 75, w, 175)
        if self.last_pred_label and self.last_pred_conf >= DYNAMIC_CONF_THRESH:
            cv2.putText(frame, self.last_pred_label.upper(), (20, 135),
                        cv2.FONT_HERSHEY_SIMPLEX, 1.8, (0, 255, 80), 3)
            cv2.putText(frame, f"{self.last_pred_conf * 100:.1f}%", (300, 135),
                        cv2.FONT_HERSHEY_SIMPLEX, 1.0, (200, 200, 200), 2)
            draw_conf_bar(frame, 20, 148, self.last_pred_conf,
                          thresh=DYNAMIC_CONF_THRESH)
        elif self.last_pred_label:
            cv2.putText(frame,
                        f"{self.last_pred_label}  (low: {self.last_pred_conf * 100:.0f}%)",
                        (20, 130), cv2.FONT_HERSHEY_SIMPLEX, 0.9, (0, 140, 255), 2)
        else:
            cv2.putText(frame, "Press SPACE to record a 4s clip",
                        (20, 130), cv2.FONT_HERSHEY_SIMPLEX, 0.8, (180, 180, 180), 2)

        roll_color = (0, 255, 80) if self.rolling else (80, 80, 80)
        cv2.putText(frame,
                    f"Rolling: {'ON' if self.rolling else 'OFF'}  [R]",
                    (w - 280, 40), cv2.FONT_HERSHEY_SIMPLEX, 0.6, roll_color, 1)
        hand_color = (120, 200, 255) if self.hand_mode == "1-hand" else (0, 255, 200)
        cv2.putText(frame,
                    f"Mode: {self.hand_mode.upper()}  [H]",
                    (w - 280, 62), cv2.FONT_HERSHEY_SIMPLEX, 0.55, hand_color, 1)
        cv2.putText(frame,
                    f"Buffer {len(self.buffer)}/{SEQUENCE_LENGTH}",
                    (w - 280, 82), cv2.FONT_HERSHEY_SIMPLEX, 0.5, (150, 150, 150), 1)

        draw_panel(frame, 0, h - 70, w, h)
        sentence_text = " ".join(self.sentence) if self.sentence else "(sentence will appear here)"
        cv2.putText(frame, sentence_text, (15, h - 25),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.85, (255, 255, 255), 2)
        cv2.putText(frame,
                    "SPACE:record  R:rolling  H:1/2-hand  C:clear  BkSp:del  M:mode  Q:quit",
                    (w - 620, h - 8), cv2.FONT_HERSHEY_SIMPLEX, 0.5, (150, 150, 150), 1)


# ---------------- Main ----------------

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--mode", choices=["letters", "digits", "dynamic"],
                        default="letters",
                        help="Start in which section")
    args = parser.parse_args()

    cap = cv2.VideoCapture(0)
    cap.set(cv2.CAP_PROP_FRAME_WIDTH, 1280)
    cap.set(cv2.CAP_PROP_FRAME_HEIGHT, 720)
    cap.set(cv2.CAP_PROP_FPS, TARGET_FPS)

    detector = HandDetector(num_hands=2,
                            min_detection_confidence=0.5,
                            min_tracking_confidence=0.5)

    sections = {
        "letters": StaticSection("letters",
                                 LETTERS_MODEL_PATH,
                                 LETTERS_SCALER_PATH,
                                 LETTERS_ENCODER_PATH),
        "digits": StaticSection("digits",
                                DIGITS_MODEL_PATH,
                                DIGITS_SCALER_PATH,
                                DIGITS_ENCODER_PATH),
        "dynamic": DynamicSection(),
    }

    mode_order = ["letters", "digits", "dynamic"]
    mode = args.mode
    print(f"\nActive section: {mode.upper()}   (press M to cycle)\n")

    while True:
        ret, frame = cap.read()
        if not ret:
            break
        frame = cv2.flip(frame, 1)
        hands = detector.detect(frame)
        draw_hands(frame, hands)

        draw_tabs(frame, mode)

        section = sections[mode]
        if mode == "dynamic":
            section.step(frame, hands)
        else:
            primary = hands[0] if hands else None
            section.step(frame, primary)

        cv2.imshow("ASL Sign Detector", frame)
        key = cv2.waitKey(1) & 0xFF

        if key == ord("q"):
            break
        elif key == ord("m"):
            idx = (mode_order.index(mode) + 1) % len(mode_order)
            mode = mode_order[idx]
            for s in sections.values():
                s.reset()
            print(f"Switched to: {mode.upper()}")
        else:
            section.handle_key(key)

    cap.release()
    detector.close()
    cv2.destroyAllWindows()


if __name__ == "__main__":
    main()
