"""
Flask API that wraps the static letters + digits ASL models for the
MuteMate quiz module.

Endpoints
---------
GET  /health
    Simple liveness probe. Returns {"ok": true}.

POST /predict
    Accepts EITHER of two payloads:

    1. application/json  (preferred; used by the Flutter web client).
       The client's in-browser MediaPipe has already extracted the 21
       hand landmarks, so we skip MediaPipe on the server side entirely
       and run only the scikit-learn classifier. This guarantees the
       landmarks the user SEES in the overlay are literally the ones
       the classifier judges - no image encoding, no MediaPipe version
       drift between runtimes.
         {
           "target": "M",
           "frames": [[[x, y, z] * 21], ...]   # 1+ frames in selfie space
         }

    2. multipart/form-data (legacy / mobile):
         image  : image file(s); repeat the field for a burst.
         target : expected sign label, e.g. "A" or "5".

    In either mode the response JSON shape is:
        {
            "is_correct":      bool,         # aggregated verdict
            "predicted":       str | null,   # most-common label across burst
            "confidence":      float (0..1), # avg confidence of "predicted"
            "hand_detected":   bool,
            "family":          "letters" | "digits",
            "target":          str,
            "frames_received": int,
            "target_hits":     int,          # frames where target beat threshold
        }

Run
---
    cd Sign_to_speech
    pip install -r server/requirements.txt
    python server/app.py

The server binds on 0.0.0.0:5000 so it is reachable from the Android
emulator (http://10.0.2.2:5000) and from a physical phone on the same
Wi-Fi network (http://<laptop-lan-ip>:5000).
"""

import os
import sys
from collections import Counter, defaultdict

import cv2
import numpy as np
from flask import Flask, jsonify, request
from flask_cors import CORS

# Make the parent `Sign_to_speech/` folder importable so we can reuse the
# existing inference engine without duplicating code.
_HERE = os.path.dirname(os.path.abspath(__file__))
_PARENT = os.path.dirname(_HERE)
if _PARENT not in sys.path:
    sys.path.insert(0, _PARENT)

# Run with the Sign_to_speech/ folder as the working directory so the
# relative model paths declared in config.py (e.g. "models/static_letters.pkl")
# resolve correctly regardless of where the user invokes `python server/app.py`.
os.chdir(_PARENT)

from config import DIGIT_CLASSES, LETTER_CLASSES  # noqa: E402
from static_infer import StaticInference  # noqa: E402
from hand_utils import normalize_two_hands  # noqa: E402


app = Flask(__name__)
CORS(app)

# Load the static letter + digit models once at startup.
print("[server] Loading static letter + digit models...", flush=True)
infer = StaticInference()
print("[server] Static models loaded. Ready on /predict.", flush=True)

# Load the dynamic LSTM model (for the instructor practice module).
# The model may not be trained yet; we degrade gracefully if it's missing.
try:
    from dynamic_inference import DynamicPredictor  # noqa: E402
    dyn_predictor = DynamicPredictor()
    print("[server] Dynamic LSTM model loaded. Ready on /predict_dynamic.", flush=True)
except FileNotFoundError as _e:
    dyn_predictor = None
    print(f"[server] Dynamic model NOT available: {_e}", flush=True)
except Exception as _e:
    dyn_predictor = None
    print(f"[server] Dynamic model load error: {_e}", flush=True)


@app.route("/health", methods=["GET"])
def health():
    return jsonify(
        ok=True,
        letters=LETTER_CLASSES,
        digits=DIGIT_CLASSES,
    )


