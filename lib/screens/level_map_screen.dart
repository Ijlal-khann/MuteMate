import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/screens/sign_match_game_screen.dart';
import 'package:mutemate/services/supabase_service.dart';

// Red theme constants — mirrors the game screens
const Color _crimson  = Color(0xFF7F0000);
const Color _red      = Color(0xFFD32F2F);
const Color _redLight = Color(0xFFE53935);
const Color _coral    = Color(0xFFFF6B6B);

class LevelMapScreen extends StatefulWidget {
  static const String routeName = '/sign-match-levels';

  const LevelMapScreen({super.key});

  @override
  State<LevelMapScreen> createState() => _LevelMapScreenState();
}

class _LevelMapScreenState extends State<LevelMapScreen> {
  late Future<List<_LevelViewModel>> _levelsFuture;

  @override
  void initState() {
    super.initState();
    _levelsFuture = _loadLevels();
  }

  Future<void> _reload() async {
    setState(() => _levelsFuture = _loadLevels());
  }

  Future<List<_LevelViewModel>> _loadLevels() async {
    const int maxLevel = 5;
    final String? userId = SupabaseService.client.auth.currentUser?.id;

    final Map<int, _LevelProgress> progressByLevel = {};

    if (userId != null) {
      try {
        final List<dynamic> rows = await SupabaseService.client
            .from('user_progress')
            .select('level_id, is_completed, completion_time_seconds')
            .eq('user_id', userId);

        for (final dynamic row in rows) {
          if (row is Map<String, dynamic>) {
            final int levelId = row['level_id'] as int;
            final bool completed = row['is_completed'] as bool? ?? false;
            final int? timeSeconds = row['completion_time_seconds'] as int?;
            progressByLevel[levelId] = _LevelProgress(
              isCompleted: completed,
              bestTimeSeconds: timeSeconds,
              diamonds: _calculateDiamonds(timeSeconds),
            );
          }
        }
      } catch (e) {
        debugPrint('Failed to load level progress: $e');
      }
    }

    final List<_LevelViewModel> levels = [];
    for (int level = 1; level <= maxLevel; level++) {
      final _LevelProgress? p = progressByLevel[level];
      final bool isCompleted = p?.isCompleted ?? false;
      final bool previousCompleted =
          level == 1 ? true : (progressByLevel[level - 1]?.isCompleted ?? false);
      levels.add(_LevelViewModel(
        levelNumber: level,
        title: _levelTitle(level),
        isUnlocked: level == 1 || previousCompleted,
        isCompleted: isCompleted,
        diamonds: p?.diamonds ?? 0,
      ));
    }
    return levels;
  }

  String _levelTitle(int level) {
    switch (level) {
      case 1: return 'People';
      case 2: return 'Emotions';
      case 3: return 'Animals';
      case 4: return 'Needs';
      case 5: return 'Objects & Food';
      default: return 'Level $level';
    }
  }

  int _calculateDiamonds(int? seconds) {
    if (seconds == null) return 0;
    if (seconds < 20) return 3;
    if (seconds < 40) return 2;
    return 1;
  }

