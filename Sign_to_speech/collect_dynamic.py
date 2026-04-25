"""
Dynamic ASL sign data collector.

Records short video clips (sequences of 120 frames / ~4 seconds each) per sign,
saving the 21 hand landmarks from each frame as a (120, 63) numpy array.

Usage:
    python collect_dynamic.py                                   # collect all pilot classes
    python collect_dynamic.py --class_name hello                # collect a single sign
    python collect_dynamic.py --class_name J --replace          # re-record a sign from scratch
    python collect_dynamic.py --class_name mom,eat --replace    # re-record multiple signs (comma-separated)
    python collect_dynamic.py --start_idx 3                     # resume from pilot index 3

Per-sign flow:
    - SPACE   start a new clip (with 2s countdown, then 4s recording)
    - R       redo (discard and re-record) the last clip
    - N       next sign (skip remaining clips for this sign)
    - Q       quit and save

Clips are saved as:
    data/dynamic/<label>/clip_000.npy
    data/dynamic/<label>/clip_001.npy
    ...
Each file is a float32 numpy array of shape (SEQUENCE_LENGTH, 63).
"""

import argparse
import os
import time

import cv2
import numpy as np

from config import (
    CLIPS_PER_CLASS,
    DYNAMIC_DATA_DIR,
    DYNAMIC_PILOT_CLASSES,
    FEATURE_SIZE_DYNAMIC,
    MAX_HANDS_DYNAMIC,
    SEQUENCE_LENGTH,
    TARGET_FPS,
)
from hand_utils import HandDetector, draw_hands, normalize_two_hands

COUNTDOWN_SECS = 2
FRAME_INTERVAL = 1.0 / TARGET_FPS


def class_dir(label):
    return os.path.join(DYNAMIC_DATA_DIR, label)


def list_clips(label):
    d = class_dir(label)
    if not os.path.isdir(d):
        return []
    return sorted(f for f in os.listdir(d) if f.startswith("clip_") and f.endswith(".npy"))


def next_clip_index(label):
    existing = list_clips(label)
    if not existing:
        return 0
    last = existing[-1]
    return int(last.split("_")[1].split(".")[0]) + 1


def clear_class_dir(label):
    d = class_dir(label)
    if not os.path.isdir(d):
        return 0
    removed = 0
    for f in os.listdir(d):
        if f.startswith("clip_") and f.endswith(".npy"):
            os.remove(os.path.join(d, f))
            removed += 1
    return removed


def save_clip(label, sequence):
    d = class_dir(label)
    os.makedirs(d, exist_ok=True)
    idx = next_clip_index(label)
    fname = os.path.join(d, f"clip_{idx:03d}.npy")
    np.save(fname, sequence.astype(np.float32))
    return fname


def draw_info_bar(frame, text, sub="", color=(0, 255, 0)):
    h, w = frame.shape[:2]
    overlay = frame.copy()
    cv2.rectangle(overlay, (0, h - 100), (w, h), (0, 0, 0), -1)
    cv2.addWeighted(overlay, 0.55, frame, 0.45, 0, frame)
    cv2.putText(frame, text, (15, h - 60), cv2.FONT_HERSHEY_SIMPLEX, 0.95, color, 2)
    if sub:
        cv2.putText(frame, sub, (15, h - 28), cv2.FONT_HERSHEY_SIMPLEX,
                    0.6, (200, 200, 200), 1)


def record_clip(cap, detector, label, clip_idx, total):
    """
    Record a single clip of SEQUENCE_LENGTH frames.
    Returns the sequence array (SEQUENCE_LENGTH, 63) or None if aborted.
    """
    state = "waiting"
    countdown_start = None
    recording_start = None

    sequence = np.zeros((SEQUENCE_LENGTH, FEATURE_SIZE_DYNAMIC), dtype=np.float32)
    frame_written = 0
    last_capture_time = 0.0

    while True:
        ret, frame = cap.read()
        if not ret:
            return None
        frame = cv2.flip(frame, 1)
        hands = detector.detect(frame)
        draw_hands(frame, hands)

        h, w = frame.shape[:2]

        if state == "waiting":
            draw_info_bar(
                frame,
                f"{label}  -  Clip {clip_idx + 1} / {total}",
                "SPACE = start recording | N = next sign | Q = quit",
                color=(0, 215, 255),
            )

        elif state == "countdown":
            elapsed = time.time() - countdown_start
            remaining = max(0, COUNTDOWN_SECS - int(elapsed))
            draw_info_bar(
                frame,
                f"{label}  -  Get ready!",
                f"Recording starts in {remaining + 1}...",
                color=(0, 165, 255),
            )
            if elapsed >= COUNTDOWN_SECS:
                state = "recording"
                recording_start = time.time()
                last_capture_time = recording_start - FRAME_INTERVAL

        elif state == "recording":
            now = time.time()
            if now - last_capture_time >= FRAME_INTERVAL and frame_written < SEQUENCE_LENGTH:
                sequence[frame_written] = normalize_two_hands(hands)
                frame_written += 1
                last_capture_time = now

            # Big red REC indicator
            cv2.circle(frame, (w - 60, 40), 14, (0, 0, 255), -1)
            cv2.putText(frame, "REC", (w - 105, 46),
                        cv2.FONT_HERSHEY_SIMPLEX, 0.7, (0, 0, 255), 2)

            # Progress bar at top
            prog = frame_written / SEQUENCE_LENGTH
            cv2.rectangle(frame, (0, 0), (int(w * prog), 10), (0, 255, 80), -1)

            elapsed_sec = min(4.0, (now - recording_start))
            draw_info_bar(
                frame,
                f"{label}  -  Recording...  [{frame_written}/{SEQUENCE_LENGTH}]",
                f"Elapsed: {elapsed_sec:.1f}s / 4.0s   Perform the sign now!",
                color=(0, 255, 80),
            )

            if frame_written >= SEQUENCE_LENGTH:
                state = "done"

        elif state == "done":
            draw_info_bar(
                frame,
                f"{label}  -  Clip {clip_idx + 1} saved.",
                "SPACE = next clip | R = redo this clip | N = next sign | Q = quit",
                color=(0, 255, 0),
            )

        cv2.imshow("ASL Dynamic Collector", frame)
        key = cv2.waitKey(1) & 0xFF

        if state == "waiting":
            if key == ord(" "):
                countdown_start = time.time()
                state = "countdown"
            elif key == ord("n"):
                return "next_class"
            elif key == ord("q"):
                return "quit"

        elif state in ("countdown", "recording"):
            # Deliberately ignore N here so it can't accidentally abort mid-clip
            if key == ord("q"):
                return "quit"

        elif state == "done":
            if key == ord(" "):
                return sequence
            elif key == ord("r"):
                return "redo"
            elif key == ord("n"):
                return ("next_class_after_save", sequence)
            elif key == ord("q"):
                return ("quit_after_save", sequence)

    return None


