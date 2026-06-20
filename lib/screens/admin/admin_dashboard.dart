import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/admin_bottom_nav.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final Map<String, dynamic> _stats = {
    'total_riders': 0,
    'active_riders': 0,
    'total_loans': 0,
    'pending_loans': 0,
    'total_bikes': 0,
    'active_bikes': 0,
    'total_outstanding': 0.0,
  };

  int _activeTab = 0;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadStats();
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) => _fetchStats());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _loadStats() {
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
    if (dataCache.dashboardStats == null || dataCache.isDataStale('dashboardStats')) {
      _fetchStats();
    }
  }

  Future<void> _fetchStats() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    if (token != null) {
      final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
      try {
        await Future.wait([
          dataCache.refreshDashboardStats(token),
          dataCache.refreshLoans(token),
        ]);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to load stats: $e'), backgroundColor: Colors.red),
          );
        }
        if (kDebugMode) print('Fetch stats error: $e');
      }
    }
  }

  String _formatCurrency(dynamic amount) {
    if (amount == null) return '0';
    double val = double.tryParse(amount.toString()) ?? 0.0;
    if (val >= 1000000) return '${(val / 1000000).toStringAsFixed(1)}M';
    if (val >= 1000) return '${(val / 1000).toStringAsFixed(1)}K';
    return val.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userName = authProvider.user?.name ?? 'Admin';
    final greeting = _getGreeting();

    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: Theme.of(context).colorScheme.copyWith(
          primary: Colors.black87,
          secondary: Colors.black54,
          onPrimary: Colors.white,
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.grey.shade50,
        body: Consumer<DataCacheProvider>(
        builder: (context, dataCache, child) {
          final stats = dataCache.dashboardStats ?? _stats;
          final isLoading = dataCache.isDataLoading('dashboardStats') && dataCache.dashboardStats == null;

          return RefreshIndicator(
            onRefresh: _fetchStats,
            color: Colors.black87,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // ── App Bar ─────────────────────────────────────────
                SliverAppBar(
                  pinned: true,
                  backgroundColor: Colors.white,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  automaticallyImplyLeading: false,
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        greeting,
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 12,
                          fontWeight: FontWeight.normal,
                        ),
                      ),
                      Text(
                        userName,
                        style: const TextStyle(
                          color: Colors.black87,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    GestureDetector(
                      onTap: () => Navigator.pushNamed(context, '/admin/settings'),
                      child: Container(
                        margin: const EdgeInsets.only(right: 16),
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(LucideIcons.userCircle, color: Colors.black87, size: 22),
                      ),
                    ),
                  ],
                ),

                if (isLoading)
                  const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator(color: Colors.black87)),
                  )
                else
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Stats Grid ──────────────────────────────
                          _buildSectionLabel('OVERVIEW'),
                          const SizedBox(height: 12),
                          Builder(builder: (context) {
                            // Support both flat and nested API response shapes
                            final data = stats['data'] ?? stats;
                            final loans = (data['loans'] is Map) ? data['loans'] as Map : {};
                            final payments = (data['payments'] is Map) ? data['payments'] as Map : {};

                            final activeLoans    = loans['active']            ?? stats['active_loans']    ?? 0;
                            final pendingLoans   = loans['pending']           ?? stats['pending_loans']   ?? 0;
                            final totalOutstanding = loans['total_outstanding'] ?? stats['total_outstanding'] ?? 0;

                            final dataCache2 = Provider.of<DataCacheProvider>(context, listen: false);
                            final totalCollected = dataCache2.payments.fold<double>(
                              0,
                              (sum, p) => p['status'] == 'completed'
                                  ? sum + ((p['amount'] is num ? p['amount'].toDouble() : double.tryParse(p['amount'].toString()) ?? 0))
                                  : sum,
                            );

                            return Column(children: [
                              Row(children: [
                                Expanded(child: _buildStatCard(
                                  title: 'Active Loans',
                                  value: '$activeLoans',
                                  sub: 'All on track',
                                  icon: LucideIcons.creditCard,
                                  dark: true,
                                  onTap: () => Navigator.pushNamed(context, '/admin/loans'),
                                )),
                                const SizedBox(width: 12),
                                Expanded(child: _buildStatCard(
                                  title: 'Total Disbursed',
                                  value: 'UGX ${_formatCurrency(totalOutstanding)}',
                                  sub: 'Across all active loans',
                                  icon: LucideIcons.arrowUpRight,
                                  dark: false,
                                  onTap: () => Navigator.pushNamed(context, '/admin/loans'),
                                )),
                              ]),
                              const SizedBox(height: 12),
                              Row(children: [
                                Expanded(child: _buildStatCard(
                                  title: 'Total Collected',
                                  value: 'UGX ${_formatCurrency(totalCollected)}',
                                  sub: 'Completed payments',
                                  icon: LucideIcons.checkCircle,
                                  dark: false,
                                  accent: Colors.green,
                                  onTap: () => Navigator.pushNamed(context, '/admin/payments'),
                                )),
                                const SizedBox(width: 12),
                                Expanded(child: _buildStatCard(
                                  title: 'Pending Loans',
                                  value: '$pendingLoans',
                                  sub: 'Awaiting approval',
                                  icon: LucideIcons.clock,
                                  dark: true,
                                  onTap: () => Navigator.pushNamed(context, '/admin/loans'),
                                )),
                              ]),
                            ]);
                          }),
                          const SizedBox(height: 28),

                          // ── Chart ────────────────────────────────────
                          _buildSectionLabel('ANALYTICS'),
                          const SizedBox(height: 12),
                          _buildChartCard(stats),
                          const SizedBox(height: 28),

                          // ── Recent Loans ─────────────────────────────
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildSectionLabel('RECENT LOANS'),
                              GestureDetector(
                                onTap: () => Navigator.pushNamed(context, '/admin/loans'),
                                child: Text(
                                  'See all →',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade600,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _buildRecentLoans(dataCache),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: const AdminBottomNav(active: 'dashboard'),
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning,';
    if (hour < 17) return 'Good afternoon,';
    return 'Good evening,';
  }

  Widget _buildSectionLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: Colors.grey.shade500,
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required bool dark,
    String? sub,
    Color? accent,
    VoidCallback? onTap,
  }) {
    final bg = dark ? Colors.black87 : Colors.white;
    final textColor = dark ? Colors.white : Colors.black87;
    final subColor = dark ? Colors.white.withOpacity(0.6) : Colors.grey.shade500;
    final iconBg = dark
        ? Colors.white.withOpacity(0.15)
        : (accent != null ? accent.withOpacity(0.1) : Colors.grey.shade100);
    final iconColor = dark ? Colors.white : (accent ?? Colors.black87);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(dark ? 0.15 : 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: subColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 16, color: iconColor),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              value,
              style: TextStyle(
                color: textColor,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (sub != null) ...[
              const SizedBox(height: 4),
              Text(
                sub,
                style: TextStyle(
                  color: accent != null
                      ? (dark ? Colors.white.withOpacity(0.7) : accent.withOpacity(0.8))
                      : subColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    final actions = [
      _QuickAction('Register Rider', LucideIcons.userPlus, '/admin/register_rider'),
      _QuickAction('Register Bike', LucideIcons.bike, '/admin/register_bike'),
      _QuickAction('Add Station', LucideIcons.fuel, '/admin/register_station'),
      _QuickAction('Add Stage', LucideIcons.mapPin, '/admin/register_stage'),
      _QuickAction('Guarantors', LucideIcons.shield, '/admin/guarantors'),
      _QuickAction('View Map', LucideIcons.map, '/admin/map'),
    ];

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.1,
      children: actions.map((a) => _buildActionTile(context, a)).toList(),
    );
  }

  Widget _buildActionTile(BuildContext context, _QuickAction action) {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, action.route),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(action.icon, size: 20, color: Colors.black87),
            ),
            const SizedBox(height: 8),
            Text(
              action.label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChartCard(Map<String, dynamic> stats) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tab row
          Row(
            children: [
              _buildTab('Loans', 0),
              const SizedBox(width: 20),
              _buildTab('Riders', 1),
              const SizedBox(width: 20),
              _buildTab('Revenue', 2),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 160,
            child: _buildLineChart(stats),
          ),
        ],
      ),
    );
  }

  Widget _buildTab(String label, int index) {
    final isActive = _activeTab == index;
    return GestureDetector(
      onTap: () => setState(() => _activeTab = index),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isActive ? Colors.black87 : Colors.grey.shade400,
              fontSize: 14,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.normal,
            ),
          ),
          const SizedBox(height: 4),
          if (isActive)
            Container(
              height: 2,
              width: 28,
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLineChart(Map<String, dynamic> stats) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun'];
    List<double> values;
    String label;

    if (_activeTab == 0) {
      label = 'Monthly Loans';
      if (stats.containsKey('monthly_loans') && stats['monthly_loans'] is List) {
        values = (stats['monthly_loans'] as List).map((e) => (e as num).toDouble()).toList();
      } else {
        final total = (stats['total_loans'] ?? 100) as num;
        values = [0.55, 0.60, 0.70, 0.80, 0.90, 1.0].map((f) => (total * f).toDouble()).toList();
      }
    } else if (_activeTab == 1) {
      label = 'Monthly Riders';
      if (stats.containsKey('monthly_riders') && stats['monthly_riders'] is List) {
        values = (stats['monthly_riders'] as List).map((e) => (e as num).toDouble()).toList();
      } else {
        final total = (stats['total_riders'] ?? 50) as num;
        values = [0.50, 0.60, 0.65, 0.75, 0.85, 1.0].map((f) => (total * f).toDouble()).toList();
      }
    } else {
      label = 'Revenue (UGX)';
      if (stats.containsKey('monthly_revenue') && stats['monthly_revenue'] is List) {
        values = (stats['monthly_revenue'] as List).map((e) => (e as num).toDouble()).toList();
      } else {
        final total = (stats['total_outstanding'] ?? 1000000) as num;
        values = [0.40, 0.55, 0.65, 0.75, 0.85, 1.0].map((f) => (total * f).toDouble()).toList();
      }
    }

    while (values.length < 6) values.add(values.isEmpty ? 0 : values.last);
    if (values.length > 6) values = values.sublist(values.length - 6);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.grey.shade400, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: CustomPaint(
            painter: _LineChartPainter(values),
            size: const Size(double.infinity, double.infinity),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: months.map((m) => Expanded(
            child: Text(m,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
            ),
          )).toList(),
        ),
      ],
    );
  }

  Widget _buildRecentLoans(DataCacheProvider dataCache) {
    final loans = dataCache.loans;

    if (loans.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          child: Column(
            children: [
              Icon(LucideIcons.fileText, size: 40, color: Colors.grey.shade300),
              const SizedBox(height: 12),
              Text(
                'No loan requests yet',
                style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
              ),
            ],
          ),
        ),
      );
    }

    final recent = loans.take(5).toList();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: List.generate(recent.length, (i) {
          final loan = recent[i];
          final status = (loan['status'] ?? 'pending').toString().toLowerCase();
          final amount = double.tryParse(loan['amount']?.toString() ?? '0') ?? 0;
          final riderName = loan['rider_name']?.toString() ?? 'Unknown';
          final isLast = i == recent.length - 1;

          Color statusColor;
          switch (status) {
            case 'approved':  statusColor = Colors.green; break;
            case 'active':    statusColor = Colors.blue; break;
            case 'rejected':  statusColor = Colors.red; break;
            case 'paid':      statusColor = Colors.teal; break;
            case 'disbursed': statusColor = Colors.indigo; break;
            default:          statusColor = Colors.orange;
          }

          return Column(
            children: [
              GestureDetector(
                onTap: () => Navigator.pushNamed(context, '/admin/loans'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            riderName.isNotEmpty ? riderName[0].toUpperCase() : 'R',
                            style: const TextStyle(
                              color: Colors.black87,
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
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'UGX ${amount.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}',
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          status[0].toUpperCase() + status.substring(1),
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (!isLast)
                Divider(height: 1, color: Colors.grey.shade100, indent: 70),
            ],
          );
        }),
      ),
    );
  }
}

