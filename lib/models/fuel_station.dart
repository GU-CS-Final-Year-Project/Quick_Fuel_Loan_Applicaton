class FuelStation {
  final int stationId;
  final String stationName;
  final String fuelType; // 'Petrol', 'Diesel', 'Both'
  final String? location;
  final double? latitude;
  final double? longitude;
  final String? contactPerson;
  final String? contactTitle;
  final String? contactPhone;
  final double? fuelPrice;
  final double? commissionRate;
  final String status; // 'Active', 'Inactive', 'Open', 'Closed', 'Maintenance'
  final String? notes;
  final int? totalLoans;
  final int? activeLoans;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  FuelStation({
    required this.stationId,
    required this.stationName,
    required this.fuelType,
    this.location,
    this.latitude,
    this.longitude,
    this.contactPerson,
    this.contactTitle,
    this.contactPhone,
    this.fuelPrice,
    this.commissionRate,
    this.status = 'Active',
    this.notes,
    this.totalLoans,
    this.activeLoans,
    this.createdAt,
    this.updatedAt,
  });

  factory FuelStation.fromJson(Map<String, dynamic> json) {
    return FuelStation(
      stationId: json['station_id'] is int
          ? json['station_id']
          : (json['id'] is int
              ? json['id']
              : int.parse((json['station_id'] ?? json['id']).toString())),
      stationName: json['station_name'] ?? json['name'] ?? '',
      fuelType: json['fuel_type'] ?? 'Both',
      location: json['location'],
      latitude: json['latitude'] != null
          ? double.tryParse(json['latitude'].toString())
          : null,
      longitude: json['longitude'] != null
          ? double.tryParse(json['longitude'].toString())
          : null,
      contactPerson: json['contact_person'],
      contactTitle: json['contact_title'],
      contactPhone: json['contact_phone'],
      fuelPrice: json['fuel_price'] != null
          ? (json['fuel_price'] is num
              ? json['fuel_price'].toDouble()
              : double.tryParse(json['fuel_price'].toString()))
          : null,
      commissionRate: json['commission_rate'] != null
          ? (json['commission_rate'] is num
              ? json['commission_rate'].toDouble()
              : double.tryParse(json['commission_rate'].toString()))
          : null,
      status: json['status'] ?? 'Active',
      notes: json['notes'],
      totalLoans: json['total_loans'] is int
          ? json['total_loans']
          : (json['total_loans'] != null ? int.tryParse(json['total_loans'].toString()) : null),
      activeLoans: json['active_loans'] is int
          ? json['active_loans']
          : (json['active_loans'] != null ? int.tryParse(json['active_loans'].toString()) : null),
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
      'station_id': stationId,
      'station_name': stationName,
      'fuel_type': fuelType,
      'location': location,
      'latitude': latitude,
      'longitude': longitude,
      'contact_person': contactPerson,
      'contact_title': contactTitle,
      'contact_phone': contactPhone,
      'fuel_price': fuelPrice,
      'commission_rate': commissionRate,
      'status': status,
      'notes': notes,
      'total_loans': totalLoans,
      'active_loans': activeLoans,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  factory FuelStation.fromDb(Map<String, dynamic> json) {
    return FuelStation(
      stationId: json['station_id'],
      stationName: json['station_name'],
      fuelType: json['fuel_type'],
      location: json['location'],
      latitude: json['latitude'],
      longitude: json['longitude'],
      contactPerson: json['contact_person'],
      contactTitle: json['contact_title'],
      contactPhone: json['contact_phone'],
      fuelPrice: json['fuel_price'],
      commissionRate: json['commission_rate'],
      status: json['status'],
      notes: json['notes'],
      totalLoans: json['total_loans'],
      activeLoans: json['active_loans'],
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : null,
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at']) : null,
    );
  }

  /// Check if station is open
  bool isOpen() {
    return status == 'Active' || status == 'Open';
  }
}
