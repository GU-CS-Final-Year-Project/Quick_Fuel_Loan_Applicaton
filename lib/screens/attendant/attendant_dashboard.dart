import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../widgets/attendant_bottom_nav.dart';

// ── Palette ────────────────────────────────────────────────────────────────
const _orange = Color(0xFFFF6F00);
const _orangeLight = Color(0xFFFF9800);
const _orangeSurface = Color(0xFFFFF3E0);
const _black = Color(0xFF1A1A1A);
const _grey = Color(0xFF757575);
const _bg = Color(0xFFFAFAFA);

class AttendantDashboard extends StatefulWidget {
  const AttendantDashboard({super.key});

  @override
  State<AttendantDashboard> createState() => _AttendantDashboardState();
}

class _AttendantDashboardState extends State<AttendantDashboard>
    with SingleTickerProviderStateMixin {
  bool _isLoading = true;
  int _totalApproved = 0;
  int _totalServed = 0;
  int _totalPending = 0;
  double _totalAmount = 0;
  List<dynamic> _recentLoans = [];
  AnimationController? _animController;
  Animation<double>? _fadeAnim;
  Timer? _pollingTimer;

  final currencyFormat =
      NumberFormat.currency(symbol: 'UGX ', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim =
        CurvedAnimation(parent: _animController!, curve: Curves.easeOut);
    
    _loadCachedData();
    _loadStats(silent: _recentLoans.isNotEmpty);
    
    // Auto-refresh every 30 seconds
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) { if (mounted) _loadStats(silent: true); },
    );
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _animController?.dispose();
    super.dispose();
  }

  void _loadCachedData() {
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
    if (dataCache.loans.isNotEmpty) {
      _processLoans(dataCache.loans);
    }
  }

  void _processLoans(List<dynamic> loans) {
    int approved = 0, served = 0, pending = 0;
    double amount = 0;

    for (final l in loans) {
      final status = l['status']?.toString() ?? '';
      final a = double.tryParse(l['amount']?.toString() ?? '0') ?? 0;
      if (status == 'disbursed' || status == 'approved') approved++;
      if (status == 'fuelled' || status == 'active' || status == 'paid') {
        served++;
        amount += a;
      }
      if (status == 'pending') pending++;
    }

    setState(() {
      _totalApproved = approved;
      _totalServed = served;
      _totalPending = pending;
      _totalAmount = amount;
      _recentLoans = loans.take(5).toList();
      _isLoading = false;
    });
    _animController?.forward(from: 0);
  }

  Future<void> _loadStats({bool silent = false}) async {
    if (!silent) setState(() => _isLoading = true);
    try {
      final token =
          Provider.of<AuthProvider>(context, listen: false).token;
      if (token == null) return;

      final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
      await dataCache.refreshLoans(token);
      
      if (!mounted) return;
      _processLoans(dataCache.loans);
    } catch (_) {
      if (mounted && !silent) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    final fullName = user?.name ?? 'Attendant';
    final firstName = fullName.split(' ').first;
    final initials = fullName
        .split(' ')
        .take(2)
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
        .join();
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good Morning'
        : hour < 17
            ? 'Good Afternoon'
            : 'Good Evening';
    final today = DateFormat('EEEE, dd MMM yyyy').format(DateTime.now());

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: _bg,
        body: RefreshIndicator(
          onRefresh: () => _loadStats(silent: true),
          color: _orange,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // ── Header ──────────────────────────────────────────────
              SliverToBoxAdapter(
                child: _buildHeader(
                    context, firstName, initials, greeting, today),
              ),

              // ── Body ────────────────────────────────────────────────
              SliverToBoxAdapter(
                child: _isLoading
                    ? const SizedBox(
                        height: 300,
                        child: Center(
                          child: CircularProgressIndicator(color: _orange),
                        ),
                      )
                    : FadeTransition(
                        opacity: _fadeAnim ??
                            const AlwaysStoppedAnimation(1.0),
                        child: Padding(
                          padding:
                              const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 22),
                              _buildStatsRow(),
                              const SizedBox(height: 24),
                              if (_recentLoans.isNotEmpty) ...[
                                _sectionLabel('Recent Activity'),
                                const SizedBox(height: 12),
                                ..._recentLoans.map(_buildActivityTile),
                              ],
                              const SizedBox(height: 90),
                            ],
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
        bottomNavigationBar:
            const AttendantBottomNav(active: 'dashboard'),
      ),
    );
  }

  // ── Header ─────────────────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context, String firstName,
      String initials, String greeting, String today) {
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    final fullName = user?.name ?? 'Attendant';

    return Container(
      color: Colors.white,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 8,
        bottom: 20,
        left: 20,
        right: 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Top row: Home | profile ─────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // App label left
              const Text(
                'Home',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: _black,
                ),
              ),

              // Profile avatar right
              GestureDetector(
                onTap: () => Navigator.pushNamed(context, '/account'),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _black,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: _orange.withOpacity(0.5), width: 2),
                  ),
                  child: Center(
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: _orangeLight,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // ── Greeting ────────────────────────────────────────────────
          Text(
            'Hi, $fullName!',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: _black,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            greeting,
            style: const TextStyle(
              fontSize: 14,
              color: _grey,
              fontWeight: FontWeight.w500,
            ),
          ),

          const SizedBox(height: 20),

          // ── Welcome banner ───────────────────────────────────────────
          GestureDetector(
            onTap: () async {
              await Navigator.pushNamed(context, '/attendant/scan');
              if (mounted) _loadStats(silent: true);
            },
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome!',
                          style: TextStyle(
                            color: _orange,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          "Tap to scan a rider's QR\ncode & confirm fuel",
                          style: TextStyle(
                            color: _grey,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: _orangeSurface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(LucideIcons.qrCode,
                        color: _orange, size: 44),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Stats Row ───────────────────────────────────────────────────────────
  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(
            child: _statCard('Ready', '$_totalApproved',
                LucideIcons.checkCircle)),
        const SizedBox(width: 10),
        Expanded(
            child:
                _statCard('Served', '$_totalServed', LucideIcons.fuel)),
        const SizedBox(width: 10),
        Expanded(
            child: _statCard(
                'Pending', '$_totalPending', LucideIcons.clock)),
      ],
    );
  }

  Widget _statCard(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _orangeSurface, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _orange.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: const BoxDecoration(
              color: _orangeSurface,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: _orange, size: 18),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 22,
              color: _black,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: _grey,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ── Scan Banner ─────────────────────────────────────────────────────────
  Widget _buildScanBanner(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        await Navigator.pushNamed(context, '/attendant/scan');
        if (mounted) _loadStats(silent: true);
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _black,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: _black.withOpacity(0.25),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _orange.withOpacity(0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(LucideIcons.qrCode,
                  color: _orangeLight, size: 30),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Scan Rider QR Code',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Tap to confirm fuel dispensing',
                    style:
                        TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _orange.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(LucideIcons.chevronRight,
                  color: _orangeLight, size: 18),
            ),
          ],
        ),
      ),
    );
  }

  // ── Section Label ───────────────────────────────────────────────────────
  Widget _sectionLabel(String text) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: _orange,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: _black,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  // ── Activity Tile ───────────────────────────────────────────────────────
  Widget _buildActivityTile(dynamic loan) {
    final l = loan as Map<String, dynamic>;
    final status = l['status']?.toString() ?? '';
    final riderName = l['rider_name']?.toString() ??
        l['rider']?['full_name']?.toString() ??
        'Unknown';
    final loanNumber = l['loan_number']?.toString() ?? '';
    final amount =
        double.tryParse(l['amount']?.toString() ?? '0') ?? 0;
    final statusLabel = _statusLabel(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _orangeSurface, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: _orangeSurface,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                riderName.isNotEmpty ? riderName[0].toUpperCase() : '?',
                style: const TextStyle(
                  color: _orange,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  riderName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: _black,
                  ),
                ),
                const SizedBox(height: 2),
                Text(loanNumber,
                    style: const TextStyle(color: _grey, fontSize: 11)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                currencyFormat.format(amount),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: _black,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _orangeSurface,
                  borderRadius: BorderRadius.circular(20),
                  border:
                      Border.all(color: _orange.withOpacity(0.3)),
                ),
                child: Text(
                  statusLabel,
                  style: const TextStyle(
                    color: _orange,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'disbursed':
        return 'Ready';
      case 'approved':
        return 'Approved';
      case 'fuelled':
        return 'Fuelled';
      case 'pending':
        return 'Pending';
      case 'paid':
        return 'Paid';
      case 'active':
        return 'Active';
      default:
        return status;
    }
  }
}
