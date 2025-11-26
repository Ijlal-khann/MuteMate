class PendingRewardModel {
  final String id;
  final String userId;
  final String rewardType; // 'quiz_completion', 'badge', 'milestone', 'lesson', 'game'
  final String? rewardSourceId;
  final String rewardName;
  final String? rewardDescription;
  final int pointsReward;
  final int gemsReward;
  final bool isClaimed;
  final DateTime? claimedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  PendingRewardModel({
    required this.id,
    required this.userId,
    required this.rewardType,
    this.rewardSourceId,
    required this.rewardName,
    this.rewardDescription,
    required this.pointsReward,
    required this.gemsReward,
    required this.isClaimed,
    this.claimedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PendingRewardModel.fromJson(Map<String, dynamic> json) {
    return PendingRewardModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      rewardType: json['reward_type'] as String,
      rewardSourceId: json['reward_source_id'] as String?,
      rewardName: json['reward_name'] as String,
      rewardDescription: json['reward_description'] as String?,
      pointsReward: json['points_reward'] as int? ?? 0,
      gemsReward: json['gems_reward'] as int? ?? 0,
      isClaimed: json['is_claimed'] as bool? ?? false,
      claimedAt: json['claimed_at'] != null
          ? DateTime.parse(json['claimed_at'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'reward_type': rewardType,
      'reward_source_id': rewardSourceId,
      'reward_name': rewardName,
      'reward_description': rewardDescription,
      'points_reward': pointsReward,
      'gems_reward': gemsReward,
      'is_claimed': isClaimed,
      'claimed_at': claimedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  // Helper getters for UI
  bool get hasPoints => pointsReward > 0;
  bool get hasGems => gemsReward > 0;
  
  String get rewardSummary {
    final parts = <String>[];
    if (hasPoints) parts.add('$pointsReward points');
    if (hasGems) parts.add('$gemsReward gems');
    return parts.join(' + ');
  }

  // Copy with method
  PendingRewardModel copyWith({
    String? id,
    String? userId,
    String? rewardType,
    String? rewardSourceId,
    String? rewardName,
    String? rewardDescription,
    int? pointsReward,
    int? gemsReward,
    bool? isClaimed,
    DateTime? claimedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PendingRewardModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      rewardType: rewardType ?? this.rewardType,
      rewardSourceId: rewardSourceId ?? this.rewardSourceId,
      rewardName: rewardName ?? this.rewardName,
      rewardDescription: rewardDescription ?? this.rewardDescription,
      pointsReward: pointsReward ?? this.pointsReward,
      gemsReward: gemsReward ?? this.gemsReward,
      isClaimed: isClaimed ?? this.isClaimed,
      claimedAt: claimedAt ?? this.claimedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}


