import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../widgets/attendant_bottom_nav.dart';
import 'rider_detail_screen.dart';

const _orange = Color(0xFFFF6F00);
const _orangeLight = Color(0xFFFF9800);
const _orangeSurface = Color(0xFFFFF3E0);
const _black = Color(0xFF1A1A1A);
const _grey = Color(0xFF757575);
const _bg = Color(0xFFFAFAFA);

class AttendantRidersScreen extends StatefulWidget {
  const AttendantRidersScreen({super.key});

  @override
  State<AttendantRidersScreen> createState() =>
      _AttendantRidersScreenState();
}

class _AttendantRidersScreenState extends State<AttendantRidersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<dynamic> _approvedLoans = [];
  List<dynamic> _servedLoans = [];
  List<dynamic> _filteredApproved = [];
  List<dynamic> _filteredServed = [];
  bool _isLoading = true;
  String? _error;
  final TextEditingController _searchController =
      TextEditingController();
  String _searchQuery = '';

  final currencyFormat =
      NumberFormat.currency(symbol: 'UGX ', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _searchController.addListener(_onSearchChanged);
    _loadCachedData();
    _fetchLoans(silent: _approvedLoans.isNotEmpty || _servedLoans.isNotEmpty);
    // Auto-refresh every 30 seconds
    Timer.periodic(
      const Duration(seconds: 30),
      (_) { if (mounted) _fetchLoans(silent: true); },
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _loadCachedData() {
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
    if (dataCache.loans.isNotEmpty) {
      _processLoans(dataCache.loans);
    }
  }

  void _processLoans(List<dynamic> loans) {
    final approved = loans
        .where((l) =>
            l['status'] == 'disbursed' || l['status'] == 'approved')
        .toList();
    final served = loans
        .where((l) =>
            l['status'] == 'fuelled' ||
            l['status'] == 'active' ||
            l['status'] == 'paid')
        .toList();

    setState(() {
      _approvedLoans = approved;
      _servedLoans = served;
      _filteredApproved = _filter(approved, _searchQuery);
      _filteredServed = _filter(served, _searchQuery);
      _isLoading = false;
      _error = null;
    });
  }

  void _onSearchChanged() {
    final q = _searchController.text.toLowerCase();
    setState(() {
      _searchQuery = q;
      _filteredApproved = _filter(_approvedLoans, q);
      _filteredServed = _filter(_servedLoans, q);
    });
  }

  List<dynamic> _filter(List<dynamic> loans, String q) {
    if (q.isEmpty) return loans;
    return loans.where((l) {
      final name =
          (l['rider_name'] ?? l['rider']?['full_name'] ?? '')
              .toString()
              .toLowerCase();
      final num = (l['loan_number'] ?? '').toString().toLowerCase();
      return name.contains(q) || num.contains(q);
    }).toList();
  }

  Future<void> _fetchLoans({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final token =
          Provider.of<AuthProvider>(context, listen: false).token;
      if (token == null) throw Exception('Not authenticated');
      
      final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
      await dataCache.refreshLoans(token);
      
      if (!mounted) return;
      _processLoans(dataCache.loans);
    } catch (e) {
      if (mounted && !silent) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          // ── Header ──────────────────────────────────────────────────
          Container(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 12,
              bottom: 0,
              left: 20,
              right: 20,
            ),
            decoration: const BoxDecoration(
              color: Color(0xFF1A1A1A),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Riders',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Search bar
                Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _orange.withOpacity(0.25)),
                  ),
                  child: TextField(
                    controller: _searchController,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Search by name or loan number...',
                      hintStyle: TextStyle(
                          color: Colors.white.withOpacity(0.4), fontSize: 13),
                      prefixIcon: const Icon(LucideIcons.search,
                          color: _orangeLight, size: 18),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: Icon(LucideIcons.x,
                                  color: Colors.white.withOpacity(0.5),
                                  size: 16),
                              onPressed: _searchController.clear,
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Tabs
                TabBar(
                  controller: _tabController,
                  indicatorColor: _orangeLight,
                  indicatorWeight: 3,
                  labelColor: _orangeLight,
                  unselectedLabelColor: Colors.white38,
                  labelStyle: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13),
                  tabs: [
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(LucideIcons.checkCircle, size: 14),
                          const SizedBox(width: 5),
                          Text('Approved (${_filteredApproved.length})'),
                        ],
                      ),
                    ),
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(LucideIcons.fuel, size: 14),
                          const SizedBox(width: 5),
                          Text('Served (${_filteredServed.length})'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ── Content ─────────────────────────────────────────────────
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: _orange))
                : _error != null
                    ? _buildError()
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          _buildList(_filteredApproved,
                              isApproved: true),
                          _buildList(_filteredServed,
                              isApproved: false),
                        ],
                      ),
          ),
        ],
      ),
      bottomNavigationBar: const AttendantBottomNav(active: 'riders'),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                  color: _orangeSurface, shape: BoxShape.circle),
              child: const Icon(LucideIcons.alertCircle,
                  size: 36, color: _orange),
            ),
            const SizedBox(height: 16),
            Text(_error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _grey)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _fetchLoans,
              icon: const Icon(LucideIcons.refreshCw, size: 16),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _orange,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(List<dynamic> loans, {required bool isApproved}) {
    if (loans.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                  color: _orangeSurface, shape: BoxShape.circle),
              child: Icon(
                isApproved ? LucideIcons.checkCircle : LucideIcons.fuel,
                size: 36,
                color: _orange,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isNotEmpty
                  ? 'No results for "$_searchQuery"'
                  : isApproved
                      ? 'No approved riders yet'
                      : 'No riders served yet',
              style: const TextStyle(
                  color: _grey,
                  fontSize: 15,
                  fontWeight: FontWeight.w500),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _fetchLoans(silent: true),
      color: _orange,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: loans.length,
        itemBuilder: (context, i) =>
            _buildCard(loans[i], isApproved: isApproved),
      ),
    );
  }

  Widget _buildCard(Map<String, dynamic> loan,
      {required bool isApproved}) {
    final status = loan['status']?.toString() ?? '';
    final riderName = loan['rider_name']?.toString() ??
        loan['rider']?['full_name']?.toString() ??
        'Unknown Rider';
    final loanNumber = loan['loan_number']?.toString() ?? 'N/A';
    final amount =
        double.tryParse(loan['amount']?.toString() ?? '0') ?? 0;

    String dateLabel = '';
    final d = isApproved
        ? (loan['approval_date'] ?? loan['updated_at'])
        : (loan['fuelled_at'] ?? loan['updated_at']);
    if (d != null) {
      try {
        dateLabel = isApproved
            ? DateFormat('dd MMM yyyy').format(DateTime.parse(d))
            : DateFormat('dd MMM yyyy, HH:mm')
                .format(DateTime.parse(d));
      } catch (_) {}
    }

    final statusLabel = _statusLabel(status);

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => RiderDetailScreen(loan: loan)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _orangeSurface, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: _orange.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Avatar
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  color: _orangeSurface,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    riderName.isNotEmpty
                        ? riderName[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      color: _orange,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      riderName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: _black,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(loanNumber,
                        style: const TextStyle(
                            color: _grey, fontSize: 11)),
                    const SizedBox(height: 4),
                    Text(
                      currencyFormat.format(amount),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: _orange,
                      ),
                    ),
                    if (dateLabel.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          isApproved
                              ? 'Approved: $dateLabel'
                              : 'Served: $dateLabel',
                          style: const TextStyle(
                              color: _grey, fontSize: 10),
                        ),
                      ),
                  ],
                ),
              ),

              // Status + chevron
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: _orangeSurface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: _orange.withOpacity(0.3)),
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
                  const SizedBox(height: 8),
                  const Icon(LucideIcons.chevronRight,
                      size: 16, color: _grey),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _statusLabel(String s) {
    switch (s) {
      case 'disbursed':
        return 'Ready';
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
