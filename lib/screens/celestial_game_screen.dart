import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mutemate/widgets/confetti_widget.dart';
import '../services/game_logic_service.dart';
import '../services/reward_service.dart';

class CelestialGameScreen extends StatefulWidget {
  static const String routeName = '/celestial-game';
  final int levelId;

  const CelestialGameScreen({super.key, this.levelId = 1});

  @override
  State<CelestialGameScreen> createState() => _CelestialGameScreenState();
}

class _CelestialGameScreenState extends State<CelestialGameScreen> {
  final List<StarPoint> _stars = [];
  final List<TrailPoint> _trail = [];
  final List<OrbItem> _orbItems = [];
  final List<LabelItem> _labelItems = [];
  
  String? _activeOrbKey;
  Offset? _lastPointerPos;
  Timer? _fadeTimer;
  bool _showConfetti = false;
  bool _isVictory = false;

  int get _orbCount => _orbItems.length;

  @override
  void initState() {
    super.initState();
    _spawnStars();
    _spawnOrbs();
    _fadeTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      _updateTrail();
      if (mounted) setState(() {});
    });
  }

  void _spawnStars() {
    final random = math.Random();
    for (int i = 0; i < 25; i++) {
      _stars.add(StarPoint(
        x: random.nextDouble(),
        y: random.nextDouble(),
        size: 1.0 + random.nextDouble() * 2.5,
        delay: Duration(milliseconds: random.nextInt(2000)),
      ));
    }
  }

  void _spawnOrbs() {
    final selectedKeys = GameLogicService.levelRegistry[widget.levelId] ??
        GameLogicService.levelRegistry[1]!;

    for (var key in selectedKeys) {
      _orbItems.add(OrbItem(
        key: key,
        imagePath: 'assets/images/$key.jpg',
        signPath: 'assets/signs/$key.gif',
      ));
    }

    final shuffledLabels = List<String>.from(selectedKeys)..shuffle();
    for (var key in shuffledLabels) {
      _labelItems.add(LabelItem(key: key));
    }
  }

  void _updateTrail() {
    if (!mounted) return;
    final now = DateTime.now();
    _trail.removeWhere((p) => now.difference(p.timestamp).inMilliseconds > 800);
  }

  @override
  void dispose() {
    _fadeTimer?.cancel();
    super.dispose();
  }

  double _orbXForIndex(int i, double screenWidth) =>
      screenWidth * ((i + 1) / (_orbCount + 1));

  void _handlePanStart(Offset position, double orbSize) {
    if (_isVictory) return;
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    
    for (int i = 0; i < _orbCount; i++) {
      final orbX = _orbXForIndex(i, screenWidth);
      final orbY = screenHeight * 0.3;
      final dist = (position - Offset(orbX, orbY)).distance;
      
      if (dist < (orbSize / 2 + 10) && !_orbItems[i].isMatched && !_orbItems[i].isIgnited && !_orbItems[i].isFullyMatched) {
        setState(() {
          _activeOrbKey = _orbItems[i].key;
        });
        HapticFeedback.lightImpact();
        break;
      }
    }
  }

  void _handlePanEnd(Offset position, double orbSize) {
    if (_activeOrbKey == null) return;

    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    for (int i = 0; i < _labelItems.length; i++) {
      final labelX = _orbXForIndex(i, screenWidth);
      final labelY = screenHeight * 0.75;
      final dist = (position - Offset(labelX, labelY)).distance;

      if (dist < (orbSize / 2 + 20) && _labelItems[i].key == _activeOrbKey) {
        setState(() {
          _labelItems[i].isMatched = true;
          final orbIdx = _orbItems.indexWhere((o) => o.key == _activeOrbKey);
          _labelItems[i].targetPosition = Offset(
            _orbXForIndex(orbIdx, screenWidth),
            screenHeight * 0.3,
          );
          for (var orb in _orbItems) {
            if (orb.key == _activeOrbKey) {
              orb.isMatched = true;
              orb.isIgnited = true;
              orb.igniteTimestamp = DateTime.now();
              // Auto-complete after 3 seconds (no button tap needed)
              _scheduleAutoComplete(orb);
            }
          }
        });
        HapticFeedback.mediumImpact();
      }
    }

    setState(() {
      _activeOrbKey = null;
    });
  }

  void _scheduleAutoComplete(OrbItem orb) {
    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted || _isVictory) return;
      setState(() {
        orb.isIgnited = false;
        orb.isFullyMatched = true;
      });
      _checkWin();
    });
  }

  void _checkWin() {
    if (_orbItems.every((o) => o.isFullyMatched) && !_isVictory) {
      setState(() {
        _isVictory = true;
        _showConfetti = true;
      });
      _syncProgress();
      // Small delay to ensure confetti renders before dialog
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted) _showWinDialog();
      });
    }
  }

  Future<void> _syncProgress() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    try {
      // Double gems for first-time Level 10 completion
      int gemsToAward = 5;
      if (widget.levelId == 10) {
        final existing = await Supabase.instance.client
            .from('user_progress')
            .select()
            .eq('user_id', userId)
            .eq('level_id', 10)
            .maybeSingle();
        if (existing == null || existing['is_completed'] != true) {
          gemsToAward = 10;
        }
      }

      await RewardService.awardGems(
        userId: userId,
        gems: gemsToAward,
        source: 'celestial_connection',
        sourceId: 'level_${widget.levelId}_${DateTime.now().millisecondsSinceEpoch}',
        description: 'Completed Level ${widget.levelId}',
      );

      await Supabase.instance.client.from('user_progress').upsert({
        'user_id': userId,
        'level_id': widget.levelId,
        'is_completed': true,
        'gems_earned': gemsToAward,
        'updated_at': DateTime.now().toIso8601String(),
      }, onConflict: 'user_id,level_id');

      // Check for newly unlocked badges/milestones after earning gems
      await RewardService.checkBadgeEligibilityAndCreatePending(userId);
      await RewardService.checkMilestonesAndCreatePending(userId);
    } catch (e) {
      debugPrint('Sync Error: $e');
    }
  }

  void _showWinDialog() {
    if (!mounted) return;
    final int gems = (widget.levelId == 10) ? 10 : 5;
    final bool hasNextLevel = widget.levelId < 10;
    final navContext = context;
    showDialog(
      context: navContext,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Colors.white.withOpacity(0.95),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.levelId == 10 ? "🏆 MARATHON COMPLETE!" : "⭐ LEVEL ${widget.levelId} COMPLETE!",
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFFB71C1C)),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset('assets/images/me.jpg', width: 90, height: 90, fit: BoxFit.cover,
                errorBuilder: (c, _, __) => const Icon(Icons.person, size: 50, color: Colors.blue)),
            ).animate(onPlay: (c) => c.repeat())
              .scale(begin: const Offset(1, 1), end: const Offset(1.1, 1.1), duration: 600.ms, curve: Curves.easeInOut)
              .then()
              .scale(begin: const Offset(1.1, 1.1), end: const Offset(1, 1), duration: 600.ms),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.diamond, color: Color(0xFFE53935), size: 26),
                const SizedBox(width: 8),
                Text("+$gems Gems", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFFE53935))),
              ],
            ).animate().fadeIn(delay: 500.ms).scale(),
            const SizedBox(height: 24),
            if (hasNextLevel)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(dialogCtx).pop();
                    Navigator.of(navContext).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => CelestialGameScreen(levelId: widget.levelId + 1),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE53935),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                  child: Text("NEXT LEVEL → Level ${widget.levelId + 1}", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                ),
              ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.of(dialogCtx).pop();
                  Navigator.of(navContext).pop();
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFB71C1C),
                  side: const BorderSide(color: Color(0xFFB71C1C)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                ),
                child: const Text("BACK TO MAP", style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final double orbSize = math.min(size.width * (_orbCount > 3 ? 0.30 : 0.38), 200.0);
    final double labelWidth = orbSize * 1.5;

    return Scaffold(
      body: Listener(
        onPointerDown: (event) {
          _lastPointerPos = event.localPosition;
          _handlePanStart(event.localPosition, orbSize);
        },
        onPointerMove: (event) {
          _lastPointerPos = event.localPosition;
          setState(() {
            _trail.add(TrailPoint(
              position: event.localPosition,
              timestamp: DateTime.now(),
            ));
          });
        },
        onPointerUp: (event) {
          _handlePanEnd(_lastPointerPos ?? event.localPosition, orbSize);
        },
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF7F0000), Color(0xFFD32F2F)],
            ),
          ),
          child: Stack(
            children: [
              // Stars — warm sparkles on red bg
              ..._stars.map((star) => Positioned(
                left: star.x * size.width,
                top: star.y * size.height,
                child: Container(width: star.size, height: star.size, decoration: BoxDecoration(color: Colors.orange.withOpacity(0.7), shape: BoxShape.circle))
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .fadeOut(duration: 1.seconds, delay: star.delay)
                  .scale(begin: const Offset(0.5, 0.5), end: const Offset(1.2, 1.2), duration: 2.seconds),
              )),

              // Orb Row
              ...List.generate(_orbCount, (i) {
                final orb = _orbItems[i];
                final orbX = _orbXForIndex(i, size.width) - orbSize / 2;
                final orbY = size.height * 0.3 - orbSize / 2;

                return Positioned(
                  left: orbX,
                  top: orbY,
                  child: Column(
                    children: [
                      ConstellationOrb(orb: orb, size: orbSize)
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .moveY(begin: -5, end: 5, duration: 2.seconds, curve: Curves.easeInOut)
                        .animate(target: orb.isIgnited ? 1 : 0)
                        .scale(begin: const Offset(1, 1), end: const Offset(1.4, 1.4), duration: 500.ms, curve: Curves.elasticOut)
                        .shake(hz: 4, duration: 500.ms),
                      if (orb.isFullyMatched)
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Icon(Icons.check_circle, color: Colors.amber, size: 24),
                        ),
                    ],
                  ),
                );
              }),

              // Label Row
              ...List.generate(_labelItems.length, (i) {
                final label = _labelItems[i];
                final startX = _orbXForIndex(i, size.width) - labelWidth / 2;
                final startY = size.height * 0.75 - 20;

                return Positioned(
                  left: startX,
                  top: startY,
                  child: Container(
                    width: labelWidth,
                    alignment: Alignment.center,
                    child: Text(
                      label.key.toUpperCase(),
                      style: TextStyle(
                        color: label.isMatched ? Colors.amber : Colors.white.withOpacity(0.8),
                        fontWeight: FontWeight.bold,
                        fontSize: math.max(12.0, orbSize * 0.16),
                        letterSpacing: 1.0,
                        shadows: label.isMatched ? [const Shadow(color: Colors.amber, blurRadius: 10)] : [],
                      ),
                    ),
                  )
                    .animate(target: label.isMatched ? 1 : 0)
                    .move(
                      begin: Offset.zero,
                      end: label.targetPosition != null 
                        ? Offset(label.targetPosition!.dx - labelWidth / 2 - startX, label.targetPosition!.dy - startY)
                        : Offset.zero,
                      duration: 1.seconds,
                      curve: Curves.easeIn,
                    )
                    .fadeOut(duration: 1.seconds),
                );
              }),

              CustomPaint(painter: StardustPainter(_trail), size: Size.infinite),
              _buildHeader(),
              _buildBackButton(),

              if (_showConfetti)
                ConfettiWidget(
                  isActive: true,
                  duration: const Duration(seconds: 5),
                  onComplete: () => setState(() => _showConfetti = false),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final title = GameLogicService.levelTitles[widget.levelId] ?? 'Celestial Connection';
    return Positioned(
      top: MediaQuery.of(context).padding.top + 20,
      width: MediaQuery.of(context).size.width,
      child: Center(
        child: Text("Level ${widget.levelId}: $title",
          style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
      ),
    ).animate().fadeIn(duration: 1.seconds).slideY(begin: -0.2, end: 0);
  }

  Widget _buildBackButton() {
    return Positioned(top: MediaQuery.of(context).padding.top + 16, left: 16, child: IconButton(icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20), onPressed: () => Navigator.pop(context), style: IconButton.styleFrom(backgroundColor: Colors.white24)));
  }
}

