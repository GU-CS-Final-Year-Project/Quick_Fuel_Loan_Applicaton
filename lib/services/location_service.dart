import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'api_service.dart';

/// A singleton background service that continuously tracks the authenticated
/// rider's GPS position and pushes it to the backend every [_intervalSeconds].
///
/// Lifecycle:
///   - Call [LocationService.instance.start(token)] once after login.
///   - Call [LocationService.instance.stop()] on logout.
///   - The service keeps running even when the rider navigates between screens.
class LocationService {
  LocationService._internal();
  static final LocationService instance = LocationService._internal();

  static const int _intervalSeconds = 15;

  Timer? _timer;
  String? _token;
  bool _running = false;

  // Last known position — readable by any screen
  Position? lastPosition;
  DateTime? lastUpdatedAt;

  /// Start tracking. Safe to call multiple times — only starts once.
  Future<void> start(String token) async {
    _token = token;
    if (_running) return;

    // Check / request permission before starting
    final ok = await _ensurePermission();
    if (!ok) {
      if (kDebugMode) print('[LocationService] Permission denied — not starting.');
      return;
    }

    _running = true;
    // Push immediately, then every N seconds
    await _push();
    _timer = Timer.periodic(Duration(seconds: _intervalSeconds), (_) => _push());
    if (kDebugMode) print('[LocationService] Started (every ${_intervalSeconds}s).');
  }

  /// Stop tracking (call on logout or when rider role is confirmed absent).
  void stop() {
    _timer?.cancel();
    _timer = null;
    _running = false;
    _token = null;
    lastPosition = null;
    lastUpdatedAt = null;
    if (kDebugMode) print('[LocationService] Stopped.');
  }

  /// Update the auth token without restarting (e.g. after token refresh).
  void updateToken(String token) => _token = token;

  bool get isRunning => _running;

  // ── Internal ────────────────────────────────────────────────────────────

  Future<bool> _ensurePermission() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return false;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      return permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
    } catch (e) {
      if (kDebugMode) print('[LocationService] Permission error: $e');
      return false;
    }
  }

  Future<void> _push() async {
    if (_token == null) return;
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      lastPosition = position;
      lastUpdatedAt = DateTime.now();
      await ApiService.updateRiderLocation(_token!, position.latitude, position.longitude);
      if (kDebugMode) {
        print('[LocationService] Pushed ${position.latitude}, ${position.longitude}');
      }
    } catch (e) {
      // Swallow errors — we don't want location failures to crash anything
      if (kDebugMode) print('[LocationService] Push failed: $e');
    }
  }
}
