import 'package:flutter/foundation.dart' show kIsWeb;

/// Configuration for the Flask quiz-evaluation API that wraps the static
/// letter + digit ASL models in `Sign_to_speech/server/app.py`.
///
/// The base URL can be overridden at build-time with a `--dart-define`, e.g.
///
///   flutter run --dart-define=QUIZ_API_URL=http://192.168.1.42:5000
///
/// When no override is supplied, we pick a sensible default per platform:
///   - Web (Chrome): `http://localhost:5000` — the browser is on the same
///     machine as the Flask server, so loopback works.
///   - Mobile (Android emulator): `http://10.0.2.2:5000` — the emulator's
///     alias for the host laptop's loopback. On a physical device you must
///     pass `--dart-define=QUIZ_API_URL=http://<laptop-lan-ip>:5000`.
class QuizApiConfig {
  static const String _override = String.fromEnvironment('QUIZ_API_URL');

  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    return kIsWeb ? 'http://localhost:5000' : 'http://10.0.2.2:5000';
  }

  static Uri predict() => Uri.parse('$baseUrl/predict');
  static Uri predictDynamic() => Uri.parse('$baseUrl/predict_dynamic');

  /// Open-vocabulary classification endpoints used by the Sign-to-Speech
  /// translator. Unlike /predict and /predict_dynamic these don't take a
  /// `target` field — the server just returns whatever it sees.
  static Uri classifyStatic() => Uri.parse('$baseUrl/classify_static');
  static Uri classifyDynamic() => Uri.parse('$baseUrl/classify_dynamic');

  static Uri health() => Uri.parse('$baseUrl/health');

  /// Timeout for a single `/predict` request. Inference itself is fast
  /// (< 1 s) but the first request warms up MediaPipe so we allow headroom.
  static const Duration requestTimeout = Duration(seconds: 15);
}
