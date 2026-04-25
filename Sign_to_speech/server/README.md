# MuteMate Quiz API (Flask)

A tiny Flask server that wraps the existing static letter + digit ASL models
so the MuteMate Flutter app's alphabets / numbers quizzes can evaluate a
user's hand sign from a single captured frame.

## What it exposes

| Method | Path        | Purpose                                         |
|--------|-------------|-------------------------------------------------|
| GET    | `/health`   | Liveness check. Returns the supported classes.  |
| POST   | `/predict`  | Evaluate a sign. `multipart/form-data` with:    |
|        |             | - `image`: a JPEG/PNG frame from the phone      |
|        |             | - `target`: the expected label, e.g. `A` or `5` |

Response JSON:

```json
{
  "is_correct": true,
  "predicted": "A",
  "confidence": 0.93,
  "hand_detected": true,
  "family": "letters",
  "target": "A"
}
```

`is_correct` is `true` only when the predicted label matches the target AND
the model confidence is at least 70%. When no hand is visible,
`hand_detected` is `false`, `predicted` is `null`, and `is_correct` is
`false`.

## Run it (one time)

```bash
cd Sign_to_speech
pip install -r server/requirements.txt
```

## Start the server

```bash
python server/app.py
```

You should see:

```
[server] Loading static letter + digit models...
[server] Models loaded. Ready on /predict.
 * Running on http://0.0.0.0:5000
```

Leave this terminal window open while you use the quiz. `Ctrl+C` stops it.

## Pointing Flutter at the server

The Flutter app reads the API base URL from a `--dart-define` so you don't
have to hardcode it. Default is `http://10.0.2.2:5000`, which is correct for
the **Android emulator** running on the same laptop as the server.

### Physical phone (recommended for demos)

1. Make sure the phone and the laptop are on the same Wi-Fi network.
2. On the laptop, find your LAN IPv4:
   - Windows: `ipconfig` -> look for "IPv4 Address" (e.g. `192.168.1.42`)
   - macOS / Linux: `ifconfig` or `ip addr`
3. Allow port 5000 through the laptop's firewall the first time (Windows
   will pop up a "Windows Defender Firewall" prompt - tick Private network).
4. Run Flutter with the LAN URL:

   ```bash
   flutter run --dart-define=QUIZ_API_URL=http://192.168.1.42:5000
   ```

### Android emulator

No override needed; the default `http://10.0.2.2:5000` already points at
the host laptop:

```bash
flutter run
```

### iOS simulator

Use your laptop's LAN IP (the simulator shares the host's network):

```bash
flutter run --dart-define=QUIZ_API_URL=http://192.168.1.42:5000
```

## Quick manual test

With the server running, from another terminal:

```bash
curl http://localhost:5000/health
```

To try `/predict` with a saved picture:

```bash
curl -F "target=A" -F "image=@some_hand.jpg" http://localhost:5000/predict
```
