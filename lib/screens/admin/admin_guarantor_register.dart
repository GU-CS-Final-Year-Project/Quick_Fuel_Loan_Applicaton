import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../services/api_service.dart';

class AdminGuarantorRegister extends StatefulWidget {
  const AdminGuarantorRegister({super.key});

  @override
  State<AdminGuarantorRegister> createState() => _AdminGuarantorRegisterState();
}

class _AdminGuarantorRegisterState extends State<AdminGuarantorRegister> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isEditing = false;
  bool _isDataLoading = true;
  int? _editingGuarantorId;

  // Controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _ninController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  // Selections
  String? _selectedRiderId;
  String? _selectedRiderName;
  String _selectedRelationship = 'Parent';
  String _selectedStatus = 'Active';

  // Data
  List<dynamic> _riders = [];

  final List<String> _relationships = [
    'Parent',
    'Spouse',
    'Sibling',
    'Relative',
    'Cousin',
    'Friend',
    'Colleague',
    'Other',
  ];

  final List<String> _statuses = ['Active', 'Suspended', 'Resigned'];

  @override
  void initState() {
    super.initState();
    _loadCachedData();
    _loadData(silent: true);
    _nameController.addListener(() => setState(() {}));
    _phoneController.addListener(() => setState(() {}));
    _emailController.addListener(() => setState(() {}));
    _ninController.addListener(() => setState(() {}));
    _addressController.addListener(() => setState(() {}));
  }

  void _loadCachedData() {
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
    if (dataCache.riders.isNotEmpty) {
      _riders = dataCache.riders;
      _isDataLoading = false;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args != null && args is Map<String, dynamic> && !_isEditing) {
      _isEditing = true;
      _populateData(args);
    }
  }

  Future<void> _loadData({bool silent = false}) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      if (token == null) throw Exception('Not authenticated');

      final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
      await dataCache.refreshRiders(token);

      if (mounted) {
        setState(() {
          _riders = dataCache.riders;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load data: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isDataLoading = false);
    }
  }

  void _populateData(Map<String, dynamic> data) {
    _editingGuarantorId = data['guarantor_id'];
    _nameController.text = data['name'] ?? '';
    _phoneController.text = data['phone_number'] ?? '';
    _emailController.text = data['email'] ?? '';
    _ninController.text = data['national_id_number'] ?? '';
    _addressController.text = data['address'] ?? '';

    if (data['rider_id'] != null) {
      _selectedRiderId = data['rider_id'].toString();
    }
    if (data['rider_name'] != null) {
      _selectedRiderName = data['rider_name'];
    }

    final rel = data['relationship'] ?? 'Parent';
    if (_relationships.contains(rel)) _selectedRelationship = rel;

    final status = data['status'] ?? 'Active';
    if (_statuses.contains(status)) _selectedStatus = status;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _ninController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      if (token == null) throw Exception('Not authenticated');

      final Map<String, dynamic> payload = {
        'rider_id': int.parse(_selectedRiderId!),
        'name': _nameController.text.trim(),
        'phone_number': _phoneController.text.trim(),
        'relationship': _selectedRelationship,
        'email': _emailController.text.trim().isEmpty
            ? null
            : _emailController.text.trim(),
        'national_id_number': _ninController.text.trim().isEmpty
            ? null
            : _ninController.text.trim(),
        'address': _addressController.text.trim().isEmpty
            ? null
            : _addressController.text.trim(),
        'status': _selectedStatus,
      };

      if (_isEditing) {
        await ApiService.updateGuarantor(token, _editingGuarantorId!, payload);
      } else {
        await ApiService.createGuarantor(token, payload);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Guarantor updated successfully!'
                : 'Guarantor registered successfully!',
          ),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${_isEditing ? "Update" : "Registration"} failed: $e',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Progress tracking (6 key fields)
    const totalFields = 6;
    int filledFields = 0;
    if (_selectedRiderId != null) filledFields++;
    if (_nameController.text.isNotEmpty) filledFields++;
    if (_phoneController.text.isNotEmpty) filledFields++;
    if (_emailController.text.isNotEmpty) filledFields++;
    if (_ninController.text.isNotEmpty) filledFields++;
    if (_addressController.text.isNotEmpty) filledFields++;

    final progressPercentage =
        (filledFields / totalFields * 100).toStringAsFixed(0);

    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: Theme.of(context).colorScheme.copyWith(
          primary: Colors.black87,
          secondary: Colors.black54,
          onPrimary: Colors.white,
        ),
        inputDecorationTheme: InputDecorationTheme(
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
          prefixIconColor: Colors.grey.shade600,
          labelStyle: TextStyle(color: Colors.grey.shade700),
          floatingLabelStyle: const TextStyle(color: Colors.black87),
        ),
      ),
      child: Scaffold(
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
          title: Text(
            _isEditing ? 'Edit Guarantor' : 'Register Guarantor',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          centerTitle: false,
        ),
        body: SingleChildScrollView(
                child: Column(
                  children: [
                    // ── Dark Summary Header Card ──────────────────────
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
                              const Flexible(
                                child: Text(
                                  'Guarantor Registration',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '$progressPercentage%',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: filledFields / totalFields,
                              minHeight: 6,
                              backgroundColor: Colors.white.withOpacity(0.2),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.green.shade400,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '$filledFields of $totalFields fields',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white.withOpacity(0.8),
                                ),
                              ),
                              Text(
                                _isEditing ? 'Editing' : 'New Registration',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white.withOpacity(0.8),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // ── Form Content ──────────────────────────────────
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            // RIDER ASSIGNMENT
                            _buildSectionCard(
                              title: 'RIDER ASSIGNMENT',
                              icon: LucideIcons.user,
                              child: _buildRiderSection(),
                            ),
                            const SizedBox(height: 16),

                            // PERSONAL INFORMATION
                            _buildSectionCard(
                              title: 'PERSONAL INFORMATION',
                              icon: LucideIcons.userCheck,
                              child: _buildPersonalSection(),
                            ),
                            const SizedBox(height: 16),

                            // STATUS
                            _buildSectionCard(
                              title: 'STATUS',
                              icon: LucideIcons.activity,
                              child: _buildStatusSection(),
                            ),
                            const SizedBox(height: 24),

                            // Submit Button
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _submitForm,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.black87,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  elevation: 2,
                                ),
                                child: _isLoading
                                    ? const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(
                                        _isEditing
                                            ? 'UPDATE GUARANTOR'
                                            : 'REGISTER GUARANTOR',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 1.2,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  // ── Section card wrapper ──────────────────────────────────────────────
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
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black87.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 20, color: Colors.black87),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: child,
          ),
        ],
      ),
    );
  }

  // ── Rider assignment section ──────────────────────────────────────────
  Widget _buildRiderSection() {
    return DropdownButtonFormField<String>(
      decoration: _inputDecoration('Assign to Rider', LucideIcons.user),
      value: _riders.any((r) => r['rider_id'].toString() == _selectedRiderId)
          ? _selectedRiderId
          : null,
      isExpanded: true,
      hint: const Text('Select a rider'),
      items: _riders.map((r) {
        final id = r['rider_id'].toString();
        final name = r['full_name'] ?? r['name'] ?? 'Unknown';
        return DropdownMenuItem<String>(
          value: id,
          child: Text(name, overflow: TextOverflow.ellipsis),
        );
      }).toList(),
      onChanged: _isEditing
          ? null
          : (val) {
              setState(() {
                _selectedRiderId = val;
                final rider = _riders.firstWhere(
                  (r) => r['rider_id'].toString() == val,
                  orElse: () => {},
                );
                _selectedRiderName =
                    rider['full_name'] ?? rider['name'] ?? '';
              });
            },
      disabledHint: Text(_selectedRiderName ?? 'N/A'),
      validator: (v) => v == null ? 'Please select a rider' : null,
    );
  }

  // ── Personal information section ──────────────────────────────────────
  Widget _buildPersonalSection() {
    return Column(
      children: [
        // Name (required)
        _buildTextField(
          controller: _nameController,
          label: 'Full Name',
          icon: LucideIcons.user,
          isRequired: true,
        ),
        const SizedBox(height: 16),

        // Phone (required)
        _buildTextField(
          controller: _phoneController,
          label: 'Phone Number',
          icon: LucideIcons.phone,
          keyboardType: TextInputType.phone,
          isRequired: true,
        ),
        const SizedBox(height: 16),

        // Relationship
        DropdownButtonFormField<String>(
          decoration: _inputDecoration('Relationship', LucideIcons.users),
          value: _selectedRelationship,
          items: _relationships
              .map((r) => DropdownMenuItem(value: r, child: Text(r)))
              .toList(),
          onChanged: (val) => setState(() => _selectedRelationship = val!),
          validator: (v) => v == null ? 'Required' : null,
        ),
        const SizedBox(height: 16),

        // Email (optional)
        _buildTextField(
          controller: _emailController,
          label: 'Email (optional)',
          icon: LucideIcons.mail,
          keyboardType: TextInputType.emailAddress,
          isRequired: false,
        ),
        const SizedBox(height: 16),

        // NIN (optional)
        _buildTextField(
          controller: _ninController,
          label: 'National ID Number (optional)',
          icon: LucideIcons.creditCard,
          isRequired: false,
        ),
        const SizedBox(height: 16),

        // Address (optional)
        _buildTextField(
          controller: _addressController,
          label: 'Address (optional)',
          icon: LucideIcons.home,
          isRequired: false,
        ),
      ],
    );
  }

  // ── Status section ────────────────────────────────────────────────────
  Widget _buildStatusSection() {
    return DropdownButtonFormField<String>(
      decoration: _inputDecoration('Status', LucideIcons.activity),
      value: _selectedStatus,
      items: _statuses
          .map((s) => DropdownMenuItem(value: s, child: Text(s)))
          .toList(),
      onChanged: (val) => setState(() => _selectedStatus = val!),
      validator: (v) => v == null ? 'Required' : null,
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────
  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: Colors.grey.shade600),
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    bool isRequired = true,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: isRequired ? (v) => v?.isEmpty == true ? 'Required' : null : null,
      decoration: _inputDecoration(label, icon),
    );
  }
}
