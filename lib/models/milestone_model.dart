class MilestoneModel {
  final String id;
  final String name;
  final String? description;
  final String conditionType; // e.g., "total_points", "lessons_completed", "quizzes_passed"
  final int conditionValue;
  final int rewardPoints;
  final int rewardGems;
  final String? motivationalMessage;
  final bool isActive;
  final int displayOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  MilestoneModel({
    required this.id,
    required this.name,
    this.description,
    required this.conditionType,
    required this.conditionValue,
    required this.rewardPoints,
    required this.rewardGems,
    this.motivationalMessage,
    required this.isActive,
    required this.displayOrder,
    required this.createdAt,
    required this.updatedAt,
  });

  factory MilestoneModel.fromJson(Map<String, dynamic> json) {
    return MilestoneModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      conditionType: json['condition_type'] as String,
      conditionValue: json['condition_value'] as int,
      rewardPoints: json['reward_points'] as int? ?? 0,
      rewardGems: json['reward_gems'] as int? ?? 0,
      motivationalMessage: json['motivational_message'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      displayOrder: json['display_order'] as int? ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'condition_type': conditionType,
      'condition_value': conditionValue,
      'reward_points': rewardPoints,
      'reward_gems': rewardGems,
      'motivational_message': motivationalMessage,
      'is_active': isActive,
      'display_order': displayOrder,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

class UserMilestoneModel {
  final String id;
  final String userId;
  final String milestoneId;
  final int progress;
  final bool isCompleted;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserMilestoneModel({
    required this.id,
    required this.userId,
    required this.milestoneId,
    required this.progress,
    required this.isCompleted,
    this.completedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserMilestoneModel.fromJson(Map<String, dynamic> json) {
    return UserMilestoneModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      milestoneId: json['milestone_id'] as String,
      progress: json['progress'] as int? ?? 0,
      isCompleted: json['is_completed'] as bool? ?? false,
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'milestone_id': milestoneId,
      'progress': progress,
      'is_completed': isCompleted,
      'completed_at': completedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}



