"""
Shared dynamic-inference helper: loads the PyTorch LSTM and runs predictions
on sequences of hand landmarks.
"""

import os
import pickle

import numpy as np
import torch

from config import DYNAMIC_META_PATH, DYNAMIC_MODEL_PATH


class _SignLSTM(torch.nn.Module):
    """Duplicate of the training architecture (kept here so we don't need to import train_dynamic.py)."""

    def __init__(self, input_size, hidden_size, num_layers, num_classes,
                 bidirectional=True, dropout=0.3):
        super().__init__()
        self.lstm = torch.nn.LSTM(
            input_size=input_size,
            hidden_size=hidden_size,
            num_layers=num_layers,
            batch_first=True,
            dropout=dropout if num_layers > 1 else 0.0,
            bidirectional=bidirectional,
        )
        out_size = hidden_size * (2 if bidirectional else 1)
        self.head = torch.nn.Sequential(
            torch.nn.LayerNorm(out_size),
            torch.nn.Linear(out_size, 128),
            torch.nn.ReLU(),
            torch.nn.Dropout(dropout),
            torch.nn.Linear(128, num_classes),
        )

    def forward(self, x):
        out, _ = self.lstm(x)
        pooled = out.mean(dim=1)
        return self.head(pooled)


class DynamicPredictor:
    """Loads the trained dynamic model and predicts on a (T, 63) sequence."""

    def __init__(self, device="cpu"):
        if not (os.path.exists(DYNAMIC_MODEL_PATH) and os.path.exists(DYNAMIC_META_PATH)):
            raise FileNotFoundError(
                "Dynamic model not found. Train it first with "
                "`python train_dynamic.py`."
            )

        self.device = torch.device(device)

        ckpt = torch.load(DYNAMIC_MODEL_PATH, map_location=self.device, weights_only=False)
        with open(DYNAMIC_META_PATH, "rb") as f:
            meta = pickle.load(f)

        self.label_encoder = meta["label_encoder"]
        self.sequence_length = ckpt["sequence_length"]
        self.feature_size = ckpt["input_size"]

        self.model = _SignLSTM(
            input_size=ckpt["input_size"],
            hidden_size=ckpt["hidden_size"],
            num_layers=ckpt["num_layers"],
            num_classes=ckpt["num_classes"],
            bidirectional=ckpt["bidirectional"],
            dropout=ckpt.get("dropout", 0.3),
        ).to(self.device)
        self.model.load_state_dict(ckpt["state_dict"])
        self.model.eval()

    @property
    def classes_(self):
        return list(self.label_encoder.classes_)

    @torch.no_grad()
    def predict(self, sequence):
        """
        sequence: numpy array of shape (T, feature_size).
        Returns (label, confidence, probs).
        """
        if sequence.shape != (self.sequence_length, self.feature_size):
            raise ValueError(
                f"Expected shape ({self.sequence_length}, {self.feature_size}), "
                f"got {sequence.shape}"
            )
        x = torch.from_numpy(sequence.astype(np.float32)).unsqueeze(0).to(self.device)
        logits = self.model(x)
        probs = torch.softmax(logits, dim=1).cpu().numpy()[0]
        idx = int(np.argmax(probs))
        return self.label_encoder.classes_[idx], float(probs[idx]), probs
