import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user.dart';
import '../models/loan.dart';
import '../models/transaction.dart';
import '../services/api_service.dart';
import 'data_cache_provider.dart';

class AuthProvider extends ChangeNotifier {
  User? _user; // Start with null user for auth flow
  String? _token;
  Loan? _loan;
  List<Transaction> _transactions = [];
  String? _lastAuthError;

  bool get isAuthenticated => _user != null;
  User? get user => _user;
  String? get token => _token;
  Loan? get loan => _loan;
  List<Transaction> get transactions => _transactions;
  String? get lastAuthError => _lastAuthError;

  Future<bool> login(
    String email,
    String password, {
    BuildContext? context,
  }) async {
    try {
      _lastAuthError = null;

      if (email.isEmpty || password.isEmpty) {
        _lastAuthError = 'Email and password are required';
        return false;
      }

      // TEMPORARY: Mock login for testing UI without backend
      // Remove this block when backend is ready
      if (email == 'test@test.com' && password == 'password') {
        _token = 'mock_token_12345';
        _user = User(
          userId: 1,
          name: 'Test User',
          email: 'test@test.com',
          phoneNumber: '0770000000',
          nationalIdNumber: '12345678',
          registrationDate: DateTime.now(),
          roles: [],
          roleId: 3,
          roleName: 'Rider',
          riderId: 1,
        );
        notifyListeners();

        // Save token so auto-login works on next app restart
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', _token!);

        // Preload data in background for instant cached views
        if (context != null && context.mounted) {
          _preloadDataInBackground(context);
        }

        return true;
      }
      // END TEMPORARY MOCK

      final response = await ApiService.login(email, password);
      _token = response['access_token'];

      if (_token == null || _token!.isEmpty) {
        _lastAuthError = 'Login failed: missing access token';
        return false;
      }

      // Save token for auto-login next time
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', _token!);

      // Fetch user details
      final userResponse = await ApiService.getUser(_token!);

      // Extract user data from response (API returns {user: {...}} or {data: {...}})
      final userData = userResponse['user'] ?? userResponse['data'] ?? userResponse;
      _user = User.fromJson(userData);

      // Load rider's current loan status before preloading
      await _loadRiderLoan();

      notifyListeners();

      // Preload data in background without blocking login
      if (context != null && context.mounted) {
        _preloadDataInBackground(context);
      }

      return true;
    } catch (e) {
      _lastAuthError = e.toString()
          .replaceFirst('Exception: ', '')
          .replaceFirst('HTTP 422: ', '')
          .replaceFirst('HTTP 401: ', '')
          .replaceFirst('HTTP 500: ', '');
      if (kDebugMode) {
        print("Login error: $e");
      }
    }
    return false;
  }

  /// Load the rider's current active loan
  Future<void> _loadRiderLoan() async {
    try {
      if (_token == null) return;

      // Get loans — backend auto-filters by rider if user is a rider
      final loans = await ApiService.getLoans(_token!);

      if (kDebugMode) print("Fetched ${loans.length} loans for rider");

      // Find the first active loan belonging to this rider
      final riderId = _user?.riderId;

      for (var loanData in loans) {
        final loan = Loan.fromJson(loanData);

        if (kDebugMode) {
          print(
            "Loan ${loan.loanId}: rider_id=${loan.riderId}, status=${loan.status}",
          );
        }

        // If riderId is known, verify ownership; otherwise trust backend filtering
        if (riderId != null && loan.riderId != riderId) continue;

        if ([
          'pending',
          'approved',
          'disbursed',
          'fuelled',
          'active',
          'overdue',
        ].contains(loan.status)) {
          _loan = loan;
          if (kDebugMode)
            print("Found active loan: ${loan.loanNumber} — ${loan.status}");
          break;
        }
      }

      if (_loan == null && kDebugMode) {
        print("No active loan found for rider $riderId");
      }
    } catch (e) {
      if (kDebugMode) {
        print("Load rider loan error: $e");
      }
    }
  }

  // Separate method to preload data in background
  Future<void> _preloadDataInBackground(BuildContext context) async {
    if (_token == null || _user == null) return;

    try {
      final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
      final userRole = _user?.roleName ?? 'Rider';

      // Preload all data in background without blocking UI
      await dataCache.preloadAllData(_token!, userRole);

      // Update loan if available
      if (dataCache.loans.isNotEmpty) {
        _loan = Loan.fromJson(dataCache.loans.first);
        notifyListeners();
      }
    } catch (e) {
      if (kDebugMode) {
        print("Background preload error: $e");
      }
      // Don't fail login if background preload fails
    }
  }

  Future<bool> register(
    String name,
    String email,
    String phone,
    String password,
  ) async {
    // Determine implementation
    return false;
  }

