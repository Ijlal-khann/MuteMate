"""
Shared MediaPipe hand-detection utilities using the new Tasks API.

Supports detection of 1 or 2 hands. `HandDetector.detect()` always returns a
list (length 0..num_hands) of landmark lists, each containing 21 (x, y, z)
tuples. When two hands are detected, they are sorted by wrist x-coordinate
so that slot 0 is always the left-of-image hand.
"""

import os

import cv2
import numpy as np
import mediapipe as mp
from mediapipe.tasks import python as mp_python
from mediapipe.tasks.python import vision as mp_vision

from config import FEATURE_SIZE, FEATURE_SIZE_DYNAMIC, HAND_LANDMARKER_TASK, NUM_LANDMARKS

HAND_CONNECTIONS = [
    (0, 1), (1, 2), (2, 3), (3, 4),          # thumb
    (0, 5), (5, 6), (6, 7), (7, 8),          # index
    (5, 9), (9, 10), (10, 11), (11, 12),     # middle
    (9, 13), (13, 14), (14, 15), (15, 16),   # ring
    (13, 17), (17, 18), (18, 19), (19, 20),  # pinky
    (0, 17),                                  # palm bottom
]

# Distinguishable colors for two hands
HAND_COLORS = [
    ((0, 255, 0), (255, 255, 255)),     # slot 0: green points, white lines
    ((0, 180, 255), (0, 255, 255)),     # slot 1: orange points, yellow lines
]


class HandDetector:
    """Detects up to `num_hands` and returns a list of landmark lists."""

    def __init__(self, num_hands=1,
                 min_detection_confidence=0.5,
                 min_tracking_confidence=0.5):
        if not os.path.exists(HAND_LANDMARKER_TASK):
            raise FileNotFoundError(
                f"Hand landmarker model not found at {HAND_LANDMARKER_TASK}.\n"
                "Download from:\n"
                "  https://storage.googleapis.com/mediapipe-models/hand_landmarker/"
                "hand_landmarker/float16/latest/hand_landmarker.task"
            )

        self.num_hands = num_hands

        base_options = mp_python.BaseOptions(model_asset_path=HAND_LANDMARKER_TASK)
        options = mp_vision.HandLandmarkerOptions(
            base_options=base_options,
            running_mode=mp_vision.RunningMode.VIDEO,
            num_hands=num_hands,
            min_hand_detection_confidence=min_detection_confidence,
            min_tracking_confidence=min_tracking_confidence,
        )
        self.landmarker = mp_vision.HandLandmarker.create_from_options(options)
        self._frame_idx = 0

    def detect(self, bgr_frame):
        """
        Run hand landmark detection on a BGR frame.

        Returns:
            list of up to `num_hands` hands, sorted by wrist x-coordinate.
            Each hand is a list of 21 (x, y, z) tuples (normalized 0..1).
            Returns [] if no hands were detected.
        """
        rgb_frame = cv2.cvtColor(bgr_frame, cv2.COLOR_BGR2RGB)
        mp_image = mp.Image(image_format=mp.ImageFormat.SRGB, data=rgb_frame)

        self._frame_idx += 1
        timestamp_ms = self._frame_idx * 33

        result = self.landmarker.detect_for_video(mp_image, timestamp_ms)
        if not result.hand_landmarks:
            return []

        hands = []
        for hand_lms in result.hand_landmarks:
            if len(hand_lms) == NUM_LANDMARKS:
                hands.append([(lm.x, lm.y, lm.z) for lm in hand_lms])

        hands.sort(key=lambda h: h[0][0])  # slot 0 = leftmost-x wrist
        return hands[: self.num_hands]

    def close(self):
        self.landmarker.close()


# ---------------- Normalization ----------------

def normalize_landmarks(landmarks):
    """
    Single-hand normalization: translate to wrist origin, scale by max |coord|.
    `landmarks` is an iterable of 21 (x, y, z) tuples.
    Returns a flat numpy array of length 63.
    """
    coords = np.asarray(landmarks, dtype=np.float32)
    coords -= coords[0]
    scale = np.max(np.abs(coords))
    if scale > 0:
        coords /= scale
    return coords.flatten()


def normalize_two_hands(hands):
    """
    Two-hand normalization:
      - If 0 hands: returns a zero vector of length 126.
      - If 1 hand: puts it in slot 0 (self-normalized to its own wrist),
                   slot 1 = zeros.  (This matches how existing one-handed
                   clips were stored, so padding old data with zeros is
                   consistent with live inference on one-handed signs.)
      - If 2 hands: uses slot-0 wrist as shared origin and the max |coord|
                   across BOTH hands as shared scale, preserving the relative
                   position of the two hands.

    Args:
        hands: list of 0..2 hand landmark lists, each with 21 (x, y, z) tuples,
               already sorted by wrist x-coordinate (done by HandDetector).

    Returns:
        flat numpy array of length 126.
    """
    out = np.zeros(FEATURE_SIZE_DYNAMIC, dtype=np.float32)

    if not hands:
        return out

    if len(hands) == 1:
        out[:FEATURE_SIZE] = normalize_landmarks(hands[0])
        return out

    # Both hands present: shared reference + shared scale
    left = np.asarray(hands[0], dtype=np.float32)
    right = np.asarray(hands[1], dtype=np.float32)
    origin = left[0].copy()
    left = left - origin
    right = right - origin
    scale = float(np.max(np.abs(np.concatenate([left, right], axis=0))))
    if scale > 0:
        left /= scale
        right /= scale
    out[:FEATURE_SIZE] = left.flatten()
    out[FEATURE_SIZE:] = right.flatten()
    return out


# ---------------- Drawing ----------------

def draw_hand_skeleton(frame, hand_landmarks,
                       point_color=(0, 255, 0), line_color=(255, 255, 255)):
    """Draw the 21-point skeleton for a single hand on `frame`."""
    if not hand_landmarks:
        return
    h, w = frame.shape[:2]
    pts = [(int(x * w), int(y * h)) for (x, y, _z) in hand_landmarks]
    for a, b in HAND_CONNECTIONS:
        cv2.line(frame, pts[a], pts[b], line_color, 2)
    for (px, py) in pts:
        cv2.circle(frame, (px, py), 4, point_color, -1)
        cv2.circle(frame, (px, py), 5, (0, 0, 0), 1)


def draw_hands(frame, hands):
    """Draw all detected hands, with distinct colors per slot."""
    if not hands:
        return
    for i, hand in enumerate(hands):
        point_color, line_color = HAND_COLORS[i % len(HAND_COLORS)]
        draw_hand_skeleton(frame, hand, point_color=point_color, line_color=line_color)


__all__ = [
    "HandDetector",
    "normalize_landmarks",
    "normalize_two_hands",
    "draw_hand_skeleton",
    "draw_hands",
    "NUM_LANDMARKS",
]