  void _openLevel(_LevelViewModel level) {
    if (!level.isUnlocked) return;
    Navigator.of(context)
        .push(MaterialPageRoute<void>(
          builder: (_) => SignMatchGameScreen(levelNumber: level.levelNumber),
        ))
        .then((_) => _reload());
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_crimson, Color(0xFFB71C1C), _red],
          ),
        ),
        child: Stack(
          children: [
            // Background floating particles
            ...List.generate(18, (i) {
              final rng = math.Random(i * 7);
              return Positioned(
                left: rng.nextDouble() * size.width,
                top: rng.nextDouble() * size.height,
                child: Container(
                  width: 2 + rng.nextDouble() * 5,
                  height: 2 + rng.nextDouble() * 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.orange.withValues(alpha: 0.25 + rng.nextDouble() * 0.2),
                  ),
                )
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .moveY(
                      begin: 0,
                      end: -25 - rng.nextDouble() * 20,
                      duration: (2 + rng.nextDouble() * 2).seconds,
                    )
                    .fadeIn(duration: 1.5.seconds)
                    .fadeOut(delay: (1 + rng.nextDouble()).seconds),
              );
            }),

            // Main content
            SafeArea(
              child: Column(
                children: [
                  // Custom header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 12, 20, 0),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new,
                              color: Colors.white, size: 20),
                          onPressed: () => Navigator.pop(context),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white.withValues(alpha: 0.12),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SIGN MATCHER',
                                style: GoogleFonts.nunito(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2,
                                ),
                              ).animate().fadeIn(delay: 50.ms).slideX(begin: -0.15),
                              Text(
                                'Choose your level',
                                style: GoogleFonts.nunito(
                                  color: Colors.white.withValues(alpha: 0.6),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ).animate().fadeIn(delay: 100.ms),
                            ],
                          ),
                        ),
                        // Total diamonds badge
                        FutureBuilder<List<_LevelViewModel>>(
                          future: _levelsFuture,
                          builder: (context, snapshot) {
                            final total = snapshot.data?.fold<int>(
                                  0, (sum, l) => sum + l.diamonds) ?? 0;
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.25)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.diamond,
                                      color: Colors.amber, size: 16),
                                  const SizedBox(width: 6),
                                  Text(
                                    '$total',
                                    style: GoogleFonts.nunito(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Grid
                  Expanded(
                    child: FutureBuilder<List<_LevelViewModel>>(
                      future: _levelsFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(color: Colors.white),
                          );
                        }
                        if (snapshot.hasError) {
                          return Center(
                            child: Text(
                              'Error loading levels',
                              style: GoogleFonts.nunito(
                                  color: Colors.white, fontSize: 16),
                            ),
                          );
                        }
                        final levels = snapshot.data ?? [];
                        return GridView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                            childAspectRatio: 3 / 4,
                          ),
                          itemCount: levels.length,
                          itemBuilder: (context, index) {
                            return _LevelCard(
                              level: levels[index],
                              onTap: () => _openLevel(levels[index]),
                            )
                                .animate()
                                .fadeIn(
                                    delay: (80 * index).ms, duration: 350.ms)
                                .scale(
                                    begin: const Offset(0.85, 0.85),
                                    delay: (80 * index).ms,
                                    duration: 350.ms,
                                    curve: Curves.easeOutBack);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Level Card ───────────────────────────────────────────────────────────────

class _LevelCard extends StatelessWidget {
  final _LevelViewModel level;
  final VoidCallback onTap;

  const _LevelCard({required this.level, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bool locked = !level.isUnlocked;
    final bool completed = level.isCompleted;

    return GestureDetector(
      onTap: locked ? null : onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: locked ? 0.5 : 1.0,
        child: Container(
          decoration: BoxDecoration(
            gradient: locked
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: completed
                        ? [const Color(0xFF4A0000), const Color(0xFF7F0000)]
                        : [const Color(0xFF3D0000), const Color(0xFF6D0000)],
                  ),
            color: locked ? const Color(0xFF2A0000).withValues(alpha: 0.5) : null,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: locked
                  ? Colors.white.withValues(alpha: 0.1)
                  : completed
                      ? Colors.amber.withValues(alpha: 0.6)
                      : _coral.withValues(alpha: 0.5),
              width: completed ? 2.5 : 1.5,
            ),
            boxShadow: locked
                ? null
                : [
                    BoxShadow(
                      color: completed
                          ? Colors.amber.withValues(alpha: 0.2)
                          : _redLight.withValues(alpha: 0.3),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
          ),
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Top row — icon + completed badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      gradient: locked
                          ? null
                          : LinearGradient(
                              colors: completed
                                  ? [Colors.amber, const Color(0xFFF57F17)]
                                  : [_coral, _redLight],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                      color: locked
                          ? Colors.white.withValues(alpha: 0.1)
                          : null,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      locked
                          ? Icons.lock_outline_rounded
                          : completed
                              ? Icons.emoji_events_rounded
                              : Icons.flag_rounded,
                      size: 20,
                      color: locked
                          ? Colors.white.withValues(alpha: 0.4)
                          : Colors.white,
                    ),
                  ),
                  if (completed)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: Colors.amber.withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        'DONE',
                        style: GoogleFonts.nunito(
                          color: Colors.amber,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                ],
              ),

              // Level info
              Column(
                children: [
                  Text(
                    'Level ${level.levelNumber}',
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                      color: locked
                          ? Colors.white.withValues(alpha: 0.4)
                          : Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    level.title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: locked
                          ? Colors.white.withValues(alpha: 0.3)
                          : Colors.white.withValues(alpha: 0.75),
                    ),
                  ),
                ],
              ),

              // Diamond stars
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (i) {
                  final bool filled = level.diamonds > i;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Icon(
                      Icons.diamond_rounded,
                      size: 22,
                      color: filled
                          ? Colors.amber
                          : Colors.white.withValues(alpha: 0.2),
                    ),
                  );
                }),
              ),

              // Play / Locked button
              if (!locked)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: onTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          completed ? Colors.amber : _coral,
                      foregroundColor: Colors.white,
                      elevation: 4,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: GoogleFonts.nunito(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    child: const Text('Play'),
                  ),
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lock_rounded,
                        size: 14,
                        color: Colors.white.withValues(alpha: 0.35)),
                    const SizedBox(width: 4),
                    Text(
                      'Locked',
                      style: GoogleFonts.nunito(
                        color: Colors.white.withValues(alpha: 0.35),
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Data models (unchanged) ──────────────────────────────────────────────────

class _LevelViewModel {
  final int levelNumber;
  final String title;
  final bool isUnlocked;
  final bool isCompleted;
  final int diamonds;

  const _LevelViewModel({
    required this.levelNumber,
    required this.title,
    required this.isUnlocked,
    required this.isCompleted,
    required this.diamonds,
  });
}

class _LevelProgress {
  final bool isCompleted;
  final int? bestTimeSeconds;
  final int diamonds;  const _LevelProgress({
    required this.isCompleted,
    required this.bestTimeSeconds,
    required this.diamonds,
  });
}