@app.route("/predict", methods=["POST"])
def predict():
    # ---- resolve target (either JSON body or form field) ----
    if request.is_json:
        payload = request.get_json(silent=True) or {}
        target = str(payload.get("target", "")).strip()
    else:
        payload = None
        target = (request.form.get("target") or "").strip()

    if not target:
        return jsonify(error="Missing 'target' field"), 400
    try:
        family = StaticInference.target_family(target)
    except ValueError as exc:
        return jsonify(error=str(exc)), 400

    # ---- per-frame predictions ----
    # Each entry: (pred_label_or_None, confidence, is_correct_single_frame).
    per_frame_results = []

    if payload is not None:
        # JSON landmarks path: the client already ran MediaPipe in-browser
        # and is passing us the final 21x3 arrays, so we skip MediaPipe
        # server-side and call the classifier directly.
        raw_frames = payload.get("frames")
        if not isinstance(raw_frames, list) or not raw_frames:
            return jsonify(error="'frames' must be a non-empty list"), 400
        for frame_lms in raw_frames:
            try:
                arr = np.asarray(frame_lms, dtype=np.float32)
            except (TypeError, ValueError):
                continue
            if arr.ndim != 2 or arr.shape != (21, 3):
                continue
            is_correct, pred, conf = infer.check_sign(arr, target=target)
            per_frame_results.append((pred, float(conf), bool(is_correct)))

        if not per_frame_results:
            return jsonify(error="No valid 21x3 landmark frames in payload"), 400
    else:
        # Legacy image path: decode each uploaded image and let MediaPipe
        # extract landmarks server-side.
        files = [f for f in request.files.getlist("image") if f and f.filename]
        if not files:
            return jsonify(error="Missing 'image' file field or JSON 'frames'"), 400

        for file in files:
            raw = file.read()
            if not raw:
                continue
            buf = np.frombuffer(raw, dtype=np.uint8)
            frame = cv2.imdecode(buf, cv2.IMREAD_COLOR)
            if frame is None:
                continue
            is_correct, pred, conf = infer.check_sign(frame, target=target)
            per_frame_results.append((pred, float(conf), bool(is_correct)))

        if not per_frame_results:
            return jsonify(error="Could not decode any uploaded image"), 400

    # ---- aggregate across the burst ----
    frames_received = len(per_frame_results)
    target_hits = sum(1 for _pred, _conf, ok in per_frame_results if ok)

    # Most common non-None label across the burst. Ties broken by summed
    # confidence so we don't flip-flop when two labels tie on count.
    label_counts = Counter()
    label_conf_sum = defaultdict(float)
    for pred, conf, _ok in per_frame_results:
        if pred is None:
            continue
        label_counts[pred] += 1
        label_conf_sum[pred] += conf

    if label_counts:
        top_pred = max(
            label_counts.keys(),
            key=lambda k: (label_counts[k], label_conf_sum[k]),
        )
        avg_conf = label_conf_sum[top_pred] / label_counts[top_pred]
    else:
        top_pred = None
        avg_conf = 0.0

    hand_detected = top_pred is not None

    # Aggregation rule:
    # - Single frame: fall back to the per-frame verdict.
    # - Burst: lenient. Accept if EITHER at least one frame already passed
    #   the per-frame check (which is itself top-1>=0.55 OR target-in-top-2
    #   >= 0.30 inside check_sign), OR the majority vote across the burst
    #   landed on the target. This matches the user-facing intent: if the
    #   model thinks "this looks like the target most of the time" it counts
    #   as correct, even when no single frame crossed the strict threshold.
    if frames_received == 1:
        is_correct_aggregated = per_frame_results[0][2]
    else:
        is_correct_aggregated = (target_hits >= 1) or (top_pred == str(target))

    return jsonify(
        is_correct=bool(is_correct_aggregated),
        predicted=top_pred,
        confidence=float(avg_conf),
        hand_detected=hand_detected,
        family=family,
        target=target,
        frames_received=frames_received,
        target_hits=target_hits,
    )


