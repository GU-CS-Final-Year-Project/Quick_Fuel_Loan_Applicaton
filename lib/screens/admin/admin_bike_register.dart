import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';

class AdminBikeRegister extends StatefulWidget {
  const AdminBikeRegister({super.key});

  @override
  State<AdminBikeRegister> createState() => _AdminBikeRegisterState();
}

class _AdminBikeRegisterState extends State<AdminBikeRegister> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isEditing = false;
  int? _editingBikeId;

  // Controllers
  final TextEditingController _bikeNumberController = TextEditingController();
  final TextEditingController _makeController = TextEditingController();
  final TextEditingController _modelController = TextEditingController();
  final TextEditingController _yearController = TextEditingController();
  final TextEditingController _colorController = TextEditingController();

  // Selections
  String _selectedStatus = 'Active';
  final List<String> _statuses = [
    'Active',
    'Inactive',
    'Maintenance',
    'Retired',
  ];

  @override
  void initState() {
    super.initState();
    // Rebuild on text change to update progress
    _bikeNumberController.addListener(() => setState(() {}));
    _makeController.addListener(() => setState(() {}));
    _modelController.addListener(() => setState(() {}));
    _yearController.addListener(() => setState(() {}));
    _colorController.addListener(() => setState(() {}));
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

  void _populateData(Map<String, dynamic> data) {
    _editingBikeId = data['bike_id'];
    _bikeNumberController.text = data['bike_number'] ?? '';
    _makeController.text = data['make'] ?? '';
    _modelController.text = data['model'] ?? '';
    _yearController.text = data['year']?.toString() ?? '';
    _colorController.text = data['color'] ?? '';
    final status = data['status'] ?? 'Active';
    if (_statuses.contains(status)) {
      _selectedStatus = status;
    }
  }

  @override
  void dispose() {
    _bikeNumberController.dispose();
    _makeController.dispose();
    _modelController.dispose();
    _yearController.dispose();
    _colorController.dispose();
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
        'bike_number': _bikeNumberController.text.trim(),
        'make': _makeController.text.trim(),
        'model': _modelController.text.trim(),
        'year': _yearController.text.trim().isEmpty
            ? null
            : int.tryParse(_yearController.text.trim()),
        'color': _colorController.text.trim().isEmpty
            ? null
            : _colorController.text.trim(),
        'status': _selectedStatus,
      };

      if (_isEditing) {
        await ApiService.updateBike(token, _editingBikeId!, payload);
      } else {
        await ApiService.createBike(token, payload);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Bike updated successfully!'
                : 'Bike registered successfully!',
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
    // Calculate form progress (5 key fields)
    const totalFields = 5;
    int filledFields = 0;
    if (_bikeNumberController.text.isNotEmpty) filledFields++;
    if (_makeController.text.isNotEmpty) filledFields++;
    if (_modelController.text.isNotEmpty) filledFields++;
    if (_yearController.text.isNotEmpty) filledFields++;
    if (_colorController.text.isNotEmpty) filledFields++;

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
            onPressed: () =>
                Navigator.pushReplacementNamed(context, '/admin/dashboard'),
          ),
          title: Text(
            _isEditing ? 'Edit Bike' : 'Register New Bike',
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
              // ── Dark Summary Header Card ──────────────────────────────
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
                            'Bike Registration Form',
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
                    // Progress bar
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

              // ── Form Content ──────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      // BIKE DETAILS section card
                      _buildSectionCard(
                        title: 'BIKE DETAILS',
                        icon: LucideIcons.bike,
                        child: _buildBikeDetailsSection(),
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
                                  _isEditing ? 'UPDATE BIKE' : 'REGISTER BIKE',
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

  // ── Section card wrapper (matches rider register style) ───────────────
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
          // Section header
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
          // Section content
          Padding(
            padding: const EdgeInsets.all(20),
            child: child,
          ),
        ],
      ),
    );
  }

  // ── Bike details form fields ──────────────────────────────────────────
  Widget _buildBikeDetailsSection() {
    return Column(
      children: [
        // Bike Number
        _buildTextField(
          controller: _bikeNumberController,
          label: 'Bike Number / Plate',
          icon: LucideIcons.hash,
          isRequired: true,
        ),
        const SizedBox(height: 16),

        // Make & Model
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                controller: _makeController,
                label: 'Make',
                icon: LucideIcons.hammer,
                isRequired: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTextField(
                controller: _modelController,
                label: 'Model',
                icon: LucideIcons.bike,
                isRequired: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Year & Color
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                controller: _yearController,
                label: 'Year',
                icon: LucideIcons.calendar,
                keyboardType: TextInputType.number,
                isRequired: false,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTextField(
                controller: _colorController,
                label: 'Color',
                icon: LucideIcons.palette,
                isRequired: false,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Status
        DropdownButtonFormField<String>(
          decoration: _inputDecoration('Status', LucideIcons.activity),
          value: _selectedStatus,
          items: _statuses
              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
              .toList(),
          onChanged: (val) => setState(() => _selectedStatus = val!),
          validator: (v) => v == null ? 'Required' : null,
        ),
      ],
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
