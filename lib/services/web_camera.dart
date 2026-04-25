// Web-only camera helper for the quiz screen.
//
// We avoid the `camera_web` plugin because it runs into
// `cameraNotReadable` when another HtmlElementView (e.g. the face
// verification screen's video element) has recently held the webcam
// stream. Using `dart:html` directly mirrors the pattern used in
// `face_detection_web.dart`, which does reliably start / stop the
// webcam on Chrome.
// ignore_for_file: avoid_web_libraries_in_flutter
import 'dart:async';
import 'dart:html' as html;
import 'dart:js' as js;
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';

class WebCamera {
  WebCamera() : _viewId = 'mm-quiz-cam-${DateTime.now().microsecondsSinceEpoch}';

  final String _viewId;
  html.VideoElement? _videoElement;
  html.CanvasElement? _overlayCanvas;
  html.DivElement? _container;
  html.MediaStream? _mediaStream;
  bool _viewRegistered = false;

  /// Registers a container DIV holding both the video feed and a transparent
  /// canvas overlay as a Flutter platform view. The canvas gets the
  /// MediaPipe 21-point hand skeleton painted on it (see web/index.html
  /// `muteMateHandAttach`), giving the user real-time feedback that their
  /// hand is being tracked by the same model the server uses.
  Widget buildPreview() {
    _videoElement ??= html.VideoElement()
      ..autoplay = true
      ..muted = true
      ..setAttribute('playsinline', 'true')
      ..style.position = 'absolute'
      ..style.top = '0'
      ..style.left = '0'
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover'
      ..style.transform = 'scaleX(-1)'; // selfie mirror

    _overlayCanvas ??= html.CanvasElement()
      ..style.position = 'absolute'
      ..style.top = '0'
      ..style.left = '0'
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover'
      ..style.pointerEvents = 'none';

    _container ??= html.DivElement()
      ..style.position = 'relative'
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.overflow = 'hidden'
      ..append(_videoElement!)
      ..append(_overlayCanvas!);

    if (!_viewRegistered) {
      _viewRegistered = true;
      ui_web.platformViewRegistry.registerViewFactory(
        _viewId,
        (int id) => _container!,
      );
    }
    return HtmlElementView(viewType: _viewId);
  }

  /// Requests camera permission (if not already granted) and starts the
  /// webcam stream. Must be called after [buildPreview].
  Future<void> start() async {
    if (_videoElement == null) {
      throw StateError('Call buildPreview() before start()');
    }

    // Try modern mediaDevices.getUserMedia via JS interop so we can handle
    // the Promise properly. Falls back to navigator.getUserMedia() which
    // returns a Future directly in dart:html.
    try {
      _mediaStream = await _getUserMedia();
    } catch (e) {
      throw Exception('Camera access denied or unavailable: $e');
    }
    _videoElement!.srcObject = _mediaStream;
    await _videoElement!.play();

    // Kick off the MediaPipe hand-skeleton overlay. This is purely a UX
    // aid (the server runs its own MediaPipe for classification) so we
    // swallow errors - missing model / offline / unsupported browser
    // should never prevent the quiz from working.
    try {
      js.context.callMethod(
        'muteMateHandAttach',
        [_videoElement, _overlayCanvas],
      );
    } catch (e) {
      // Overlay is optional; keep going.
    }
  }

  Future<html.MediaStream> _getUserMedia() async {
    final constraints = {
      'video': {'facingMode': 'user', 'width': 640, 'height': 480},
      'audio': false,
    };
    // Prefer navigator.mediaDevices.getUserMedia(); dart:html exposes it
    // only on Chrome 52+ which is far below what we care about.
    final stream = await html.window.navigator.mediaDevices!
        .getUserMedia(constraints);
    return stream;
  }

