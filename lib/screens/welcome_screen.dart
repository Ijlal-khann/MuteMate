import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/screens/smart_role_setup_screen.dart';
import 'package:mutemate/services/app_preferences.dart';
import 'package:mutemate/utils/responsive_helper.dart';
import 'package:mutemate/widgets/animated_button.dart';
import 'package:flutter_animate/flutter_animate.dart';

class WelcomeScreen extends StatefulWidget {
  static const String routeName = '/welcome';
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<WelcomePageData> _pages = [
    WelcomePageData(
      title: 'Welcome to MuteMate! (Auto-Update Test)',
      description: 'Your interactive companion for learning sign language in a fun and engaging way.',
      icon: Icons.handshake_rounded,
      color: const Color(0xFF64B5F6),
    ),
    WelcomePageData(
      title: '3D Visual Learning',
      description: 'Learn sign language through animated 3D lessons that make learning intuitive and memorable.',
      icon: Icons.menu_book_rounded,
      color: const Color(0xFFFFD54F),
    ),
    WelcomePageData(
      title: 'Interactive Games',
      description: 'Practice and master sign language through fun educational games designed for all ages.',
      icon: Icons.videogame_asset_rounded,
      color: const Color(0xFFFF6B6B),
    ),
    WelcomePageData(
      title: 'Track Your Progress',
      description: 'Monitor your learning journey, earn rewards, and celebrate your achievements!',
      icon: Icons.trending_up_rounded,
      color: const Color(0xFF81C784),
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _navigateToRoleSetup();
    }
  }

  void _navigateToRoleSetup() async {
    // Mark that user has seen the welcome screen
    await AppPreferences.setHasSeenWelcome(true);
    if (mounted) {
      Navigator.pushNamed(context, SmartRoleSetupScreen.routeName);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFFE3F2FD), // Light blue
              const Color(0xFFFFF9E6), // Light golden/yellow
              const Color(0xFFE8F5E9), // Light green accent
            ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              // Decorative animated background circles matching logo colors
              Positioned(
                top: -100,
                right: -100,
                child: Container(
                  width: 300,
                  height: 300,
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFFFFD700).withOpacity(0.25), // Golden yellow
                        const Color(0xFFFFD700).withOpacity(0.0),
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                ),
              )
                  .animate()
                  .fadeIn(duration: 1000.ms)
                  .scale(begin: const Offset(0.8, 0.8), end: const Offset(1.0, 1.0), duration: 2000.ms, curve: Curves.easeOut),
              Positioned(
                bottom: -120,
                left: -120,
                child: Container(
                  width: 350,
                  height: 350,
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF42A5F5).withOpacity(0.25), // Blue matching logo
                        const Color(0xFF42A5F5).withOpacity(0.0),
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                ),
              )
                  .animate()
                  .fadeIn(duration: 1000.ms, delay: 200.ms)
                  .scale(begin: const Offset(0.8, 0.8), end: const Offset(1.0, 1.0), duration: 2000.ms, delay: 200.ms, curve: Curves.easeOut),
              Positioned(
                top: 200,
                left: 50,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFFFFD700).withOpacity(0.15),
                        const Color(0xFFFFD700).withOpacity(0.0),
                      ],
                    ),
                    shape: BoxShape.circle,
                  ),
                ),
              )
                  .animate()
                  .fadeIn(duration: 1000.ms, delay: 400.ms)
                  .scale(begin: const Offset(0.8, 0.8), end: const Offset(1.0, 1.0), duration: 2000.ms, delay: 400.ms, curve: Curves.easeOut),
            Column(
              children: [
                // Skip button
                Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: ResponsiveHelper.responsivePadding(context),
                    child: TextButton(
                      onPressed: _navigateToRoleSetup,
                      child: Text(
                        'Skip',
                        style: GoogleFonts.nunito(
                          color: Colors.grey[700],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                )
                    .animate()
                    .fadeIn(duration: 400.ms)
                    .slideX(begin: 0.2, end: 0),
            // Page view
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentPage = index;
                  });
                },
                itemCount: _pages.length,
                itemBuilder: (context, index) {
                  return _buildPage(_pages[index]);
                },
              ),
            ),
            // Page indicators
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _pages.length,
                (index) => _buildPageIndicator(index == _currentPage),
              ),
            ),
            const SizedBox(height: 32),
                // Next/Get Started button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                  child: ElevatedButton(
                    onPressed: _nextPage,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _pages[_currentPage].color,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 56),
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: Text(
                      _currentPage == _pages.length - 1 ? 'Get Started' : 'Next',
                      style: GoogleFonts.nunito(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        height: 1.2,
                      ),
                      overflow: TextOverflow.visible,
                    ),
                  ),
                )
                    .animate()
                    .fadeIn(duration: 400.ms, delay: 300.ms)
                    .slideY(begin: 0.2, end: 0, delay: 300.ms),
              ],
            ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPage(WelcomePageData data) {
    final isFirstPage = _pages.indexOf(data) == 0;
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Logo on first page, icon on others
          if (isFirstPage)
            // Logo with animation
            Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: data.color.withOpacity(0.3),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/logo.png',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(
                      data.icon,
                      size: 100,
                      color: data.color,
                    );
                  },
                ),
              ),
            )
                .animate()
                .scale(
                  begin: const Offset(0.5, 0.5),
                  end: const Offset(1.0, 1.0),
                  duration: 600.ms,
                  curve: Curves.elasticOut,
                )
                .fadeIn(duration: 400.ms)
          else
            // Icon with animated background
            Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    data.color.withOpacity(0.2),
                    data.color.withOpacity(0.05),
                  ],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: data.color.withOpacity(0.3),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Icon(
                data.icon,
                size: 100,
                color: data.color,
              ),
            )
                .animate()
                .scale(
                  begin: const Offset(0.8, 0.8),
                  end: const Offset(1.0, 1.0),
                  duration: 500.ms,
                  curve: Curves.easeOut,
                )
                .fadeIn(duration: 400.ms),
          const SizedBox(height: 48),
          // Title
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF424242),
              letterSpacing: 0.5,
              height: 1.2, // Prevent text clipping
            ),
            overflow: TextOverflow.visible,
            maxLines: 2,
          )
              .animate()
              .fadeIn(duration: 500.ms, delay: 200.ms)
              .slideY(begin: 0.2, end: 0, delay: 200.ms),
          const SizedBox(height: 24),
          // Description
          Text(
            data.description,
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(
              fontSize: 16,
              color: Colors.grey[700],
              height: 1.5,
            ),
            overflow: TextOverflow.visible,
            maxLines: 3,
          )
              .animate()
              .fadeIn(duration: 500.ms, delay: 400.ms)
              .slideY(begin: 0.2, end: 0, delay: 400.ms),
        ],
      ),
    );
  }

  Widget _buildPageIndicator(bool isActive) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      width: isActive ? 32 : 8,
      height: 8,
      decoration: BoxDecoration(
        color: isActive ? _pages[_currentPage].color : Colors.grey[300],
        borderRadius: BorderRadius.circular(4),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: _pages[_currentPage].color.withOpacity(0.5),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
    )
        .animate(target: isActive ? 1 : 0)
        .scale(begin: const Offset(0.8, 0.8), end: const Offset(1.0, 1.0));
  }
}

class WelcomePageData {
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  WelcomePageData({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });
}

