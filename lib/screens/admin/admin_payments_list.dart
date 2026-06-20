import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../widgets/admin_bottom_nav.dart';

class AdminPaymentsList extends StatefulWidget {
  const AdminPaymentsList({super.key});

  @override
  State<AdminPaymentsList> createState() => _AdminPaymentsListState();
}

class _AdminPaymentsListState extends State<AdminPaymentsList> {
  List<dynamic> _payments = [];
  List<dynamic> _filtered = [];
  String? _error;
  final TextEditingController _searchController = TextEditingController();
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadCachedData();
    _fetch();
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) => _fetch());
  }

  void _loadCachedData() {
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
    if (dataCache.payments.isNotEmpty) {
      _payments = dataCache.payments;
      _filtered = dataCache.payments;
      _error = null;
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    try {
      final token = Provider.of<AuthProvider>(context, listen: false).token!;
      final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
      await dataCache.refreshPayments(token);

      if (mounted) {
        setState(() {
          _payments = dataCache.payments;
          _filtered = dataCache.payments;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); });
    }
  }

  void _filter(String q) {
    setState(() {
      _filtered = _payments.where((p) {
        final ref = (p['transaction_id'] ?? '').toString().toLowerCase();
        final rider = (p['rider_name'] ?? '').toString().toLowerCase();
        final loan = (p['loan_number'] ?? '').toString().toLowerCase();
        final search = q.toLowerCase();
        return ref.contains(search) || rider.contains(search) || loan.contains(search);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final totalAmount = _filtered.fold<double>(0, (sum, p) {
      return sum + (double.tryParse(p['amount']?.toString() ?? '0') ?? 0);
    });

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft, color: Colors.black87),
          onPressed: () => Navigator.pushReplacementNamed(context, '/admin/dashboard'),
        ),
        title: const Text('Payments', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.black87)),
      ),
      body: _error != null
              ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(LucideIcons.alertCircle, color: Colors.red, size: 48),
                  const SizedBox(height: 16),
                  Text(_error!),
                  const SizedBox(height: 16),
                  ElevatedButton(onPressed: _fetch, child: const Text('Retry')),
                ]))
              : RefreshIndicator(
                  onRefresh: _fetch,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Column(
                      children: [
                        // Summary card
                        Container(
                          margin: const EdgeInsets.all(16),
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.black87,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 8))],
                          ),
                          child: Row(
                            children: [
                              Expanded(child: _summaryItem('Total Payments', '${_filtered.length}', LucideIcons.creditCard)),
                              Container(width: 1, height: 40, color: Colors.white.withOpacity(0.3)),
                              Expanded(child: _summaryItem('Total Amount', 'UGX ${_fmt(totalAmount)}', LucideIcons.dollarSign)),
                            ],
                          ),
                        ),
                        // Search
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: TextField(
                            controller: _searchController,
                            onChanged: _filter,
                            decoration: InputDecoration(
                              hintText: 'Search payments...',
                              prefixIcon: const Icon(LucideIcons.search),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.black87)),
                              filled: true, fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (_filtered.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(children: [
                              Icon(LucideIcons.creditCard, size: 60, color: Colors.grey.shade300),
                              const SizedBox(height: 16),
                              Text('No payments found', style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
                            ]),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              children: _filtered.map((p) => _buildCard(p)).toList(),
                            ),
                          ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
      bottomNavigationBar: const AdminBottomNav(active: 'more'),
    );
  }

  Widget _summaryItem(String label, String value, IconData icon) {
    return Column(children: [
      Icon(icon, color: Colors.white, size: 22),
      const SizedBox(height: 8),
      Text(label, style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.8))),
      const SizedBox(height: 4),
      Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white), textAlign: TextAlign.center),
    ]);
  }

  Widget _buildCard(dynamic p) {
    final status = (p['status'] ?? 'pending').toString().toLowerCase();
    final amount = double.tryParse(p['amount']?.toString() ?? '0') ?? 0;
    final rider = p['rider_name']?.toString() ?? 'Unknown';
    final ref = p['transaction_id'] ?? p['id']?.toString() ?? '-';
    final loanNum = p['loan_number']?.toString() ?? '';
    final method = p['payment_method']?.toString() ?? '';
    final date = p['payment_date'] ?? p['created_at'] ?? '';

    Color statusColor;
    switch (status) {
      case 'completed': case 'success': statusColor = Colors.green; break;
      case 'failed':    statusColor = Colors.red; break;
      case 'pending':   statusColor = Colors.orange; break;
      default:          statusColor = Colors.grey;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
            child: const Icon(LucideIcons.creditCard, color: Colors.black87, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(rider, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.black87)),
              const SizedBox(height: 2),
              if (loanNum.isNotEmpty)
                Text('Loan: $loanNum', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
              if (method.isNotEmpty)
                Text(method, style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
              Text('Ref: $ref', style: TextStyle(fontSize: 10, color: Colors.grey.shade400)),
              if (date.toString().isNotEmpty)
                Text(date.toString().length > 10 ? date.toString().substring(0, 10) : date.toString(),
                    style: TextStyle(fontSize: 10, color: Colors.grey.shade400)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('UGX ${_fmt(amount)}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87)),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: Text(status[0].toUpperCase() + status.substring(1),
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: statusColor)),
            ),
          ]),
        ],
      ),
    );
  }

  String _fmt(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}K';
    return v.toStringAsFixed(0);
  }
}
