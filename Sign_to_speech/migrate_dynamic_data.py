"""
Migrate existing one-handed dynamic clips from 63-dim to 126-dim features.

Each .npy clip under data/dynamic/<label>/ is loaded. If its shape is
(SEQUENCE_LENGTH, 63) it is padded with a zero-filled "slot 1" to become
(SEQUENCE_LENGTH, 126). Clips that are already (SEQUENCE_LENGTH, 126) are
left untouched.

Usage:
    python migrate_dynamic_data.py               # dry-run, prints summary
    python migrate_dynamic_data.py --apply       # actually rewrite files
"""

import argparse
import glob
import os

import numpy as np

from config import (
    DYNAMIC_DATA_DIR,
    FEATURE_SIZE,
    FEATURE_SIZE_DYNAMIC,
    SEQUENCE_LENGTH,
)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--apply", action="store_true",
                        help="Actually rewrite files (otherwise dry-run)")
    args = parser.parse_args()

    if not os.path.isdir(DYNAMIC_DATA_DIR):
        print(f"No dynamic data directory at {DYNAMIC_DATA_DIR}. Nothing to do.")
        return

    total = 0
    padded = 0
    already_new = 0
    skipped = 0

    for label in sorted(os.listdir(DYNAMIC_DATA_DIR)):
        class_dir = os.path.join(DYNAMIC_DATA_DIR, label)
        if not os.path.isdir(class_dir):
            continue
        clips = sorted(glob.glob(os.path.join(class_dir, "clip_*.npy")))
        if not clips:
            continue

        pad_count = 0
        new_count = 0
        skip_count = 0

        for path in clips:
            total += 1
            arr = np.load(path)

            if arr.shape == (SEQUENCE_LENGTH, FEATURE_SIZE_DYNAMIC):
                new_count += 1
                already_new += 1
            elif arr.shape == (SEQUENCE_LENGTH, FEATURE_SIZE):
                new_arr = np.zeros(
                    (SEQUENCE_LENGTH, FEATURE_SIZE_DYNAMIC), dtype=np.float32
                )
                new_arr[:, :FEATURE_SIZE] = arr.astype(np.float32)
                if args.apply:
                    np.save(path, new_arr)
                pad_count += 1
                padded += 1
            else:
                print(f"  [SKIP] {path}  unexpected shape {arr.shape}")
                skip_count += 1
                skipped += 1

        print(f"  {label:<12}  padded={pad_count}  already126={new_count}  skipped={skip_count}")

    print()
    print(f"Total clips        : {total}")
    print(f"Padded 63 -> 126   : {padded}")
    print(f"Already 126-dim    : {already_new}")
    print(f"Skipped            : {skipped}")
    if not args.apply:
        print("\nDry-run only. Re-run with --apply to actually rewrite files.")
    else:
        print("\nMigration complete.")


if __name__ == "__main__":
    main()
