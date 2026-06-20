class Bike {
  final int bikeId;
  final int? riderId;
  final String bikeNumber;
  final String make;
  final String model;
  final int? year;
  final String? color;
  final String status; // 'Active', 'Maintenance', 'Inactive', 'Retired'
  final String? riderName;
  final String? riderPhone;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Bike({
    required this.bikeId,
    this.riderId,
    required this.bikeNumber,
    required this.make,
    required this.model,
    this.year,
    this.color,
    this.status = 'Active',
    this.riderName,
    this.riderPhone,
    this.createdAt,
    this.updatedAt,
  });

  factory Bike.fromJson(Map<String, dynamic> json) {
    return Bike(
      bikeId: json['bike_id'] is int
          ? json['bike_id']
          : (json['bike_id'] != null ? int.parse(json['bike_id'].toString()) : 0),
      riderId: json['rider_id'] is int
          ? json['rider_id']
          : (json['rider_id'] != null ? int.tryParse(json['rider_id'].toString()) : null),
      bikeNumber: json['bike_number'] ?? '',
      make: json['make'] ?? 'Unknown',
      model: json['model'] ?? 'Unknown',
      year: json['year'] is int
          ? json['year']
          : (json['year'] != null ? int.tryParse(json['year'].toString()) : null),
      color: json['color'],
      status: _normalizeStatus(json['status']),
      riderName: json['rider_name'] ?? json['rider']?['user']?['name'],
      riderPhone: json['rider_phone'],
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
      'bike_id': bikeId,
      'rider_id': riderId,
      'bike_number': bikeNumber,
      'make': make,
      'model': model,
      'year': year,
      'color': color,
      'status': status,
      'rider_name': riderName,
      'rider_phone': riderPhone,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  factory Bike.fromDb(Map<String, dynamic> json) {
    return Bike(
      bikeId: json['bike_id'],
      riderId: json['rider_id'],
      bikeNumber: json['bike_number'],
      make: json['make'],
      model: json['model'],
      year: json['year'],
      color: json['color'],
      status: _normalizeStatus(json['status']),
      riderName: json['rider_name'],
      riderPhone: json['rider_phone'],
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : null,
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at']) : null,
    );
  }

  /// Normalize status from DB lowercase to display title case
  static String _normalizeStatus(dynamic raw) {
    if (raw == null) return 'Active';
    final s = raw.toString().toLowerCase();
    switch (s) {
      case 'active': return 'Active';
      case 'inactive': return 'Inactive';
      case 'under_maintenance':
      case 'maintenance': return 'Maintenance';
      case 'retired': return 'Retired';
      default: return raw.toString();
    }
  }

  /// Get display name for bike
  String getDisplayName() {
    return '$bikeNumber - $make $model';
  }

  /// Check if bike is available for assignment
  bool isAvailable() {
    return status == 'Active' && riderId == null;
  }
}
