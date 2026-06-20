import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class AdminDrawer extends StatelessWidget {
  final String active;

  const AdminDrawer({super.key, required this.active});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;

    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(color: Color(0xFF6A1B9A)),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              child: Text(
                (user?.name != null && user!.name.isNotEmpty)
                    ? user.name.substring(0, 1).toUpperCase()
                    : 'A',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF6A1B9A),
                ),
              ),
            ),
            accountName: Text(
              user?.name ?? 'Admin User',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            accountEmail: Text(user?.email ?? user?.phoneNumber ?? ''),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _DrawerItem(
                  icon: LucideIcons.layoutDashboard,
                  label: 'Dashboard',
                  isActive: active == 'dashboard',
                  onTap: () => _navigate(context, '/admin/dashboard'),
                ),
                _DrawerItem(
                  icon: LucideIcons.users,
                  label: 'Manage Riders',
                  isActive: active == 'users',
                  onTap: () => _navigate(context, '/admin/users'),
                ),
                _DrawerItem(
                  icon: LucideIcons.fileText,
                  label: 'Loan Requests',
                  isActive: active == 'loans',
                  onTap: () => _navigate(context, '/admin/loans'),
                ),
                _DrawerItem(
                  icon: LucideIcons.map,
                  label: 'Rider Map',
                  isActive: active == 'map',
                  onTap: () => _navigate(context, '/admin/map'),
                ),
                const Divider(),
                _DrawerItem(
                  icon: LucideIcons.bike,
                  label: 'Manage Bikes',
                  isActive: active == 'bikes',
                  onTap: () => _navigate(context, '/admin/bikes'),
                ),
                _DrawerItem(
                  icon: LucideIcons.fuel,
                  label: 'Fuel Stations',
                  isActive: active == 'stations',
                  onTap: () => _navigate(context, '/admin/stations'),
                ),
                _DrawerItem(
                  icon: LucideIcons.mapPin,
                  label: 'Stages',
                  isActive: active == 'stages',
                  onTap: () => _navigate(context, '/admin/stages'),
                ),
                _DrawerItem(
                  icon: LucideIcons.userCheck,
                  label: 'Guarantors',
                  isActive: active == 'guarantors',
                  onTap: () => _navigate(context, '/admin/guarantors'),
                ),
                const Divider(),
                _DrawerItem(
                  icon: LucideIcons.settings,
                  label: 'Settings',
                  isActive: active == 'settings',
                  onTap: () => _navigate(context, '/admin/settings'),
                ),
                const Divider(),
                _DrawerItem(
                  icon: LucideIcons.users,
                  label: 'System Users',
                  isActive: active == 'system_users',
                  onTap: () => _navigate(context, '/admin/system_users'),
                ),
                _DrawerItem(
                  icon: LucideIcons.shield,
                  label: 'Manage Roles',
                  isActive: active == 'roles',
                  onTap: () => _navigate(context, '/admin/roles'),
                ),
                _DrawerItem(
                  icon: LucideIcons.messageSquare,
                  label: 'Support Messages',
                  isActive: active == 'support',
                  onTap: () => _navigate(context, '/admin/messages'),
                ),
              ],
            ),
          ),
          const Divider(),
          _DrawerItem(
            icon: LucideIcons.logOut,
            label: 'Logout',
            isActive: false,
            onTap: () {
              // Close drawer first
              Navigator.pop(context);
              // Perform logout
              authProvider.logout();
              // Navigate to login and remove all previous routes
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/login',
                (route) => false,
              );
            },
            textColor: Colors.red,
            iconColor: Colors.red,
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _navigate(BuildContext context, String routeName) {
    // If we are already on this route, just close the drawer
    if (ModalRoute.of(context)?.settings.name == routeName) {
      Navigator.pop(context);
    } else {
      // Close drawer and replace current screen
      Navigator.pop(context);
      Navigator.pushReplacementNamed(context, routeName);
    }
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final Color? textColor;
  final Color? iconColor;

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.textColor,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive
        ? const Color(0xFF6A1B9A)
        : (textColor ?? Colors.grey.shade800);
    final iconColorFinal = isActive
        ? const Color(0xFF6A1B9A)
        : (iconColor ?? Colors.grey.shade600);

    return ListTile(
      leading: Icon(icon, color: iconColorFinal),
      title: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
        ),
      ),
      selected: isActive,
      selectedTileColor: const Color(0xFF6A1B9A).withOpacity(0.1),
      onTap: onTap,
    );
  }
}
