import 'package:flutter/foundation.dart';
import '../services/api_service.dart';

/// Centralized data cache provider that stores all app data in memory
/// This allows instant navigation without refetching data
class DataCacheProvider extends ChangeNotifier {
  // Dashboard data
  Map<String, dynamic>? _dashboardStats;

  // Lists
  List<dynamic> _riders = [];
  List<dynamic> _loans = [];
  List<dynamic> _bikes = [];
  List<dynamic> _stages = [];
  List<dynamic> _fuelStations = [];
  List<dynamic> _guarantors = [];
  List<dynamic> _users = [];
  List<dynamic> _roles = [];
  List<dynamic> _supportMessages = [];
  List<dynamic> _payments = [];
  List<dynamic> _stationStaff = [];
  List<dynamic> _fueledLoans = [];
  Map<String, dynamic>? _grantableUsers;
  List<dynamic> _fuelTypes = [];
  List<dynamic> _paymentMethods = [];
  List<dynamic> _paymentHistory = [];

  // Loading states
  bool _isLoading = false;
  Map<String, bool> _loadingStates = {};

  // Cache timestamps
  Map<String, DateTime> _cacheTimestamps = {};

  // Cache duration - reduced to 1 minute so new loans appear faster
  static const Duration cacheDuration = Duration(minutes: 1);

  // Getters
  Map<String, dynamic>? get dashboardStats => _dashboardStats;
  List<dynamic> get riders => _riders;
  List<dynamic> get loans => _loans;
  List<dynamic> get bikes => _bikes;
  List<dynamic> get stages => _stages;
  List<dynamic> get fuelStations => _fuelStations;
  List<dynamic> get guarantors => _guarantors;
  List<dynamic> get users => _users;
  List<dynamic> get roles => _roles;
  List<dynamic> get supportMessages => _supportMessages;
  List<dynamic> get payments => _payments;
  List<dynamic> get stationStaff => _stationStaff;
  List<dynamic> get fueledLoans => _fueledLoans;
  Map<String, dynamic>? get grantableUsers => _grantableUsers;
  List<dynamic> get fuelTypes => _fuelTypes;
  List<dynamic> get paymentMethods => _paymentMethods;
  List<dynamic> get paymentHistory => _paymentHistory;
  bool get isLoading => _isLoading;

  bool isDataLoading(String key) => _loadingStates[key] ?? false;
  bool isDataCached(String key) => _cacheTimestamps.containsKey(key);
  bool isDataStale(String key) {
    if (!_cacheTimestamps.containsKey(key)) return true;
    final age = DateTime.now().difference(_cacheTimestamps[key]!);
    return age > cacheDuration;
  }

  /// Preload all data based on user role during login
  Future<void> preloadAllData(String token, String userRole) async {
    _isLoading = true;
    notifyListeners();

    try {
      // 1. Load dashboard stats as highest priority
      await _loadDashboardStats(token);

      // Notify listeners so the dashboard can start showing data
      _isLoading = false;
      notifyListeners();

      // 2. Load remaining data in background (server will queue them)
      final otherFutures = <Future>[];

      if (userRole.toLowerCase() == 'admin') {
        otherFutures.addAll([
          _loadRiders(token),
          _loadLoans(token),
          _loadBikes(token),
          _loadStages(token),
          _loadFuelStations(token),
          _loadGuarantors(token),
          _loadUsers(token),
          _loadRoles(token),
          _loadSupportMessages(token),
          _loadPayments(token),
          _loadGrantableUsers(token),
          _loadFuelTypes(token),
          _loadPaymentMethods(token),
          _loadStationStaff(token),
          _loadFueledLoans(token),
        ]);
      } else {
        otherFutures.addAll([
          _loadLoans(token),
          _loadFuelStations(token),
          _loadStages(token),
          _loadSupportMessages(token),
          _loadPaymentHistory(token),
        ]);
      }

      // Wait for everything else to finish if needed, or let it happen in background
      await Future.wait(otherFutures);

      if (kDebugMode) {
        print('Background data preloaded successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error preloading data: $e');
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Individual load methods
  Future<void> _loadDashboardStats(String token) async {
    try {
      _loadingStates['dashboardStats'] = true;
      _dashboardStats = await ApiService.getDashboardStats(token);
      _cacheTimestamps['dashboardStats'] = DateTime.now();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading ${e.toString()}');
      }
      rethrow;
    } finally {
      _loadingStates['dashboardStats'] = false;
    }
  }

  Future<void> _loadRiders(String token) async {
    try {
      _loadingStates['riders'] = true;
      _riders = await ApiService.getRiders(token);
      _cacheTimestamps['riders'] = DateTime.now();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading: $e');
      }
      rethrow;
    } finally {
      _loadingStates['riders'] = false;
    }
  }

  Future<void> _loadLoans(String token) async {
    try {
      _loadingStates['loans'] = true;
      _loans = await ApiService.getLoans(token);
      _cacheTimestamps['loans'] = DateTime.now();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading: $e');
      }
      rethrow;
    } finally {
      _loadingStates['loans'] = false;
    }
  }

