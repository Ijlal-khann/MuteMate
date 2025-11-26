import 'package:fluttermoji/fluttermoji.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

/// Service to generate Fluttermoji previews for shop items
class FluttermojiPreviewService {
  /// Generate Fluttermoji string with specific option applied
  static Future<String> generatePreviewString({
    required String category,
    required String unlockKey,
    String? baseFluttermojiString,
  }) async {
    try {
      // Get base string
      String baseString = baseFluttermojiString ?? '';
      if (baseString.isEmpty) {
        final prefs = await SharedPreferences.getInstance();
        baseString = prefs.getString('fluttermoji') ?? '';
      }
      
      // If no base string, create default
      if (baseString.isEmpty) {
        // Create a default fluttermoji string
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
        baseString = jsonEncode(defaultData);
      }
      
      // Apply the specific option to the base string
      // Note: Fluttermoji format parsing needed here
      // For now, return base string
      return baseString;
    } catch (e) {
      print('Error generating preview string: $e');
      return '';
    }
  }

  /// Get preview controller with specific option
  static Future<FluttermojiController?> getPreviewController({
    required String category,
    required String unlockKey,
  }) async {
    try {
      final controller = FluttermojiController();
      final previewString = await generatePreviewString(
        category: category,
        unlockKey: unlockKey,
      );
      
      // FluttermojiController reads from SharedPreferences automatically
      // No need to set anything
      return controller;
    } catch (e) {
      print('Error creating preview controller: $e');
      return null;
    }
  }
}

