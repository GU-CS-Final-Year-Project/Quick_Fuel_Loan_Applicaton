import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../../widgets/admin_bottom_nav.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../services/api_service.dart';


/// Generic config list screen used for Fuel Types, Loan Types, Payment Methods
class AdminConfigList extends StatefulWidget {
  final String title;
  final String apiEndpoint; // 'fuel-types' | 'loan-types' | 'payment-methods'
  final IconData icon;

  const AdminConfigList({
    super.key,
    required this.title,
    required this.apiEndpoint,
    required this.icon,
  });

  @override
  State<AdminConfigList> createState() => _AdminConfigListState();
}

class _AdminConfigListState extends State<AdminConfigList> {
  List<dynamic> _items = [];

String? _error;
Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadCachedData();
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) => _fetch());
  }

  void _loadCachedData() {
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
    List<dynamic>? cached;
    switch (widget.apiEndpoint) {
      case 'fuel-types':
        cached = dataCache.fuelTypes;
        break;
      case 'payment-methods':
        cached = dataCache.paymentMethods;
        break;
    }
    if (cached != null && cached.isNotEmpty) {
      setState(() { _items = cached!; });
    }
    _fetch();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetch() async {
    try {
      final token = Provider.of<AuthProvider>(context, listen: false).token!;
      final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
      List<dynamic> data;

      switch (widget.apiEndpoint) {
        case 'fuel-types':
          await dataCache.refreshFuelTypes(token);
          data = dataCache.fuelTypes;
          break;
        case 'payment-methods':
          await dataCache.refreshPaymentMethods(token);
          data = dataCache.paymentMethods;
          break;
        default:
          data = await ApiService.getFuelTypes(token);
      }

      if (mounted) {
        setState(() {
          _items = data;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); });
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
        title: Text(widget.title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.black87)),
      ),
      body: _error != null
              ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(LucideIcons.alertCircle, color: Colors.red, size: 48),
                  const SizedBox(height: 16),
                  Text(_error!),
                  const SizedBox(height: 16),
                  ElevatedButton(onPressed: _fetch, child: const Text('Retry')),
                ]))
      : SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Summary
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 8))],
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(widget.icon, color: Colors.white, size: 22),
                  const SizedBox(width: 12),
                  Text('${_items.length} ${widget.title}',
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ]),
              ),
              const SizedBox(height: 20),
              if (_items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(children: [
                    Icon(widget.icon, size: 60, color: Colors.grey.shade300),
                    const SizedBox(height: 16),
                    Text('No ${widget.title.toLowerCase()} found',
                        style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
                  ]),
                )
              else
                ...(_items.map((item) => _buildCard(item)).toList()),
              const SizedBox(height: 24),
            ],
          ),
        ),
      bottomNavigationBar: const AdminBottomNav(active: 'more'),
    );
  }

  Widget _buildCard(dynamic item) {
    // Try common name fields
    final name = item['label'] ?? item['name'] ?? item['method_name'] ?? item['title'] ?? 'Unknown';
    final sub = item['description'] ?? item['code'] ?? item['type'] ?? '';
    final isActive = item['is_active'] == true || item['is_active'] == 1 ||
        item['status'] == 'active' || item['status'] == 'Active' || item['active'] == true;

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
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
            child: Icon(widget.icon, color: Colors.black87, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name.toString(), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: Colors.black87)),
              if (sub.toString().isNotEmpty)
                Text(sub.toString(), style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isActive ? Colors.green.shade50 : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              isActive ? 'Active' : 'Inactive',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isActive ? Colors.green.shade700 : Colors.grey.shade500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
