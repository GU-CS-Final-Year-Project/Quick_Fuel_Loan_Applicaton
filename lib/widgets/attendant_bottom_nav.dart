import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

const _activeColor = Color(0xFFFF6F00);
const _inactiveColor = Color(0xFF9E9E9E);

class AttendantBottomNav extends StatelessWidget {
  final String active;
  const AttendantBottomNav({super.key, required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade100, width: 1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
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
                icon: LucideIcons.layoutDashboard,
                label: 'Dashboard',
                isActive: active == 'dashboard',
                onTap: () => Navigator.pushReplacementNamed(
                    context, '/attendant/dashboard'),
              ),
              _NavItem(
                icon: LucideIcons.qrCode,
                label: 'Scan',
                isActive: active == 'scan',
                onTap: () => Navigator.pushReplacementNamed(
                    context, '/attendant/scan'),
              ),
              _NavItem(
                icon: LucideIcons.users,
                label: 'Riders',
                isActive: active == 'riders',
                onTap: () => Navigator.pushReplacementNamed(
                    context, '/attendant/riders'),
              ),
              _NavItem(
                icon: LucideIcons.messageCircle,
                label: 'Messages',
                isActive: active == 'messages',
                onTap: () => Navigator.pushReplacementNamed(
                    context, '/attendant/messages'),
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

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: isActive
              ? const Color(0xFFFFF3E0)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isActive ? _activeColor : _inactiveColor,
              size: 22,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight:
                    isActive ? FontWeight.bold : FontWeight.w500,
                color: isActive ? _activeColor : _inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
