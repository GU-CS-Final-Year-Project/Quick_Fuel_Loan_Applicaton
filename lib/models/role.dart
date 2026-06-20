class Role {
  final int roleId;
  final String roleName;
  final String? description;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Role({
    required this.roleId,
    required this.roleName,
    this.description,
    this.createdAt,
    this.updatedAt,
  });

  factory Role.fromJson(Map<String, dynamic> json) {
    return Role(
      roleId: json['role_id'] is int
          ? json['role_id']
          : (json['id'] is int ? json['id'] : int.parse(json['role_id']?.toString() ?? json['id'].toString())),
      roleName: json['role_name'] ?? '',
      description: json['description'],
      createdAt: json['created_at'] != null
          ? (json['created_at'] is String ? DateTime.parse(json['created_at']) : null)
          : null,
      updatedAt: json['updated_at'] != null
          ? (json['updated_at'] is String ? DateTime.parse(json['updated_at']) : null)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'role_id': roleId,
      'role_name': roleName,
      'description': description,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  factory Role.fromDb(Map<String, dynamic> json) {
    return Role(
      roleId: json['role_id'],
      roleName: json['role_name'],
      description: json['description'],
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : null,
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at']) : null,
    );
  }
}
