import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/models/avatar_models.dart';
import 'package:mutemate/services/avatar_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/widgets/controller_based_fluttermoji_avatar.dart';
import 'package:fluttermoji/fluttermoji.dart';

/// Sidebar widget for managing and switching between avatars
class AvatarManagementSidebar extends StatefulWidget {
  final VoidCallback? onAvatarChanged;

  const AvatarManagementSidebar({
    super.key,
    this.onAvatarChanged,
  });

  @override
  State<AvatarManagementSidebar> createState() => _AvatarManagementSidebarState();
}

class _AvatarManagementSidebarState extends State<AvatarManagementSidebar> {
  List<UserCharacterModel> _userCharacters = [];
  bool _hasFluttermoji = false;
  bool _isLoading = true;
  String? _selectedCharacterId;
  FluttermojiController? _fluttermojiController;

  @override
  void initState() {
    super.initState();
    _loadAvatars();
  }

  Future<void> _loadAvatars() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final user = SupabaseService.currentUser;
      if (user == null) {
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // Load user characters
      final characters = await AvatarService.getUserCharacters(user.id);
      
      // Check for Fluttermoji avatar
      final userAvatar = await AvatarService.getUserAvatar(user.id);
      final hasFluttermoji = userAvatar?.fluttermojiData != null;

      // Get selected character
      final selectedCharacter = await AvatarService.getSelectedCharacter(user.id);

      setState(() {
        _userCharacters = characters;
        _hasFluttermoji = hasFluttermoji;
        _selectedCharacterId = selectedCharacter?.characterId;
        _isLoading = false;
      });

      // Always initialize Fluttermoji controller (for free avatar option)
      _fluttermojiController = FluttermojiController();
      _fluttermojiController?.setFluttermoji();
    } catch (e) {
      print('Error loading avatars: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _selectCharacter(UserCharacterModel userCharacter) async {
    final user = SupabaseService.currentUser;
    if (user == null) return;

    final success = await AvatarService.selectCharacter(
      userId: user.id,
      characterId: userCharacter.characterId,
    );

    if (mounted) {
      if (success) {
        setState(() {
          _selectedCharacterId = userCharacter.characterId;
        });
        widget.onAvatarChanged?.call();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${userCharacter.characterDetails?.name ?? 'Character'} selected!',
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _selectFluttermoji() async {
    final user = SupabaseService.currentUser;
    if (user == null) return;

    // Deselect all characters to return to free avatar
    final success = await AvatarService.deselectAllCharacters(user.id);

    if (success) {
      setState(() {
        _selectedCharacterId = null;
      });

      widget.onAvatarChanged?.call();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Free Avatar selected!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Column(
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 48, 16, 16),
            color: Colors.green.shade400,
            child: Column(
              children: [
                Text(
                  'My Avatars',
                  style: GoogleFonts.nunito(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Switch between your avatars',
                  style: GoogleFonts.nunito(
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          // Content
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Free Avatar Option (always show - this is the default free avatar)
                      _AvatarOption(
                        title: 'Free Avatar',
                        subtitle: 'Customizable avatar',
                        isSelected: _selectedCharacterId == null,
                        onTap: _selectFluttermoji,
                        child: _fluttermojiController != null
                            ? ControllerBasedFluttermojiAvatar(
                                controller: _fluttermojiController!,
                                radius: 40,
                                backgroundColor: Colors.grey[200]!,
                              )
                            : const Icon(Icons.face, size: 40),
                      ),
                      const Divider(height: 32),
                      // Character Avatars
                      if (_userCharacters.isEmpty)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32.0),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.person_outline,
                                  size: 64,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No character avatars yet',
                                  style: GoogleFonts.nunito(
                                    fontSize: 18,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Purchase characters from the shop',
                                  style: GoogleFonts.nunito(
                                    fontSize: 14,
                                    color: Colors.grey[500],
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        ..._userCharacters.map((userChar) {
                          final character = userChar.characterDetails;
                          if (character == null) return const SizedBox.shrink();

                          return _AvatarOption(
                            title: character.name,
                            subtitle: 'Character Avatar',
                            isSelected: userChar.isSelected,
                            onTap: () => _selectCharacter(userChar),
                            child: ClipOval(
                              child: Image.asset(
                                character.assetPath,
                                width: 80,
                                height: 80,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    width: 80,
                                    height: 80,
                                    color: Colors.grey[300],
                                    child: Icon(
                                      Icons.image_not_supported,
                                      color: Colors.grey[600],
                                    ),
                                  );
                                },
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _fluttermojiController?.dispose();
    super.dispose();
  }
}

class _AvatarOption extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;
  final Widget child;

  const _AvatarOption({
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.green.shade50 : Colors.transparent,
          border: Border.all(
            color: isSelected ? Colors.green : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            // Avatar Preview
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? Colors.green : Colors.grey[300]!,
                  width: 2,
                ),
              ),
              child: child,
            ),
            const SizedBox(width: 16),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.nunito(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  if (isSelected) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Selected',
                        style: GoogleFonts.nunito(
                          fontSize: 10,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // Selection Indicator
            if (isSelected)
              const Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 24,
              ),
          ],
        ),
      ),
    );
  }
}

