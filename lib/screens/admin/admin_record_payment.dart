import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../services/api_service.dart';

class AdminRecordPayment extends StatefulWidget {
  const AdminRecordPayment({super.key});

  @override
  State<AdminRecordPayment> createState() => _AdminRecordPaymentState();
}

class _AdminRecordPaymentState extends State<AdminRecordPayment> {
  final _searchController = TextEditingController();
  final _phoneController = TextEditingController();

  List<dynamic> _loans = [];
  dynamic _selectedLoan;
  String? _selectedProvider; // 'mtn' or 'airtel'

  bool _isSearching = false;
  bool _isProcessing = false;
  bool _isLoadingMethods = true;

  // Payment methods from API (for id lookup)
  List<dynamic> _apiMethods = [];

  Timer? _debounce;

  final _fmt = NumberFormat.currency(symbol: 'UGX ', decimalDigits: 0);

  final List<Map<String, dynamic>> _providers = [
    {'code': 'mtn', 'name': 'MTN Mobile Money', 'icon': LucideIcons.smartphone},
    {'code': 'airtel', 'name': 'Airtel Money', 'icon': LucideIcons.smartphone},
  ];

  @override
  void initState() {
    super.initState();
    _loadCachedData();
    _loadPaymentMethods(silent: true);
    _searchLoans('');
  }