def collect_class(cap, detector, label):
    already = len(list_clips(label))
    if already >= CLIPS_PER_CLASS:
        print(f"[SKIP] {label} already has {already}/{CLIPS_PER_CLASS} clips.")
        return "continue"

    need = CLIPS_PER_CLASS - already
    print(f"[COLLECT] {label}  (need {need} more clips, have {already})")

    idx = already
    while idx < CLIPS_PER_CLASS:
        result = record_clip(cap, detector, label, idx, CLIPS_PER_CLASS)

        if result is None:
            return "continue"

        if isinstance(result, str):
            if result == "quit":
                return "quit"
            if result == "next_class":
                return "continue"
            if result == "redo":
                continue  # re-record this clip index

        elif isinstance(result, tuple):
            tag, seq = result
            save_clip(label, seq)
            idx += 1
            print(f"  -> {label} clip {idx}/{CLIPS_PER_CLASS} saved")
            if tag == "next_class_after_save":
                return "continue"
            if tag == "quit_after_save":
                return "quit"

        elif isinstance(result, np.ndarray):
            save_clip(label, result)
            idx += 1
            print(f"  -> {label} clip {idx}/{CLIPS_PER_CLASS} saved")

    return "continue"


def main():
    parser = argparse.ArgumentParser(description="Dynamic ASL sign data collector")
    parser.add_argument("--start_idx", type=int, default=0,
                        help="Start from pilot class index")
    parser.add_argument("--class_name", type=str, default=None,
                        help="Collect only this class")
    parser.add_argument("--replace", action="store_true",
                        help="Delete existing clips for target classes before collecting")
    args = parser.parse_args()

    os.makedirs(DYNAMIC_DATA_DIR, exist_ok=True)

    if args.class_name:
        targets = [n.strip() for n in args.class_name.split(",") if n.strip()]
        unknown = [n for n in targets if n not in DYNAMIC_PILOT_CLASSES]
        if unknown:
            print(f"Unknown class(es): {unknown}")
            print("Available:", DYNAMIC_PILOT_CLASSES)
            return
    else:
        targets = DYNAMIC_PILOT_CLASSES[args.start_idx:]

    if args.replace:
        for lbl in targets:
            removed = clear_class_dir(lbl)
            print(f"[REPLACE] Deleted {removed} existing clips for '{lbl}'")

    cap = cv2.VideoCapture(0)
    cap.set(cv2.CAP_PROP_FRAME_WIDTH, 1280)
    cap.set(cv2.CAP_PROP_FRAME_HEIGHT, 720)
    cap.set(cv2.CAP_PROP_FPS, TARGET_FPS)

    detector = HandDetector(num_hands=MAX_HANDS_DYNAMIC,
                            min_detection_confidence=0.5,
                            min_tracking_confidence=0.5)

    print("\n=== Dynamic ASL Data Collector ===")
    print(f"Classes to collect : {targets}")
    print(f"Clips per class    : {CLIPS_PER_CLASS}")
    print(f"Frames per clip    : {SEQUENCE_LENGTH} ({SEQUENCE_LENGTH / TARGET_FPS:.1f}s @ {TARGET_FPS}fps)")
    print(f"Feature vector     : {FEATURE_SIZE_DYNAMIC} dims (2 hands x 21 landmarks x 3)")
    print("Controls: SPACE=start/next  R=redo  N=next sign  Q=quit\n")

    for label in targets:
        status = collect_class(cap, detector, label)
        if status == "quit":
            print("\nStopped by user.")
            break

    cap.release()
    detector.close()
    cv2.destroyAllWindows()
    print("\nDone. Clips saved under:", DYNAMIC_DATA_DIR)


if __name__ == "__main__":
    main()
