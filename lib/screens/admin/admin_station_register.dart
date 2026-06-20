import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../services/api_service.dart';

class AdminStationRegister extends StatefulWidget {
  const AdminStationRegister({super.key});

  @override
  State<AdminStationRegister> createState() => _AdminStationRegisterState();
}

class _AdminStationRegisterState extends State<AdminStationRegister> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isLoadingLocation = false;
  bool _isDataLoading = true;
  bool _isEditing = false;
  int? _editingStationId;

  // Controllers — Station Details
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();

  // Controllers — GPS
  final TextEditingController _latController = TextEditingController();
  final TextEditingController _longController = TextEditingController();

  // Controllers — Financials
  final TextEditingController _fuelPriceController = TextEditingController();
  final TextEditingController _commissionController = TextEditingController();

  // Controllers — Notes
  final TextEditingController _notesController = TextEditingController();

  // Controllers — MoMo Payout
  final TextEditingController _momoNumberController = TextEditingController();

  // Selections
  int? _selectedFuelTypeId;
  String _selectedStatus = 'Active';
  final List<String> _statuses = ['Active', 'Inactive'];
  String? _selectedMomoProvider;

  // Fuel types loaded from API
  List<dynamic> _fuelTypes = [];

  // Primary contact (from users)
  int? _selectedPrimaryMemberId;
  List<dynamic> _stationStaff = [];

  @override
  void initState() {
    super.initState();
    _loadCachedData();
    _loadData(silent: true);
    _nameController.addListener(() => setState(() {}));
    _locationController.addListener(() => setState(() {}));
    _fuelPriceController.addListener(() => setState(() {}));
    _commissionController.addListener(() => setState(() {}));
  }

  void _loadCachedData() {
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
    if (dataCache.stationStaff.isNotEmpty) {
      _stationStaff = dataCache.stationStaff;
    }
    if (dataCache.fuelTypes.isNotEmpty) {
      _fuelTypes = dataCache.fuelTypes;
      if (_selectedFuelTypeId == null && _fuelTypes.isNotEmpty) {
        final both = _fuelTypes.firstWhere(
          (t) => (t['name'] ?? '').toString().toLowerCase() == 'both',
          orElse: () => _fuelTypes.first,
        );
        _selectedFuelTypeId = both['id'] is int ? both['id'] : int.tryParse(both['id'].toString());
      }
    }
    if (_stationStaff.isNotEmpty || _fuelTypes.isNotEmpty) {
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
      await Future.wait([
        dataCache.refreshFuelTypes(token),
        dataCache.refreshStationStaff(token),
      ]);

      if (mounted) {
        setState(() {
          _stationStaff = dataCache.stationStaff;
          _fuelTypes = dataCache.fuelTypes;
          if (_selectedFuelTypeId == null && _fuelTypes.isNotEmpty) {
            final both = _fuelTypes.firstWhere(
              (t) => (t['name'] ?? '').toString().toLowerCase() == 'both',
              orElse: () => _fuelTypes.first,
            );
            _selectedFuelTypeId = both['id'] is int ? both['id'] : int.tryParse(both['id'].toString());
          }
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isDataLoading = false);
    }
  }

  void _populateData(Map<String, dynamic> data) {
    _editingStationId = data['station_id'] ?? data['id'];
    _nameController.text = data['station_name'] ?? data['name'] ?? '';
    _locationController.text = data['location'] ?? '';
    _latController.text = data['latitude']?.toString() ?? '';
    _longController.text = data['longitude']?.toString() ?? '';
    _fuelPriceController.text = data['fuel_price']?.toString() ?? '';
    _commissionController.text = data['commission_rate']?.toString() ?? '';
    _notesController.text = data['notes'] ?? '';
    _momoNumberController.text = data['momo_number'] ?? '';
    final provider = (data['momo_provider'] ?? '').toString().toLowerCase();
    if (provider == 'mtn' || provider == 'airtel') {
      _selectedMomoProvider = provider == 'mtn' ? 'MTN' : 'Airtel';
    } else {
      _selectedMomoProvider = null;
    }

    if (_fuelTypes.isNotEmpty && data['fuel_type_id'] != null) {
      _selectedFuelTypeId = data['fuel_type_id'] is int
          ? data['fuel_type_id']
          : int.tryParse(data['fuel_type_id'].toString());
    }
    final status = data['status'] ?? 'Active';
    if (_statuses.contains(status)) _selectedStatus = status;

    if (data['primary_member_id'] != null) {
      _selectedPrimaryMemberId = data['primary_member_id'] is int
          ? data['primary_member_id']
          : int.tryParse(data['primary_member_id'].toString());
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
    _fuelPriceController.dispose();
    _commissionController.dispose();
    _momoNumberController.dispose();
    _notesController.dispose();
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
        'station_name': _nameController.text.trim(),
        'location': _locationController.text.trim(),
        'fuel_type_id': _selectedFuelTypeId,
        'status': _selectedStatus,
        'latitude': double.tryParse(_latController.text.trim()),
        'longitude': double.tryParse(_longController.text.trim()),
        'fuel_price': double.tryParse(_fuelPriceController.text.trim()) ?? 0,
        'commission_rate':
            double.tryParse(_commissionController.text.trim()) ?? 0,
        'momo_number': _momoNumberController.text.trim().isEmpty
            ? null
            : _momoNumberController.text.trim(),
        'momo_provider': _selectedMomoProvider?.toLowerCase(),
        'notes': _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        'primary_member_id': _selectedPrimaryMemberId,
      };

      if (_isEditing) {
        await ApiService.updateFuelStation(token, _editingStationId!, payload);
      } else {
        await ApiService.createFuelStation(token, payload);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Station updated successfully!'
                : 'Station registered successfully!',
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
    if (_fuelPriceController.text.isNotEmpty) filledFields++;
    if (_commissionController.text.isNotEmpty) filledFields++;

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
            _isEditing ? 'Edit Station' : 'Register New Station',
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
                                  'Fuel Station Registration',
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
                            // STATION DETAILS
                            _buildSectionCard(
                              title: 'STATION DETAILS',
                              icon: LucideIcons.fuel,
                              child: _buildStationDetailsSection(),
                            ),
                            const SizedBox(height: 16),

                            // STATION MANAGEMENT
                            _buildSectionCard(
                              title: 'STATION MANAGEMENT',
                              icon: LucideIcons.settings,
                              child: _buildManagementSection(),
                            ),
                            const SizedBox(height: 16),

                            // GPS COORDINATES
                            _buildSectionCard(
                              title: 'GPS COORDINATES',
                              icon: LucideIcons.globe,
                              child: _buildGpsSection(),
                            ),
                            const SizedBox(height: 16),

                            // FINANCIALS & STATUS
                            _buildSectionCard(
                              title: 'FINANCIALS & STATUS',
                              icon: LucideIcons.dollarSign,
                              child: _buildFinancialsSection(),
                            ),
                            const SizedBox(height: 16),

                            // MOBILE MONEY PAYOUT
                            _buildSectionCard(
                              title: 'MOBILE MONEY PAYOUT',
                              icon: LucideIcons.smartphone,
                              child: _buildMomoSection(),
                            ),
                            const SizedBox(height: 16),

                            // NOTES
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
                                        _isEditing
                                            ? 'UPDATE STATION'
                                            : 'REGISTER STATION',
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

  // ── Station details ───────────────────────────────────────────────────
  Widget _buildStationDetailsSection() {
    return Column(
      children: [
        _buildTextField(
          controller: _nameController,
          label: 'Station Name',
          hint: 'e.g. Shell Kampala Road',
          icon: LucideIcons.fuel,
          isRequired: true,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          controller: _locationController,
          label: 'Location',
          hint: 'e.g. Kampala, Uganda',
          icon: LucideIcons.mapPin,
          isRequired: true,
        ),
      ],
    );
  }

  // ── Station management ────────────────────────────────────────────────
  Widget _buildManagementSection() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                decoration: _inputDecoration('Fuel Type', LucideIcons.droplet),
                value: _selectedFuelTypeId,
                hint: const Text('Select type'),
                items: _fuelTypes.map((t) {
                  final id = t['id'] is int
                      ? t['id']
                      : int.tryParse(t['id'].toString());
                  final label = t['label'] ?? t['name'] ?? 'Unknown';
                  return DropdownMenuItem<int>(
                    value: id,
                    child: Text(label),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _selectedFuelTypeId = val),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<int>(
                decoration: _inputDecoration(
                  'Primary Contact',
                  LucideIcons.userCheck,
                ),
                value: _selectedPrimaryMemberId,
                hint: const Text(
                  'No manager',
                  overflow: TextOverflow.ellipsis,
                ),
                isExpanded: true,
                items: [
                  const DropdownMenuItem<int>(
                    value: null,
                    child: Text('-- None --'),
                  ),
                  ..._stationStaff.map((s) {
                    final id = s['id'] is int
                        ? s['id']
                        : int.tryParse(s['id'].toString());
                    final name = s['full_name'] ?? 'Unknown';
                    final station = s['station_name'] != null
                        ? ' (${s['station_name']})'
                        : '';
                    return DropdownMenuItem<int>(
                      value: id,
                      child: Text(
                        '$name$station',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }),
                ],
                onChanged: (val) =>
                    setState(() => _selectedPrimaryMemberId = val),
              ),
            ),
          ],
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
          'Optional — used for the station map view',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                controller: _latController,
                label: 'Latitude',
                hint: 'e.g. 0.3476',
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
                hint: 'e.g. 32.5825',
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

  // ── Financials & status ───────────────────────────────────────────────
  Widget _buildFinancialsSection() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                controller: _fuelPriceController,
                label: 'UGX/L Fuel Price',
                hint: '0',
                icon: LucideIcons.dollarSign,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                isRequired: false,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTextField(
                controller: _commissionController,
                label: 'Commission (%)',
                hint: '0',
                icon: LucideIcons.percent,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                isRequired: false,
              ),
            ),
          ],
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

  // ── Notes section ─────────────────────────────────────────────────────
  Widget _buildNotesSection() {
    return TextFormField(
      controller: _notesController,
      maxLines: 3,
      decoration: _inputDecoration('Notes (optional)', LucideIcons.fileText)
          .copyWith(alignLabelWithHint: true),
    );
  }

  // ── Mobile Money section ──────────────────────────────────────────────
  Widget _buildMomoSection() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                controller: _momoNumberController,
                label: 'MoMo Number',
                hint: 'e.g. 0771234567',
                icon: LucideIcons.smartphone,
                keyboardType: TextInputType.phone,
                isRequired: false,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                decoration: _inputDecoration('MoMo Provider', LucideIcons.smartphone),
                value: _selectedMomoProvider,
                hint: const Text('Select provider'),
                items: ['MTN', 'Airtel']
                    .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                    .toList(),
                onChanged: (val) => setState(() => _selectedMomoProvider = val),
              ),
            ),
          ],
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
    String? hint,
    TextInputType? keyboardType,
    bool isRequired = true,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: isRequired ? (v) => v?.isEmpty == true ? 'Required' : null : null,
      decoration: _inputDecoration(label, icon).copyWith(hintText: hint),
    );
  }
}