  /// Returns the most recent 21-point hand skeleton detected by the
  /// in-browser MediaPipe overlay, or null if no hand is currently in
  /// frame. Each point is a 3-element list `[x, y, z]` with x and y
  /// normalized (0..1) in the SELFIE-MIRRORED coordinate system the
  /// Python classifiers were trained on.
  ///
  /// Callers should poll this during the burst capture window (it is
  /// updated ~30 Hz by the requestAnimationFrame loop in
  /// web/index.html `muteMateHandAttach`).
  List<List<double>>? getLandmarks() {
    try {
      final dynamic raw = js.context.callMethod('muteMateHandGetLandmarks', []);
      if (raw == null) return null;
      // JsArray exposes .length and integer indexing.
      final int outer = raw.length as int;
      if (outer != 21) return null;
      final out = <List<double>>[];
      for (int i = 0; i < outer; i++) {
        final dynamic row = raw[i];
        if ((row.length as int) != 3) return null;
        out.add([
          (row[0] as num).toDouble(),
          (row[1] as num).toDouble(),
          (row[2] as num).toDouble(),
        ]);
      }
      return out;
    } catch (_) {
      return null;
    }
  }

  /// Returns ALL detected hands (up to 2) as a list of per-hand landmark
  /// arrays. Each inner list has 21 `[x, y, z]` points in selfie-mirrored
  /// space. Returns an empty list when no hands are in frame.
  ///
  /// Used by the instructor module for two-handed sign evaluation.
  /// The quiz screen should keep using [getLandmarks()] (primary hand only).
  List<List<List<double>>> getAllLandmarks() {
    try {
      final dynamic raw =
          js.context.callMethod('muteMateHandGetAllLandmarks', []);
      if (raw == null) return [];
      final int numHands = raw.length as int;
      if (numHands == 0) return [];
      final out = <List<List<double>>>[];
      for (int hi = 0; hi < numHands; hi++) {
        final dynamic hand = raw[hi];
        final int pts = hand.length as int;
        if (pts != 21) continue;
        final handOut = <List<double>>[];
        for (int pi = 0; pi < pts; pi++) {
          final dynamic pt = hand[pi];
          if ((pt.length as int) != 3) return [];
          handOut.add([
            (pt[0] as num).toDouble(),
            (pt[1] as num).toDouble(),
            (pt[2] as num).toDouble(),
          ]);
        }
        out.add(handOut);
      }
      return out;
    } catch (_) {
      return [];
    }
  }

  /// Grabs the current video frame and returns a PNG byte stream.
  Future<Uint8List> capturePng() async {
    final video = _videoElement;
    if (video == null ||
        video.videoWidth == 0 ||
        video.videoHeight == 0) {
      throw StateError('Camera not ready for capture');
    }
    final canvas = html.CanvasElement(
      width: video.videoWidth,
      height: video.videoHeight,
    );
    final ctx = canvas.context2D;
    // Mirror the capture horizontally to match how the training data was
    // collected (Sign_to_speech/collect_data.py does `cv2.flip(frame, 1)`
    // on every webcam frame before extracting landmarks). This is the
    // selfie-view orientation the user also sees in the preview.
    ctx.save();
    ctx.translate(video.videoWidth, 0);
    ctx.scale(-1, 1);
    ctx.drawImage(video, 0, 0);
    ctx.restore();

    final dataUrl = canvas.toDataUrl('image/png');
    // Strip "data:image/png;base64," prefix.
    final base64 = dataUrl.split(',').last;
    return _base64Decode(base64);
  }

  Uint8List _base64Decode(String input) {
    // Use the JS atob + Uint8Array path; faster and works even when the
    // dart:convert tree-shaker drops base64Decode in release builds.
    final binary =
        js.context.callMethod('atob', [input]) as String;
    final bytes = Uint8List(binary.length);
    for (int i = 0; i < binary.length; i++) {
      bytes[i] = binary.codeUnitAt(i);
    }
    return bytes;
  }

  void stop() {
    try {
      js.context.callMethod('muteMateHandStop', []);
    } catch (_) {
      // Ignore — if the overlay never started, there is nothing to stop.
    }
    _mediaStream?.getTracks().forEach((t) => t.stop());
    _mediaStream = null;
    _videoElement?.srcObject = null;
  }

  void dispose() {
    stop();
  }
}
