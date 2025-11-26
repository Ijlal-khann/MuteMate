import 'package:mutemate/services/supabase_service.dart';

/// Service for managing individual Fluttermoji customization item unlocks
class FluttermojiItemUnlockService {
  /// Get all unlocked items for a user
  static Future<List<String>> getUnlockedItems(String userId) async {
    try {
      final response = await SupabaseService.client
          .from('user_fluttermoji_item_unlocks')
          .select('unlock_key')
          .eq('user_id', userId);

      if (response == null || response.isEmpty) {
        return [];
      }

      return (response as List)
          .map((item) => item['unlock_key'] as String)
          .toList();
    } catch (e) {
      print('Error getting unlocked items: $e');
      return [];
    }
  }

  /// Get unlocked items by category
  static Future<List<String>> getUnlockedItemsByCategory(
      String userId, String category) async {
    try {
      final response = await SupabaseService.client
          .from('user_fluttermoji_item_unlocks')
          .select('unlock_key')
          .eq('user_id', userId)
          .eq('category', category);

      if (response == null || response.isEmpty) {
        return [];
      }

      return (response as List)
          .map((item) => item['unlock_key'] as String)
          .toList();
    } catch (e) {
      print('Error getting unlocked items by category: $e');
      return [];
    }
  }

  /// Check if a specific item is unlocked
  static Future<bool> isItemUnlocked(String userId, String unlockKey) async {
    try {
      final response = await SupabaseService.client
          .from('user_fluttermoji_item_unlocks')
          .select('id')
          .eq('user_id', userId)
          .eq('unlock_key', unlockKey)
          .maybeSingle();

      return response != null;
    } catch (e) {
      print('Error checking unlock status: $e');
      return false;
    }
  }

  /// Unlock an item for a user
  static Future<bool> unlockItem({
    required String userId,
    String? itemId,
    required String unlockKey,
    required String category,
  }) async {
    try {
      // Check if already unlocked
      final alreadyUnlocked = await isItemUnlocked(userId, unlockKey);
      if (alreadyUnlocked) {
        print('Item $unlockKey already unlocked for user');
        return true;
      }

      // Insert unlock (item_id is nullable for fluttermoji direct unlocks)
      final insertData = <String, dynamic>{
        'user_id': userId,
        'unlock_key': unlockKey,
        'category': category,
      };
      
      // Only add item_id if it's not null
      if (itemId != null) {
        insertData['item_id'] = itemId;
      }

      await SupabaseService.client
          .from('user_fluttermoji_item_unlocks')
          .insert(insertData);

      print('✅ Unlocked item: $unlockKey for user: $userId');
      return true;
    } catch (e, stackTrace) {
      print('❌ Error unlocking item: $e');
      print('   Unlock key: $unlockKey');
      print('   Category: $category');
      print('   User ID: $userId');
      print('   Item ID: $itemId');
      print('Stack trace: $stackTrace');
      return false;
    }
  }

  /// Grant first-time free items (1 per category)
  /// Grants the first free item from each category
  static Future<bool> grantFirstTimeFreeItems(String userId) async {
    try {
      // Check if user already has unlocks
      final existingUnlocks = await getUnlockedItems(userId);
      if (existingUnlocks.isNotEmpty) {
        print('User already has unlocks, skipping first-time grant');
        return true;
      }

      // Define categories we want to grant free items for
      final categories = ['hair', 'eyes', 'mouth', 'skin_tone', 'accessory'];
      
      // Get first item (by display_order) from each category, regardless of price
      // This ensures we grant exactly 1 item per category
      for (final category in categories) {
        try {
          // Get first item in category (ordered by display_order)
          final firstItemResponse = await SupabaseService.client
              .from('avatar_items')
              .select('id, item_icon, slot_type')
              .eq('slot_type', category)
              .eq('is_active', true)
              .order('display_order')
              .limit(1)
              .maybeSingle();

          if (firstItemResponse != null) {
            final itemId = firstItemResponse['id'] as String;
            final unlockKey = firstItemResponse['item_icon'] as String;

            await unlockItem(
              userId: userId,
              itemId: itemId,
              unlockKey: unlockKey,
              category: category,
            );
            
            print('✅ Granted first-time free item: $unlockKey ($category)');
          }
        } catch (e) {
          print('Error granting free item for category $category: $e');
        }
      }

      print('✅ First-time free items granted');
      return true;
    } catch (e) {
      print('Error granting first-time free items: $e');
      return false;
    }
  }

  /// Get unlock count for display
  static Future<int> getUnlockCount(String userId) async {
    try {
      final unlocks = await getUnlockedItems(userId);
      return unlocks.length;
    } catch (e) {
      print('Error getting unlock count: $e');
      return 0;
    }
  }

  /// Get unlock count by category
  static Future<Map<String, int>> getUnlockCountByCategory(String userId) async {
    try {
      final response = await SupabaseService.client
          .from('user_fluttermoji_item_unlocks')
          .select('category')
          .eq('user_id', userId);

      if (response == null || response.isEmpty) {
        return {};
      }

      final Map<String, int> counts = {};
      for (var item in response) {
        final category = item['category'] as String;
        counts[category] = (counts[category] ?? 0) + 1;
      }

      return counts;
    } catch (e) {
      print('Error getting unlock count by category: $e');
      return {};
    }
  }
}

