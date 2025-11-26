import 'package:mutemate/services/fluttermoji_item_unlock_service.dart';
import 'package:mutemate/services/reward_service.dart';
import 'package:mutemate/services/supabase_service.dart';

/// Manager for handling fluttermoji shop purchases and unlocks
class ShopManager {
  /// Get unlock key from category and index
  /// Format: "hair_0", "eyes_1", etc.
  static String _getUnlockKey(String category, int index) {
    final categoryKey = category.toLowerCase().replaceAll(' ', '_');
    return '${categoryKey}_$index';
  }

  /// Get category name for fluttermoji unlock service
  static String _getCategoryName(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('hair') || lower.contains('top')) return 'hair';
    if (lower.contains('outfit') || lower.contains('clothe')) return 'outfit';
    if (lower.contains('eye')) return 'eyes';
    if (lower.contains('eyebrow')) return 'eyebrows';
    if (lower.contains('mouth')) return 'mouth';
    if (lower.contains('skin')) return 'skin_tone';
    return lower;
  }

  /// Check if an item is unlocked for a user
  static Future<bool> isUnlocked(String category, int index, String userId) async {
    try {
      final unlockKey = _getUnlockKey(category, index);
      return await FluttermojiItemUnlockService.isItemUnlocked(userId, unlockKey);
    } catch (e) {
      print('Error checking unlock status: $e');
      return false;
    }
  }

  /// Get fixed price for an item based on category and index
  /// Pricing: 50 coins for first 5 items, 100 coins for next 5, 150 coins for rest
  static int getPrice(String category, int index) {
    if (index < 5) return 50;
    if (index < 10) return 100;
    return 150;
  }

  /// Purchase an item for a user
  /// Returns true if purchase successful, false otherwise
  static Future<bool> purchase(String category, int index, String userId) async {
    try {
      // Check if already unlocked
      final alreadyUnlocked = await isUnlocked(category, index, userId);
      if (alreadyUnlocked) {
        print('Item already unlocked');
        return true;
      }

      // Get price
      final price = getPrice(category, index);

      // Check if user has enough coins
      final rewards = await RewardService.getUserRewards(userId);
      if (rewards == null || rewards.totalPoints < price) {
        print('Insufficient coins. Need $price, have ${rewards?.totalPoints ?? 0}');
        return false;
      }

      // Spend coins
      // Note: sourceId is set to null because unlock_key is not a UUID
      final spendSuccess = await RewardService.spendPoints(
        userId: userId,
        points: price,
        source: 'fluttermoji_shop',
        sourceId: null, // unlock_key is a string, not UUID
        description: 'Purchased ${category} option $index (${_getUnlockKey(category, index)})',
      );

      if (!spendSuccess) {
        print('Failed to spend coins');
        return false;
      }

      // Unlock the item
      final unlockKey = _getUnlockKey(category, index);
      final categoryName = _getCategoryName(category);
      
      // item_id is nullable since we're tracking by unlock_key
      final itemId = null;

      final unlockSuccess = await FluttermojiItemUnlockService.unlockItem(
        userId: userId,
        itemId: itemId,
        unlockKey: unlockKey,
        category: categoryName,
      );

      if (!unlockSuccess) {
        print('❌ Failed to unlock item: $unlockKey');
        print('   Category: $categoryName');
        print('   User ID: $userId');
        // Refund coins if unlock failed
        await RewardService.awardPoints(
          userId: userId,
          points: price,
          source: 'refund',
          description: 'Refund for failed purchase',
        );
        return false;
      }

      print('✅ Successfully purchased and unlocked: $unlockKey');
      return true;
    } catch (e, stackTrace) {
      print('❌ Error purchasing item: $e');
      print('Stack trace: $stackTrace');
      return false;
    }
  }

  /// Get user's current coin balance
  static Future<int> getUserCoins(String userId) async {
    try {
      final rewards = await RewardService.getUserRewards(userId);
      return rewards?.totalPoints ?? 0;
    } catch (e) {
      print('Error getting user coins: $e');
      return 0;
    }
  }
}

