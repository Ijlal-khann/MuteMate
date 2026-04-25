"""
Train the dynamic ASL sign classifier (PyTorch LSTM).

Usage:
    python train_dynamic.py

Reads sequences from data/dynamic/<label>/*.npy and trains a
bidirectional LSTM -> FC classifier. Saves:
    models/dyn_model.pt  - Trained PyTorch model (state_dict + config)
    models/dyn_meta.pkl  - LabelEncoder + feature/sequence metadata
    models/dyn_plot.png  - Training loss / val accuracy curve
"""

import glob
import os
import pickle
import random

import matplotlib.pyplot as plt
import numpy as np
import torch
import torch.nn as nn
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import LabelEncoder

from config import (
    DYNAMIC_DATA_DIR,
    DYNAMIC_META_PATH,
    DYNAMIC_MODEL_PATH,
    FEATURE_SIZE_DYNAMIC,
    SEQUENCE_LENGTH,
)

FEATURE_SIZE = FEATURE_SIZE_DYNAMIC  # dynamic model uses 2-hand 126-dim features

# ---- Hyperparameters ----
HIDDEN_SIZE = 128
NUM_LAYERS = 2
BIDIRECTIONAL = True
DROPOUT = 0.3

BATCH_SIZE = 16
EPOCHS = 80
LR = 1e-3
PATIENCE = 12
WEIGHT_DECAY = 1e-5

SEED = 42


def set_seed(seed):
    random.seed(seed)
    np.random.seed(seed)
    torch.manual_seed(seed)
    torch.cuda.manual_seed_all(seed)


class SignLSTM(nn.Module):
    def __init__(self, input_size, hidden_size, num_layers, num_classes,
                 bidirectional=True, dropout=0.3):
        super().__init__()
        self.bidirectional = bidirectional
        self.lstm = nn.LSTM(
            input_size=input_size,
            hidden_size=hidden_size,
            num_layers=num_layers,
            batch_first=True,
            dropout=dropout if num_layers > 1 else 0.0,
            bidirectional=bidirectional,
        )
        out_size = hidden_size * (2 if bidirectional else 1)
        self.head = nn.Sequential(
            nn.LayerNorm(out_size),
            nn.Linear(out_size, 128),
            nn.ReLU(),
            nn.Dropout(dropout),
            nn.Linear(128, num_classes),
        )

    def forward(self, x):
        # x: (B, T, F)
        out, _ = self.lstm(x)
        # Mean pool across time
        pooled = out.mean(dim=1)
        return self.head(pooled)


def load_dataset():
    """Load every .npy clip found under data/dynamic/<label>/."""
    X, y = [], []
    labels_found = []
    if not os.path.isdir(DYNAMIC_DATA_DIR):
        raise FileNotFoundError(
            f"No dynamic data directory at {DYNAMIC_DATA_DIR}. "
            f"Run collect_dynamic.py first."
        )

    for label in sorted(os.listdir(DYNAMIC_DATA_DIR)):
        class_dir = os.path.join(DYNAMIC_DATA_DIR, label)
        if not os.path.isdir(class_dir):
            continue
        clips = sorted(glob.glob(os.path.join(class_dir, "clip_*.npy")))
        if not clips:
            continue
        labels_found.append((label, len(clips)))
        for clip_path in clips:
            arr = np.load(clip_path).astype(np.float32)
            if arr.shape != (SEQUENCE_LENGTH, FEATURE_SIZE):
                print(f"  [WARN] skipping {clip_path}: shape {arr.shape}")
                continue
            X.append(arr)
            y.append(label)

    print("\nSamples per class:")
    for label, n in labels_found:
        print(f"  {label:<15} {n}")
    print(f"\nTotal clips: {len(X)}  |  Classes: {len(labels_found)}\n")

    if len(X) == 0:
        raise RuntimeError("No clips loaded. Please collect data first.")
    return np.stack(X), np.array(y)


def augment_sequence(seq):
    """Light augmentation: random time shift / jitter."""
    out = seq.copy()
    # Random small Gaussian noise
    if random.random() < 0.5:
        out = out + np.random.normal(0, 0.01, out.shape).astype(np.float32)
    # Random time shift (rolling) up to 5 frames
    if random.random() < 0.5:
        shift = random.randint(-5, 5)
        out = np.roll(out, shift, axis=0)
        if shift > 0:
            out[:shift] = 0.0
        elif shift < 0:
            out[shift:] = 0.0
    return out


class SeqDataset(torch.utils.data.Dataset):
    def __init__(self, X, y, augment=False):
        self.X = X
        self.y = y
        self.augment = augment

    def __len__(self):
        return len(self.X)

    def __getitem__(self, idx):
        seq = self.X[idx]
        if self.augment:
            seq = augment_sequence(seq)
        return torch.from_numpy(seq), torch.tensor(self.y[idx], dtype=torch.long)


def train_one_epoch(model, loader, opt, crit, device):
    model.train()
    total, correct, loss_sum = 0, 0, 0.0
    for xb, yb in loader:
        xb, yb = xb.to(device), yb.to(device)
        opt.zero_grad()
        logits = model(xb)
        loss = crit(logits, yb)
        loss.backward()
        torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0)
        opt.step()
        loss_sum += loss.item() * xb.size(0)
        correct += (logits.argmax(1) == yb).sum().item()
        total += xb.size(0)
    return loss_sum / total, correct / total


