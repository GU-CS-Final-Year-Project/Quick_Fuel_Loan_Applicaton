class Guarantor {
  final int guarantorId;
  final int riderId;
  final String name;
  final String? relationship;
  final String? phoneNumber;
  final String? email;
  final String? nationalIdNumber;
  final String? address;
  final String status;
  final String? riderName;
  final String? profilePhotoUrl;
  final String? idPhotoUrl;
  final String? notes;

  Guarantor({
    required this.guarantorId,
    required this.riderId,
    required this.name,
    this.relationship,
    this.phoneNumber,
    this.email,
    this.nationalIdNumber,
    this.address,
    required this.status,
    this.riderName,
    this.profilePhotoUrl,
    this.idPhotoUrl,
    this.notes,
  });

  factory Guarantor.fromJson(Map<String, dynamic> json) {
    // API returns 'id' as primary key (guarantors table uses 'id' not 'guarantor_id')
    final rawId = json['id'] ?? json['guarantor_id'];
    return Guarantor(
      guarantorId: rawId is int
          ? rawId
          : (rawId != null ? int.tryParse(rawId.toString()) ?? 0 : 0),
      riderId: json['rider_id'] is int
          ? json['rider_id']
          : (json['rider_id'] != null ? int.parse(json['rider_id'].toString()) : 0),
      name: json['name'] ?? '',
      relationship: json['relationship'],
      phoneNumber: json['phone_number'],
      email: json['email'],
      nationalIdNumber: json['national_id_number'],
      address: json['address'],
      status: json['status'] ?? 'Active',
      riderName: json['rider_name'] ?? json['rider']?['user']?['name'],
      profilePhotoUrl: json['profile_photo_url'],
      idPhotoUrl: json['id_photo_url'],
      notes: json['notes'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'guarantor_id': guarantorId,
      'rider_id': riderId,
      'name': name,
      'relationship': relationship,
      'phone_number': phoneNumber,
      'email': email,
      'national_id_number': nationalIdNumber,
      'address': address,
      'status': status,
      'rider_name': riderName,
      'profile_photo_url': profilePhotoUrl,
      'id_photo_url': idPhotoUrl,
      'notes': notes,
    };
  }

  factory Guarantor.fromDb(Map<String, dynamic> json) {
    final rawId = json['id'] ?? json['guarantor_id'];
    return Guarantor(
      guarantorId: rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '') ?? 0,
      riderId: json['rider_id'],
      name: json['name'],
      relationship: json['relationship'],
      phoneNumber: json['phone_number'],
      email: json['email'],
      nationalIdNumber: json['national_id_number'],
      address: json['address'],
      status: json['status'],
      riderName: json['rider_name'],
      profilePhotoUrl: json['profile_photo_url'],
      idPhotoUrl: json['id_photo_url'],
      notes: json['notes'],
    );
  }
}
