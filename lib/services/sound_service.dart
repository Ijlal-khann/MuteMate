import 'package:flutter/foundation.dart';

/// Placeholder sound service for Sign Match game.
/// Hook these methods up to real audio assets later.
class SoundService {
  static Future<void> playMatch() async {
    if (kDebugMode) {
      // ignore: avoid_print
      print('SoundService: play match "ding"');
    }
  }

  static Future<void> playWin() async {
    if (kDebugMode) {
      // ignore: avoid_print
      print('SoundService: play win "tada"');
    }
  }
}

