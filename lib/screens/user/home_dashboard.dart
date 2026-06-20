import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../services/api_service.dart';
import '../../services/badge_state_service.dart';
import '../../services/location_service.dart';
import '../../widgets/bottom_nav.dart';

class HomeDashboard extends StatefulWidget {
  const HomeDashboard({super.key});

  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard> {
  List<dynamic> _unreadMessages = [];
  List<dynamic> _allRecentMessages = [];
  List<dynamic> _paymentHistory = [];
  Timer? _pollingTimer;
  bool _isFetchingMessages = false;
  int _notificationBadgeCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadCachedData();
        Provider.of<AuthProvider>(context, listen: false).refreshLoanStatus();
      }
    });
    _fetchUnreadMessages();
    _fetchPaymentHistory();
    // Start persistent background location tracking via singleton service.
    // This keeps running even when the rider navigates to other screens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final token = Provider.of<AuthProvider>(context, listen: false).token;
      if (token != null) LocationService.instance.start(token);
    });
    _pollingTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _refreshMessages();
      _refreshPaymentHistory();
      if (mounted) {
        Provider.of<AuthProvider>(context, listen: false).refreshLoanStatus();
      }
    });
  }

  void _loadCachedData() {
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final currentUserId = authProvider.user?.userId;

    if (dataCache.paymentHistory.isNotEmpty) {
      setState(() => _paymentHistory = List.from(dataCache.paymentHistory));
    }

    if (dataCache.supportMessages.isNotEmpty && currentUserId != null) {
      final unread = dataCache.supportMessages
          .where((m) => m['status'] == 'sent' && m['receiver_id'] == currentUserId)
          .toList();
      final replies = List<dynamic>.from(
        dataCache.supportMessages.where((m) => m['sender_id'] != currentUserId),
      )..sort((a, b) => DateTime.parse(b['created_at']).compareTo(DateTime.parse(a['created_at'])));
      setState(() {
        _unreadMessages = unread;
        _allRecentMessages = replies.take(5).toList();
      });
    }

    _updateNotificationBadge();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    // NOTE: We do NOT stop LocationService here — it is a singleton that
    // should keep running as long as the rider is logged in. It is stopped
    // only on logout (in AuthProvider / login screen).
    super.dispose();
  }

  Future<void> _fetchUnreadMessages({bool silent = false}) async {
    if (_isFetchingMessages) return;
    _isFetchingMessages = true;
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      if (token == null) return;

      final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
      await dataCache.refreshSupportMessages(token);

      if (!mounted) return;
      final currentUserId = authProvider.user?.userId;
      if (currentUserId == null) return;
      final messages = dataCache.supportMessages;
      final unread = messages
          .where(
            (m) =>
                m['status'] == 'sent' && m['receiver_id'] == currentUserId,
          )
          .toList();
      final replies =
          List<dynamic>.from(
            messages.where((m) => m['sender_id'] != currentUserId),
          )..sort(
            (a, b) => DateTime.parse(
              b['created_at'],
            ).compareTo(DateTime.parse(a['created_at'])),
          );
      setState(() {
        _unreadMessages = unread;
        _allRecentMessages = replies.take(5).toList();
      });
      _updateNotificationBadge();
    } catch (_) {
    } finally {
      _isFetchingMessages = false;
    }
  }

  Future<void> _fetchPaymentHistory({bool silent = false}) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      if (token == null) return;

      final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
      await dataCache.refreshPaymentHistory(token);

      if (!mounted) return;

      setState(() {
        _paymentHistory = List.from(dataCache.paymentHistory);
      });
      _updateNotificationBadge();
    } catch (_) {
      if (!silent && mounted) {
        setState(() {
          _paymentHistory = [];
        });
      }
    }
  }

  Future<void> _refreshPaymentHistory() async {
    try {
      final token = Provider.of<AuthProvider>(context, listen: false).token;
      if (token == null) return;
      final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
      await dataCache.refreshPaymentHistory(token);
      if (!mounted) return;
      setState(() => _paymentHistory = List.from(dataCache.paymentHistory));
      _updateNotificationBadge();
    } catch (_) {}
  }

  Future<void> _refreshMessages() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      if (token == null) return;
      final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
      await dataCache.refreshSupportMessages(token);
      if (!mounted || !context.mounted) return;
      final currentUserId = authProvider.user?.userId;
      if (currentUserId == null) return;
      final messages = dataCache.supportMessages;
      final unread = messages
          .where((m) => m['status'] == 'sent' && m['receiver_id'] == currentUserId)
          .toList();
      final replies = List<dynamic>.from(
        messages.where((m) => m['sender_id'] != currentUserId),
      )..sort((a, b) => DateTime.parse(b['created_at']).compareTo(DateTime.parse(a['created_at'])));
      setState(() {
        _unreadMessages = unread;
        _allRecentMessages = replies.take(5).toList();
      });
      _updateNotificationBadge();
    } catch (_) {}
  }

  Future<void> _updateNotificationBadge() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.userId;
    if (userId == null) return;

    final lastSeen = await BadgeStateService.getNotificationsLastSeen(userId);
    final count = BadgeStateService.countUnseenNotifications(
      lastSeen: lastSeen,
      currentLoanDate: authProvider.loan?.createdAt,
      unreadMessages: _unreadMessages.length,
      payments: _paymentHistory,
    );

    if (!mounted) return;
    setState(() {
      _notificationBadgeCount = count;
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;
    final loan = authProvider.loan;
    final fmt = NumberFormat.currency(symbol: 'UGX ', decimalDigits: 0);
    final name = user?.name ?? 'Rider';
    final greeting = _greeting();

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.grey.shade50,
        elevation: 0,
        scrolledUnderElevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 76,
        titleSpacing: 20,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            _buildNotificationButton(context),
          ],
        ),
      ),
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              // ── Header ──────────────────────────────────────────────
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top row — greeting + bell
                      // Amount label
                      Text(
                        loan?.status == 'active' || loan?.status == 'fuelled'
                            ? 'Outstanding Balance'
                            : (loan?.status == 'approved' ||
                                      loan?.status == 'pending'
                                  ? 'Loan Amount'
                                  : 'Available Credit'),
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Amount value
                      Text(
                        (loan?.status == 'active' ||
                                loan?.status == 'approved' ||
                                loan?.status == 'pending' ||
                                loan?.status == 'fuelled')
                            ? fmt.format(loan!.amount)
                            : fmt.format(10000),
                        style: const TextStyle(
                          color: Colors.black87,
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.5,
                        ),
                      ),

                    ],
                  ),
                ),
              ),

              // ── Content ──────────────────────────────────────────────
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // Loan status cards
                    if (loan?.status == 'pending')
                      _statusCard(
                        icon: LucideIcons.clock,
                        title: 'Loan Pending',
                        subtitle: 'Waiting for admin approval...',
                        color: Colors.orange,
                      ),
                    if (loan?.status == 'approved')
                      _approvedCard(context, loan),
                    if (loan?.status == 'disbursed')
                      _disbursedCard(context, loan),
                    if (loan?.status == 'overdue')
                      _statusCard(
                        icon: LucideIcons.alertTriangle,
                        title: 'Loan Overdue',
                        subtitle: 'Please repay your outstanding balance.',
                        color: Colors.red,
                      ),

                    const SizedBox(height: 4),

                    // Payment history card
                    _sectionCard(
                      title: 'Payment History',
                      trailing: loan?.loanNumber != null
                          ? Text(
                              loan!.loanNumber!,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade500,
                                fontWeight: FontWeight.w500,
                              ),
                            )
                          : null,
                      child: _paymentHistorySummary(loan),
                    ),
                    const SizedBox(height: 16),

                    // Notifications card
                    _sectionCard(
                      title: 'Notifications',
                      trailing: _unreadMessages.isNotEmpty
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black87,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${_unreadMessages.length} new',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )
                          : null,
                      child: Column(
                        children: [
                          if (loan?.status == 'approved')
                            _notifItem(
                              icon: LucideIcons.checkCircle,
                              title: 'Loan Approved!',
                              subtitle:
                                  'Waiting for admin to disburse your loan.',
                              isUnread: true,
                              time: 'Now',
                            ),
                          if (_allRecentMessages.isEmpty &&
                              loan?.status != 'approved') ...[
                            _notifItem(
                              icon: LucideIcons.bell,
                              title: 'Welcome to Jaza Fuel!',
                              subtitle: 'We are happy to have you here.',
                              isUnread: false,
                              time: '',
                            ),
                          ] else
                            ..._allRecentMessages.map((msg) {
                              final currentUserId = Provider.of<AuthProvider>(
                                context,
                                listen: false,
                              ).user?.userId;
                              final isUnread =
                                  msg['status'] == 'sent' &&
                                  msg['receiver_id'] == currentUserId;
                              return _notifItem(
                                icon: LucideIcons.headphones,
                                title: 'Support Team',
                                subtitle: msg['message_text'] ?? '',
                                isUnread: isUnread,
                                time: _fmtTime(
                                  DateTime.parse(msg['created_at']),
                                ),
                                onTap: () =>
                                    Navigator.pushNamed(context, '/support'),
                              );
                            }),
                          if (_allRecentMessages.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: GestureDetector(
                                onTap: () =>
                                    Navigator.pushNamed(context, '/support'),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'View all messages',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade500,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      LucideIcons.chevronRight,
                                      size: 14,
                                      color: Colors.grey.shade500,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          ),

          // ── Bottom CTA button ──────────────────────────────────────
          Positioned(
            bottom: 24,
            left: 20,
            right: 20,
            child: _buildCTA(context, loan),
          ),
        ],
      ),
      bottomNavigationBar: BottomNav(
        active: 'home',
        unreadCount: _unreadMessages.length,
      ),
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning,';
    if (h < 17) return 'Good afternoon,';
    return 'Good evening,';
  }

  Widget _buildNotificationButton(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final userId = Provider.of<AuthProvider>(
          context,
          listen: false,
        ).user?.userId;
        if (userId != null) {
          await BadgeStateService.markNotificationsSeen(userId);
        }
        if (mounted) {
          setState(() {
            _notificationBadgeCount = 0;
          });
        }
        if (!context.mounted) return;
        Navigator.pushNamed(context, '/support');
      },
      child: Stack(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: const Icon(
              LucideIcons.bell,
              color: Colors.black87,
              size: 18,
            ),
          ),
          if (_notificationBadgeCount > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                padding: const EdgeInsets.all(3),
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                decoration: const BoxDecoration(
                  color: Colors.black87,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  _notificationBadgeCount > 9
                      ? '9+'
                      : '$_notificationBadgeCount',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _statusCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color,
                    fontSize: 14,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(color: color.withOpacity(0.8), fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _approvedCard(BuildContext context, dynamic loan) {
    return _statusActionCard(
      color: Colors.green,
      icon: LucideIcons.checkCircle,
      title: 'Loan Approved!',
      subtitle: 'Waiting for admin to disburse your loan.',
      buttonLabel: 'DETAILS',
      onTap: () => Navigator.pushNamed(context, '/request'),
    );
  }

  Widget _disbursedCard(BuildContext context, dynamic loan) {
    return _statusActionCard(
      color: Colors.indigo,
      icon: LucideIcons.qrCode,
      title: 'Ready for Fuel!',
      subtitle: 'Show QR code at the fuel station.',
      buttonLabel: 'VIEW QR',
      onTap: () => Navigator.pushNamed(context, '/request'),
    );
  }

  Widget _statusActionCard({
    required Color color,
    required IconData icon,
    required String title,
    required String subtitle,
    required String buttonLabel,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color,
                    fontSize: 13,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: color.withOpacity(0.75), fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 36,
            child: ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                elevation: 0,
                textStyle: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.bold),
              ),
              child: Text(buttonLabel),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _paymentHistorySummary(dynamic loan) {
    final completedPayments =
        _paymentHistory.where((payment) {
          final status = payment['status']?.toString().toLowerCase();
          if (status != 'completed') return false;

          if (loan == null) return true;
          final paymentLoanId = int.tryParse(
            payment['loan_id']?.toString() ?? '',
          );
          return paymentLoanId == loan.loanId;
        }).toList()..sort(
          (a, b) =>
              DateTime.tryParse(
                b['payment_date']?.toString() ??
                    b['created_at']?.toString() ??
                    '',
              )!.compareTo(
                DateTime.tryParse(
                      a['payment_date']?.toString() ??
                          a['created_at']?.toString() ??
                          '',
                    ) ??
                    DateTime.fromMillisecondsSinceEpoch(0),
              ),
        );

    final loanDate = loan?.createdAt as DateTime?;
    final lastPaidDate = completedPayments.isNotEmpty
        ? DateTime.tryParse(
            completedPayments.first['payment_date']?.toString() ??
                completedPayments.first['created_at']?.toString() ??
                '',
          )
        : null;
    final lastPaidAmount = completedPayments.isNotEmpty
        ? double.tryParse(completedPayments.first['amount']?.toString() ?? '0')
        : null;
    final dateFmt = DateFormat('EEE, d MMM yyyy');
    final moneyFmt = NumberFormat.currency(symbol: 'UGX ', decimalDigits: 0);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _calendarDateCard(
                label: 'Loan Date',
                date: loanDate,
                emptyText: 'No loan date yet',
                footerText: loanDate != null ? dateFmt.format(loanDate) : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _calendarDateCard(
                label: 'Paid Date',
                date: lastPaidDate,
                emptyText: 'No payment yet',
                footerText: lastPaidAmount != null
                    ? moneyFmt.format(lastPaidAmount)
                    : null,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _calendarDateCard({
    required String label,
    required DateTime? date,
    required String emptyText,
    String? footerText,
  }) {
    final month = date != null
        ? DateFormat('MMM').format(date).toUpperCase()
        : '--';
    final day = date != null ? DateFormat('dd').format(date) : '--';
    final weekday = date != null ? DateFormat('EEE').format(date) : '';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade500,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: const BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(11),
                    ),
                  ),
                  child: Text(
                    month,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  day,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (weekday.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    weekday,
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            footerText ?? emptyText,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _notifItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isUnread,
    required String time,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isUnread ? Colors.grey.shade50 : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: isUnread ? Border.all(color: Colors.grey.shade200) : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isUnread ? Colors.black87 : Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 16,
                color: isUnread ? Colors.white : Colors.grey.shade500,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isUnread
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      if (time.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Text(
                          time,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade400,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade500,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              Padding(
                padding: const EdgeInsets.only(left: 8, top: 8),
                child: Icon(
                  LucideIcons.chevronRight,
                  size: 14,
                  color: Colors.grey.shade400,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCTA(BuildContext context, dynamic loan) {
    final status = loan?.status?.toLowerCase() ?? '';
    if (status == 'active' || status == 'fuelled' || status == 'overdue') {
      return SizedBox(
        width: double.infinity,
        height: 54,
        child: ElevatedButton(
          onPressed: () => Navigator.pushNamed(context, '/repay'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.black87,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            elevation: 0,
          ),
          child: const Text(
            'PAY OUTSTANDING BALANCE',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ),
      );
    }
    if (status == 'pending' || status == 'approved' || status == 'disbursed') {
      return const SizedBox.shrink();
    }
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: () => Navigator.pushNamed(context, '/request'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.black87,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
        child: const Text(
          'APPLY FOR FUEL',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  String _fmtTime(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    return DateFormat('MMM d').format(date);
  }
}
