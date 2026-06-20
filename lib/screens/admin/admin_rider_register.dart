import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../models/bike.dart';
import '../../models/guarantor.dart';
import '../../models/rider.dart';
import '../../models/stage.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../services/api_service.dart';

class AdminRiderRegister extends StatefulWidget {
  const AdminRiderRegister({super.key});

  @override
  State<AdminRiderRegister> createState() => _AdminRiderRegisterState();
}

class _AdminRiderRegisterState extends State<AdminRiderRegister> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isEditing = false;
  int? _editingRiderId;

  // Controllers - Personal Information
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _nationalIdController = TextEditingController();
  final TextEditingController _dateOfBirthController = TextEditingController();
  final TextEditingController _residenceController = TextEditingController();

  // Controllers - Documents & Licenses
  final TextEditingController _licenseNumberController = TextEditingController();
  final TextEditingController _licenseExpiryController = TextEditingController();

  // Controllers - Emergency Contact
  final TextEditingController _emergencyContactNameController = TextEditingController();
  final TextEditingController _emergencyContactPhoneController = TextEditingController();

  // Controllers - Additional Notes
  final TextEditingController _notesController = TextEditingController();

  // Selections
  String _selectedGender = 'Male';
  String? _selectedStage;
  String? _selectedBike;
  String? _selectedGuarantor;
  int? _selectedStageId;
  int? _selectedBikeId;
  int? _selectedGuarantorId;

  // Image files
  XFile? _profileImage;
  XFile? _idPhoto;

  // Data lists
  List<Stage> _stages = [];
  List<Bike> _bikes = [];
  List<Guarantor> _guarantors = [];

  final List<String> _genders = ['Male', 'Female', 'Other'];

  @override
  void initState() {
    super.initState();
    _loadCachedData();
    _loadData(silent: true);
  }

  void _loadCachedData() {
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
    if (dataCache.stages.isNotEmpty) {
      _stages = dataCache.stages.map((s) => Stage.fromJson(s)).toList();
    }
    if (dataCache.bikes.isNotEmpty) {
      _bikes = dataCache.bikes.map((b) => Bike.fromJson(b)).toList();
    }
    if (dataCache.guarantors.isNotEmpty) {
      _guarantors = dataCache.guarantors.map((g) => Guarantor.fromJson(g)).toList();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args != null && args is Map<String, dynamic> && !_isEditing) {
      _isEditing = true;
      _populateData(args);
      _loadData(silent: true);
    }
  }

  Future<void> _loadData({bool silent = false}) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      if (token == null) throw Exception('Not authenticated');

      final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
      await Future.wait([
        dataCache.refreshStages(token),
        dataCache.refreshBikes(token),
        dataCache.refreshGuarantors(token),
      ]);

      if (mounted) {
        setState(() {
          _stages = dataCache.stages.map((s) => Stage.fromJson(s)).toList();
          _bikes = dataCache.bikes.map((b) => Bike.fromJson(b)).toList();
          _guarantors = dataCache.guarantors.map((g) => Guarantor.fromJson(g)).toList();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load data: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _populateData(Map<String, dynamic> data) {
    _editingRiderId = data['rider_id'];
    _firstNameController.text = data['full_name']?.split(' ').first ?? '';
    _lastNameController.text = data['full_name']?.split(' ').skip(1).join(' ') ?? '';
    _phoneController.text = data['phone_number'] ?? '';
    _emailController.text = data['email'] ?? '';
    _nationalIdController.text = data['national_id_number'] ?? '';
    _dateOfBirthController.text = data['date_of_birth'] ?? '';
    _residenceController.text = data['residence'] ?? '';
    _licenseNumberController.text = data['license_number'] ?? '';
    _licenseExpiryController.text = data['license_expiry'] ?? '';
    _emergencyContactNameController.text = data['emergency_contact_name'] ?? '';
    _emergencyContactPhoneController.text = data['emergency_contact_phone'] ?? '';
    _notesController.text = data['notes'] ?? '';

    if (data['gender'] != null && _genders.contains(data['gender'])) {
      _selectedGender = data['gender'];
    }

    if (data['stage_id'] != null) {
      _selectedStageId = data['stage_id'] is int
          ? data['stage_id']
          : int.tryParse(data['stage_id'].toString());
      if (_stages.isNotEmpty) {
        final stage = _stages.firstWhere(
          (s) => s.stageId == _selectedStageId,
          orElse: () => _stages.first,
        );
        _selectedStage = stage.stageName;
      }
    }
  }

  Future<void> _pickProfileImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => _profileImage = image);
    }
  }

  Future<void> _pickIdPhoto() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => _idPhoto = image);
    }
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    if (date != null) {
      controller.text = date.toString().split(' ')[0];
    }
  }

  void _showCreateBikeDialog() {
    final bikeNumberController = TextEditingController();
    final makeController = TextEditingController();
    final modelController = TextEditingController();
    final yearController = TextEditingController();
    final colorController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create New Bike'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: bikeNumberController,
                decoration: InputDecoration(
                  labelText: 'Bike Number / Plate',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: makeController,
                decoration: InputDecoration(
                  labelText: 'Make',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: modelController,
                decoration: InputDecoration(
                  labelText: 'Model',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: yearController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Year',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: colorController,
                decoration: InputDecoration(
                  labelText: 'Color',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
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
            onPressed: () => _createBike(
              bikeNumberController.text,
              makeController.text,
              modelController.text,
              yearController.text,
              colorController.text,
            ),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.black87),
            child: const Text('Create', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _createBike(
    String bikeNumber,
    String make,
    String model,
    String year,
    String color,
  ) async {
    if (bikeNumber.isEmpty || make.isEmpty || model.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in required fields'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;

      if (token == null) throw Exception('Not authenticated');

      final payload = {
        'bike_number': bikeNumber,
        'make': make,
        'model': model,
        'year': year.isEmpty ? null : int.tryParse(year),
        'color': color.isEmpty ? null : color,
        'status': 'Active',
      };

      await ApiService.createBike(token, payload);

      if (!mounted) return;

      Navigator.pop(context);
      _loadData();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bike created successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create bike: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;

      if (token == null) throw Exception('Not authenticated');

      final fullName = '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}'.trim();

      final Map<String, dynamic> payload = {
        'full_name': fullName,
        'email': _emailController.text.trim(),
        'phone_number': _phoneController.text.trim(),
        'national_id_number': _nationalIdController.text.trim(),
        'date_of_birth': _dateOfBirthController.text.trim(),
        'gender': _selectedGender,
        'residence': _residenceController.text.trim(),
        'license_number': _licenseNumberController.text.trim(),
        'license_expiry': _licenseExpiryController.text.trim(),
        'emergency_contact_name': _emergencyContactNameController.text.trim(),
        'emergency_contact_phone': _emergencyContactPhoneController.text.trim(),
        'notes': _notesController.text.trim(),
        'status': 'Active',
      };

      if (_selectedStageId != null) {
        payload['stage_id'] = _selectedStageId;
      }

      if (_selectedBikeId != null) {
        payload['bike_id'] = _selectedBikeId;
      }

      if (_selectedGuarantorId != null) {
        payload['guarantor_id'] = _selectedGuarantorId;
      }

      if (_isEditing) {
        await ApiService.updateRider(token, _editingRiderId!, payload, profileImage: _profileImage);
      } else {
        await ApiService.createRider(token, payload, profileImage: _profileImage);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing ? 'Rider updated successfully!' : 'Rider registered successfully!',
          ),
          backgroundColor: Colors.green,
        ),
      );
      // Always go to riders list after save — never pop (could land on wrong screen)
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      } else {
        Navigator.pushReplacementNamed(context, '/admin/users');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_isEditing ? "Update" : "Registration"} failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _nationalIdController.dispose();
    _dateOfBirthController.dispose();
    _residenceController.dispose();
    _licenseNumberController.dispose();
    _licenseExpiryController.dispose();
    _emergencyContactNameController.dispose();
    _emergencyContactPhoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Calculate form progress
    final totalFields = 20;
    int filledFields = 0;
    if (_firstNameController.text.isNotEmpty) filledFields++;
    if (_lastNameController.text.isNotEmpty) filledFields++;
    if (_phoneController.text.isNotEmpty) filledFields++;
    if (_emailController.text.isNotEmpty) filledFields++;
    if (_nationalIdController.text.isNotEmpty) filledFields++;
    if (_dateOfBirthController.text.isNotEmpty) filledFields++;
    if (_residenceController.text.isNotEmpty) filledFields++;
    if (_licenseNumberController.text.isNotEmpty) filledFields++;
    if (_licenseExpiryController.text.isNotEmpty) filledFields++;
    if (_emergencyContactNameController.text.isNotEmpty) filledFields++;
    if (_emergencyContactPhoneController.text.isNotEmpty) filledFields++;
    if (_selectedStageId != null) filledFields++;
    if (_selectedBikeId != null) filledFields++;
    if (_selectedGuarantorId != null) filledFields++;
    if (_profileImage != null) filledFields++;
    if (_idPhoto != null) filledFields++;

    final progressPercentage = (filledFields / totalFields * 100).toStringAsFixed(0);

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
          _isEditing ? 'Edit Rider' : 'Register New Rider',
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
                  // Dark Summary Header Card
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
                                'Registration Form',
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

                  // Form Content
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // PERSONAL INFORMATION
                          _buildSectionCard(
                            title: 'PERSONAL INFORMATION',
                            icon: LucideIcons.user,
                            child: _buildPersonalInfoSection(),
                          ),
                          const SizedBox(height: 16),

                          // DOCUMENTS & LICENSES
                          _buildSectionCard(
                            title: 'DOCUMENTS & LICENSES',
                            icon: LucideIcons.fileText,
                            child: _buildDocumentsSection(),
                          ),
                          const SizedBox(height: 16),

                          // ASSIGNMENT
                          _buildSectionCard(
                            title: 'ASSIGNMENT',
                            icon: LucideIcons.mapPin,
                            child: _buildAssignmentSection(),
                          ),
                          const SizedBox(height: 16),

                          // EMERGENCY CONTACT
                          _buildSectionCard(
                            title: 'EMERGENCY CONTACT',
                            icon: LucideIcons.phone,
                            child: _buildEmergencyContactSection(),
                          ),
                          const SizedBox(height: 16),

                          // BIKE ASSIGNMENT
                          _buildSectionCard(
                            title: 'BIKE ASSIGNMENT',
                            icon: LucideIcons.bike,
                            child: _buildBikeAssignmentSection(),
                          ),
                          const SizedBox(height: 16),

                          // GUARANTOR
                          _buildSectionCard(
                            title: 'GUARANTOR',
                            icon: LucideIcons.shield,
                            child: _buildGuarantorSection(),
                          ),
                          const SizedBox(height: 16),

                          // ADDITIONAL NOTES
                          _buildSectionCard(
                            title: 'ADDITIONAL NOTES',
                            icon: LucideIcons.fileText,
                            child: _buildNotesSection(),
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
                                      _isEditing ? 'UPDATE RIDER' : 'REGISTER RIDER',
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
          // Section Header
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
                  child: Icon(
                    icon,
                    size: 20,
                    color: Colors.black87,
                  ),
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
          // Section Content
          Padding(
            padding: const EdgeInsets.all(20),
            child: child,
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalInfoSection() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                controller: _firstNameController,
                label: 'First Name',
                icon: LucideIcons.user,
                isRequired: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTextField(
                controller: _lastNameController,
                label: 'Last Name',
                icon: LucideIcons.user,
                isRequired: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildTextField(
          controller: _phoneController,
          label: 'Phone',
          icon: LucideIcons.phone,
          keyboardType: TextInputType.phone,
          isRequired: true,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          controller: _emailController,
          label: 'Email',
          icon: LucideIcons.mail,
          keyboardType: TextInputType.emailAddress,
          isRequired: true,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          controller: _nationalIdController,
          label: 'National ID',
          icon: LucideIcons.creditCard,
          isRequired: true,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildDateField(
                controller: _dateOfBirthController,
                label: 'Date of Birth',
                icon: LucideIcons.calendar,
                isRequired: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildGenderDropdown(),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildTextField(
          controller: _residenceController,
          label: 'Residence',
          icon: LucideIcons.mapPin,
          isRequired: true,
        ),
      ],
    );
  }

  Widget _buildDocumentsSection() {
    return Column(
      children: [
        _buildTextField(
          controller: _licenseNumberController,
          label: 'License Number',
          icon: LucideIcons.fileText,
          isRequired: true,
        ),
        const SizedBox(height: 16),
        _buildDateField(
          controller: _licenseExpiryController,
          label: 'License Expiry',
          icon: LucideIcons.calendar,
          isRequired: true,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildImagePickerButton(
                label: 'Profile Image',
                image: _profileImage,
                onTap: _pickProfileImage,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildImagePickerButton(
                label: 'ID Photo',
                image: _idPhoto,
                onTap: _pickIdPhoto,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAssignmentSection() {
    return Column(
      children: [
        DropdownButtonFormField<String>(
          decoration: _inputDecoration('Stage', LucideIcons.mapPin),
          value: _selectedStage,
          items: _stages
              .map((s) => DropdownMenuItem(
                    value: s.stageName,
                    onTap: () => _selectedStageId = s.stageId,
                    child: Text(s.stageName),
                  ))
              .toList(),
          onChanged: (val) => setState(() => _selectedStage = val),
        ),
      ],
    );
  }

  Widget _buildEmergencyContactSection() {
    return Column(
      children: [
        _buildTextField(
          controller: _emergencyContactNameController,
          label: 'Contact Name',
          icon: LucideIcons.user,
          isRequired: true,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          controller: _emergencyContactPhoneController,
          label: 'Contact Phone',
          icon: LucideIcons.phone,
          keyboardType: TextInputType.phone,
          isRequired: true,
        ),
      ],
    );
  }

  Widget _buildBikeAssignmentSection() {
    return Column(
      children: [
        DropdownButtonFormField<String>(
          decoration: _inputDecoration('Assign Bike (Optional)', LucideIcons.bike),
          value: _selectedBike,
          isExpanded: true,
          items: _bikes
              .map((b) => DropdownMenuItem(
                    value: b.getDisplayName(),
                    onTap: () => _selectedBikeId = b.bikeId,
                    child: Text(
                      b.getDisplayName(),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ))
              .toList(),
          onChanged: (val) => setState(() => _selectedBike = val),
        ),
      ],
    );
  }

  Widget _buildGuarantorSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_guarantors.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange.shade200),
            ),
            child: Row(
              children: [
                Icon(
                  LucideIcons.alertTriangle,
                  color: Colors.orange.shade700,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No guarantors available. Create guarantors in the Guarantors page first.',
                    style: TextStyle(
                      color: Colors.orange.shade900,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          )
        else ...[
          Text(
            'Select Guarantor (${_guarantors.length} available)',
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            decoration: _inputDecoration('Select Guarantor', LucideIcons.shield),
            value: _selectedGuarantorId,
            hint: const Text('-- No Guarantor --'),
            isExpanded: true,
            items: [
              const DropdownMenuItem<int>(
                value: -1,
                child: Text('-- No Guarantor --'),
              ),
              ..._guarantors
                  .map((g) => DropdownMenuItem<int>(
                        value: g.guarantorId,
                        child: Text(
                          '${g.name} (${g.phoneNumber ?? "N/A"})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ))
                  .toList(),
            ],
            onChanged: (val) {
              if (val != null) {
                setState(() {
                  _selectedGuarantorId = val;
                  if (val != -1) {
                    final selected = _guarantors.firstWhere(
                      (g) => g.guarantorId == val,
                      orElse: () => _guarantors.first,
                    );
                    _selectedGuarantor = selected.name;
                  } else {
                    _selectedGuarantor = null;
                  }
                });
              }
            },
            validator: (val) => null,
          ),
        ],
      ],
    );
  }

  Widget _buildNotesSection() {
    return TextFormField(
      controller: _notesController,
      maxLines: 4,
      decoration: _inputDecoration('Notes', LucideIcons.fileText),
    );
  }

  Widget _buildGenderDropdown() {
    return DropdownButtonFormField<String>(
      isExpanded: true,
      decoration: _inputDecoration('Gender', LucideIcons.user),
      value: _selectedGender,
      items: _genders
          .map((g) => DropdownMenuItem(
              value: g,
              child: Text(g, overflow: TextOverflow.ellipsis)))
          .toList(),
      onChanged: (val) => setState(() => _selectedGender = val!),
      validator: (v) => v == null ? 'Required' : null,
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
      validator: isRequired
          ? (v) => v?.isEmpty == true ? 'Required' : null
          : null,
      decoration: _inputDecoration(label, icon),
    );
  }

  Widget _buildDateField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool isRequired = true,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: true,
      onTap: () => _pickDate(controller),
      validator: isRequired
          ? (v) => v?.isEmpty == true ? 'Required' : null
          : null,
      decoration: _inputDecoration(label, icon).copyWith(
        suffixIcon: Icon(LucideIcons.calendar, color: Colors.grey.shade600),
      ),
    );
  }

  Widget _buildImagePickerButton({
    required String label,
    required XFile? image,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          color: image != null ? Colors.grey.shade100 : Colors.grey.shade50,
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
        ),
        child: image != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  File(image.path),
                  fit: BoxFit.cover,
                ),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(LucideIcons.image, color: Colors.grey.shade400, size: 32),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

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

}
