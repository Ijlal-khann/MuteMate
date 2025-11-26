class CertificateModel {
  final String id;
  final String userId;
  final String certificateType; // e.g., "badge", "title", "milestone", "course_completion"
  final String certificateName;
  final String? description;
  final String? achievementId; // Reference to badge_id, title_id, or milestone_id
  final DateTime issuedAt;
  final Map<String, dynamic>? certificateData; // Store certificate template data

  CertificateModel({
    required this.id,
    required this.userId,
    required this.certificateType,
    required this.certificateName,
    this.description,
    this.achievementId,
    required this.issuedAt,
    this.certificateData,
  });

  factory CertificateModel.fromJson(Map<String, dynamic> json) {
    return CertificateModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      certificateType: json['certificate_type'] as String,
      certificateName: json['certificate_name'] as String,
      description: json['description'] as String?,
      achievementId: json['achievement_id'] as String?,
      issuedAt: DateTime.parse(json['issued_at'] as String),
      certificateData: json['certificate_data'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'certificate_type': certificateType,
      'certificate_name': certificateName,
      'description': description,
      'achievement_id': achievementId,
      'issued_at': issuedAt.toIso8601String(),
      'certificate_data': certificateData,
    };
  }
}



