import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/screens/dashboard_screen.dart';
import 'package:mutemate/services/face_service.dart';
import 'package:mutemate/services/supabase_service.dart';

/// Shown immediately after a child logs in.
/// The child looks at the camera; their face embedding is captured and stored
/// in Supabase's `face_embeddings` table (upserted so repeated logins refresh it).
/// After a successful save the child is forwarded to [DashboardScreen].
///
/// Route arguments: Map<String, String>{'role': 'child'}
class FaceEnrollmentScreen extends StatefulWidget {
  static const String routeName = '/face-enrollment';

  const FaceEnrollmentScreen({super.key});

  @override
  State<FaceEnrollmentScreen> createState() => _FaceEnrollmentScreenState();
}

class _FaceEnrollmentScreenState extends State<FaceEnrollmentScreen> {
  late final FaceDetectionService _detector;

  bool _isInitializing = true;
  bool _isFaceDetected = false;
  bool _isCapturing = false;
  bool _isSaving = false;
  bool _success = false;
  String? _errorMessage;
  String _statusText = 'Loading camera…';

  @override
  void initState() {
    super.initState();
    _detector = FaceService.createDetectionService();
    _init();
  }

  Future<void> _init() async {
    try {
      setState(() => _statusText = 'Loading face detection models…');
      await _detector.initialize();

      setState(() => _statusText = 'Starting camera…');
      // buildPreview must be called before startCamera on web
      // We trigger a rebuild so buildPreview() runs, then start camera
      setState(() => _isInitializing = false);

      // Wait one frame for the widget tree to build the preview widget
      await Future.delayed(const Duration(milliseconds: 300));
      await _detector.startCamera();

      setState(() => _statusText = 'Position your face in the frame');

      _detector.faceDetectedStream.listen((detected) {
        if (mounted) setState(() => _isFaceDetected = detected);
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _errorMessage = 'Could not start camera.\n${e.toString()}';
        });
      }
    }
  }

  Future<void> _captureAndSave() async {
    if (_isCapturing || _isSaving) return;

    setState(() {
      _isCapturing = true;
      _statusText = 'Capturing face…';
    });

    final embedding = await _detector.captureAndExtractEmbedding();

    if (embedding == null) {
      if (mounted) {
        setState(() {
          _isCapturing = false;
          _statusText = 'No face detected — please try again';
        });
      }
      return;
    }

    setState(() {
      _isCapturing = false;
      _isSaving = true;
      _statusText = 'Saving face data…';
    });

    final user = SupabaseService.currentUser;
    if (user == null) {
      setState(() {
        _isSaving = false;
        _errorMessage = 'Session expired. Please log in again.';
      });
      return;
    }

    final saved = await FaceService.storeEmbedding(user.id, embedding);

    if (!mounted) return;
    if (saved) {
      setState(() {
        _isSaving = false;
        _success = true;
        _statusText = 'Face saved successfully!';
      });
      _detector.stopCamera();

      await Future.delayed(const Duration(seconds: 1));
      if (mounted) _navigateToDashboard();
    } else {
      setState(() {
        _isSaving = false;
        _statusText = 'Save failed — tap to try again';
      });
    }
  }

  void _navigateToDashboard() {
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, String>?;
    final role = args?['role'] ?? 'child';
    Navigator.pushReplacementNamed(
      context,
      DashboardScreen.routeName,
      arguments: <String, String>{'role': role},
    );
  }

  @override
  void dispose() {
    _detector.dispose();
    super.dispose();
  }

  // ─── UI ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: _errorMessage != null
            ? _buildErrorView()
            : _success
                ? _buildSuccessView()
                : _buildMainView(),
      ),
    );
  }

  Widget _buildMainView() {
    return Stack(
      children: [
        // ── Camera preview (fills screen) ──────────────────────────
        Positioned.fill(
          child: _isInitializing
              ? const Center(child: CircularProgressIndicator(color: Colors.white))
              : _detector.buildPreview(),
        ),

        // ── Face detection ring overlay ───────────────────────────
        if (!_isInitializing)
          Positioned.fill(
            child: CustomPaint(
              painter: _FaceOvalPainter(detected: _isFaceDetected),
            ),
          ),

        // ── Top header ────────────────────────────────────────────
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black87, Colors.transparent],
              ),
            ),
            child: Column(
              children: [
                Text(
                  'Face Setup',
                  style: GoogleFonts.nunito(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'We save your face so you can take quizzes securely',
                  style: GoogleFonts.nunito(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),

        // ── Bottom controls ───────────────────────────────────────
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Colors.black87, Colors.transparent],
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Status indicator
                _buildStatusChip(),
                const SizedBox(height: 20),
                // Capture button
                _buildCaptureButton(),
                const SizedBox(height: 8),
                Text(
                  'Look directly at the camera',
                  style: GoogleFonts.nunito(
                    color: Colors.white60,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusChip() {
    final color = _isFaceDetected ? Colors.green : Colors.orange;
    final icon = _isFaceDetected ? Icons.face : Icons.face_retouching_off;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        border: Border.all(color: color.withOpacity(0.6)),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Text(
            _statusText,
            style: GoogleFonts.nunito(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          if (_isCapturing || _isSaving) ...[
            const SizedBox(width: 10),
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: color,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCaptureButton() {
    final canCapture = _isFaceDetected && !_isCapturing && !_isSaving;
    return GestureDetector(
      onTap: canCapture ? _captureAndSave : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: canCapture ? Colors.green : Colors.white24,
          border: Border.all(color: Colors.white54, width: 3),
          boxShadow: canCapture
              ? [
                  BoxShadow(
                    color: Colors.green.withOpacity(0.5),
                    blurRadius: 20,
                    spreadRadius: 4,
                  )
                ]
              : null,
        ),
        child: Icon(
          Icons.camera_alt_rounded,
          color: canCapture ? Colors.white : Colors.white38,
          size: 32,
        ),
      ),
    );
  }

  Widget _buildSuccessView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.15),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.green, width: 2),
            ),
            child: const Icon(Icons.check_circle, color: Colors.green, size: 64),
          ),
          const SizedBox(height: 24),
          Text(
            'Face Saved!',
            style: GoogleFonts.nunito(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Taking you to the dashboard…',
            style: GoogleFonts.nunito(color: Colors.white60, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 64),
            const SizedBox(height: 20),
            Text(
              _errorMessage!,
              style: GoogleFonts.nunito(color: Colors.white, fontSize: 15),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() => _errorMessage = null);
                    _init();
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
                const SizedBox(width: 16),
                TextButton(
                  onPressed: _navigateToDashboard,
                  child: Text(
                    'Skip for now',
                    style: GoogleFonts.nunito(color: Colors.white60),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Draws an oval/ellipse guide in the centre of the camera view.
/// Turns green when a face is detected.
class _FaceOvalPainter extends CustomPainter {
  final bool detected;
  const _FaceOvalPainter({required this.detected});

  @override
  void paint(Canvas canvas, Size size) {
    final color = detected ? Colors.green : Colors.white54;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    final cx = size.width / 2;
    final cy = size.height * 0.42;
    final rx = size.width * 0.32;
    final ry = size.height * 0.28;

    canvas.drawOval(Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2), paint);

    // Corner tick marks for visual flair
    final tickPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    const tickLen = 20.0;
    // Top-left
    canvas.drawLine(Offset(cx - rx, cy), Offset(cx - rx, cy - tickLen), tickPaint);
    canvas.drawLine(Offset(cx - rx, cy), Offset(cx - rx + tickLen, cy), tickPaint);
    // Top-right
    canvas.drawLine(Offset(cx + rx, cy), Offset(cx + rx, cy - tickLen), tickPaint);
    canvas.drawLine(Offset(cx + rx, cy), Offset(cx + rx - tickLen, cy), tickPaint);
    // Bottom-left
    canvas.drawLine(Offset(cx - rx, cy + ry), Offset(cx - rx, cy + ry - tickLen), tickPaint);
    // Bottom-right
    canvas.drawLine(Offset(cx + rx, cy + ry), Offset(cx + rx, cy + ry - tickLen), tickPaint);
  }

  @override
  bool shouldRepaint(_FaceOvalPainter old) => old.detected != detected;
}
