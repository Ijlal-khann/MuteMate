import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/screens/level_map_screen.dart';
import 'package:mutemate/screens/stellar_map_screen.dart';

class FeatureGamesScreen extends StatelessWidget {
  static const String routeName = '/feature-games';
  const FeatureGamesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Galaxy Arcade',
          style: GoogleFonts.fredoka(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 24,
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0A0E21), Color(0xFF1D1B44)],
          ),
        ),
        child: Stack(
          children: [
            // 1. Star Field Background
            const _StarField(),

            // 2. Main Selection Area
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 40),
                      // Celestial Connection Hub
                      _GameHub(
                        title: 'Celestial Connection',
                        score: '950 pts',
                        imageAsset: 'assets/dashboard/celestial.png',
                        mascotAsset: 'assets/dashboard/foxie_thumbs_up.png',
                        mascotAlignment: Alignment.topRight,
                        onTap: () => Navigator.pushNamed(context, StellarMapScreen.routeName),
                        isLeft: true,
                      ),
                      
                      const SizedBox(height: 60),

                      // Sign Match Battle Hub
                      _GameHub(
                        title: 'Sign Match Battle',
                        score: '1200 pts',
                        imageAsset: 'assets/dashboard/sign_matcher.png',
                        mascotAsset: 'assets/dashboard/foxie_clap.png',
                        mascotAlignment: Alignment.bottomLeft,
                        onTap: () => Navigator.pushNamed(context, LevelMapScreen.routeName),
                        isLeft: false,
                      ),
                      
                      const SizedBox(height: 60),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StarField extends StatelessWidget {
  const _StarField();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: List.generate(50, (index) {
        final double top = (index * 137 % 800).toDouble();
        final double left = (index * 241 % 400).toDouble();
        final double size = (index % 3 + 1).toDouble();
        
        return Positioned(
          top: top,
          left: left,
          child: Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ).animate(onPlay: (controller) => controller.repeat(reverse: true))
           .fadeOut(duration: (1000 + index * 100).ms),
        );
      }),
    );
  }
}

class _GameHub extends StatefulWidget {
  final String title;
  final String score;
  final String imageAsset;
  final String mascotAsset;
  final Alignment mascotAlignment;
  final VoidCallback onTap;
  final bool isLeft;

  const _GameHub({
    required this.title,
    required this.score,
    required this.imageAsset,
    required this.mascotAsset,
    required this.mascotAlignment,
    required this.onTap,
    required this.isLeft,
  });

  @override
  State<_GameHub> createState() => _GameHubState();
}

class _GameHubState extends State<_GameHub> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(seconds: 3),
      curve: Curves.easeInOutSine,
      builder: (context, value, child) {
        // Floating bobbing effect
        final double offset = (widget.isLeft ? 1 : -1) * (15 * (1 - (2 * value).abs()));
        return Transform.translate(
          offset: Offset(0, offset),
          child: child,
        );
      },
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _isPressed ? 0.92 : 1.0,
          duration: const Duration(milliseconds: 100),
          child: Container(
            width: 380, // Increased width from 320
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // 3D Shadow
                Positioned(
                  bottom: -15,
                  left: 20,
                  right: 20,
                  child: Container(
                    height: 20,
                    decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1A1A2E).withOpacity(0.8),
                          blurRadius: 25,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                  ),
                ),

                // Main Hub Content
                Column(
                  children: [
                    // The Game Poster
                    Container(
                      height: 220, // Increased height from 180
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.white.withOpacity(0.2), width: 2),
                        image: DecorationImage(
                          image: AssetImage(widget.imageAsset),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Glassmorphic Label
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withOpacity(0.1), width: 1),
                      ),
                      child: Column(
                        children: [
                          Text(
                            widget.title,
                            style: GoogleFonts.fredoka(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Best Score: ${widget.score}',
                            style: GoogleFonts.poppins(
                              color: const Color(0xFFFFD700), // Glowing Gold
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              shadows: [
                                Shadow(color: const Color(0xFFFFD700).withOpacity(0.5), blurRadius: 10),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // Mascot Positioning
                Positioned(
                  top: widget.mascotAlignment == Alignment.topRight ? -45 : null,
                  bottom: widget.mascotAlignment == Alignment.bottomLeft ? 50 : null,
                  right: widget.mascotAlignment == Alignment.topRight ? -30 : null,
                  left: widget.mascotAlignment == Alignment.bottomLeft ? -40 : null,
                  child: Image.asset(
                    widget.mascotAsset,
                    width: 130, // Increased mascot size
                  ).animate(onPlay: (c) => c.repeat(reverse: true))
                   .shimmer(duration: 3000.ms, color: Colors.white24)
                   .slideY(begin: 0, end: 0.1, duration: 2000.ms),
                ),
              ],
            ),
          ),
        ).animate().fadeIn(duration: 600.ms).scale(curve: Curves.easeOutBack),
      ),
    );
  }
}


