import 'package:flutter/material.dart';
import 'package:mutemate/screens/level_map_screen.dart';
import 'package:mutemate/screens/stellar_map_screen.dart';
import 'package:mutemate/screens/celestial_game_screen.dart';
import 'package:mutemate/utils/responsive_helper.dart';

class FeatureGamesScreen extends StatelessWidget {
  static const String routeName = '/feature-games';
  const FeatureGamesScreen({super.key});

  Color get red => const Color(0xFFFF6B6B);
  Color get pink => const Color(0xFFFF8A80);
  Color get lightPink => const Color(0xFFFFEBEE);

  Widget _gameCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String description,
    Color? color,
    VoidCallback? onTap,
  }) {
    final Color base = color ?? red;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Ink(
        decoration: BoxDecoration(
          color: base,
          borderRadius: BorderRadius.circular(24),
          boxShadow: <BoxShadow>[
            BoxShadow(color: base.withOpacity(0.35), blurRadius: 16, offset: const Offset(0, 8)),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              Container(
                height: 64,
                width: 64,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: Icon(icon, size: 34, color: base),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
                    const SizedBox(height: 6),
                    Text(description, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF7F8),
      appBar: AppBar(
        title: const Text('Games'),
        backgroundColor: red,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: ResponsiveHelper.responsivePadding(context),
        children: <Widget>[
          _gameCard(
            context: context,
            icon: Icons.auto_awesome,
            title: 'Celestial Connection',
            description: 'Connect with the stars and leave a trail of stardust!',
            color: const Color(0xFFFE5F75),
            onTap: () => Navigator.pushNamed(context, StellarMapScreen.routeName),
          ),
          SizedBox(height: ResponsiveHelper.responsiveSpacing(context, mobile: 10, tablet: 12, desktop: 14)),
          _gameCard(
            context: context,
            icon: Icons.handshake_outlined,
            title: 'Sign Match Battle',
            description: 'Match signs to words.',
            color: pink,
            onTap: () {
              Navigator.of(context).pushNamed(LevelMapScreen.routeName);
            },
          ),
          SizedBox(height: ResponsiveHelper.responsiveSpacing(context, mobile: 10, tablet: 12, desktop: 14)),
          _gameCard(
            context: context,
            icon: Icons.sports_esports_outlined,
            title: 'Gesture Quest',
            description: 'Complete gesture challenges.',
            color: red,
          ),
          SizedBox(height: ResponsiveHelper.responsiveSpacing(context, mobile: 10, tablet: 12, desktop: 14)),
          _gameCard(
            context: context,
            icon: Icons.flash_on_outlined,
            title: 'Time Sign Hero',
            description: 'Answer quickly and score higher!',
            color: Colors.pinkAccent,
          ),
          SizedBox(height: ResponsiveHelper.responsiveSpacing(context, mobile: 16, tablet: 20, desktop: 24)),
          // Leaderboard area
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: lightPink, width: 2),
            ),
            padding: ResponsiveHelper.responsivePadding(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const <Widget>[
                Text('Your Best Scores', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                SizedBox(height: 8),
                Text('Sign Match: 950 pts | Gesture Quest: 1200 pts | Time Sign Hero: 800 pts',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          SizedBox(height: ResponsiveHelper.responsiveSpacing(context, mobile: 10, tablet: 12, desktop: 14)),
        ],
      ),
    );
  }
}


