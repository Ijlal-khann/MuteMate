import 'dart:async';
import 'dart:convert';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:mutemate/config/quiz_api_config.dart';
import 'package:mutemate/screens/face_verification_screen.dart';
import 'package:mutemate/services/reward_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/services/web_camera_stub.dart'
    if (dart.library.html) 'package:mutemate/services/web_camera.dart';
import 'package:mutemate/widgets/claim_celebration.dart';
import 'package:mutemate/utils/responsive_helper.dart';
import 'package:mutemate/services/foxie_feedback_service.dart';

// To manage the different stages of the quiz interaction
enum QuizState { instructing, evaluating, feedback }

/// Which family of static signs the quiz is drawing questions from.
enum QuizMode { letters, digits }

/// Arguments passed to [QuizScreen] via `Navigator.pushNamed`.
class QuizArgs {
  final QuizMode mode;
  const QuizArgs({required this.mode});
}

class QuizScreen extends StatefulWidget {
  static const String routeName = '/quiz';
  final QuizMode mode;
  const QuizScreen({super.key, this.mode = QuizMode.letters});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  // Static letter pool. J and Z live in the dynamic model and are excluded.
  // G, O and T are also excluded because the current static model is
  // unreliable on those signs and we don't want quiz-takers tripping on
  // model errors that aren't their fault.
  static const List<String> _letterPool = [
    'A', 'B', 'C', 'D', 'E', 'F', 'H', 'I',
    'K', 'L', 'M', 'N', 'P', 'Q', 'R', 'S',
    'U', 'V', 'W', 'X', 'Y',
  ];

  // Digits 0-10 match DIGIT_CLASSES in Sign_to_speech/config.py
  static const List<String> _digitPool = [
    '0', '1', '2', '3', '4', '5', '6', '7', '8', '9', '10',
  ];

  // --- Quiz State ---
  QuizState _quizState = QuizState.instructing;
  int _currentQuestionIndex = 1;
  final int _totalQuestions = 5;
  int _correctCount = 0;

  // The camera box gets a green/red border flash for ~1.2s after each
  // verdict; it is the ONLY per-question feedback the user sees. No
  // textual prediction or confidence is rendered on the quiz screen.
  Color? _flashBorderColor;
  static const Duration _flashDuration = Duration(milliseconds: 1200);

  // Per-question history captured at evaluation time. Drives the final
  // results dialog (which targets were right / wrong). Errors that DO
  // NOT consume a question (no-hand, server unreachable) never append
  // here.
  final List<_QuizResultEntry> _history = [];

  // --- Timer State ---
  Timer? _timer;
  int _remainingSeconds = 30;
  final int _timePerQuestion = 30;

  // --- Questions (populated in initState based on mode) ---
  late final List<String> _questions;

  // --- Camera State ---
  // On mobile we use the `camera` plugin; on web we use a raw dart:html
  // VideoElement (see services/web_camera.dart) because `camera_web`
  // conflicts with the face-verification HtmlElementView that just ran.
  CameraController? _cameraController;
  WebCamera? _webCamera;
  bool _cameraReady = false;
  String? _cameraError;

  bool _verificationPassed = false;

  @override
  void initState() {
    super.initState();
    _questions = _pickQuestions(widget.mode);
    // Run face verification after the first frame so Navigator is available
    WidgetsBinding.instance.addPostFrameCallback((_) => _runFaceVerification());
  }

  /// Shuffle the pool for the chosen mode and take 5 unique questions.
  List<String> _pickQuestions(QuizMode mode) {
    final pool = List<String>.from(
      mode == QuizMode.digits ? _digitPool : _letterPool,
    );
    pool.shuffle();
    return pool.take(_totalQuestions).toList();
  }

  Future<void> _initCamera() async {
    // Give the previous screen's camera stream (face verification) a moment
    // to fully release the webcam - especially on web/Chrome where the
    // hardware lock is not released synchronously.
    await Future.delayed(const Duration(milliseconds: 800));

    if (kIsWeb) {
      await _initWebCamera();
    } else {
      await _initMobileCamera();
    }
  }

