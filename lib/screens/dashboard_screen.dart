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
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

// Custom clipper for triangle shape
class TriangleClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    final width = size.width;
    final height = size.height;
    
    // Create upward pointing triangle
    path.moveTo(width * 0.5, 0); // Top center
    path.lineTo(width, height); // Bottom right
    path.lineTo(0, height); // Bottom left
    path.close();
    
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

// Custom clipper for beveled shape
class BeveledClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    final width = size.width;
    final height = size.height;
    final bevel = width * 0.15;
    
    path.moveTo(bevel, 0);
    path.lineTo(width - bevel, 0);
    path.lineTo(width, bevel);
    path.lineTo(width, height - bevel);
    path.lineTo(width - bevel, height);
    path.lineTo(bevel, height);
    path.lineTo(0, height - bevel);
    path.lineTo(0, bevel);
    path.close();
    
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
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
      final isMobile = ResponsiveHelper.isMobile(context);
      return Padding(
        padding: EdgeInsets.only(
          top: 40, // Push down to show background panda
          left: ResponsiveHelper.responsivePadding(context).left,
          right: ResponsiveHelper.responsivePadding(context).right,
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    _userName != null ? 'Welcome, $_userName' : 'Welcome, Member',
                    style: GoogleFonts.fredoka(
                      fontWeight: FontWeight.w800,
                      fontSize: ResponsiveHelper.responsiveFontSize(
                        context,
                        mobile: 26,
                        tablet: 30,
                        desktop: 34,
                      ),
                      color: const Color(0xFF2C1810), // Darker brown for better contrast with background
                      shadows: [
                        Shadow(
                          color: Colors.white.withOpacity(0.8),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.role == 'parent' ? 'Manage and track progress' : 'Ready to learn today?',
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: const Color(0xFF5D4E37), // Brown color
                      shadows: [
                        Shadow(
                          color: Colors.white.withOpacity(0.8),
                          blurRadius: 6,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Show character avatar if selected, otherwise show Fluttermoji
            ProfileAvatar(
              avatarIcon: _userAvatar?.avatarDetails?.avatarIcon ?? 'avatar_hero',
              skinTone: _userAvatar?.skinTone ?? 1,
              equippedItems: _equippedItems,
              fluttermojiData: _userAvatar?.fluttermojiData,
              characterImagePath: _selectedCharacter?.characterDetails?.assetPath,
              size: 120, // Increased for better visibility
              onTap: () => Navigator.pushNamed(context, ShopScreen.routeName).then((_) => _loadAvatar()),
            ),
          ],
        ),
      );
    }

    // Helper widget for the grid tiles with vibrant colors and animations
    Widget tile({
      required IconData icon,
      required String title,
      required VoidCallback onTap,
      required Color color,
      required int index,
      required TileShape shape,
    }) {
      final isMobile = ResponsiveHelper.isMobile(context);
      final iconSize = ResponsiveHelper.responsiveIconSize(
        context,
        mobile: 56,
        tablet: 64,
        desktop: 72,
      );
      final containerSize = ResponsiveHelper.responsiveIconSize(
        context,
        mobile: 80,
        tablet: 88,
        desktop: 96,
      );
      
      Widget tileContent = Container(
        color: color,
        child: Padding(
          padding: EdgeInsets.only(
            top: shape == TileShape.triangle ? 20.0 : 0.0, // Push content down for triangle
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                height: containerSize,
                width: containerSize,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(icon, size: iconSize, color: color),
              ),
              SizedBox(height: ResponsiveHelper.responsiveSpacing(context, mobile: 12, tablet: 14, desktop: 16)),
              Text(
                title,
                textAlign: TextAlign.center,
                style: GoogleFonts.fredoka(
                  fontWeight: FontWeight.w600,
                  fontSize: ResponsiveHelper.responsiveFontSize(
                    context,
                    mobile: 16,
                    tablet: 18,
                    desktop: 20,
                  ),
                  color: Colors.black87,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      );

      // Apply shape-specific styling
      Widget shapedTile;
      switch (shape) {
        case TileShape.squircle:
          // Smooth rounded rectangle
          shapedTile = ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: tileContent,
          );
          break;
        case TileShape.triangle:
          // Triangle shape
          shapedTile = ClipPath(
            clipper: TriangleClipper(),
            child: tileContent,
          );
          break;
        case TileShape.circle:
          // Perfect circle
          shapedTile = ClipOval(
            child: tileContent,
          );
          break;
        case TileShape.beveled:
          // Beveled corners
          shapedTile = ClipPath(
            clipper: BeveledClipper(),
            child: tileContent,
          );
          break;
      }
      
      return Hero(
        tag: 'dashboard_tile_$title',
        child: GestureDetector(
          onTap: onTap,
          child: shapedTile.animate().fadeIn(duration: 400.ms, delay: (index * 100).ms)
            .scale(begin: const Offset(0.8, 0.8), duration: 400.ms),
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
      body: Stack(
        children: <Widget>[
          // Background image for child dashboard
          if (widget.role == 'child')
            Positioned.fill(
              child: Image.asset(
                'assets/app_dashboard_child.png',
                fit: BoxFit.cover,
              ),
            ),
          // Decorative circles in the background (more vibrant for kids)
          if (widget.role == 'child' && false) ...[
            Positioned(
              top: -70,
              right: -50,
              child: Container(
                height: 180,
                width: 180,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFFFF6B6B).withOpacity(0.2),
                      const Color(0xFFFF6B6B).withOpacity(0.0),
                    ],
                  ),
                  shape: BoxShape.circle,
                ),
              ),
            ).animate().fadeIn(duration: 800.ms).scale(begin: const Offset(0.8, 0.8)),
            Positioned(
              bottom: -90,
              left: -70,
              child: Container(
                height: 220,
                width: 220,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF42A5F5).withOpacity(0.2),
                      const Color(0xFF42A5F5).withOpacity(0.0),
                    ],
                  ),
                  shape: BoxShape.circle,
                ),
              ),
            ).animate().fadeIn(duration: 800.ms, delay: 200.ms).scale(begin: const Offset(0.8, 0.8)),
            Positioned(
              bottom: -40,
              right: -30,
              child: Container(
                height: 140,
                width: 140,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFFFF9800).withOpacity(0.2),
                      const Color(0xFFFF9800).withOpacity(0.0),
                    ],
                  ),
                  shape: BoxShape.circle,
                ),
              ),
            ).animate().fadeIn(duration: 800.ms, delay: 400.ms).scale(begin: const Offset(0.8, 0.8)),
          ] else ...[
            Positioned(
              top: -70,
              right: -50,
              child: Container(
                height: 180,
                width: 180,
                decoration: BoxDecoration(color: colors.secondary.withOpacity(0.35), shape: BoxShape.circle),
              ),
            ),
            Positioned(
              bottom: -90,
              left: -70,
              child: Container(
                height: 220,
                width: 220,
                decoration: BoxDecoration(color: colors.primary.withOpacity(0.25), shape: BoxShape.circle),
              ),
            ),
            Positioned(
              bottom: -40,
              right: -30,
              child: Container(
                height: 140,
                width: 140,
                decoration: BoxDecoration(color: const Color(0xFF64B5F6).withOpacity(0.28), shape: BoxShape.circle),
              ),
            ),
          ],
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                welcome(),
                const SizedBox(height: 16),
                Expanded(
                  child: Padding(
                    padding: ResponsiveHelper.responsivePadding(context),
                    child: GridView.count(
                      crossAxisCount: ResponsiveHelper.responsiveGridCount(
                        context,
                        mobile: 2,
                        tablet: 3,
                        desktop: 4,
                      ),
                      mainAxisSpacing: ResponsiveHelper.responsiveSpacing(
                        context,
                        mobile: 12,
                        tablet: 16,
                        desktop: 20,
                      ),
                      crossAxisSpacing: ResponsiveHelper.responsiveSpacing(
                        context,
                        mobile: 12,
                        tablet: 16,
                        desktop: 20,
                      ),
                      childAspectRatio: 1,
                      children: <Widget>[
                        // Tile 1: 3D Lectures (Squircle shape)
                        tile(
                          icon: Icons.menu_book_rounded,
                          title: '3D Lectures',
                          color: tileColors[0],
                          index: 0,
                          shape: TileShape.squircle,
                          onTap: () => Navigator.pushNamed(context, FeatureLectureScreen.routeName),
                        ),
                        // Tile 2: Instructor (Triangle shape)
                        tile(
                          icon: Icons.accessibility_new_rounded,
                          title: 'Instructor',
                          color: tileColors[1],
                          index: 1,
                          shape: TileShape.triangle,
                          onTap: () => Navigator.pushNamed(context, SignPracticeScreen.routeName),
                        ),
                        // Tile 3: Games (Circle shape)
                        tile(
                          icon: Icons.videogame_asset_rounded,
                          title: 'Games',
                          color: tileColors[2],
                          index: 2,
                          shape: TileShape.circle,
                          onTap: () => Navigator.pushNamed(context, FeatureGamesScreen.routeName),
                        ),
                        // Tile 4: Shop (Beveled shape)
                        tile(
                          icon: Icons.store_rounded,
                          title: 'Shop',
                          color: tileColors[3],
                          index: 3,
                          shape: TileShape.beveled,
                          onTap: () => Navigator.pushNamed(context, ShopScreen.routeName)
                              .then((_) => _loadAvatar()), // Reload avatar when returning
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}