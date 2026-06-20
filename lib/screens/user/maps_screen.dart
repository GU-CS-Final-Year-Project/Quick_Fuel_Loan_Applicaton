import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../../widgets/bottom_nav.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../services/api_service.dart';

import '../../models/location_item.dart';

class MapsScreen extends StatefulWidget {
  const MapsScreen({super.key});

  @override
  State<MapsScreen> createState() => _MapsScreenState();
}

class _MapsScreenState extends State<MapsScreen> {
  final MapController _mapController = MapController();

  // Default center: Gulu, Uganda
  double _userLat = 2.7747;
  double _userLng = 32.2989;
  bool _locationLoaded = false;

  // Petrol Stations - will be loaded from API
  List<LocationItem> _stations = [];

  // Boda Boda Stages - will be loaded from API
  List<LocationItem> _stages = [];

  // Rider's own stage and station (highlighted on map)
  int? _myStageId;
  LocationItem? _myStage;
  LocationItem? _myStation;

  // Navigation state
  LocationItem? _navigatingTo;
  StreamSubscription<Position>? _locationSub;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
    _startLocationTracking();
    _loadData();
    // Auto-refresh data every 30 seconds
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _fetchData(),
    );
  }

  Timer? _refreshTimer;

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _locationSub?.cancel();
    super.dispose();
  }

  void _loadData() {
    // Use cached data if available, otherwise fetch
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
    
    if (dataCache.fuelStations.isNotEmpty || dataCache.stages.isNotEmpty) {
      _processData(dataCache.fuelStations, dataCache.stages);
    } else {
      _fetchData();
    }
    // Always load rider's own stage/station
    _loadRiderDetails();
  }

  Future<void> _loadRiderDetails() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      final riderId = authProvider.user?.riderId;
      if (token == null || riderId == null) return;

      final riderData = await ApiService.getRiderDetails(token, riderId);
      final stageId = riderData['stage_id'];

      if (mounted) {
        setState(() => _myStageId = stageId is int ? stageId : int.tryParse(stageId?.toString() ?? ''));
      }

      // Find the rider's loan to get their assigned station
      final loans = await ApiService.getLoans(token);
      final activeLoan = loans.firstWhere(
        (l) => ['active', 'fuelled', 'approved', 'disbursed', 'pending'].contains(
            (l['status'] ?? '').toString().toLowerCase()),
        orElse: () => {},
      );

      if (activeLoan.isNotEmpty && activeLoan['station_id'] != null) {
        final stationId = activeLoan['station_id'];
        // Find matching station in the list
        final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
        final stationData = dataCache.fuelStations.firstWhere(
          (s) => (s['station_id'] ?? s['id'])?.toString() == stationId.toString(),
          orElse: () => {},
        );
        if (stationData.isNotEmpty && mounted) {
          final lat = double.tryParse(stationData['latitude']?.toString() ?? '0') ?? 0;
          final lng = double.tryParse(stationData['longitude']?.toString() ?? '0') ?? 0;
          if (lat != 0 && lng != 0) {
            setState(() {
              _myStation = LocationItem(
                name: stationData['station_name'] ?? stationData['name'] ?? 'My Station',
                address: stationData['location'] ?? '',
                latitude: lat,
                longitude: lng,
                hours: 'Your assigned station',
              );
            });
          }
        }
      }
    } catch (_) {}
  }

  void _processData(List<dynamic> stationsData, List<dynamic> stagesData) {
    final stationsList = stationsData.whereType<Map<String, dynamic>>().map(
      (stationJson) {
        return LocationItem(
          name:
              stationJson['station_name']?.toString() ?? 'Unknown Station',
          address:
              stationJson['location']?.toString() ?? 'Unknown Location',
          latitude: stationJson['latitude'] != null
              ? (stationJson['latitude'] is num
                    ? (stationJson['latitude'] as num).toDouble()
                    : (double.tryParse(
                            stationJson['latitude'].toString(),
                          ) ??
                          0.0))
              : 0.0,
          longitude: stationJson['longitude'] != null
              ? (stationJson['longitude'] is num
                    ? (stationJson['longitude'] as num).toDouble()
                    : (double.tryParse(
                            stationJson['longitude'].toString(),
                          ) ??
                          0.0))
              : 0.0,
          hours: stationJson['status']?.toString() ?? 'Open',
        );
      },
    ).toList();

    final stagesList = stagesData.whereType<Map<String, dynamic>>().map((
      stageJson,
    ) {
      return LocationItem(
        name: stageJson['stage_name']?.toString() ?? 'Unknown Stage',
        address: stageJson['location']?.toString() ?? 'Unknown Location',
        latitude: stageJson['latitude'] != null
            ? (stageJson['latitude'] is num
                  ? (stageJson['latitude'] as num).toDouble()
                  : (double.tryParse(stageJson['latitude'].toString()) ??
                        0.0))
            : 0.0,
        longitude: stageJson['longitude'] != null
            ? (stageJson['longitude'] is num
                  ? (stageJson['longitude'] as num).toDouble()
                  : (double.tryParse(stageJson['longitude'].toString()) ??
                        0.0))
            : 0.0,
        hours: stageJson['status']?.toString() ?? 'Active',
      );
    }).toList();

    if (mounted) {
      setState(() {
        _stations = stationsList;
        _stages = stagesList;
        // Find rider's own stage
        if (_myStageId != null) {
          final myStageData = stagesData.whereType<Map<String, dynamic>>().firstWhere(
            (s) => (s['stage_id'] ?? s['id'])?.toString() == _myStageId.toString(),
            orElse: () => {},
          );
          if (myStageData.isNotEmpty) {
            final lat = myStageData['latitude'] != null
                ? (myStageData['latitude'] is num ? (myStageData['latitude'] as num).toDouble() : double.tryParse(myStageData['latitude'].toString()) ?? 0.0)
                : 0.0;
            final lng = myStageData['longitude'] != null
                ? (myStageData['longitude'] is num ? (myStageData['longitude'] as num).toDouble() : double.tryParse(myStageData['longitude'].toString()) ?? 0.0)
                : 0.0;
            if (lat != 0 && lng != 0) {
              _myStage = LocationItem(
                name: myStageData['stage_name']?.toString() ?? 'My Stage',
                address: myStageData['location']?.toString() ?? '',
                latitude: lat,
                longitude: lng,
                hours: 'Your assigned stage',
              );
            }
          }
        }
      });
    }
  }

  Future<void> _fetchData() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;

      if (token != null) {
        final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
        
        // Refresh cache if stale or empty
        if (dataCache.fuelStations.isEmpty || dataCache.stages.isEmpty) {
          await Future.wait([
            dataCache.refreshFuelStations(token),
            dataCache.refreshStages(token),
          ]);
        }
        
        _processData(dataCache.fuelStations, dataCache.stages);
      }
    } catch (e) {
      if (mounted) {
        // Silently handle errors - data will remain empty
      }
    }
  }

  Future<void> _getCurrentLocation() async {
    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please enable location services')),
          );
        }
        return;
      }

      // Check location permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Location permission denied')),
            );
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Location permission permanently denied'),
            ),
          );
        }
        return;
      }

      // Get current position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _userLat = position.latitude;
        _userLng = position.longitude;
        _locationLoaded = true;
      });

      // Move map to user location
      _mapController.move(LatLng(_userLat, _userLng), 13.0);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error getting location: $e')));
      }
    }
  }

  void _startLocationTracking() {
    try {
      _locationSub = Geolocator.getPositionStream().listen((Position position) {
        if (!mounted) return;
        setState(() {
          _userLat = position.latitude;
          _userLng = position.longitude;
          _locationLoaded = true;
        });
        if (_navigatingTo != null) {
          _mapController.move(LatLng(_userLat, _userLng), 15.0);
        }
      });
    } catch (e) {
      // Silently fail if location tracking not available
    }
  }

  List<Marker> _getMarkers() {
    final markers = <Marker>[];

    // Petrol stations — black, rider's assigned station highlighted in green
    for (final location in _stations) {
      if (location.latitude == 0.0 && location.longitude == 0.0) continue;
      final isMyStation = _myStation != null &&
          location.latitude == _myStation!.latitude &&
          location.longitude == _myStation!.longitude;
      markers.add(
        Marker(
          point: LatLng(location.latitude, location.longitude),
          width: isMyStation ? 52 : 44,
          height: isMyStation ? 52 : 44,
          child: GestureDetector(
            onTap: () => _showLocationDialog(location,
                isHighlighted: isMyStation, highlightLabel: 'Your Station'),
            child: Container(
              decoration: BoxDecoration(
                color: isMyStation ? Colors.green : Colors.black87,
                shape: BoxShape.circle,
                border: isMyStation ? Border.all(color: Colors.white, width: 3) : null,
                boxShadow: [
                  BoxShadow(
                    color: (isMyStation ? Colors.green : Colors.black).withOpacity(0.35),
                    blurRadius: isMyStation ? 10 : 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(LucideIcons.fuel, color: Colors.white,
                  size: isMyStation ? 26 : 22),
            ),
          ),
        ),
      );
    }

    // Boda stages — orange, rider's own stage highlighted in indigo
    for (final location in _stages) {
      if (location.latitude == 0.0 && location.longitude == 0.0) continue;
      final isMyStage = _myStage != null &&
          location.latitude == _myStage!.latitude &&
          location.longitude == _myStage!.longitude;
      markers.add(
        Marker(
          point: LatLng(location.latitude, location.longitude),
          width: isMyStage ? 52 : 44,
          height: isMyStage ? 52 : 44,
          child: GestureDetector(
            onTap: () => _showLocationDialog(location,
                isHighlighted: isMyStage, highlightLabel: 'Your Stage'),
            child: Container(
              decoration: BoxDecoration(
                color: isMyStage ? Colors.indigo : const Color(0xFFFF6B35),
                shape: BoxShape.circle,
                border: isMyStage ? Border.all(color: Colors.white, width: 3) : null,
                boxShadow: [
                  BoxShadow(
                    color: (isMyStage ? Colors.indigo : Colors.orange).withOpacity(0.35),
                    blurRadius: isMyStage ? 10 : 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(LucideIcons.mapPin, color: Colors.white,
                  size: isMyStage ? 26 : 22),
            ),
          ),
        ),
      );
    }

    // User's current location — blue pulsing dot
    if (_locationLoaded) {
      markers.add(
        Marker(
          point: LatLng(_userLat, _userLng),
          width: 56,
          height: 56,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 56, height: 56,
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
              ),
              Container(
                width: 22, height: 22,
                decoration: BoxDecoration(
                  color: Colors.blue,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(color: Colors.blue.withOpacity(0.4), blurRadius: 8),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return markers;
  }

  void _showLocationDialog(LocationItem location,
      {bool isHighlighted = false, String? highlightLabel}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            Row(children: [
              Container(
                width: 48, height: 48,
                decoration: BoxDecoration(
                  color: isHighlighted
                      ? (highlightLabel == 'Your Stage' ? Colors.indigo.shade50 : Colors.green.shade50)
                      : Colors.grey.shade100,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  highlightLabel == 'Your Stage' ? LucideIcons.mapPin : LucideIcons.fuel,
                  color: isHighlighted
                      ? (highlightLabel == 'Your Stage' ? Colors.indigo : Colors.green)
                      : Colors.black87,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (isHighlighted && highlightLabel != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: highlightLabel == 'Your Stage'
                            ? Colors.indigo.shade50 : Colors.green.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(highlightLabel,
                          style: TextStyle(
                            fontSize: 10, fontWeight: FontWeight.w700,
                            color: highlightLabel == 'Your Stage' ? Colors.indigo : Colors.green,
                          )),
                    ),
                  Text(location.name,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                  if (location.address.isNotEmpty)
                    Text(location.address,
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
                ]),
              ),
            ]),
            // Distance
            if (_locationLoaded)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(LucideIcons.mapPin, size: 14, color: Colors.grey.shade600),
                    const SizedBox(width: 6),
                    Text(
                      _formatDistance(Geolocator.distanceBetween(
                        _userLat, _userLng,
                        location.latitude, location.longitude,
                      )),
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade700, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.grey.shade300),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text('Close', style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _startNavigation(location);
                  },
                  icon: const Icon(LucideIcons.navigation, size: 16),
                  label: const Text('Navigate', style: TextStyle(fontWeight: FontWeight.w600)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    elevation: 0,
                  ),
                ),
              ),

            ]),
          ],
        ),
      ),
    );
  }

  Future<void> _openGoogleMaps(LocationItem location) async {
    final url = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${location.latitude},${location.longitude}',
    );
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open Google Maps')),
        );
      }
    }
  }

  String _formatDistance(double meters) {
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(1)} km away';
    }
    return '${meters.toStringAsFixed(0)} m away';
  }

  void _startNavigation(LocationItem destination) {
    if (!_locationLoaded) return;
    setState(() => _navigatingTo = destination);
    _mapController.move(LatLng(_userLat, _userLng), 15.0);
  }

  void _stopNavigation() {
    setState(() => _navigatingTo = null);
  }

  void _openFullscreenMap() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _FullscreenMapView(
          userLat: _userLat,
          userLng: _userLng,
          stations: _stations,
          stages: _stages,
          locationLoaded: _locationLoaded,
        ),
      ),
    );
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
        automaticallyImplyLeading: false,
        title: const Text(
          'Find Locations',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        centerTitle: false,
        actions: [
          if (_locationLoaded)
            Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.navigation,
                    color: Colors.green.shade700,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Live',
                    style: TextStyle(
                      color: Colors.green.shade700,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(_userLat, _userLng),
              initialZoom: 13.0,
              minZoom: 10.0,
              maxZoom: 18.0,
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://cartodb-basemaps-{s}.global.ssl.fastly.net/light_all/{z}/{x}/{y}.png',
                subdomains: const ['a', 'b', 'c', 'd'],
                userAgentPackageName: 'com.example.jaza_fuel',
              ),
              MarkerLayer(markers: _getMarkers()),
              if (_navigatingTo != null && _locationLoaded)
                PolylineLayer(polylines: [
                  Polyline(
                    points: [
                      LatLng(_userLat, _userLng),
                      LatLng(_navigatingTo!.latitude, _navigatingTo!.longitude),
                    ],
                    color: Colors.green.withValues(alpha: 0.7),
                    strokeWidth: 4,
                  ),
                ]),
            ],
          ),
          // Floating Action Buttons
          Positioned(
            bottom: 20,
            right: 32,
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: IconButton(
                    onPressed: () {
                      if (_locationLoaded) {
                        _mapController.move(LatLng(_userLat, _userLng), 15.0);
                      }
                    },
                    icon: const Icon(
                      LucideIcons.navigation,
                      color: Colors.black87,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: IconButton(
                    onPressed: _openFullscreenMap,
                    icon: const Icon(
                      LucideIcons.maximize2,
                      color: Colors.black87,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Legend
          Positioned(
            top: 16,
            left: 32,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Legend',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildLegendItem(LucideIcons.fuel, 'Stations', Colors.black87),
                  const SizedBox(height: 6),
                  _buildLegendItem(LucideIcons.mapPin, 'My Stage', Colors.indigo),
                  const SizedBox(height: 6),
                  _buildLegendItem(LucideIcons.navigation, 'You', Colors.blue),
                ],
              ),
            ),
          ),
          // Navigation bar
          if (_navigatingTo != null && _locationLoaded)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(LucideIcons.navigation, color: Colors.green, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _navigatingTo!.name,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _formatDistance(Geolocator.distanceBetween(
                              _userLat, _userLng,
                              _navigatingTo!.latitude, _navigatingTo!.longitude,
                            )),
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _stopNavigation,
                      icon: const Icon(LucideIcons.x, size: 16),
                      label: const Text('Stop'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.red,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: _navigatingTo != null ? null : const BottomNav(active: 'maps'),
    );
  }

  Widget _buildLegendItem(IconData icon, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, color: color, size: 14),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 11,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }
}

