import 'package:flutter/material.dart';
import 'package:mutemate/screens/sign_match_game_screen.dart';
import 'package:mutemate/services/supabase_service.dart';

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
    setState(() {
      _levelsFuture = _loadLevels();
    });
  }

  Future<List<_LevelViewModel>> _loadLevels() async {
    const int maxLevel = 5;
    final String? userId = SupabaseService.client.auth.currentUser?.id;

    // Default: only level 1 unlocked, no diamonds.
    final Map<int, _LevelProgress> progressByLevel = <int, _LevelProgress>{};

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
            final int? timeSeconds =
                row['completion_time_seconds'] as int?;

            final int diamonds = _calculateDiamonds(timeSeconds);

            progressByLevel[levelId] = _LevelProgress(
              isCompleted: completed,
              bestTimeSeconds: timeSeconds,
              diamonds: diamonds,
            );
          }
        }
      } catch (e) {
        // ignore: avoid_print
        print('Failed to load level progress: $e');
      }
    }

    final List<_LevelViewModel> levels = <_LevelViewModel>[];

    for (int level = 1; level <= maxLevel; level++) {
      final _LevelProgress? p = progressByLevel[level];
      final bool isCompleted = p?.isCompleted ?? false;

      final bool previousCompleted = level == 1
          ? true
          : (progressByLevel[level - 1]?.isCompleted ?? false);

      final bool isUnlocked = level == 1 || previousCompleted;

      levels.add(
        _LevelViewModel(
          levelNumber: level,
          title: _levelTitle(level),
          isUnlocked: isUnlocked,
          isCompleted: isCompleted,
          diamonds: p?.diamonds ?? 0,
        ),
      );
    }

    return levels;
  }

  String _levelTitle(int level) {
    switch (level) {
      case 1:
        return 'People';
      case 2:
        return 'Emotions';
      case 3:
        return 'Animals';
      case 4:
        return 'Needs';
      case 5:
        return 'Objects & Food';
      default:
        return 'Level $level';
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
        .push(
      MaterialPageRoute<void>(
        builder: (_) => SignMatchGameScreen(levelNumber: level.levelNumber),
      ),
    )
        .then((_) {
      _reload();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sign Match Levels'),
        backgroundColor: const Color(0xFF64B5F6),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[
              Color(0xFFE3F2FD),
              Color(0xFFE1BEE7),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: FutureBuilder<List<_LevelViewModel>>(
          future: _levelsFuture,
          builder: (BuildContext context,
              AsyncSnapshot<List<_LevelViewModel>> snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'Error loading levels',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              );
            }
            final List<_LevelViewModel> levels = snapshot.data ?? <_LevelViewModel>[];
            return GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 3 / 4,
              ),
              itemCount: levels.length,
              itemBuilder: (BuildContext context, int index) {
                final _LevelViewModel level = levels[index];
                return _LevelCard(
                  level: level,
                  onTap: () => _openLevel(level),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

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
  final int diamonds;

  const _LevelProgress({
    required this.isCompleted,
    required this.bestTimeSeconds,
    required this.diamonds,
  });
}

class _LevelCard extends StatelessWidget {
  final _LevelViewModel level;
  final VoidCallback onTap;

  const _LevelCard({
    required this.level,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool locked = !level.isUnlocked;

    return GestureDetector(
      onTap: locked ? null : onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: locked ? 0.5 : 1.0,
        child: Container(
          decoration: BoxDecoration(
            gradient: locked
                ? null
                : const LinearGradient(
                    colors: <Color>[
                      Color(0xFFFFCDD2),
                      Color(0xFFFFF59D),
                    ],
                  ),
            color: locked ? Colors.grey.shade300 : null,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: locked ? Colors.grey.shade400 : const Color(0xFFFF8A80),
              width: 2,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Icon(
                locked ? Icons.lock_outline : Icons.flag_rounded,
                size: 32,
                color: locked ? Colors.grey.shade600 : const Color(0xFFFF6B6B),
              ),
              Column(
                children: <Widget>[
                  Text(
                    'Level ${level.levelNumber}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    level.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List<Widget>.generate(3, (int index) {
                  final bool filled = level.diamonds > index;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Icon(
                      Icons.diamond,
                      size: 20,
                      color: filled
                          ? const Color(0xFF42A5F5) // bright blue for earned
                          : Colors.grey.shade400, // grey for missing
                    ),
                  );
                }),
              ),
              const SizedBox(height: 4),
              if (!locked)
                ElevatedButton(
                  onPressed: onTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF6B6B),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: const Text(
                    'Play',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                )
              else
                const Text(
                  'Locked',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