  void _loadCachedData() {
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
    if (dataCache.paymentMethods.isNotEmpty) {
      _apiMethods = dataCache.paymentMethods;
      _isLoadingMethods = false;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _phoneController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _loadPaymentMethods({bool silent = false}) async {
    try {
      final token = Provider.of<AuthProvider>(context, listen: false).token!;
      final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
      await dataCache.refreshPaymentMethods(token);
      if (mounted) setState(() { _apiMethods = dataCache.paymentMethods; });
    } catch (e) {
      if (mounted) setState(() => _isLoadingMethods = false);
    }
  }

  Future<void> _searchLoans(String query) async {
    setState(() => _isSearching = true);
    try {
      final token = Provider.of<AuthProvider>(context, listen: false).token!;
      final results = await ApiService.getLoansForPayment(token, search: query);
      if (mounted) setState(() { _loans = results; _isSearching = false; });
    } catch (e) {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _searchLoans(val));
  }

  // Find the payment method ID that matches the selected provider code
  int? _getMethodId() {
    if (_selectedProvider == null || _apiMethods.isEmpty) return null;
    final match = _apiMethods.firstWhere(
      (m) => (m['provider_code']?.toString().toLowerCase() ?? '').contains(_selectedProvider!) ||
             (m['name']?.toString().toLowerCase() ?? '').contains(_selectedProvider!),
      orElse: () => _apiMethods.first,
    );
    return match['id'] as int?;
  }

  Future<void> _initiatePayment() async {
    if (_selectedLoan == null) {
      _snack('Please select a loan first', error: true); return;
    }
    if (_selectedProvider == null) {
      _snack('Please select a payment provider', error: true); return;
    }
    if (_phoneController.text.trim().isEmpty) {
      _snack('Please enter the phone number', error: true); return;
    }

    final methodId = _getMethodId();
    if (methodId == null) {
      _snack('Payment method not available', error: true); return;
    }

    final outstanding = double.tryParse(
      _selectedLoan['outstanding_balance']?.toString() ?? '0') ?? 0;
    if (outstanding < 1000) {
      _snack('Outstanding balance too low', error: true); return;
    }

    setState(() => _isProcessing = true);

    try {
      final token = Provider.of<AuthProvider>(context, listen: false).token!;

      final result = await ApiService.initiatePayment(
        token: token,
        loanId: _selectedLoan['id'],
        amount: outstanding,
        phoneNumber: _phoneController.text.trim(),
        paymentMethodId: methodId,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        _showSuccessSheet(result, outstanding);
      } else {
        throw Exception(result['message'] ?? 'Payment initiation failed');
      }
    } catch (e) {
      if (mounted) {
        _snack(e.toString().replaceAll('Exception: ', ''), error: true);
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _payStation(BuildContext ctx) async {
    final stationId = _selectedLoan['station_id'] is int
        ? _selectedLoan['station_id']
        : int.tryParse(_selectedLoan['station_id']?.toString() ?? '');
    if (stationId == null) return;

    final stationMomo = (_selectedLoan['station_momo'] ?? '').toString().trim();
    final stationProvider = (_selectedLoan['station_momo_provider'] ?? '').toString().trim();
    final hasMomo = stationMomo.isNotEmpty;

    final amountCtrl = TextEditingController(
      text: _selectedLoan['amount']?.toString() ?? '',
    );
    final notesCtrl = TextEditingController();
    bool confirmed = false;

    showModalBottomSheet(
      context: ctx,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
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
                  Text(_selectedLoan['station_name'] ?? 'Unknown Station',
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
                  _detailRow('Rider', _selectedLoan['rider_name'] ?? ''),
                  const SizedBox(height: 6),
                  _detailRow('Loan', _selectedLoan['loan_number'] ?? ''),
                  const SizedBox(height: 6),
                  _detailRow('Loan Amount', _fmt.format(
                      double.tryParse(_selectedLoan['amount']?.toString() ?? '0') ?? 0)),
                ]),
              ),
              const SizedBox(height: 12),

              // ── MoMo payout info ──────────────────────────
              if (hasMomo) ...[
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
              ] else ...[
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
                  labelText: 'Notes',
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
                  onPressed: (_isProcessing || !confirmed) ? null : () async {
                    final amt = double.tryParse(amountCtrl.text.trim());
                    if (amt == null || amt <= 0) {
                      _snack('Enter a valid amount', error: true);
                      return;
                    }
                    setSheetState(() => _isProcessing = true);
                    try {
                      final token = Provider.of<AuthProvider>(context, listen: false).token!;
                      final result = await ApiService.payFuelStation(
                        token: token,
                        loanId: _selectedLoan['id'] ?? _selectedLoan['loan_id'],
                        stationId: stationId,
                        amount: amt,
                        notes: notesCtrl.text.trim(),
                      );
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        _snack(result['message'] ?? 'Station payment recorded');
                      }
                    } catch (e) {
                      setSheetState(() => _isProcessing = false);
                      _snack(e.toString().replaceAll('Exception: ', ''), error: true);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: confirmed ? Colors.black87 : Colors.grey.shade300,
                    foregroundColor: confirmed ? Colors.white : Colors.grey.shade500,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: confirmed ? 2 : 0,
                  ),
                  child: _isProcessing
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? Colors.red.shade700 : Colors.green.shade700,
    ));
  }

  void _showSuccessSheet(Map<String, dynamic> result, double amount) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isDismissible: false,
      isScrollControlled: true,
      builder: (ctx) {
        final bottomPad = MediaQuery.of(ctx).padding.bottom;
        return Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.fromLTRB(24, 12, 24, bottomPad + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 24),
            Container(
              width: 64, height: 64,
              decoration: BoxDecoration(color: Colors.green.shade50, shape: BoxShape.circle),
              child: Icon(LucideIcons.checkCircle, color: Colors.green.shade600, size: 32),
            ),
            const SizedBox(height: 16),
            const Text('Payment Initiated!',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
            const SizedBox(height: 8),
            Text(
              result['message'] ?? 'STK push sent. Rider should enter their PIN to complete.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(children: [
                _detailRow('Rider', _selectedLoan['rider_name'] ?? ''),
                const SizedBox(height: 8),
                _detailRow('Loan', _selectedLoan['loan_number'] ?? ''),
                const SizedBox(height: 8),
                _detailRow('Amount', _fmt.format(amount)),
                const SizedBox(height: 8),
                _detailRow('Phone', _phoneController.text.trim()),
                const SizedBox(height: 8),
                _detailRow('Reference', result['data']?['payment_reference'] ?? result['transaction_id'] ?? 'N/A'),
              ]),
            ),
            const SizedBox(height: 8),
            Text('The rider will receive a PIN prompt on their phone.',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context); // close sheet
                  setState(() {
                    _selectedLoan = null;
                    _phoneController.clear();
                    _selectedProvider = null;
                    _isProcessing = false;
                  });
                  _searchLoans('');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black87,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text('Done', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              ),
            ),
          ],
        ),
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
        Flexible(
          child: Text(value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.black87),
              overflow: TextOverflow.ellipsis),
        ),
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
          onPressed: _isProcessing
              ? null
              : () => Navigator.pushReplacementNamed(context, '/admin/dashboard'),
        ),
        title: const Text('Record Payment',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.black87)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header card ──────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(LucideIcons.creditCard, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Admin Payment Entry',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      SizedBox(height: 4),
                      Text('Initiate mobile money payment on behalf of a rider',
                          style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Step 1: Find loan ────────────────────────────────
            _sectionCard(
              step: '1',
              title: 'FIND RIDER LOAN',
              icon: LucideIcons.search,
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    decoration: InputDecoration(
                      hintText: 'Search by rider name, phone or loan number...',
                      prefixIcon: _isSearching
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(width: 16, height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black54)),
                            )
                          : const Icon(LucideIcons.search, size: 18),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Colors.black87, width: 2)),
                      filled: true, fillColor: Colors.grey.shade50,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_loans.isEmpty && !_isSearching)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text('No active loans found',
                          style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
                    )
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _loans.length,
                      separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey.shade100),
                      itemBuilder: (_, i) {
                        final loan = _loans[i];
                        final isSelected = _selectedLoan != null && _selectedLoan['id'] == loan['id'];
                        final outstanding = double.tryParse(loan['outstanding_balance']?.toString() ?? '0') ?? 0;
                        final status = (loan['status'] ?? '').toString();

                        return InkWell(
                          onTap: () => setState(() {
                            _selectedLoan = loan;
                            // Pre-fill phone with rider's phone
                            if (_phoneController.text.isEmpty) {
                              _phoneController.text = loan['rider_phone'] ?? '';
                            }
                          }),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: isSelected ? Colors.black87.withOpacity(0.06) : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                              border: isSelected ? Border.all(color: Colors.black87.withOpacity(0.3)) : null,
                            ),
                            child: Row(children: [
                              Container(
                                width: 40, height: 40,
                                decoration: BoxDecoration(
                                  color: isSelected ? Colors.black87 : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Center(
                                  child: Text(
                                    (loan['rider_name'] as String? ?? '?').substring(0, 1).toUpperCase(),
                                    style: TextStyle(
                                      color: isSelected ? Colors.white : Colors.black54,
                                      fontWeight: FontWeight.bold, fontSize: 16,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(loan['rider_name'] ?? 'Unknown',
                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.black87)),
                                    Text('${loan['loan_number']} • ${loan['rider_phone'] ?? ''}',
                                        style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(_fmt.format(outstanding),
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87)),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: _statusColor(status).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(status,
                                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: _statusColor(status))),
                                  ),
                                ],
                              ),
                              if (isSelected) ...[
                                const SizedBox(width: 8),
                                const Icon(LucideIcons.checkCircle, size: 16, color: Colors.black87),
                              ],
                            ]),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Step 2: Selected loan summary ────────────────────
            if (_selectedLoan != null) ...[
              _sectionCard(
                step: '2',
                title: 'LOAN SUMMARY',
                icon: LucideIcons.fileText,
                child: Column(children: [
                  _infoRow('Rider', _selectedLoan['rider_name'] ?? ''),
                  _infoRow('Loan #', _selectedLoan['loan_number'] ?? ''),
                  _infoRow('Outstanding',
                      _fmt.format(double.tryParse(_selectedLoan['outstanding_balance']?.toString() ?? '0') ?? 0)),
                  _infoRow('Status', (_selectedLoan['status'] ?? '').toString().toUpperCase()),
                ]),
              ),
              const SizedBox(height: 16),

              // ── Step 3: Payment method ───────────────────────
              _sectionCard(
                step: '3',
                title: 'PAYMENT METHOD',
                icon: LucideIcons.smartphone,
                child: Column(
                  children: _providers.map((p) {
                    final isSelected = _selectedProvider == p['code'];
                    return GestureDetector(
                      onTap: () => setState(() => _selectedProvider = p['code'] as String),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isSelected ? Colors.black87.withOpacity(0.06) : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? Colors.black87 : Colors.grey.shade200,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Row(children: [
                          Container(
                            width: 40, height: 40,
                            decoration: BoxDecoration(
                              color: isSelected ? Colors.black87 : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(p['icon'] as IconData,
                                color: isSelected ? Colors.white : Colors.black54, size: 20),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(p['name'] as String,
                                style: TextStyle(
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  fontSize: 14,
                                  color: Colors.black87,
                                )),
                          ),
                          if (isSelected)
                            const Icon(LucideIcons.checkCircle, size: 18, color: Colors.black87),
                        ]),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),

              // ── Step 4: Phone number ─────────────────────────
              _sectionCard(
                step: '4',
                title: 'PHONE NUMBER',
                icon: LucideIcons.phone,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Enter the mobile money number to charge',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      style: const TextStyle(fontSize: 15, color: Colors.black87),
                      decoration: InputDecoration(
                        hintText: 'e.g. 0771234567',
                        prefixIcon: const Icon(LucideIcons.phone, size: 18),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey.shade300)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey.shade300)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.black87, width: 2)),
                        filled: true, fillColor: Colors.grey.shade50,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // How it works
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.black87.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(LucideIcons.info, size: 14, color: Colors.black87),
                            ),
                            const SizedBox(width: 8),
                            const Text('How it works',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.black87)),
                          ]),
                          const SizedBox(height: 10),
                          _step('1', 'Rider receives an STK push on their phone'),
                          _step('2', 'Rider enters their mobile money PIN'),
                          _step('3', 'Payment is processed and loan updated'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Step 5: Pay Station (optional) ──────────────
              if (_selectedLoan['station_id'] != null &&
                  _selectedLoan['station_name'] != null) ...[
                _sectionCard(
                  step: '5',
                  title: 'PAY STATION',
                  icon: LucideIcons.fuel,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(LucideIcons.fuel, color: Colors.blue.shade600, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Record payment to fuel station',
                                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                              const SizedBox(height: 2),
                              Text(_selectedLoan['station_name'] ?? '',
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.black87)),
                            ],
                          ),
                        ),
                      ]),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => _payStation(context),
                          icon: const Icon(LucideIcons.send, size: 16),
                          label: const Text('PAY STATION', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.black87,
                            side: const BorderSide(color: Colors.black87),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // ── Pay button ───────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: _isProcessing ? null : _initiatePayment,
                  icon: _isProcessing
                      ? const SizedBox(width: 18, height: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(LucideIcons.send, size: 18),
                  label: Text(
                    _isProcessing ? 'Sending STK Push...' : 'SEND PAYMENT REQUEST',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black87,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 2,
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ],
        ),
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────
  Widget _sectionCard({
    required String step,
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16)),
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(children: [
              Container(
                width: 24, height: 24,
                decoration: const BoxDecoration(color: Colors.black87, shape: BoxShape.circle),
                child: Center(child: Text(step,
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold))),
              ),
              const SizedBox(width: 10),
              Icon(icon, size: 16, color: Colors.black87),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.black87, letterSpacing: 0.5)),
            ]),
          ),
          Padding(padding: const EdgeInsets.all(16), child: child),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87),
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  Widget _step(String num, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20, height: 20,
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Center(
              child: Text(num,
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600, height: 1.5)),
          ),
        ],
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'active': return Colors.green;
      case 'overdue': return Colors.red;
      case 'fuelled': return Colors.blue;
      case 'disbursed': return Colors.indigo;
      default: return Colors.grey;
    }
  }
}
