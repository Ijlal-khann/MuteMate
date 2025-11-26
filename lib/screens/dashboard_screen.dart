import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mutemate/screens/feature_games_screen.dart';
import 'package:mutemate/screens/feature_lecture_screen.dart';
import 'package:mutemate/screens/feature_translator_screen.dart';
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

class DashboardScreen extends StatefulWidget {
  static const String routeName = '/dashboard';
  final String role;
  const DashboardScreen({super.key, this.role = 'child'});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with WidgetsBindingObserver {
  // A GlobalKey is needed to control the Drawer from the AppBar
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String? _userName;
  int _pendingRewardsCount = 0;
  UserAvatarModel? _userAvatar;
  List<EquippedItemModel> _equippedItems = [];
  UserCharacterModel? _selectedCharacter; // Selected character avatar

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadUserName();
    _loadPendingRewardsCount();
    _loadAvatar();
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
      // Reload pending rewards count when app resumes
      _loadPendingRewardsCount();
      _loadAvatar();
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
    const Color colorOrange = Color(0xFFFF9800);    // Vibrant orange for Instructor
    const Color colorPurple = Color(0xFF9C27B0);    // Purple for Games
    const Color colorTeal = Color(0xFF00BCD4);      // Teal for Shop
    final List<Color> tileColors = <Color>[colorBlue, colorOrange, colorPurple, colorTeal];

    // Helper widget for the welcome section
    Widget welcome() {
      final isMobile = ResponsiveHelper.isMobile(context);
      return Padding(
        padding: ResponsiveHelper.responsivePadding(context),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    _userName != null ? 'Welcome, $_userName' : 'Welcome, Member',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: ResponsiveHelper.responsiveFontSize(
                        context,
                        mobile: 20,
                        tablet: 24,
                        desktop: 28,
                      ),
                      color: const Color(0xFF424242), // Darker text for better contrast
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.role == 'parent' ? 'Manage and track progress' : 'Ready to learn today?',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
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
              size: 100, // Increased from 64 to 100 for better visibility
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
    }) {
      final isMobile = ResponsiveHelper.isMobile(context);
      final iconSize = ResponsiveHelper.responsiveIconSize(
        context,
        mobile: 40,
        tablet: 48,
        desktop: 56,
      );
      final containerSize = ResponsiveHelper.responsiveIconSize(
        context,
        mobile: 64,
        tablet: 72,
        desktop: 80,
      );
      
      return Hero(
        tag: 'dashboard_tile_$title',
        child: AnimatedCard(
          isPlayful: widget.role == 'child',
          delayMs: index * 100,
          onTap: onTap,
          color: color,
          borderRadius: BorderRadius.circular(28),
          padding: ResponsiveHelper.responsivePadding(context),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 8),
              spreadRadius: 2,
            ),
          ],
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
            Container(
              height: containerSize,
              width: containerSize,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white,
                    color.withOpacity(0.1),
                  ],
                ),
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
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: ResponsiveHelper.responsiveFontSize(
                  context,
                  mobile: 15,
                  tablet: 17,
                  desktop: 19,
                ),
                color: Colors.black87,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        ),
      );
    }

    return Scaffold(
      key: _scaffoldKey, // Assign the key to the Scaffold
      backgroundColor: widget.role == 'child' 
          ? const Color(0xFFF8F9FA) // Brighter background for kids
          : const Color(0xFFF0F4F8), // Light grey background
      appBar: AppBar(
        backgroundColor: widget.role == 'child'
            ? const Color(0xFFFF6B6B) // Vibrant red for kids
            : const Color(0xFFFFD54F), // Yellow app bar
        elevation: 0,
        centerTitle: true,
        title: Text(
          'MuteMate',
          style: TextStyle(
            color: widget.role == 'child' ? Colors.white : const Color(0xFF424242),
            fontWeight: FontWeight.bold,
            fontSize: 22,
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
                gradient: widget.role == 'child'
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          const Color(0xFFFF6B6B),
                          const Color(0xFFFF9800),
                        ],
                      )
                    : null,
                color: widget.role == 'child' ? null : const Color(0xFFFFD54F),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.person, size: 30, color: Color(0xFFFFD54F)),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _userName ?? 'Member',
                    style: const TextStyle(
                      color: Color(0xFF424242),
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.shopping_bag),
              title: const Text('Shop'),
              onTap: () {
                Navigator.pop(context); // Close the drawer
                Navigator.pushNamed(context, ShopScreen.routeName)
                    .then((_) => _loadAvatar()); // Reload avatar when returning
              },
            ),
            ListTile(
              leading: const Icon(Icons.style),
              title: const Text('My Customizations'),
              onTap: () {
                Navigator.pop(context); // Close the drawer
                Navigator.pushNamed(context, '/my-customizations');
              },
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
                // TODO: Navigate to Settings Screen
                Navigator.pop(context); // Close the drawer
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
          // Decorative circles in the background (more vibrant for kids)
          if (widget.role == 'child') ...[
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
                const SizedBox(height: 8),
                const SizedBox(height: 8),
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
                        // Tile 1: 3D Lectures
                        tile(
                          icon: Icons.menu_book_rounded,
                          title: '3D Lectures',
                          color: tileColors[0],
                          index: 0,
                          onTap: () => Navigator.pushNamed(context, FeatureLectureScreen.routeName),
                        ),
                        // Tile 2: Instructor
                        tile(
                          icon: Icons.accessibility_new_rounded,
                          title: 'Instructor',
                          color: tileColors[1],
                          index: 1,
                          onTap: () => Navigator.pushNamed(context, FeatureTranslatorScreen.routeName),
                        ),
                        // Tile 3: Games
                        tile(
                          icon: Icons.videogame_asset_rounded,
                          title: 'Games',
                          color: tileColors[2],
                          index: 2,
                          onTap: () => Navigator.pushNamed(context, FeatureGamesScreen.routeName),
                        ),
                        // Tile 4: Shop
                        tile(
                          icon: Icons.store_rounded,
                          title: 'Shop',
                          color: tileColors[3],
                          index: 3,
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