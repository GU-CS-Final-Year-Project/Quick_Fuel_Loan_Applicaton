import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../services/badge_state_service.dart';

class BottomNav extends StatefulWidget {
  final String active;
  final int unreadCount;

  const BottomNav({super.key, required this.active, this.unreadCount = 0});

  @override
  State<BottomNav> createState() => _BottomNavState();
}

class _BottomNavState extends State<BottomNav> {
  int _historyBadge = 0;
  int _messageBadge = 0;
  Timer? _pollingTimer;
  int? _lastUserId;

  @override
  void initState() {
    super.initState();
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _refreshBadges(),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = Provider.of<AuthProvider>(
      context,
      listen: false,
    ).user?.userId;
    if (_lastUserId != userId) {
      _lastUserId = userId;
      _refreshBadges();
    }
  }

  @override
  void didUpdateWidget(covariant BottomNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) {
      _refreshBadges();
    }
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshBadges() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      final userId = authProvider.user?.userId;
      if (token == null || userId == null) return;

      final loans = await ApiService.getLoans(token);
      final paymentsData = await ApiService.getPaymentHistory(
        token,
        perPage: 20,
      );
      final messages = await ApiService.getSupportMessages(token);

      final historyLastSeen = await BadgeStateService.getHistoryLastSeen(
        userId,
      );
      final historyBadge = widget.active == 'history'
          ? 0
          : BadgeStateService.countUnseenHistory(
              loans: loans,
              payments: List<dynamic>.from(paymentsData['data'] ?? []),
              lastSeen: historyLastSeen,
            );

      final unreadMessages = messages.where((m) {
        return m['status'] == 'sent' && m['receiver_id'] == userId;
      }).length;
      final messageBadge = widget.active == 'messages' ? 0 : unreadMessages;

      if (!mounted) return;
      setState(() {
        _historyBadge = historyBadge;
        _messageBadge = widget.unreadCount > messageBadge
            ? widget.unreadCount
            : messageBadge;
      });
    } catch (_) {}
  }

  Future<void> _openHistory() async {
    final userId = Provider.of<AuthProvider>(
      context,
      listen: false,
    ).user?.userId;
    if (userId != null) {
      await BadgeStateService.markHistorySeen(userId);
    }
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/history');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                icon: LucideIcons.home,
                label: 'Home',
                isActive: widget.active == 'home',
                onTap: () => Navigator.pushReplacementNamed(context, '/'),
              ),
              _NavItem(
                icon: LucideIcons.history,
                label: 'History',
                isActive: widget.active == 'history',
                badge: _historyBadge,
                onTap: _openHistory,
              ),
              _NavItem(
                icon: LucideIcons.messageCircle,
                label: 'Messages',
                isActive: widget.active == 'messages',
                badge: _messageBadge,
                onTap: () =>
                    Navigator.pushReplacementNamed(context, '/support'),
              ),
              _NavItem(
                icon: LucideIcons.mapPin,
                label: 'Maps',
                isActive: widget.active == 'maps',
                onTap: () => Navigator.pushReplacementNamed(context, '/maps'),
              ),
              _NavItem(
                icon: LucideIcons.user,
                label: 'Account',
                isActive: widget.active == 'account',
                onTap: () =>
                    Navigator.pushReplacementNamed(context, '/account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final int badge;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 68,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  icon,
                  color: isActive ? Colors.black87 : Colors.grey.shade500,
                  size: 24,
                ),
                if (badge > 0)
                  Positioned(
                    right: -6,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Colors.black87,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        badge > 9 ? '9+' : '$badge',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: isActive ? Colors.black87 : Colors.grey.shade500,
              ),
            ),
            if (isActive)
              Container(
                margin: const EdgeInsets.only(top: 4),
                width: 4,
                height: 4,
                decoration: const BoxDecoration(
                  color: Colors.black87,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
