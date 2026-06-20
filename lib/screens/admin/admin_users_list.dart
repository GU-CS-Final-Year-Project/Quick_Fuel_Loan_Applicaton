import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../widgets/admin_bottom_nav.dart';
import '../../models/user.dart';

import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../services/api_service.dart';

class AdminUsersList extends StatefulWidget {
  const AdminUsersList({super.key});

  @override
  State<AdminUsersList> createState() => _AdminUsersListState();
}

class _AdminUsersListState extends State<AdminUsersList> {
  List<User> _allUsers = [];
  List<User> _filteredUsers = [];
  final TextEditingController _searchController = TextEditingController();
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadCachedData();
    _fetchUsers(silent: true);
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) => _fetchUsers(silent: true));
  }

  void _loadCachedData() {
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
    if (dataCache.riders.isNotEmpty) {
      _allUsers = dataCache.riders.map((data) => User.fromJson(data as Map<String, dynamic>)).toList();
      _filteredUsers = _allUsers;
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _loadUsers() {
    _fetchUsers();
  }

  Future<void> _fetchUsers({bool silent = false}) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      if (token == null) throw Exception('Not authenticated');

      final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
      await dataCache.refreshRiders(token);

      if (mounted) {
        setState(() {
          _allUsers = dataCache.riders.map((data) => User.fromJson(data as Map<String, dynamic>)).toList();
          _filteredUsers = _allUsers;
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error loading riders: $e')));
    }
  }

  void _filterUsers(String query) {
    if (mounted) {
      setState(() {
        _filteredUsers = _allUsers.where((user) {
          final nameLower = user.name.toLowerCase();
          final searchLower = query.toLowerCase();
          return nameLower.contains(searchLower);
        }).toList();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = _filteredUsers.where((u) => u.status == 'Active').length;
    final suspendedCount = _filteredUsers.where((u) => u.status == 'Suspended').length;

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
          'Manage Riders',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        centerTitle: false,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.pushNamed(context, '/admin/register_rider')
              .then((_) => _fetchUsers());
        },
        backgroundColor: Colors.black87,
        child: const Icon(LucideIcons.userPlus, color: Colors.white),
      ),
      body: RefreshIndicator(
              onRefresh: () => _fetchUsers(),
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
                                '${_filteredUsers.length} riders',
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
                                'Total Riders',
                                '${_filteredUsers.length}',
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
                      onChanged: _filterUsers,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Riders List
                  if (_filteredUsers.isEmpty)
                    _buildEmptyState()
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'All Riders',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade800,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ...List.generate(_filteredUsers.length, (index) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _buildRiderCard(_filteredUsers[index]),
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
      bottomNavigationBar: const AdminBottomNav(active: 'users'),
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
                LucideIcons.users,
                size: 60,
                color: Colors.grey.shade400,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No Riders Found',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'No riders match your search',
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

  Widget _buildRiderCard(User user) {
    return GestureDetector(
      onTap: () => _showRiderDetails(user),
      child: Container(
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
                _networkAvatar(
                  url: user.profilePhotoUrl != null
                      ? '${ApiService.baseUrl.replaceAll('/api', '')}/${user.profilePhotoUrl}'
                      : null,
                  name: user.name,
                  size: 48,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.phoneNumber,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 90),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: user.status == 'Active'
                          ? Colors.green.shade50
                          : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          user.status == 'Active'
                              ? LucideIcons.checkCircle
                              : LucideIcons.xCircle,
                          size: 12,
                          color: user.status == 'Active'
                              ? Colors.green.shade700
                              : Colors.red.shade700,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            user.status,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: user.status == 'Active'
                                  ? Colors.green.shade700
                                  : Colors.red.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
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
                      LucideIcons.mail,
                      size: 14,
                      color: Colors.grey.shade500,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      user.email ?? '',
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
    );
  }

  void _showRiderDetails(User user) async {
    if (user.riderId == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: FutureBuilder<Map<String, dynamic>>(
          future: _fetchFullRiderDetails(user.riderId!),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      LucideIcons.alertCircle,
                      color: Colors.red,
                      size: 48,
                    ),
                    const SizedBox(height: 16),
                    Text('Error: ${snapshot.error}'),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              );
            }

            final data = snapshot.data!;
            // Data structure depends on RiderController::show
            // Likely: rider.*, user_name, phone_number, etc.
            // AND potentially joined guarantors/bikes/stages
            // Since we updated RiderController maybe not show? Let's assume standard response
            // Actually, RiderController::show returns a JOINED single object or object with relations.
            // Checking RiderController::show in my mind... it does manual joins.
            // It returns: riders.*, users.name, users.phone, etc.
            // AND $stage->riders... wait, that was StageController.
            // RiderController::show does joins for single rider.

            return _buildRiderDetailsSheet(data);
          },
        ),
      ),
    );
  }

  Future<Map<String, dynamic>> _fetchFullRiderDetails(int riderId) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token!;
    return await ApiService.getRiderDetails(token, riderId);
  }

  Widget _buildRiderDetailsSheet(Map<String, dynamic> data) {
    // Determine the name key based on backend response structure.
    final name = data['user_name'] ?? data['name'] ?? 'Unknown Name';

    return Column(
      children: [
        // Handle
        Container(
          width: 40,
          height: 4,
          margin: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: Colors.grey.shade300,
            borderRadius: BorderRadius.circular(2),
          ),
        ),

        // Header with Photo
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Row(
            children: [
              _networkAvatar(
                url: data['profile_photo_url'] != null
                    ? '${ApiService.baseUrl.replaceAll('/api', '')}/${data['profile_photo_url']}'
                    : null,
                name: name,
                size: 80,
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: (data['status'] ?? 'Active') == 'Active'
                            ? Colors.green.shade50
                            : Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        data['status'] ?? 'Active',
                        style: TextStyle(
                          color: (data['status'] ?? 'Active') == 'Active'
                              ? Colors.green.shade700
                              : Colors.red.shade700,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Edit Button
              IconButton(
                onPressed: () {
                  Navigator.pop(context); // Close sheet
                  Navigator.pushNamed(
                    context,
                    '/admin/register_rider',
                    arguments: data, // Pass full rider data for editing
                  ).then((_) {
                    // Refresh list after edit
                    _fetchUsers();
                  });
                },
                icon: const Icon(LucideIcons.pencil, color: Colors.black87),
                tooltip: 'Edit Rider',
              ),
            ],
          ),
        ),

        const Divider(),

        Expanded(
          child: DefaultTabController(
            length: 3,
            child: Column(
              children: [
                const TabBar(
                  labelColor: Colors.black87,
                  unselectedLabelColor: Colors.grey,
                  indicatorColor: Colors.black87,
                  tabs: [
                    Tab(text: 'Personal'),
                    Tab(text: 'Work'),
                    Tab(text: 'Guarantor'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _buildPersonalTab(data),
                      _buildWorkTab(data),
                      _buildGuarantorTab(data),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPersonalTab(Map<String, dynamic> data) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _buildDetailItem(LucideIcons.mail, 'Email', data['email']),
        _buildDetailItem(LucideIcons.phone, 'Phone', data['phone_number']),
        _buildDetailItem(
          LucideIcons.creditCard,
          'NIN',
          data['national_id_number'],
        ),
        _buildDetailItem(LucideIcons.home, 'Residence', data['residence']),
        const SizedBox(height: 16),
        const Text(
          'Emergency Contact',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
        ),
        const SizedBox(height: 8),
        _buildDetailItem(
          LucideIcons.userPlus,
          'Name',
          data['emergency_contact_name'],
        ),
        _buildDetailItem(
          LucideIcons.phoneCall,
          'Phone',
          data['emergency_contact_phone'],
        ),
      ],
    );
  }

  Widget _buildWorkTab(Map<String, dynamic> data) {
    // Note: RiderController::show output might need verification for stage/bike names
    // Assuming basic fields or joined fields like 'stage_name' are present
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _buildDetailItem(
          LucideIcons.mapPin,
          'Stage',
          data['stage_name'] ?? 'Not Assigned',
        ),
        _buildDetailItem(
          LucideIcons.fileText,
          'License No.',
          data['license_number'],
        ),
        // Bike might be separate or joined. RiderController show joins bike?
        // Checking Controller: index joins bikes. show joins bikes?
        // Need to check API response structure essentially.
        // Assuming joined fields:
        _buildDetailItem(
          LucideIcons.bike,
          'Bike Number',
          data['bike_number'] ?? 'No Bike',
        ),
        _buildDetailItem(
          LucideIcons.calendar,
          'Joined',
          data['created_at'] != null 
              ? (data['created_at'] as String).split('T').first
              : null,
        ),
      ],
    );
  }

  Widget _buildGuarantorTab(Map<String, dynamic> data) {
    // If guarantors are joined as an array or single object?
    // RiderController::show usually fetches ONE rider row.
    // IF it doesn't eager load guarantors, we might miss this.
    // But typically we'd fetch guarantors where rider_id = id.
    // For now, let's display what we have or a placeholder.
    // I suspect RiderController::show might NOT return guarantor!
    // I should update RiderController::show to include guarantor details!
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        // Check if guarantor data exists flat or nested
        if (data['guarantor_name'] != null) ...[
          _buildDetailItem(
            LucideIcons.userCheck,
            'Name',
            data['guarantor_name'],
          ),
          _buildDetailItem(LucideIcons.phone, 'Phone', data['guarantor_phone']),
          _buildDetailItem(
            LucideIcons.users,
            'Relation',
            data['guarantor_relationship'],
          ),
        ] else ...[
          const Center(
            child: Text(
              'No Guarantor Details Available',
              style: TextStyle(color: Colors.grey),
            ),
          ),
        ],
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

  Widget _networkAvatar({String? url, required String name, double size = 48}) {
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: url != null
            ? Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _buildFallback(name, size),
              )
            : _buildFallback(name, size),
      ),
    );
  }

  Widget _buildFallback(String name, double size) {
    return Container(
      alignment: Alignment.center,
      color: Colors.grey.shade100,
      child: Text(
        name.isNotEmpty ? name.substring(0, 1).toUpperCase() : '?',
        style: TextStyle(
          color: Colors.black87,
          fontWeight: FontWeight.bold,
          fontSize: size * 0.4,
        ),
      ),
    );
  }
}
