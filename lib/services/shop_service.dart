import 'package:mutemate/models/avatar_models.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/services/reward_service.dart';
import 'package:mutemate/services/fluttermoji_unlock_service.dart';
import 'package:mutemate/services/fluttermoji_item_unlock_service.dart';

/// Service for managing shop items, inventory, and equipped items
class ShopService {
  // ============ SHOP ITEMS ============

  /// Get all shop items
  static Future<List<ShopItemModel>> getAllShopItems() async {
    try {
      final response = await SupabaseService.client
          .from('avatar_items')
          .select('*, category_details:item_categories(*)')
          .eq('is_active', true)
          .order('display_order');

      return (response as List)
          .map((json) => ShopItemModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error getting shop items: $e');
      return [];
    }
  }

  /// Get shop items by category
  static Future<List<ShopItemModel>> getShopItemsByCategory(
      String categoryId) async {
    try {
      final response = await SupabaseService.client
          .from('avatar_items')
          .select('*, category_details:item_categories(*)')
          .eq('category_id', categoryId)
          .eq('is_active', true)
          .order('display_order');

      return (response as List)
          .map((json) => ShopItemModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error getting shop items by category: $e');
      return [];
    }
  }

  /// Get shop items with user ownership and equipped status
  static Future<List<ShopItemModel>> getShopItemsForUser(String userId,
      {String? categoryId}) async {
    try {
      // Get all items (or filtered by category)
      List<ShopItemModel> items;
      if (categoryId != null && categoryId != 'all') {
        items = await getShopItemsByCategory(categoryId);
      } else {
        items = await getAllShopItems();
      }

      // Get user's inventory
      final inventory = await getUserInventory(userId);
      final ownedItemIds = inventory.map((inv) => inv.itemId).toSet();

      // Get user's equipped items
      final equipped = await getUserEquippedItems(userId);
      final equippedItemIds = equipped.map((eq) => eq.itemId).toSet();

      // Get unlocked Fluttermoji items
      final unlockedItems = await FluttermojiItemUnlockService.getUnlockedItems(userId);
      final unlockedKeys = unlockedItems.toSet();

      // Update items with ownership, equipped status, and unlock status
      for (var item in items) {
        item.isOwned = item.isFree || ownedItemIds.contains(item.id);
        item.isEquipped = equippedItemIds.contains(item.id);
        
        // Check if Fluttermoji item is unlocked
        if (_isFluttermojiCustomizationItem(item)) {
          final unlockKey = item.itemIcon;
          item.isLocked = !item.isFree && !unlockedKeys.contains(unlockKey) && !item.isOwned;
        } else {
          item.isLocked = false;
        }
      }

      return items;
    } catch (e) {
      print('Error getting shop items for user: $e');
      return [];
    }
  }

  // ============ CATEGORIES ============

  /// Get all item categories
  static Future<List<ItemCategoryModel>> getCategories() async {
    try {
      final response = await SupabaseService.client
          .from('item_categories')
          .select()
          .order('display_order');

      return (response as List)
          .map((json) =>
              ItemCategoryModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error getting categories: $e');
      return [];
    }
  }

  // ============ USER INVENTORY ============

  /// Get user's inventory (all owned items)
  static Future<List<UserInventoryModel>> getUserInventory(
      String userId) async {
    try {
      final response = await SupabaseService.client
          .from('user_inventory')
          .select()
          .eq('user_id', userId)
          .order('purchased_at', ascending: false);

      return (response as List)
          .map((json) =>
              UserInventoryModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error getting user inventory: $e');
      return [];
    }
  }

  /// Check if user owns an item
  static Future<bool> userOwnsItem(String userId, String itemId) async {
    try {
      // Check if item is free
      final itemData = await SupabaseService.client
          .from('avatar_items')
          .select('is_free')
          .eq('id', itemId)
          .single();

      if (itemData['is_free'] == true) {
        return true; // Free items are always "owned"
      }

      // Check inventory
      final inventory = await SupabaseService.client
          .from('user_inventory')
          .select('id')
          .eq('user_id', userId)
          .eq('item_id', itemId)
          .maybeSingle();

      return inventory != null;
    } catch (e) {
      print('Error checking item ownership: $e');
      return false;
    }
  }

  /// Purchase an item
  static Future<bool> purchaseItem({
    required String userId,
    required String itemId,
  }) async {
    try {
      // Get item details
      final itemData = await SupabaseService.client
          .from('avatar_items')
          .select()
          .eq('id', itemId)
          .single();

      final item = ShopItemModel.fromJson(itemData as Map<String, dynamic>);

      // Check if already owned
      final alreadyOwned = await userOwnsItem(userId, itemId);
      if (alreadyOwned) {
        print('Item already owned');
        return true;
      }

      // Check if free
      if (item.isFree) {
        // Add to inventory even if free
        await SupabaseService.client.from('user_inventory').insert({
          'user_id': userId,
          'item_id': itemId,
          'purchase_price_coins': 0,
          'purchase_price_gems': 0,
        });
        print('✅ Free item added to inventory');
        return true;
      }

      // Determine payment method (prefer coins over gems)
      int paidCoins = 0;
      int paidGems = 0;

      if (item.priceCoins > 0) {
        // Pay with coins
        final success = await RewardService.spendPoints(
          userId: userId,
          points: item.priceCoins,
          source: 'shop_purchase',
          description: 'Purchased item: ${item.name}',
        );

        if (!success) {
          print('Not enough coins to purchase item');
          return false;
        }
        paidCoins = item.priceCoins;
      } else if (item.priceGems > 0) {
        // Pay with gems
        final success = await RewardService.spendGems(
          userId: userId,
          gems: item.priceGems,
          source: 'shop_purchase',
          description: 'Purchased item: ${item.name}',
        );

        if (!success) {
          print('Not enough gems to purchase item');
          return false;
        }
        paidGems = item.priceGems;
      }

      // Check if this is a Fluttermoji customization item (Hair, Eyes, Mouth, Skin, Accessories)
      final isFluttermojiItem = _isFluttermojiCustomizationItem(item);
      
      if (isFluttermojiItem) {
        // Grant individual item unlock AND add to inventory
        final unlockKey = _getUnlockKeyFromItem(item);
        final category = item.slotType; // Use slot_type as category
        
        await FluttermojiItemUnlockService.unlockItem(
          userId: userId,
          itemId: itemId,
          unlockKey: unlockKey,
          category: category,
        );
      }
      
      // Always add to inventory (for both Fluttermoji items and regular items)
      await SupabaseService.client.from('user_inventory').insert({
        'user_id': userId,
        'item_id': itemId,
        'purchase_price_coins': paidCoins,
        'purchase_price_gems': paidGems,
      });

      print('✅ Item purchased successfully: ${item.name}');
      return true;
    } catch (e) {
      print('Error purchasing item: $e');
      return false;
    }
  }

  // ============ EQUIPPED ITEMS ============

  /// Get user's currently equipped items
  static Future<List<EquippedItemModel>> getUserEquippedItems(
      String userId) async {
    try {
      final response = await SupabaseService.client
          .from('user_equipped_items')
          .select('*, item_details:avatar_items(*)')
          .eq('user_id', userId);

      return (response as List)
          .map((json) =>
              EquippedItemModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      // Table might not exist, return empty list gracefully
      if (e.toString().contains('user_equipped_items') || 
          e.toString().contains('PGRST205')) {
        print('Note: user_equipped_items table not found, returning empty list');
        return [];
      }
      print('Error getting equipped items: $e');
      return [];
    }
  }

  /// Get equipped item for a specific slot
  static Future<EquippedItemModel?> getEquippedItemForSlot(
      String userId, String slotType) async {
    try {
      final response = await SupabaseService.client
          .from('user_equipped_items')
          .select('*, item_details:avatar_items(*)')
          .eq('user_id', userId)
          .eq('slot_type', slotType)
          .maybeSingle();

      if (response == null) return null;

      return EquippedItemModel.fromJson(response as Map<String, dynamic>);
    } catch (e) {
      // Table might not exist, return null gracefully
      if (e.toString().contains('user_equipped_items') || 
          e.toString().contains('PGRST205')) {
        return null;
      }
      print('Error getting equipped item for slot: $e');
      return null;
    }
  }

  /// Equip an item
  static Future<bool> equipItem({
    required String userId,
    required String itemId,
  }) async {
    try {
      // Get item details to know slot type
      final itemData = await SupabaseService.client
          .from('avatar_items')
          .select()
          .eq('id', itemId)
          .single();

      final item = ShopItemModel.fromJson(itemData as Map<String, dynamic>);

      // Check if user owns the item
      final owned = await userOwnsItem(userId, itemId);
      if (!owned) {
        print('User does not own this item');
        return false;
      }

      // Check if there's already an item in this slot
      final existingEquipped =
          await getEquippedItemForSlot(userId, item.slotType);

      if (existingEquipped != null) {
        // Unequip existing item in this slot
        await SupabaseService.client
            .from('user_equipped_items')
            .delete()
            .eq('user_id', userId)
            .eq('slot_type', item.slotType);
      }

      // Equip new item
      try {
        await SupabaseService.client.from('user_equipped_items').insert({
          'user_id': userId,
          'item_id': itemId,
          'slot_type': item.slotType,
        });
        print('✅ Item equipped: ${item.name}');
        return true;
      } catch (insertError) {
        // Table might not exist
        if (insertError.toString().contains('user_equipped_items') || 
            insertError.toString().contains('PGRST205')) {
          print('Note: user_equipped_items table not found, skipping equip');
          return false;
        }
        rethrow;
      }
    } catch (e) {
      print('Error equipping item: $e');
      return false;
    }
  }

  /// Unequip an item from a slot
  static Future<bool> unequipItem({
    required String userId,
    required String slotType,
  }) async {
    try {
      await SupabaseService.client
          .from('user_equipped_items')
          .delete()
          .eq('user_id', userId)
          .eq('slot_type', slotType);

      print('✅ Item unequipped from slot: $slotType');
      return true;
    } catch (e) {
      // Table might not exist, return false gracefully
      if (e.toString().contains('user_equipped_items') || 
          e.toString().contains('PGRST205')) {
        print('Note: user_equipped_items table not found, skipping unequip');
        return false;
      }
      print('Error unequipping item: $e');
      return false;
    }
  }

  // ============ FLUTTERMOJI ITEM UNLOCK HELPERS ============

  /// Check if an item is a Fluttermoji customization item
  static bool _isFluttermojiCustomizationItem(ShopItemModel item) {
    // Check if item is in Fluttermoji categories (Hair, Eyes, Mouth, Skin Tone, Accessories)
    final category = item.categoryDetails?.name.toLowerCase() ?? '';
    final slotType = item.slotType.toLowerCase();
    
    return category.contains('hair') || 
           category.contains('eye') || 
           category.contains('mouth') ||
           category.contains('skin') ||
           category.contains('accessory') ||
           slotType == 'hair' ||
           slotType == 'eyes' ||
           slotType == 'mouth' ||
           slotType == 'skin_tone' ||
           slotType == 'accessory';
  }

  /// Get unlock key from item (for individual item tracking)
  static String _getUnlockKeyFromItem(ShopItemModel item) {
    // Use item_icon as unlock_key (e.g., 'hair_curly', 'eyes_big', 'mouth_happy')
    return item.itemIcon;
  }

  /// Get unlock type from item
  static String? _getUnlockTypeFromItem(ShopItemModel item) {
    // Map item icons to unlock types
    if (item.itemIcon == 'unlock_hair') {
      return FluttermojiUnlockService.unlockTypeHair;
    } else if (item.itemIcon == 'unlock_eyes') {
      return FluttermojiUnlockService.unlockTypeEyes;
    } else if (item.itemIcon == 'unlock_mouth') {
      return FluttermojiUnlockService.unlockTypeMouth;
    } else if (item.itemIcon == 'unlock_accessories') {
      return FluttermojiUnlockService.unlockTypeAccessories;
    } else if (item.itemIcon == 'unlock_all') {
      return FluttermojiUnlockService.unlockTypeFullAccess;
    }
    return null;
  }

  /// Grant Fluttermoji unlock after purchase
  static Future<void> _grantFluttermojiUnlock({
    required String userId,
    required ShopItemModel item,
    required String itemId,
  }) async {
    try {
      final unlockType = _getUnlockTypeFromItem(item);
      
      if (unlockType == null) {
        print('Unknown unlock type for item: ${item.name}');
        return;
      }

      if (unlockType == FluttermojiUnlockService.unlockTypeFullAccess) {
        // Grant full access
        await FluttermojiUnlockService.unlockFullAccess(
          userId: userId,
          purchasedItemId: itemId,
        );
      } else {
        // Grant specific category unlock
        await FluttermojiUnlockService.unlockCategory(
          userId: userId,
          unlockType: unlockType,
          purchasedItemId: itemId,
        );
      }

      print('✅ Fluttermoji unlock granted: $unlockType');
    } catch (e) {
      print('Error granting Fluttermoji unlock: $e');
    }
  }

  /// Check if user has purchased a Fluttermoji unlock
  static Future<bool> hasFluttermojiUnlock(String userId, String unlockType) async {
    return await FluttermojiUnlockService.isCategoryUnlocked(userId, unlockType);
  }
}

