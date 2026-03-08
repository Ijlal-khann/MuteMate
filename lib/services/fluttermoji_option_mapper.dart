import 'package:shared_preferences/shared_preferences.dart';

/// Maps shop items to Fluttermoji customization options
/// Fluttermoji uses numeric indices for each customization type
class FluttermojiOptionMapper {
  // Fluttermoji stores options as indices in the customization string
  // Format: "hairIndex_eyeIndex_mouthIndex_skinIndex_accessoryIndex"
  
  /// Get Fluttermoji customization string with specific option
  static Future<String> getFluttermojiStringWithOption({
    required String category, // 'hair', 'eyes', 'mouth', 'skin_tone', 'accessory'
    required int optionIndex,
    String? baseFluttermojiString,
  }) async {
    // Get base Fluttermoji string or create default
    String baseString = baseFluttermojiString ?? '';
    if (baseString.isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      baseString = prefs.getString('fluttermoji') ?? '';
    }
    
    // Parse and update the specific option
    // Fluttermoji format: indices separated by underscores or stored in JSON
    // This is a simplified approach - actual implementation may need to parse Fluttermoji's format
    
    return baseString; // Placeholder - will be enhanced
  }

  /// Get unlock key from Fluttermoji option index
  static String getUnlockKeyFromIndex(String category, int optionIndex) {
    // Map Fluttermoji indices to our unlock keys
    switch (category.toLowerCase()) {
      case 'hair':
        return 'hair_option_$optionIndex';
      case 'eyes':
      case 'eye':
        return 'eyes_option_$optionIndex';
      case 'mouth':
        return 'mouth_option_$optionIndex';
      case 'skin_tone':
      case 'skin':
        return 'skin_option_$optionIndex';
      case 'accessory':
      case 'accessories':
        return 'accessory_option_$optionIndex';
      default:
        return '${category}_option_$optionIndex';
    }
  }

  /// Map shop item icon to Fluttermoji option index
  /// This mapping should match actual Fluttermoji option indices
  static int? getFluttermojiIndexFromUnlockKey(String unlockKey) {
    // Extract index from unlock key like 'hair_curly' -> need to map to Fluttermoji index
    // For now, return null - this will be enhanced with actual Fluttermoji mappings
    final parts = unlockKey.split('_');
    if (parts.length >= 2) {
      // Try to extract numeric index if present
      final lastPart = parts.last;
      final index = int.tryParse(lastPart);
      if (index != null) return index;
    }
    
    // Map common unlock keys to indices (simplified - needs actual Fluttermoji mapping)
    final lowerKey = unlockKey.toLowerCase();
    if (lowerKey.contains('short')) return 0;
    if (lowerKey.contains('curly')) return 1;
    if (lowerKey.contains('long')) return 2;
    if (lowerKey.contains('round')) return 0;
    if (lowerKey.contains('big')) return 1;
    if (lowerKey.contains('happy')) return 0;
    
    return null;
  }

  /// Check if a Fluttermoji option index is unlocked
  static Future<bool> isFluttermojiOptionUnlocked(
    String userId,
    String category,
    int optionIndex,
  ) async {
    final unlockKey = getUnlockKeyFromIndex(category, optionIndex);
    
    // Import the unlock service
    // This is a placeholder - actual implementation will check database
    return false; // Placeholder
  }
}














