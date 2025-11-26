import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fluttermoji/fluttermoji.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mutemate/widgets/shop_ui.dart';
import 'package:mutemate/widgets/controller_based_fluttermoji_avatar.dart';
import 'package:mutemate/widgets/avatar_management_sidebar.dart';
import 'package:mutemate/services/avatar_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/utils/responsive_helper.dart';

class ShopScreen extends StatefulWidget {
  static const String routeName = '/shop';
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  late FluttermojiController _fluttermojiController;
  int _avatarUpdateKey = 0;
  bool _isSaving = false;
  String? _selectedCharacterImagePath;
  bool _isFluttermojiSelected = true;
  int _currentTabIndex = 0; // Track current tab (0=Free, 1=Points, 2=Gems)

  @override
  void initState() {
    super.initState();
    _fluttermojiController = FluttermojiController();
    _fluttermojiController.setFluttermoji();
    _loadSelectedAvatar();
  }

  @override
  void dispose() {
    _fluttermojiController.dispose();
    super.dispose();
  }

  Future<void> _loadSelectedAvatar() async {
    final user = SupabaseService.currentUser;
    if (user == null) return;

    // Check for selected character
    final selectedCharacter = await AvatarService.getSelectedCharacter(user.id);
    if (selectedCharacter?.characterDetails != null) {
      if (mounted) {
        setState(() {
          _selectedCharacterImagePath = selectedCharacter!.characterDetails!.assetPath;
          _isFluttermojiSelected = false;
        });
      }
    } else {
      // Check for Fluttermoji
      final userAvatar = await AvatarService.getUserAvatar(user.id);
      if (userAvatar?.fluttermojiData != null) {
        if (mounted) {
          setState(() {
            _selectedCharacterImagePath = null;
            _isFluttermojiSelected = true;
          });
        }
      }
    }
  }

  void _refreshAvatar() {
    // Refresh the controller to pick up any SharedPreferences changes
    _fluttermojiController.setFluttermoji();
    _loadSelectedAvatar();
    
    if (mounted) {
      setState(() {
        _avatarUpdateKey++; // Force avatar widget to rebuild
      });
    }
  }

