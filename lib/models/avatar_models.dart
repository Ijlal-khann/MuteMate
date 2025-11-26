// ============================================
// AVATAR SYSTEM DATA MODELS
// ============================================

/// Base Avatar Character (8 options)
class AvatarModel {
  final String id;
  final String name;
  final String? description;
  final int priceCoins;
  final int priceGems;
  final bool isFree;
  final String avatarIcon; // Icon reference name
  final int displayOrder;
  final bool isActive;

  AvatarModel({
    required this.id,
    required this.name,
    this.description,
    required this.priceCoins,
    required this.priceGems,
    required this.isFree,
    required this.avatarIcon,
    this.displayOrder = 0,
    this.isActive = true,
  });

  factory AvatarModel.fromJson(Map<String, dynamic> json) {
    return AvatarModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      priceCoins: json['price_coins'] as int? ?? 0,
      priceGems: json['price_gems'] as int? ?? 0,
      isFree: json['is_free'] as bool? ?? false,
      avatarIcon: json['avatar_icon'] as String,
      displayOrder: json['display_order'] as int? ?? 0,
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'price_coins': priceCoins,
      'price_gems': priceGems,
      'is_free': isFree,
      'avatar_icon': avatarIcon,
      'display_order': displayOrder,
      'is_active': isActive,
    };
  }
}

/// User's Selected Avatar Configuration
class UserAvatarModel {
  final String id;
  final String userId;
  final String avatarId;
  final int skinTone; // 1-6
  final DateTime selectedAt;
  final Map<String, dynamic>? fluttermojiData; // Fluttermoji customization JSON

  // Populated from join
  AvatarModel? avatarDetails;

  UserAvatarModel({
    required this.id,
    required this.userId,
    required this.avatarId,
    required this.skinTone,
    required this.selectedAt,
    this.fluttermojiData,
    this.avatarDetails,
  });

  factory UserAvatarModel.fromJson(Map<String, dynamic> json) {
    return UserAvatarModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      avatarId: json['avatar_id'] as String,
      skinTone: json['skin_tone'] as int? ?? 1,
      selectedAt: DateTime.parse(json['selected_at'] as String),
      fluttermojiData: _parseFluttermojiData(json['fluttermoji_data']),
      avatarDetails: json['avatar_details'] != null
          ? AvatarModel.fromJson(json['avatar_details'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'avatar_id': avatarId,
      'skin_tone': skinTone,
      'selected_at': selectedAt.toIso8601String(),
      'fluttermoji_data': fluttermojiData,
    };
  }

  /// Helper to safely parse Fluttermoji data from JSONB
  static Map<String, dynamic>? _parseFluttermojiData(dynamic data) {
    if (data == null) return null;
    
    try {
      // If it's already a Map, return it
      if (data is Map<String, dynamic>) {
        return data;
      }
      
      // If it's a String, try to parse it as JSON
      if (data is String) {
        if (data.isEmpty) return null;
        // Try parsing - but don't import json_serializable here, just return null if string
        // Actually, Supabase handles JSONB automatically, so this shouldn't be a string
        return null;
      }
      
      // Try casting
      return Map<String, dynamic>.from(data);
    } catch (e) {
      print('Error parsing Fluttermoji data: $e');
      return null;
    }
  }
}

/// Item Category (Tops, Bottoms, Hats, etc.)
class ItemCategoryModel {
  final String id;
  final String name;
  final String iconName; // Material icon name
  final int displayOrder;

  ItemCategoryModel({
    required this.id,
    required this.name,
    required this.iconName,
    this.displayOrder = 0,
  });

  factory ItemCategoryModel.fromJson(Map<String, dynamic> json) {
    return ItemCategoryModel(
      id: json['id'] as String,
      name: json['name'] as String,
      iconName: json['icon_name'] as String,
      displayOrder: json['display_order'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'icon_name': iconName,
      'display_order': displayOrder,
    };
  }
}

/// Shop Item (Clothing, Accessories, etc.)
class ShopItemModel {
  final String id;
  final String name;
  final String? description;
  final String? categoryId;
  final int priceCoins;
  final int priceGems;
  final bool isFree;
  final String itemIcon; // Icon reference name
  final String slotType; // 'shirt', 'pants', 'hat', 'glasses', 'shoes', 'accessory'
  final String? unlockConditionType;
  final String? unlockConditionValue;
  final bool isActive;
  final int displayOrder;

