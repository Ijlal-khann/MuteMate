"""
Clean inference API for the specialized static models.

Intended for the quiz evaluator: show the user a target sign (e.g. 'A' or '5'),
capture a frame from their webcam, and call `check_sign(frame, target)` to get
a correct / incorrect verdict. Because letters and digits use different
specialized models, 'O' and '0' will never be mixed up.

Example:
    from static_infer import StaticInference
    infer = StaticInference()
    ok, pred, conf = infer.check_sign(frame, target="A")
    if ok:
        print("Correct!")
    else:
        print(f"Wrong - detected {pred} ({conf:.1%})")

You can also use infer.predict_letter(frame) / infer.predict_digit(frame)
directly when you know which family the target belongs to.
"""

import os
import pickle

import numpy as np

from config import (
    DIGIT_CLASSES,
    DIGITS_ENCODER_PATH,
    DIGITS_MODEL_PATH,
    DIGITS_SCALER_PATH,
    LETTER_CLASSES,
    LETTERS_ENCODER_PATH,
    LETTERS_MODEL_PATH,
    LETTERS_SCALER_PATH,
    NUM_LANDMARKS,
)
from hand_utils import HandDetector, normalize_landmarks

# Lenient acceptance defaults. The strict 0.70 threshold made the quiz reject
# signs that humans clearly read as correct because the MLP regularly lands at
# 0.55-0.65 for natural variations (slight tilt, off-center hand). The top-K
# rule additionally lets us accept the target when it's the second-best guess
# behind a visually similar sibling (e.g. M vs N, R vs U, 2 vs V).
DEFAULT_CONF_THRESH = 0.55
DEFAULT_TOPK = 2
DEFAULT_TOPK_THRESH = 0.30


class _ScopedModel:
    def __init__(self, name, model_path, scaler_path, encoder_path):
        self.name = name
        if not all(os.path.exists(p) for p in (model_path, scaler_path, encoder_path)):
            raise FileNotFoundError(
                f"{name} model files missing. Run "
                f"`python train_model.py --scope {name}` first."
            )
        with open(model_path, "rb") as f:
            self.clf = pickle.load(f)
        with open(scaler_path, "rb") as f:
            self.scaler = pickle.load(f)
        with open(encoder_path, "rb") as f:
            self.le = pickle.load(f)

    def _probs(self, landmarks):
        if landmarks is None or len(landmarks) != NUM_LANDMARKS:
            return None
        feat = normalize_landmarks(landmarks).reshape(1, -1)
        feat = self.scaler.transform(feat)
        return self.clf.predict_proba(feat)[0]

    def predict_from_landmarks(self, landmarks):
        probs = self._probs(landmarks)
        if probs is None:
            return None, 0.0
        idx = int(np.argmax(probs))
        return self.le.classes_[idx], float(probs[idx])

    def predict_topk_from_landmarks(self, landmarks, k=DEFAULT_TOPK):
        """Return the top-k (label, prob) pairs sorted by descending prob.

        Returns an empty list when no landmarks are provided. `k` is clamped
        to the number of classes the model was trained on.
        """
        probs = self._probs(landmarks)
        if probs is None:
            return []
        k = max(1, min(k, len(probs)))
        # argsort ascending, take last k, reverse for descending order.
        top_idx = np.argsort(probs)[-k:][::-1]
        return [(self.le.classes_[i], float(probs[i])) for i in top_idx]


