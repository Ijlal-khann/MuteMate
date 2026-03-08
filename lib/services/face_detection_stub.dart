import 'dart:async';
import 'package:flutter/material.dart';

/// Stub implementation used when neither web nor mobile platform is detected.
/// All methods are no-ops; the app should handle null results gracefully.
class FaceDetectionService {
  FaceDetectionService();

  Stream<bool> get faceDetectedStream => const Stream.empty();
  bool get isInitialized => false;
  bool get modelsLoaded => false;

  Future<void> initialize() async {}

  Widget buildPreview() => const Center(
        child: Text(
          'Camera not supported on this platform',
          style: TextStyle(color: Colors.white),
        ),
      );

  Future<void> startCamera() async {}

  Future<List<double>?> captureAndExtractEmbedding() async => null;

  void stopCamera() {}

  void dispose() {}
}
