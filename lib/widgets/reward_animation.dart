import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';

class RewardAnimation extends StatefulWidget {
  final Widget child;
  final bool showConfetti;
  final bool showStars;
  final VoidCallback? onAnimationComplete;

  const RewardAnimation({
    super.key,
    required this.child,
    this.showConfetti = false,
    this.showStars = false,
    this.onAnimationComplete,
  });

  @override
  State<RewardAnimation> createState() => _RewardAnimationState();
}

class _RewardAnimationState extends State<RewardAnimation> {
  late ConfettiController _confettiController;
  bool _showStars = false;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 3));
    
    if (widget.showConfetti) {
      _confettiController.play();
    }
    
    if (widget.showStars) {
      setState(() => _showStars = true);
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() => _showStars = false);
          widget.onAnimationComplete?.call();
        }
      });
    } else if (widget.showConfetti) {
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) {
          widget.onAnimationComplete?.call();
        }
      });
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (widget.showConfetti)
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirection: 3.14 / 2, // Down
              maxBlastForce: 5,
              minBlastForce: 2,
              emissionFrequency: 0.05,
              numberOfParticles: 50,
              gravity: 0.1,
            ),
          ),
        if (_showStars) _buildStarBurst(),
      ],
    );
  }

  Widget _buildStarBurst() {
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(
          painter: StarBurstPainter(),
        ),
      ),
    );
  }
}

class StarBurstPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.amber
      ..style = PaintingStyle.fill;

    final center = Offset(size.width / 2, size.height / 2);
    final starCount = 8;

    for (int i = 0; i < starCount; i++) {
      final angle = (i * 2 * 3.14159) / starCount;
      final distance = 80.0 + (i % 3) * 20.0;
      final x = center.dx + distance * math.cos(angle);
      final y = center.dy + distance * math.sin(angle);

      _drawStar(canvas, Offset(x, y), paint);
    }
  }

  void _drawStar(Canvas canvas, Offset center, Paint paint) {
    final path = Path();
    final outerRadius = 20.0;
    final innerRadius = 10.0;
    final spikes = 5;

    for (int i = 0; i < spikes * 2; i++) {
      final angle = (i * 3.14159) / spikes - 3.14159 / 2;
      final radius = i.isEven ? outerRadius : innerRadius;
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


