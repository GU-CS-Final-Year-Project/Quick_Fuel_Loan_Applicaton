import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';

class RepaymentScreen extends StatefulWidget {
  const RepaymentScreen({super.key});

  @override
  State<RepaymentScreen> createState() => _RepaymentScreenState();
}

class _RepaymentScreenState extends State<RepaymentScreen> {
  bool _processing = false;
  bool _loading = true;
  String? _selectedProvider;
  final TextEditingController _phoneController = TextEditingController();

  Map<String, dynamic>? _activeLoan;
  String? _error;

  final List<Map<String, dynamic>> _paymentMethods = [
    {'id': 'mtn', 'name': 'MTN Mobile Money', 'provider_code': 'mtn'},
    {'id': 'airtel', 'name': 'Airtel Money', 'provider_code': 'airtel'},
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() { _loading = true; _error = null; });
    try {
      final token = Provider.of<AuthProvider>(context, listen: false).token;
      if (token == null) throw Exception('Not authenticated');
      final loan = await ApiService.getActiveLoanForPayment(token);
      if (mounted) setState(() { _activeLoan = loan; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString().replaceAll('Exception: ', ''); _loading = false; });
    }
  }

  String _fmt(double v) =>
      NumberFormat.currency(symbol: 'UGX ', decimalDigits: 0).format(v);

  Future<void> _initiatePayment() async {
    if (_selectedProvider == null) {
      _snack('Please select a payment method');
      return;
    }
    if (_phoneController.text.isEmpty) {
      _snack('Please enter a phone number');
      return;
    }

    final amount = (_activeLoan?['total_amount_due'] ?? _activeLoan?['outstanding_balance'])?.toDouble() ?? 0.0;
    if (amount < 1000) { _snack('Invalid payment amount'); return; }

    setState(() => _processing = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token!;

      final methods = await ApiService.getPaymentMethods(token);
      final methodsList = List<Map<String, dynamic>>.from(methods.map((m) => Map<String, dynamic>.from(m)));
      final selectedMethod = methodsList.firstWhere(
        (m) => m['provider_code']?.toString().toLowerCase().contains(_selectedProvider!) ?? false,
        orElse: () => methodsList.first,
      );

      final result = await ApiService.initiatePayment(
        token: token,
        loanId: _activeLoan!['id'],
        amount: amount,
        phoneNumber: _phoneController.text,
        paymentMethodId: selectedMethod['id'],
      );

      if (!mounted) return;

      if (result['success'] == true) {
        _showSuccessSheet(result, amount, authProvider);
      } else {
        throw Exception(result['message'] ?? 'Payment initiation failed');
      }
    } catch (e) {
      if (!mounted) return;
      _snack(e.toString().replaceAll('Exception: ', ''), error: true);
      setState(() => _processing = false);
    }
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? Colors.red.shade700 : Colors.black87,
    ));
  }

  void _showSuccessSheet(Map<String, dynamic> result, double amount, AuthProvider authProvider) {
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
              Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              Container(
                width: 64, height: 64,
                decoration: BoxDecoration(color: Colors.green.shade50, shape: BoxShape.circle),
                child: Icon(LucideIcons.checkCircle, color: Colors.green.shade600, size: 32),
              ),
              const SizedBox(height: 16),
              const Text(
                'Payment Initiated!',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 8),
              Text(
                result['message'] ?? 'Check your phone to complete payment.',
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
                  _detailRow('Amount', _fmt(amount)),
                  const SizedBox(height: 8),
                  _detailRow('Reference', result['data']?['payment_reference'] ?? 'N/A'),
                ]),
              ),
              const SizedBox(height: 8),
              Text(
                'Enter your mobile money PIN to complete.',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    authProvider.refreshLoanStatus();
                    Navigator.pushNamedAndRemoveUntil(context, '/', (r) => false);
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
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.black87)),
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
          onPressed: _processing ? null : () => Navigator.pop(context),
          icon: const Icon(LucideIcons.chevronLeft, color: Colors.black87),
        ),
        title: const Text('Repay Loan',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.black87)),
        centerTitle: false,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Colors.black87))
          : _error != null
              ? _buildErrorState()
              : _buildContent(),
    );
  }

  Widget _buildErrorState() {
    final noLoan = _error!.contains('No active loan');
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: noLoan ? Colors.orange.shade50 : Colors.red.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(
                noLoan ? LucideIcons.fileX : LucideIcons.alertCircle,
                size: 36,
                color: noLoan ? Colors.orange.shade600 : Colors.red.shade600,
              ),
            ),
            const SizedBox(height: 20),
            Text(noLoan ? 'No Active Loan' : 'Error',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
            const SizedBox(height: 8),
            Text(
              noLoan ? "You don't have any active loans to repay." : _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14, height: 1.5),
            ),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!noLoan) ...[
                  OutlinedButton(
                    onPressed: _loadData,
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.grey.shade300),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                    child: const Text('Retry', style: TextStyle(color: Colors.black87)),
                  ),
                  const SizedBox(width: 12),
                ],
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black87,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    elevation: 0,
                  ),
                  child: const Text('Go Back'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    final daysOverdue = _activeLoan?['days_overdue'] ?? 0;
    final latePenalty = (_activeLoan?['late_penalty'] ?? 0).toDouble();
    final totalDue = (_activeLoan?['total_amount_due'] ?? _activeLoan?['outstanding_balance'] ?? 0).toDouble();
    final outstanding = (_activeLoan?['outstanding_balance'] ?? 0).toDouble();
    final amountPaid = (_activeLoan?['amount_paid'] ?? 0).toDouble();
    final original = (_activeLoan?['amount'] ?? 0).toDouble();
    final hasLatePenalty = _activeLoan?['has_late_penalty'] ?? false;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // ── Summary card ─────────────────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.18), blurRadius: 16, offset: const Offset(0, 6)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasLatePenalty ? 'OVERDUE BALANCE' : 'OUTSTANDING BALANCE',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _fmt(totalDue),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5,
                  ),
                ),
                if (hasLatePenalty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.red.withOpacity(0.4)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(LucideIcons.alertTriangle, color: Colors.red, size: 12),
                        const SizedBox(width: 6),
                        Text(
                          '$daysOverdue day${daysOverdue > 1 ? 's' : ''} overdue • ${_fmt(latePenalty)} penalty',
                          style: const TextStyle(color: Colors.red, fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Container(height: 1, color: Colors.white.withOpacity(0.1)),
                const SizedBox(height: 16),
                _cardRow('Loan', _activeLoan?['loan_number'] ?? 'N/A'),
                const SizedBox(height: 8),
                _cardRow('Original Amount', _fmt(original)),
                const SizedBox(height: 8),
                _cardRow('Outstanding', _fmt(outstanding)),
                const SizedBox(height: 8),
                _cardRow('Amount Paid', _fmt(amountPaid), valueColor: Colors.green.shade300),
                if (hasLatePenalty) ...[
                  const SizedBox(height: 8),
                  _cardRow('Late Penalty', _fmt(latePenalty), valueColor: Colors.red.shade300),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── Payment form ─────────────────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Section header
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                    child: const Icon(LucideIcons.creditCard, size: 18, color: Colors.black87),
                  ),
                  const SizedBox(width: 10),
                  const Text('Payment Details',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black87)),
                ]),
                const SizedBox(height: 20),

                // Amount (locked)
                _fieldLabel('Payment Amount'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(LucideIcons.banknote, color: Colors.grey.shade500, size: 18),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(_fmt(totalDue),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                      ),
                      Icon(LucideIcons.lock, color: Colors.grey.shade400, size: 16),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Provider
                _fieldLabel('Payment Method'),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: DropdownButtonFormField<String>(
                    value: _selectedProvider,
                    decoration: InputDecoration(
                      hintText: 'Select provider',
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      prefixIcon: Icon(LucideIcons.smartphone, color: Colors.grey.shade500, size: 18),
                    ),
                    items: _paymentMethods.map((m) {
                      final code = m['provider_code'] as String;
                      return DropdownMenuItem<String>(
                        value: code,
                        child: Text(m['name'] as String),
                      );
                    }).toList(),
                    onChanged: _processing ? null : (v) => setState(() => _selectedProvider = v),
                    dropdownColor: Colors.white,
                    icon: Icon(LucideIcons.chevronDown, color: Colors.grey.shade400),
                    isExpanded: true,
                  ),
                ),
                const SizedBox(height: 16),

                // Phone
                _fieldLabel('Phone Number'),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(fontSize: 15, color: Colors.black87),
                    decoration: InputDecoration(
                      hintText: 'e.g. 0771234567',
                      hintStyle: TextStyle(color: Colors.grey.shade400),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      prefixIcon: Icon(LucideIcons.phone, color: Colors.grey.shade500, size: 18),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── How it works ─────────────────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                    child: const Icon(LucideIcons.info, size: 14, color: Colors.black87),
                  ),
                  const SizedBox(width: 8),
                  const Text('How it works',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.black87)),
                ]),
                const SizedBox(height: 12),
                _step(1, 'Select your mobile money provider'),
                _step(2, "Enter the phone number to charge"),
                _step(3, "You'll receive an STK push — enter your PIN"),
                _step(4, 'Payment is processed instantly'),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ── Pay button ───────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: _processing ? null : _initiatePayment,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black87,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey.shade300,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: _processing
                  ? const SizedBox(width: 22, height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                  : const Text('PAY NOW',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _cardRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 13)),
        Text(value, style: TextStyle(color: valueColor ?? Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _fieldLabel(String label) => Text(label,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87));

  Widget _step(int num, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20, height: 20,
            decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(5)),
            child: Center(child: Text('$num',
                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold))),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text,
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13, height: 1.4))),
        ],
      ),
    );
  }
}
