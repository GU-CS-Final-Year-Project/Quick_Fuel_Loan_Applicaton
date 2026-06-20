import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../services/api_service.dart';
import '../../models/guarantor.dart';
import '../../widgets/admin_bottom_nav.dart';
import '../../widgets/delete_dialog.dart';
import 'admin_guarantor_register.dart';

class AdminGuarantorsList extends StatefulWidget {
  const AdminGuarantorsList({super.key});

  @override
  State<AdminGuarantorsList> createState() => _AdminGuarantorsListState();
}

class _AdminGuarantorsListState extends State<AdminGuarantorsList> {
  List<Guarantor> _allGuarantors = [];
  List<Guarantor> _filteredGuarantors = [];
  List<dynamic> _riders = [];
  bool _isLoadingRiders = true;
  final TextEditingController _searchController = TextEditingController();
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadCachedData();
    _fetchGuarantors(silent: true);
    _fetchRiders(silent: true);
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _fetchGuarantors(silent: true);
      _fetchRiders(silent: true);
    });
  }

  void _loadCachedData() {
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
    if (dataCache.guarantors.isNotEmpty) {
      _allGuarantors = dataCache.guarantors
          .map((json) => Guarantor.fromJson(json as Map<String, dynamic>))
          .toList();
      _filteredGuarantors = _allGuarantors;
    }
    if (dataCache.riders.isNotEmpty) {
      _riders = dataCache.riders;
      _isLoadingRiders = false;
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchGuarantors({bool silent = false}) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;

      if (token != null) {
        final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
        await dataCache.refreshGuarantors(token);

        if (mounted) {
          setState(() {
            _allGuarantors = dataCache.guarantors
                .map((json) => Guarantor.fromJson(json as Map<String, dynamic>))
                .toList();
            _filteredGuarantors = _allGuarantors;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _fetchRiders({bool silent = false}) async {
    try {
      final token = Provider.of<AuthProvider>(context, listen: false).token;
      if (token != null) {
        final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
        await dataCache.refreshRiders(token);

        if (mounted) {
          setState(() { _riders = dataCache.riders; _isLoadingRiders = false; });
        }
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingRiders = false);
    }
  }

  void _filterGuarantors(String query) {
    setState(() {
      _filteredGuarantors = _allGuarantors.where((g) {
        final nameLower = g.name.toLowerCase();
        final searchLower = query.toLowerCase();
        return nameLower.contains(searchLower);
      }).toList();
    });
  }

  void _showGuarantorDialog({Guarantor? guarantor}) {
    final nameController = TextEditingController(
      text: guarantor == null ? '' : guarantor.name,
    );
    final phoneController = TextEditingController(text: guarantor?.phoneNumber);
    final relationshipController = TextEditingController(
      text: guarantor?.relationship,
    );
    final emailController = TextEditingController(text: guarantor?.email);
    final ninController = TextEditingController(
      text: guarantor?.nationalIdNumber,
    );
    final addressController = TextEditingController(text: guarantor?.address);
    String? selectedRiderId = guarantor?.riderId.toString();
    String status = guarantor?.status ?? 'Active';
    if (status == 'Inactive') status = 'Suspended';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(guarantor == null ? 'Add Guarantor' : 'Edit Guarantor'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_isLoadingRiders)
                  const Padding(
                    padding: EdgeInsets.all(8.0),
                    child: CircularProgressIndicator(),
                  )
                else
                  DropdownButtonFormField<String>(
                    initialValue:
                        _riders.any(
                          (r) => r['rider_id'].toString() == selectedRiderId,
                        )
                        ? selectedRiderId
                        : null,
                    decoration: const InputDecoration(labelText: 'Rider'),
                    items: _riders
                        .map(
                          (r) => DropdownMenuItem(
                            value: r['rider_id'].toString(),
                            child: Text(r['name'] ?? 'Unknown'),
                          ),
                        )
                        .toList(),
                    onChanged: guarantor == null
                        ? (val) => setDialogState(() => selectedRiderId = val)
                        : null,
                    disabledHint: guarantor != null
                        ? Text(guarantor.riderName ?? 'N/A')
                        : const Text('Searching riders...'),
                  ),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Name'),
                ),
                TextField(
                  controller: phoneController,
                  decoration: const InputDecoration(labelText: 'Phone Number'),
                ),
                DropdownButtonFormField<String>(
                  initialValue:
                      [
                        'Parent',
                        'Spouse',
                        'Sibling',
                        'Relative',
                        'Cousin',
                        'Friend',
                        'Colleague',
                        'Other',
                      ].contains(relationshipController.text)
                      ? relationshipController.text
                      : null,
                  decoration: const InputDecoration(labelText: 'Relationship'),
                  items:
                      [
                            'Parent',
                            'Spouse',
                            'Sibling',
                            'Relative',
                            'Cousin',
                            'Friend',
                            'Colleague',
                            'Other',
                          ]
                          .map(
                            (rel) =>
                                DropdownMenuItem(value: rel, child: Text(rel)),
                          )
                          .toList(),
                  onChanged: (val) {
                    setDialogState(() {
                      relationshipController.text = val!;
                    });
                  },
                ),
                TextField(
                  controller: emailController,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                TextField(
                  controller: ninController,
                  decoration: const InputDecoration(
                    labelText: 'National ID Number',
                  ),
                ),
                TextField(
                  controller: addressController,
                  decoration: const InputDecoration(labelText: 'Address'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: ['Active', 'Suspended', 'Resigned']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (val) => setDialogState(() => status = val!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (selectedRiderId == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please select a rider')),
                  );
                  return;
                }
                if (nameController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Name is required')),
                  );
                  return;
                }
                try {
                  final authProvider = Provider.of<AuthProvider>(
                    context,
                    listen: false,
                  );
                  final data = {
                    'rider_id': int.parse(selectedRiderId!),
                    'name': nameController.text,
                    'phone_number': phoneController.text,
                    'relationship': relationshipController.text,
                    'email': emailController.text,
                    'national_id_number': ninController.text,
                    'address': addressController.text,
                    'status': status,
                  };
                  if (guarantor == null) {
                    await ApiService.createGuarantor(authProvider.token!, data);
                  } else {
                    await ApiService.updateGuarantor(
                      authProvider.token!,
                      guarantor.guarantorId,
                      data,
                    );
                  }
                  if (mounted) {
                    Navigator.pop(context);
                    _fetchGuarantors();
                  }
                } catch (e) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('Error: $e')));
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = _filteredGuarantors.where((g) => g.status == 'Active').length;
    final suspendedCount = _filteredGuarantors.where((g) => g.status == 'Suspended').length;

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
          'Manage Guarantors',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        centerTitle: false,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const AdminGuarantorRegister(),
            ),
          );
          // Refresh list when returning
          _fetchGuarantors();
        },
        backgroundColor: Colors.black87,
        child: const Icon(LucideIcons.userCheck, color: Colors.white),
      ),
      body: RefreshIndicator(
              onRefresh: () => _fetchGuarantors(),
              color: Colors.black87,
              child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  // Summary Stats
                  Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Summary',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${_filteredGuarantors.length} guarantors',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: _buildSummaryItem(
                                'Total Guarantors',
                                '${_filteredGuarantors.length}',
                                LucideIcons.users,
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 40,
                              color: Colors.white.withOpacity(0.3),
                            ),
                            Expanded(
                              child: _buildSummaryItem(
                                'Active',
                                '$activeCount',
                                LucideIcons.checkCircle2,
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 40,
                              color: Colors.white.withOpacity(0.3),
                            ),
                            Expanded(
                              child: _buildSummaryItem(
                                'Suspended',
                                '$suspendedCount',
                                LucideIcons.xCircle,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Search Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search by name...',
                        prefixIcon: const Icon(LucideIcons.search),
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
                          borderSide: const BorderSide(color: Colors.black87),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      onChanged: _filterGuarantors,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Guarantors List
                  if (_filteredGuarantors.isEmpty)
                    _buildEmptyState()
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'All Guarantors',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade800,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ...List.generate(_filteredGuarantors.length, (index) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _buildGuarantorCard(_filteredGuarantors[index]),
                            );
                          }),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            ),
      bottomNavigationBar: const AdminBottomNav(active: 'guarantors'),
    );
  }

  Widget _buildGuarantorCard(Guarantor guarantor) {
    return Dismissible(
      key: Key('guarantor_${guarantor.guarantorId}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(LucideIcons.trash, color: Colors.white),
      ),
      confirmDismiss: (direction) async {
        return await DeleteDialog.show(
          context,
          title: 'Delete Guarantor',
          subtitle: guarantor.name,
          message: 'This will permanently remove the guarantor.',
        );
      },
      onDismissed: (direction) async {
        try {
          final authProvider = Provider.of<AuthProvider>(
            context,
            listen: false,
          );
          final token = authProvider.token;
          if (token != null) {
            await ApiService.deleteGuarantor(token, guarantor.guarantorId);
            setState(() {
              _allGuarantors.removeWhere(
                (g) => g.guarantorId == guarantor.guarantorId,
              );
              _filteredGuarantors.removeWhere(
                (g) => g.guarantorId == guarantor.guarantorId,
              );
            });
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Guarantor deleted successfully')),
              );
            }
          }
        } catch (e) {
          if (mounted) {
            setState(() => _fetchGuarantors());
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('Error: $e')));
          }
        }
      },
      child: GestureDetector(
        onTap: () => _showGuarantorDetails(guarantor),        child: Container(
          padding: const EdgeInsets.all(16),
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
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.08),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        guarantor.name.isNotEmpty ? guarantor.name.substring(0, 1).toUpperCase() : '?',
                        style: const TextStyle(
                          color: Colors.black87,
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          guarantor.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          guarantor.phoneNumber ?? 'No Phone',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: guarantor.status == 'Active'
                          ? Colors.green.shade50
                          : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          guarantor.status == 'Active'
                              ? LucideIcons.checkCircle
                              : LucideIcons.xCircle,
                          size: 12,
                          color: guarantor.status == 'Active'
                              ? Colors.green.shade700
                              : Colors.red.shade700,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          guarantor.status,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: guarantor.status == 'Active'
                                ? Colors.green.shade700
                                : Colors.red.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        LucideIcons.users,
                        size: 14,
                        color: Colors.grey.shade500,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Rider: ${guarantor.riderName ?? "N/A"}',
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  Icon(
                    LucideIcons.chevronRight,
                    size: 16,
                    color: Colors.grey.shade400,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showGuarantorDetails(Guarantor guarantor) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            guarantor.name,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Rider: ${guarantor.riderName ?? "N/A"}',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AdminGuarantorRegister(),
                            settings: RouteSettings(
                              arguments: {
                                'guarantor_id': guarantor.guarantorId,
                                'rider_id': guarantor.riderId,
                                'rider_name': guarantor.riderName,
                                'name': guarantor.name,
                                'phone_number': guarantor.phoneNumber,
                                'relationship': guarantor.relationship,
                                'email': guarantor.email,
                                'national_id_number': guarantor.nationalIdNumber,
                                'address': guarantor.address,
                                'status': guarantor.status,
                              },
                            ),
                          ),
                        );
                        _fetchGuarantors();
                      },
                      icon: const Icon(LucideIcons.pencil, color: Colors.black87),
                      tooltip: 'Edit Guarantor',
                    ),
                  ],
                ),
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDetailItem(
                      LucideIcons.phone,
                      'Phone',
                      guarantor.phoneNumber ?? 'N/A',
                    ),
                    _buildDetailItem(
                      LucideIcons.users,
                      'Relationship',
                      guarantor.relationship ?? 'N/A',
                    ),
                    _buildDetailItem(
                      LucideIcons.mail,
                      'Email',
                      guarantor.email ?? 'N/A',
                    ),
                    _buildDetailItem(
                      LucideIcons.creditCard,
                      'NIN',
                      guarantor.nationalIdNumber ?? 'N/A',
                    ),
                    _buildDetailItem(
                      LucideIcons.home,
                      'Address',
                      guarantor.address ?? 'N/A',
                    ),
                    _buildDetailItem(
                      LucideIcons.activity,
                      'Status',
                      guarantor.status,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(
                LucideIcons.userCheck,
                size: 60,
                color: Colors.grey.shade400,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No Guarantors Found',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'No guarantors match your search',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 24),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withOpacity(0.9),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildDetailItem(IconData icon, String label, String? value) {
    if (value == null || value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.grey.shade600, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
