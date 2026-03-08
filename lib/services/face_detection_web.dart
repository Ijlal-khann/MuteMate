// ignore_for_file: avoid_web_libraries_in_flutter
import 'dart:async';
import 'dart:html' as html;
import 'dart:js' as js;
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';

/// Web implementation of face detection using face-api.js (loaded in index.html).
/// Uses dart:html for the webcam video element and dart:js for JS interop.
///
/// IMPORTANT: dart:js_util.promiseToFuture() is intentionally NOT used here
/// because it is incompatible with values returned by dart:js.callMethod().
/// Instead we use [_jsAwait] which calls .then() directly via dart:js.
class FaceDetectionService {
  late final String _viewId;
  html.VideoElement? _videoElement;
  html.MediaStream? _mediaStream;
  Timer? _detectionTimer;
  bool _isFaceDetected = false;
  bool _isInitialized = false;
  bool _modelsLoaded = false;
  bool _viewRegistered = false;
  final StreamController<bool> _faceDetectedController =
      StreamController<bool>.broadcast();

  FaceDetectionService()
      : _viewId = 'mm-face-${DateTime.now().millisecondsSinceEpoch}';

  Stream<bool> get faceDetectedStream => _faceDetectedController.stream;
  bool get isInitialized => _isInitialized;
  bool get modelsLoaded => _modelsLoaded;

  // ─── Core helper: converts a dart:js Promise (JsObject) to a Dart Future ──

  /// Awaits a JavaScript Promise returned by dart:js.callMethod.
  /// Do NOT replace this with dart:js_util.promiseToFuture — they use
  /// different object representations and are not interchangeable.
  Future<T?> _jsAwait<T>(dynamic jsPromise) {
    final completer = Completer<T?>();
    if (jsPromise == null) {
      completer.completeError(
        Exception(
          'JS function returned null. '
          'Ensure face-api.js loaded correctly and window functions are defined.',
        ),
      );
      return completer.future;
    }
    try {
      (jsPromise as js.JsObject).callMethod('then', [
        (dynamic value) {
          if (!completer.isCompleted) completer.complete(value as T?);
        },
        (dynamic error) {
          if (!completer.isCompleted) {
            completer.completeError(
              Exception(error?.toString() ?? 'Unknown JS error'),
            );
          }
        },
      ]);
    } catch (e) {
      if (!completer.isCompleted) completer.completeError(e);
    }
    return completer.future;
  }

  // ─── Public API ────────────────────────────────────────────────────────────

  /// Loads face-api.js neural network models from CDN.
  Future<void> initialize() async {
    try {
      final promise = js.context.callMethod('loadFaceApiModels', []);
      await _jsAwait(promise);
      _modelsLoaded = true;
    } catch (e) {
      throw Exception('Failed to load face detection models: $e');
    }
  }

  /// Returns a Flutter widget rendering the live webcam feed.
  Widget buildPreview() {
    _videoElement ??= html.VideoElement()
      ..autoplay = true
      ..muted = true
      ..setAttribute('playsinline', 'true')
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover'
      ..style.transform = 'scaleX(-1)'; // mirror

    // Make the element accessible from our JS helpers
    js.context['_mmFaceVideo'] = _videoElement;

    if (!_viewRegistered) {
      _viewRegistered = true;
      ui_web.platformViewRegistry.registerViewFactory(
        _viewId,
        (int id) => _videoElement!,
      );
    }

    _isInitialized = true;
    return HtmlElementView(viewType: _viewId);
  }

  /// Requests webcam permission and starts the video stream.
  Future<void> startCamera() async {
    if (_videoElement == null) {
      throw Exception('Call buildPreview() before startCamera()');
    }
    try {
      _mediaStream = await html.window.navigator.getUserMedia(
        video: {'facingMode': 'user', 'width': 640, 'height': 480},
      );
      _videoElement!.srcObject = _mediaStream;
      await _videoElement!.play();
      _startDetectionLoop();
    } catch (e) {
      throw Exception('Camera access denied or unavailable: $e');
    }
  }

  void _startDetectionLoop() {
    _detectionTimer?.cancel();
    _detectionTimer =
        Timer.periodic(const Duration(milliseconds: 900), (_) async {
      if (!_modelsLoaded) return;
      try {
        final promise = js.context.callMethod('isFacePresent', []);
        final detected = await _jsAwait<bool>(promise) ?? false;
        if (_isFaceDetected != detected) {
          _isFaceDetected = detected;
          if (!_faceDetectedController.isClosed) {
            _faceDetectedController.add(detected);
          }
        }
      } catch (_) {}
    });
  }

  /// Captures the current video frame and returns a 128-float face embedding,
  /// or null if no face is detected.
  Future<List<double>?> captureAndExtractEmbedding() async {
    if (!_modelsLoaded) return null;
    try {
      final promise = js.context.callMethod('getFaceDescriptor', []);
      final result = await _jsAwait<dynamic>(promise);
      if (result == null) return null;

      // result is a dart:js JsArray of numbers
      final jsArray = result as js.JsArray;
      return jsArray.map((v) => (v as num).toDouble()).toList();
    } catch (e) {
      return null;
    }
  }

  void stopCamera() {
    _detectionTimer?.cancel();
    _mediaStream?.getTracks().forEach((t) => t.stop());
    _videoElement?.srcObject = null;
  }

  void dispose() {
    stopCamera();
    if (!_faceDetectedController.isClosed) {
      _faceDetectedController.close();
    }
  }
}
