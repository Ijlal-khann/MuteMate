import 'package:flutter/material.dart';

/// Visual pulse/ripple effect for interactions (replaces audio cues)
class VisualPulse extends StatefulWidget {
  final Widget child;
  final Color pulseColor;
  final Duration duration;
  final VoidCallback? onPulseComplete;

  const VisualPulse({
    super.key,
    required this.child,
    this.pulseColor = Colors.blue,
    this.duration = const Duration(milliseconds: 600),
    this.onPulseComplete,
  });

  @override
  State<VisualPulse> createState() => _VisualPulseState();
}

class _VisualPulseState extends State<VisualPulse>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.duration,
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 2.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOut,
      ),
    );

    _opacityAnimation = Tween<double>(begin: 0.8, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOut,
      ),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onPulseComplete?.call();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void trigger() {
    _controller.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        widget.child,
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            if (_controller.value == 0.0) return const SizedBox.shrink();
            return CustomPaint(
              size: Size.infinite,
              painter: _PulsePainter(
                scale: _scaleAnimation.value,
                opacity: _opacityAnimation.value,
                color: widget.pulseColor,
              ),
            );
          },
        ),
      ],
    );
  }
}

class _PulsePainter extends CustomPainter {
  final double scale;
  final double opacity;
  final Color color;

  _PulsePainter({
    required this.scale,
    required this.opacity,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) * scale;

    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(_PulsePainter oldDelegate) {
    return oldDelegate.scale != scale || oldDelegate.opacity != opacity;
  }
}

/// Helper widget to trigger pulse on tap
class PulsableWidget extends StatefulWidget {
  final Widget child;
  final Color pulseColor;
  final VoidCallback? onTap;

  const PulsableWidget({
    super.key,
    required this.child,
    this.pulseColor = Colors.blue,
    this.onTap,
  });

  @override
  State<PulsableWidget> createState() => _PulsableWidgetState();
}

class _PulsableWidgetState extends State<PulsableWidget> {
  final GlobalKey<_VisualPulseState> _pulseKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        _pulseKey.currentState?.trigger();
        widget.onTap?.call();
      },
      child: VisualPulse(
        key: _pulseKey,
        pulseColor: widget.pulseColor,
        child: widget.child,
      ),
    );
  }
}

