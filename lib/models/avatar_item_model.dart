class AvatarItemModel {
  final String id;
  final String name;
  final String? description;
  final String itemType; // e.g., "costume", "emote", "accessory"
  final int pricePoints;
  final int priceGems;
  final String? iconName;
  final String? unlockConditionType; // e.g., "title", "badge", "milestone"
  final String? unlockConditionValue; // e.g., title_id or badge_id
  final bool isPremium;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  AvatarItemModel({
    required this.id,
    required this.name,
    this.description,
    required this.itemType,
    required this.pricePoints,
    required this.priceGems,
    this.iconName,
    this.unlockConditionType,
    this.unlockConditionValue,
    required this.isPremium,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AvatarItemModel.fromJson(Map<String, dynamic> json) {
    return AvatarItemModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      itemType: json['item_type'] as String,
      pricePoints: json['price_points'] as int? ?? 0,
      priceGems: json['price_gems'] as int? ?? 0,
      iconName: json['icon_name'] as String?,
      unlockConditionType: json['unlock_condition_type'] as String?,
      unlockConditionValue: json['unlock_condition_value'] as String?,
      isPremium: json['is_premium'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'item_type': itemType,
      'price_points': pricePoints,
      'price_gems': priceGems,
      'icon_name': iconName,
      'unlock_condition_type': unlockConditionType,
      'unlock_condition_value': unlockConditionValue,
      'is_premium': isPremium,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

class UserAvatarItemModel {
  final String id;
  final String userId;
  final String avatarItemId;
  final DateTime purchasedAt;
  final bool isEquipped;

  UserAvatarItemModel({
    required this.id,
    required this.userId,
    required this.avatarItemId,
    required this.purchasedAt,
    required this.isEquipped,
  });

  factory UserAvatarItemModel.fromJson(Map<String, dynamic> json) {
    return UserAvatarItemModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      avatarItemId: json['avatar_item_id'] as String,
      purchasedAt: DateTime.parse(json['purchased_at'] as String),
      isEquipped: json['is_equipped'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'avatar_item_id': avatarItemId,
      'purchased_at': purchasedAt.toIso8601String(),
      'is_equipped': isEquipped,
    };
  }
}



