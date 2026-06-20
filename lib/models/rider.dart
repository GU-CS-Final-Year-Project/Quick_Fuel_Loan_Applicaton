class Rider {
  final int riderId;
  final int userId;
  final int? stageId;
  final String? fullName;
  final String? email;
  final String? phoneNumber;
  final String? nationalIdNumber;
  final String? nationalIdPhotoUrl;
  final String? profilePhotoUrl;
  final String? licenseNumber;
  final String? licenseExpiry;
  final String? residence;
  final String? dateOfBirth;
  final String? gender;
  final String? emergencyContactName;
  final String? emergencyContactPhone;
  final double? creditLimit;
  final double? currentBalance;
  final double? rating;
  final int? totalTrips;
  final String? notes;
  final DateTime? lastLoanDate;
  final double? latitude;
  final double? longitude;
  final DateTime? locationUpdatedAt;
  final String? stageName;
  final String? userStatus;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Rider({
    required this.riderId,
    required this.userId,
    this.stageId,
    this.fullName,
    this.email,
    this.phoneNumber,
    this.nationalIdNumber,
    this.nationalIdPhotoUrl,
    this.profilePhotoUrl,
    this.licenseNumber,
    this.licenseExpiry,
    this.residence,
    this.dateOfBirth,
    this.gender,
    this.emergencyContactName,
    this.emergencyContactPhone,
    this.creditLimit,
    this.currentBalance,
    this.rating,
    this.totalTrips,
    this.notes,
    this.lastLoanDate,
    this.latitude,
    this.longitude,
    this.locationUpdatedAt,
    this.stageName,
    this.userStatus,
    this.createdAt,
    this.updatedAt,
  });

  factory Rider.fromJson(Map<String, dynamic> json) {
    return Rider(
      riderId: json['rider_id'] is int
          ? json['rider_id']
          : int.parse(json['rider_id'].toString()),
      userId: json['user_id'] is int
          ? json['user_id']
          : int.parse(json['user_id'].toString()),
      stageId: json['stage_id'] is int
          ? json['stage_id']
          : (json['stage_id'] != null ? int.tryParse(json['stage_id'].toString()) : null),
      fullName: json['full_name'],
      email: json['email'],
      phoneNumber: json['phone_number'],
      nationalIdNumber: json['national_id_number'],
      nationalIdPhotoUrl: json['national_id_photo_url'],
      profilePhotoUrl: json['profile_photo_url'],
      licenseNumber: json['license_number'],
      licenseExpiry: json['license_expiry'],
      residence: json['residence'],
      dateOfBirth: json['date_of_birth'],
      gender: json['gender'],
      emergencyContactName: json['emergency_contact_name'],
      emergencyContactPhone: json['emergency_contact_phone'],
      creditLimit: json['credit_limit'] != null
          ? (json['credit_limit'] is num
              ? json['credit_limit'].toDouble()
              : double.tryParse(json['credit_limit'].toString()))
          : null,
      currentBalance: json['current_balance'] != null
          ? (json['current_balance'] is num
              ? json['current_balance'].toDouble()
              : double.tryParse(json['current_balance'].toString()))
          : null,
      rating: json['rating'] != null
          ? (json['rating'] is num
              ? json['rating'].toDouble()
              : double.tryParse(json['rating'].toString()))
          : null,
      totalTrips: json['total_trips'] is int
          ? json['total_trips']
          : (json['total_trips'] != null ? int.tryParse(json['total_trips'].toString()) : null),
      notes: json['notes'],
      lastLoanDate: json['last_loan_date'] != null
          ? (json['last_loan_date'] is String ? DateTime.parse(json['last_loan_date']) : null)
          : null,
      latitude: json['latitude'] != null
          ? (json['latitude'] is num
              ? json['latitude'].toDouble()
              : double.tryParse(json['latitude'].toString()))
          : null,
      longitude: json['longitude'] != null
          ? (json['longitude'] is num
              ? json['longitude'].toDouble()
              : double.tryParse(json['longitude'].toString()))
          : null,
      locationUpdatedAt: json['location_updated_at'] != null
          ? (json['location_updated_at'] is String ? DateTime.parse(json['location_updated_at']) : null)
          : null,
      stageName: json['stage_name'],
      userStatus: json['user_status'],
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
      'rider_id': riderId,
      'user_id': userId,
      'stage_id': stageId,
      'full_name': fullName,
      'email': email,
      'phone_number': phoneNumber,
      'national_id_number': nationalIdNumber,
      'national_id_photo_url': nationalIdPhotoUrl,
      'profile_photo_url': profilePhotoUrl,
      'license_number': licenseNumber,
      'license_expiry': licenseExpiry,
      'residence': residence,
      'date_of_birth': dateOfBirth,
      'gender': gender,
      'emergency_contact_name': emergencyContactName,
      'emergency_contact_phone': emergencyContactPhone,
      'credit_limit': creditLimit,
      'current_balance': currentBalance,
      'rating': rating,
      'total_trips': totalTrips,
      'notes': notes,
      'last_loan_date': lastLoanDate?.toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
      'location_updated_at': locationUpdatedAt?.toIso8601String(),
      'stage_name': stageName,
      'user_status': userStatus,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  factory Rider.fromDb(Map<String, dynamic> json) {
    return Rider(
      riderId: json['rider_id'],
      userId: json['user_id'],
      stageId: json['stage_id'],
      fullName: json['full_name'],
      email: json['email'],
      phoneNumber: json['phone_number'],
      nationalIdNumber: json['national_id_number'],
      nationalIdPhotoUrl: json['national_id_photo_url'],
      profilePhotoUrl: json['profile_photo_url'],
      licenseNumber: json['license_number'],
      licenseExpiry: json['license_expiry'],
      residence: json['residence'],
      dateOfBirth: json['date_of_birth'],
      gender: json['gender'],
      emergencyContactName: json['emergency_contact_name'],
      emergencyContactPhone: json['emergency_contact_phone'],
      creditLimit: json['credit_limit'],
      currentBalance: json['current_balance'],
      rating: json['rating'],
      totalTrips: json['total_trips'],
      notes: json['notes'],
      lastLoanDate: json['last_loan_date'] != null ? DateTime.parse(json['last_loan_date']) : null,
      latitude: json['latitude'],
      longitude: json['longitude'],
      locationUpdatedAt: json['location_updated_at'] != null ? DateTime.parse(json['location_updated_at']) : null,
      stageName: json['stage_name'],
      userStatus: json['user_status'],
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : null,
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at']) : null,
    );
  }

  /// Get available credit (credit_limit - current_balance)
  double getAvailableCredit() {
    if (creditLimit == null || currentBalance == null) return 0;
    return (creditLimit! - currentBalance!).clamp(0, double.infinity);
  }

  /// Check if rider can apply for a loan
  bool canApplyForLoan(double amount) {
    if (userStatus != 'Active') return false;
    if (creditLimit == null || currentBalance == null) return false;
    return currentBalance! + amount <= creditLimit!;
  }
}
