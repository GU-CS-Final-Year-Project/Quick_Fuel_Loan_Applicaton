import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/admin_bottom_nav.dart';
import 'admin_station_staff_form.dart';

class AdminStationStaffList extends StatefulWidget {
  const AdminStationStaffList({super.key});

  @override
  State<AdminStationStaffList> createState() => _AdminStationStaffListState();
}

class _AdminStationStaffListState extends State<AdminStationStaffList> {
  List<dynamic> _all = [];
  List<dynamic> _filtered = [];
  String? _error;
  final TextEditingController _searchController = TextEditingController();
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadCachedData();
    _fetch(silent: true);
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) => _fetch(silent: true));
  }

  void _loadCachedData() {
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
    if (dataCache.stationStaff.isNotEmpty) {
      _all = dataCache.stationStaff;
      _filtered = _all;
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetch({bool silent = false}) async {
    try {
      final token = Provider.of<AuthProvider>(context, listen: false).token!;
      final dataCache = Provider.of<DataCacheProvider>(context, listen: false);

      // Skip fetch if cache is fresh and we're doing a silent background refresh
      if (silent && !dataCache.isDataStale('stationStaff')) {
        if (mounted) {
          setState(() {
            _all = dataCache.stationStaff;
            _filtered = _applySearch(_searchController.text, _all);
          });
        }
        return;
      }

      await dataCache.refreshStationStaff(token);
      if (mounted) {
        setState(() {
          _all = dataCache.stationStaff;
          _filtered = _applySearch(_searchController.text, _all);
          _error = null;
        });
      }
    } catch (e) {
      if (mounted && !silent) setState(() => _error = e.toString());
    }
  }

  List<dynamic> _applySearch(String q, List<dynamic> source) {
    if (q.isEmpty) return source;
    return source.where((s) {
      final name    = (s['full_name'] ?? '').toString().toLowerCase();
      final station = (s['station_name'] ?? '').toString().toLowerCase();
      final phone   = (s['phone_number'] ?? '').toString().toLowerCase();
      return name.contains(q.toLowerCase()) ||
          station.contains(q.toLowerCase()) ||
          phone.contains(q.toLowerCase());
    }).toList();
  }

  void _filter(String q) {
    setState(() => _filtered = _applySearch(q, _all));
  }

  Future<void> _openForm({Map<String, dynamic>? staff}) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AdminStationStaffForm(staff: staff)),
    );
    if (result == true) _fetch();
  }

  Future<void> _confirmDelete(Map<String, dynamic> staff) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Staff Member'),
        content: Text('Remove ${staff['full_name']} from the system? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final token = Provider.of<AuthProvider>(context, listen: false).token!;
      await ApiService.deleteStationStaff(token, staff['id']);
      await _fetch();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Staff member removed'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')), backgroundColor: Colors.red),
        );
      }
    }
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
        title: const Text('Station Staff', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.black87)),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.refreshCw, color: Colors.black54, size: 20),
            onPressed: _fetch,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        backgroundColor: Colors.black87,
        child: const Icon(LucideIcons.userPlus, color: Colors.white),
      ),
      body: _error != null
          ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(LucideIcons.alertCircle, color: Colors.red, size: 48),
              const SizedBox(height: 16),
              Text(_error!),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _fetch, child: const Text('Retry')),
            ]))
          : RefreshIndicator(
              onRefresh: _fetch,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    // Summary card
                    Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 8))],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(LucideIcons.users, color: Colors.white, size: 22),
                          const SizedBox(width: 12),
                          Text('${_filtered.length} Staff Members',
                              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    // Search
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        controller: _searchController,
                        onChanged: _filter,
                        decoration: InputDecoration(
                          hintText: 'Search by name, phone, station...',
                          prefixIcon: const Icon(LucideIcons.search),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.black87)),
                          filled: true, fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_filtered.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(children: [
                          Icon(LucideIcons.users, size: 60, color: Colors.grey.shade300),
                          const SizedBox(height: 16),
                          Text('No station staff found', style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: () => _openForm(),
                            icon: const Icon(LucideIcons.userPlus, size: 16),
                            label: const Text('Register Staff'),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.black87, foregroundColor: Colors.white),
                          ),
                        ]),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(children: _filtered.map((s) => _buildCard(s)).toList()),
                      ),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: const AdminBottomNav(active: 'more'),
    );
  }

  Widget _buildCard(dynamic s) {
    final name    = s['full_name'] ?? 'Unknown';
    final phone   = s['phone_number'] ?? 'N/A';
    final email   = s['email'] ?? '';
    final station = s['station_name'] ?? 'Unassigned';
    final status  = (s['status'] ?? 'active').toString().toLowerCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(color: Colors.orange.shade50, shape: BoxShape.circle),
            child: Center(child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: const TextStyle(color: Colors.deepOrange, fontWeight: FontWeight.bold, fontSize: 18),
            )),
          ),
          const SizedBox(width: 12),
          // Info
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: Colors.black87))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: status == 'active' ? Colors.green.shade50 : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    status[0].toUpperCase() + status.substring(1),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: status == 'active' ? Colors.green.shade700 : Colors.red.shade700,
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 2),
              Text(phone, style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
              if (email.isNotEmpty) Text(email, style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
              const SizedBox(height: 4),
              Row(children: [
                Icon(LucideIcons.fuel, size: 12, color: Colors.grey.shade400),
                const SizedBox(width: 4),
                Text(station, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
              ]),
            ]),
          ),
          // Actions
          Column(children: [
            IconButton(
              icon: const Icon(LucideIcons.pencil, size: 18, color: Colors.black54),
              onPressed: () => _openForm(staff: Map<String, dynamic>.from(s)),
              tooltip: 'Edit',
            ),
            IconButton(
              icon: Icon(LucideIcons.trash2, size: 18, color: Colors.red.shade400),
              onPressed: () => _confirmDelete(Map<String, dynamic>.from(s)),
              tooltip: 'Remove',
            ),
          ]),
        ],
      ),
    );
  }
}
