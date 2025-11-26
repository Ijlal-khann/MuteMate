import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fluttermoji/fluttermoji.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mutemate/services/avatar_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/widgets/shop_ui.dart';
import 'package:mutemate/widgets/controller_based_fluttermoji_avatar.dart';
import 'package:mutemate/utils/responsive_helper.dart';

class AvatarCustomizerScreen extends StatefulWidget {
  static const String routeName = '/avatar-customizer';

  const AvatarCustomizerScreen({super.key});

  @override
  State<AvatarCustomizerScreen> createState() => _AvatarCustomizerScreenState();
}

class _AvatarCustomizerScreenState extends State<AvatarCustomizerScreen> {
  FluttermojiController? _fluttermojiController;
  bool _isSaving = false;
  bool _isLoading = true;
  final GlobalKey _shopUIKey = GlobalKey();
  int _avatarUpdateKey = 0;

  @override
  void initState() {
    super.initState();
    _fluttermojiController = FluttermojiController();
    _loadExistingAvatar();
  }

  void _refreshAvatar() {
    // Refresh the controller to pick up any SharedPreferences changes
    _fluttermojiController?.setFluttermoji();
    
    if (mounted) {
      setState(() {
        _avatarUpdateKey++; // Force FluttermojiCircleAvatar to rebuild
      });
    }
  }

  Future<void> _loadExistingAvatar() async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null) {
        setState(() => _isLoading = false);
        return;
      }

      // Load existing Fluttermoji data from database and sync to SharedPreferences
      try {
        final existingData = await AvatarService.getFluttermojiData(user.id);
        
        if (existingData != null && existingData.isNotEmpty && mounted) {
          // Save existing data to SharedPreferences so Fluttermoji can use it
          final prefs = await SharedPreferences.getInstance();
          final fluttermojiString = existingData['fluttermoji_string'];
          
          if (fluttermojiString != null && 
              fluttermojiString is String && 
              fluttermojiString.isNotEmpty) {
            await prefs.setString('fluttermoji', fluttermojiString);
          }
        }
      } catch (e) {
        print('Error loading existing Fluttermoji data: $e');
        // Continue without existing data - user can create new avatar
      }
    } catch (e) {
      print('Error loading existing avatar: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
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
      _fluttermojiController?.setFluttermoji();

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
      
      // Save to database
      final success = await AvatarService.saveFluttermojiData(
        userId: user.id,
        fluttermojiData: fluttermojiData,
      );
      
      print('📊 Save result: $success');
      
      if (!success) {
        print('❌ AvatarService.saveFluttermojiData returned false');
        print('   Check previous error messages for details');
      }

      if (success) {
        print('✅ Avatar saved successfully!');
        if (mounted) {
          // Refresh avatar preview
          _refreshAvatar();
          
          // Go back after saving
          Navigator.of(context).pop(true);

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Avatar saved successfully! 🎉'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        print('❌ Failed to save avatar');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to save avatar. Please check console for details.'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 5),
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
  void dispose() {
    _fluttermojiController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: Text(
          'Customize Your Avatar',
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
        actions: [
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
              tooltip: 'Save Avatar',
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Avatar preview (top)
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
                      _fluttermojiController != null
                          ? ControllerBasedFluttermojiAvatar(
                              key: ValueKey('customizer_avatar_$_avatarUpdateKey'),
                              controller: _fluttermojiController!,
                              radius: ResponsiveHelper.isMobile(context) ? 70 : 80,
                              backgroundColor: Colors.grey[200]!,
                            )
                          : const CircularProgressIndicator(),
                    ],
                  ),
                ),

                // Shop UI for customization (bottom)
                Expanded(
                  child: ShopUI(
                    key: _shopUIKey,
                    sharedController: _fluttermojiController,
                    onAvatarUpdated: _refreshAvatar,
                  ),
                ),
              ],
            ),
    );
  }
}

