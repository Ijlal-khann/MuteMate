import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:confetti/confetti.dart';
import 'dart:math';

/// Shows celebration animations when a reward is claimed
class ClaimCelebration {
  /// Show celebration overlay with Lottie and confetti
  static void show(
    BuildContext context, {
    required int pointsEarned,
    int gemsEarned = 0,
    String? message,
  }) {
    final overlay = Overlay.of(context);
    late OverlayEntry overlayEntry;
    
    final confettiController = ConfettiController(duration: const Duration(seconds: 2));

    overlayEntry = OverlayEntry(
      builder: (context) => ClaimCelebrationWidget(
        pointsEarned: pointsEarned,
        gemsEarned: gemsEarned,
        message: message,
        confettiController: confettiController,
        onComplete: () {
          confettiController.dispose();
          overlayEntry.remove();
        },
      ),
    );

    overlay.insert(overlayEntry);
    
    // Start confetti
    confettiController.play();
  }
}

class ClaimCelebrationWidget extends StatefulWidget {
  final int pointsEarned;
  final int gemsEarned;
  final String? message;
  final ConfettiController confettiController;
  final VoidCallback onComplete;

  const ClaimCelebrationWidget({
    super.key,
    required this.pointsEarned,
    required this.gemsEarned,
    required this.message,
    required this.confettiController,
    required this.onComplete,
  });

  @override
  State<ClaimCelebrationWidget> createState() => _ClaimCelebrationWidgetState();
}

class _ClaimCelebrationWidgetState extends State<ClaimCelebrationWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 2500),
      vsync: this,
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.2).chain(CurveTween(curve: Curves.elasticOut)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.2, end: 1.0),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.0),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.0).chain(CurveTween(curve: Curves.easeIn)),
        weight: 20,
      ),
    ]).animate(_animationController);

    _fadeAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.8, 1.0, curve: Curves.easeOut),
      ),
    );

    _animationController.forward().then((_) {
      widget.onComplete();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // Confetti
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: widget.confettiController,
              blastDirection: pi / 2,
              blastDirectionality: BlastDirectionality.explosive,
              particleDrag: 0.05,
              emissionFrequency: 0.05,
              numberOfParticles: 50,
              gravity: 0.1,
              shouldLoop: false,
              colors: const [
                Colors.green,
                Colors.blue,
                Colors.pink,
                Colors.orange,
                Colors.purple,
                Colors.yellow,
              ],
            ),
          ),

          // Stars animation (using Lottie from network)
          Center(
            child: AnimatedBuilder(
              animation: _scaleAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Opacity(
                    opacity: _fadeAnimation.value,
                    child: SizedBox(
                      width: 300,
                      height: 300,
                      child: Lottie.network(
                        'https://lottie.host/embed/0c5cbeff-7b11-4a21-8761-f8b97c8bac67/iNYb8aAl1T.json',
                        fit: BoxFit.contain,
                        repeat: false,
                        errorBuilder: (context, error, stackTrace) {
                          // Fallback to simple star icon if Lottie fails
                          return const Icon(
                            Icons.stars,
                            size: 150,
                            color: Colors.amber,
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Points earned text
          Center(
            child: AnimatedBuilder(
              animation: _scaleAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _scaleAnimation.value * 0.8,
                  child: Opacity(
                    opacity: _fadeAnimation.value,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.message != null) ...[
                            Text(
                              widget.message!,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                          ],
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.star, color: Colors.amber, size: 32),
                              const SizedBox(width: 8),
                              Text(
                                '+${widget.pointsEarned}',
                                style: const TextStyle(
                                  fontSize: 36,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.amber,
                                ),
                              ),
                            ],
                          ),
                          if (widget.gemsEarned > 0) ...[
                            const SizedBox(height: 8),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.diamond, color: Colors.blue, size: 28),
                                const SizedBox(width: 8),
                                Text(
                                  '+${widget.gemsEarned}',
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}



