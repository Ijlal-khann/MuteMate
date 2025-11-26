import 'package:flutter/material.dart';
import 'package:fluttermoji/fluttermoji.dart';
import 'package:mutemate/models/avatar_models.dart';

/// Widget that renders a Fluttermoji avatar
/// Uses FluttermojiCircleAvatar for profile displays
/// Note: FluttermojiCircleAvatar reads from SharedPreferences via FluttermojiController
class AvatarRenderer extends StatelessWidget {
  final String avatarIcon; // Legacy - kept for compatibility
  final int skinTone; // Legacy - kept for compatibility
  final List<EquippedItemModel> equippedItems; // Legacy - kept for compatibility
  final double size;
  final bool showBorder;
  final Map<String, dynamic>? fluttermojiData; // Fluttermoji customization data (for future use)

  const AvatarRenderer({
    super.key,
    required this.avatarIcon,
    this.skinTone = 1,
    this.equippedItems = const [],
    this.size = 200,
    this.showBorder = false,
    this.fluttermojiData,
  });

  @override
  Widget build(BuildContext context) {
    // FluttermojiCircleAvatar automatically reads from FluttermojiController's SharedPreferences
    // The controller should be initialized with saved data before this widget is used
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(showBorder ? 12 : 0),
        border: showBorder
            ? Border.all(color: Colors.blue.shade300, width: 3)
            : null,
      ),
      child: FluttermojiCircleAvatar(
        radius: size / 2,
        backgroundColor: Colors.grey[100]!,
      ),
    );
  }
}

/// Circular avatar widget for profile displays
class ProfileAvatar extends StatelessWidget {
  final String avatarIcon; // Legacy
  final int skinTone; // Legacy
  final List<EquippedItemModel> equippedItems; // Legacy
  final double size;
  final VoidCallback? onTap;
  final bool showBadge;
  final int badgeCount;
  final Map<String, dynamic>? fluttermojiData;
  final String? characterImagePath; // Path to character avatar image

  const ProfileAvatar({
    super.key,
    required this.avatarIcon,
    this.skinTone = 1,
    this.equippedItems = const [],
    this.size = 80,
    this.onTap,
    this.showBadge = false,
    this.badgeCount = 0,
    this.fluttermojiData,
    this.characterImagePath, // Character avatar image path
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          // Circular avatar
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipOval(
              child: characterImagePath != null
                  ? Image.asset(
                      characterImagePath!,
                      width: size,
                      height: size,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        // Fallback to Fluttermoji if character image fails to load
                        return FluttermojiCircleAvatar(
                          radius: size / 2,
                          backgroundColor: Colors.grey[100]!,
                        );
                      },
                    )
                  : FluttermojiCircleAvatar(
                      radius: size / 2,
                      backgroundColor: Colors.grey[100]!,
                    ),
            ),
          ),
          
          // Badge overlay
          if (showBadge && badgeCount > 0)
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                constraints: const BoxConstraints(
                  minWidth: 20,
                  minHeight: 20,
                ),
                child: Center(
                  child: Text(
                    badgeCount > 9 ? '9+' : '$badgeCount',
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
    );
  }
}
