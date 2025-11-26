import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/widgets/reward_animation.dart';

class AchievementPopup extends StatefulWidget {
  final String title;
  final String message;
  final IconData? icon;
  final Color? color;
  final int? pointsAwarded;
  final int? gemsAwarded;
  final VoidCallback? onDismiss;

  const AchievementPopup({
    super.key,
    required this.title,
    required this.message,
    this.icon,
    this.color,
    this.pointsAwarded,
    this.gemsAwarded,
    this.onDismiss,
  });

  @override
  State<AchievementPopup> createState() => _AchievementPopupState();

  static void show({
    required BuildContext context,
    required String title,
    required String message,
    IconData? icon,
    Color? color,
    int? pointsAwarded,
    int? gemsAwarded,
    VoidCallback? onDismiss,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.5),
      builder: (context) => RewardAnimation(
        showConfetti: true,
        showStars: true,
        child: AchievementPopup(
          title: title,
          message: message,
          icon: icon,
          color: color,
          pointsAwarded: pointsAwarded,
          gemsAwarded: gemsAwarded,
          onDismiss: () {
            Navigator.of(context).pop();
            onDismiss?.call();
          },
        ),
      ),
    );
  }
}

class _AchievementPopupState extends State<AchievementPopup>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _controller.forward();

    // Auto dismiss after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        _dismiss();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _dismiss() {
    _controller.reverse().then((_) {
      if (mounted) {
        widget.onDismiss?.call();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Material(
          color: Colors.transparent,
          child: Center(
            child: Container(
              margin: const EdgeInsets.all(24),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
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
                  // Icon
                  if (widget.icon != null)
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: (widget.color ?? Colors.amber).withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        widget.icon,
                        size: 40,
                        color: widget.color ?? Colors.amber,
                      ),
                    ),
                  const SizedBox(height: 16),
                  // Title
                  Text(
                    widget.title,
                    style: GoogleFonts.nunito(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[800],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  // Message
                  Text(
                    widget.message,
                    style: GoogleFonts.nunito(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  // Rewards
                  if (widget.pointsAwarded != null || widget.gemsAwarded != null) ...[
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.pointsAwarded != null) ...[
                          Icon(Icons.star, color: Colors.amber, size: 20),
                          const SizedBox(width: 4),
                          Text(
                            '+${widget.pointsAwarded} Points',
                            style: GoogleFonts.nunito(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.amber[800],
                            ),
                          ),
                        ],
                        if (widget.pointsAwarded != null && widget.gemsAwarded != null)
                          const SizedBox(width: 16),
                        if (widget.gemsAwarded != null) ...[
                          Icon(Icons.diamond, color: Colors.blue, size: 20),
                          const SizedBox(width: 4),
                          Text(
                            '+${widget.gemsAwarded} Gems',
                            style: GoogleFonts.nunito(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue[800],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  // Dismiss button
                  TextButton(
                    onPressed: _dismiss,
                    child: Text(
                      'Awesome!',
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.bold,
                        color: widget.color ?? Colors.amber,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}