  // Populated from join
  ItemCategoryModel? categoryDetails;

  // Runtime properties
  bool isOwned;
  bool isEquipped;
  bool isLocked;

  ShopItemModel({
    required this.id,
    required this.name,
    this.description,
    this.categoryId,
    required this.priceCoins,
    required this.priceGems,
    required this.isFree,
    required this.itemIcon,
    required this.slotType,
    this.unlockConditionType,
    this.unlockConditionValue,
    this.isActive = true,
    this.displayOrder = 0,
    this.categoryDetails,
    this.isOwned = false,
    this.isEquipped = false,
    this.isLocked = false,
  });

  factory ShopItemModel.fromJson(Map<String, dynamic> json) {
    return ShopItemModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      categoryId: json['category_id'] as String?,
      priceCoins: json['price_coins'] as int? ?? 0,
      priceGems: json['price_gems'] as int? ?? 0,
      isFree: json['is_free'] as bool? ?? false,
      itemIcon: json['item_icon'] as String,
      slotType: json['slot_type'] as String,
      unlockConditionType: json['unlock_condition_type'] as String?,
      unlockConditionValue: json['unlock_condition_value'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      displayOrder: json['display_order'] as int? ?? 0,
      categoryDetails: json['category_details'] != null
          ? ItemCategoryModel.fromJson(json['category_details'] as Map<String, dynamic>)
          : null,
      isOwned: json['is_owned'] as bool? ?? false,
      isEquipped: json['is_equipped'] as bool? ?? false,
      isLocked: json['is_locked'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category_id': categoryId,
      'price_coins': priceCoins,
      'price_gems': priceGems,
      'is_free': isFree,
      'item_icon': itemIcon,
      'slot_type': slotType,
      'unlock_condition_type': unlockConditionType,
      'unlock_condition_value': unlockConditionValue,
      'is_active': isActive,
      'display_order': displayOrder,
    };
  }

  ShopItemModel copyWith({
    bool? isOwned,
    bool? isEquipped,
    bool? isLocked,
  }) {
    return ShopItemModel(
      id: id,
      name: name,
      description: description,
      categoryId: categoryId,
      priceCoins: priceCoins,
      priceGems: priceGems,
      isFree: isFree,
      itemIcon: itemIcon,
      slotType: slotType,
      unlockConditionType: unlockConditionType,
      unlockConditionValue: unlockConditionValue,
      isActive: isActive,
      displayOrder: displayOrder,
      isOwned: isOwned ?? this.isOwned,
      isEquipped: isEquipped ?? this.isEquipped,
      isLocked: isLocked ?? this.isLocked,
    );
  }
}

/// User's Inventory Item
class UserInventoryModel {
  final String id;
  final String userId;
  final String itemId;
  final DateTime purchasedAt;
  final int purchasePriceCoins;
  final int purchasePriceGems;

  UserInventoryModel({
    required this.id,
    required this.userId,
    required this.itemId,
    required this.purchasedAt,
    this.purchasePriceCoins = 0,
    this.purchasePriceGems = 0,
  });

  factory UserInventoryModel.fromJson(Map<String, dynamic> json) {
    return UserInventoryModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      itemId: json['item_id'] as String,
      purchasedAt: DateTime.parse(json['purchased_at'] as String),
      purchasePriceCoins: json['purchase_price_coins'] as int? ?? 0,
      purchasePriceGems: json['purchase_price_gems'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'item_id': itemId,
      'purchased_at': purchasedAt.toIso8601String(),
      'purchase_price_coins': purchasePriceCoins,
      'purchase_price_gems': purchasePriceGems,
    };
  }
}

/// User's Equipped Item
class EquippedItemModel {
  final String id;
  final String userId;
  final String itemId;
  final String slotType;
  final DateTime equippedAt;

  // Populated from join
  ShopItemModel? itemDetails;

