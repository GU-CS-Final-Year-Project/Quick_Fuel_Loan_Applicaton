class Transaction {
  final int id;
  final DateTime date;
  final double amount;
  final String type; // 'fuel_advance' | 'repayment'
  final String status; // 'received' | 'paid_on_time' | 'pending' | 'late'
  final String? provider;

  Transaction({
    required this.id,
    required this.date,
    required this.amount,
    required this.type,
    required this.status,
    this.provider,
  });
}
