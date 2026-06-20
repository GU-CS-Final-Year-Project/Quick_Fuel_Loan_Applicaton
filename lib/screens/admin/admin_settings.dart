import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/admin_bottom_nav.dart';

const _black = Color(0xFF1A1A1A);
const _grey = Color(0xFF9E9E9E);
const _pageBackground = Color(0xFFF7F7F7);
const _cardBorder = Color(0xFFEEEEEE);

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  bool _notificationsEnabled = true;

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;
    final name = user?.name ?? 'Admin User';
    final email = user?.email ?? '';
    final phone = user?.phoneNumber ?? '';
    final role = user?.roleName ?? 'Admin';
    final initials = name
        .split(' ')
        .take(2)
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
        .join();

    return Scaffold(
      backgroundColor: _pageBackground,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ── Dark header with wave ────────────────────────────────────
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                // Dark background
                Container(
                  height: 180,
                  width: double.infinity,
                  color: _black,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Profile',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Wave clip
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: ClipPath(
                    clipper: _WaveClipper(),
                    child: Container(height: 40, color: Colors.white),
                  ),
                ),

                // Avatar — overlapping the wave
                Positioned(
                  bottom: -44,
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _black,
                          border: Border.all(color: Colors.white, width: 4),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            initials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 30,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _showEditProfileSheet(context, authProvider),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black.withOpacity(0.15),
                                  blurRadius: 6),
                            ],
                          ),
                          child: const Icon(LucideIcons.pencil,
                              size: 12, color: Colors.black87),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 56),

            // ── Name + role ──────────────────────────────────────────────
            Text(name,
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _black)),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                        color: _grey, shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Text(
                  role,
                  style: const TextStyle(color: _grey, fontSize: 13),
                ),
              ],
            ),

            const SizedBox(height: 28),

            // ── Body ────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Account
                  _sectionTitle('Account'),
                  const SizedBox(height: 10),
                  _menuItem(
                    icon: LucideIcons.userCog,
                    label: 'Edit Profile',
                    onTap: () => _showEditProfileSheet(context, authProvider),
                  ),
                  _menuItem(
                    icon: LucideIcons.keyRound,
                    label: 'Change Password',
                    onTap: () =>
                        _showChangePasswordSheet(context, authProvider),
                    isLast: true,
                  ),

                  const SizedBox(height: 24),

                  // Preferences
                  _sectionTitle('Preferences'),
                  const SizedBox(height: 10),
                  _switchRowCard(),

                  const SizedBox(height: 24),

                  // About
                  _sectionTitle('About'),
                  const SizedBox(height: 10),
                  _menuItem(
                    icon: LucideIcons.info,
                    label: 'App Version',
                    onTap: null,
                    showArrow: false,
                    trailing: Text('v1.0.0',
                        style: TextStyle(
                            color: Colors.grey.shade500, fontSize: 13)),
                    isLast: true,
                  ),

                  const SizedBox(height: 28),

                  // Logout
                  GestureDetector(
                    onTap: () => _showLogoutDialog(context, authProvider),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: _black,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Text(
                        'Log Out',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),
                  Center(
                    child: Text(
                      'Jaza Fuel Admin v1.0.0',
                      style: TextStyle(
                          color: _grey.withOpacity(0.6), fontSize: 11),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AdminBottomNav(active: 'settings'),
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  Widget _sectionTitle(String title) {
    return Text(title,
        style: const TextStyle(
            fontSize: 16, fontWeight: FontWeight.bold, color: _black));
  }

  Widget _switchRowCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _cardBorder),
        boxShadow: const [
          BoxShadow(color: Color(0x0A000000), blurRadius: 14, offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(children: [
            Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                  color: const Color(0xFFF2F2F2),
                  borderRadius: BorderRadius.circular(10)),
              child: const Icon(LucideIcons.bell, color: _black, size: 18),
            ),
            const SizedBox(width: 14),
            const Text('Push Notifications',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w500, color: _black)),
          ]),
          Transform.scale(
            scale: 0.85,
            child: Switch(
              value: _notificationsEnabled,
              onChanged: (v) => setState(() => _notificationsEnabled = v),
              activeColor: Colors.white,
              activeTrackColor: _black,
              inactiveThumbColor: Colors.white,
              inactiveTrackColor: _grey.withOpacity(0.3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuItem({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    bool showArrow = true,
    bool isLast = false,
    Widget? trailing,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: isLast ? 0 : 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _cardBorder),
          boxShadow: const [
            BoxShadow(color: Color(0x0A000000), blurRadius: 14, offset: Offset(0, 4)),
          ],
        ),
        child: Row(children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
                color: const Color(0xFFF2F2F2),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: _black, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(label,
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w500, color: _black)),
          ),
          if (trailing != null) trailing,
          if (showArrow && trailing == null)
            const Icon(LucideIcons.chevronRight, size: 18, color: _grey),
        ]),
      ),
    );
  }

  // ── Edit Profile Sheet ─────────────────────────────────────────────────────
  void _showEditProfileSheet(BuildContext context, AuthProvider authProvider) {
    final user = authProvider.user;
    final nameCtrl = TextEditingController(text: user?.name ?? '');
    final emailCtrl = TextEditingController(text: user?.email ?? '');
    final phoneCtrl = TextEditingController(text: user?.phoneNumber ?? '');
    final ninCtrl = TextEditingController(text: user?.nationalIdNumber ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          bool isSaving = false;
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40, height: 4,
                        decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(2)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                            color: const Color(0xFFF2F2F2),
                            borderRadius: BorderRadius.circular(12)),
                        child: const Icon(LucideIcons.userCog,
                            color: _black, size: 20),
                      ),
                      const SizedBox(width: 12),
                      const Text('Edit Profile',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold)),
                    ]),
                    const SizedBox(height: 24),
                    _sheetField('Full Name', nameCtrl, LucideIcons.user),
                    const SizedBox(height: 14),
                    _sheetField('Email Address', emailCtrl, LucideIcons.mail,
                        type: TextInputType.emailAddress),
                    const SizedBox(height: 14),
                    _sheetField('Phone Number', phoneCtrl, LucideIcons.phone,
                        type: TextInputType.phone),
                    const SizedBox(height: 14),
                    _sheetField('National ID', ninCtrl, LucideIcons.creditCard),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                      onPressed: isSaving
                          ? null
                          : () async {
                              setSheet(() => isSaving = true);
                              final ok = await authProvider.updateProfile({
                                'user_name': nameCtrl.text.trim(),
                                'email': emailCtrl.text.trim(),
                                'phone_number': phoneCtrl.text.trim(),
                                'national_id_number': ninCtrl.text.trim(),
                              });
                              setSheet(() => isSaving = false);
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text(ok
                                    ? 'Profile updated'
                                    : authProvider.lastAuthError ?? 'Update failed'),
                                backgroundColor: ok ? Colors.green : Colors.red,
                              ));
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _black,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                      child: isSaving
                          ? const SizedBox(
                              height: 20, width: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('Save Changes',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        },
      ),
    );
  }

  // ── Change Password Sheet ──────────────────────────────────────────────────
  void _showChangePasswordSheet(
      BuildContext context, AuthProvider authProvider) {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          bool isSaving = false;
          bool obscureCurrent = true, obscureNew = true, obscureConfirm = true;
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40, height: 4,
                      decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                          color: const Color(0xFFF2F2F2),
                          borderRadius: BorderRadius.circular(12)),
                      child: const Icon(LucideIcons.keyRound,
                          color: _black, size: 20),
                    ),
                    const SizedBox(width: 12),
                    const Text('Change Password',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                  ]),
                  const SizedBox(height: 24),
                  _sheetPasswordField('Current Password', currentCtrl,
                      obscureCurrent,
                      () => setSheet(() => obscureCurrent = !obscureCurrent)),
                  const SizedBox(height: 14),
                  _sheetPasswordField('New Password', newCtrl, obscureNew,
                      () => setSheet(() => obscureNew = !obscureNew)),
                  const SizedBox(height: 14),
                  _sheetPasswordField('Confirm New Password', confirmCtrl,
                      obscureConfirm,
                      () => setSheet(() => obscureConfirm = !obscureConfirm)),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSaving
                          ? null
                          : () async {
                              if (newCtrl.text != confirmCtrl.text) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text('Passwords do not match'),
                                      backgroundColor: Colors.red),
                                );
                                return;
                              }
                              setSheet(() => isSaving = true);
                              final ok = await authProvider.updateProfile({
                                'current_password': currentCtrl.text,
                                'password': newCtrl.text,
                                'password_confirmation': confirmCtrl.text,
                              });
                              setSheet(() => isSaving = false);
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text(ok
                                    ? 'Password changed'
                                    : authProvider.lastAuthError ?? 'Failed'),
                                backgroundColor: ok ? Colors.green : Colors.red,
                              ));
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _black,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                      child: isSaving
                          ? const SizedBox(
                              height: 20, width: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('Update Password',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _sheetField(String label, TextEditingController ctrl, IconData icon,
      {TextInputType? type}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600)),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: TextField(
            controller: ctrl,
            keyboardType: type,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              prefixIcon: Icon(icon, size: 18, color: Colors.grey.shade600),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _sheetPasswordField(String label, TextEditingController ctrl,
      bool obscure, VoidCallback toggle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600)),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: TextField(
            controller: ctrl,
            obscureText: obscure,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              prefixIcon:
                  Icon(LucideIcons.lock, size: 18, color: Colors.grey.shade600),
              suffixIcon: IconButton(
                icon: Icon(obscure ? LucideIcons.eyeOff : LucideIcons.eye,
                    size: 18, color: Colors.grey),
                onPressed: toggle,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ],
    );
  }

  void _showLogoutDialog(BuildContext context, AuthProvider authProvider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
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
                  borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 28),
            Container(
              width: 64, height: 64,
              decoration: BoxDecoration(
                  color: Colors.grey.shade100, shape: BoxShape.circle),
              child: const Icon(LucideIcons.logOut,
                  size: 28, color: Colors.black87),
            ),
            const SizedBox(height: 20),
            const Text('Log Out',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87)),
            const SizedBox(height: 8),
            Text(
              'Are you sure you want to log out\nof your account?',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 14, color: Colors.grey.shade500, height: 1.5),
            ),
            const SizedBox(height: 32),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: BorderSide(color: Colors.grey.shade300),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text('Cancel',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    authProvider.logout();
                    Navigator.pushNamedAndRemoveUntil(
                        context, '/login', (r) => false);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _black,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Log Out',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600)),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

// Wave clipper — same as rider account screen
class _WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height * 0.5);
    path.quadraticBezierTo(
        size.width * 0.25, size.height, size.width * 0.5, size.height * 0.5);
    path.quadraticBezierTo(
        size.width * 0.75, 0, size.width, size.height * 0.5);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(_WaveClipper oldClipper) => false;
}
