import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:mutemate/models/game_card.dart';
import 'package:mutemate/services/game_logic_service.dart';
import 'package:mutemate/utils/responsive_helper.dart';
import 'package:mutemate/services/reward_service.dart';
import 'package:mutemate/services/sound_service.dart';
import 'package:mutemate/widgets/confetti_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mutemate/services/foxie_feedback_service.dart';
import 'package:google_fonts/google_fonts.dart';

class SignMatchGameScreen extends StatefulWidget {
  static const String routeName = '/sign-match-game';

  /// Level number for the game (1–5).
  final int levelNumber;

  const SignMatchGameScreen({
    super.key,
    this.levelNumber = 1,
  });

  @override
  State<SignMatchGameScreen> createState() => _SignMatchGameScreenState();
}

class _SignMatchGameScreenState extends State<SignMatchGameScreen>
    with TickerProviderStateMixin {
  late final int _levelNumber;
  late List<GameCard> _cards;
  final List<int> _selectedIndices = <int>[];
  final Stopwatch _stopwatch = Stopwatch();
  bool _timerStarted = false;
  bool _isCheckingMatch = false;
  bool _showConfetti = false;
  int _matchedPairs = 0;
  int _comboStreak = 0;
  int _totalPairs = 0;
  bool _lastWasMatch = false;

  // Floating particle positions (seeded for stability)
  late final List<_FloatingParticle> _particles;

  int calculateGems(int seconds) {
    if (seconds < 20) return 3;
    if (seconds < 40) return 2;
    return 1;
  }

  Future<void> _updateUserGems(int gems, int seconds) async {
    final String? userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    try {
      final bool ok = await RewardService.awardGems(
        userId: userId,
        gems: gems,
        source: 'sign_match_game',
        sourceId: 'level_$_levelNumber',
        description: 'Earned $gems gems from Sign Matcher (Level $_levelNumber)',
      );
      if (!ok) debugPrint('Gem sync failed.');

      await Supabase.instance.client.from('user_progress').upsert(
        <String, dynamic>{
          'user_id': userId,
          'level_id': _levelNumber,
          'gems_earned': gems,
          'is_completed': true,
          'completion_time_seconds': seconds,
          'updated_at': DateTime.now().toIso8601String(),
        },
        onConflict: 'user_id,level_id',
      );

      // Check for newly unlocked badges/milestones after earning gems
      await RewardService.checkBadgeEligibilityAndCreatePending(userId);
      await RewardService.checkMilestonesAndCreatePending(userId);
    } catch (e) {
      debugPrint('Sync error: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _levelNumber = widget.levelNumber.clamp(1, 5);
    _cards = GameLogicService.generateLevel(_levelNumber);
    _totalPairs = _cards.length ~/ 2;

    // Generate floating particles
    final rng = math.Random(42);
    _particles = List.generate(20, (i) => _FloatingParticle(
      x: rng.nextDouble(),
      y: rng.nextDouble(),
      size: 2 + rng.nextDouble() * 4,
      speed: 0.3 + rng.nextDouble() * 0.7,
      hue: rng.nextDouble() * 360,
    ));
  }

  void _onCardTapped(int index) {
    final GameCard card = _cards[index];

    if (card.isMatched || _selectedIndices.length == 2 || _isCheckingMatch) return;
    if (_selectedIndices.contains(index)) return;

    if (!_timerStarted) {
      _timerStarted = true;
      _stopwatch.start();
    }

    HapticFeedback.lightImpact();

    setState(() {
      card.isFlipped = true;
      _selectedIndices.add(index);
    });

    if (_selectedIndices.length == 2) {
      _checkForMatch();
    }
  }

  Future<void> _checkForMatch() async {
    _isCheckingMatch = true;

    final int firstIndex = _selectedIndices[0];
    final int secondIndex = _selectedIndices[1];

    final GameCard firstCard = _cards[firstIndex];
    final GameCard secondCard = _cards[secondIndex];

    if (firstCard.matchId == secondCard.matchId) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      HapticFeedback.mediumImpact();

      setState(() {
        firstCard.isMatched = true;
        secondCard.isMatched = true;
        _selectedIndices.clear();
        _matchedPairs++;
        if (_lastWasMatch) {
          _comboStreak++;
        } else {
          _comboStreak = 1;
          _lastWasMatch = true;
        }
      });

      SoundService.playMatch();

      final bool allMatched = _cards.every((GameCard c) => c.isMatched);
      if (allMatched) {
        _stopwatch.stop();
        final int seconds = _stopwatch.elapsed.inSeconds;
        final int gems = calculateGems(seconds);

        _updateUserGems(gems, seconds);
        SoundService.playWin();
        setState(() => _showConfetti = true);

        if (!mounted) {
          _isCheckingMatch = false;
          return;
        }

        await Future<void>.delayed(const Duration(milliseconds: 600));
        if (mounted) handleResult(gems, seconds);
      }
    } else {
      _lastWasMatch = false;
      _comboStreak = 0;
      await Future<void>.delayed(const Duration(milliseconds: 1200));

      if (!mounted) return;

      setState(() {
        _cards[firstIndex].isFlipped = false;
        _cards[secondIndex].isFlipped = false;
        _selectedIndices.clear();
      });
    }

    _isCheckingMatch = false;
  }

  void handleResult(int stars, int seconds) {
    // Trigger Global Foxie Reaction
    if (stars == 3) {
      FoxieFeedbackService().game3Stars();
    } else if (stars == 2) {
      FoxieFeedbackService().game2Stars();
    } else {
      FoxieFeedbackService().game1Star();
    }

    _showWinDialog(stars, seconds);
  }

  void _showWinDialog(int gems, int seconds) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogCtx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF4A0000), Color(0xFF7F0000), Color(0xFFB71C1C)],
              ),
              border: Border.all(color: Colors.amber.withOpacity(0.4), width: 2),
              boxShadow: [
                BoxShadow(color: Colors.amber.withOpacity(0.2), blurRadius: 30, spreadRadius: 5),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 140), // Space for Foxie Overlay if needed
                Text(
                  gems == 3 ? "LEGENDARY!" : (gems == 2 ? "GOOD JOB!" : "TRY AGAIN!"),
                  style: GoogleFonts.fredoka(
                    fontSize: 28, 
                    fontWeight: FontWeight.w900, 
                    color: Colors.amber, 
                    letterSpacing: 3
                  )
                ).animate().fadeIn(duration: 600.ms).slideY(begin: -0.3),
                const SizedBox(height: 8),
                Text("Completed in ${seconds}s", style: TextStyle(fontSize: 16, color: Colors.white.withOpacity(0.7), fontWeight: FontWeight.w500))
                    .animate().fadeIn(delay: 300.ms),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: Colors.amber.withOpacity(0.15),
                    border: Border.all(color: Colors.amber.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ...List.generate(gems, (i) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: const Icon(Icons.diamond, color: Colors.amber, size: 28)
                            .animate(delay: (400 + i * 200).ms)
                            .scale(begin: const Offset(0, 0), end: const Offset(1, 1), curve: Curves.elasticOut, duration: 600.ms)
                            .shimmer(color: Colors.white.withOpacity(0.5), duration: 1500.ms),
                      )),
                      const SizedBox(width: 8),
                      Text("+$gems", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.amber)),
                    ],
                  ),
                ).animate().fadeIn(delay: 500.ms).scale(),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(dialogCtx).pop();
                      Navigator.of(context).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE53935),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                      elevation: 8,
                    ),
                    child: const Text("COLLECT & EXIT", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1)),
                  ),
                ).animate().fadeIn(delay: 800.ms).slideY(begin: 0.3),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCard(GameCard card, int index) {
    final bool showFront = card.isFlipped || card.isMatched;
    final bool isMatched = card.isMatched;
    final bool isSelected = _selectedIndices.contains(index);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: showFront ? math.pi : 0.0),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOutBack,
      builder: (context, angle, child) {
        final bool isFrontVisible = angle > math.pi / 2;
        return GestureDetector(
          onTap: () => _onCardTapped(index),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: EdgeInsets.all(
                ResponsiveHelper.responsiveSpacing(context, mobile: 5, tablet: 8, desktop: 8),
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isMatched
                      ? Colors.amber.withOpacity(0.8)
                      : isSelected
                          ? Colors.white.withOpacity(0.6)
                          : Colors.white.withOpacity(0.1),
                  width: isMatched ? 3 : 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isMatched
                        ? Colors.amber.withOpacity(0.4)
                        : isSelected
                            ? Colors.redAccent.withOpacity(0.45)
                            : Colors.black.withOpacity(0.2),
                    blurRadius: isMatched ? 20 : isSelected ? 15 : 8,
                    spreadRadius: isMatched ? 2 : 0,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: isFrontVisible
                    ? Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()..rotateY(math.pi),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isMatched
                                ? const Color(0xFF4A0000).withOpacity(0.9)
                                : const Color(0xFF4A0000),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(
                                card.assetPath,
                                fit: BoxFit.contain,
                                errorBuilder: (ctx, err, st) =>
                                    const Icon(Icons.image_not_supported_outlined, size: 40, color: Colors.grey),
                              ),
                              if (isMatched)
                                Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.amber.withOpacity(0.0),
                                        Colors.amber.withOpacity(0.15),
                                      ],
                                    ),
                                  ),
                                  child: const Center(
                                    child: Icon(Icons.check_circle, color: Colors.amber, size: 36),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      )
                    : Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFFF6B6B), Color(0xFFE53935)],
                          ),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            // Decorative pattern
                            CustomPaint(painter: _CardPatternPainter()),
                            Center(
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withOpacity(0.2),
                                  border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
                                ),
                                child: const Center(
                                  child: Text('?', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final progress = _totalPairs > 0 ? _matchedPairs / _totalPairs : 0.0;

    return Scaffold(
      body: Stack(
        children: <Widget>[
          // Background — light red gradient
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF7F0000), Color(0xFFB71C1C), Color(0xFFD32F2F)],
              ),
            ),
          ),

          // Floating particles — warm red/orange hue range
          ..._particles.map((p) => Positioned(
            left: p.x * size.width,
            top: p.y * size.height,
            child: Container(
              width: p.size,
              height: p.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: HSLColor.fromAHSL(0.35, (p.hue % 40), 0.9, 0.75).toColor(),
              ),
            )
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .moveY(begin: 0, end: -30 * p.speed, duration: (2 + p.speed).seconds)
                .fadeIn(duration: 2.seconds)
                .fadeOut(delay: (1 + p.speed).seconds),
          )),

          // Main content
          SafeArea(
            child: Column(
              children: [
                // Premium header
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
                        onPressed: () => Navigator.pop(context),
                        style: IconButton.styleFrom(backgroundColor: Colors.white.withOpacity(0.1)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("SIGN MATCHER", style: TextStyle(
                              color: Colors.white.withOpacity(0.9), fontSize: 18,
                              fontWeight: FontWeight.w900, letterSpacing: 2,
                            )).animate().fadeIn().slideX(begin: -0.2),
                            const SizedBox(height: 4),
                            Text("Level $_levelNumber", style: TextStyle(
                              color: Colors.white.withOpacity(0.5), fontSize: 12,
                              fontWeight: FontWeight.w600,
                            )),
                          ],
                        ),
                      ),
                      // Combo indicator
                      if (_comboStreak >= 2)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            gradient: const LinearGradient(colors: [Color(0xFFf5af19), Color(0xFFf12711)]),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.local_fire_department, color: Colors.white, size: 16),
                              const SizedBox(width: 4),
                              Text("x$_comboStreak", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
                            ],
                          ),
                        ).animate().scale(begin: const Offset(0.5, 0.5), curve: Curves.elasticOut).fadeIn(),
                    ],
                  ),
                ),

                // Progress bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("$_matchedPairs / $_totalPairs matched", style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11, fontWeight: FontWeight.w600)),
                          if (_timerStarted)
                            StreamBuilder(
                              stream: Stream.periodic(const Duration(seconds: 1)),
                              builder: (ctx, _) {
                                final s = _stopwatch.elapsed.inSeconds;
                                return Text("${s}s", style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11, fontWeight: FontWeight.w600));
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeOut,
                          height: 6,
                          child: LinearProgressIndicator(
                            value: progress,
                            backgroundColor: Colors.white.withOpacity(0.1),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              progress == 1.0 ? Colors.amber : const Color(0xFFFF6B6B),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Card grid
                Expanded(
                  child: Padding(
                    padding: ResponsiveHelper.responsivePadding(context),
                    child: LayoutBuilder(
                      builder: (BuildContext context, BoxConstraints constraints) {
                        final int crossAxisCount = ResponsiveHelper.responsiveGridCount(
                          context, mobile: 2, tablet: 3, desktop: 3,
                        );
                        final double spacing = ResponsiveHelper.responsiveSpacing(
                          context, mobile: 8, tablet: 12, desktop: 16,
                        );
                        final double availableHeight = constraints.maxHeight;
                        final int rowCount = (_cards.length / crossAxisCount).ceil();
                        final double totalSpacing = spacing * (rowCount - 1);
                        final double cardHeight = (availableHeight - totalSpacing) / rowCount;
                        final double availableWidth = constraints.maxWidth - (spacing * (crossAxisCount - 1));
                        final double cardWidth = availableWidth / crossAxisCount;
                        final double childAspectRatio = (cardWidth / cardHeight).clamp(0.65, 1.15);

                        return GridView.builder(
                          physics: const BouncingScrollPhysics(),
                          padding: EdgeInsets.zero,
                          itemCount: _cards.length,
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            crossAxisSpacing: spacing,
                            mainAxisSpacing: spacing,
                            childAspectRatio: childAspectRatio,
                          ),
                          itemBuilder: (BuildContext context, int index) {
                            final GameCard card = _cards[index];
                            return _buildCard(card, index)
                                .animate()
                                .fadeIn(delay: (100 * index).ms, duration: 400.ms)
                                .scale(begin: const Offset(0.8, 0.8), delay: (100 * index).ms, duration: 400.ms, curve: Curves.easeOutBack);
                          },
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Confetti overlay
          if (_showConfetti)
            ConfettiWidget(
              isActive: true,
              duration: const Duration(seconds: 4),
              onComplete: () => setState(() => _showConfetti = false),
            ),
        ],
      ),
    );
  }
}

// Decorative pattern for card backs
class _CardPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // Diamond pattern
    final cx = size.width / 2;
    final cy = size.height / 2;
    for (double s = 15; s < math.min(size.width, size.height) / 2; s += 18) {
      final path = Path()
        ..moveTo(cx, cy - s)
        ..lineTo(cx + s, cy)
        ..lineTo(cx, cy + s)
        ..lineTo(cx - s, cy)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FloatingParticle {
  final double x, y, size, speed, hue;
  const _FloatingParticle({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.hue,
  });
}