  Future<void> _loadBikes(String token) async {
    try {
      _loadingStates['bikes'] = true;
      _bikes = await ApiService.getBikes(token);
      _cacheTimestamps['bikes'] = DateTime.now();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading: $e');
      }
      rethrow;
    } finally {
      _loadingStates['bikes'] = false;
    }
  }

  Future<void> _loadStages(String token) async {
    try {
      _loadingStates['stages'] = true;
      _stages = await ApiService.getStages(token);
      _cacheTimestamps['stages'] = DateTime.now();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading: $e');
      }
      rethrow;
    } finally {
      _loadingStates['stages'] = false;
    }
  }

  Future<void> _loadFuelStations(String token) async {
    try {
      _loadingStates['fuelStations'] = true;
      _fuelStations = await ApiService.getFuelStations(token);
      _cacheTimestamps['fuelStations'] = DateTime.now();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading: $e');
      }
      rethrow;
    } finally {
      _loadingStates['fuelStations'] = false;
    }
  }

  Future<void> _loadGuarantors(String token) async {
    try {
      _loadingStates['guarantors'] = true;
      _guarantors = await ApiService.getGuarantors(token);
      _cacheTimestamps['guarantors'] = DateTime.now();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading: $e');
      }
      rethrow;
    } finally {
      _loadingStates['guarantors'] = false;
    }
  }

  Future<void> _loadUsers(String token) async {
    try {
      _loadingStates['users'] = true;
      _users = await ApiService.getUsers(token);
      _cacheTimestamps['users'] = DateTime.now();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading: $e');
      }
      rethrow;
    } finally {
      _loadingStates['users'] = false;
    }
  }

  Future<void> _loadRoles(String token) async {
    try {
      _loadingStates['roles'] = true;
      _roles = await ApiService.getRoles(token);
      _cacheTimestamps['roles'] = DateTime.now();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading: $e');
      }
      rethrow;
    } finally {
      _loadingStates['roles'] = false;
    }
  }

  Future<void> _loadSupportMessages(String token) async {
    try {
      _loadingStates['supportMessages'] = true;
      _supportMessages = await ApiService.getSupportMessages(token);
      _cacheTimestamps['supportMessages'] = DateTime.now();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading: $e');
      }
      rethrow;
    } finally {
      _loadingStates['supportMessages'] = false;
    }
  }

  Future<void> _loadPayments(String token) async {
    try {
      _loadingStates['payments'] = true;
      _payments = await ApiService.getAllPayments(token);
      _cacheTimestamps['payments'] = DateTime.now();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading: $e');
      }
      rethrow;
    } finally {
      _loadingStates['payments'] = false;
    }
  }

  Future<void> _loadGrantableUsers(String token) async {
    try {
      _loadingStates['grantableUsers'] = true;
      _grantableUsers = await ApiService.getGrantableUsers(token);
      _cacheTimestamps['grantableUsers'] = DateTime.now();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading: $e');
      }
      rethrow;
    } finally {
      _loadingStates['grantableUsers'] = false;
    }
  }

  Future<void> _loadFuelTypes(String token) async {
    try {
      _loadingStates['fuelTypes'] = true;
      _fuelTypes = await ApiService.getFuelTypes(token);
      _cacheTimestamps['fuelTypes'] = DateTime.now();
    } catch (e) {
      if (kDebugMode) print('Error loading fuel types: $e');
    } finally {
      _loadingStates['fuelTypes'] = false;
    }
  }

  Future<void> _loadPaymentMethods(String token) async {
    try {
      _loadingStates['paymentMethods'] = true;
      _paymentMethods = await ApiService.getPaymentMethods(token);
      _cacheTimestamps['paymentMethods'] = DateTime.now();
    } catch (e) {
      if (kDebugMode) print('Error loading payment methods: $e');
    } finally {
      _loadingStates['paymentMethods'] = false;
    }
  }

  Future<void> _loadPaymentHistory(String token) async {
    try {
      _loadingStates['paymentHistory'] = true;
      final data = await ApiService.getPaymentHistory(token, perPage: 20);
      _paymentHistory = List<dynamic>.from(data['data'] ?? []);
      _cacheTimestamps['paymentHistory'] = DateTime.now();
    } catch (e) {
      if (kDebugMode) print('Error loading payment history: $e');
    } finally {
      _loadingStates['paymentHistory'] = false;
    }
  }

  Future<void> _loadStationStaff(String token) async {
    try {
      _loadingStates['stationStaff'] = true;
      _stationStaff = await ApiService.getFuelStationStaff(token);
      _cacheTimestamps['stationStaff'] = DateTime.now();
    } catch (e) {
      if (kDebugMode) print('Error loading station staff: $e');
    } finally {
      _loadingStates['stationStaff'] = false;
    }
  }

  Future<void> _loadFueledLoans(String token) async {
    try {
      _loadingStates['fueledLoans'] = true;
      _fueledLoans = await ApiService.getFueledLoans(token);
      _cacheTimestamps['fueledLoans'] = DateTime.now();
    } catch (e) {
      if (kDebugMode) print('Error loading fueled loans: $e');
    } finally {
      _loadingStates['fueledLoans'] = false;
    }
  }

  // Public refresh methods
  Future<void> refreshDashboardStats(String token) async {
    await _loadDashboardStats(token);
    notifyListeners();
  }

  Future<void> refreshRiders(String token) async {
    await _loadRiders(token);
    notifyListeners();
  }

  Future<void> refreshLoans(String token) async {
    await _loadLoans(token);
    notifyListeners();
  }

  Future<void> refreshBikes(String token) async {
    await _loadBikes(token);
    notifyListeners();
  }

  Future<void> refreshStages(String token) async {
    await _loadStages(token);
    notifyListeners();
  }

  Future<void> refreshFuelStations(String token) async {
    await _loadFuelStations(token);
    notifyListeners();
  }

  Future<void> refreshGuarantors(String token) async {
    await _loadGuarantors(token);
    notifyListeners();
  }

  Future<void> refreshUsers(String token) async {
    await _loadUsers(token);
    notifyListeners();
  }

  Future<void> refreshRoles(String token) async {
    await _loadRoles(token);
    notifyListeners();
  }

  Future<void> refreshSupportMessages(String token) async {
    await _loadSupportMessages(token);
    notifyListeners();
  }

  Future<void> refreshPayments(String token) async {
    await _loadPayments(token);
    notifyListeners();
  }

  Future<void> refreshGrantableUsers(String token) async {
    await _loadGrantableUsers(token);
    notifyListeners();
  }

  Future<void> refreshFuelTypes(String token) async {
    await _loadFuelTypes(token);
    notifyListeners();
  }

  Future<void> refreshPaymentMethods(String token) async {
    await _loadPaymentMethods(token);
    notifyListeners();
  }

  Future<void> refreshPaymentHistory(String token) async {
    await _loadPaymentHistory(token);
    notifyListeners();
  }

  Future<void> refreshStationStaff(String token) async {
    await _loadStationStaff(token);
    notifyListeners();
  }

  Future<void> refreshFueledLoans(String token) async {
    await _loadFueledLoans(token);
    notifyListeners();
  }

  /// Refresh stale data automatically
  Future<void> refreshStaleData(String token) async {
    final futures = <Future>[];

    if (isDataStale('dashboardStats')) {
      futures.add(_loadDashboardStats(token));
    }
    if (isDataStale('riders')) {
      futures.add(_loadRiders(token));
    }
    if (isDataStale('loans')) {
      futures.add(_loadLoans(token));
    }
    if (isDataStale('bikes')) {
      futures.add(_loadBikes(token));
    }
    if (isDataStale('stages')) {
      futures.add(_loadStages(token));
    }
    if (isDataStale('fuelStations')) {
      futures.add(_loadFuelStations(token));
    }
    if (isDataStale('guarantors')) {
      futures.add(_loadGuarantors(token));
    }
    if (isDataStale('users')) {
      futures.add(_loadUsers(token));
    }
    if (isDataStale('roles')) {
      futures.add(_loadRoles(token));
    }
    if (isDataStale('supportMessages')) {
      futures.add(_loadSupportMessages(token));
    }
    if (isDataStale('payments')) {
      futures.add(_loadPayments(token));
    }
    if (isDataStale('grantableUsers')) {
      futures.add(_loadGrantableUsers(token));
    }
    if (isDataStale('fuelTypes')) {
      futures.add(_loadFuelTypes(token));
    }
    if (isDataStale('paymentMethods')) {
      futures.add(_loadPaymentMethods(token));
    }
    if (isDataStale('stationStaff')) {
      futures.add(_loadStationStaff(token));
    }
    if (isDataStale('fueledLoans')) {
      futures.add(_loadFueledLoans(token));
    }
    if (isDataStale('paymentHistory')) {
      futures.add(_loadPaymentHistory(token));
    }

    await Future.wait(futures);
    notifyListeners();
  }

  /// Clear all cached data
  void clearCache() async {
    _dashboardStats = null;
    _riders = [];
    _loans = [];
    _bikes = [];
    _stages = [];
    _fuelStations = [];
    _guarantors = [];
    _users = [];
    _roles = [];
    _supportMessages = [];
    _payments = [];
    _stationStaff = [];
    _fueledLoans = [];
    _grantableUsers = null;
    _fuelTypes = [];
    _paymentMethods = [];
    _paymentHistory = [];
    _cacheTimestamps.clear();
    _loadingStates.clear();

    notifyListeners();
  }

  /// Update specific cached item (for optimistic updates)
  void updateLoan(dynamic loanData) {
    // Support both 'id' and 'loan_id' as primary key
    final id = loanData['loan_id'] ?? loanData['id'];
    final index = _loans.indexWhere(
      (l) => (l['loan_id'] ?? l['id']) == id,
    );
    if (index != -1) {
      _loans[index] = loanData;
    } else {
      _loans.insert(0, loanData); // Insert at top so it shows first
    }
    notifyListeners();
  }

  void removeLoan(int loanId) {
    _loans.removeWhere((l) => (l['loan_id'] ?? l['id']) == loanId);
    notifyListeners();
  }

  /// Force invalidate loans cache so next load fetches fresh data
  void invalidateLoans() {
    _cacheTimestamps.remove('loans');
    _cacheTimestamps.remove('dashboardStats');
  }

  void updateRider(dynamic riderData) {
    final index = _riders.indexWhere(
      (r) => r['rider_id'] == riderData['rider_id'],
    );
    if (index != -1) {
      _riders[index] = riderData;
    } else {
      _riders.add(riderData);
    }
    notifyListeners();
  }

  void removeRider(int riderId) {
    _riders.removeWhere((r) => r['rider_id'] == riderId);
    notifyListeners();
  }

  void updateBike(dynamic bikeData) {
    final index = _bikes.indexWhere((b) => b['bike_id'] == bikeData['bike_id']);
    if (index != -1) {
      _bikes[index] = bikeData;
    } else {
      _bikes.add(bikeData);
    }
    notifyListeners();
  }

  void removeBike(int bikeId) {
    _bikes.removeWhere((b) => b['bike_id'] == bikeId);
    notifyListeners();
  }

  void updateStationStaff(List<dynamic> data) {
    _stationStaff = data;
    _cacheTimestamps['stationStaff'] = DateTime.now();
    notifyListeners();
  }

  void updateGrantableUsers(Map<String, dynamic> data) {
    _grantableUsers = data;
    _cacheTimestamps['grantableUsers'] = DateTime.now();
    notifyListeners();
  }
}
