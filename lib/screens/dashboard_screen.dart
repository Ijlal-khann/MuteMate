import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mutemate/screens/feature_games_screen.dart';
import 'package:mutemate/screens/feature_lecture_screen.dart';
import 'package:mutemate/screens/feature_translator_screen.dart';
import 'package:mutemate/screens/sign_practice_screen.dart';
import 'package:mutemate/screens/login_screen.dart'; // Import LoginScreen for logout
import 'package:mutemate/screens/shop_screen.dart';
import 'package:mutemate/screens/rewards_dashboard_screen.dart';
import 'package:mutemate/screens/avatar_selection_screen.dart';
import 'package:mutemate/services/app_preferences.dart';
import 'package:mutemate/services/reward_service.dart';
import 'package:mutemate/services/avatar_service.dart';
import 'package:mutemate/services/shop_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/models/avatar_models.dart';
import 'package:mutemate/widgets/pending_rewards_list.dart';
import 'package:mutemate/widgets/avatar_renderer.dart';
import 'package:mutemate/widgets/animated_card.dart';
import 'package:mutemate/utils/responsive_helper.dart';
import 'package:mutemate/services/foxie_feedback_service.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

// Custom painter for the winding path
class WindingPathPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    path.moveTo(size.width * 0.5, size.height + 50);
    path.quadraticBezierTo(
      size.width * -0.1, size.height * 0.75,
      size.width * 0.5, size.height * 0.5,
    );
    path.quadraticBezierTo(
      size.width * 1.1, size.height * 0.25,
      size.width * 0.5, -50,
    );

    // 1. Draw the main path shadow
    final shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 115
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawPath(path, shadowPaint);

    // 2. Draw the main path (Sand/Dirt texture)
    final mainPaint = Paint()
      ..color = const Color(0xFFF3E5AB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 100
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, mainPaint);

    // 3. Draw "Stepping Stones" along the path
    final stonePaint = Paint()
      ..color = const Color(0xFFE6D281).withOpacity(0.6)
      ..style = PaintingStyle.fill;

    final pathMetrics = path.computeMetrics();
    for (var metric in pathMetrics) {
      for (double i = 0; i < metric.length; i += 60) {
        final pos = metric.getTangentForOffset(i)!.position;
        // Alternate stones left and right slightly
        final offset = (i / 60) % 2 == 0 ? 15.0 : -15.0;
        canvas.drawCircle(
          Offset(pos.dx + offset, pos.dy), 
          12 + (i % 8), // Randomized stone size
          stonePaint
        );
      }
    }
    
    // 4. Draw a dashed center line
    final dashPaint = Paint()
      ..color = Colors.white.withOpacity(0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    
    for (var metric in pathMetrics) {
      double distance = 0;
      const double dashWidth = 15;
      const double dashSpace = 15;
      while (distance < metric.length) {
        canvas.drawPath(
          metric.extractPath(distance, distance + dashWidth),
          dashPaint,
        );
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class FloatingIslandButton extends StatefulWidget {
  final String imagePath;
  final String title;
  final VoidCallback onTap;
  final int index;

  const FloatingIslandButton({
    super.key,
    required this.imagePath,
    required this.title,
    required this.onTap,
    required this.index,
  });

  @override
  State<FloatingIslandButton> createState() => _FloatingIslandButtonState();
}

class _FloatingIslandButtonState extends State<FloatingIslandButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _isPressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Island image with ground shadow
            Stack(
              alignment: Alignment.bottomCenter,
              clipBehavior: Clip.none,
              children: [
                // Ground shadow
                Positioned(
                  bottom: -5,
                  child: Container(
                    width: 100,
                    height: 15,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(50),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                ),
                // The Island — Responsive sizing based on screen width
                Image.asset(
                  widget.imagePath,
                  width: MediaQuery.of(context).size.width * 0.45, // Occupy 45% of width
                  height: MediaQuery.of(context).size.width * 0.4,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => 
                    const Icon(Icons.image_not_supported, size: 80),
                ),
              ],
            ),
            const SizedBox(height: 5),
            // Wood-grain button
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFD7A86E), Color(0xFF8D6E63)],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF5D4037), width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Text(
                widget.title,
                style: GoogleFonts.fredoka(
                  fontWeight: FontWeight.w700,
                  fontSize: 18, // Increased font size
                  color: Colors.white,
                  shadows: [
                    Shadow(color: Colors.black.withOpacity(0.3), blurRadius: 1, offset: const Offset(0, 1)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ).animate(onPlay: (c) => c.repeat(reverse: true))
     .moveY(begin: -6, end: 6, duration: Duration(milliseconds: 2200 + (widget.index * 400)), curve: Curves.easeInOutSine);
  }
}

enum TileShape {
  squircle,  // For 3D Lectures
  triangle,  // For Instructor
  circle,    // For Games
  beveled,   // For Shop
}

class DashboardScreen extends StatefulWidget {
  static const String routeName = '/dashboard';
  final String role;
  const DashboardScreen({super.key, this.role = 'child'});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with WidgetsBindingObserver {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String? _userName;
  int _pendingRewardsCount = 0;
  int _totalGems = 0;
  int _totalPoints = 0;
  UserAvatarModel? _userAvatar;
  List<EquippedItemModel> _equippedItems = [];
  UserCharacterModel? _selectedCharacter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadUserName();
    _loadPendingRewardsCount();
    _loadAvatar();
    _loadRewardTotals();
  }

  Future<void> _loadRewardTotals() async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null) return;
      final rewards = await RewardService.getUserRewards(user.id);
      if (mounted && rewards != null) {
        setState(() {
          _totalGems = rewards.totalGems;
          _totalPoints = rewards.totalPoints;
        });
      }
    } catch (e) {
      debugPrint('Error loading reward totals: $e');
    }
  }


  Future<void> _loadAvatar() async {
    try {
      final user = SupabaseService.currentUser;
      if (user != null) {
        // Load avatar from database
        final avatar = await AvatarService.getUserAvatar(user.id);
        final equipped = await ShopService.getUserEquippedItems(user.id);
        
        // Check for selected character avatar
        final selectedCharacter = await AvatarService.getSelectedCharacter(user.id);
        
        // Also check SharedPreferences for fluttermoji data (in case it was updated)
        // Fluttermoji automatically saves to SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        final fluttermojiString = prefs.getString('fluttermoji');
        
        // If we have fluttermoji data in SharedPreferences but not in database, sync it
        // Only sync if no character is selected (character takes priority)
        if (selectedCharacter == null && fluttermojiString != null && fluttermojiString.isNotEmpty) {
          if (avatar == null || avatar.fluttermojiData == null || 
              (avatar.fluttermojiData?['fluttermoji_string'] as String?) != fluttermojiString) {
            // Save to database to keep in sync
            await AvatarService.saveFluttermojiData(
              userId: user.id,
              fluttermojiData: {
                'fluttermoji_string': fluttermojiString,
                'customized': true,
                'saved_at': DateTime.now().toIso8601String(),
              },
            );
            // Reload avatar after saving
            final updatedAvatar = await AvatarService.getUserAvatar(user.id);
            if (mounted) {
              setState(() {
                _userAvatar = updatedAvatar;
                _equippedItems = equipped;
                _selectedCharacter = null; // No character selected
              });
            }
            return;
          }
        }
        
        if (mounted) {
          setState(() {
            _userAvatar = avatar;
            _equippedItems = equipped;
            _selectedCharacter = selectedCharacter;
          });
        }
      }
    } catch (e) {
      print('Error loading avatar: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadPendingRewardsCount();
      _loadAvatar();
      _loadRewardTotals();
    }
  }

  Future<void> _loadUserName() async {
    final name = await AppPreferences.getUserName();
    if (mounted) {
      setState(() {
        _userName = name;
      });
    }
  }

  Future<void> _loadPendingRewardsCount() async {
    try {
      final user = SupabaseService.currentUser;
      if (user != null) {
        final count = await RewardService.getPendingRewardsCount(user.id);
        if (mounted) {
          setState(() {
            _pendingRewardsCount = count;
          });
        }
      }
    } catch (e) {
      print('Error loading pending rewards count: $e');
    }
  }

  Future<void> _showPendingRewards() async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null) return;

      // Reload count first to ensure it's up to date
      await _loadPendingRewardsCount();

      final rewards = await RewardService.getPendingRewards(user.id);
      
      if (rewards.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('All rewards have been claimed! 🎉'),
              backgroundColor: Colors.green,
            ),
          );
        }
        return;
      }

      if (mounted) {
        PendingRewardsList.show(
          context,
          rewards: rewards,
          onRewardClaimed: () {
            _loadPendingRewardsCount();
          },
        );
      }
    } catch (e) {
      print('Error showing pending rewards: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    // Define vibrant colors for each option (kid-friendly)
    const Color colorBlue = Color(0xFF42A5F5);      // Bright blue for 3D Lectures
    const Color colorYellow = Color(0xFFFFEB3B);    // Bright vibrant yellow for Instructor
    const Color colorRed = Color(0xFFFF6B6B);       // Red for Games
    const Color colorGreen = Color(0xFF4CAF50);     // Green for Shop
    final List<Color> tileColors = <Color>[colorBlue, colorYellow, colorRed, colorGreen];

    // Helper widget for the welcome section
    Widget welcome() {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    _userName != null ? 'Welcome, $_userName' : 'Welcome, Joseph',
                    style: GoogleFonts.fredoka(
                      fontWeight: FontWeight.w800,
                      fontSize: 28,
                      color: const Color(0xFF4E342E), // Warm deep brown
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.role == 'parent' ? 'Manage and track progress' : 'Ready to learn today?',
                    style: GoogleFonts.quicksand(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: const Color(0xFF6D4C41), // Darker brown for contrast
                    ),
                  ),
                ],
              ),
            ),
            // Optimized ProfileAvatar (Fixed internally in avatar_renderer.dart)
            ProfileAvatar(
              avatarIcon: _userAvatar?.avatarDetails?.avatarIcon ?? 'avatar_hero',
              skinTone: _userAvatar?.skinTone ?? 1,
              equippedItems: _equippedItems,
              fluttermojiData: _userAvatar?.fluttermojiData,
              characterImagePath: _selectedCharacter?.characterDetails?.assetPath,
              size: 90, // Large enough for visibility, perfectly centered internally
              onTap: () => Navigator.pushNamed(context, ShopScreen.routeName).then((_) => _loadAvatar()),
            ),
          ],
        ),
      );
    }


    return Scaffold(
      key: _scaffoldKey, // Assign the key to the Scaffold
      backgroundColor: widget.role == 'child' 
          ? Colors.transparent // Transparent to show background image
          : const Color(0xFFF0F4F8), // Light grey background
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        flexibleSpace: widget.role == 'child'
            ? Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Color(0xFF002147), // Oxford Blue
                      Color(0xFF003d82), // Lighter Oxford Blue
                    ],
                  ),
                ),
              )
            : Container(
                color: const Color(0xFFFFD54F), // Yellow for non-child
              ),
        title: Text(
          'MuteMate',
          style: GoogleFonts.fredoka(
            color: widget.role == 'child' ? Colors.white : const Color(0xFF424242),
            fontWeight: FontWeight.bold,
            fontSize: 24,
            letterSpacing: 1.2,
          ),
        ).animate().fadeIn(duration: 400.ms).slideX(begin: -0.2, end: 0),
        leading: IconButton(
          icon: Icon(
            Icons.menu_rounded,
            color: widget.role == 'child' ? Colors.white : const Color(0xFF424242),
            size: 28,
          ),
          onPressed: () {
            // Open the drawer
            _scaffoldKey.currentState?.openDrawer();
          },
        ),
        actions: [
          // Gems & Points HUD (child only)
          if (widget.role == 'child')
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Container(
                margin: const EdgeInsets.only(right: 4),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.diamond_rounded, color: Colors.cyanAccent, size: 16),
                    const SizedBox(width: 3),
                    Text(
                      '$_totalGems',
                      style: GoogleFonts.nunito(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
                    const SizedBox(width: 3),
                    Text(
                      '$_totalPoints',
                      style: GoogleFonts.nunito(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          // Notification Bell Icon
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  icon: Icon(
                    Icons.notifications_outlined,
                    color: widget.role == 'child' ? Colors.white : const Color(0xFF424242),
                    size: 28,
                  ),
                  onPressed: _showPendingRewards,
                ),
                if (_pendingRewardsCount > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFFFD54F), width: 2),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 20,
                        minHeight: 20,
                      ),
                      child: Center(
                        child: Text(
                          _pendingRewardsCount > 9 ? '9+' : '$_pendingRewardsCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            DrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFF002147), // Oxford Blue
                    const Color(0xFF003d82), // Lighter Oxford Blue
                  ],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Child's actual avatar
                  ProfileAvatar(
                    avatarIcon: _userAvatar?.avatarDetails?.avatarIcon ?? 'avatar_hero',
                    skinTone: _userAvatar?.skinTone ?? 1,
                    equippedItems: _equippedItems,
                    fluttermojiData: _userAvatar?.fluttermojiData,
                    characterImagePath: _selectedCharacter?.characterDetails?.assetPath,
                    size: 60,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _userName ?? 'Member',
                    style: GoogleFonts.nunito(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.workspace_premium),
              title: const Text('My Rewards'),
              onTap: () {
                Navigator.pop(context); // Close the drawer
                Navigator.pushNamed(context, RewardsDashboardScreen.routeName);
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Settings'),
              onTap: () {
                Navigator.pop(context); // Close the drawer
                Navigator.pushNamed(context, '/settings');
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout_rounded),
              title: const Text('Log Out'),
              onTap: () {
                // Navigate to Login Screen and remove all previous routes
                Navigator.of(context).pushNamedAndRemoveUntil(
                  LoginScreen.routeName,
                      (Route<dynamic> route) => false,
                );
              },
            ),
          ],
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: widget.role == 'child'
                ? [const Color(0xFFFFFDD0), const Color(0xFFF5FFFA)] // Light Cream to Soft Mint
                : [const Color(0xFFF0F4F8), const Color(0xFFD9E2EC)],
          ),
        ),
        child: Stack(
          children: <Widget>[
            // 1. Winding Path Background
            if (widget.role == 'child')
              Positioned.fill(
                child: CustomPaint(
                  painter: WindingPathPainter(),
                ),
              ),
            
            // 2. Floating Decorations (Bubbles/Stars/Leaves)
            if (widget.role == 'child') ...[
              Positioned(
                top: 120, left: 30,
                child: Icon(Icons.blur_on, color: Colors.blue.withOpacity(0.15), size: 35).animate(onPlay: (c) => c.repeat(reverse: true)).moveY(begin: 0, end: -20, duration: 3.seconds),
              ),
              Positioned(
                top: 220, right: 30,
                child: Icon(Icons.star_rounded, color: Colors.amber.withOpacity(0.25), size: 24).animate(onPlay: (c) => c.repeat(reverse: true)).moveY(begin: 0, end: 15, duration: 4.seconds),
              ),
              Positioned(
                bottom: 250, left: 60,
                child: Icon(Icons.bubble_chart, color: Colors.pink.withOpacity(0.15), size: 40).animate(onPlay: (c) => c.repeat(reverse: true)).moveY(begin: 0, end: -25, duration: 5.seconds),
              ),
              Positioned(
                top: 350, left: 15,
                child: Icon(Icons.eco_rounded, color: Colors.green.withOpacity(0.2), size: 28).animate(onPlay: (c) => c.repeat(reverse: true)).moveY(begin: -10, end: 10, duration: 3500.ms),
              ),
              Positioned(
                bottom: 180, right: 25,
                child: Icon(Icons.auto_awesome, color: Colors.amber.withOpacity(0.3), size: 22).animate(onPlay: (c) => c.repeat(reverse: true)).moveY(begin: 0, end: -15, duration: 4500.ms).scale(begin: const Offset(0.8, 0.8), end: const Offset(1.2, 1.2)),
              ),
              Positioned(
                top: 450, right: 10,
                child: Icon(Icons.cloud_rounded, color: Colors.white.withOpacity(0.5), size: 60).animate(onPlay: (c) => c.repeat(reverse: true)).moveX(begin: 0, end: 30, duration: 10.seconds),
              ),
              Positioned(
                bottom: 50, left: 20,
                child: Icon(Icons.cloud_rounded, color: Colors.white.withOpacity(0.4), size: 80).animate(onPlay: (c) => c.repeat(reverse: true)).moveX(begin: 0, end: -40, duration: 12.seconds),
              ),
            ],

            // 3. Main Content
            SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    welcome(),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: widget.role == 'child'
                      ? Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                FloatingIslandButton(
                                  imagePath: 'assets/dashboard/lectures_island.png',
                                  title: 'Study Time',
                                  index: 0,
                                  onTap: () => Navigator.pushNamed(context, FeatureLectureScreen.routeName),
                                ),
                                FloatingIslandButton(
                                  imagePath: 'assets/dashboard/instructor_island.png',
                                  title: 'Magic Signs',
                                  index: 1,
                                  onTap: () => Navigator.pushNamed(context, SignPracticeScreen.routeName),
                                ),
                              ],
                            ),
                            const SizedBox(height: 30),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                FloatingIslandButton(
                                  imagePath: 'assets/dashboard/games_volcano.png',
                                  title: 'Fun Games',
                                  index: 2,
                                  onTap: () => Navigator.pushNamed(context, FeatureGamesScreen.routeName),
                                ),
                                FloatingIslandButton(
                                  imagePath: 'assets/dashboard/shop_cart.png',
                                  title: 'Gift Shop',
                                  index: 3,
                                  onTap: () {
                                    FoxieFeedbackService().peekShop();
                                    Navigator.pushNamed(context, ShopScreen.routeName);
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 60), 
                          ],
                        )
                      : GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 16,
                          children: [
                             // Admin tiles would go here
                          ],
                        ),
                    ),
                  ],
                ),
              ),
            ),

            // 4. Footer Mascots removed as requested/Foxie is now in the menu
          ],
        ),
      ),
    );
  }
}