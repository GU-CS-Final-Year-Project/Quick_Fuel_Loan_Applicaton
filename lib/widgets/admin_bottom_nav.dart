import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

class AdminBottomNav extends StatelessWidget {
  final String active;

  const AdminBottomNav({super.key, required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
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
                onTap: () => _navigate(context, '/admin/dashboard'),
              ),
              _NavItem(
                icon: LucideIcons.fileText,
                label: 'Loans',
                isActive: active == 'loans',
                onTap: () => _navigate(context, '/admin/loans'),
              ),
              _NavItem(
                icon: LucideIcons.messageSquare,
                label: 'Messages',
                isActive: active == 'support',
                onTap: () => _navigate(context, '/admin/messages'),
              ),
              _NavItem(
                icon: LucideIcons.map,
                label: 'Map',
                isActive: active == 'map',
                onTap: () => _navigate(context, '/admin/map'),
              ),
              _NavItem(
                icon: LucideIcons.menu,
                label: 'More',
                isActive: active == 'more',
                onTap: () => _showMoreSheet(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigate(BuildContext context, String route) {
    if (ModalRoute.of(context)?.settings.name == route) return;
    // Clear the entire back stack — always navigate cleanly from root
    Navigator.pushNamedAndRemoveUntil(context, route, (r) => false);
  }

  void _showMoreSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _MoreSheet(onNavigate: (route) {
        Navigator.pop(context);
        _navigate(context, route);
      }),
    );
  }
}

class _MoreSheet extends StatelessWidget {
  final void Function(String route) onNavigate;

  const _MoreSheet({required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'More Options',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
          ),
          const SizedBox(height: 20),
          _sectionLabel('PEOPLE'),
          const SizedBox(height: 10),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 4,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 0.9,
            children: [
              _SheetItem(icon: LucideIcons.users,      label: 'Riders',       onTap: () => onNavigate('/admin/users')),
              _SheetItem(icon: LucideIcons.userCog,    label: 'Sys Users',    onTap: () => onNavigate('/admin/system_users')),
              _SheetItem(icon: LucideIcons.userCheck,  label: 'Guarantors',   onTap: () => onNavigate('/admin/guarantors')),
              _SheetItem(icon: LucideIcons.hardHat,    label: 'Stn Staff',    onTap: () => onNavigate('/admin/station_staff')),
              _SheetItem(icon: LucideIcons.keyRound,   label: 'Grant Access', onTap: () => onNavigate('/admin/grant_access')),
            ],
          ),
          const SizedBox(height: 16),
          _sectionLabel('ASSETS & FINANCE'),
          const SizedBox(height: 10),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 4,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 0.9,
            children: [
              _SheetItem(icon: LucideIcons.bike,       label: 'Bikes',        onTap: () => onNavigate('/admin/bikes')),
              _SheetItem(icon: LucideIcons.fuel,       label: 'Stations',     onTap: () => onNavigate('/admin/stations')),
              _SheetItem(icon: LucideIcons.mapPin,     label: 'Stages',       onTap: () => onNavigate('/admin/stages')),
              _SheetItem(icon: LucideIcons.creditCard, label: 'Payments',     onTap: () => onNavigate('/admin/payments')),
              _SheetItem(icon: LucideIcons.receipt,     label: 'Record Pay',   onTap: () => onNavigate('/admin/record_payment')),
              _SheetItem(icon: LucideIcons.fuel,       label: 'Pay Station',  onTap: () => onNavigate('/admin/fueled_riders')),
              _SheetItem(icon: LucideIcons.fuel,        label: 'Fueled',       onTap: () => onNavigate('/admin/fueled_riders')),
            ],
          ),
          const SizedBox(height: 16),
          _sectionLabel('CONFIGURATION'),
          const SizedBox(height: 10),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 4,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 0.9,
            children: [
              _SheetItem(icon: LucideIcons.shield,     label: 'Roles',        onTap: () => onNavigate('/admin/roles')),
              _SheetItem(icon: LucideIcons.droplet,    label: 'Fuel Types',   onTap: () => onNavigate('/admin/fuel_types')),
              _SheetItem(icon: LucideIcons.wallet,     label: 'Pay Methods',  onTap: () => onNavigate('/admin/payment_methods')),
              _SheetItem(icon: LucideIcons.settings,   label: 'Settings',     onTap: () => onNavigate('/admin/settings')),
            ],
          ),
        ],
      ),
      ),
    );
  }

  Widget _sectionLabel(String label) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: Colors.grey.shade400,
          letterSpacing: 1.2,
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
      child: SizedBox(
        width: 68,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isActive ? Colors.black87 : Colors.grey.shade500,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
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

class _SheetItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SheetItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ClipRect(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.max,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.black87, size: 20),
            ),
            const SizedBox(height: 4),
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
