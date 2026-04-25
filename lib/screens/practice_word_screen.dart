import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:mutemate/config/quiz_api_config.dart';
import 'package:mutemate/services/web_camera_stub.dart'
    if (dart.library.html) 'package:mutemate/services/web_camera.dart';
import 'package:video_player/video_player.dart';

// ─── Phase enum ─────────────────────────────────────────────────────────────

enum _Phase { watching, ready, countdown, recording, classifying, scored, completed }

// ─── Screen ─────────────────────────────────────────────────────────────────

class PracticeWordScreen extends StatefulWidget {
  /// The word to practice (lowercase, matching the MP4 filename in
  /// assets/instructor/ and the label the dynamic model was trained on).
  final String word;

  /// '1-hand' or '2-hand' — determines how landmarks are collected and
  /// which detection mode the server uses.
  final String mode;

  const PracticeWordScreen({
    super.key,
    required this.word,
    required this.mode,
  });

  @override
  State<PracticeWordScreen> createState() => _PracticeWordScreenState();
}

class _PracticeWordScreenState extends State<PracticeWordScreen> {
  static const int _maxAttempts = 3;
  static const double _passThreshold = 0.90;

  // Sequence collection params — matches the LSTM training setup
  // (SEQUENCE_LENGTH = 120 frames, TARGET_FPS = 30).
  static const int _seqLen = 120;
  static const Duration _frameInterval = Duration(milliseconds: 33);

  // ── state ──────────────────────────────────────────────────────────────────
  _Phase _phase = _Phase.watching;
  final List<double> _attemptConfs = [];
  double? _latestConf;
  String? _serverError;

  // Countdown (3-2-1) displayed on the camera preview.
  int _countdownValue = 3;
  Timer? _countdownTimer;

  // Recording progress (0.0 → 1.0).
  double _recordProgress = 0.0;

  // ── video ──────────────────────────────────────────────────────────────────
  VideoPlayerController? _videoController;
  bool _videoReady = false;
  bool _videoError = false;

  // ── camera ─────────────────────────────────────────────────────────────────
  WebCamera? _webCamera;
  bool _cameraReady = false;
  String? _cameraError;

  // ── display name (capitalised, underscores → spaces) ───────────────────────
  String get _displayWord {
    return widget.word
        .replaceAll('_', ' ')
        .split(' ')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  // ── lifecycle ──────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _videoController?.dispose();
    _webCamera?.dispose();
    super.dispose();
  }

  // ── video init ─────────────────────────────────────────────────────────────

  Future<void> _initVideo() async {
    try {
      final ctrl = VideoPlayerController.asset(
        'assets/instructor/${widget.word}.mp4',
      );
      await ctrl.initialize();
      ctrl.setLooping(true);
      await ctrl.play();
      if (!mounted) {
        ctrl.dispose();
        return;
      }
      setState(() {
        _videoController = ctrl;
        _videoReady = true;
      });
    } catch (e) {
      if (mounted) setState(() => _videoError = true);
    }
  }

  // ── camera init ────────────────────────────────────────────────────────────

  Future<void> _initCamera() async {
    if (!kIsWeb) {
      setState(() =>
          _cameraError = 'Camera practice only available on web (Chrome).');
      return;
    }
    try {
      final cam = WebCamera();
      cam.buildPreview();
      await cam.start();
      if (!mounted) {
        cam.dispose();
        return;
      }
      setState(() {
        _webCamera = cam;
        _cameraReady = true;
        _cameraError = null;
      });
    } catch (e) {
      if (mounted) setState(() => _cameraError = 'Camera error: $e');
    }
  }

  void _disposeCamera() {
    _webCamera?.dispose();
    _webCamera = null;
    _cameraReady = false;
  }

  // ── phase transitions ──────────────────────────────────────────────────────

  void _onReadyPressed() {
    _videoController?.pause();
    setState(() => _phase = _Phase.ready);
    _initCamera();
  }