class ConstellationOrb extends StatelessWidget {
  final OrbItem orb;
  final double size;
  const ConstellationOrb({super.key, required this.orb, required this.size});

  @override
  Widget build(BuildContext context) {
    bool isActive = orb.isIgnited || orb.isFullyMatched;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: orb.isIgnited ? Colors.white : (orb.isFullyMatched ? Colors.amber : Colors.white24), width: 2),
        boxShadow: [
          BoxShadow(
            color: orb.isIgnited ? Colors.orangeAccent : (orb.isFullyMatched ? Colors.amber.withOpacity(0.4) : Colors.white.withOpacity(0.15)),
            blurRadius: orb.isIgnited ? 25 : 10,
            spreadRadius: orb.isIgnited ? 3 : 0,
          ),
          if (orb.isIgnited)
            BoxShadow(color: Colors.orange.withOpacity(0.5), blurRadius: 30, spreadRadius: 5),
        ],
      ),
      child: ClipOval(
        child: isActive
          ? ColorFiltered(
              colorFilter: ColorFilter.mode(Colors.amber.withOpacity(orb.isIgnited ? 0.3 : 0.0), BlendMode.softLight),
              child: Image.asset(
                orb.signPath,
                fit: BoxFit.cover,
                errorBuilder: (ctx, err, st) => Image.asset(
                  orb.signPath.replaceAll('.gif', '.webp'),
                  fit: BoxFit.cover,
                  errorBuilder: (ctx, _, __) => const Icon(Icons.videocam_off, color: Colors.white, size: 30),
                ),
              ),
            )
          : Opacity(
              opacity: 0.4,
              child: ColorFiltered(
                colorFilter: const ColorFilter.matrix([0.2126, 0.7152, 0.0722, 0, 0, 0.2126, 0.7152, 0.0722, 0, 0, 0.2126, 0.7152, 0.0722, 0, 0, 0, 0, 0, 1, 0]),
                child: Image.asset(orb.imagePath, fit: BoxFit.cover),
              ),
            ),
      ),
    ).animate(target: orb.isIgnited ? 1 : 0).tint(color: Colors.white.withOpacity(0.2), duration: 500.ms);
  }
}

