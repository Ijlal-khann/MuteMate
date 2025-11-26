import 'dart:math';
import 'package:flutter/material.dart';

class ConfettiWidget extends StatefulWidget {
  final bool isActive;
  final Duration duration;
  final VoidCallback? onComplete;

  const ConfettiWidget({
    super.key,
    required this.isActive,
    this.duration = const Duration(seconds: 3),
    this.onComplete,
  });

  @override
  State<ConfettiWidget> createState() => _ConfettiWidgetState();
}

class _ConfettiWidgetState extends State<ConfettiWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  List<ConfettiParticle> particles = [];
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.duration,
      vsync: this,
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete?.call();
      }
    });

    if (widget.isActive) {
      _initParticles();
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(ConfettiWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _initParticles();
      _controller.reset();
      _controller.forward();
    }
  }

  void _initParticles() {
    particles = List.generate(50, (index) {
      return ConfettiParticle(
        color: _getRandomColor(),
        x: _random.nextDouble(),
        y: -0.1,
        rotation: _random.nextDouble() * 2 * pi,
        rotationSpeed: (_random.nextDouble() - 0.5) * 4,
        velocityX: (_random.nextDouble() - 0.5) * 2,
        velocityY: _random.nextDouble() * 2 + 1,
      );
    });
  }

  Color _getRandomColor() {
    final colors = [
      Colors.red,
      Colors.orange,
      Colors.yellow,
      Colors.green,
      Colors.blue,
      Colors.purple,
      Colors.pink,
      Colors.amber,
      Colors.cyan,
      Colors.lime,
    ];
    return colors[_random.nextInt(colors.length)];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isActive) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return CustomPaint(
            painter: ConfettiPainter(
              particles: particles,
              progress: _controller.value,
            ),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class ConfettiParticle {
  final Color color;
  final double x;
  final double y;
  final double rotation;
  final double rotationSpeed;
  final double velocityX;
  final double velocityY;

  ConfettiParticle({
    required this.color,
    required this.x,
    required this.y,
    required this.rotation,
    required this.rotationSpeed,
    required this.velocityX,
    required this.velocityY,
  });
}

class ConfettiPainter extends CustomPainter {
  final List<ConfettiParticle> particles;
  final double progress;

  ConfettiPainter({
    required this.particles,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final particle in particles) {
      final paint = Paint()
        ..color = particle.color.withOpacity(1 - progress)
        ..style = PaintingStyle.fill;

      // Calculate position based on progress
      final x = size.width * particle.x + particle.velocityX * size.width * progress;
      final y = particle.y * size.height + particle.velocityY * size.height * progress;

      // Don't draw particles that have fallen off screen
      if (y > size.height) continue;

      // Calculate rotation
      final rotation = particle.rotation + particle.rotationSpeed * progress * 2 * pi;

      // Save canvas state
      canvas.save();
      
      // Translate to particle position
      canvas.translate(x, y);
      
      // Rotate
      canvas.rotate(rotation);

      // Draw confetti piece (rectangle)
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: 8,
        height: 12,
      );
      canvas.drawRect(rect, paint);

      // Restore canvas state
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(ConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

/// Helper function to show confetti overlay
void showConfetti(BuildContext context, {Duration duration = const Duration(seconds: 3)}) {
  final overlay = Overlay.of(context);
  late OverlayEntry overlayEntry;

  overlayEntry = OverlayEntry(
    builder: (context) => Positioned.fill(
      child: ConfettiWidget(
        isActive: true,
        duration: duration,
        onComplete: () {
          overlayEntry.remove();
        },
      ),
    ),
  );

  overlay.insert(overlayEntry);
}


