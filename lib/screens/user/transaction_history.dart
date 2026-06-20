import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../services/badge_state_service.dart';
import '../../widgets/bottom_nav.dart';

class TransactionHistory extends StatefulWidget {
  const TransactionHistory({super.key});

  @override
  State<TransactionHistory> createState() => _TransactionHistoryState();
}

class _TransactionHistoryState extends State<TransactionHistory> {
  List<dynamic> _loans = [];
  List<dynamic> _payments = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCachedData();
    _markHistorySeen();
    _fetchData(silent: true);
  }

  void _loadCachedData() {
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
    if (dataCache.loans.isNotEmpty || dataCache.paymentHistory.isNotEmpty) {
      setState(() {
        _loans = List.from(dataCache.loans);
        _payments = List.from(dataCache.paymentHistory);
      });
    }
  }

  Future<void> _markHistorySeen() async {
    final userId = Provider.of<AuthProvider>(
      context,
      listen: false,
    ).user?.userId;
    if (userId != null) {
      await BadgeStateService.markHistorySeen(userId);
    }
  }

  Future<void> _fetchData({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _error = null;
      });
    }
    try {
      final token = Provider.of<AuthProvider>(context, listen: false).token!;
      final dataCache = Provider.of<DataCacheProvider>(context, listen: false);

      await Future.wait([
        dataCache.refreshLoans(token),
        dataCache.refreshPaymentHistory(token),
      ]);

      if (mounted) {
        setState(() {
          _loans = List.from(dataCache.loans);
          _payments = List.from(dataCache.paymentHistory);
        });
      }
    } catch (e) {
      if (mounted && !silent)
        setState(() {
          _error = e.toString().replaceAll('Exception: ', '');
        });
    }
  }

  String _fmt(double v) =>
      NumberFormat.currency(symbol: 'UGX ', decimalDigits: 0).format(v);

  @override
  Widget build(BuildContext context) {
    // Build combined timeline from loans + payments
    final List<Map<String, dynamic>> items = [];

    for (final loan in _loans) {
      items.add({
        'type': 'loan',
        'date': DateTime.tryParse(loan['created_at'] ?? '') ?? DateTime.now(),
        'data': loan,
      });
    }
    for (final payment in _payments) {
      items.add({
        'type': 'payment',
        'date':
            DateTime.tryParse(
              payment['payment_date'] ?? payment['created_at'] ?? '',
            ) ??
            DateTime.now(),
        'data': payment,
      });
    }

    // Sort newest first
    items.sort(
      (a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime),
    );

    // Stats
    final totalBorrowed = _loans.fold<double>(
      0,
      (s, l) => s + (double.tryParse(l['amount']?.toString() ?? '0') ?? 0),
    );
    final totalPaid = _payments
        .where((p) => p['status'] == 'completed')
        .fold<double>(
          0,
          (s, p) => s + (double.tryParse(p['amount']?.toString() ?? '0') ?? 0),
        );

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(LucideIcons.chevronLeft, color: Colors.black87),
        ),
        title: const Text(
          'Transaction History',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        centerTitle: false,
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 80),
            child: _error != null
                ? _buildError()
                : items.isEmpty
                ? _buildEmpty()
                : RefreshIndicator(
                    onRefresh: _fetchData,
                    color: Colors.black87,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Column(
                        children: [
                          // ── Summary card ──────────────────────
                          Container(
                            margin: const EdgeInsets.all(16),
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.black87,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.18),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Summary',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        '${items.length} records',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _summaryItem(
                                        'Total Borrowed',
                                        _fmt(totalBorrowed),
                                        LucideIcons.arrowDownCircle,
                                      ),
                                    ),
                                    Container(
                                      width: 1,
                                      height: 40,
                                      color: Colors.white.withOpacity(0.2),
                                    ),
                                    Expanded(
                                      child: _summaryItem(
                                        'Total Paid',
                                        _fmt(totalPaid),
                                        LucideIcons.arrowUpCircle,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          // ── Timeline ──────────────────────────
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Recent Activity',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.grey.shade800,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ...items.map(
                                  (item) => item['type'] == 'loan'
                                      ? _loanCard(item['data'], item['date'])
                                      : _paymentCard(
                                          item['data'],
                                          item['date'],
                                        ),
                                ),
                                const SizedBox(height: 8),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
          const Align(
            alignment: Alignment.bottomCenter,
            child: BottomNav(active: 'history'),
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 22),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.7)),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _loanCard(Map<String, dynamic> loan, DateTime date) {
    final amount = double.tryParse(loan['amount']?.toString() ?? '0') ?? 0;
    final status = (loan['status'] ?? 'pending').toString().toLowerCase();
    final loanNum = loan['loan_number'] ?? 'N/A';

    Color statusColor;
    switch (status) {
      case 'approved':
        statusColor = Colors.green;
        break;
      case 'pending':
        statusColor = Colors.orange;
        break;
      case 'paid':
        statusColor = Colors.teal;
        break;
      case 'rejected':
        statusColor = Colors.red;
        break;
      case 'active':
        statusColor = Colors.blue;
        break;
      default:
        statusColor = Colors.grey;
    }

    return GestureDetector(
      onTap: () => _showDetail(
        icon: LucideIcons.fuel,
        iconBg: const Color(0xFFF3F3F3),
        iconColor: Colors.black87,
        title: 'Fuel Loan',
        amount: _fmt(amount),
        amountColor: Colors.black87,
        date: date,
        details: {
          'Loan Number': loanNum,
          'Amount': _fmt(amount),
          'Status': status.toUpperCase(),
          'Date': DateFormat('MMM dd, yyyy').format(date),
        },
        statusColor: statusColor,
        statusLabel: status.toUpperCase(),
      ),
      child: _card(
        icon: LucideIcons.fuel,
        iconBg: const Color(0xFFF3F3F3),
        iconColor: Colors.black87,
        title: 'Fuel Loan',
        subtitle: loanNum,
        amount: _fmt(amount),
        amountColor: Colors.black87,
        date: date,
        statusColor: statusColor,
        statusLabel: status.toUpperCase(),
      ),
    );
  }

  Widget _paymentCard(Map<String, dynamic> payment, DateTime date) {
    final amount = double.tryParse(payment['amount']?.toString() ?? '0') ?? 0;
    final status = (payment['status'] ?? 'pending').toString().toLowerCase();
    final ref =
        payment['transaction_id'] ?? payment['payment_reference'] ?? 'N/A';
    final method = payment['payment_method'] ?? '';

    Color statusColor;
    switch (status) {
      case 'completed':
        statusColor = Colors.green;
        break;
      case 'failed':
        statusColor = Colors.red;
        break;
      default:
        statusColor = Colors.orange;
    }

    return GestureDetector(
      onTap: () => _showDetail(
        icon: LucideIcons.creditCard,
        iconBg: const Color(0xFFF3F3F3),
        iconColor: Colors.black87,
        title: 'Loan Repayment',
        amount: '-${_fmt(amount)}',
        amountColor: Colors.black87,
        date: date,
        details: {
          'Reference': ref,
          'Amount': _fmt(amount),
          'Method': method.isNotEmpty ? method : 'Mobile Money',
          'Status': status.toUpperCase(),
          'Date': DateFormat('MMM dd, yyyy').format(date),
        },
        statusColor: statusColor,
        statusLabel: status.toUpperCase(),
      ),
      child: _card(
        icon: LucideIcons.creditCard,
        iconBg: const Color(0xFFF3F3F3),
        iconColor: Colors.black87,
        title: 'Loan Repayment',
        subtitle: ref,
        amount: '-${_fmt(amount)}',
        amountColor: Colors.black87,
        date: date,
        statusColor: statusColor,
        statusLabel: status.toUpperCase(),
      ),
    );
  }

  Widget _card({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String amount,
    required Color amountColor,
    required DateTime date,
    required Color statusColor,
    required String statusLabel,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDEDED)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        statusLabel,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 8),
                Text(
                  DateFormat('MMM dd, yyyy').format(date),
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                amount,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: amountColor,
                ),
              ),
              const SizedBox(height: 12),
              Icon(
                LucideIcons.chevronRight,
                size: 16,
                color: Colors.grey.shade400,
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showDetail({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String amount,
    required Color amountColor,
    required DateTime date,
    required Map<String, String> details,
    required Color statusColor,
    required String statusLabel,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(icon, color: iconColor, size: 26),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              amount,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: amountColor,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: details.entries
                    .map(
                      (e) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              e.key,
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              e.value,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black87,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Close',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                LucideIcons.receipt,
                size: 36,
                color: Colors.grey.shade400,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'No Transactions Yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your loan and payment history will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade500,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(LucideIcons.alertCircle, size: 48, color: Colors.red.shade400),
            const SizedBox(height: 16),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _fetchData,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black87,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
