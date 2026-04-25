# Shared configuration for the ASL static sign detector

NUM_LANDMARKS = 21
NUM_COORDS = 3  # x, y, z per landmark
FEATURE_SIZE = NUM_LANDMARKS * NUM_COORDS            # 63  (single hand, static)
FEATURE_SIZE_DYNAMIC = FEATURE_SIZE * 2              # 126 (two hands, dynamic)
MAX_HANDS_DYNAMIC = 2

DATA_DIR = "data"
LANDMARKS_CSV = "data/landmarks.csv"

# Combined static model (legacy; still used as default in some places)
MODEL_PATH = "models/asl_model.pkl"
SCALER_PATH = "models/scaler.pkl"
ENCODER_PATH = "models/label_encoder.pkl"

# Separated static models: letters-only and digits-only
LETTERS_MODEL_PATH = "models/static_letters.pkl"
LETTERS_SCALER_PATH = "models/static_letters_scaler.pkl"
LETTERS_ENCODER_PATH = "models/static_letters_encoder.pkl"

DIGITS_MODEL_PATH = "models/static_digits.pkl"
DIGITS_SCALER_PATH = "models/static_digits_scaler.pkl"
DIGITS_ENCODER_PATH = "models/static_digits_encoder.pkl"

# MediaPipe HandLandmarker task model (downloaded from Google)
HAND_LANDMARKER_TASK = "mp_models/hand_landmarker.task"

# ---------- Dynamic sign settings ----------
DYNAMIC_DATA_DIR = "data/dynamic"
DYNAMIC_MODEL_PATH = "models/dyn_model.pt"
DYNAMIC_META_PATH = "models/dyn_meta.pkl"

# 4 seconds @ 30 FPS
SEQUENCE_LENGTH = 120
TARGET_FPS = 30
CLIPS_PER_CLASS = 60

# Already-collected one-handed dynamic classes
ONE_HAND_CLASSES = [
    "J", "Z", "hello",
    "i", "you",
    "yes", "no", "thank_you", "please", "sorry",
    "eat", "drink", "sleep",
    "water", "home", "mom", "dad",
    "happy",
]

# New two-handed dynamic classes to collect
TWO_HAND_CLASSES = [
    "want", "stop", "help", "goodbye", "friend",
    "play", "go", "school",
]

# Full pilot list (what collect_dynamic.py will iterate over)
DYNAMIC_PILOT_CLASSES = ONE_HAND_CLASSES + TWO_HAND_CLASSES

SAMPLES_PER_CLASS = 100

# Static signs: separated into letters and digits for specialized models
LETTER_CLASSES = [
    "A", "B", "C", "D", "E", "F", "G", "H", "I",
    "K", "L", "M", "N", "O", "P", "Q", "R", "S", "T",
    "U", "V", "W", "X", "Y",
]

DIGIT_CLASSES = [
    "0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10",
]

STATIC_CLASSES = LETTER_CLASSES + DIGIT_CLASSES

# Dynamic signs: J, Z + common words
DYNAMIC_CLASSES = [
    "J", "Z",
    "angry", "apple", "book", "bread", "come", "cookie", "dad",
    "drink", "eat", "friend", "give", "go", "goodbye", "happy",
    "hello", "help", "home", "i", "love", "milk", "mom", "more",
    "no", "outside", "play", "please", "sad", "scared", "school",
    "sleep", "sorry", "stop", "thank_you", "tired", "want",
    "wash", "water", "yes", "you",
]

# Alias kept for backward compatibility with static collection scripts
CLASSES = STATIC_CLASSES
NUM_CLASSES = len(CLASSES)
