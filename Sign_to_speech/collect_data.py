"""
Data collection script for the ASL static sign detector.

Usage:
    python collect_data.py                                  # collect all classes from start
    python collect_data.py --start_idx 10                   # resume from class index 10
    python collect_data.py --class_name hello               # collect only one specific sign
    python collect_data.py --class_name M,I,Y --replace     # re-collect M, I and Y (comma-separated)
    python collect_data.py --class_name 0 --replace         # delete existing '0' samples and re-collect

Controls:
    SPACE  - start capturing samples for the current sign
    S      - skip the current sign
    Q      - quit and save progress
"""

import argparse
import csv
import os
import time

import cv2

from config import (
    CLASSES,
    DATA_DIR,
    FEATURE_SIZE,
    LANDMARKS_CSV,
    NUM_LANDMARKS,
    SAMPLES_PER_CLASS,
)
from hand_utils import HandDetector, draw_hand_skeleton, normalize_landmarks


def already_collected(label):
    """Count how many samples for a label already exist in the CSV."""
    if not os.path.exists(LANDMARKS_CSV):
        return 0
    count = 0
    with open(LANDMARKS_CSV, "r", newline="") as f:
        reader = csv.reader(f)
        next(reader, None)  # skip header
        for row in reader:
            if row and row[0] == label:
                count += 1
    return count


def delete_label_rows(labels):
    """Remove all existing rows for the given labels from the CSV."""
    if not os.path.exists(LANDMARKS_CSV):
        return 0
    labels = set(labels)
    removed = 0
    kept_rows = []
    header = None
    with open(LANDMARKS_CSV, "r", newline="") as f:
        reader = csv.reader(f)
        header = next(reader, None)
        for row in reader:
            if row and row[0] in labels:
                removed += 1
            else:
                kept_rows.append(row)
    with open(LANDMARKS_CSV, "w", newline="") as f:
        writer = csv.writer(f)
        if header:
            writer.writerow(header)
        writer.writerows(kept_rows)
    return removed


def draw_info(frame, text, sub="", color=(0, 255, 0)):
    h, w = frame.shape[:2]
    overlay = frame.copy()
    cv2.rectangle(overlay, (0, h - 100), (w, h), (0, 0, 0), -1)
    cv2.addWeighted(overlay, 0.5, frame, 0.5, 0, frame)
    cv2.putText(frame, text, (15, h - 65), cv2.FONT_HERSHEY_SIMPLEX, 1.0, color, 2)
    if sub:
        cv2.putText(frame, sub, (15, h - 30), cv2.FONT_HERSHEY_SIMPLEX,
                    0.65, (200, 200, 200), 1)


def collect_class(cap, detector, writer, label, need):
    """Interactively collect `need` landmark samples for `label`."""
    collected = 0
    state = "waiting"  # waiting | countdown | capturing | done

    countdown_start = None
    COUNTDOWN_SECS = 3

    while True:
        ret, frame = cap.read()
        if not ret:
            break
        frame = cv2.flip(frame, 1)

        hands = detector.detect(frame)
        landmarks = hands[0] if hands else None
        draw_hand_skeleton(frame, landmarks)

        if state == "waiting":
            draw_info(
                frame,
                f"Sign: {label}  ({need} samples needed)",
                "Show hand sign, then press SPACE to start | S = skip | Q = quit",
                color=(0, 215, 255),
            )

        elif state == "countdown":
            elapsed = time.time() - countdown_start
            remaining = max(0, COUNTDOWN_SECS - int(elapsed))
            draw_info(
                frame,
                f"Sign: {label}  - Get ready!",
                f"Starting in {remaining + 1}..." if remaining >= 0 else "GO!",
                color=(0, 165, 255),
            )
            if elapsed >= COUNTDOWN_SECS:
                state = "capturing"

        elif state == "capturing":
            if landmarks is not None and len(landmarks) == NUM_LANDMARKS:
                features = normalize_landmarks(landmarks)
                writer.writerow([label] + features.tolist())
                collected += 1

            pct = int(collected / need * 100)
            bar_w = int(frame.shape[1] * collected / need)
            cv2.rectangle(frame, (0, 0), (bar_w, 8), (0, 255, 80), -1)
            draw_info(
                frame,
                f"Sign: {label}  [{collected}/{need}]  {pct}%",
                "Keep holding the sign...",
                color=(0, 255, 80),
            )
            if collected >= need:
                state = "done"

        elif state == "done":
            draw_info(frame, f"Sign: {label}  - DONE!",
                      "Moving to next sign...", color=(0, 255, 0))
            cv2.imshow("ASL Data Collector", frame)
            cv2.waitKey(1200)
            return True

        cv2.imshow("ASL Data Collector", frame)
        key = cv2.waitKey(1) & 0xFF

        if state == "waiting":
            if key == ord(" "):
                countdown_start = time.time()
                state = "countdown"
            elif key == ord("s"):
                return None
            elif key == ord("q"):
                return False

        elif state in ("countdown", "capturing"):
            if key == ord("q"):
                return False

    return False


