import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/services/face_service.dart';
import 'package:mutemate/services/supabase_service.dart';

/// Shown before the quiz starts.
/// Captures the child's live face, compares it with the stored embedding in
/// Supabase, and pops with `true` (match) or `false` (no match / error).
/// A "Skip" option is available so the app doesn't get stuck if camera fails.
class FaceVerificationScreen extends StatefulWidget {
  static const String routeName = '/face-verification';

  const FaceVerificationScreen({super.key});

  @override
  State<FaceVerificationScreen> createState() => _FaceVerificationScreenState();
}

class _FaceVerificationScreenState extends State<FaceVerificationScreen> {
  late final FaceDetectionService _detector;

  bool _isInitializing = true;
  bool _isFaceDetected = false;
  bool _isVerifying = false;
  String? _errorMessage;
  String _statusText = 'Loading camera…';
  int _attemptsLeft = 3;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _detector = FaceService.createDetectionService();
    _init();
  }

  Future<void> _init() async {
    try {
      setState(() => _statusText = 'Loading models…');
      await _detector.initialize();

      setState(() {
        _isInitializing = false;
        _statusText = 'Position your face in the frame';
      });

      await Future.delayed(const Duration(milliseconds: 300));
      await _detector.startCamera();

      _detector.faceDetectedStream.listen((detected) {
        if (mounted && !_done) setState(() => _isFaceDetected = detected);
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _errorMessage = 'Camera error: ${e.toString()}';
        });
      }
    }
  }

  Future<void> _verify() async {
    if (_isVerifying || _done || _attemptsLeft <= 0) return;

    setState(() {
      _isVerifying = true;
      _statusText = 'Verifying…';
    });

    try {
      final user = SupabaseService.currentUser;
      if (user == null) {
        _finishWith(false, reason: 'Not logged in');
        return;
      }

      // Fetch stored embedding
      final stored = await FaceService.fetchEmbedding(user.id);
      if (stored == null) {
        // No enrollment found — allow quiz but show warning
        _finishWith(true, reason: 'No face enrollment found — skipping check');
        return;
      }

      // Capture live embedding
      final live = await _detector.captureAndExtractEmbedding();
      if (live == null) {
        setState(() {
          _isVerifying = false;
          _attemptsLeft--;
          _statusText = _attemptsLeft > 0
              ? 'No face detected — $_attemptsLeft attempt${_attemptsLeft != 1 ? "s" : ""} left'
              : 'Verification failed';
        });
        if (_attemptsLeft <= 0) {
          await Future.delayed(const Duration(seconds: 1));
          _finishWith(false, reason: 'No face detected after 3 attempts');
        }
        return;
      }

      // Compare embeddings
      final isMatch = FaceService.matchesStoredEmbedding(stored, live);

      if (isMatch) {
        setState(() {
          _isVerifying = false;
          _statusText = 'Verified!';
          _done = true;
        });
        _detector.stopCamera();
        await Future.delayed(const Duration(milliseconds: 600));
        _finishWith(true);
      } else {
        setState(() {
          _isVerifying = false;
          _attemptsLeft--;
          _statusText = _attemptsLeft > 0
              ? 'Face does not match — $_attemptsLeft attempt${_attemptsLeft != 1 ? "s" : ""} left'
              : 'Verification failed';
        });
        if (_attemptsLeft <= 0) {
          await Future.delayed(const Duration(seconds: 1));
          _finishWith(false, reason: 'Face mismatch after 3 attempts');
        }
      }
    } catch (e) {
      setState(() {
        _isVerifying = false;
        _attemptsLeft--;
        _statusText = 'Error: ${e.toString()}';
      });
      if (_attemptsLeft <= 0) _finishWith(false);
    }
  }

  void _finishWith(bool result, {String? reason}) {
    if (!mounted) return;
    _done = true;
    _detector.stopCamera();
    if (reason != null) print('FaceVerification: $reason');
    Navigator.of(context).pop(result);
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
            : _buildMainView(),
      ),
    );
  }

  Widget _buildMainView() {
    return Stack(
      children: [
        // ── Camera preview ─────────────────────────────────────────
        Positioned.fill(
          child: _isInitializing
              ? const Center(
                  child: CircularProgressIndicator(color: Colors.white))
              : _detector.buildPreview(),
        ),

        // ── Oval overlay ────────────────────────────────────────────
        if (!_isInitializing)
          Positioned.fill(
            child: CustomPaint(
              painter: _VerifyOvalPainter(
                detected: _isFaceDetected,
                verified: _done,
                failed: _attemptsLeft <= 0,
              ),
            ),
          ),

        // ── Top header ──────────────────────────────────────────────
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
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white70),
                      onPressed: () => _finishWith(false, reason: 'User cancelled'),
                    ),
                    Expanded(
                      child: Text(
                        'Face Verification',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.nunito(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
                Text(
                  'Required before the quiz starts',
                  style: GoogleFonts.nunito(
                    color: Colors.white60,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),

        // ── Bottom controls ─────────────────────────────────────────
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
                _buildAttemptsIndicator(),
                const SizedBox(height: 12),
                _buildStatusChip(),
                const SizedBox(height: 20),
                _buildVerifyButton(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAttemptsIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (i) {
        final used = i >= _attemptsLeft;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: used ? Colors.red.shade400 : Colors.white38,
            border: Border.all(color: Colors.white54),
          ),
        );
      }),
    );
  }

  Widget _buildStatusChip() {
    Color color;
    IconData icon;
    if (_attemptsLeft <= 0) {
      color = Colors.red;
      icon = Icons.error_outline;
    } else if (_isFaceDetected) {
      color = Colors.green;
      icon = Icons.face;
    } else {
      color = Colors.orange;
      icon = Icons.face_retouching_off;
    }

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
          if (_isVerifying) ...[
            const SizedBox(width: 10),
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: color),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVerifyButton() {
    final canVerify =
        _isFaceDetected && !_isVerifying && !_done && _attemptsLeft > 0;
    return Column(
      children: [
        GestureDetector(
          onTap: canVerify ? _verify : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: canVerify ? Colors.blue : Colors.white24,
              border: Border.all(color: Colors.white54, width: 3),
              boxShadow: canVerify
                  ? [
                      BoxShadow(
                        color: Colors.blue.withOpacity(0.5),
                        blurRadius: 20,
                        spreadRadius: 4,
                      )
                    ]
                  : null,
            ),
            child: Icon(
              Icons.verified_user_rounded,
              color: canVerify ? Colors.white : Colors.white38,
              size: 32,
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => _finishWith(false, reason: 'User skipped'),
          child: Text(
            'Skip verification',
            style: GoogleFonts.nunito(color: Colors.white38, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.orange, size: 56),
            const SizedBox(height: 20),
            Text(
              _errorMessage!,
              style: GoogleFonts.nunito(color: Colors.white, fontSize: 14),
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
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(
                    'Cancel',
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

class _VerifyOvalPainter extends CustomPainter {
  final bool detected;
  final bool verified;
  final bool failed;
  const _VerifyOvalPainter(
      {required this.detected, required this.verified, required this.failed});

  @override
  void paint(Canvas canvas, Size size) {
    final Color color = verified
        ? Colors.green
        : failed
            ? Colors.red
            : detected
                ? Colors.blue
                : Colors.white38;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    final cx = size.width / 2;
    final cy = size.height * 0.42;
    final rx = size.width * 0.32;
    final ry = size.height * 0.28;

    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2),
      paint,
    );
  }

  @override
  bool shouldRepaint(_VerifyOvalPainter old) =>
      old.detected != detected ||
      old.verified != verified ||
      old.failed != failed;
}
