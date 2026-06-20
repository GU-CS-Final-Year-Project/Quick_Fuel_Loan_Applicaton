import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../services/api_service.dart';

class AdminStationStaffForm extends StatefulWidget {
  final Map<String, dynamic>? staff; // null = create, non-null = edit

  const AdminStationStaffForm({super.key, this.staff});

  @override
  State<AdminStationStaffForm> createState() => _AdminStationStaffFormState();
}

class _AdminStationStaffFormState extends State<AdminStationStaffForm> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  List<dynamic> _stations = [];

  // Controllers
  final _nameCtrl       = TextEditingController();
  final _phoneCtrl      = TextEditingController();
  final _emailCtrl      = TextEditingController();
  final _nationalIdCtrl = TextEditingController();
  final _addressCtrl    = TextEditingController();
  final _notesCtrl      = TextEditingController();

  String? _selectedStationId;
  String _status = 'active';
  String _gender = '';

  bool get _isEdit => widget.staff != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      final s = widget.staff!;
      _nameCtrl.text       = s['full_name'] ?? '';
      _phoneCtrl.text      = s['phone_number'] ?? '';
      _emailCtrl.text      = s['email'] ?? '';
      _nationalIdCtrl.text = s['national_id_number'] ?? '';
      _addressCtrl.text    = s['address'] ?? '';
      _notesCtrl.text      = s['notes'] ?? '';
      _status              = (s['status'] ?? 'active').toString().toLowerCase();
      _gender              = s['gender'] ?? '';
      _selectedStationId   = s['fuel_station_id']?.toString();
    }
    // Load stations from cache first, fallback to API
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadStations());
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _nationalIdCtrl.dispose();
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadStations() async {
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);

    // Use cached fuel stations if available
    if (dataCache.fuelStations.isNotEmpty) {
      setState(() => _stations = dataCache.fuelStations);
      return;
    }

    // Otherwise fetch and cache
    try {
      final token = Provider.of<AuthProvider>(context, listen: false).token!;
      await dataCache.refreshFuelStations(token);
      if (mounted) setState(() => _stations = dataCache.fuelStations);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load stations: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedStationId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a fuel station'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isLoading = true);

    final token = Provider.of<AuthProvider>(context, listen: false).token!;
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);

    final data = {
      'full_name':       _nameCtrl.text.trim(),
      'phone_number':    _phoneCtrl.text.trim(),
      'email':           _emailCtrl.text.trim(),
      'national_id_number': _nationalIdCtrl.text.trim(),
      'address':         _addressCtrl.text.trim(),
      'notes':           _notesCtrl.text.trim(),
      'fuel_station_id': _selectedStationId,
      'status':          _status,
      if (_gender.isNotEmpty) 'gender': _gender,
    };

    try {
      if (_isEdit) {
        await ApiService.updateStationStaff(token, widget.staff!['id'], data);
      } else {
        await ApiService.createStationStaff(token, data);
      }

      await dataCache.refreshStationStaff(token);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEdit ? 'Staff member updated' : 'Staff member registered'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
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
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _isEdit ? 'Edit Staff Member' : 'Register Staff Member',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.black87),
        ),
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else
            TextButton(
              onPressed: _submit,
              child: Text(
                _isEdit ? 'Update' : 'Save',
                style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w600, fontSize: 15),
              ),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _section('Basic Information', [
                _field('Full Name *', _nameCtrl, required: true),
                _field('Phone Number', _phoneCtrl, keyboardType: TextInputType.phone),
                _field('Email', _emailCtrl, keyboardType: TextInputType.emailAddress),
                _field('National ID Number', _nationalIdCtrl),
                _field('Address', _addressCtrl),
              ]),
              const SizedBox(height: 16),
              _section('Assignment', [
                _stationDropdown(),
                _statusDropdown(),
                _genderDropdown(),
              ]),
              const SizedBox(height: 16),
              _section('Additional Notes', [
                _field('Notes', _notesCtrl, maxLines: 3),
              ]),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black87,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(
                          _isEdit ? 'Update Staff Member' : 'Register Staff Member',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.black54)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController ctrl, {
    bool required = false,
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctrl,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
        validator: required
            ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null
            : null,
      ),
    );
  }

  Widget _stationDropdown() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _stations.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : DropdownButtonFormField<String>(
              value: _selectedStationId,
              decoration: InputDecoration(
                labelText: 'Fuel Station *',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
              items: _stations.map<DropdownMenuItem<String>>((s) {
                final id   = (s['station_id'] ?? s['id'])?.toString() ?? '';
                final name = s['station_name'] ?? s['name'] ?? 'Unknown';
                return DropdownMenuItem(value: id, child: Text(name));
              }).toList(),
              onChanged: (v) => setState(() => _selectedStationId = v),
              validator: (v) => v == null ? 'Please select a station' : null,
            ),
    );
  }

  Widget _statusDropdown() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: _status,
        decoration: InputDecoration(
          labelText: 'Status',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
        items: const [
          DropdownMenuItem(value: 'active', child: Text('Active')),
          DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
          DropdownMenuItem(value: 'suspended', child: Text('Suspended')),
        ],
        onChanged: (v) => setState(() => _status = v ?? 'active'),
      ),
    );
  }

  Widget _genderDropdown() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: _gender.isEmpty ? null : _gender,
        decoration: InputDecoration(
          labelText: 'Gender',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
        items: const [
          DropdownMenuItem(value: '', child: Text('Prefer not to say')),
          DropdownMenuItem(value: 'male', child: Text('Male')),
          DropdownMenuItem(value: 'female', child: Text('Female')),
          DropdownMenuItem(value: 'other', child: Text('Other')),
        ],
        onChanged: (v) => setState(() => _gender = v ?? ''),
      ),
    );
  }
}
