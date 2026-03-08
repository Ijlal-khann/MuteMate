import 'package:mutemate/services/supabase_service.dart';

/// Service for managing Fluttermoji customization unlocks
class FluttermojiUnlockService {
  // Fluttermoji category types
  static const String unlockTypeHair = 'hair';
  static const String unlockTypeEyes = 'eyes';
  static const String unlockTypeMouth = 'mouth';
  static const String unlockTypeAccessories = 'accessories';
  static const String unlockTypeSkinTone = 'skin_tone';
  static const String unlockTypeFullAccess = 'full_access';

  /// Get all unlocked categories for a user
  static Future<List<String>> getUnlockedCategories(String userId) async {
    try {
      final response = await SupabaseService.client
          .from('user_fluttermoji_unlocks')
          .select('unlock_type')
          .eq('user_id', userId);

      if (response == null || response.isEmpty) {
        return [];
      }

      return (response as List)
          .map((item) => item['unlock_type'] as String)
          .toList();
    } catch (e) {
      print('Error getting unlocked categories: $e');
      return [];
    }
  }

  /// Check if a specific category is unlocked
  static Future<bool> isCategoryUnlocked(
      String userId, String unlockType) async {
    try {
      final response = await SupabaseService.client
          .from('user_fluttermoji_unlocks')
          .select('id')
          .eq('user_id', userId)
          .eq('unlock_type', unlockType)
          .maybeSingle();

      return response != null;
    } catch (e) {
      print('Error checking unlock status: $e');
      return false;
    }
  }

  /// Unlock a category for a user
  static Future<bool> unlockCategory({
    required String userId,
    required String unlockType,
    String? purchasedItemId,
  }) async {
    try {
      // Check if already unlocked
      final alreadyUnlocked = await isCategoryUnlocked(userId, unlockType);
      if (alreadyUnlocked) {
        print('Category $unlockType already unlocked for user');
        return true;
      }

      // Insert unlock
      await SupabaseService.client.from('user_fluttermoji_unlocks').insert({
        'user_id': userId,
        'unlock_type': unlockType,
        'purchased_item_id': purchasedItemId,
      });

      print('✅ Unlocked category: $unlockType for user: $userId');
      return true;
    } catch (e) {
      print('Error unlocking category: $e');
      return false;
    }
  }

  /// Grant first-time unlocks (1 option per category)
  static Future<bool> grantFirstTimeUnlocks(String userId) async {
    try {
      // Check if user already has unlocks
      final existingUnlocks = await getUnlockedCategories(userId);
      if (existingUnlocks.isNotEmpty) {
        print('User already has unlocks, skipping first-time grant');
        return true;
      }

      // Grant 1 option from each category for free
      final freeUnlocks = [
        unlockTypeHair,
        unlockTypeEyes,
        unlockTypeMouth,
        unlockTypeAccessories,
        unlockTypeSkinTone,
      ];

      for (final unlockType in freeUnlocks) {
        await unlockCategory(
          userId: userId,
          unlockType: unlockType,
          purchasedItemId: null, // Free unlock
        );
      }

      print('✅ Granted first-time unlocks to user: $userId');
      return true;
    } catch (e) {
      print('Error granting first-time unlocks: $e');
      return false;
    }
  }

  /// Unlock full access (all options in all categories)
  static Future<bool> unlockFullAccess({
    required String userId,
    String? purchasedItemId,
  }) async {
    try {
      // Unlock all categories
      final allUnlocks = [
        unlockTypeHair,
        unlockTypeEyes,
        unlockTypeMouth,
        unlockTypeAccessories,
        unlockTypeSkinTone,
        unlockTypeFullAccess,
      ];

      for (final unlockType in allUnlocks) {
        await unlockCategory(
          userId: userId,
          unlockType: unlockType,
          purchasedItemId: purchasedItemId,
        );
      }

      print('✅ Unlocked full access for user: $userId');
      return true;
    } catch (e) {
      print('Error unlocking full access: $e');
      return false;
    }
  }

  /// Get unlock count for a user (for display purposes)
  static Future<int> getUnlockCount(String userId) async {
    try {
      final unlocks = await getUnlockedCategories(userId);
      return unlocks.length;
    } catch (e) {
      print('Error getting unlock count: $e');
      return 0;
    }
  }
}














