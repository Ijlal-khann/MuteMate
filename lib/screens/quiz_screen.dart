import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/screens/face_verification_screen.dart';
import 'package:mutemate/services/reward_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/widgets/claim_celebration.dart';
import 'package:mutemate/utils/responsive_helper.dart';

// To manage the different stages of the quiz interaction
enum QuizState { instructing, evaluating, feedback }

class QuizScreen extends StatefulWidget {
  static const String routeName = '/quiz';
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  // --- Quiz State ---
  QuizState _quizState = QuizState.instructing;
  int _currentQuestionIndex = 1;
  final int _totalQuestions = 5;
  int _accuracy = 0;
  String _feedbackMessage = '';
  String _feedbackTip = '';

  // --- Timer State ---
  Timer? _timer;
  int _remainingSeconds = 30;
  final int _timePerQuestion = 30;

  // --- Dummy Data ---
  final List<String> _questions = ['Hello', 'Water', 'Thank You', 'Family', 'Goodbye'];

  bool _verificationPassed = false;

  @override
  void initState() {
    super.initState();
    // Run face verification after the first frame so Navigator is available
    WidgetsBinding.instance.addPostFrameCallback((_) => _runFaceVerification());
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

  // Simulates the AI model evaluating the user's sign
  void _simulateEvaluation() async {
    setState(() => _quizState = QuizState.evaluating);

    // Wait for 2 seconds to simulate processing
    await Future.delayed(const Duration(seconds: 2));

    // Generate a random accuracy score
    _accuracy = Random().nextInt(41) + 60; // Random score between 60 and 100

    if (_accuracy >= 90) {
      _feedbackMessage = 'Perfect!';
      _feedbackTip = 'You nailed it. Great job!';
    } else if (_accuracy >= 75) {
      _feedbackMessage = 'Great Job!';
      _feedbackTip = 'Just a little more practice and it will be perfect.';
    } else {
      _feedbackMessage = 'Almost there!';
      _feedbackTip = 'Try adjusting your hand position slightly.';
    }

    if (mounted) {
      setState(() => _quizState = QuizState.feedback);
    }
  }

  void _nextQuestion() async {
    if (_currentQuestionIndex < _totalQuestions) {
      setState(() {
        _currentQuestionIndex++;
        _quizState = QuizState.instructing;
      });
      _startTimer();
    } else {
      // Quiz finished - award points and check achievements
      await _completeQuiz();
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  Future<void> _completeQuiz() async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null) {
        // Demo mode - just show completion message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Quiz completed! (Demo mode)'),
              backgroundColor: Colors.blue,
              duration: Duration(seconds: 2),
            ),
          );
        }
        return;
      }

      // Calculate points based on average accuracy
      // For now, use a simple calculation: 10 points per question * accuracy percentage
      final totalAccuracy = _accuracy; // This is the last question's accuracy
      final pointsEarned = ((_totalQuestions * 10) * (totalAccuracy / 100)).round();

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
        await RewardService.awardPoints(
          userId: user.id,
          points: pointsEarned,
          source: 'quiz',
          description: 'Completed quiz with $totalAccuracy% accuracy',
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

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('Quiz Time!', style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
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
          'Question $_currentQuestionIndex/$_totalQuestions',
          style: GoogleFonts.nunito(fontSize: 18, fontWeight: FontWeight.bold),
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        "Show me the sign for '${_questions[_currentQuestionIndex - 1]}'",
        textAlign: TextAlign.center,
        style: GoogleFonts.nunito(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.grey.shade800),
      ),
    );
  }

  Widget _buildCameraView() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.camera_alt_outlined, color: Colors.white54, size: 60),
            SizedBox(height: 8),
            Text('Camera View Placeholder', style: TextStyle(color: Colors.white54)),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedbackArea() {
    switch (_quizState) {
      case QuizState.instructing:
        return SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: _simulateEvaluation,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade700,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('Evaluate My Sign', style: GoogleFonts.nunito(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        );
      case QuizState.evaluating:
        return const Center(child: CircularProgressIndicator());
      case QuizState.feedback:
        return Column(
          children: [
            Container(
              padding: ResponsiveHelper.responsivePadding(context),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(_feedbackMessage, style: GoogleFonts.nunito(fontSize: 20, fontWeight: FontWeight.bold)),
                  Text('Accuracy: $_accuracy%', style: const TextStyle(fontSize: 16)),
                  const SizedBox(height: 8),
                  Text(_feedbackTip, style: const TextStyle(color: Colors.grey), textAlign: TextAlign.center),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _nextQuestion,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade600,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  _currentQuestionIndex < _totalQuestions ? 'Next Question' : 'Finish Quiz',
                  style: GoogleFonts.nunito(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ),
          ],
        );
    }
  }
}