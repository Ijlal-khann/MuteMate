import 'package:flutter/material.dart';
import 'package:mutemate/models/game_card.dart';
import 'package:mutemate/services/game_logic_service.dart';
import 'package:mutemate/utils/responsive_helper.dart';
import 'package:mutemate/services/reward_service.dart';
import 'package:mutemate/services/sound_service.dart';
import 'package:mutemate/widgets/confetti_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

class _SignMatchGameScreenState extends State<SignMatchGameScreen> {
  late final int _levelNumber;
  late List<GameCard> _cards;
  final List<int> _selectedIndices = <int>[];
  final Stopwatch _stopwatch = Stopwatch();
  bool _timerStarted = false;
  bool _isCheckingMatch = false;
  bool _showConfetti = false;

  int calculateGems(int seconds) {
    if (seconds < 20) {
      return 3;
    }
    if (seconds < 40) {
      return 2;
    }
    return 1;
  }

  Future<void> _updateUserGems(int gems, int seconds) async {
    final String? userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) {
      // ignore: avoid_print
      print('No signed-in user; skipping gem sync.');
      return;
    }

    try {
      final bool ok = await RewardService.awardGems(
        userId: userId,
        gems: gems,
        source: 'sign_match_game',
        sourceId: 'level_$_levelNumber',
        description:
            'Earned $gems gems from Sign Matcher (Level $_levelNumber)',
      );
      if (!ok) {
        // ignore: avoid_print
        print('Gem sync failed (awardGems returned false).');
      }

      // NOTE: You don't currently have a `public.user_progress` table yet.
      // This will throw until you create it; we intentionally swallow that error
      // so players can still exit the game.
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
    } catch (e) {
      // ignore: avoid_print
      print('Failed to sync gems/progress to Supabase: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _levelNumber = widget.levelNumber.clamp(1, 5);
    _cards = GameLogicService.generateLevel(_levelNumber);
  }

  void _onCardTapped(int index) {
    final GameCard card = _cards[index];

    if (card.isMatched || _selectedIndices.length == 2 || _isCheckingMatch) {
      return;
    }

    if (_selectedIndices.contains(index)) {
      return;
    }

    if (!_timerStarted) {
      _timerStarted = true;
      _stopwatch.start();
    }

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
      setState(() {
        firstCard.isMatched = true;
        secondCard.isMatched = true;
        _selectedIndices.clear();
      });

      // Placeholder sound hook for a successful match.
      // Later this can play a real "ding" sound.
      SoundService.playMatch();

      final bool allMatched = _cards.every((GameCard c) => c.isMatched);
      if (allMatched) {
        _stopwatch.stop();
        final int seconds = _stopwatch.elapsed.inSeconds;
        final int gems = calculateGems(seconds);

        // ignore: avoid_print
        print(
          'Sign Match Game completed in $seconds seconds with $gems gems',
        );

        // Fire-and-forget sync; don't block the victory dialog/exit on network.
        _updateUserGems(gems, seconds);

        // Trigger win sound and confetti celebration.
        SoundService.playWin();
        setState(() {
          _showConfetti = true;
        });

        if (!mounted) {
          _isCheckingMatch = false;
          return;
        }

        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              backgroundColor: const Color(0xFFFFF9C4),
              title: const Text(
                'Great Job!',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 22,
                  color: Color(0xFFFB8C00),
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    'You finished in $seconds seconds',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List<Widget>.generate(
                      gems,
                      (int index) => const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(
                          Icons.diamond,
                          color: Color(0xFF42A5F5),
                          size: 30,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFF66BB6A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).pop();
                  },
                  child: const Text(
                    'Collect & Exit',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      }
    } else {
      await Future<void>.delayed(const Duration(milliseconds: 1200));

      if (!mounted) {
        return;
      }

      setState(() {
        _cards[firstIndex].isFlipped = false;
        _cards[secondIndex].isFlipped = false;
        _selectedIndices.clear();
      });
    }

    _isCheckingMatch = false;
  }

  Widget _buildCard(GameCard card, int index) {
    final bool showFront = card.isFlipped || card.isMatched;
    final bool isMatched = card.isMatched;

    final double targetScale = isMatched ? 1.2 : 1.0;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.8, end: 1.0),
      duration: const Duration(milliseconds: 500),
      curve: Curves.elasticOut,
      builder: (BuildContext context, double value, Widget? child) {
        return GestureDetector(
          onTap: () => _onCardTapped(index),
          child: AnimatedScale(
            scale: value * targetScale,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: EdgeInsets.all(
                ResponsiveHelper.responsiveSpacing(
                  context,
                  mobile: 4,
                  tablet: 8,
                  desktop: 8,
                ),
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                border: isMatched
                    ? Border.all(color: Colors.greenAccent, width: 4)
                    : null,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: isMatched
                        ? Colors.greenAccent.withOpacity(0.6)
                        : Colors.black.withOpacity(0.08),
                    blurRadius: isMatched ? 16 : 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: ColoredBox(
                  color: Colors.white,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: showFront
                        ? Container(
                            key: const ValueKey<String>('front'),
                            color: isMatched
                                ? Colors.green.withOpacity(0.12)
                                : Colors.white,
                            alignment: Alignment.center,
                            child: Image.asset(
                              card.assetPath,
                              fit: BoxFit.contain,
                              errorBuilder: (
                                BuildContext context,
                                Object error,
                                StackTrace? stackTrace,
                              ) {
                                return const Icon(
                                  Icons.image_not_supported_outlined,
                                  size: 40,
                                  color: Colors.grey,
                                );
                              },
                            ),
                          )
                        : Container(
                            key: const ValueKey<String>('back'),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: <Color>[
                                  Color(0xFF64B5F6),
                                  Color(0xFFBA68C8),
                                ],
                              ),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              '?',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sign Matcher'),
        backgroundColor: const Color(0xFFFF8A80),
      ),
      body: Stack(
        children: <Widget>[
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: <Color>[
                  Color(0xFFFFF3E0),
                  Color(0xFFE1BEE7),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: ResponsiveHelper.responsivePadding(context),
              child: LayoutBuilder(
                builder:
                    (BuildContext context, BoxConstraints constraints) {
                  final int crossAxisCount =
                      ResponsiveHelper.responsiveGridCount(
                    context,
                    mobile: 2,
                    tablet: 3,
                    desktop: 3,
                  );
                  final double spacing =
                      ResponsiveHelper.responsiveSpacing(
                    context,
                    mobile: 10,
                    tablet: 12,
                    desktop: 16,
                  );
                  final double availableWidth = constraints.maxWidth -
                      (spacing * (crossAxisCount - 1));
                  final double cardWidth = availableWidth / crossAxisCount;
                  final double availableHeight =
                      MediaQuery.of(context).size.height -
                          MediaQuery.of(context).padding.top -
                          kToolbarHeight -
                          32;
                  final int rowCount =
                      (_cards.length / crossAxisCount).ceil();
                  final double totalSpacing = spacing * (rowCount - 1);
                  final double cardHeight =
                      (availableHeight - totalSpacing) / rowCount;
                  final double childAspectRatio =
                      (cardWidth / cardHeight).clamp(0.65, 1.15);

                  return GridView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: _cards.length,
                    gridDelegate:
                        SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: spacing,
                      mainAxisSpacing: spacing,
                      childAspectRatio: childAspectRatio,
                    ),
                    itemBuilder: (BuildContext context, int index) {
                      final GameCard card = _cards[index];
                      return _buildCard(card, index);
                    },
                  );
                },
              ),
            ),
          ),
          if (_showConfetti)
            ConfettiWidget(
              isActive: true,
              duration: const Duration(seconds: 3),
              onComplete: () {
                setState(() {
                  _showConfetti = false;
                });
              },
            ),
        ],
      ),
    );
  }
}

