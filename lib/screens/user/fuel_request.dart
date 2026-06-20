import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import 'loan_qr_screen.dart';

class FuelRequest extends StatefulWidget {
  const FuelRequest({super.key});

  @override
  State<FuelRequest> createState() => _FuelRequestState();
}

class _FuelRequestState extends State<FuelRequest> {
  double _amount = 5000;
  int _days = 1;
  final List<int> _durationOptions = [1, 3, 7];
  Map<String, dynamic>? _selectedStation;

  String _fmt(double v) =>
      NumberFormat.currency(symbol: 'UGX ', decimalDigits: 0).format(v);

  double get _interestRate {
    if (_days == 3) return 0.20;
    if (_days == 7) return 0.50;
    return 0.10;
  }

  double get _interest => _amount * _interestRate;
  double get _total => _amount + _interest;

  Future<void> _handleConfirm() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: Colors.black87)),
    );

    final dueDate = DateTime.now().add(Duration(days: _days));

    try {
      final stationId = _selectedStation != null
          ? (_selectedStation!['station_id'] ?? _selectedStation!['id'] ?? 0) as int
          : 0;
      final success = await authProvider.requestLoan(
        _amount,
        _interest,
        _days,
        stationId: stationId,
        dueDate: dueDate,
        reason: 'Fuel loan for $_days day${_days > 1 ? 's' : ''}',
        context: context,
      );

      if (!mounted) return;
      Navigator.pop(context); // close loading

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Loan request submitted! Pending admin approval.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 4),
          ),
        );
        Navigator.pop(context);
      } else {
        _showErrorSheet(authProvider.lastAuthError ?? 'Unknown error');
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      _showErrorSheet(e.toString());
    }
  }

  void _showErrorSheet(String message) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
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
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                color: Colors.red.shade50, shape: BoxShape.circle,
              ),
              child: Icon(LucideIcons.alertCircle,
                  color: Colors.red.shade600, size: 28),
            ),
            const SizedBox(height: 16),
            const Text('Request Failed',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(message,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black87,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text('OK',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final loan = authProvider.loan;

    // ── Loan already in progress ──────────────────────────────────────
    if (loan != null &&
        ['pending', 'approved', 'disbursed'].contains(loan.status)) {
      return _LoanStatusScreen(loan: loan);
    }

    // ── Outstanding loan ──────────────────────────────────────────────
    if (loan != null &&
        ['fuelled', 'active', 'overdue'].contains(loan.status)) {
      return _OutstandingLoanScreen(loan: loan);
    }

    // ── Application form ──────────────────────────────────────────────
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: Theme.of(context).colorScheme.copyWith(
          primary: Colors.black87,
        ),
        sliderTheme: SliderThemeData(
          activeTrackColor: Colors.black87,
          inactiveTrackColor: Colors.grey.shade200,
          thumbColor: Colors.black87,
          overlayColor: Colors.black87.withOpacity(0.08),
          trackHeight: 4,
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          title: const Text(
            'Apply for Fuel',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          centerTitle: false,
        ),
        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Amount card ─────────────────────────────────
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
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
                          Text(
                            'CREDIT AMOUNT',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.5),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _fmt(_amount),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 20),
                          // Slider
                          Slider(
                            value: _amount,
                            min: 1000,
                            max: 10000,
                            divisions: 9,
                            onChanged: (v) => setState(() => _amount = v),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('UGX 1,000',
                                    style: TextStyle(
                                        color: Colors.white.withOpacity(0.5),
                                        fontSize: 11)),
                                Text('UGX 10,000',
                                    style: TextStyle(
                                        color: Colors.white.withOpacity(0.5),
                                        fontSize: 11)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ── Duration ────────────────────────────────────
                    _sectionLabel('REPAYMENT PERIOD'),
                    const SizedBox(height: 12),
                    Row(
                      children: _durationOptions.map((days) {
                        final selected = _days == days;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: days != _durationOptions.last ? 10 : 0,
                            ),
                            child: GestureDetector(
                              onTap: () => setState(() => _days = days),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                decoration: BoxDecoration(
                                  color: selected ? Colors.black87 : Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: selected
                                        ? Colors.black87
                                        : Colors.grey.shade200,
                                  ),
                                  boxShadow: selected
                                      ? [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.12),
                                            blurRadius: 8,
                                            offset: const Offset(0, 3),
                                          )
                                        ]
                                      : [],
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      '$days',
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: selected
                                            ? Colors.white
                                            : Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      days == 1 ? 'day' : 'days',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: selected
                                            ? Colors.white.withOpacity(0.7)
                                            : Colors.grey.shade500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),

                    // ── Select Station ───────────────────────────────
                    _sectionLabel('SELECT STATION'),
                    const SizedBox(height: 12),
                    Consumer<DataCacheProvider>(
                      builder: (_, dataCache, __) {
                        final stations = dataCache.fuelStations;
                        if (stations.isEmpty) {
                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(LucideIcons.fuel, size: 18, color: Colors.grey.shade400),
                                const SizedBox(width: 10),
                                Text('No stations available', style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
                              ],
                            ),
                          );
                        }
                        return Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Column(
                            children: stations.map<Widget>((s) {
                              final id = s['station_id'] ?? s['id'];
                              final name = s['station_name'] ?? s['name'] ?? 'Unknown';
                              final location = s['location'] ?? '';
                              final isSelected = _selectedStation != null &&
                                  (_selectedStation!['station_id'] ?? _selectedStation!['id']) == id;
                              return InkWell(
                                onTap: () => setState(() => _selectedStation = s),
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                  decoration: BoxDecoration(
                                    color: isSelected ? Colors.black87.withOpacity(0.05) : null,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 24, height: 24,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: isSelected ? Colors.black87 : Colors.transparent,
                                          border: Border.all(color: isSelected ? Colors.black87 : Colors.grey.shade300, width: 2),
                                        ),
                                        child: isSelected
                                            ? const Icon(Icons.check, color: Colors.white, size: 14)
                                            : null,
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.black87)),
                                            if (location.isNotEmpty)
                                              Text(location, style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 24),

                    // ── Breakdown ───────────────────────────────────
                    _sectionLabel('LOAN BREAKDOWN'),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          _breakdownRow('Credit Amount', _fmt(_amount)),
                          const SizedBox(height: 12),
                          _breakdownRow(
                            'Interest (${(_interestRate * 100).toInt()}%)',
                            _fmt(_interest),
                            sub: true,
                          ),
                          const SizedBox(height: 12),
                          Divider(color: Colors.grey.shade100),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Total Due',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: Colors.black87)),
                              Text(
                                _fmt(_total),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(LucideIcons.info,
                                    size: 14, color: Colors.grey.shade500),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Repayment due in $_days day${_days > 1 ? 's' : ''} from today',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade600),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),

            // ── Apply button ──────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Colors.grey.shade100)),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _handleConfirm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black87,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: const Text(
                    'APPLY FOR FUEL',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String label) => Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.grey.shade500,
          letterSpacing: 1.2,
        ),
      );

  Widget _breakdownRow(String label, String value, {bool sub = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                color: sub ? Colors.grey.shade500 : Colors.grey.shade700,
                fontSize: 14)),
        Text(value,
            style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: sub ? Colors.grey.shade600 : Colors.black87)),
      ],
    );
  }
}

