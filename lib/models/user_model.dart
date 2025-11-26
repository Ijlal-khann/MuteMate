class UserModel {
  final String id;
  final String email;
  final String name;
  final String role; // 'child', 'parent', or 'admin'
  final int? age;
  final String? username; // For children (replaces email)
  final String? childEmail; // For parents linking to children (deprecated, use childUsername)
  final String? childUsername; // For parents linking to children
  final bool isDisabled;
  final Map<String, dynamic>? preferences;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.age,
    this.username,
    this.childEmail,
    this.childUsername,
    this.isDisabled = false,
    this.preferences,
    required this.createdAt,
    required this.updatedAt,
  });

  // Convert from JSON
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String,
      name: json['name'] as String,
      role: json['role'] as String,
      age: json['age'] as int?,
      username: json['username'] as String?,
      childEmail: json['child_email'] as String?,
      childUsername: json['child_username'] as String?,
      isDisabled: json['is_disabled'] as bool? ?? false,
      preferences: json['preferences'] as Map<String, dynamic>?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  // Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'role': role,
      'age': age,
      'username': username,
      'child_email': childEmail,
      'child_username': childUsername,
      'is_disabled': isDisabled,
      'preferences': preferences,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  // Helper getters
  bool get isChild => role == 'child';
  bool get isParent => role == 'parent';
  bool get isAdmin => role == 'admin';

  // Copy with method for updates
  UserModel copyWith({
    String? id,
    String? email,
    String? name,
    String? role,
    int? age,
    String? username,
    String? childEmail,
    String? childUsername,
    bool? isDisabled,
    Map<String, dynamic>? preferences,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      role: role ?? this.role,
      age: age ?? this.age,
      username: username ?? this.username,
      childEmail: childEmail ?? this.childEmail,
      childUsername: childUsername ?? this.childUsername,
      isDisabled: isDisabled ?? this.isDisabled,
      preferences: preferences ?? this.preferences,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

