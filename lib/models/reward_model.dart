class RewardModel {
  final String id;
  final String userId;
  final int totalPoints;
  final int totalGems;
  final String? currentTitleId;
  final int totalBadges;
  final DateTime createdAt;
  final DateTime updatedAt;

  RewardModel({
    required this.id,
    required this.userId,
    required this.totalPoints,
    required this.totalGems,
    this.currentTitleId,
    required this.totalBadges,
    required this.createdAt,
    required this.updatedAt,
  });

  factory RewardModel.fromJson(Map<String, dynamic> json) {
    return RewardModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      totalPoints: json['total_points'] as int? ?? 0,
      totalGems: json['total_gems'] as int? ?? 0,
      currentTitleId: json['current_title_id'] as String?,
      totalBadges: json['total_badges'] as int? ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'total_points': totalPoints,
      'total_gems': totalGems,
      'current_title_id': currentTitleId,
      'total_badges': totalBadges,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  RewardModel copyWith({
    String? id,
    String? userId,
    int? totalPoints,
    int? totalGems,
    String? currentTitleId,
    int? totalBadges,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return RewardModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      totalPoints: totalPoints ?? this.totalPoints,
      totalGems: totalGems ?? this.totalGems,
      currentTitleId: currentTitleId ?? this.currentTitleId,
      totalBadges: totalBadges ?? this.totalBadges,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}



