class TitleModel {
  final String id;
  final String name;
  final int pointsRequired;
  final String? iconName;
  final String? color;
  final String? description;
  final int displayOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  TitleModel({
    required this.id,
    required this.name,
    required this.pointsRequired,
    this.iconName,
    this.color,
    this.description,
    required this.displayOrder,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TitleModel.fromJson(Map<String, dynamic> json) {
    return TitleModel(
      id: json['id'] as String,
      name: json['name'] as String,
      pointsRequired: json['points_required'] as int? ?? 0,
      iconName: json['icon_name'] as String?,
      color: json['color'] as String?,
      description: json['description'] as String?,
      displayOrder: json['display_order'] as int? ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'points_required': pointsRequired,
      'icon_name': iconName,
      'color': color,
      'description': description,
      'display_order': displayOrder,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}