  Future<void> _initWebCamera() async {
    const int maxAttempts = 4;
    Object? lastError;
    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      if (!mounted) return;
      try {
        final cam = WebCamera();
        // buildPreview() registers the platform view - must run before start()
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
        return;
      } catch (e) {
        lastError = e;
        await Future.delayed(Duration(milliseconds: 600 * attempt));
      }
    }
    if (mounted) {
      setState(() => _cameraError =
          'Camera could not be opened after $maxAttempts attempts.\n$lastError');
    }
  }

  Future<void> _initMobileCamera() async {
    const int maxAttempts = 4;
    Object? lastError;

    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      if (!mounted) return;
      try {
        final cameras = await availableCameras();
        if (cameras.isEmpty) {
          setState(() => _cameraError = 'No cameras available on this device');
          return;
        }
        final front = cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
          orElse: () => cameras.first,
        );
        final controller = CameraController(
          front,
          ResolutionPreset.medium,
          enableAudio: false,
        );
        await controller.initialize();
        if (!mounted) {
          await controller.dispose();
          return;
        }
        setState(() {
          _cameraController = controller;
          _cameraReady = true;
          _cameraError = null;
        });
        return;
      } catch (e) {
        lastError = e;
        await Future.delayed(Duration(milliseconds: 600 * attempt));
      }
    }

    if (mounted) {
      setState(() => _cameraError =
          'Camera could not be opened after $maxAttempts attempts.\n$lastError');
    }
  }

  Future<void> _runFaceVerification() async {
    if (!mounted) return;
    final result = await Navigator.pushNamed(
      context,
      FaceVerificationScreen.routeName,
    ) as bool?;

    if (!mounted) return;
    if (result == true) {
      setState(() => _verificationPassed = true);
      await _initCamera();
      if (!mounted) return;
      _startTimer();
    } else {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Face verification required to start the quiz.'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _remainingSeconds = _timePerQuestion;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds <= 1) {
        timer.cancel();
        _nextQuestion(); // Move to next question if time runs out
      } else {
        if (mounted) {
          setState(() => _remainingSeconds--);
        }
      }
    });
  }

  /// Capture a short burst of frames (over ~1 second) and ask the Flask
  /// API whether the user signed the current target correctly. The burst
  /// mimics the 1.5s "hold" that the desktop detector uses: complex
  /// letters like M / N / S / T flicker a lot on a single frame, so we
  /// let the server majority-vote across the burst.
  Future<void> _evaluateSign() async {
    if (!_cameraReady) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Camera not ready yet, please wait.')),
      );
      return;
    }

    // Stop the countdown while we evaluate so it doesn't tick past 0
    // and auto-advance under our feet.
    _timer?.cancel();
    setState(() => _quizState = QuizState.evaluating);

    final target = _questions[_currentQuestionIndex - 1];

    // Burst: 10 samples at 200ms apart => ~2s capture window. A longer
    // window gives the majority-vote more data to work with and matches
    // the user-perceived "2 second" evaluation time.
    const int burstFrames = 10;
    const Duration interFrameDelay = Duration(milliseconds: 200);

    try {
      final http.Response response;

      if (kIsWeb) {
        // ---- Landmark path (web) ----
        // We grab the 21x3 landmarks that the in-browser MediaPipe
        // skeleton overlay is already drawing on top of the webcam. That
        // means whatever the user literally sees on screen is EXACTLY
        // what the classifier judges - no image encoding, no second
        // MediaPipe run on the server, no orientation/version drift.
        final List<List<List<double>>> frames = <List<List<double>>>[];
        for (int i = 0; i < burstFrames; i++) {
          final lm = _webCamera!.getLandmarks();
          if (lm != null) frames.add(lm);
          if (i < burstFrames - 1) {
            await Future<void>.delayed(interFrameDelay);
          }
        }

        if (frames.isEmpty) {
          // Web-only fast path: the in-browser MediaPipe never produced
          // any landmarks during the burst, so the user's hand wasn't
          // visible. Don't even hit the server - just bounce back with
          // a snackbar and let them retry the same question.
          _showRecoverableError(
            'No hand detected. Make sure your hand is visible and try again.',
            background: Colors.orange.shade700,
          );
          return;
        }

        response = await http
            .post(
              QuizApiConfig.predict(),
              headers: const {'Content-Type': 'application/json'},
              body: jsonEncode({'target': target, 'frames': frames}),
            )
            .timeout(QuizApiConfig.requestTimeout);
      } else {
        // ---- Image path (mobile) ----
        // Mobile builds don't have the JS MediaPipe overlay yet, so we
        // still send JPEGs and let the server run MediaPipe on them.
        final request = http.MultipartRequest('POST', QuizApiConfig.predict())
          ..fields['target'] = target;

        for (int i = 0; i < burstFrames; i++) {
          final picture = await _cameraController!.takePicture();
          final bytes = await picture.readAsBytes();
          request.files.add(http.MultipartFile.fromBytes(
            'image',
            bytes,
            filename: 'capture_$i.jpg',
          ));
          if (i < burstFrames - 1) {
            await Future<void>.delayed(interFrameDelay);
          }
        }

        final streamed =
            await request.send().timeout(QuizApiConfig.requestTimeout);
        response = await http.Response.fromStream(streamed);
      }

      if (response.statusCode != 200) {
        _showRecoverableError(
          'Quiz server error (${response.statusCode}). Please try again.',
          background: Colors.red.shade700,
        );
        return;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final isCorrect = data['is_correct'] == true;
      final handDetected = data['hand_detected'] == true;

      // ---- Branch 2: hand not detected ----
      if (!handDetected) {
        _showRecoverableError(
          'No hand detected. Make sure your hand is visible and try again.',
          background: Colors.orange.shade700,
        );
        return;
      }

      // ---- Branch 3: real verdict, this consumes the question ----
      _history.add(_QuizResultEntry(target: target, correct: isCorrect));
      if (isCorrect) _correctCount++;

      if (!mounted) return;
      setState(() {
        _flashBorderColor = isCorrect ? Colors.green : Colors.red;
        _quizState = QuizState.feedback;
      });

      await Future<void>.delayed(_flashDuration);
      if (!mounted) return;
      setState(() => _flashBorderColor = null);
      await _nextQuestion();
    } on TimeoutException {
      // ---- Branch 1: connection failure ----
      _showRecoverableError(
        'Quiz server connection lost. Please try again.',
        background: Colors.red.shade700,
      );
    } catch (_) {
      _showRecoverableError(
        'Quiz server connection lost. Please try again.',
        background: Colors.red.shade700,
      );
    }
  }

  /// Show a recoverable error as a transient snackbar and put the user
  /// back on the same question. Used for "no hand detected" and
  /// "server unreachable". Neither path consumes the question and
  /// neither appends to `_history`.
  void _showRecoverableError(String message, {required Color background}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: background,
          duration: const Duration(seconds: 3),
        ),
      );
    setState(() => _quizState = QuizState.instructing);
    _startTimer();
  }

  Future<void> _nextQuestion() async {
    // _correctCount is incremented inside _evaluateSign() the moment a
    // verdict comes back, so we don't tally it again here.
    if (_currentQuestionIndex < _totalQuestions) {
      setState(() {
        _currentQuestionIndex++;
        _quizState = QuizState.instructing;
      });
      _startTimer();
    } else {
      _timer?.cancel();
      handleResult(_correctCount);
      await _completeQuiz();
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  void handleResult(int score) {
    int stars = 1;
    if (score == 5) {
      stars = 3;
      FoxieFeedbackService().game3Stars();
    } else if (score >= 3) {
      stars = 2;
      FoxieFeedbackService().game2Stars();
    } else {
      stars = 1;
      FoxieFeedbackService().game1Star();
    }

    _showResultsDialog();
  }

  Future<void> _showResultsDialog() async {
    if (!mounted) return;
    final marks = _correctCount;
    final correctSigns =
        _history.where((e) => e.correct).map((e) => e.target).toList();
    final wrongSigns =
        _history.where((e) => !e.correct).map((e) => e.target).toList();

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Quiz Complete!',
          style: GoogleFonts.fredoka(fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 140), // Space for Foxie Overlay
              Center(
                child: Text(
                  _correctCount == 5 ? "LEGENDARY!" : (_correctCount >= 3 ? "GOOD JOB!" : "TRY AGAIN!"),
                  style: GoogleFonts.fredoka(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: Colors.blue.shade800,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'You scored',
                  style: GoogleFonts.nunito(
                    fontSize: 14,
                    color: Colors.grey.shade700,
                  ),
                ),
              ),
              Center(
                child: Text(
                  '$marks / $_totalQuestions',
                  style: GoogleFonts.nunito(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue.shade800,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _buildHistorySection(
                title: 'Correct',
                icon: Icons.check_circle,
                accent: Colors.green.shade700,
                background: Colors.green.shade50,
                items: correctSigns,
                emptyText: 'None this time',
              ),
              const SizedBox(height: 12),
              _buildHistorySection(
                title: 'Try Again',
                icon: Icons.cancel,
                accent: Colors.red.shade700,
                background: Colors.red.shade50,
                items: wrongSigns,
                emptyText: 'Perfect run!',
              ),
              const SizedBox(height: 16),
              Text(
                'Visit the Instructor feature to practice these signs.',
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  color: Colors.grey.shade700,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
        actions: [
          Center(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade700,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                'Continue',
                style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistorySection({
    required String title,
    required IconData icon,
    required Color accent,
    required Color background,
    required List<String> items,
    required String emptyText,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: 6),
              Text(
                title,
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.bold,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (items.isEmpty)
            Text(
              emptyText,
              style: GoogleFonts.nunito(
                fontStyle: FontStyle.italic,
                color: Colors.grey.shade600,
              ),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: items
                  .map(
                    (sign) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: accent),
                      ),
                      child: Text(
                        sign,
                        style: GoogleFonts.nunito(
                          fontWeight: FontWeight.bold,
                          color: accent,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }

  Future<void> _completeQuiz() async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null) {
        // Demo mode - just show completion message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Quiz completed! Score: $_correctCount/$_totalQuestions (Demo mode)'),
              backgroundColor: Colors.blue,
              duration: const Duration(seconds: 2),
            ),
          );
        }
        return;
      }

      // Score is out of 5: award 10 points per correct answer.
      final totalAccuracy = ((_correctCount / _totalQuestions) * 100).round();
      final pointsEarned = _correctCount * 10;

      // Create pending reward instead of auto-awarding
      try {
        // Check if quiz completion reward already exists (prevent duplicates)
        final existingQuizReward = await SupabaseService.client
            .from('pending_rewards')
            .select()
            .eq('user_id', user.id)
            .eq('reward_type', 'quiz_completion')
            .eq('is_claimed', false)
            .gte('created_at', DateTime.now().subtract(const Duration(minutes: 5)).toIso8601String())
            .maybeSingle();

        if (existingQuizReward != null) {
          print('⚠️ Quiz reward already exists, skipping duplicate');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Quiz already completed recently!'),
                backgroundColor: Colors.orange,
              ),
            );
          }
          return;
        }

        print('📝 Creating quiz completion records...');
        
        // Award points immediately (not as pending reward)
        final modeLabel = widget.mode == QuizMode.digits ? 'Numbers' : 'Alphabets';
        await RewardService.awardPoints(
          userId: user.id,
          points: pointsEarned,
          source: 'quiz',
          description: '$modeLabel quiz: $_correctCount/$_totalQuestions ($totalAccuracy%)',
        );

        print('✅ Quiz points awarded: $pointsEarned');

        // Show immediate celebration for quiz points
        if (mounted) {
          ClaimCelebration.show(
            context,
            pointsEarned: pointsEarned,
            gemsEarned: 0,
            message: 'Quiz Completed!',
          );
        }

        // Wait a bit for celebration to show
        await Future.delayed(const Duration(milliseconds: 500));

        // Check for badge and milestone eligibility and create pending rewards
        print('🎖️ Checking badge eligibility...');
        await RewardService.checkBadgeEligibilityAndCreatePending(user.id);
        
        print('🏆 Checking milestone eligibility...');
        await RewardService.checkMilestonesAndCreatePending(user.id);

        // Get count of pending rewards (badges/milestones only, NOT quiz points)
        final pendingCount = await RewardService.getPendingRewardsCount(user.id);

        // Show hint for badges/milestones after celebration completes
        if (mounted && pendingCount > 0) {
          Future.delayed(const Duration(milliseconds: 2000), () {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '🎖️ You earned $pendingCount badge${pendingCount > 1 ? 's' : ''}! Check notifications to claim.',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  backgroundColor: Colors.amber.shade700,
                  duration: const Duration(seconds: 3),
                ),
              );
            }
          });
        }
      } catch (e) {
        // Handle reward service errors gracefully
        print('Error creating pending rewards: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Quiz completed! (Rewards unavailable)'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      // Catch any other errors
      print('Error in quiz completion: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Quiz completed!'),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  String _formatTime(int seconds) {
    final int m = seconds ~/ 60;
    final int s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cameraController?.dispose();
    _webCamera?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_verificationPassed) {
      return const Scaffold(
        backgroundColor: Color(0xFFF0F4F8),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final title = widget.mode == QuizMode.digits
        ? 'Numbers Quiz'
        : 'Alphabets Quiz';

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(title, style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: ResponsiveHelper.responsivePadding(context),
        child: Column(
          children: [
            _buildHeader(),
            const SizedBox(height: 16),
            _buildInstructionCard(),
            const SizedBox(height: 16),
            // This is the placeholder for the live camera feed
            Expanded(child: _buildCameraView()),
            const SizedBox(height: 16),
            // This area dynamically shows instructions, loading, or feedback
            _buildFeedbackArea(),
          ],
        ),
      ),
    );
  }

  // --- Helper Widgets ---

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Q $_currentQuestionIndex/$_totalQuestions',
          style: GoogleFonts.nunito(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        Chip(
          avatar: Icon(Icons.star_rounded, size: 18, color: Colors.amber.shade900),
          label: Text(
            'Score $_correctCount/$_totalQuestions',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.amber.shade900),
          ),
          backgroundColor: Colors.amber.shade100,
        ),
        Chip(
          avatar: Icon(Icons.timer_outlined, size: 18, color: Colors.blue.shade900),
          label: Text(
            _formatTime(_remainingSeconds),
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue.shade900),
          ),
          backgroundColor: Colors.blue.shade100,
        ),
      ],
    );
  }

  Widget _buildInstructionCard() {
    final target = _questions[_currentQuestionIndex - 1];
    final kind = widget.mode == QuizMode.digits ? 'number' : 'letter';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            "Sign this $kind",
            style: GoogleFonts.nunito(
              fontSize: 14,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            target,
            style: GoogleFonts.nunito(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: Colors.blue.shade800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraView() {
    final Widget inner;

    if (_cameraError != null) {
      inner = Container(
        color: Colors.black,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.videocam_off,
                    color: Colors.white54, size: 48),
                const SizedBox(height: 12),
                Text(
                  _cameraError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      _cameraError = null;
                      _cameraReady = false;
                    });
                    _initCamera();
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry camera'),
                ),
              ],
            ),
          ),
        ),
      );
    } else if (!_cameraReady) {
      inner = Container(
        color: Colors.black,
        child: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    } else if (kIsWeb && _webCamera != null) {
      inner = AspectRatio(
        aspectRatio: 4 / 3,
        child: _webCamera!.buildPreview(),
      );
    } else if (_cameraController != null) {
      inner = AspectRatio(
        aspectRatio: _cameraController!.value.aspectRatio,
        child: CameraPreview(_cameraController!),
      );
    } else {
      inner = Container(
        color: Colors.black,
        child: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    // The green/red border + glow IS the per-question feedback. We
    // animate the decoration so the flash fades in/out instead of
    // popping abruptly.
    final flash = _flashBorderColor;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: flash ?? Colors.transparent,
          width: 6,
        ),
        boxShadow: flash != null
            ? [
                BoxShadow(
                  color: flash.withValues(alpha: 0.55),
                  blurRadius: 18,
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: inner,
      ),
    );
  }

  Widget _buildFeedbackArea() {
    // The bottom strip is intentionally simple now: an Evaluate button
    // when waiting for input, a slim spinner while we hit the server,
    // and an empty (but same-height) placeholder during the
    // green/red border flash so the layout doesn't jump.
    switch (_quizState) {
      case QuizState.instructing:
        return SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            onPressed: _cameraReady ? _evaluateSign : null,
            icon: const Icon(Icons.camera),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade700,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.blue.shade200,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            label: Text(
              'Evaluate My Sign',
              style:
                  GoogleFonts.nunito(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        );
      case QuizState.evaluating:
        return SizedBox(
          height: 50,
          child: Center(
            child: SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: Colors.blue.shade700,
              ),
            ),
          ),
        );
      case QuizState.feedback:
        return const SizedBox(height: 50);
    }
  }
}

/// One question's outcome. Captured the moment a verdict comes back and
/// rendered in the end-of-quiz history dialog.
class _QuizResultEntry {
  final String target;
  final bool correct;
  const _QuizResultEntry({required this.target, required this.correct});
}