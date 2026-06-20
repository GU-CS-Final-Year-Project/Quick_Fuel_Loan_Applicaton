class SystemUser {
  final int userId;       // system_users.id (used for API update/delete)
  final int? authUserId;  // users.user_id (auth account)
  final String name;
  final String email;
  final String? phoneNumber;
  final String? nationalIdNumber;
  final String? profilePhotoUrl;
  final String? nationalIdPhotoUrl;
  final String? dateOfBirth;
  final String? gender; // male, female, other
  final String? address;
  final int? roleId;
  final DateTime? registrationDate;
  final String status; // active, inactive, suspended
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? roleName;

  SystemUser({
    required this.userId,
    this.authUserId,
    required this.name,
    required this.email,
    this.phoneNumber,
    this.nationalIdNumber,
    this.profilePhotoUrl,
    this.nationalIdPhotoUrl,
    this.dateOfBirth,
    this.gender,
    this.address,
    this.roleId,
    this.registrationDate,
    required this.status,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.roleName,
  });

  factory SystemUser.fromJson(Map<String, dynamic> json) {
    // API returns: id = system_users.id, user_id = users.user_id
    final systemId = json['id'] is int
        ? json['id']
        : int.tryParse(json['id']?.toString() ?? '') ?? 0;
    final authId = json['user_id'] is int
        ? json['user_id']
        : int.tryParse(json['user_id']?.toString() ?? '');

    return SystemUser(
      userId: systemId,
      authUserId: authId,
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phoneNumber: json['phone_number'],
      nationalIdNumber: json['national_id_number'],
      profilePhotoUrl: json['profile_photo_url'],
      nationalIdPhotoUrl: json['national_id_photo_url'],
      dateOfBirth: json['date_of_birth'],
      gender: json['gender'],
      address: json['address'],
      roleId: json['role_id'] is int
          ? json['role_id']
          : (json['role_id'] != null ? int.tryParse(json['role_id'].toString()) : null),
      registrationDate: json['registration_date'] != null
          ? (json['registration_date'] is String
              ? DateTime.parse(json['registration_date'])
              : null)
          : null,
      status: json['status'] ?? 'active',
      notes: json['notes'],
      createdAt: json['created_at'] is String
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      updatedAt: json['updated_at'] is String
          ? DateTime.parse(json['updated_at'])
          : DateTime.now(),
      roleName: json['role_name'] ?? json['role']?['role_name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,       // system_users.id — used by edit form as _editingUserId
      'auth_user_id': authUserId,
      'name': name,
      'email': email,
      'phone_number': phoneNumber,
      'national_id_number': nationalIdNumber,
      'profile_photo_url': profilePhotoUrl,
      'national_id_photo_url': nationalIdPhotoUrl,
      'date_of_birth': dateOfBirth,
      'gender': gender,
      'address': address,
      'role_id': roleId,
      'registration_date': registrationDate?.toIso8601String(),
      'status': status,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'role_name': roleName,
    };
  }

  factory SystemUser.fromDb(Map<String, dynamic> json) {
    return SystemUser(
      userId: json['id'] ?? json['user_id'],
      authUserId: json['user_id'],
      name: json['name'],
      email: json['email'],
      phoneNumber: json['phone_number'],
      nationalIdNumber: json['national_id_number'],
      profilePhotoUrl: json['profile_photo_url'],
      nationalIdPhotoUrl: json['national_id_photo_url'],
      dateOfBirth: json['date_of_birth'],
      gender: json['gender'],
      address: json['address'],
      roleId: json['role_id'],
      registrationDate: json['registration_date'] != null
          ? DateTime.parse(json['registration_date'])
          : null,
      status: json['status'],
      notes: json['notes'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      roleName: json['role_name'],
    );
  }
}
