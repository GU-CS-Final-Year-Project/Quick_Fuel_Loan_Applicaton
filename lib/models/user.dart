class UserRole {
  final int roleId;
  final String roleName;

  UserRole({required this.roleId, required this.roleName});

  factory UserRole.fromJson(Map<String, dynamic> json) {
    return UserRole(
      roleId: json['role_id'],
      roleName: json['role_name'] ?? 'N/A',
    );
  }
}

class User {
  final int userId;
  final int roleId; // Primary/legacy role ID
  final String name;
  final String? email;
  final String phoneNumber;
  final String nationalIdNumber;
  final String? nationalIdPhotoUrl;
  final String? profilePhotoUrl;
  final String status; // 'Active', 'Suspended', 'Resigned'
  final DateTime registrationDate;
  final DateTime? resignationDate;
  final String? roleName; // Primary/legacy role name
  final List<UserRole> roles; // All assigned roles
  final int? riderId;

  User({
    required this.userId,
    required this.roleId,
    this.roleName,
    required this.name,
    this.email,
    required this.phoneNumber,
    required this.nationalIdNumber,
    this.nationalIdPhotoUrl,
    this.profilePhotoUrl,
    this.status = 'Active',
    required this.registrationDate,
    this.resignationDate,
    required this.roles,
    this.riderId,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    // Name can be at top level or nested inside profile
    final profile = json['profile'] as Map<String, dynamic>?;
    final name = json['full_name']?.toString()
        ?? json['user_name']?.toString()
        ?? json['name']?.toString()
        ?? profile?['name']?.toString()
        ?? '';

    int userId;
    if (json['user_id'] != null) {
      userId = json['user_id'] is int
          ? json['user_id']
          : (int.tryParse(json['user_id'].toString()) ?? 0);
    } else if (json['id'] != null) {
      userId = json['id'] is int
          ? json['id']
          : (int.tryParse(json['id'].toString()) ?? 0);
    } else {
      userId = 0;
    }

    int? riderId;
    if (json['rider_id'] != null) {
      riderId = json['rider_id'] is int
          ? json['rider_id']
          : int.tryParse(json['rider_id'].toString());
    }

    final phoneNumber = json['phone_number']?.toString()
        ?? profile?['phone_number']?.toString()
        ?? '';
    final email = json['email']?.toString()
        ?? profile?['email']?.toString();
    final nationalIdNumber = json['national_id_number']?.toString()
        ?? profile?['national_id_number']?.toString()
        ?? '';

    DateTime registrationDate;
    try {
      if (json['registration_date'] != null) {
        registrationDate = json['registration_date'] is String
            ? DateTime.parse(json['registration_date'])
            : DateTime.now();
      } else if (json['created_at'] != null) {
        registrationDate = json['created_at'] is String
            ? DateTime.parse(json['created_at'])
            : DateTime.now();
      } else {
        registrationDate = DateTime.now();
      }
    } catch (e) {
      registrationDate = DateTime.now();
    }

    // Parse role_id (legacy support)
    int roleId = 2;
    if (json['role_id'] != null) {
      if (json['role_id'] is int) {
        roleId = json['role_id'];
      } else {
        roleId = int.tryParse(json['role_id'].toString()) ?? 2;
      }
    }

    // Parse roles list
    List<UserRole> roles = [];
    if (json['roles'] != null && json['roles'] is List) {
      try {
        roles = (json['roles'] as List)
            .whereType<Map<String, dynamic>>()
            .map((r) => UserRole.fromJson(r))
            .toList();
      } catch (e) {
        // If roles parsing fails, just use empty list
        roles = [];
      }
    }

    return User(
      userId: userId,
      roleId: roleId,
      roleName: json['role']?.toString() ?? json['role_name']?.toString(),
      name: name,
      email: email,
      phoneNumber: phoneNumber,
      nationalIdNumber: nationalIdNumber,
      nationalIdPhotoUrl: json['national_id_photo_url']?.toString(),
      profilePhotoUrl:
          json['profile_photo_url']?.toString() ??
          json['profile_image']?.toString(),
      status: (json['status'] ?? json['user_status'] ?? 'Active').toString(),
      registrationDate: registrationDate,
      resignationDate: json['resignation_date'] != null
          ? (json['resignation_date'] is String
                ? DateTime.tryParse(json['resignation_date'])
                : null)
          : null,
      roles: roles,
      riderId: riderId,
    );
  }
}