class OrbItem {
  final String key;
  final String imagePath;
  final String signPath;
  bool isMatched = false;
  bool isIgnited = false;
  bool isFullyMatched = false;
  DateTime? igniteTimestamp;
  OrbItem({required this.key, required this.imagePath, required this.signPath});
}

class LabelItem {
  final String key;
  bool isMatched = false;
  Offset? targetPosition;
  LabelItem({required this.key});
}

class StarPoint {
  final double x, y, size;
  final Duration delay;
  StarPoint({required this.x, required this.y, required this.size, required this.delay});
}

class TrailPoint {
  final Offset position;
  final DateTime timestamp;
  TrailPoint({required this.position, required this.timestamp});
}

class StardustPainter extends CustomPainter {
  final List<TrailPoint> points;
  StardustPainter(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final now = DateTime.now();
    final paint = Paint()..strokeCap = StrokeCap.round..strokeWidth = 5.0..style = PaintingStyle.stroke;

    for (int i = 0; i < points.length - 1; i++) {
      final p1 = points[i];
      final p2 = points[i+1];
      final age = now.difference(p1.timestamp).inMilliseconds;
      final opacity = (1.0 - (age / 800.0)).clamp(0.0, 1.0);
      if (opacity <= 0 || (p1.position - p2.position).distance > 100) continue;
      paint.color = const Color(0xFFFF7043).withOpacity(opacity);
      final glowPaint = Paint()..color = const Color(0xFFFF7043).withOpacity(opacity * 0.35)..strokeWidth = 10.0..strokeCap = StrokeCap.round..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0);
      canvas.drawLine(p1.position, p2.position, glowPaint);
      canvas.drawLine(p1.position, p2.position, paint);
    }
  }

  @override
  bool shouldRepaint(covariant StardustPainter oldDelegate) => true;
}
