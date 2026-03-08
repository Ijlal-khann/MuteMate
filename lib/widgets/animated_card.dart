import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// An animated card with tap animations (scale, glow)
class AnimatedCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final List<BoxShadow>? boxShadow;
  final bool isPlayful; // For kid-friendly bouncy animations vs professional
  final int delayMs; // Delay for staggered animations

  const AnimatedCard({
    super.key,
    required this.child,
    this.onTap,
    this.color,
    this.padding,
    this.borderRadius,
    this.boxShadow,
    this.isPlayful = false,
    this.delayMs = 0,
  });

  @override
  State<AnimatedCard> createState() => _AnimatedCardState();
}

class _AnimatedCardState extends State<AnimatedCard>
    with SingleTickerProviderStateMixin {
  bool _isPressed = false;
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: widget.isPlayful
          ? const Duration(milliseconds: 200)
          : const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: widget.isPlayful ? 0.95 : 0.97,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: widget.isPlayful ? Curves.elasticOut : Curves.easeInOut,
    ));
    _glowAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    if (widget.onTap != null) {
      setState(() => _isPressed = true);
      _controller.forward();
    }
  }

  void _handleTapUp(TapUpDetails details) {
    if (widget.onTap != null) {
      setState(() => _isPressed = false);
      _controller.reverse();
      widget.onTap?.call();
    }
  }

  void _handleTapCancel() {
    setState(() => _isPressed = false);
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    Widget card = GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: AnimatedBuilder(
          animation: _glowAnimation,
          builder: (context, child) {
            return Container(
              padding: widget.padding,
              decoration: BoxDecoration(
                color: widget.color,
                borderRadius: widget.borderRadius ?? BorderRadius.circular(24),
                boxShadow: widget.boxShadow ??
                    [
                      BoxShadow(
                        color: (widget.color ?? Colors.grey)
                            .withOpacity(0.2 + (_glowAnimation.value * 0.2)),
                        blurRadius: 8 + (_glowAnimation.value * 8),
                        offset: const Offset(0, 4),
                      ),
                    ],
              ),
              child: widget.child,
            );
          },
        ),
      ),
    );

    // Add fade-in animation with delay
    return card
        .animate()
        .fadeIn(duration: 300.ms, delay: widget.delayMs.ms)
        .slideY(begin: 0.1, end: 0, duration: 300.ms, delay: widget.delayMs.ms);
  }
}










