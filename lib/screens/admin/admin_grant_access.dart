import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../services/api_service.dart';

class AdminGrantAccess extends StatefulWidget {
  const AdminGrantAccess({super.key});

  @override
  State<AdminGrantAccess> createState() => _AdminGrantAccessState();
}

class _AdminGrantAccessState extends State<AdminGrantAccess>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  bool _isSubmitting = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  List<dynamic> _riders = [];
  List<dynamic> _staff = [];
  List<dynamic> _roles = [];

  // Selected person
  dynamic _selectedPerson;
  String _selectedType = 'rider'; // 'rider' or 'station_staff'

  // Form
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  List<int> _selectedRoleIds = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          _selectedPerson = null;
          _selectedType = _tabController.index == 0 ? 'rider' : 'station_staff';
        });
      }
    });
    _loadCachedData();
    _loadData(silent: true);
  }

  void _loadCachedData() {
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
    final grantable = dataCache.grantableUsers;
    if (grantable != null) {
      _riders = grantable['riders'] ?? [];
      _staff = grantable['station_staff'] ?? [];
    }
    if (dataCache.roles.isNotEmpty) {
      _roles = dataCache.roles;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _loadData({bool silent = false}) async {
    try {
      final token = Provider.of<AuthProvider>(context, listen: false).token!;
      final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
      await Future.wait([
        dataCache.refreshGrantableUsers(token),
        dataCache.refreshRoles(token),
      ]);
      if (mounted) {
        final grantable = dataCache.grantableUsers;
        setState(() {
          _riders = grantable?['riders'] ?? [];
          _staff = grantable?['station_staff'] ?? [];
          _roles = dataCache.roles;
        });
      }
    } catch (e) {
      if (mounted) {
        _showSnack('Error loading data: $e', isError: true);
      }
    }
  }

  Future<void> _submit() async {
    if (_selectedPerson == null) {
      _showSnack('Please select a person first', isError: true);
      return;
    }
    if (_selectedRoleIds.isEmpty) {
      _showSnack('Please select at least one role', isError: true);
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final token = Provider.of<AuthProvider>(context, listen: false).token!;
      await ApiService.grantSystemAccess(token, {
        'person_type': _selectedType,
        'person_id': _selectedPerson['id'],
        'password': _passwordController.text,
        'role_ids': _selectedRoleIds,
      });

      if (mounted) {
        _showSnack('Access granted to ${_selectedPerson['name']}!');
        // Refresh list — remove granted person
        await _loadData();
        setState(() {
          _selectedPerson = null;
          _passwordController.clear();
          _confirmController.clear();
          _selectedRoleIds = [];
        });
      }
    } catch (e) {
      if (mounted) _showSnack('$e', isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft, color: Colors.black87),
          onPressed: () => Navigator.pushReplacementNamed(context, '/admin/dashboard'),
        ),
        title: const Text(
          'Grant System Access',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ),
      body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Header card ──────────────────────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(LucideIcons.keyRound,
                                color: Colors.white, size: 22),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Grant System Access',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16)),
                                SizedBox(height: 2),
                                Text(
                                  'Give an existing person a login account',
                                  style: TextStyle(
                                      color: Colors.white70, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ]),
                        const SizedBox(height: 16),
                        Row(children: [
                          _statChip(LucideIcons.bike, '${_riders.length}',
                              'Riders without access'),
                          const SizedBox(width: 10),
                          _statChip(LucideIcons.hardHat, '${_staff.length}',
                              'Staff without access'),
                        ]),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Tab selector ─────────────────────────────────
                  _buildSectionCard(
                    title: 'SELECT PERSON TYPE',
                    icon: LucideIcons.users,
                    child: Column(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TabBar(
                            controller: _tabController,
                            indicator: BoxDecoration(
                              color: Colors.black87,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            indicatorSize: TabBarIndicatorSize.tab,
                            labelColor: Colors.white,
                            unselectedLabelColor: Colors.black54,
                            labelStyle: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 13),
                            dividerColor: Colors.transparent,
                            tabs: [
                              Tab(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(LucideIcons.bike, size: 16),
                                    const SizedBox(width: 6),
                                    Text('Riders (${_riders.length})'),
                                  ],
                                ),
                              ),
                              Tab(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(LucideIcons.hardHat, size: 16),
                                    const SizedBox(width: 6),
                                    Text('Staff (${_staff.length})'),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 220,
                          child: TabBarView(
                            controller: _tabController,
                            children: [
                              _buildPersonList(_riders, 'rider'),
                              _buildPersonList(_staff, 'station_staff'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Selected person preview ──────────────────────
                  if (_selectedPerson != null) ...[
                    _buildSectionCard(
                      title: 'SELECTED PERSON',
                      icon: LucideIcons.userCheck,
                      child: Row(children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.black87,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              (_selectedPerson['name'] as String)
                                  .substring(0, 1)
                                  .toUpperCase(),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _selectedPerson['name'] ?? '',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                    color: Colors.black87),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _selectedPerson['email'] ?? 'No email',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600),
                              ),
                              Text(
                                _selectedPerson['phone_number'] ?? '',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade500),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.green.shade200),
                          ),
                          child: Text(
                            _selectedType == 'rider' ? 'Rider' : 'Staff',
                            style: TextStyle(
                                fontSize: 11,
                                color: Colors.green.shade700,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // ── Credentials form ─────────────────────────────
                  _buildSectionCard(
                    title: 'LOGIN CREDENTIALS',
                    icon: LucideIcons.lock,
                    child: Form(
                      key: _formKey,
                      child: Column(children: [
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Password required';
                            if (v.length < 8) return 'Min 8 characters';
                            return null;
                          },
                          decoration: _inputDec(
                            'Password',
                            LucideIcons.lock,
                            suffix: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? LucideIcons.eyeOff
                                    : LucideIcons.eye,
                                size: 18,
                                color: Colors.grey.shade500,
                              ),
                              onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _confirmController,
                          obscureText: _obscureConfirm,
                          validator: (v) {
                            if (v != _passwordController.text) {
                              return 'Passwords do not match';
                            }
                            return null;
                          },
                          decoration: _inputDec(
                            'Confirm Password',
                            LucideIcons.lock,
                            suffix: IconButton(
                              icon: Icon(
                                _obscureConfirm
                                    ? LucideIcons.eyeOff
                                    : LucideIcons.eye,
                                size: 18,
                                color: Colors.grey.shade500,
                              ),
                              onPressed: () => setState(
                                  () => _obscureConfirm = !_obscureConfirm),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () {
                              const def = 'Rider@1234';
                              _passwordController.text = def;
                              _confirmController.text = def;
                              setState(() {});
                            },
                            icon: const Icon(LucideIcons.zap,
                                size: 14, color: Colors.black54),
                            label: const Text('Use default (Rider@1234)',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.black54)),
                          ),
                        ),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Roles ────────────────────────────────────────
                  _buildSectionCard(
                    title: 'ASSIGN ROLES',
                    icon: LucideIcons.shield,
                    child: _roles.isEmpty
                        ? Text('No roles available',
                            style: TextStyle(color: Colors.grey.shade500))
                        : Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _roles.map((role) {
                              final int id = role['role_id'];
                              final String name = role['role_name'];
                              final bool selected =
                                  _selectedRoleIds.contains(id);
                              return FilterChip(
                                label: Text(name),
                                selected: selected,
                                onSelected: (val) => setState(() {
                                  if (val) {
                                    _selectedRoleIds.add(id);
                                  } else {
                                    _selectedRoleIds.remove(id);
                                  }
                                }),
                                selectedColor: Colors.black87,
                                checkmarkColor: Colors.white,
                                labelStyle: TextStyle(
                                  color: selected
                                      ? Colors.white
                                      : Colors.black87,
                                  fontWeight: selected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  fontSize: 13,
                                ),
                                backgroundColor: Colors.grey.shade100,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  side: BorderSide(
                                    color: selected
                                        ? Colors.black87
                                        : Colors.grey.shade300,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                  ),
                  const SizedBox(height: 24),

                  // ── Submit ───────────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: _isSubmitting ? null : _submit,
                      icon: _isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2),
                            )
                          : const Icon(LucideIcons.keyRound, size: 18),
                      label: Text(
                        _isSubmitting ? 'Granting Access...' : 'GRANT ACCESS',
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black87,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        elevation: 2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  // ── Person list ────────────────────────────────────────────────────────
  Widget _buildPersonList(List<dynamic> people, String type) {
    if (people.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(LucideIcons.checkCircle,
                size: 36, color: Colors.green.shade400),
            const SizedBox(height: 8),
            Text(
              'Everyone already has access',
              style:
                  TextStyle(color: Colors.grey.shade500, fontSize: 13),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      itemCount: people.length,
      separatorBuilder: (_, __) =>
          Divider(height: 1, color: Colors.grey.shade100),
      itemBuilder: (_, i) {
        final p = people[i];
        final isSelected = _selectedPerson != null &&
            _selectedPerson['id'] == p['id'] &&
            _selectedType == type;

        return InkWell(
          onTap: () => setState(() {
            _selectedPerson = p;
            _selectedType = type;
          }),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? Colors.black87.withOpacity(0.06)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: isSelected
                  ? Border.all(color: Colors.black87.withOpacity(0.3))
                  : null,
            ),
            child: Row(children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.black87
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    (p['name'] as String).substring(0, 1).toUpperCase(),
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.black54,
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
                      p['name'] ?? '',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: isSelected
                            ? Colors.black87
                            : Colors.black87,
                      ),
                    ),
                    Text(
                      p['email'] ?? p['phone_number'] ?? '',
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey.shade500),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (isSelected)
                const Icon(LucideIcons.checkCircle,
                    size: 18, color: Colors.black87),
            ]),
          ),
        );
      },
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────
  Widget _statChip(IconData icon, String count, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, color: Colors.white70, size: 14),
              const SizedBox(width: 6),
              Text(count,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16)),
            ]),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white60, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black87.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 18, color: Colors.black87),
              ),
              const SizedBox(width: 12),
              Text(title,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                      letterSpacing: 0.5)),
            ]),
          ),
          Padding(padding: const EdgeInsets.all(16), child: child),
        ],
      ),
    );
  }

  InputDecoration _inputDec(String label, IconData icon, {Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 18, color: Colors.grey.shade600),
      suffixIcon: suffix,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.black87, width: 2),
      ),
      filled: true,
      fillColor: Colors.grey.shade50,
      labelStyle: TextStyle(color: Colors.grey.shade700),
      floatingLabelStyle: const TextStyle(color: Colors.black87),
    );
  }
}
