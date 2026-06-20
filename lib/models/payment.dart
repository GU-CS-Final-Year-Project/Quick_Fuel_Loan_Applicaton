class Payment {
  final int paymentId;
  final int loanId;
  final int? fuelStationId;
  final String? paymentReference;
  final int? paymentMethodId;
  final double amount;
  final double? amountApplied;
  final DateTime paymentDate;
  final String status; // pending, completed, failed, cancelled, refunded
  final String? transactionId;
  final int? processedById;
  final DateTime? processedAt;
  final String? notes;
  final String? paymentDetails;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? loanNumber;
  final String? methodName;
  final String? riderName;

  Payment({
    required this.paymentId,
    required this.loanId,
    this.fuelStationId,
    this.paymentReference,
    this.paymentMethodId,
    required this.amount,
    this.amountApplied,
    required this.paymentDate,
    required this.status,
    this.transactionId,
    this.processedById,
    this.processedAt,
    this.notes,
    this.paymentDetails,
    required this.createdAt,
    required this.updatedAt,
    this.loanNumber,
    this.methodName,
    this.riderName,
  });

  factory Payment.fromJson(Map<String, dynamic> json) {
    return Payment(
      paymentId: json['payment_id'] is int
          ? json['payment_id']
          : (json['id'] is int ? json['id'] : int.parse(json['payment_id']?.toString() ?? json['id'].toString())),
      loanId: json['loan_id'] is int
          ? json['loan_id']
          : int.parse(json['loan_id'].toString()),
      fuelStationId: json['fuel_station_id'] is int
          ? json['fuel_station_id']
          : (json['fuel_station_id'] != null ? int.tryParse(json['fuel_station_id'].toString()) : null),
      paymentReference: json['payment_reference'],
      paymentMethodId: json['payment_method_id'] is int
          ? json['payment_method_id']
          : (json['payment_method_id'] != null ? int.tryParse(json['payment_method_id'].toString()) : null),
      amount: json['amount'] is num
          ? json['amount'].toDouble()
          : double.parse(json['amount'].toString()),
      amountApplied: json['amount_applied'] != null
          ? (json['amount_applied'] is num
              ? json['amount_applied'].toDouble()
              : double.parse(json['amount_applied'].toString()))
          : null,
      paymentDate: json['payment_date'] is String
          ? DateTime.parse(json['payment_date'])
          : DateTime.now(),
      status: json['status'] ?? 'pending',
      transactionId: json['transaction_id'],
      processedById: json['processed_by_id'] is int
          ? json['processed_by_id']
          : (json['processed_by_id'] != null ? int.tryParse(json['processed_by_id'].toString()) : null),
      processedAt: json['processed_at'] != null
          ? (json['processed_at'] is String ? DateTime.parse(json['processed_at']) : null)
          : null,
      notes: json['notes'],
      paymentDetails: json['payment_details'],
      createdAt: json['created_at'] is String
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      updatedAt: json['updated_at'] is String
          ? DateTime.parse(json['updated_at'])
          : DateTime.now(),
      loanNumber: json['loan_number'] ?? json['loan']?['loan_number'],
      methodName: json['method_name'] ?? json['payment_method']?['name'],
      riderName: json['rider_name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'payment_id': paymentId,
      'loan_id': loanId,
      'fuel_station_id': fuelStationId,
      'payment_reference': paymentReference,
      'payment_method_id': paymentMethodId,
      'amount': amount,
      'amount_applied': amountApplied,
      'payment_date': paymentDate.toIso8601String(),
      'status': status,
      'transaction_id': transactionId,
      'processed_by_id': processedById,
      'processed_at': processedAt?.toIso8601String(),
      'notes': notes,
      'payment_details': paymentDetails,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'loan_number': loanNumber,
      'method_name': methodName,
      'rider_name': riderName,
    };
  }

  factory Payment.fromDb(Map<String, dynamic> json) {
    return Payment(
      paymentId: json['payment_id'],
      loanId: json['loan_id'],
      fuelStationId: json['fuel_station_id'],
      paymentReference: json['payment_reference'],
      paymentMethodId: json['payment_method_id'],
      amount: json['amount'],
      amountApplied: json['amount_applied'],
      paymentDate: DateTime.parse(json['payment_date']),
      status: json['status'],
      transactionId: json['transaction_id'],
      processedById: json['processed_by_id'],
      processedAt: json['processed_at'] != null ? DateTime.parse(json['processed_at']) : null,
      notes: json['notes'],
      paymentDetails: json['payment_details'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      loanNumber: json['loan_number'],
      methodName: json['method_name'],
      riderName: json['rider_name'],
    );
  }

  /// Check if payment is completed
  bool isCompleted() {
    return status == 'completed';
  }

  /// Check if payment is pending
  bool isPending() {
    return status == 'pending';
  }

  /// Check if payment failed
  bool isFailed() {
    return status == 'failed';
  }

  /// Get remaining amount to apply
  double getRemainingAmount() {
    if (amountApplied == null) return amount;
    return (amount - amountApplied!).clamp(0, double.infinity);
  }

  /// Get status badge color
  String getStatusColor() {
    switch (status) {
      case 'pending':
        return '#FFA500'; // Orange
      case 'completed':
        return '#228B22'; // Forest Green
      case 'failed':
        return '#DC143C'; // Crimson
      case 'cancelled':
        return '#696969'; // Dim Gray
      case 'refunded':
        return '#4169E1'; // Blue
      default:
        return '#808080'; // Gray
    }
  }
}