  Future<bool> tryAutoLogin({BuildContext? context}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString('auth_token');

      if (savedToken == null || savedToken.isEmpty) return false;

      // Verify token is still valid
      try {
        final userResponse = await ApiService.getUser(savedToken);
        final userData = userResponse['user'] ?? userResponse['data'] ?? userResponse;

        _token = savedToken;
        _user = User.fromJson(userData);

        // Load rider loan if applicable
        await _loadRiderLoan();

        notifyListeners();

        // Pre-cache all admin data during splash screen
        if (context != null && context.mounted) {
          unawaited(_preloadDataInBackground(context));
        }

        return true;
      } catch (e) {
        // Token expired — clear it
        await prefs.remove('auth_token');
        return false;
      }
    } catch (e) {
      if (kDebugMode) print('Auto-login error: $e');
      return false;
    }
  }

  Future<void> _clearSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }

  void logout({BuildContext? context}) async {
    _user = null;
    _token = null;
    _loan = null;
    _transactions = [];

    // Clear data cache on logout
    if (context != null) {
      final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
      dataCache.clearCache();
    }

    notifyListeners();
  }

  Future<bool> requestLoan(
    double principal,
    double interest,
    int days, {
    int? stationId,
    required DateTime dueDate,
    required String reason,
    BuildContext? context,
  }) async {
    try {
      if (_token == null || _user == null) {
        _lastAuthError = 'Not authenticated. Please log in again.';
        if (kDebugMode) {
          print("Request loan error: No token or user");
        }
        return false;
      }

      final riderId = _user!.riderId ?? _user!.userId;

      if (riderId == null) {
        if (kDebugMode) {
          print("Request loan error: User is not a rider (riderId is null)");
        }
        return false;
      }

      // Calculate interest rate based on days
      double interestRate = 0.10;
      if (days == 1) {
        interestRate = 0.10;
      } else if (days == 3) {
        interestRate = 0.20;
      } else if (days == 7) {
        interestRate = 0.50;
      }

      // Fetch rider details to get guarantor_id if needed
      Map<String, dynamic>? riderDetails;
      try {
        riderDetails = await ApiService.getRiderDetails(_token!, riderId);
        if (kDebugMode) print('Rider details: $riderDetails');
      } catch (e) {
        if (kDebugMode) print('Could not fetch rider details: $e');
      }

      final data = <String, dynamic>{
        'rider_id': riderId,
        'amount': principal,
        'interest_rate':
            interestRate * 100, // Convert to percentage (10, 20, 50)
        'reason_for_loan': reason,
        'due_date': DateFormat('yyyy-MM-dd').format(dueDate),
        'loan_date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
        'station_id': stationId,
      };

      // Add guarantor_id if available from rider details
      if (riderDetails != null) {
        final guarantorId =
            riderDetails['guarantor_id'] ??
            riderDetails['guarantor']?['guarantor_id'] ??
            riderDetails['guarantor']?['id'];
        if (guarantorId != null) data['guarantor_id'] = guarantorId;

        // Only override station_id from rider profile if caller didn't provide one
        if (data['station_id'] == null) {
          final profileStationId =
              riderDetails['station_id'] ?? riderDetails['fuel_station_id'];
          if (profileStationId != null) data['station_id'] = profileStationId;
        }
      }

      if (kDebugMode) {
        print("Requesting loan with data: $data");
      }

      final response = await ApiService.requestLoan(_token!, data);

      if (kDebugMode) {
        print("Loan request response: $response");
      }

      // Accept any response that has an id field (loan_id or id)
      if (response['loan_id'] != null || response['id'] != null) {
        // Invalidate cache so admin dashboard shows the new loan immediately
        if (context != null && context.mounted) {
          final dataCache = Provider.of<DataCacheProvider>(
            context,
            listen: false,
          );
          dataCache.invalidateLoans();
        }
        await refreshLoanStatus();
        return true;
      }

      _lastAuthError = response['message']?.toString() ?? 'Loan request failed';
      return false;
    } catch (e) {
      _lastAuthError = e
          .toString()
          .replaceAll('Exception: ', '')
          .replaceAll('Exception:', '');
      if (kDebugMode) print('Request loan error: $e');
      return false;
    }
  }

  Future<void> refreshLoanStatus() async {
    await _loadRiderLoan();
    notifyListeners();
  }

  void repayLoan() {
    _loan = null;
    notifyListeners();
  }

  void addTransaction(Transaction transaction) {
    _transactions.insert(0, transaction);
    notifyListeners();
  }

  Future<bool> updateProfile(Map<String, dynamic> data) async {
    try {
      if (_token == null || _user == null) return false;
      if (kDebugMode) print('Updating profile for userId: ${_user!.userId}');
      final response = await ApiService.updateProfile(
        _token!,
        _user!.userId,
        data,
      );
      final userData = response['user'] ?? response['data'] ?? response;
      _user = User.fromJson(userData);
      notifyListeners();
      return true;
    } catch (e) {
      _lastAuthError = e.toString();
      if (kDebugMode) print('Update profile error: $e');
      return false;
    }
  }
}