class _QuickAction {
  final String label;
  final IconData icon;
  final String route;
  const _QuickAction(this.label, this.icon, this.route);
}

class _LineChartPainter extends CustomPainter {
  final List<double> values;
  _LineChartPainter(this.values);

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final linePaint = Paint()
      ..color = Colors.black87
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final dotPaint = Paint()
      ..color = Colors.black87
      ..style = PaintingStyle.fill;

    final fillPaint = Paint()
      ..color = Colors.black87.withOpacity(0.06)
      ..style = PaintingStyle.fill;

    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final minValue = values.reduce((a, b) => a < b ? a : b);
    final range = maxValue - minValue;

    final points = <Offset>[];
    for (int i = 0; i < values.length; i++) {
      final x = (size.width / (values.length - 1)) * i;
      final norm = range > 0 ? (values[i] - minValue) / range : 0.5;
      final y = size.height - (norm * size.height * 0.75) - (size.height * 0.1);
      points.add(Offset(x, y));
    }

    // Fill area under line
    final fillPath = Path();
    fillPath.moveTo(points.first.dx, size.height);
    for (final p in points) fillPath.lineTo(p.dx, p.dy);
    fillPath.lineTo(points.last.dx, size.height);
    fillPath.close();
    canvas.drawPath(fillPath, fillPaint);

    // Draw line
    final linePath = Path();
    linePath.moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      final cp1 = Offset((points[i - 1].dx + points[i].dx) / 2, points[i - 1].dy);
      final cp2 = Offset((points[i - 1].dx + points[i].dx) / 2, points[i].dy);
      linePath.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, points[i].dx, points[i].dy);
    }
    canvas.drawPath(linePath, linePaint);

    // Draw dots
    for (final p in points) {
      canvas.drawCircle(p, 3.5, dotPaint);
      canvas.drawCircle(p, 3.5, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.5);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
