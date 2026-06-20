class Loan {
  final int loanId;
  final int riderId;
  final int? guarantorId;
  final int? stationId;
  final int? fuelStationUserId;
  final int? loanTypeId;
  final double amount;
  final double interestRate;
  final double? outstandingBalance;
  final double? amountPaid;
  final String? loanNumber;
  final String? reasonForLoan;
  final String? contractPhotoUrl;
  final int? approvedById;
  final String status; // 'pending', 'approved', 'disbursed', 'fuelled', 'active', 'overdue', 'paid', 'defaulted', 'rejected', 'cancelled'
  final DateTime createdAt;
  final DateTime? dueDate;
  final DateTime? approvalDate;
  final DateTime? fuelledAt;
  final String? voucherCode;
  final String? riderName;
  final String? qrToken;
  final String? notes;
  final int? fuelledBy;
  final String? stationName;
  final String? approvedByName;

  Loan({
    required this.loanId,
    required this.riderId,
    this.guarantorId,
    this.stationId,
    this.fuelStationUserId,
    this.loanTypeId,
    required this.amount,
    required this.interestRate,
    this.outstandingBalance,
    this.amountPaid,
    this.loanNumber,
    this.reasonForLoan,
    this.contractPhotoUrl,
    this.approvedById,
    this.status = 'pending',
    required this.createdAt,
    this.dueDate,
    this.approvalDate,
    this.fuelledAt,
    this.voucherCode,
    this.riderName,
    this.qrToken,
    this.notes,
    this.fuelledBy,
    this.stationName,
    this.approvedByName,
  });

  factory Loan.fromJson(Map<String, dynamic> json) {
    // Parse loan ID
    int loanId;
    if (json['loan_id'] != null) {
      loanId = json['loan_id'] is int
          ? json['loan_id']
          : int.tryParse(json['loan_id'].toString()) ?? 0;
    } else if (json['id'] != null) {
      loanId = json['id'] is int
          ? json['id']
          : int.tryParse(json['id'].toString()) ?? 0;
    } else {
      loanId = 0;
    }

    // Parse rider ID
    int riderId = json['rider_id'] is int
        ? json['rider_id']
        : (int.tryParse(json['rider_id']?.toString() ?? '0') ?? 0);

    // Parse amount
    double amount = 0.0;
    if (json['amount'] != null) {
      if (json['amount'] is String) {
        amount = double.tryParse(json['amount']) ?? 0.0;
      } else if (json['amount'] is num) {
        amount = json['amount'].toDouble();
      }
    }

    // Parse interest rate
    double interestRate = 0.0;
    if (json['interest_rate'] != null) {
      if (json['interest_rate'] is String) {
        interestRate = double.tryParse(json['interest_rate']) ?? 0.0;
      } else if (json['interest_rate'] is num) {
        interestRate = json['interest_rate'].toDouble();
      }
    }

    // Parse outstanding balance
    double? outstandingBalance;
    if (json['outstanding_balance'] != null) {
      if (json['outstanding_balance'] is String) {
        outstandingBalance = double.tryParse(json['outstanding_balance']);
      } else if (json['outstanding_balance'] is num) {
        outstandingBalance = json['outstanding_balance'].toDouble();
      }
    }

    // Parse amount paid
    double? amountPaid;
    if (json['amount_paid'] != null) {
      if (json['amount_paid'] is String) {
        amountPaid = double.tryParse(json['amount_paid']);
      } else if (json['amount_paid'] is num) {
        amountPaid = json['amount_paid'].toDouble();
      }
    }

    // Parse dates
    DateTime createdAt;
    try {
      if (json['created_at'] != null) {
        createdAt = json['created_at'] is String
            ? DateTime.parse(json['created_at'])
            : DateTime.now();
      } else {
        createdAt = DateTime.now();
      }
    } catch (e) {
      createdAt = DateTime.now();
    }

    DateTime? dueDate;
    try {
      if (json['due_date'] != null) {
        dueDate = json['due_date'] is String
            ? DateTime.parse(json['due_date'])
            : null;
      }
    } catch (e) {
      dueDate = null;
    }

    DateTime? approvalDate;
    try {
      if (json['approval_date'] != null) {
        approvalDate = json['approval_date'] is String
            ? DateTime.parse(json['approval_date'])
            : null;
      }
    } catch (e) {
      approvalDate = null;
    }

    DateTime? fuelledAt;
    try {
      if (json['fuelled_at'] != null) {
        fuelledAt = json['fuelled_at'] is String
            ? DateTime.parse(json['fuelled_at'])
            : null;
      }
    } catch (e) {
      fuelledAt = null;
    }

    return Loan(
      loanId: loanId,
      riderId: riderId,
      guarantorId: json['guarantor_id'] is int
          ? json['guarantor_id']
          : (json['guarantor_id'] != null
                ? int.tryParse(json['guarantor_id'].toString())
                : null),
      stationId: json['station_id'] is int
          ? json['station_id']
          : (json['station_id'] != null
                ? int.tryParse(json['station_id'].toString())
                : null),
      fuelStationUserId: json['fuel_station_user_id'] is int
          ? json['fuel_station_user_id']
          : (json['fuel_station_user_id'] != null
                ? int.tryParse(json['fuel_station_user_id'].toString())
                : null),
      loanTypeId: json['loan_type_id'] is int
          ? json['loan_type_id']
          : (json['loan_type_id'] != null
                ? int.tryParse(json['loan_type_id'].toString())
                : null),
      amount: amount,
      interestRate: interestRate,
      outstandingBalance: outstandingBalance,
      amountPaid: amountPaid,
      loanNumber: json['loan_number']?.toString(),
      reasonForLoan: json['reason_for_loan'],
      contractPhotoUrl: json['contract_photo_url'],
      approvedById: json['approved_by_id'] is int
          ? json['approved_by_id']
          : (json['approved_by_id'] != null
                ? int.tryParse(json['approved_by_id'].toString())
                : null),
      status: (json['status']?.toString() ?? 'pending').toLowerCase(),
      createdAt: createdAt,
      dueDate: dueDate,
      approvalDate: approvalDate,
      fuelledAt: fuelledAt,
      voucherCode: json['voucher_code']?.toString(),
      riderName: json['rider_name']?.toString() ?? 'Unknown Rider',
      qrToken: json['qr_token']?.toString(),
      notes: json['notes']?.toString(),
      fuelledBy: json['fuelled_by'] is int
          ? json['fuelled_by']
          : (json['fuelled_by'] != null
                ? int.tryParse(json['fuelled_by'].toString())
                : null),
      stationName: json['station_name'],
      approvedByName: json['approved_by_name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'loan_id': loanId,
      'rider_id': riderId,
      'guarantor_id': guarantorId,
      'station_id': stationId,
      'fuel_station_user_id': fuelStationUserId,
      'loan_type_id': loanTypeId,
      'amount': amount,
      'interest_rate': interestRate,
      'outstanding_balance': outstandingBalance,
      'amount_paid': amountPaid,
      'loan_number': loanNumber,
      'reason_for_loan': reasonForLoan,
      'contract_photo_url': contractPhotoUrl,
      'approved_by_id': approvedById,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'due_date': dueDate?.toIso8601String(),
      'approval_date': approvalDate?.toIso8601String(),
      'fuelled_at': fuelledAt?.toIso8601String(),
      'voucher_code': voucherCode,
      'rider_name': riderName,
      'qr_token': qrToken,
      'notes': notes,
      'fuelled_by': fuelledBy,
      'station_name': stationName,
      'approved_by_name': approvedByName,
    };
  }

  factory Loan.fromDb(Map<String, dynamic> json) {
    return Loan(
      loanId: json['loan_id'],
      riderId: json['rider_id'],
      guarantorId: json['guarantor_id'],
      stationId: json['station_id'],
      fuelStationUserId: json['fuel_station_user_id'],
      loanTypeId: json['loan_type_id'],
      amount: json['amount'],
      interestRate: json['interest_rate'] ?? 0.0,
      outstandingBalance: json['outstanding_balance'],
      amountPaid: json['amount_paid'],
      loanNumber: json['loan_number'],
      reasonForLoan: json['reason_for_loan'],
      contractPhotoUrl: json['contract_photo_url'],
      approvedById: json['approved_by_id'],
      status: json['status'],
      createdAt: DateTime.parse(json['created_at']),
      dueDate: json['due_date'] != null ? DateTime.parse(json['due_date']) : null,
      approvalDate: json['approval_date'] != null ? DateTime.parse(json['approval_date']) : null,
      fuelledAt: json['fuelled_at'] != null ? DateTime.parse(json['fuelled_at']) : null,
      voucherCode: json['voucher_code'],
      riderName: json['rider_name'],
      qrToken: json['qr_token'],
      notes: json['notes'],
      fuelledBy: json['fuelled_by'],
      stationName: json['station_name'],
      approvedByName: json['approved_by_name'],
    );
  }

  /// Calculate interest amount
  double getInterestAmount() {
    return (amount * interestRate) / 100;
  }

  /// Calculate total amount (principal + interest)
  double getTotalAmount() {
    return amount + getInterestAmount();
  }

  /// Get days until due date
  int getDaysUntilDue() {
    if (dueDate == null) return 0;
    return dueDate!.difference(DateTime.now()).inDays;
  }

  /// Get days overdue (0 if not overdue)
  int getDaysOverdue() {
    if (dueDate == null || dueDate!.isAfter(DateTime.now())) return 0;
    return DateTime.now().difference(dueDate!).inDays;
  }

  /// Calculate late penalty (2% per day on outstanding balance)
  double calculateLatePenalty() {
    int daysOverdue = getDaysOverdue();
    if (daysOverdue <= 0 || outstandingBalance == null) return 0;
    return (outstandingBalance! * 0.02 * daysOverdue);
  }

  /// Get total amount due including late penalties
  double getTotalAmountDue() {
    if (outstandingBalance == null) return 0;
    return outstandingBalance! + calculateLatePenalty();
  }

  /// Check if loan is overdue
  bool isOverdue() {
    return status == 'active' && getDaysOverdue() > 0;
  }

  /// Check if loan is fully paid
  bool isFullyPaid() {
    if (amountPaid == null) return false;
    return amountPaid! >= getTotalAmount();
  }

  /// Check if loan has late penalty
  bool hasLatePenalty() {
    return calculateLatePenalty() > 0;
  }

  /// Get status badge color
  String getStatusColor() {
    switch (status) {
      case 'pending':
        return '#FFA500'; // Orange
      case 'approved':
        return '#4169E1'; // Blue
      case 'disbursed':
        return '#9370DB'; // Purple
      case 'fuelled':
        return '#32CD32'; // Lime Green
      case 'active':
        return '#00CED1'; // Dark Turquoise
      case 'paid':
        return '#228B22'; // Forest Green
      case 'overdue':
        return '#DC143C'; // Crimson
      case 'defaulted':
        return '#8B0000'; // Dark Red
      case 'rejected':
        return '#696969'; // Dim Gray
      case 'cancelled':
        return '#A9A9A9'; // Dark Gray
      default:
        return '#808080'; // Gray
    }
  }
}
