import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/screens/login_screen.dart';
import 'package:mutemate/screens/quiz_management_screen.dart';
import 'package:mutemate/screens/user_management_screen.dart';
import 'package:mutemate/screens/lesson_management_screen.dart';
import 'package:mutemate/widgets/animated_card.dart';
import 'package:mutemate/utils/responsive_helper.dart';
import 'package:flutter_animate/flutter_animate.dart';

import 'content_upload_screen.dart';
import 'game_settings_screen.dart';
import 'gamification_screen.dart';


class AdminDashboardScreen extends StatelessWidget {
  static const String routeName = '/admin-dashboard';
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Professional Admin Color Palette
    final Color primaryColor = const Color(0xFF2C3E50); // A deep, dark blue
    final Color backgroundColor = const Color(0xFFECF0F1); // A very light, clean grey

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: Text(
          'Admin Panel',
          style: GoogleFonts.nunito(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            letterSpacing: 0.5,
          ),
        ).animate().fadeIn(duration: 400.ms).slideX(begin: -0.1, end: 0),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Log Out',
            icon: const Icon(Icons.logout),
            onPressed: () {
              Navigator.of(context).pushNamedAndRemoveUntil(
                LoginScreen.routeName,
                    (Route<dynamic> route) => false,
              );
            },
          ),
        ],
      ),
      body: GridView.count(
        padding: ResponsiveHelper.responsivePadding(context),
        crossAxisCount: ResponsiveHelper.responsiveGridCount(
          context,
          mobile: 2,
          tablet: 3,
          desktop: 4,
        ),
        crossAxisSpacing: 20,
        mainAxisSpacing: 20,
        children: [
          _AdminFeatureCard(
            title: 'User Management',
            icon: Icons.people_alt_outlined,
            color: Colors.blue.shade700,
            index: 0,
            onTap: () {
              Navigator.pushNamed(context, UserManagementScreen.routeName);
            },
          ),
          _AdminFeatureCard(
            title: 'Lesson Management',
            icon: Icons.library_books_outlined,
            color: Colors.green.shade700,
            index: 1,
            onTap: () {
              Navigator.pushNamed(context, LessonManagementScreen.routeName);
            },
          ),
          _AdminFeatureCard(
            title: 'Quiz Control',
            icon: Icons.quiz_outlined,
            color: Colors.orange.shade800,
            index: 2,
            onTap: () {
              Navigator.pushNamed(context, QuizManagementScreen.routeName);
            },
          ),
          _AdminFeatureCard(
            title: 'Game Settings',
            icon: Icons.videogame_asset_outlined,
            color: Colors.purple.shade600,
            index: 3,
            onTap: () {
              Navigator.pushNamed(context, GameSettingsScreen.routeName);
            },
          ),
          _AdminFeatureCard(
            title: 'Gamification',
            icon: Icons.star_outline_rounded,
            color: Colors.amber.shade800,
            index: 4,
            onTap: () {
              Navigator.pushNamed(context, GamificationScreen.routeName);
            },
          ),
          _AdminFeatureCard(
            title: 'Content Upload',
            icon: Icons.upload_file_outlined,
            color: Colors.teal.shade600,
            index: 5,
            onTap: () {
              Navigator.pushNamed(context, ContentUploadScreen.routeName);
            },
          ),
        ],
      ),
    );
  }
}

// A reusable card widget for the admin features with high-tech aesthetic
class _AdminFeatureCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final int index;

  const _AdminFeatureCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedCard(
      isPlayful: false,
      delayMs: index * 80,
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      padding: const EdgeInsets.all(24),
      boxShadow: [
        BoxShadow(
          color: color.withOpacity(0.2),
          blurRadius: 12,
          offset: const Offset(0, 4),
          spreadRadius: 1,
        ),
        BoxShadow(
          color: Colors.black.withOpacity(0.05),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color.withOpacity(0.08),
              Colors.white,
              color.withOpacity(0.03),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
                border: Border.all(
                  color: color.withOpacity(0.3),
                  width: 2,
                ),
              ),
              child: Icon(icon, size: 48, color: color),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF2C3E50),
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}