  Future<void> _saveAvatar() async {
    setState(() => _isSaving = true);

    try {
      final user = SupabaseService.currentUser;
      if (user == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please sign in to save your avatar'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Refresh controller to ensure it has latest data
      _fluttermojiController.setFluttermoji();

      // Get Fluttermoji data from SharedPreferences
      // Fluttermoji automatically saves to SharedPreferences when user customizes
      final prefs = await SharedPreferences.getInstance();
      String? fluttermojiString = prefs.getString('fluttermoji');
      
      print('📖 Fluttermoji string from SharedPreferences: ${fluttermojiString != null ? 'Found (${fluttermojiString.length} chars)' : 'null'}');
      
      if (fluttermojiString != null && fluttermojiString.length > 50) {
        print('   First 50 chars: ${fluttermojiString.substring(0, 50)}...');
      }
      
      // Prepare Fluttermoji data for saving
      Map<String, dynamic> fluttermojiData = {
        'fluttermoji_string': fluttermojiString ?? '',
        'customized': fluttermojiString != null && fluttermojiString.isNotEmpty,
        'saved_at': DateTime.now().toIso8601String(),
      };

      print('💾 Saving Fluttermoji data to database...');
      print('   - User ID: ${user.id}');
      print('   - Has Fluttermoji string: ${fluttermojiString != null && fluttermojiString.isNotEmpty}');
      print('   - String length: ${fluttermojiString?.length ?? 0}');
      
      // Save to Supabase database
      bool dbSaveSuccess = false;
      String? errorMessage;
      
      try {
        print('💾 Attempting to save to Supabase...');
        dbSaveSuccess = await AvatarService.saveFluttermojiData(
          userId: user.id,
          fluttermojiData: fluttermojiData,
        );
        
        print('📊 Supabase save result: $dbSaveSuccess');
        
        if (!dbSaveSuccess) {
          errorMessage = 'Failed to save to Supabase database. Check console for details.';
        }
      } catch (e, stackTrace) {
        print('❌ Exception during Supabase save: $e');
        print('Stack trace: $stackTrace');
        dbSaveSuccess = false;
        errorMessage = 'Error saving to Supabase: ${e.toString()}';
      }

      // Check if data exists in SharedPreferences (Fluttermoji auto-saves here)
      // Reuse prefs variable declared earlier
      final hasSharedPrefsData = fluttermojiString != null && fluttermojiString.isNotEmpty;
      
      if (dbSaveSuccess) {
        // Successfully saved to Supabase
        print('✅ Avatar saved successfully to Supabase!');
        if (mounted) {
          // Refresh avatar preview
          _refreshAvatar();
          
          // Update state to show Fluttermoji is selected
          setState(() {
            _isFluttermojiSelected = true;
            _selectedCharacterImagePath = null;
          });
          
          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Avatar saved and updated on dashboard! 🎉'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } else if (hasSharedPrefsData) {
        // Saved to SharedPreferences but not Supabase
        print('⚠️ Avatar saved locally but Supabase save failed');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage ?? 'Avatar saved locally but Supabase sync failed. Please try again.'),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 4),
              action: SnackBarAction(
                label: 'Retry',
                textColor: Colors.white,
                onPressed: () => _saveAvatar(), // Retry save
              ),
            ),
          );
        }
      } else {
        // Complete failure
        print('❌ Failed to save avatar (neither Supabase nor SharedPreferences)');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage ?? 'Failed to save avatar. Please try again.'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    } catch (e) {
      print('Error saving avatar: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to save avatar. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      drawer: AvatarManagementSidebar(
        onAvatarChanged: _refreshAvatar,
      ),
      appBar: AppBar(
        title: Text(
          'MuteMate Shop',
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.green.shade400,
        foregroundColor: Colors.white,
        leading: Builder(
          builder: (context) {
            // If we can go back, show back button, otherwise show person icon
            if (Navigator.of(context).canPop()) {
              return IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
                tooltip: 'Back',
              );
            } else {
              return IconButton(
                icon: const Icon(Icons.person),
                onPressed: () => Scaffold.of(context).openDrawer(),
                tooltip: 'My Avatars',
              );
            }
          },
        ),
        actions: [
          // Person icon in actions when back button is shown
          Builder(
            builder: (context) {
              if (Navigator.of(context).canPop()) {
                return IconButton(
                  icon: const Icon(Icons.person),
                  onPressed: () => Scaffold.of(context).openDrawer(),
                  tooltip: 'My Avatars',
                );
              }
              return const SizedBox.shrink();
            },
          ),
          // Only show save button when Fluttermoji is being customized
          if (_isFluttermojiSelected) ...[
            if (_isSaving)
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              )
            else
              IconButton(
                icon: const Icon(Icons.check),
                onPressed: _saveAvatar,
                tooltip: 'Save Avatar to Dashboard',
              ),
          ],
        ],
      ),
      body: Column(
        children: [
          // Avatar preview (top) - Only show in Free tab
          if (_currentTabIndex == 0)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Text(
                    'Your Avatar',
                    style: GoogleFonts.nunito(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[800],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Always show Fluttermoji in Free tab preview
                  ControllerBasedFluttermojiAvatar(
                    key: ValueKey('shop_avatar_$_avatarUpdateKey'),
                    controller: _fluttermojiController,
                    radius: ResponsiveHelper.isMobile(context) ? 70 : 80,
                    backgroundColor: Colors.grey[200]!,
                  ),
                ],
              ),
            ),
          // Shop UI (bottom)
          Expanded(
            child: ShopUI(
              sharedController: _fluttermojiController,
              onAvatarUpdated: _refreshAvatar,
              onTabChanged: (index) {
                setState(() {
                  _currentTabIndex = index;
                });
              },
            ),
          ),
        ],
      ),
    );
  }
}
