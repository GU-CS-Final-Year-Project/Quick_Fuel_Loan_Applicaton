class Stage {
  final int stageId;
  final String stageName;
  final String? location;
  final double? latitude;
  final double? longitude;
  final int? leaderId;
  final String? leaderName;
  final String? leaderPhone;
  final String status;
  final int? riderCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Stage({
    required this.stageId,
    required this.stageName,
    this.location,
    this.latitude,
    this.longitude,
    this.leaderId,
    this.leaderName,
    this.leaderPhone,
    this.status = 'Active',
    this.riderCount,
    this.createdAt,
    this.updatedAt,
  });

  factory Stage.fromJson(Map<String, dynamic> json) {
    return Stage(
      stageId: json['stage_id'] is int
          ? json['stage_id']
          : (json['stage_id'] != null ? int.parse(json['stage_id'].toString()) : 0),
      stageName: json['stage_name'] ?? '',
      location: json['location'],
      latitude: json['latitude'] != null
          ? double.tryParse(json['latitude'].toString())
          : null,
      longitude: json['longitude'] != null
          ? double.tryParse(json['longitude'].toString())
          : null,
      leaderId: json['leader_id'] is int
          ? json['leader_id']
          : (json['leader_id'] != null ? int.tryParse(json['leader_id'].toString()) : null),
      leaderName: json['leader_name'] ?? json['leader']?['name'],
      leaderPhone: json['leader_phone'],
      status: json['status'] ?? 'Active',
      riderCount: json['rider_count'] is int
          ? json['rider_count']
          : (json['rider_count'] != null ? int.tryParse(json['rider_count'].toString()) : null),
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
      'stage_id': stageId,
      'stage_name': stageName,
      'location': location,
      'latitude': latitude,
      'longitude': longitude,
      'leader_id': leaderId,
      'leader_name': leaderName,
      'leader_phone': leaderPhone,
      'status': status,
      'rider_count': riderCount,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  factory Stage.fromDb(Map<String, dynamic> json) {
    return Stage(
      stageId: json['stage_id'],
      stageName: json['stage_name'],
      location: json['location'],
      latitude: json['latitude'],
      longitude: json['longitude'],
      leaderId: json['leader_id'],
      leaderName: json['leader_name'],
      leaderPhone: json['leader_phone'],
      status: json['status'],
      riderCount: json['rider_count'],
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : null,
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at']) : null,
    );
  }

  /// Check if stage is active
  bool isActive() {
    return status == 'Active';
  }
}