def main():
    parser = argparse.ArgumentParser(description="ASL data collector")
    parser.add_argument("--start_idx", type=int, default=0,
                        help="Start from class index")
    parser.add_argument("--class_name", type=str, default=None,
                        help="Collect a single class")
    parser.add_argument("--replace", action="store_true",
                        help="Delete existing samples for target classes before collecting")
    args = parser.parse_args()

    os.makedirs(DATA_DIR, exist_ok=True)
    os.makedirs("models", exist_ok=True)

    if args.class_name:
        names = [n.strip() for n in args.class_name.split(",") if n.strip()]
        unknown = [n for n in names if n not in CLASSES]
        if unknown:
            print(f"Unknown class(es): {unknown}")
            print("Available:", CLASSES)
            return
        targets = names
    else:
        targets = CLASSES[args.start_idx:]

    if args.replace:
        removed = delete_label_rows(targets)
        print(f"[REPLACE] Deleted {removed} existing rows for: {targets}")

    csv_exists = os.path.exists(LANDMARKS_CSV)
    csv_file = open(LANDMARKS_CSV, "a", newline="")
    writer = csv.writer(csv_file)
    if not csv_exists:
        header = ["label"] + [f"x{i}" for i in range(FEATURE_SIZE)]
        writer.writerow(header)

    cap = cv2.VideoCapture(0)
    cap.set(cv2.CAP_PROP_FRAME_WIDTH, 1280)
    cap.set(cv2.CAP_PROP_FRAME_HEIGHT, 720)

    detector = HandDetector(min_detection_confidence=0.6,
                            min_tracking_confidence=0.5)

    print("\n=== ASL Data Collector ===")
    print(f"Total classes to collect: {len(targets)}")
    print(f"Samples per class: {SAMPLES_PER_CLASS}")
    print("Controls: SPACE = start | S = skip | Q = quit\n")

    for label in targets:
        existing = already_collected(label)
        if existing >= SAMPLES_PER_CLASS:
            print(f"[SKIP] {label} already has {existing} samples.")
            continue

        need = SAMPLES_PER_CLASS - existing
        print(f"[COLLECT] {label}  (need {need} more, have {existing})")

        result = collect_class(cap, detector, writer, label, need)
        csv_file.flush()

        if result is True:
            print(f"  -> Collected {need} samples for '{label}'")
        elif result is None:
            print(f"  -> Skipped '{label}'")
        elif result is False:
            print("\nCollection stopped by user.")
            break

    csv_file.close()
    cap.release()
    detector.close()
    cv2.destroyAllWindows()
    print("\nData collection complete. CSV saved to:", LANDMARKS_CSV)


if __name__ == "__main__":
    main()