// ── Loan Status Screen ─────────────────────────────────────────────────────
class _LoanStatusScreen extends StatelessWidget {
  final dynamic loan;
  const _LoanStatusScreen({required this.loan});

  @override
  Widget build(BuildContext context) {
    Color statusColor;
    IconData statusIcon;
    String title, message;

    switch (loan.status) {
      case 'pending':
        statusColor = Colors.orange;
        statusIcon = LucideIcons.clock;
        title = 'Loan Pending';
        message = 'Your request is awaiting admin approval. You will be notified once processed.';
        break;
      case 'approved':
        statusColor = Colors.green;
        statusIcon = LucideIcons.checkCircle;
        title = 'Loan Approved!';
        message = 'Your loan has been approved. Waiting for admin to disburse it — the QR code will appear once disbursed.';
        break;
      default:
        statusColor = Colors.blue;
        statusIcon = LucideIcons.qrCode;
        title = 'Ready for Fuel';
        message = 'Your loan is disbursed. Visit the fuel station with your QR code.';
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: const Text('Loan Status',
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.black87)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Status card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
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
                children: [
                  Container(
                    width: 64, height: 64,
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(statusIcon, color: statusColor, size: 30),
                  ),
                  const SizedBox(height: 16),
                  Text(title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.65),
                          fontSize: 13,
                          height: 1.5)),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Details card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _row('Loan Number', loan.loanNumber ?? 'N/A'),
                  const SizedBox(height: 12),
                  Divider(color: Colors.grey.shade100),
                  const SizedBox(height: 12),
                  _row('Amount',
                      'UGX ${NumberFormat('#,###').format(loan.amount)}'),
                  const SizedBox(height: 12),
                  Divider(color: Colors.grey.shade100),
                  const SizedBox(height: 12),
                  _row('Status', loan.status.toUpperCase(),
                      valueColor: statusColor),
                  if (loan.voucherCode != null) ...[
                    const SizedBox(height: 12),
                    Divider(color: Colors.grey.shade100),
                    const SizedBox(height: 12),
                    _row('Voucher Code', loan.voucherCode!),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            if (loan.status == 'disbursed') ...[
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => LoanQrScreen(loan: loan)),
                  ),
                  icon: const Icon(LucideIcons.qrCode, size: 18),
                  label: const Text('VIEW QR CODE',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black87,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            SizedBox(
              width: double.infinity,
              height: 54,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.grey.shade300),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: Text('Go Back',
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 14)),
        Text(value,
            style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: valueColor ?? Colors.black87)),
      ],
    );
  }
}

