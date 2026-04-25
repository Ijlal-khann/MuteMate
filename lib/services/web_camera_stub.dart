/// Stub implementation of [WebCamera] for non-web platforms.
/// The real implementation lives in `web_camera.dart` and is selected via
/// conditional imports based on `dart.library.html`.
import 'dart:typed_data';

import 'package:flutter/material.dart';

class WebCamera {
  Future<void> start() async {
    throw UnsupportedError('WebCamera is only available on web');
  }

  Widget buildPreview() {
    throw UnsupportedError('WebCamera is only available on web');
  }

  Future<Uint8List> capturePng() async {
    throw UnsupportedError('WebCamera is only available on web');
  }

  List<List<double>>? getLandmarks() => null;
  List<List<List<double>>> getAllLandmarks() => [];
  void stop() {}
  void dispose() {}
}
