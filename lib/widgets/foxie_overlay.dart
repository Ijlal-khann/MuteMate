import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/services/foxie_feedback_service.dart';

class FoxieOverlay extends StatefulWidget {
  final Widget child;
  const FoxieOverlay({super.key, required this.child});

  @override
  State<FoxieOverlay> createState() => _FoxieOverlayState();
}

class _FoxieOverlayState extends State<FoxieOverlay> {
  final FoxieFeedbackService _service = FoxieFeedbackService();
  bool _isJumping = false;

  @override
  void initState() {
    super.initState();
    _service.addListener(_onServiceUpdate);
  }

  @override
  void dispose() {
    _service.removeListener(_onServiceUpdate);
    super.dispose();
  }

  void _onServiceUpdate() {
    if (mounted) setState(() {});
  }

  void _handleTap() {
    setState(() => _isJumping = true);
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) setState(() => _isJumping = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final reaction = _service.currentReaction;

    return Stack(
      children: [
        widget.child,
        if (reaction != null)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: false, // We want to handle taps on Foxie
              child: Stack(
                children: [
                  // Full screen barrier to prevent other taps while Foxie is talking?
                  // No, user said "without disrupting underlying buttons" so we ignore background taps
                  Positioned(
                    bottom: reaction.animationStyle == "peek" ? -20 : 50,
                    right: 20, // Cleaned up duplicated right
                    left: reaction.animationStyle == "zoom" ? 0 : null,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // 1. Comic Speech Bubble
                          _buildSpeechBubble(reaction.message)
                              .animate()
                              .scale(curve: Curves.elasticOut, duration: 600.ms)
                              .fadeIn(),
                          const SizedBox(height: 10),
                          // 2. Foxie Image
                          GestureDetector(
                            onTap: _handleTap,
                            child: Image.asset(
                              _service.getImagePath(reaction.pose),
                              width: reaction.animationStyle == "zoom" ? 280 : 180,
                              height: reaction.animationStyle == "zoom" ? 280 : 180,
                            ).animate(target: _isJumping ? 1 : 0)
                             .moveY(begin: 0, end: -30, duration: 250.ms, curve: Curves.easeOut)
                             .then()
                             .moveY(begin: 0, end: 30, duration: 250.ms, curve: Curves.bounceIn),
                          ).animate()
                           .scale(curve: Curves.elasticOut, duration: 800.ms)
                           .fadeIn()
                           // Correct conditional animations
                           .then(duration: 600.ms)
                           .shake(hz: 4, curve: Curves.easeInOut, offset: reaction.animationStyle == "shake" ? const Offset(10, 0) : Offset.zero)
                           .shimmer(duration: 1500.ms, color: reaction.animationStyle == "zoom" ? Colors.white54 : null),
                        ],
                      ),
                    ),
                  ).animate(key: ValueKey(reaction.message)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSpeechBubble(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      constraints: const BoxConstraints(maxWidth: 250),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            offset: const Offset(4, 4),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: GoogleFonts.fredoka(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          // Triangle pointer for bubble
          Positioned(
            bottom: -22,
            right: 40,
            child: CustomPaint(
              painter: BubblePointerPainter(),
              size: const Size(20, 20),
            ),
          ),
        ],
      ),
    );
  }
}

class BubblePointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    
    final borderPaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(size.width, 0);
    path.lineTo(size.width / 2, size.height);
    path.close();

    canvas.drawPath(path, paint);
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