// ── Outstanding Loan Screen ────────────────────────────────────────────────
class _OutstandingLoanScreen extends StatelessWidget {
  final dynamic loan;
  const _OutstandingLoanScreen({required this.loan});

  @override
  Widget build(BuildContext context) {
    final isOverdue = loan.status == 'overdue';
    final color = isOverdue ? Colors.red : Colors.orange;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: const Text('Outstanding Loan',
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.black87)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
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
                children: [
                  Container(
                    width: 64, height: 64,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isOverdue ? LucideIcons.alertTriangle : LucideIcons.alertCircle,
                      color: color, size: 30,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isOverdue ? 'Loan Overdue!' : 'Outstanding Loan',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Please repay your outstanding balance before requesting a new loan.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.65),
                        fontSize: 13,
                        height: 1.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _row('Outstanding',
                      'UGX ${NumberFormat('#,###').format(loan.outstandingBalance ?? loan.amount)}',
                      valueColor: color),
                  const SizedBox(height: 12),
                  Divider(color: Colors.grey.shade100),
                  const SizedBox(height: 12),
                  _row('Amount Paid',
                      'UGX ${NumberFormat('#,###').format(loan.amountPaid ?? 0)}'),
                  if (loan.dueDate != null) ...[
                    const SizedBox(height: 12),
                    Divider(color: Colors.grey.shade100),
                    const SizedBox(height: 12),
                    _row('Due Date',
                        DateFormat('MMM dd, yyyy').format(loan.dueDate!),
                        valueColor: isOverdue ? Colors.red : null),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: () => Navigator.pushNamed(context, '/repayment'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black87,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: const Text('MAKE PAYMENT',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, letterSpacing: 0.5)),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.grey.shade300),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: Text('Go Back',
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 14)),
        Text(value,
            style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: valueColor ?? Colors.black87)),
      ],
    );
  }
}