@torch.no_grad()
def evaluate(model, loader, crit, device):
    model.eval()
    total, correct, loss_sum = 0, 0, 0.0
    for xb, yb in loader:
        xb, yb = xb.to(device), yb.to(device)
        logits = model(xb)
        loss = crit(logits, yb)
        loss_sum += loss.item() * xb.size(0)
        correct += (logits.argmax(1) == yb).sum().item()
        total += xb.size(0)
    return loss_sum / total, correct / total


def main():
    set_seed(SEED)
    os.makedirs("models", exist_ok=True)

    X, y_raw = load_dataset()

    le = LabelEncoder()
    y = le.fit_transform(y_raw)
    num_classes = len(le.classes_)

    X_train, X_val, y_train, y_val = train_test_split(
        X, y, test_size=0.15, stratify=y, random_state=SEED
    )
    print(f"Train: {len(X_train)}   Val: {len(X_val)}   Classes: {num_classes}\n")

    train_ds = SeqDataset(X_train, y_train, augment=True)
    val_ds = SeqDataset(X_val, y_val, augment=False)
    train_loader = torch.utils.data.DataLoader(
        train_ds, batch_size=BATCH_SIZE, shuffle=True, num_workers=0
    )
    val_loader = torch.utils.data.DataLoader(
        val_ds, batch_size=BATCH_SIZE, shuffle=False, num_workers=0
    )

    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    print(f"Device: {device}\n")

    model = SignLSTM(
        input_size=FEATURE_SIZE,
        hidden_size=HIDDEN_SIZE,
        num_layers=NUM_LAYERS,
        num_classes=num_classes,
        bidirectional=BIDIRECTIONAL,
        dropout=DROPOUT,
    ).to(device)
    print(model)
    print()

    opt = torch.optim.Adam(model.parameters(), lr=LR, weight_decay=WEIGHT_DECAY)
    scheduler = torch.optim.lr_scheduler.ReduceLROnPlateau(
        opt, mode="max", factor=0.5, patience=4
    )
    crit = nn.CrossEntropyLoss()

    best_val_acc = 0.0
    best_state = None
    history = {"train_loss": [], "val_loss": [], "train_acc": [], "val_acc": []}
    epochs_no_improve = 0

    for epoch in range(1, EPOCHS + 1):
        tr_loss, tr_acc = train_one_epoch(model, train_loader, opt, crit, device)
        val_loss, val_acc = evaluate(model, val_loader, crit, device)
        scheduler.step(val_acc)

        history["train_loss"].append(tr_loss)
        history["val_loss"].append(val_loss)
        history["train_acc"].append(tr_acc)
        history["val_acc"].append(val_acc)

        lr_now = opt.param_groups[0]["lr"]
        print(
            f"Epoch {epoch:02d}/{EPOCHS} | "
            f"train loss {tr_loss:.4f} acc {tr_acc*100:5.2f}% | "
            f"val loss {val_loss:.4f} acc {val_acc*100:5.2f}% | "
            f"lr {lr_now:.1e}"
        )

        if val_acc > best_val_acc:
            best_val_acc = val_acc
            best_state = {k: v.detach().cpu().clone() for k, v in model.state_dict().items()}
            epochs_no_improve = 0
        else:
            epochs_no_improve += 1
            if epochs_no_improve >= PATIENCE:
                print(f"\nEarly stopping: no val improvement for {PATIENCE} epochs.")
                break

    print(f"\nBest validation accuracy: {best_val_acc * 100:.2f}%")

    # Save model + metadata
    if best_state is not None:
        model.load_state_dict(best_state)

    torch.save(
        {
            "state_dict": model.state_dict(),
            "input_size": FEATURE_SIZE,
            "hidden_size": HIDDEN_SIZE,
            "num_layers": NUM_LAYERS,
            "num_classes": num_classes,
            "bidirectional": BIDIRECTIONAL,
            "dropout": DROPOUT,
            "sequence_length": SEQUENCE_LENGTH,
        },
        DYNAMIC_MODEL_PATH,
    )
    with open(DYNAMIC_META_PATH, "wb") as f:
        pickle.dump({"label_encoder": le}, f)

    print(f"\nModel saved : {DYNAMIC_MODEL_PATH}")
    print(f"Meta saved  : {DYNAMIC_META_PATH}")

    # Plot curves
    fig, axes = plt.subplots(1, 2, figsize=(12, 4))
    axes[0].plot(history["train_loss"], label="train")
    axes[0].plot(history["val_loss"], label="val")
    axes[0].set_title("Loss")
    axes[0].set_xlabel("Epoch")
    axes[0].legend()

    axes[1].plot([a * 100 for a in history["train_acc"]], label="train")
    axes[1].plot([a * 100 for a in history["val_acc"]], label="val")
    axes[1].set_title("Accuracy (%)")
    axes[1].set_xlabel("Epoch")
    axes[1].legend()

    plt.tight_layout()
    plt.savefig("models/dyn_plot.png", dpi=100)
    plt.close()
    print("Training plot saved to models/dyn_plot.png")


if __name__ == "__main__":
    main()