@app.route("/predict_dynamic", methods=["POST"])
def predict_dynamic():
    """
    Evaluates a dynamic (motion-based) sign sequence from the instructor
    practice module.

    Expected JSON payload:
        {
            "target": "hello",             # the word being practised
            "mode":   "1-hand"|"2-hand",   # which landmark path was used
            "sequence": [                  # list of per-frame data
                <frame>,                   # see below
                ...                        # typically 120 frames (4 s @ 30 fps)
            ]
        }

    Frame format:
        - mode "1-hand": [[x,y,z] * 21]        (one hand, 21 points)
        - mode "2-hand": [[[x,y,z]*21], ...]    (list of up to 2 hands)

    Each frame is converted to a normalized 126-element feature vector via
    normalize_two_hands() (matching detect.py / train_dynamic.py). The full
    sequence is then passed to DynamicPredictor.predict().
    """
    if dyn_predictor is None:
        return jsonify(error="Dynamic model not available. Run train_dynamic.py first."), 503

    payload = request.get_json(silent=True) or {}
    target   = str(payload.get("target", "")).strip()
    mode     = str(payload.get("mode", "1-hand")).strip()
    raw_seq  = payload.get("sequence")

    if not target:
        return jsonify(error="Missing 'target' field"), 400
    if not isinstance(raw_seq, list) or not raw_seq:
        return jsonify(error="'sequence' must be a non-empty list"), 400

    SEQ_LEN  = dyn_predictor.sequence_length
    FEAT     = dyn_predictor.feature_size   # 126 for two-hand model
    NUM_LM   = 21

    # Build the (SEQ_LEN, FEAT) numpy array expected by the predictor.
    # We pad / trim the client sequence to exactly SEQ_LEN frames so the
    # model always gets the right shape regardless of timing jitter.
    client_len = len(raw_seq)
    feature_seq = np.zeros((SEQ_LEN, FEAT), dtype=np.float32)

    for i in range(SEQ_LEN):
        # If client sent fewer frames, repeat the last frame to pad.
        frame_idx = min(i, client_len - 1)
        frame = raw_seq[frame_idx]
        try:
            if mode == "2-hand":
                # frame is a list of 0..2 hand arrays, each [[x,y,z]*21]
                hands = []
                if isinstance(frame, list):
                    for h in frame:
                        arr = np.asarray(h, dtype=np.float32)
                        if arr.ndim == 2 and arr.shape == (NUM_LM, 3):
                            hands.append(arr.tolist())
                feature_seq[i] = normalize_two_hands(hands)
            else:
                # frame is [[x,y,z]*21]
                arr = np.asarray(frame, dtype=np.float32)
                if arr.ndim == 2 and arr.shape == (NUM_LM, 3):
                    feature_seq[i] = normalize_two_hands([arr.tolist()])
                # else leave as zeros (no hand in this frame)
        except Exception:
            pass  # leave as zeros if anything goes wrong

    label, top_conf, probs = dyn_predictor.predict(feature_seq)

    # CRITICAL: the user is being graded on how well they signed THE
    # TARGET, not on whatever the LSTM thinks they signed. If they sign
    # a totally different word the model can still be 98% confident in
    # its (wrong) top prediction - reporting that 98% as the user's
    # "score" was the bug behind "I sign wrong and still get 98%".
    #
    # Instead, pull the softmax probability for the target class itself
    # and use that as the displayed confidence. This naturally collapses
    # to ~0 when the user signs something else, and stays high only when
    # the LSTM agrees the input matches the target.
    classes = list(dyn_predictor.label_encoder.classes_)
    if target in classes:
        target_idx = classes.index(target)
        target_prob = float(probs[target_idx])
    else:
        # Target not in the trained vocabulary - the practice screen
        # shouldn't allow this, but degrade gracefully rather than 500.
        target_prob = 0.0

    # Pass when the model's top prediction IS the target AND the target's
    # probability crosses the practice threshold. Both checks together
    # mean "model confidently says this is the target word".
    is_correct = bool(label == target and target_prob >= 0.90)

    return jsonify(
        is_correct=is_correct,
        predicted=label,
        confidence=target_prob,         # confidence in THE TARGET
        top_confidence=float(top_conf), # confidence in the model's top guess
        target=target,
        mode=mode,
        frames_received=client_len,
    )


# ──────────────────────────────────────────────────────────────────────────────
# Freeform classification endpoints (used by the parent Translator screen)
#
# These are the "open vocabulary" siblings of /predict and /predict_dynamic:
# the caller does NOT supply a target word, the server just returns whatever
# the model thinks the user signed. This drives the live letter/digit
# fingerspelling polling and the dynamic sentence-builder on the
# Sign-to-Speech translator UI.
# ──────────────────────────────────────────────────────────────────────────────


