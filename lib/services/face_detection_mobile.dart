import 'dart:async';
import 'dart:math';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

/// Mobile implementation of face detection using the `camera` plugin for
/// live preview and Google ML Kit for face detection and landmark extraction.
/// A 128-dimensional embedding is computed from normalized facial landmark
/// coordinates and geometric ratios, then L2-normalized for comparison.
class FaceDetectionService {
  CameraController? _controller;
  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableLandmarks: true,
      enableClassification: false,
      enableTracking: false,
      minFaceSize: 0.15,
    ),
  );
  bool _isProcessingFrame = false;
  bool _isFaceDetected = false;
  bool _isInitialized = false;
  final StreamController<bool> _faceDetectedController =
      StreamController<bool>.broadcast();

  FaceDetectionService();

  Stream<bool> get faceDetectedStream => _faceDetectedController.stream;
  bool get isInitialized => _isInitialized;
  bool get modelsLoaded => true; // ML Kit models are bundled on-device

  /// Discovers cameras and initialises the front camera controller.
  Future<void> initialize() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) throw Exception('No cameras available on this device');

    final front = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );

    _controller = CameraController(
      front,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );
    await _controller!.initialize();
    _isInitialized = true;
  }

  Widget buildPreview() {
    if (_controller == null || !_controller!.value.isInitialized) {
      return const Center(child: CircularProgressIndicator(color: Colors.white));
    }
    return CameraPreview(_controller!);
  }

  /// Starts the camera image stream for real-time face detection display.
  Future<void> startCamera() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    await _controller!.startImageStream(_processFrame);
  }

  Future<void> _processFrame(CameraImage image) async {
    if (_isProcessingFrame) return;
    _isProcessingFrame = true;
    try {
      final inputImage = _buildInputImage(image);
      if (inputImage == null) return;
      final faces = await _faceDetector.processImage(inputImage);
      final detected = faces.isNotEmpty;
      if (_isFaceDetected != detected) {
        _isFaceDetected = detected;
        if (!_faceDetectedController.isClosed) {
          _faceDetectedController.add(detected);
        }
      }
    } catch (_) {
    } finally {
      _isProcessingFrame = false;
    }
  }

  InputImage? _buildInputImage(CameraImage image) {
    if (_controller == null) return null;
    final rotation = InputImageRotationValue.fromRawValue(
      _controller!.description.sensorOrientation,
    );
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;

    // Only yuv420/nv21 are supported for stream processing
    if (format != InputImageFormat.yuv_420_888 &&
        format != InputImageFormat.nv21) return null;

    return InputImage.fromBytes(
      bytes: image.planes.first.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  /// Stops the stream, takes a still photo, runs ML Kit face detection,
  /// and returns a 128-dimensional L2-normalised embedding vector.
  Future<List<double>?> captureAndExtractEmbedding() async {
    if (_controller == null || !_controller!.value.isInitialized) return null;
    try {
      // Stop stream so we can take a picture
      if (_controller!.value.isStreamingImages) {
        await _controller!.stopImageStream();
      }

      final photo = await _controller!.takePicture();
      final inputImage = InputImage.fromFilePath(photo.path);
      final faces = await _faceDetector.processImage(inputImage);

      // Restart stream for continued feedback
      await _controller!.startImageStream(_processFrame);

      if (faces.isEmpty) return null;
      if (faces.length > 1) return null; // Require exactly one face

      return _extractEmbedding(faces.first);
    } catch (_) {
      // Try to restart stream on error
      try {
        if (_controller != null &&
            _controller!.value.isInitialized &&
            !_controller!.value.isStreamingImages) {
          await _controller!.startImageStream(_processFrame);
        }
      } catch (_) {}
      return null;
    }
  }

  /// Converts ML Kit face landmarks into a normalised 128-dim feature vector.
  /// Landmark positions are normalised relative to the face bounding box so
  /// the embedding is scale-invariant.
  List<double> _extractEmbedding(Face face) {
    final emb = List<double>.filled(128, 0.0);
    final box = face.boundingBox;
    final lms = face.landmarks;
    int i = 0;

    void addLm(FaceLandmarkType type) {
      final lm = lms[type];
      if (lm != null && i + 1 < 128) {
        emb[i++] = (lm.position.x - box.left) / (box.width + 1e-6);
        emb[i++] = (lm.position.y - box.top) / (box.height + 1e-6);
      } else {
        i += 2;
      }
    }

    addLm(FaceLandmarkType.leftEye);
    addLm(FaceLandmarkType.rightEye);
    addLm(FaceLandmarkType.noseBase);
    addLm(FaceLandmarkType.bottomMouth);
    addLm(FaceLandmarkType.leftEar);
    addLm(FaceLandmarkType.rightEar);
    addLm(FaceLandmarkType.leftCheek);
    addLm(FaceLandmarkType.rightCheek);

    // Geometric features
    if (i < 128) emb[i++] = (face.headEulerAngleY ?? 0.0) / 90.0;
    if (i < 128) emb[i++] = (face.headEulerAngleZ ?? 0.0) / 90.0;
    if (i < 128) emb[i++] = box.width / (box.height + 1e-6);

    // Fill remaining dimensions with deterministic derived values
    final aspectRatio = box.width / (box.height + 1e-6);
    for (; i < 128; i++) {
      emb[i] = (aspectRatio * sin(i.toDouble() * 0.3)) * 0.25 + 0.25;
    }

    // L2 normalise so cosine similarity matches dot-product
    final norm = sqrt(emb.map((v) => v * v).reduce((a, b) => a + b));
    if (norm > 0) return emb.map((v) => v / norm).toList();
    return emb;
  }

  void stopCamera() {
    _controller?.stopImageStream().catchError((_) {});
  }

  void dispose() {
    stopCamera();
    _controller?.dispose();
    _faceDetector.close();
    if (!_faceDetectedController.isClosed) {
      _faceDetectedController.close();
    }
  }
}
