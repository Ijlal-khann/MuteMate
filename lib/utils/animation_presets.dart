import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Reusable animation presets for consistent animations across the app
class AnimationPresets {
  // Bouncy scale animation for interactive elements
  static List<Effect> bouncyScale({Duration? delay}) {
    return [
      ScaleEffect(
        begin: const Offset(0, 0),
        end: const Offset(1, 1),
        duration: 600.ms,
        delay: delay ?? 0.ms,
        curve: Curves.elasticOut,
      ),
    ];
  }

  // Pulsing animation for claimable items
  static List<Effect> pulsingGlow({Duration? duration}) {
    return [
      ScaleEffect(
        begin: const Offset(1.0, 1.0),
        end: const Offset(1.05, 1.05),
        duration: duration ?? 1500.ms,
        curve: Curves.easeInOut,
      ),
      ScaleEffect(
        begin: const Offset(1.05, 1.05),
        end: const Offset(1.0, 1.0),
        duration: duration ?? 1500.ms,
        delay: duration ?? 1500.ms,
        curve: Curves.easeInOut,
      ),
    ];
  }

  // Wiggle animation for attention-grabbing
  static List<Effect> wiggle({int count = 3}) {
    return [
      ShakeEffect(
        duration: 500.ms,
        hz: 4,
        rotation: 0.05,
        curve: Curves.easeInOut,
      ),
    ];
  }

  // Slide in from bottom
  static List<Effect> slideInFromBottom({Duration? delay}) {
    return [
      SlideEffect(
        begin: const Offset(0, 0.3),
        end: Offset.zero,
        duration: 400.ms,
        delay: delay ?? 0.ms,
        curve: Curves.easeOut,
      ),
      FadeEffect(
        begin: 0,
        end: 1,
        duration: 400.ms,
        delay: delay ?? 0.ms,
      ),
    ];
  }

  // Pop effect when tapping
  static List<Effect> popEffect() {
    return [
      ScaleEffect(
        begin: const Offset(1, 1),
        end: const Offset(1.2, 1.2),
        duration: 100.ms,
        curve: Curves.easeOut,
      ),
      ScaleEffect(
        begin: const Offset(1.2, 1.2),
        end: const Offset(1, 1),
        duration: 100.ms,
        delay: 100.ms,
        curve: Curves.easeIn,
      ),
    ];
  }

  // Shimmer colors for different badge states
  static ShimmerConfig goldShimmer = const ShimmerConfig(
    baseColor: Color(0xFFFFD700),
    highlightColor: Color(0xFFFFF8DC),
  );

  static ShimmerConfig silverShimmer = const ShimmerConfig(
    baseColor: Color(0xFFC0C0C0),
    highlightColor: Color(0xFFE8E8E8),
  );

  static ShimmerConfig bronzeShimmer = const ShimmerConfig(
    baseColor: Color(0xFFCD7F32),
    highlightColor: Color(0xFFE89A5C),
  );

  static ShimmerConfig blueShimmer = const ShimmerConfig(
    baseColor: Color(0xFF64B5F6),
    highlightColor: Color(0xFF90CAF9),
  );

  static ShimmerConfig greenShimmer = const ShimmerConfig(
    baseColor: Color(0xFF81C784),
    highlightColor: Color(0xFFA5D6A7),
  );

  static ShimmerConfig purpleShimmer = const ShimmerConfig(
    baseColor: Color(0xFF9C27B0),
    highlightColor: Color(0xFFBA68C8),
  );
}

class ShimmerConfig {
  final Color baseColor;
  final Color highlightColor;

  const ShimmerConfig({
    required this.baseColor,
    required this.highlightColor,
  });
}

