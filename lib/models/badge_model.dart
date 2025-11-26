class BadgeModel {
  final String id;
  final String name;
  final String description;
  final String? iconName;
  final String conditionType; // e.g., "complete_lessons", "perfect_quiz", "earn_points"
  final int? conditionValue; // e.g., 10 for "complete 10 lessons"
  final int rewardPoints;
  final int rewardGems;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  BadgeModel({
    required this.id,
    required this.name,
    required this.description,
    this.iconName,
    required this.conditionType,
    this.conditionValue,
    required this.rewardPoints,
    required this.rewardGems,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory BadgeModel.fromJson(Map<String, dynamic> json) {
    return BadgeModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      iconName: json['icon_name'] as String?,
      conditionType: json['condition_type'] as String,
      conditionValue: json['condition_value'] as int?,
      rewardPoints: json['reward_points'] as int? ?? 0,
      rewardGems: json['reward_gems'] as int? ?? 0,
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
      'icon_name': iconName,
      'condition_type': conditionType,
      'condition_value': conditionValue,
      'reward_points': rewardPoints,
      'reward_gems': rewardGems,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

class UserBadgeModel {
  final String id;
  final String userId;
  final String badgeId;
  final DateTime earnedAt;

  UserBadgeModel({
    required this.id,
    required this.userId,
    required this.badgeId,
    required this.earnedAt,
  });

  factory UserBadgeModel.fromJson(Map<String, dynamic> json) {
    return UserBadgeModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      badgeId: json['badge_id'] as String,
      earnedAt: DateTime.parse(json['earned_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'badge_id': badgeId,
      'earned_at': earnedAt.toIso8601String(),
    };
  }
}



