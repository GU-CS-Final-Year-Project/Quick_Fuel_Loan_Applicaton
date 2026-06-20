import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../services/api_service.dart';

class AdminStageRegister extends StatefulWidget {
  const AdminStageRegister({super.key});

  @override
  State<AdminStageRegister> createState() => _AdminStageRegisterState();
}

class _AdminStageRegisterState extends State<AdminStageRegister> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isLoadingLocation = false;
  bool _isDataLoading = true;
  bool _isEditing = false;
  int? _editingStageId;

  // Controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _latController = TextEditingController();
  final TextEditingController _longController = TextEditingController();

  // Selections
  String _selectedStatus = 'Active';
  final List<String> _statuses = ['Active', 'Inactive'];

  int? _selectedLeaderId;
  List<Map<String, dynamic>> _availableLeaders = [];
  @override
  void initState() {
    super.initState();
    _loadCachedData();
    _fetchLeaders(silent: true);
    _nameController.addListener(() => setState(() {}));
    _locationController.addListener(() => setState(() {}));
    _latController.addListener(() => setState(() {}));
    _longController.addListener(() => setState(() {}));
  }

  void _loadCachedData() {
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
    if (dataCache.riders.isNotEmpty) {
      _availableLeaders = dataCache.riders.cast<Map<String, dynamic>>();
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

  void _populateData(Map<String, dynamic> data) {
    _editingStageId = data['stage_id'];
    _nameController.text = data['stage_name'] ?? '';
    _locationController.text = data['location'] ?? '';
    _latController.text = data['latitude']?.toString() ?? '';
    _longController.text = data['longitude']?.toString() ?? '';
    _selectedLeaderId = data['leader_id'];

    String status = data['status'] ?? 'Active';
    // Normalise any legacy values
    if (status == 'Suspended' || status == 'Resigned') status = 'Inactive';
    if (_statuses.contains(status)) _selectedStatus = status;  }

  Future<void> _fetchLeaders({bool silent = false}) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      if (token != null) {
        final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
        await dataCache.refreshRiders(token);
        if (mounted) {
          setState(() {
            _availableLeaders = dataCache.riders.cast<Map<String, dynamic>>();
          });
        }
      }
    } catch (e) {
      if (mounted) setState(() => _isDataLoading = false);
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingLocation = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Location services are disabled. Please enable GPS.');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Location permissions are denied');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception(
          'Location permissions are permanently denied. Please enable in settings.',
        );
      }

      final position = await Geolocator.getCurrentPosition();
      setState(() {
        _latController.text = position.latitude.toString();
        _longController.text = position.longitude.toString();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error getting location: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingLocation = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _latController.dispose();
    _longController.dispose();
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
        'stage_name': _nameController.text.trim(),
        'location': _locationController.text.trim(),
        'latitude': double.tryParse(_latController.text.trim()),
        'longitude': double.tryParse(_longController.text.trim()),
        'leader_id': _selectedLeaderId,
        'status': _selectedStatus,
      };

      if (_isEditing) {
        await ApiService.updateStage(token, _editingStageId!, payload);
      } else {
        await ApiService.createStage(token, payload);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Stage updated successfully!'
                : 'Stage registered successfully!',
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
    // Progress tracking (4 key fields)
    const totalFields = 4;
    int filledFields = 0;
    if (_nameController.text.isNotEmpty) filledFields++;
    if (_locationController.text.isNotEmpty) filledFields++;
    if (_latController.text.isNotEmpty) filledFields++;
    if (_longController.text.isNotEmpty) filledFields++;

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
            onPressed: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                Navigator.pushReplacementNamed(context, '/admin/dashboard');
              }
            },
          ),
          title: Text(
            _isEditing ? 'Edit Stage' : 'Register New Stage',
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
                                  'Stage Registration Form',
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
                            // STAGE DETAILS
                            _buildSectionCard(
                              title: 'STAGE DETAILS',
                              icon: LucideIcons.mapPin,
                              child: _buildStageDetailsSection(),
                            ),
                            const SizedBox(height: 16),

                            // STAGE LEADER
                            _buildSectionCard(
                              title: 'STAGE LEADER',
                              icon: LucideIcons.userCheck,
                              child: _buildLeaderSection(),
                            ),
                            const SizedBox(height: 16),

                            // GPS COORDINATES
                            _buildSectionCard(
                              title: 'GPS COORDINATES',
                              icon: LucideIcons.globe,
                              child: _buildGpsSection(),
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
                                            ? 'UPDATE STAGE'
                                            : 'REGISTER STAGE',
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

  // ── Stage details section ─────────────────────────────────────────────
  Widget _buildStageDetailsSection() {
    return Column(
      children: [
        _buildTextField(
          controller: _nameController,
          label: 'Stage Name',
          icon: LucideIcons.mapPin,
          isRequired: true,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          controller: _locationController,
          label: 'Location / Address',
          icon: LucideIcons.map,
          isRequired: true,
        ),
        const SizedBox(height: 16),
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

  // ── Leader section ────────────────────────────────────────────────────
  Widget _buildLeaderSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Optional — assign a rider or user as stage leader',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          decoration: _inputDecoration('Select Leader', LucideIcons.userCheck),
          value: _selectedLeaderId,
          hint: const Text('No leader assigned'),
          isExpanded: true,
          items: [
            const DropdownMenuItem<int>(
              value: null,
              child: Text('-- No Leader --'),
            ),
            ..._availableLeaders.map(
              (rider) => DropdownMenuItem<int>(
                value: rider['rider_id'] is int
                    ? rider['rider_id']
                    : int.tryParse(rider['rider_id'].toString()),
                child: Text(
                  rider['full_name'] ?? rider['name'] ?? 'Unknown',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
          onChanged: (val) => setState(() => _selectedLeaderId = val),
        ),
      ],
    );
  }

  // ── GPS section ───────────────────────────────────────────────────────
  Widget _buildGpsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Optional — used for the rider map view',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                controller: _latController,
                label: 'Latitude',
                icon: LucideIcons.globe,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                isRequired: false,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTextField(
                controller: _longController,
                label: 'Longitude',
                icon: LucideIcons.globe,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                isRequired: false,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            onPressed: _isLoadingLocation ? null : _getCurrentLocation,
            icon: _isLoadingLocation
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.black87,
                    ),
                  )
                : const Icon(LucideIcons.locate, size: 18),
            label: Text(
              _isLoadingLocation ? 'Getting Location...' : 'Use Current Location',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.black87,
              side: BorderSide(color: Colors.grey.shade400),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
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
