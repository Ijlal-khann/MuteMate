"""
Train the static ASL sign classifier.

Usage:
    python train_model.py --scope letters   # train letters-only model
    python train_model.py --scope digits    # train digits-only model
    python train_model.py --scope all       # train combined (legacy) model
    python train_model.py                   # default: trains BOTH letters and digits

Reads data/landmarks.csv (the shared static CSV used for both scopes) and
filters rows by class list. Saves scope-specific model files so the detector
can load specialized models that can't confuse letters with digits.
"""

import argparse
import os
import pickle

import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from sklearn.metrics import accuracy_score, classification_report
from sklearn.model_selection import train_test_split
from sklearn.neural_network import MLPClassifier
from sklearn.preprocessing import LabelEncoder, StandardScaler

from config import (
    DIGIT_CLASSES,
    DIGITS_ENCODER_PATH,
    DIGITS_MODEL_PATH,
    DIGITS_SCALER_PATH,
    ENCODER_PATH,
    LANDMARKS_CSV,
    LETTER_CLASSES,
    LETTERS_ENCODER_PATH,
    LETTERS_MODEL_PATH,
    LETTERS_SCALER_PATH,
    MODEL_PATH,
    SCALER_PATH,
)

SCOPE_CONFIG = {
    "letters": {
        "classes": LETTER_CLASSES,
        "model_path": LETTERS_MODEL_PATH,
        "scaler_path": LETTERS_SCALER_PATH,
        "encoder_path": LETTERS_ENCODER_PATH,
        "label": "Letters (A-Y)",
    },
    "digits": {
        "classes": DIGIT_CLASSES,
        "model_path": DIGITS_MODEL_PATH,
        "scaler_path": DIGITS_SCALER_PATH,
        "encoder_path": DIGITS_ENCODER_PATH,
        "label": "Digits (0-10)",
    },
    "all": {
        "classes": None,  # keeps every class in the CSV
        "model_path": MODEL_PATH,
        "scaler_path": SCALER_PATH,
        "encoder_path": ENCODER_PATH,
        "label": "Combined (letters + digits)",
    },
}


def load_data(class_filter):
    """Load landmarks.csv. If class_filter is provided, keep only rows matching those classes."""
    print(f"Loading data from {LANDMARKS_CSV} ...")
    df = pd.read_csv(LANDMARKS_CSV)
    if class_filter is not None:
        df = df[df["label"].isin(class_filter)].reset_index(drop=True)

    print(f"  Total samples : {len(df)}")
    print(f"  Classes found : {df['label'].nunique()}")
    print("\nSamples per class:")
    print(df["label"].value_counts().to_string())

    X = df.iloc[:, 1:].values.astype(np.float32)
    y = df["label"].values
    return X, y


def train_scope(scope):
    cfg = SCOPE_CONFIG[scope]
    print(f"\n================= Training scope: {cfg['label']} =================")

    os.makedirs("models", exist_ok=True)

    X, y_raw = load_data(cfg["classes"])

    if len(X) == 0:
        print(f"\n[SKIP] No rows found for scope '{scope}'. Did you collect data yet?")
        return None

    le = LabelEncoder()
    y = le.fit_transform(y_raw)
    print(f"\nEncoded {len(le.classes_)} classes.")

    X_train, X_val, y_train, y_val = train_test_split(
        X, y, test_size=0.15, random_state=42, stratify=y
    )
    print(f"Train: {len(X_train)}  Val: {len(X_val)}\n")

    scaler = StandardScaler()
    X_train = scaler.fit_transform(X_train)
    X_val = scaler.transform(X_val)

    print(f"Training MLP classifier for {scope} ...")
    clf = MLPClassifier(
        hidden_layer_sizes=(256, 128, 64),
        activation="relu",
        solver="adam",
        alpha=1e-4,
        batch_size=32,
        learning_rate_init=1e-3,
        max_iter=200,
        early_stopping=True,
        validation_fraction=0.1,
        n_iter_no_change=15,
        verbose=False,
        random_state=42,
    )
    clf.fit(X_train, y_train)

    y_pred = clf.predict(X_val)
    val_acc = accuracy_score(y_val, y_pred)
    print(f"\n[{scope}] Validation Accuracy: {val_acc * 100:.2f}%")
    print(f"\n--- Classification Report ({scope}) ---")
    print(
        classification_report(
            y_val, y_pred, target_names=le.classes_, zero_division=0
        )
    )

    with open(cfg["model_path"], "wb") as f:
        pickle.dump(clf, f)
    with open(cfg["scaler_path"], "wb") as f:
        pickle.dump(scaler, f)
    with open(cfg["encoder_path"], "wb") as f:
        pickle.dump(le, f)

    print(f"Model saved   : {cfg['model_path']}")
    print(f"Scaler saved  : {cfg['scaler_path']}")
    print(f"Encoder saved : {cfg['encoder_path']}")

    # Training curve (only plot once per scope, overwriting)
    if hasattr(clf, "loss_curve_"):
        plt.figure(figsize=(8, 4))
        plt.plot(clf.loss_curve_, label="train loss")
        if clf.validation_scores_ is not None:
            ax2 = plt.gca().twinx()
            ax2.plot(clf.validation_scores_, color="orange", label="val acc")
            ax2.set_ylabel("Validation Accuracy")
            ax2.legend(loc="lower right")
        plt.xlabel("Iteration")
        plt.ylabel("Loss")
        plt.title(f"Static MLP Training ({cfg['label']})")
        plt.legend(loc="upper right")
        plt.tight_layout()
        plt.savefig(f"models/training_plot_{scope}.png", dpi=100)
        plt.close()
        print(f"Plot saved    : models/training_plot_{scope}.png")

    return val_acc


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--scope", choices=["letters", "digits", "all", "both"], default="both",
        help="Which model(s) to train. 'both' trains letters and digits separately.",
    )
    args = parser.parse_args()

    if args.scope == "both":
        train_scope("letters")
        train_scope("digits")
    else:
        train_scope(args.scope)


if __name__ == "__main__":
    main()
