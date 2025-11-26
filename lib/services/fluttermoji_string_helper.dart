import 'package:shared_preferences/shared_preferences.dart';
import 'package:fluttermoji/fluttermoji.dart';
import 'dart:convert';

/// Helper service for manipulating Fluttermoji strings
class FluttermojiStringHelper {
  /// Get current fluttermoji string from SharedPreferences
  static Future<String> getCurrentString() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('fluttermoji') ?? '';
  }

  /// Update a specific option in the fluttermoji string
  /// Returns the updated string
  static Future<String> updateOption({
    required String category,
    required int index,
    String? baseString,
  }) async {
    try {
      // Get base string if not provided
      String currentString = baseString ?? await getCurrentString();
      
      // If no string exists, create a default one
      if (currentString.isEmpty) {
        // Create a default fluttermoji string with all options set to 0
        final Map<String, dynamic> defaultData = {
          'topType': 0,
          'clotheType': 0,
          'eyeType': 0,
          'eyebrowType': 0,
          'mouthType': 0,
          'skinColor': 0,
          'facialHairType': 0,
          'facialHairColor': 0,
          'accessoriesType': 0,
          'accessoriesColor': 0,
          'clotheColor': 0,
          'hairColor': 0,
        };
        currentString = jsonEncode(defaultData);
      }

      // Fluttermoji string is typically a JSON object
      // Format: {"topType": 0, "eyeType": 1, "mouthType": 2, "skinColor": 3, ...}
      try {
        final Map<String, dynamic> fluttermojiData = jsonDecode(currentString);
        
        // Map category to fluttermoji key
        String? optionKey = _getFluttermojiKey(category);
        if (optionKey != null) {
          final oldValue = fluttermojiData[optionKey];
          fluttermojiData[optionKey] = index;
          print('🔄 Updated $optionKey from $oldValue to $index');
          final updatedJson = jsonEncode(fluttermojiData);
          print('📦 Updated JSON: $updatedJson');
          return updatedJson;
        } else {
          print('⚠️ No fluttermoji key found for category: $category');
        }
      } catch (e) {
        // If not JSON, might be a different format
        // Try to parse as delimited string or create new JSON
        print('❌ Fluttermoji string is not JSON, creating new format: $e');
        print('   Current string: ${currentString.substring(0, currentString.length > 100 ? 100 : currentString.length)}');
      }

      // Create new JSON structure with the updated option
      final Map<String, dynamic> newData = {
        'topType': 0,
        'clotheType': 0,
        'eyeType': 0,
        'eyebrowType': 0,
        'mouthType': 0,
        'skinColor': 0,
        'facialHairType': 0,
        'facialHairColor': 0,
        'accessoriesType': 0,
        'accessoriesColor': 0,
        'clotheColor': 0,
        'hairColor': 0,
      };

      // Update the specific option
      String? optionKey = _getFluttermojiKey(category);
      if (optionKey != null) {
        newData[optionKey] = index;
      }

      return jsonEncode(newData);
    } catch (e) {
      print('Error updating fluttermoji option: $e');
      // Return a default string with the option set
      final Map<String, dynamic> defaultData = {
        'topType': category == 'hair' ? index : 0,
        'clotheType': category == 'outfit' ? index : 0,
        'eyeType': category == 'eyes' ? index : 0,
        'eyebrowType': category == 'eyebrows' ? index : 0,
        'mouthType': category == 'mouth' ? index : 0,
        'skinColor': category == 'skin' ? index : 0,
        'facialHairType': 0,
        'facialHairColor': 0,
        'accessoriesType': 0,
        'accessoriesColor': 0,
        'clotheColor': 0,
        'hairColor': 0,
      };
      return jsonEncode(defaultData);
    }
  }

  /// Get fluttermoji key from category
  static String? _getFluttermojiKey(String category) {
    switch (category.toLowerCase()) {
      case 'hair':
        return 'topType';
      case 'outfit':
        return 'clotheType';
      case 'eyes':
        return 'eyeType';
      case 'eyebrows':
        return 'eyebrowType';
      case 'mouth':
        return 'mouthType';
      case 'skin':
        return 'skinColor';
      default:
        return null;
    }
  }

  /// Save fluttermoji string to SharedPreferences
  static Future<void> saveString(String fluttermojiString) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fluttermoji', fluttermojiString);
  }

  /// Create a preview string with only the specific option set
  /// This is used for showing item previews in the shop
  static Future<String> createPreviewString({
    required String category,
    required int index,
  }) async {
    // Create a minimal string with just this option set
    final Map<String, dynamic> previewData = {
      'topType': category == 'hair' ? index : 0,
      'clotheType': category == 'outfit' ? index : 0,
      'eyeType': category == 'eyes' ? index : 0,
      'eyebrowType': category == 'eyebrows' ? index : 0,
      'mouthType': category == 'mouth' ? index : 0,
      'skinColor': category == 'skin' ? index : 0,
      'facialHairType': 0,
      'facialHairColor': 0,
      'accessoriesType': 0,
      'accessoriesColor': 0,
      'clotheColor': 0,
      'hairColor': 0,
    };
    return jsonEncode(previewData);
  }
}