@app.route("/classify_static", methods=["POST"])
def classify_static():
    """
    Open-vocabulary single-frame classifier for letters or digits.

    Expected JSON payload:
        {
            "family": "letters" | "digits",
            "frames": [[[x,y,z]*21], ...]   # 1+ frames; usually 1 from the
                                            # web client's live polling loop
        }

    Returns:
        { predicted, confidence, hand_detected, family, frames_received }
    """
    payload = request.get_json(silent=True) or {}
    family = str(payload.get("family", "")).strip().lower()
    raw_frames = payload.get("frames")

    if family not in ("letters", "digits"):
        return jsonify(error="'family' must be 'letters' or 'digits'"), 400
    if not isinstance(raw_frames, list) or not raw_frames:
        return jsonify(error="'frames' must be a non-empty list"), 400

    model = infer.letters if family == "letters" else infer.digits

    # Aggregate top-1 predictions across the (usually 1) frames. This mirrors
    # the burst-vote logic in /predict but without a target.
    label_counts = Counter()
    label_conf_sum = defaultdict(float)
    frames_received = 0

    for frame_lms in raw_frames:
        try:
            arr = np.asarray(frame_lms, dtype=np.float32)
        except (TypeError, ValueError):
            continue
        if arr.ndim != 2 or arr.shape != (21, 3):
            continue
        frames_received += 1
        pred, conf = model.predict_from_landmarks(arr)
        if pred is None:
            continue
        label_counts[pred] += 1
        label_conf_sum[pred] += conf

    if not label_counts:
        return jsonify(
            predicted=None,
            confidence=0.0,
            hand_detected=False,
            family=family,
            frames_received=frames_received,
        )

    top_pred = max(
        label_counts.keys(),
        key=lambda k: (label_counts[k], label_conf_sum[k]),
    )
    avg_conf = label_conf_sum[top_pred] / label_counts[top_pred]

    return jsonify(
        predicted=str(top_pred),
        confidence=float(avg_conf),
        hand_detected=True,
        family=family,
        frames_received=frames_received,
    )


@app.route("/classify_dynamic", methods=["POST"])
def classify_dynamic():
    """
    Open-vocabulary dynamic-sequence classifier (no target).

    Expected JSON payload:
        {
            "mode":   "1-hand" | "2-hand",
            "sequence": [<frame>, ...]   # ~120 frames
        }

    Frame format matches /predict_dynamic:
        - mode "1-hand": each frame is [[x,y,z]*21]
        - mode "2-hand": each frame is [[[x,y,z]*21], ...] (list of 0..2 hands)

    Returns:
        { predicted, confidence, mode, frames_received }
    """
    if dyn_predictor is None:
        return jsonify(error="Dynamic model not available."), 503

    payload = request.get_json(silent=True) or {}
    mode = str(payload.get("mode", "1-hand")).strip()
    raw_seq = payload.get("sequence")

    if not isinstance(raw_seq, list) or not raw_seq:
        return jsonify(error="'sequence' must be a non-empty list"), 400

    SEQ_LEN = dyn_predictor.sequence_length
    FEAT = dyn_predictor.feature_size
    NUM_LM = 21

    client_len = len(raw_seq)
    feature_seq = np.zeros((SEQ_LEN, FEAT), dtype=np.float32)

    for i in range(SEQ_LEN):
        frame_idx = min(i, client_len - 1)
        frame = raw_seq[frame_idx]
        try:
            if mode == "2-hand":
                hands = []
                if isinstance(frame, list):
                    for h in frame:
                        arr = np.asarray(h, dtype=np.float32)
                        if arr.ndim == 2 and arr.shape == (NUM_LM, 3):
                            hands.append(arr.tolist())
                feature_seq[i] = normalize_two_hands(hands)
            else:
                arr = np.asarray(frame, dtype=np.float32)
                if arr.ndim == 2 and arr.shape == (NUM_LM, 3):
                    feature_seq[i] = normalize_two_hands([arr.tolist()])
        except Exception:
            pass

    label, top_conf, _probs = dyn_predictor.predict(feature_seq)

    return jsonify(
        predicted=str(label),
        confidence=float(top_conf),
        mode=mode,
        frames_received=client_len,
    )


if __name__ == "__main__":
    # 0.0.0.0 so the phone / emulator can reach us over the LAN.
    # Debug reloader off because it would try to load the models twice.
    app.run(host="0.0.0.0", port=5000, debug=False, use_reloader=False)
