import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../services/api_service.dart';

class AdminFueledRiders extends StatefulWidget {
  const AdminFueledRiders({super.key});

  @override
  State<AdminFueledRiders> createState() => _AdminFueledRidersState();
}

class _AdminFueledRidersState extends State<AdminFueledRiders> {
  List<dynamic> _fueledLoans = [];
  List<dynamic> _filtered = [];
  String? _error;
  final _searchController = TextEditingController();
  Timer? _refreshTimer;

  final _fmt = NumberFormat.currency(symbol: 'UGX ', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    // Load from cache immediately — no spinner
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
    if (dataCache.fueledLoans.isNotEmpty) {
      _fueledLoans = dataCache.fueledLoans;
      _filtered = _fueledLoans;
    }
    // Then refresh in background
    _fetch(silent: true);
    // Auto-refresh every 30s (fueled status changes when riders get fuel)
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) => _fetch(silent: true));
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetch({bool silent = false}) async {
    try {
      final token = Provider.of<AuthProvider>(context, listen: false).token!;
      final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
      await dataCache.refreshFueledLoans(token);
      if (mounted) {
        setState(() {
          _fueledLoans = dataCache.fueledLoans;
          _filtered = _applySearch(_searchController.text, _fueledLoans);
          _error = null;
        });
      }
    } catch (e) {
      if (mounted && !silent) setState(() => _error = e.toString());
    }
  }

  List<dynamic> _applySearch(String q, List<dynamic> source) {
    if (q.isEmpty) return source;
    final search = q.toLowerCase();
    return source.where((l) {
      return (l['rider_name'] ?? '').toString().toLowerCase().contains(search) ||
             (l['loan_number'] ?? '').toString().toLowerCase().contains(search) ||
             (l['station_name'] ?? '').toString().toLowerCase().contains(search) ||
             (l['rider_phone'] ?? '').toString().toLowerCase().contains(search);
    }).toList();
  }

  void _filter(String q) => setState(() => _filtered = _applySearch(q, _fueledLoans));

  void _payStation(dynamic loan) {
    final stationId = loan['station_id'] is int
        ? loan['station_id']
        : int.tryParse(loan['station_id']?.toString() ?? '');
    if (stationId == null) {
      _snack('No station assigned to this loan', error: true);
      return;
    }

    final stationMomo = (loan['station_momo'] ?? '').toString().trim();
    final stationProvider = (loan['station_momo_provider'] ?? '').toString().trim();
    final hasMomo = stationMomo.isNotEmpty;

    final amountCtrl = TextEditingController(
      text: loan['amount']?.toString() ?? '',
    );
    final notesCtrl = TextEditingController();
    bool isProcessing = false;
    bool confirmed = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 36),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // drag handle
                  Center(
                    child: Container(width: 40, height: 4,
                      decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
                  ),
                  const SizedBox(height: 24),
                  // Icon + title
                  Center(
                    child: Column(children: [
                      Container(
                        width: 56, height: 56,
                        decoration: BoxDecoration(color: Colors.blue.shade50, shape: BoxShape.circle),
                        child: Icon(LucideIcons.fuel, color: Colors.blue.shade600, size: 28),
                      ),
                      const SizedBox(height: 16),
                      const Text('Pay Fuel Station',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                      const SizedBox(height: 4),
                      Text(loan['station_name'] ?? 'Unknown Station',
                          style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                    ]),
                  ),
                  const SizedBox(height: 20),

                  // ── Loan details card ─────────────────────────
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(children: [
                      _modalRow('Rider', loan['rider_name'] ?? ''),
                      const SizedBox(height: 6),
                      _modalRow('Loan', loan['loan_number'] ?? ''),
                      const SizedBox(height: 6),
                      _modalRow('Loan Amount', _fmt.format(
                          double.tryParse(loan['amount']?.toString() ?? '0') ?? 0)),
                    ]),
                  ),
                  const SizedBox(height: 12),

                  // ── MoMo payout info ──────────────────────────
                  if (hasMomo) ...
                    [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.green.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Icon(LucideIcons.smartphone, size: 15, color: Colors.green.shade700),
                              const SizedBox(width: 8),
                              Text('Mobile Money Payout',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
                                      color: Colors.green.shade800)),
                            ]),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('MoMo Number',
                                    style: TextStyle(fontSize: 12, color: Colors.green.shade700)),
                                Text(stationMomo,
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold,
                                        color: Colors.green.shade900)),
                              ],
                            ),
                            if (stationProvider.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Provider',
                                      style: TextStyle(fontSize: 12, color: Colors.green.shade700)),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade100,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      stationProvider.toUpperCase(),
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold,
                                          color: Colors.green.shade800),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ]
                  else ...
                    [
                      // Warning — no MoMo number
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.amber.shade300),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(LucideIcons.alertTriangle, size: 18, color: Colors.amber.shade700),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('No MoMo Number Registered',
                                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold,
                                          color: Colors.amber.shade800)),
                                  const SizedBox(height: 4),
                                  Text(
                                    'This station has no mobile money number on file. The payment will be recorded as manual — you must pay the station directly.',
                                    style: TextStyle(fontSize: 12, color: Colors.amber.shade900, height: 1.4),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                  // ── Amount field ──────────────────────────────
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(fontSize: 15, color: Colors.black87),
                    decoration: InputDecoration(
                      labelText: 'Amount to pay station (UGX)',
                      prefixIcon: const Icon(LucideIcons.dollarSign, size: 18),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Colors.black87, width: 2)),
                      filled: true, fillColor: Colors.grey.shade50,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── Notes field ───────────────────────────────
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    style: const TextStyle(fontSize: 15, color: Colors.black87),
                    decoration: InputDecoration(
                      hintText: 'Payment notes (optional)',
                      prefixIcon: const Icon(LucideIcons.fileText, size: 18),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Colors.black87, width: 2)),
                      filled: true, fillColor: Colors.grey.shade50,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Confirmation checkbox ─────────────────────
                  GestureDetector(
                    onTap: () => setSheetState(() => confirmed = !confirmed),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: confirmed ? Colors.black87.withOpacity(0.05) : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: confirmed ? Colors.black87 : Colors.grey.shade300,
                          width: confirmed ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 22, height: 22,
                            decoration: BoxDecoration(
                              color: confirmed ? Colors.black87 : Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: confirmed ? Colors.black87 : Colors.grey.shade400,
                              ),
                            ),
                            child: confirmed
                                ? const Icon(Icons.check, color: Colors.white, size: 14)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              hasMomo
                                  ? 'I confirm sending UGX to $stationMomo (${stationProvider.toUpperCase()})'
                                  : 'I confirm recording this as a manual station payment',
                              style: TextStyle(
                                fontSize: 12,
                                color: confirmed ? Colors.black87 : Colors.grey.shade600,
                                fontWeight: confirmed ? FontWeight.w600 : FontWeight.normal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Submit button ─────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: (isProcessing || !confirmed) ? null : () async {
                        final amt = double.tryParse(amountCtrl.text.trim());
                        if (amt == null || amt <= 0) {
                          _snack('Enter a valid amount', error: true);
                          return;
                        }
                        setSheetState(() => isProcessing = true);
                        try {
                          final token = Provider.of<AuthProvider>(context, listen: false).token!;
                          final result = await ApiService.payFuelStation(
                            token: token,
                            loanId: loan['id'] ?? loan['loan_id'],
                            stationId: stationId,
                            amount: amt,
                            notes: notesCtrl.text.trim(),
                          );
                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                            _snack(result['message'] ?? 'Station payment recorded');
                            _fetch();
                          }
                        } catch (e) {
                          setSheetState(() => isProcessing = false);
                          _snack(e.toString().replaceAll('Exception: ', ''), error: true);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: confirmed ? Colors.black87 : Colors.grey.shade300,
                        foregroundColor: confirmed ? Colors.white : Colors.grey.shade500,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: confirmed ? 2 : 0,
                      ),
                      child: isProcessing
                          ? const SizedBox(width: 18, height: 18,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text(
                              hasMomo ? 'SEND MOBILE MONEY' : 'RECORD MANUAL PAYMENT',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? Colors.red.shade700 : Colors.green.shade700,
    ));
  }

  Widget _modalRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: Colors.black87)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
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
        title: const Text('Fueled Riders',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.black87)),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.refreshCw, size: 18, color: Colors.black54),
            onPressed: _fetch,
          ),
        ],
      ),
      body: _error != null
              ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(LucideIcons.alertCircle, color: Colors.red, size: 48),
                  const SizedBox(height: 16),
                  Text(_error!, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton(onPressed: _fetch, child: const Text('Retry')),
                ]))
              : RefreshIndicator(
                  onRefresh: _fetch,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Column(
                      children: [
                        // Header summary
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.all(16),
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.black87,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 15, offset: const Offset(0, 8))],
                          ),
                          child: Row(children: [
                            Expanded(child: Column(children: [
                              Icon(LucideIcons.fuel, color: Colors.white, size: 24),
                              const SizedBox(height: 8),
                              Text('Fueled Riders', style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.8))),
                              const SizedBox(height: 4),
                              Text('${_filtered.length}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                            ])),
                            Container(width: 1, height: 40, color: Colors.white.withValues(alpha: 0.3)),
                            Expanded(child: Column(children: [
                              Icon(LucideIcons.dollarSign, color: Colors.white, size: 24),
                              const SizedBox(height: 8),
                              Text('Total Fuel', style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.8))),
                              const SizedBox(height: 4),
                              Text(
                                _fmt.format(_filtered.fold<double>(0, (s, l) =>
                                    s + (double.tryParse(l['amount']?.toString() ?? '0') ?? 0))),
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ])),
                          ]),
                        ),
                        // Search
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: TextField(
                            controller: _searchController,
                            onChanged: _filter,
                            decoration: InputDecoration(
                              hintText: 'Search by rider, loan or station...',
                              prefixIcon: const Icon(LucideIcons.search, size: 18),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey.shade300)),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey.shade300)),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: Colors.black87, width: 2)),
                              filled: true, fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (_filtered.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(children: [
                              Icon(LucideIcons.fuel, size: 60, color: Colors.grey.shade300),
                              const SizedBox(height: 16),
                              Text('No fueled riders found', style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
                            ]),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              children: _filtered.map((l) => _buildCard(l)).toList(),
                            ),
                          ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildCard(dynamic loan) {
    final status = (loan['status'] ?? '').toString().toLowerCase();
    final amount = double.tryParse(loan['amount']?.toString() ?? '0') ?? 0;
    final outstanding = double.tryParse(loan['outstanding_balance']?.toString() ?? '0') ?? 0;
    final rider = loan['rider_name']?.toString() ?? 'Unknown';
    final station = loan['station_name']?.toString() ?? 'N/A';
    final loanNum = loan['loan_number']?.toString() ?? '';
    final riderPhone = loan['rider_phone']?.toString() ?? '';
    final dateStr = loan['fuelled_at'] ?? loan['created_at'] ?? '';
    final stationId = loan['station_id'];

    Color statusColor;
    switch (status) {
      case 'fuelled': statusColor = Colors.blue; break;
      case 'active': statusColor = Colors.teal; break;
      case 'overdue': statusColor = Colors.red; break;
      default: statusColor = Colors.grey;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  (rider.isNotEmpty ? rider[0] : '?').toUpperCase(),
                  style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(rider, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.black87)),
                const SizedBox(height: 2),
                if (loanNum.isNotEmpty)
                  Text('$loanNum • $riderPhone', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(_fmt.format(amount), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87)),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                child: Text(status[0].toUpperCase() + status.substring(1),
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: statusColor)),
              ),
            ]),
          ]),
          const Divider(height: 20),
          // Details row
          Row(children: [
            Icon(LucideIcons.fuel, size: 14, color: Colors.grey.shade500),
            const SizedBox(width: 6),
            Text('Station: ', style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
            Expanded(
              child: Text(station, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black87),
                  overflow: TextOverflow.ellipsis),
            ),
          ]),
          const SizedBox(height: 4),
          if (dateStr.toString().isNotEmpty)
            Row(children: [
              Icon(LucideIcons.calendar, size: 14, color: Colors.grey.shade500),
              const SizedBox(width: 6),
              Text('Fueled: ', style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
              Text(
                dateStr.toString().length >= 10 ? dateStr.toString().substring(0, 10) : dateStr.toString(),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black87),
              ),
            ]),
          if (outstanding > 0) ...[
            const SizedBox(height: 4),
            Row(children: [
              Icon(LucideIcons.creditCard, size: 14, color: Colors.red.shade400),
              const SizedBox(width: 6),
              Text('Outstanding: ', style: TextStyle(fontSize: 12, color: Colors.red.shade400)),
              Text(_fmt.format(outstanding), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.red.shade600)),
            ]),
          ],
          const SizedBox(height: 12),
          // Action buttons
          Row(children: [
            if (stationId != null)
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _payStation(loan),
                  icon: const Icon(LucideIcons.fuel, size: 15),
                  label: const Text('Pay Station', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.black87,
                    side: const BorderSide(color: Colors.black87),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            if (stationId != null) const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pushNamed(context, '/admin/record_payment'),
                icon: const Icon(LucideIcons.wallet, size: 15),
                label: const Text('Collect Payment', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black87,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}
