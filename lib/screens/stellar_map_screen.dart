import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:mutemate/models/level_data.dart';
import 'package:mutemate/services/game_logic_service.dart';
import 'package:mutemate/services/reward_service.dart';
import 'package:mutemate/screens/celestial_game_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class StellarMapScreen extends StatefulWidget {
  static const String routeName = '/stellar-map';
  const StellarMapScreen({super.key});

  @override
  State<StellarMapScreen> createState() => _StellarMapScreenState();
}

class _StellarMapScreenState extends State<StellarMapScreen> {
  List<LevelData> _levels = [];
  int _totalGems = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    try {
      final rewards = await RewardService.getUserRewards(userId);
      
      final progressResponse = await Supabase.instance.client
          .from('user_progress')
          .select()
          .eq('user_id', userId);

      final completedIds = <int>{};
      for (final p in (progressResponse as List)) {
        if (p['is_completed'] == true) {
          completedIds.add(p['level_id'] as int);
        }
      }

      final List<LevelData> levels = [];
      bool previousCompleted = true;

      for (var i = 1; i <= 10; i++) {
        final isCompleted = completedIds.contains(i);
        levels.add(LevelData(
          id: i,
          title: GameLogicService.levelTitles[i] ?? 'Level $i',
          assetKeys: GameLogicService.levelRegistry[i] ?? [],
          isUnlocked: previousCompleted,
          isCompleted: isCompleted,
        ));
        previousCompleted = isCompleted;
      }

      if (mounted) {
        setState(() {
          _levels = levels;
          _totalGems = rewards?.totalGems ?? 0;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('StellarMap load error: $e');
      // Fallback: show all levels with only level 1 unlocked
      final List<LevelData> levels = [];
      for (var i = 1; i <= 10; i++) {
        levels.add(LevelData(
          id: i,
          title: GameLogicService.levelTitles[i] ?? 'Level $i',
          assetKeys: GameLogicService.levelRegistry[i] ?? [],
          isUnlocked: i == 1,
          isCompleted: false,
        ));
      }
      if (mounted) {
        setState(() {
          _levels = levels;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF000428), Color(0xFF004E92)],
          ),
        ),
        child: Stack(
          children: [
            _Starfield(),
            if (_isLoading)
              const Center(child: CircularProgressIndicator(color: Colors.amber))
            else
              _buildMapContent(),
            _buildGemWallet(),
            _buildBackButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildMapContent() {
    final width = MediaQuery.of(context).size.width;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 120),
      child: SizedBox(
        width: width,
        child: Stack(
          children: [
            CustomPaint(
              size: Size(width, _levels.length * 140.0),
              painter: _DashedLinePainter(levelsCount: _levels.length, screenWidth: width),
            ),
            Column(
              children: List.generate(_levels.length, (i) {
                final level = _levels[i];
                final isLeft = i.isEven;
                return Container(
                  height: 140,
                  alignment: isLeft ? Alignment.centerLeft : Alignment.centerRight,
                  padding: EdgeInsets.only(
                    left: isLeft ? width * 0.15 : 0,
                    right: isLeft ? 0 : width * 0.15,
                  ),
                  child: _LevelNode(
                    level: level,
                    onTap: level.isUnlocked
                        ? () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CelestialGameScreen(levelId: level.id),
                              ),
                            );
                            _loadData(); // Refresh after returning
                          }
                        : null,
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGemWallet() {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 10,
      right: 16,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.diamond, color: Colors.amber, size: 22)
                .animate(onPlay: (c) => c.repeat())
                .shimmer(color: Colors.white, duration: 2.seconds),
            const SizedBox(width: 6),
            Text('$_totalGems',
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16)),
          ],
        ),
      ).animate().fadeIn().slideX(begin: 0.5),
    );
  }

  Widget _buildBackButton() {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 10,
      left: 10,
      child: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
        onPressed: () => Navigator.pop(context),
        style: IconButton.styleFrom(backgroundColor: Colors.white24),
      ),
    );
  }
}

// ── Starfield background ──
class _Starfield extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final rng = math.Random(42); // fixed seed for stable positions
    return Stack(
      children: List.generate(30, (i) {
        return Positioned(
          left: rng.nextDouble() * size.width,
          top: rng.nextDouble() * size.height,
          child: Container(
            width: 2,
            height: 2,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .fadeOut(duration: (1 + rng.nextDouble() * 2).seconds)
              .scale(
                  begin: const Offset(0.5, 0.5),
                  end: const Offset(1.5, 1.5)),
        );
      }),
    );
  }
}

// ── Dashed line connecting levels ──
class _DashedLinePainter extends CustomPainter {
  final int levelsCount;
  final double screenWidth;
  _DashedLinePainter({required this.levelsCount, required this.screenWidth});

  @override
  void paint(Canvas canvas, Size size) {
    if (levelsCount < 2) return;
    final paint = Paint()
      ..color = Colors.white24
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    const double nodeHeight = 140;

    for (int i = 0; i < levelsCount - 1; i++) {
      final startIsLeft = i.isEven;
      final endIsLeft = (i + 1).isEven;

      final startX = startIsLeft ? screenWidth * 0.25 : screenWidth * 0.75;
      final startY = i * nodeHeight + 70;
      final endX = endIsLeft ? screenWidth * 0.25 : screenWidth * 0.75;
      final endY = (i + 1) * nodeHeight + 70;

      _drawDashedLine(canvas, Offset(startX, startY), Offset(endX, endY), paint);
    }
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    const double dashLen = 6;
    const double gapLen = 6;
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    final ux = dx / dist;
    final uy = dy / dist;
    double drawn = 0;
    while (drawn < dist) {
      final segEnd = math.min(drawn + dashLen, dist);
      canvas.drawLine(
        Offset(start.dx + ux * drawn, start.dy + uy * drawn),
        Offset(start.dx + ux * segEnd, start.dy + uy * segEnd),
        paint,
      );
      drawn += dashLen + gapLen;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── Individual level node ──
class _LevelNode extends StatelessWidget {
  final LevelData level;
  final VoidCallback? onTap;
  const _LevelNode({required this.level, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: level.isUnlocked ? Colors.transparent : Colors.white.withOpacity(0.08),
              boxShadow: [
                if (level.isUnlocked)
                  BoxShadow(
                    color: level.isCompleted
                        ? Colors.amber.withOpacity(0.5)
                        : Colors.amber.withOpacity(0.3),
                    blurRadius: level.isCompleted ? 12 : 22,
                    spreadRadius: 2,
                  ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Opacity(
                  opacity: level.isUnlocked ? 1 : 0.3,
                  child: Icon(
                    level.isCompleted ? Icons.stars_rounded : Icons.auto_awesome,
                    color: level.isCompleted ? Colors.amber : Colors.white70,
                    size: 36,
                  ),
                ),
                if (!level.isUnlocked)
                  const Icon(Icons.lock_rounded, color: Colors.white54, size: 18),
              ],
            ),
          )
              .animate(
                  onPlay: (c) =>
                      level.isUnlocked && !level.isCompleted ? c.repeat(reverse: true) : null)
              .scale(
                  begin: const Offset(1, 1),
                  end: const Offset(1.08, 1.08),
                  duration: 1800.ms),
          const SizedBox(height: 6),
          Text(
            level.title,
            style: TextStyle(
              color: level.isUnlocked ? Colors.white : Colors.white30,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