  Future<void> _onWatchAgain() async {
    _disposeCamera();
    // Switch to the watching phase FIRST so the VideoPlayer widget is
    // mounted in the tree (and its underlying HTML <video> element is
    // re-attached) before we tell the controller to play. If we play()
    // before the widget mounts, Chrome can drop the request as it has
    // no visible target.
    if (!mounted) return;
    setState(() {
      _phase = _Phase.watching;
      _attemptConfs.clear();
      _latestConf = null;
      _serverError = null;
    });

    // Tear down the old controller and create a fresh one. This is the
    // most reliable way to recover from Chrome's autoplay-policy edge
    // cases that can leave the underlying <video> element in a stuck
    // "paused-and-detached" state after a long detour through the camera
    // / scored phases.
    final old = _videoController;
    _videoController = null;
    setState(() => _videoReady = false);
    try {
      await old?.pause();
      await old?.dispose();
    } catch (_) {}
    await _initVideo();
  }

  void _onStartSigning() {
    if (!_cameraReady) return;
    setState(() {
      _phase = _Phase.countdown;
      _countdownValue = 2;
    });
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_countdownValue <= 1) {
        t.cancel();
        _startRecording();
      } else {
        if (mounted) setState(() => _countdownValue--);
      }
    });
  }

  Future<void> _startRecording() async {
    if (!mounted) return;
    setState(() {
      _phase = _Phase.recording;
      _recordProgress = 0.0;
    });

    // Collect SEQUENCE_LENGTH frames at ~30 FPS using a periodic timer
    // to drive the progress indicator, plus a tight polling loop for the
    // actual landmark capture so we don't lose frames to Future overhead.
    final List<dynamic> sequence = [];
    final progressTimer = Timer.periodic(
      Duration(milliseconds: (_seqLen * 33) ~/ 40),
      (_) {
        if (mounted) {
          setState(() {
            _recordProgress =
                (_recordProgress + 1 / 40).clamp(0.0, 1.0);
          });
        }
      },
    );

    for (int i = 0; i < _seqLen; i++) {
      if (widget.mode == '2-hand') {
        final all = _webCamera?.getAllLandmarks() ?? [];
        sequence.add(all);
      } else {
        final lm = _webCamera?.getLandmarks();
        sequence.add(lm ?? List.generate(21, (_) => [0.0, 0.0, 0.0]));
      }
      if (i < _seqLen - 1) await Future<void>.delayed(_frameInterval);
    }

    progressTimer.cancel();
    if (!mounted) return;
    setState(() {
      _recordProgress = 1.0;
      _phase = _Phase.classifying;
    });

    await _evaluateSequence(sequence);
  }

  Future<void> _evaluateSequence(List<dynamic> sequence) async {
    if (!mounted) return;

    try {
      final response = await http
          .post(
            QuizApiConfig.predictDynamic(),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'target': widget.word,
              'mode': widget.mode,
              'sequence': sequence,
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (response.statusCode != 200) {
        setState(() {
          _serverError =
              'Server error (${response.statusCode}). Is the Flask server running?';
          _phase = _Phase.ready;
        });
        return;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final conf = (data['confidence'] as num).toDouble();

      _attemptConfs.add(conf);
      final avg = _attemptConfs.reduce((a, b) => a + b) / _attemptConfs.length;
      final allDone = _attemptConfs.length >= _maxAttempts;
      final passed = allDone && avg >= _passThreshold;

      setState(() {
        _latestConf = conf;
        _serverError = null;
        _phase = passed ? _Phase.completed : _Phase.scored;
      });
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _serverError = 'Server did not respond. Is the Flask server running?';
        _phase = _Phase.ready;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _serverError = 'Could not reach the server: $e';
        _phase = _Phase.ready;
      });
    }
  }

  void _onTryAgain() {
    // Dispose the old camera so its HtmlElementView platform-view is torn
    // down cleanly. _initCamera() creates a fresh WebCamera with a new
    // view-ID, which avoids the "frozen preview" that occurs when the
    // scored-phase removes the HtmlElementView from the tree and the same
    // stale view is re-mounted on the next ready phase.
    _disposeCamera();
    setState(() {
      _phase = _Phase.ready;
      _latestConf = null;
      _serverError = null;
      _cameraReady = false;
      _cameraError = null;
    });
    _initCamera();
  }

  // ── helpers ────────────────────────────────────────────────────────────────

  Color _confColor(double conf) {
    if (conf >= 0.90) return Colors.green.shade600;
    if (conf >= 0.80) return Colors.yellow.shade700;
    if (conf >= 0.60) return Colors.orange.shade600;
    return Colors.red.shade600;
  }

  String _confLabel(double conf) {
    if (conf >= 0.90) return 'Excellent!';
    if (conf >= 0.80) return 'Almost there!';
    if (conf >= 0.60) return 'Keep trying!';
    return 'Not quite yet';
  }

  // ── build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        backgroundColor: widget.mode == '1-hand'
            ? Colors.blue.shade700
            : Colors.purple.shade600,
        foregroundColor: Colors.white,
        title: Text(
          _displayWord,
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  widget.mode == '1-hand' ? '1 Hand' : '2 Hands',
                  style: GoogleFonts.nunito(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    switch (_phase) {
      case _Phase.watching:
        return _buildWatchingPhase();
      case _Phase.ready:
      case _Phase.countdown:
      case _Phase.recording:
      case _Phase.classifying:
        return _buildCameraPhase();
      case _Phase.scored:
        return _buildScoredPhase();
      case _Phase.completed:
        return _buildCompletedPhase();
    }
  }

  // ── phase UIs ──────────────────────────────────────────────────────────────

  Widget _buildWatchingPhase() {
    return Column(
      children: [
        // Attempt progress indicator
        _buildAttemptChips(),
        // Video card
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                color: Colors.black,
                child: _videoError
                    ? Center(
                        child: Text(
                          'Video could not be loaded.',
                          style: GoogleFonts.nunito(color: Colors.white70),
                        ),
                      )
                    : !_videoReady
                        ? const Center(
                            child: CircularProgressIndicator(
                                color: Colors.white),
                          )
                        : AspectRatio(
                            aspectRatio:
                                _videoController!.value.aspectRatio,
                            child: VideoPlayer(_videoController!),
                          ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            children: [
              Text(
                'Watch how to sign "${_displayWord}"',
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  color: Colors.grey.shade700,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _videoReady ? _onReadyPressed : null,
                  icon: const Icon(Icons.videocam_rounded),
                  label: Text(
                    "I'm Ready to Sign →",
                    style: GoogleFonts.nunito(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.mode == '1-hand'
                        ? Colors.blue.shade700
                        : Colors.purple.shade600,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCameraPhase() {
    return Column(
      children: [
        _buildAttemptChips(),
        // Camera preview with overlays
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Stack(
              children: [
                // Camera box
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    color: Colors.black,
                    child: _cameraError != null
                        ? Center(
                            child: Text(
                              _cameraError!,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.nunito(
                                  color: Colors.white70),
                            ),
                          )
                        : !_cameraReady
                            ? const Center(
                                child: CircularProgressIndicator(
                                    color: Colors.white),
                              )
                            : SizedBox.expand(
                                child: _webCamera!.buildPreview(),
                              ),
                  ),
                ),
                // Countdown overlay
                if (_phase == _Phase.countdown)
                  Center(
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '$_countdownValue',
                          style: GoogleFonts.nunito(
                            fontSize: 56,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                // Recording progress bar at bottom of camera
                if (_phase == _Phase.recording)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(16)),
                      child: LinearProgressIndicator(
                        value: _recordProgress,
                        minHeight: 8,
                        backgroundColor: Colors.white24,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          widget.mode == '1-hand'
                              ? Colors.blue.shade300
                              : Colors.purple.shade300,
                        ),
                      ),
                    ),
                  ),
                // "Classifying..." overlay shown while we wait for the
                // server's verdict on the recorded sequence. Without this
                // the user sees a 100%-filled bar and a frozen camera and
                // assumes the app is stuck.
                if (_phase == _Phase.classifying)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 56,
                              height: 56,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 4,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Analyzing your sign...',
                              style: GoogleFonts.nunito(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                // Two-hand reminder badge
                if (widget.mode == '2-hand')
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.purple.shade600,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.front_hand_rounded,
                              color: Colors.white, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            'Use BOTH hands',
                            style: GoogleFonts.nunito(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        // Error banner
        if (_serverError != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Text(
                _serverError!,
                style: GoogleFonts.nunito(
                    color: Colors.red.shade800, fontSize: 13),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        // Bottom action area
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            children: [
              if (_phase == _Phase.ready)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _onWatchAgain,
                        icon: const Icon(Icons.play_circle_outline_rounded),
                        label: Text('Watch Again',
                            style: GoogleFonts.nunito(
                                fontWeight: FontWeight.bold)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.grey.shade700,
                          padding:
                              const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: _cameraReady ? _onStartSigning : null,
                        icon: const Icon(Icons.fiber_manual_record_rounded),
                        label: Text(
                          'Start Signing',
                          style: GoogleFonts.nunito(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: widget.mode == '1-hand'
                              ? Colors.blue.shade700
                              : Colors.purple.shade600,
                          foregroundColor: Colors.white,
                          padding:
                              const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
              if (_phase == _Phase.countdown)
                SizedBox(
                  height: 50,
                  child: Center(
                    child: Text(
                      'Get ready to sign!',
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              if (_phase == _Phase.recording)
                SizedBox(
                  height: 50,
                  child: Center(
                    child: Text(
                      'Signing... hold for 4 seconds',
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              if (_phase == _Phase.classifying)
                const SizedBox(height: 50),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildScoredPhase() {
    final conf = _latestConf ?? 0.0;
    final pct = (conf * 100).round();
    final color = _confColor(conf);
    final label = _confLabel(conf);
    final avgConf = _attemptConfs.isNotEmpty
        ? _attemptConfs.reduce((a, b) => a + b) / _attemptConfs.length
        : 0.0;
    final attemptsLeft = _maxAttempts - _attemptConfs.length;
    final allUsed = _attemptConfs.length >= _maxAttempts;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Column(
        children: [
          _buildAttemptChips(),
          const SizedBox(height: 20),
          // Big confidence number
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withValues(alpha: 0.3), width: 2),
            ),
            child: Column(
              children: [
                Text(
                  '$pct%',
                  style: GoogleFonts.nunito(
                    fontSize: 72,
                    fontWeight: FontWeight.bold,
                    color: color,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  style: GoogleFonts.nunito(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 16),
                // Confidence bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: conf,
                    minHeight: 14,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
                const SizedBox(height: 12),
                // Threshold indicator
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      conf >= _passThreshold
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: color,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Pass threshold: 90%',
                      style: GoogleFonts.nunito(
                          fontSize: 13, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Attempt history
          if (_attemptConfs.length > 1) ...[
            Text(
              'Your attempts:',
              style: GoogleFonts.nunito(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_attemptConfs.length, (i) {
                final c = _attemptConfs[i];
                final cl = _confColor(c);
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Column(
                    children: [
                      Text(
                        'Attempt ${i + 1}',
                        style: GoogleFonts.nunito(
                            fontSize: 11, color: Colors.grey.shade500),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: cl.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: cl),
                        ),
                        child: Text(
                          '${(c * 100).round()}%',
                          style: GoogleFonts.nunito(
                              fontWeight: FontWeight.bold,
                              color: cl,
                              fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
            if (allUsed) ...[
              const SizedBox(height: 12),
              Text(
                'Average: ${(avgConf * 100).round()}%  —  '
                'Need 90% average to pass',
                style: GoogleFonts.nunito(
                    fontSize: 13, color: Colors.grey.shade600),
              ),
            ],
            const SizedBox(height: 16),
          ],
          // Action buttons
          if (!allUsed) ...[
            Text(
              '$attemptsLeft attempt${attemptsLeft == 1 ? '' : 's'} remaining',
              style: GoogleFonts.nunito(
                  fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _onWatchAgain,
                    icon: const Icon(Icons.play_circle_outline_rounded),
                    label: Text('Watch Again',
                        style: GoogleFonts.nunito(
                            fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.grey.shade700,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: _onTryAgain,
                    icon: const Icon(Icons.replay_rounded),
                    label: Text(
                      'Try Again',
                      style: GoogleFonts.nunito(
                          fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: widget.mode == '1-hand'
                          ? Colors.blue.shade700
                          : Colors.purple.shade600,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            // All attempts used, didn't pass
            Text(
              'You used all 3 attempts. Watch the video again and try once more!',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                  fontSize: 14, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _onWatchAgain,
                icon: const Icon(Icons.replay_rounded),
                label: Text(
                  'Watch Again & Retry',
                  style: GoogleFonts.nunito(
                      fontWeight: FontWeight.bold, fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange.shade600,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCompletedPhase() {
    final avg = _attemptConfs.reduce((a, b) => a + b) / _attemptConfs.length;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 40, 20, 32),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(20),
              border:
                  Border.all(color: Colors.green.shade300, width: 2),
            ),
            child: Column(
              children: [
                const Icon(Icons.emoji_events_rounded,
                    size: 72, color: Colors.amber),
                const SizedBox(height: 16),
                Text(
                  'Excellent!',
                  style: GoogleFonts.nunito(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'You passed "${_displayWord}" with an average of\n'
                  '${(avg * 100).round()}% accuracy!',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(
                    fontSize: 16,
                    color: Colors.green.shade800,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Attempt history
          Text(
            'Your 3 attempts:',
            style: GoogleFonts.nunito(
                fontSize: 13,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_attemptConfs.length, (i) {
              final c = _attemptConfs[i];
              final cl = _confColor(c);
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  children: [
                    Text(
                      'Attempt ${i + 1}',
                      style: GoogleFonts.nunito(
                          fontSize: 11, color: Colors.grey.shade500),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: cl.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: cl),
                      ),
                      child: Text(
                        '${(c * 100).round()}%',
                        style: GoogleFonts.nunito(
                            fontWeight: FontWeight.bold,
                            color: cl,
                            fontSize: 15),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
          const SizedBox(height: 32),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _onWatchAgain,
                  icon: const Icon(Icons.replay_rounded),
                  label: Text('Practice Again',
                      style: GoogleFonts.nunito(
                          fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.grey.shade700,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: Text(
                    'Back to List',
                    style: GoogleFonts.nunito(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── reusable attempt-chip row ──────────────────────────────────────────────

  Widget _buildAttemptChips() {
    final accentColor = widget.mode == '1-hand'
        ? Colors.blue.shade700
        : Colors.purple.shade600;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Attempt: ',
            style: GoogleFonts.nunito(
                fontSize: 13,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w600),
          ),
          ...List.generate(_maxAttempts, (i) {
            final done = i < _attemptConfs.length;
            final current = i == _attemptConfs.length &&
                (_phase == _Phase.ready ||
                    _phase == _Phase.countdown ||
                    _phase == _Phase.recording ||
                    _phase == _Phase.classifying);
            final passed =
                done && _attemptConfs[i] >= _passThreshold;
            Color chipColor = Colors.grey.shade300;
            if (current) chipColor = accentColor.withValues(alpha: 0.3);
            if (done) chipColor = passed ? Colors.green.shade400 : Colors.red.shade400;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: chipColor,
                  border: current
                      ? Border.all(color: accentColor, width: 2)
                      : null,
                ),
                child: Center(
                  child: done
                      ? Icon(
                          passed ? Icons.check : Icons.close,
                          color: Colors.white,
                          size: 18,
                        )
                      : Text(
                          '${i + 1}',
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.bold,
                            color: current ? accentColor : Colors.grey.shade600,
                            fontSize: 14,
                          ),
                        ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