class StaticInference:
    """High-level API over the two specialized static models."""

    def __init__(self, hand_detector=None):
        self.letters = _ScopedModel("letters",
                                    LETTERS_MODEL_PATH,
                                    LETTERS_SCALER_PATH,
                                    LETTERS_ENCODER_PATH)
        self.digits = _ScopedModel("digits",
                                   DIGITS_MODEL_PATH,
                                   DIGITS_SCALER_PATH,
                                   DIGITS_ENCODER_PATH)
        self._owns_detector = hand_detector is None
        self.detector = hand_detector or HandDetector(num_hands=1)

    # ---------- low-level predictions ----------

    def predict_letter(self, frame_or_landmarks):
        return self._predict(frame_or_landmarks, self.letters)

    def predict_digit(self, frame_or_landmarks):
        return self._predict(frame_or_landmarks, self.digits)

    def _predict(self, frame_or_landmarks, model):
        landmarks = self._extract_landmarks(frame_or_landmarks)
        return model.predict_from_landmarks(landmarks)

    def _extract_landmarks(self, frame_or_landmarks):
        if frame_or_landmarks is None:
            return None
        # If it's already a landmark array (21, 3), use it directly
        arr = np.asarray(frame_or_landmarks)
        if arr.ndim == 2 and arr.shape == (NUM_LANDMARKS, 3):
            return arr
        # Otherwise treat it as a BGR frame
        hands = self.detector.detect(frame_or_landmarks)
        return hands[0] if hands else None

    # ---------- quiz-style verdict ----------

    @staticmethod
    def target_family(target):
        """Return 'letters' or 'digits' based on the target sign label."""
        target = str(target)
        if target in LETTER_CLASSES:
            return "letters"
        if target in DIGIT_CLASSES:
            return "digits"
        raise ValueError(
            f"Target '{target}' is not a known letter or digit. "
            f"Valid letters: {LETTER_CLASSES}. Valid digits: {DIGIT_CLASSES}."
        )

    def check_sign(
        self,
        frame_or_landmarks,
        target,
        conf_thresh=DEFAULT_CONF_THRESH,
        topk=DEFAULT_TOPK,
        topk_thresh=DEFAULT_TOPK_THRESH,
    ):
        """
        Evaluate whether the user is signing `target`.

        Returns a tuple (is_correct, predicted_label, confidence).
        - is_correct is True when EITHER:
            * top-1 prediction matches target AND its prob >= conf_thresh
              (strict path, same shape as before but at a looser threshold), or
            * target is among the top-`topk` predictions with prob
              >= topk_thresh (lenient path that rescues correct signs when
              a visually similar sibling momentarily wins top-1).
        - predicted_label is the model's top-1 label, or None if no hand
          was detected. confidence is the top-1 probability.
        """
        family = self.target_family(target)
        model = self.letters if family == "letters" else self.digits

        landmarks = self._extract_landmarks(frame_or_landmarks)
        topk_preds = model.predict_topk_from_landmarks(landmarks, k=topk)
        if not topk_preds:
            return False, None, 0.0

        target_str = str(target)
        top_label, top_conf = topk_preds[0]
        strict_ok = (top_label == target_str) and (top_conf >= conf_thresh)
        soft_ok = any(
            label == target_str and prob >= topk_thresh
            for label, prob in topk_preds
        )
        is_correct = bool(strict_ok or soft_ok)
        return is_correct, top_label, top_conf

    def close(self):
        if self._owns_detector:
            self.detector.close()


# ---------- small CLI smoke test ----------

def _demo():
    """Quick webcam demo: shows predicted letter + digit simultaneously."""
    import cv2
    from hand_utils import draw_hands

    infer = StaticInference(hand_detector=HandDetector(num_hands=1))
    cap = cv2.VideoCapture(0)
    cap.set(cv2.CAP_PROP_FRAME_WIDTH, 1280)
    cap.set(cv2.CAP_PROP_FRAME_HEIGHT, 720)
    print("Smoke-test: press Q to quit.")
    while True:
        ret, frame = cap.read()
        if not ret:
            break
        frame = cv2.flip(frame, 1)
        hands = infer.detector.detect(frame)
        draw_hands(frame, hands)
        landmarks = hands[0] if hands else None

        l_pred, l_conf = infer.predict_letter(landmarks)
        d_pred, d_conf = infer.predict_digit(landmarks)

        cv2.putText(frame,
                    f"LETTER: {l_pred or '-'}  {l_conf*100:.1f}%",
                    (20, 40), cv2.FONT_HERSHEY_SIMPLEX, 0.8,
                    (0, 255, 120), 2)
        cv2.putText(frame,
                    f"DIGIT : {d_pred or '-'}  {d_conf*100:.1f}%",
                    (20, 75), cv2.FONT_HERSHEY_SIMPLEX, 0.8,
                    (120, 200, 255), 2)

        cv2.imshow("static_infer demo", frame)
        if cv2.waitKey(1) & 0xFF == ord("q"):
            break

    cap.release()
    infer.close()
    cv2.destroyAllWindows()


if __name__ == "__main__":
    _demo()