// Fullscreen Map View
class _FullscreenMapView extends StatefulWidget {
  final double userLat;
  final double userLng;
  final List<LocationItem> stations;
  final List<LocationItem> stages;
  final bool locationLoaded;

  const _FullscreenMapView({
    required this.userLat,
    required this.userLng,
    required this.stations,
    required this.stages,
    required this.locationLoaded,
  });

  @override
  State<_FullscreenMapView> createState() => _FullscreenMapViewState();
}

class _FullscreenMapViewState extends State<_FullscreenMapView> {
  final MapController _mapController = MapController();

  List<Marker> _getMarkers() {
    final markers = <Marker>[];

    // Always show petrol stations (black)
    for (final location in widget.stations) {
      if (location.latitude == 0.0 && location.longitude == 0.0) continue;
      markers.add(
        Marker(
          point: LatLng(location.latitude, location.longitude),
          width: 50,
          height: 50,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.black87,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(LucideIcons.fuel, color: Colors.white, size: 26),
          ),
        ),
      );
    }

    // Always show boda stages (orange)
    for (final location in widget.stages) {
      if (location.latitude == 0.0 && location.longitude == 0.0) continue;
      markers.add(
        Marker(
          point: LatLng(location.latitude, location.longitude),
          width: 50,
          height: 50,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFFFF6B35),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(LucideIcons.bike, color: Colors.white, size: 26),
          ),
        ),
      );
    }

    // User location
    if (widget.locationLoaded) {
      markers.add(
        Marker(
          point: LatLng(widget.userLat, widget.userLng),
          width: 60,
          height: 60,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.3),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.blue, width: 4),
            ),
            child: const Icon(LucideIcons.navigation, color: Colors.blue, size: 30),
          ),
        ),
      );
    }

    return markers;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(widget.userLat, widget.userLng),
              initialZoom: 14.0,
              minZoom: 10.0,
              maxZoom: 18.0,
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://cartodb-basemaps-{s}.global.ssl.fastly.net/light_all/{z}/{x}/{y}.png',
                subdomains: const ['a', 'b', 'c', 'd'],
                userAgentPackageName: 'com.example.jaza_fuel',
              ),
              MarkerLayer(markers: _getMarkers()),
            ],
          ),
          // Top Bar with Close Button and Title
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.only(top: 50, left: 16, right: 16, bottom: 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.6),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        LucideIcons.x,
                        color: Colors.black87,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Text(
                    'Full Map View',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      shadows: [
                        Shadow(
                          color: Colors.black45,
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Legend
          Positioned(
            bottom: 30,
            left: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Legend',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildLegendRow(LucideIcons.fuel, 'Petrol Station', Colors.black87),
                  if (widget.locationLoaded) ...[
                    const SizedBox(height: 8),
                    _buildLegendRow(LucideIcons.navigation, 'Your Location', Colors.grey),
                  ],
                ],
              ),
            ),
          ),
          // Recenter Button
          Positioned(
            bottom: 30,
            right: 16,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: IconButton(
                onPressed: () {
                  if (widget.locationLoaded) {
                    _mapController.move(LatLng(widget.userLat, widget.userLng), 15.0);
                  }
                },
                icon: const Icon(
                  LucideIcons.navigation,
                  color: Colors.black87,
                  size: 22,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendRow(IconData icon, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 12,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }
}
