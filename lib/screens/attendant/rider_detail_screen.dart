import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:intl/intl.dart';

const _orange = Color(0xFFFF6F00);
const _orangeLight = Color(0xFFFF9800);
const _orangeSurface = Color(0xFFFFF3E0);
const _black = Color(0xFF1A1A1A);
const _grey = Color(0xFF757575);
const _bg = Color(0xFFFAFAFA);

class RiderDetailScreen extends StatelessWidget {
  final Map<String, dynamic> loan;
  const RiderDetailScreen({super.key, required this.loan});

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(symbol: 'UGX ', decimalDigits: 0);

    final status = loan['status']?.toString() ?? '';
    final riderName = loan['rider_name']?.toString() ??
        loan['rider']?['full_name']?.toString() ??
        'Unknown Rider';
    final loanNumber = loan['loan_number']?.toString() ?? 'N/A';
    final amount =
        double.tryParse(loan['amount']?.toString() ?? '0') ?? 0;
    final outstanding = double.tryParse(
            loan['outstanding_balance']?.toString() ?? '0') ??
        0;
    final amountPaid =
        double.tryParse(loan['amount_paid']?.toString() ?? '0') ?? 0;
    final stationName = loan['station']?['station_name']?.toString() ??
        loan['fuel_station']?['station_name']?.toString() ??
        'N/A';
    final reason = loan['reason_for_loan']?.toString() ?? 'N/A';
    final phone = loan['rider']?['phone_number']?.toString() ??
        loan['phone_number']?.toString() ??
        'N/A';
    final nationalId =
        loan['rider']?['national_id_number']?.toString() ??
            loan['national_id_number']?.toString() ??
            'N/A';

    final loanDate =
        _fmt(loan['loan_date'] ?? loan['created_at']);
    final dueDate = _fmt(loan['due_date']);
    final approvalDate = _fmt(loan['approval_date']);
    final fuelledAt = _fmt(loan['fuelled_at']);
    final statusLabel = _statusLabel(status);
    final initials = riderName
        .split(' ')
        .take(2)
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
        .join();

    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          // ── Header ──────────────────────────────────────────────────
          Container(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 16,
              bottom: 20,
              left: 20,
              right: 20,
            ),
            decoration: const BoxDecoration(
              color: Color(0xFF1A1A1A),
            ),
            child: Column(
              children: [
                // Back row
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _orange.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _orange.withOpacity(0.3)),
                        ),
                        child: const Icon(LucideIcons.arrowLeft,
                            color: _orangeLight, size: 20),
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'Rider Details',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 36),
                  ],
                ),
                const SizedBox(height: 20),

                // Avatar
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: _orange.withOpacity(0.15),
                    shape: BoxShape.circle,
                    border: Border.all(color: _orange.withOpacity(0.4), width: 2),
                  ),
                  child: Center(
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: _orangeLight,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  riderName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),

                // Status pill
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: _orange.withOpacity(0.15),
                    border: Border.all(color: _orange.withOpacity(0.4)),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusLabel.toUpperCase(),
                    style: const TextStyle(
                      color: _orangeLight,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Body ────────────────────────────────────────────────────
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const SizedBox(height: 4),

                  // Summary cards
                  Row(
                    children: [
                      Expanded(
                          child: _summaryCard('Loan Amount',
                              fmt.format(amount), LucideIcons.dollarSign)),
                      const SizedBox(width: 12),
                      Expanded(
                          child: _summaryCard(
                              'Outstanding',
                              fmt.format(outstanding),
                              LucideIcons.alertCircle)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                          child: _summaryCard('Amount Paid',
                              fmt.format(amountPaid), LucideIcons.checkCircle)),
                      const SizedBox(width: 12),
                      Expanded(
                          child: _summaryCard(
                              'Loan #', loanNumber, LucideIcons.hash)),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Rider info
                  _sectionCard(
                    title: 'Rider Information',
                    icon: LucideIcons.user,
                    children: [
                      _infoRow(LucideIcons.phone, 'Phone', phone),
                      _infoRow(LucideIcons.creditCard,
                          'National ID', nationalId),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Loan info
                  _sectionCard(
                    title: 'Loan Information',
                    icon: LucideIcons.fileText,
                    children: [
                      _infoRow(LucideIcons.mapPin,
                          'Fuel Station', stationName),
                      _infoRow(LucideIcons.messageSquare,
                          'Reason', reason),
                      if (loanDate.isNotEmpty)
                        _infoRow(LucideIcons.calendar,
                            'Loan Date', loanDate),
                      if (dueDate.isNotEmpty)
                        _infoRow(LucideIcons.calendarClock,
                            'Due Date', dueDate),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Timeline
                  _sectionCard(
                    title: 'Timeline',
                    icon: LucideIcons.clock,
                    children: [
                      if (approvalDate.isNotEmpty)
                        _timelineRow(LucideIcons.checkCircle,
                            'Approved', approvalDate),
                      if (fuelledAt.isNotEmpty)
                        _timelineRow(LucideIcons.fuel,
                            'Fuel Dispensed', fuelledAt),
                      if (approvalDate.isEmpty && fuelledAt.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text('No timeline events yet',
                              style: TextStyle(
                                  color: _grey, fontSize: 13)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _orangeSurface, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _orange.withOpacity(0.07),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: const BoxDecoration(
              color: _orangeSurface,
              borderRadius: BorderRadius.all(Radius.circular(8)),
            ),
            child: Icon(icon, color: _orange, size: 16),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: _black,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(color: _grey, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _orangeSurface, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _orange.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                    color: _orangeSurface,
                    borderRadius:
                        BorderRadius.all(Radius.circular(8))),
                child: Icon(icon, size: 14, color: _orange),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: _black,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, color: Colors.grey.shade100),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: _orange),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: _grey, fontSize: 11)),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _black,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _timelineRow(IconData icon, String label, String date) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: const BoxDecoration(
                color: _orangeSurface, shape: BoxShape.circle),
            child: Icon(icon, size: 14, color: _orange),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: _black)),
                Text(date,
                    style: const TextStyle(
                        color: _grey, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _fmt(dynamic v) {
    if (v == null) return '';
    try {
      return DateFormat('dd MMM yyyy, HH:mm')
          .format(DateTime.parse(v.toString()));
    } catch (_) {
      return v.toString();
    }
  }

  String _statusLabel(String s) {
    switch (s) {
      case 'disbursed':
        return 'Ready for Fuel';
      case 'approved':
        return 'Approved';
      case 'fuelled':
        return 'Fuelled';
      case 'active':
        return 'Active';
      case 'paid':
        return 'Paid';
      default:
        return s;
    }
  }
}
