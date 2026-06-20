class BikeAssignment {
  final int assignmentId;
  final int bikeId;
  final int riderId;
  final DateTime assignedAt;
  final DateTime? returnedAt;
  final String status; // 'active', 'returned', 'lost'
  final String? conditionOut;
  final String? conditionIn;
  final int? assignedBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? bikeName;
  final String? riderName;

  BikeAssignment({
    required this.assignmentId,
    required this.bikeId,
    required this.riderId,
    required this.assignedAt,
    this.returnedAt,
    required this.status,
    this.conditionOut,
    this.conditionIn,
    this.assignedBy,
    required this.createdAt,
    required this.updatedAt,
    this.bikeName,
    this.riderName,
  });

  factory BikeAssignment.fromJson(Map<String, dynamic> json) {
    return BikeAssignment(
      assignmentId: json['assignment_id'] is int
          ? json['assignment_id']
          : int.parse(json['assignment_id'].toString()),
      bikeId: json['bike_id'] is int
          ? json['bike_id']
          : int.parse(json['bike_id'].toString()),
      riderId: json['rider_id'] is int
          ? json['rider_id']
          : int.parse(json['rider_id'].toString()),
      assignedAt: json['assigned_at'] is String
          ? DateTime.parse(json['assigned_at'])
          : DateTime.now(),
      returnedAt: json['returned_at'] != null
          ? (json['returned_at'] is String
              ? DateTime.parse(json['returned_at'])
              : null)
          : null,
      status: json['status'] ?? 'active',
      conditionOut: json['condition_out'],
      conditionIn: json['condition_in'],
      assignedBy: json['assigned_by'] is int
          ? json['assigned_by']
          : (json['assigned_by'] != null
              ? int.tryParse(json['assigned_by'].toString())
              : null),
      createdAt: json['created_at'] is String
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      updatedAt: json['updated_at'] is String
          ? DateTime.parse(json['updated_at'])
          : DateTime.now(),
      bikeName: json['bike_name'] ?? json['bike']?['bike_number'],
      riderName: json['rider_name'] ?? json['rider']?['user']?['name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'assignment_id': assignmentId,
      'bike_id': bikeId,
      'rider_id': riderId,
      'assigned_at': assignedAt.toIso8601String(),
      'returned_at': returnedAt?.toIso8601String(),
      'status': status,
      'condition_out': conditionOut,
      'condition_in': conditionIn,
      'assigned_by': assignedBy,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'bike_name': bikeName,
      'rider_name': riderName,
    };
  }

  factory BikeAssignment.fromDb(Map<String, dynamic> json) {
    return BikeAssignment(
      assignmentId: json['assignment_id'],
      bikeId: json['bike_id'],
      riderId: json['rider_id'],
      assignedAt: DateTime.parse(json['assigned_at']),
      returnedAt: json['returned_at'] != null
          ? DateTime.parse(json['returned_at'])
          : null,
      status: json['status'],
      conditionOut: json['condition_out'],
      conditionIn: json['condition_in'],
      assignedBy: json['assigned_by'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      bikeName: json['bike_name'],
      riderName: json['rider_name'],
    );
  }
}