  EquippedItemModel({
    required this.id,
    required this.userId,
    required this.itemId,
    required this.slotType,
    required this.equippedAt,
    this.itemDetails,
  });

  factory EquippedItemModel.fromJson(Map<String, dynamic> json) {
    return EquippedItemModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      itemId: json['item_id'] as String,
      slotType: json['slot_type'] as String,
      equippedAt: DateTime.parse(json['equipped_at'] as String),
      itemDetails: json['item_details'] != null
          ? ShopItemModel.fromJson(json['item_details'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'item_id': itemId,
      'slot_type': slotType,
      'equipped_at': equippedAt.toIso8601String(),
    };
  }
}

/// Character Avatar (Cartoon Characters for Shop)
class CharacterAvatarModel {
  final String id;
  final String name;
  final String? description;
  final String imageName; // Filename in assets (without extension)
  final int priceCoins; // Price if currency_type is 'points'
  final int priceGems; // Price if currency_type is 'gems'
  final String currencyType; // 'points' or 'gems'
  final bool isActive;
  final int displayOrder;

  // Runtime properties
  bool isOwned;
  bool isSelected;

  CharacterAvatarModel({
    required this.id,
    required this.name,
    this.description,
    required this.imageName,
    required this.priceCoins,
    required this.priceGems,
    required this.currencyType,
    this.isActive = true,
    this.displayOrder = 0,
    this.isOwned = false,
    this.isSelected = false,
  });

  factory CharacterAvatarModel.fromJson(Map<String, dynamic> json) {
    return CharacterAvatarModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      imageName: json['image_name'] as String,
      priceCoins: json['price_coins'] as int? ?? 0,
      priceGems: json['price_gems'] as int? ?? 0,
      currencyType: json['currency_type'] as String,
      isActive: json['is_active'] as bool? ?? true,
      displayOrder: json['display_order'] as int? ?? 0,
      isOwned: json['is_owned'] as bool? ?? false,
      isSelected: json['is_selected'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'image_name': imageName,
      'price_coins': priceCoins,
      'price_gems': priceGems,
      'currency_type': currencyType,
      'is_active': isActive,
      'display_order': displayOrder,
    };
  }

  /// Get the asset path for the character image
  /// Tries common image extensions if imageName doesn't include one
  String get assetPath {
    String basePath;
    if (currencyType == 'points') {
      basePath = 'assets/characters/points/$imageName';
    } else {
      basePath = 'assets/characters/gems/$imageName';
    }
    
    // If imageName already has extension, return as is
    if (imageName.contains('.')) {
      return basePath;
    }
    
    // Otherwise, try common extensions (user should include extension in imageName)
    // Default to .png if no extension
    return '$basePath.png';
  }

  /// Get the price based on currency type
  int get price => currencyType == 'points' ? priceCoins : priceGems;
}

/// User's Purchased Character
class UserCharacterModel {
  final String id;
  final String userId;
  final String characterId;
  final DateTime purchasedAt;
  final int purchasePriceCoins;
  final int purchasePriceGems;
  final bool isSelected;

  // Populated from join
  CharacterAvatarModel? characterDetails;

  UserCharacterModel({
    required this.id,
    required this.userId,
    required this.characterId,
    required this.purchasedAt,
    this.purchasePriceCoins = 0,
    this.purchasePriceGems = 0,
    this.isSelected = false,
    this.characterDetails,
  });

  factory UserCharacterModel.fromJson(Map<String, dynamic> json) {
    return UserCharacterModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      characterId: json['character_id'] as String,
      purchasedAt: DateTime.parse(json['purchased_at'] as String),
      purchasePriceCoins: json['purchase_price_coins'] as int? ?? 0,
      purchasePriceGems: json['purchase_price_gems'] as int? ?? 0,
      isSelected: json['is_selected'] as bool? ?? false,
      characterDetails: json['character_details'] != null
          ? CharacterAvatarModel.fromJson(json['character_details'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'character_id': characterId,
      'purchased_at': purchasedAt.toIso8601String(),
      'purchase_price_coins': purchasePriceCoins,
      'purchase_price_gems': purchasePriceGems,
      'is_selected': isSelected,
    };
  }
}

