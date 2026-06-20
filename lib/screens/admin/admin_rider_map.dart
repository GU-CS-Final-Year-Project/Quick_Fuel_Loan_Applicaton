import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/data_cache_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/admin_bottom_nav.dart';

class AdminRiderMap extends StatefulWidget {
  const AdminRiderMap({super.key});

  @override
  State<AdminRiderMap> createState() => _AdminRiderMapState();
}

class _AdminRiderMapState extends State<AdminRiderMap> {
  final MapController _mapController = MapController();
  Timer? _refreshTimer;
  // Selection state
  dynamic _selectedMarker;
  String? _selectedType;
  // Data
  List<Map<String, dynamic>> _riders = [];
  List<Map<String, dynamic>> _stages = [];
  List<Map<String, dynamic>> _stations = [];

  // UI state
  bool _isLoading = true;
  bool _showRiders = true;
  bool _showStages = true;
  bool _showStations = true;
  bool _showAllRiders = true;
  String? _error;
  LatLng _defaultCenter = const LatLng(1.3733, 32.2903); // Uganda center

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(LucideIcons.mapPin, size: 80, color: Colors.grey.shade400),
            const SizedBox(height: 24),
            Text(
              'No Map Data',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Map data is not available at the moment.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _loadCachedData();
    _fetchAll(silent: _hasCachedData);
    _refreshTimer = Timer.periodic(const Duration(seconds: 15), (_) => _fetchAll(silent: true));
  }

  bool _hasCachedData = false;

  void _loadCachedData() {
    final dataCache = Provider.of<DataCacheProvider>(context, listen: false);
    bool hasData = false;
    if (dataCache.riders.isNotEmpty) {
      _riders = _mergeRiders(dataCache.riders, []);
      if (_riders.isNotEmpty) hasData = true;
    }
    if (dataCache.stages.isNotEmpty) {
      _stages = _parseStages(dataCache.stages);
      if (_stages.isNotEmpty) hasData = true;
    }
    if (dataCache.fuelStations.isNotEmpty) {
      _stations = _parseStations(dataCache.fuelStations);
      if (_stations.isNotEmpty) hasData = true;
    }
    if (hasData) {
      _hasCachedData = true;
      _isLoading = false;
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchAll({bool silent = false}) async {
    try {
      final token =
          Provider.of<AuthProvider>(context, listen: false).token ?? '';

      final results = await Future.wait([
        ApiService.getRiderLocations(token).catchError((_) => <dynamic>[]),
        ApiService.getStageMapData(token).catchError((_) => <dynamic>[]),
        ApiService.getFuelStationMapData(token).catchError((_) => <dynamic>[]),
      ]);

      if (!mounted) return;

      final dataCache = Provider.of<DataCacheProvider>(context, listen: false);

      setState(() {
        _riders = _mergeRiders(dataCache.riders, results[0] as List<dynamic>);
        _stages = _parseStages(results[1]);
        _stations = _parseStations(results[2]);
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (mounted && !silent) {
        setState(() {
          _isLoading = false;
          _error = e.toString();
        });
      }
    }
  }

  List<Map<String, dynamic>> _mergeRiders(
      List<dynamic> allRiders, List<dynamic> locations) {
    final locationMap = <dynamic, Map<String, dynamic>>{};
    for (final loc in locations) {
      final id = loc['rider_id'] ?? loc['id'];
      if (id == null) continue;
      final lat = double.tryParse(loc['latitude']?.toString() ?? '');
      final lng = double.tryParse(loc['longitude']?.toString() ?? '');
      if (lat == null || lng == null) continue;
      if (lat < -2 || lat > 5 || lng < 29 || lng > 35) continue;
      locationMap[id] = {
        'lat': lat,
        'lng': lng,
        'last_seen': loc['location_updated_at'] ?? loc['updated_at'],
        'stage_name': loc['stage_name'],
        'stage_id': loc['stage_id'],
      };
    }

    return allRiders
        .where((r) => r['status'] == 'active' || r['status'] == null)
        .map((r) {
          final id = r['rider_id'] ?? r['id'];
          final loc = locationMap[id];
          return {
            'id': id,
            'name': r['full_name'] ?? r['name'] ?? 'Unknown Rider',
            'lat': loc?['lat'] ?? _defaultCenter.latitude,
            'lng': loc?['lng'] ?? _defaultCenter.longitude,
            'status': r['status'] ?? 'active',
            'phone': r['phone_number'] ?? '',
            'hasLocation': loc != null,
            'last_seen': loc?['last_seen'],
            'stage_name': loc?['stage_name'] ?? r['stage_name'],
            'stage_id': loc?['stage_id'] ?? r['stage_id'],
          };
        })
        .toList();
  }

  List<Map<String, dynamic>> _parseStages(List<dynamic> data) {
    return data
        .where((s) {
          if (s['latitude'] == null || s['longitude'] == null) return false;
          final lat = double.tryParse(s['latitude'].toString());
          final lng = double.tryParse(s['longitude'].toString());
          if (lat == null || lng == null) return false;
          return lat >= -2 && lat <= 5 && lng >= 29 && lng <= 35;
        })
        .map((s) => {
              'id': s['stage_id'] ?? s['id'],
              'name': s['stage_name'] ?? s['name'] ?? 'Unknown Stage',
              'lat': double.parse(s['latitude'].toString()),
              'lng': double.parse(s['longitude'].toString()),
              'location': s['location'] ?? '',
              'status': s['status'] ?? 'active',
            })
        .toList();
  }

  List<Map<String, dynamic>> _parseStations(List<dynamic> data) {
    return data
        .where((s) {
          if (s['latitude'] == null || s['longitude'] == null) return false;
          final lat = double.tryParse(s['latitude'].toString());
          final lng = double.tryParse(s['longitude'].toString());
          if (lat == null || lng == null) return false;
          return lat >= -2 && lat <= 5 && lng >= 29 && lng <= 35;
        })
        .map((s) => {
              'id': s['id'],
              'name': s['name'] ?? 'Unknown Station',
              'lat': double.parse(s['latitude'].toString()),
              'lng': double.parse(s['longitude'].toString()),
              'location': s['location'] ?? '',
              'status': s['status'] ?? 'active',
            })
        .toList();
  }

  LatLng _computeCenter() {
    final all = [
      if (_showRiders) ..._riders,
      if (_showStages) ..._stages,
      if (_showStations) ..._stations,
    ];
    if (all.isEmpty) return _defaultCenter;

    // Filter to Uganda-region coordinates only (lat: -2 to 5, lng: 29 to 35)
    final ugandaPoints = all.where((e) {
      final lat = e['lat'] as double;
      final lng = e['lng'] as double;
      return lat >= -2 && lat <= 5 && lng >= 29 && lng <= 35;
    }).toList();

    final points = ugandaPoints.isNotEmpty ? ugandaPoints : all;
    final lat = points.map((e) => e['lat'] as double).reduce((a, b) => a + b) / points.length;
    final lng = points.map((e) => e['lng'] as double).reduce((a, b) => a + b) / points.length;
    return LatLng(lat, lng);
  }

  @override
  Widget build(BuildContext context) {
    final totalVisible = (_showRiders ? _riders.length : 0) +
        (_showStages ? _stages.length : 0) +
        (_showStations ? _stations.length : 0);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Live Map',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        actions: [
          // Refresh button
          IconButton(
            icon: const Icon(LucideIcons.refreshCw, color: Colors.black87, size: 20),
            onPressed: () => _fetchAll(),
            tooltip: 'Refresh',
          ),
          // Re-center button
          IconButton(
            icon: const Icon(LucideIcons.locate, color: Colors.black87, size: 20),
            onPressed: () {
              final center = _computeCenter();
              _mapController.move(center, 12.0);
            },
            tooltip: 'Center map',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.black87))
          : totalVisible == 0
              ? _buildEmptyState()
              : Stack(
                  children: [
                    // ── Map ──────────────────────────────────────────────
                    FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: _computeCenter(),
                        initialZoom: 13.0,
                        onTap: (_, __) => setState(() {
                          _selectedMarker = null;
                          _selectedType = null;
                        }),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://cartodb-basemaps-{s}.global.ssl.fastly.net/light_all/{z}/{x}/{y}.png',
                          subdomains: const ['a', 'b', 'c', 'd'],
                          userAgentPackageName: 'com.example.jaza_fuel',
                        ),

                        // Stage markers
                        if (_showStages)
                          MarkerLayer(
                            markers: _stages.map((s) => _stageMarker(s)).toList(),
                          ),

                        // Fuel station markers
                        if (_showStations)
                          MarkerLayer(
                            markers: _stations.map((s) => _stationMarker(s)).toList(),
                          ),

                        // Rider markers (on top)
                        if (_showRiders)
                          MarkerLayer(
                            markers: _riders.map((r) => _riderMarker(r)).toList(),
                          ),
                      ],
                    ),

                // ── Layer toggle panel ────────────────────────────────
                Positioned(
                  top: 12,
                  left: 12,
                  child: _buildLayerPanel(),
                ),

                // ── Stats chip ────────────────────────────────────────
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      '$totalVisible pins',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),

                // ── Selected marker info card ─────────────────────────
                if (_selectedMarker != null)
                  Positioned(
                    bottom: 16,
                    left: 16,
                    right: 16,
                    child: _buildInfoCard(),
                  ),

                // ── Error banner ──────────────────────────────────────
                if (_error != null)
                  Positioned(
                    top: 70,
                    left: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(children: [
                        Icon(LucideIcons.alertCircle,
                            color: Colors.red.shade700, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Some data failed to load',
                            style: TextStyle(
                                color: Colors.red.shade700, fontSize: 12),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => setState(() => _error = null),
                          child: Icon(LucideIcons.x,
                              color: Colors.red.shade700, size: 16),
                        ),
                      ]),
                    ),
                  ),
              ],
            ),
      bottomNavigationBar: const AdminBottomNav(active: 'map'),
    );
  }

  // ── Layer toggle panel ──────────────────────────────────────────────────
  Widget _buildLayerPanel() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'LAYERS',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: Colors.black54,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          _layerToggle(
            icon: LucideIcons.bike,
            label: 'Riders',
            count: _riders.length,
            color: const Color(0xFF2196F3),
            value: _showRiders,
            onChanged: (v) => setState(() => _showRiders = v),
          ),
          const SizedBox(height: 6),
          _layerToggle(
            icon: LucideIcons.mapPin,
            label: 'Stages',
            count: _stages.length,
            color: const Color(0xFF4CAF50),
            value: _showStages,
            onChanged: (v) => setState(() => _showStages = v),
          ),
          const SizedBox(height: 6),
          _layerToggle(
            icon: LucideIcons.fuel,
            label: 'Stations',
            count: _stations.length,
            color: const Color(0xFFFF9800),
            value: _showStations,
            onChanged: (v) => setState(() => _showStations = v),
          ),
        ],
      ),
    );
  }

  Widget _layerToggle({
    required IconData icon,
    required String label,
    required int count,
    required Color color,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: value ? color.withOpacity(0.15) : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon,
                size: 14, color: value ? color : Colors.grey.shade400),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: value ? Colors.black87 : Colors.grey.shade400,
                ),
              ),
              Text(
                '$count found',
                style: TextStyle(
                  fontSize: 10,
                  color: value ? Colors.grey.shade500 : Colors.grey.shade300,
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeColor: color,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }

  // ── Info card ───────────────────────────────────────────────────────────
  Widget _buildInfoCard() {
    final m = _selectedMarker!;
    final type = _selectedType!;

    Color color;
    IconData icon;
    String title;
    List<Widget> details;

    switch (type) {
      case 'rider':
        color = const Color(0xFF2196F3);
        icon = LucideIcons.bike;
        title = m['name'] ?? 'Rider';
        details = [
          if (m['stage_name'] != null)
            _infoRow(LucideIcons.mapPin, 'Stage: ${m['stage_name']}'),
          if ((m['phone'] as String).isNotEmpty)
            _infoRow(LucideIcons.phone, m['phone']),
          _infoRow(LucideIcons.activity, 'Status: ${m['status']}'),
          if (m['hasLocation'] == true) ...[
            _infoRow(LucideIcons.mapPin,
                '${(m['lat'] as double).toStringAsFixed(5)}, ${(m['lng'] as double).toStringAsFixed(5)}'),
            _infoRow(LucideIcons.clock, _formatLastSeen(m['last_seen'])),
          ] else
            _infoRow(LucideIcons.helpCircle, 'No location data — waiting for rider to open app'),
        ];
        break;
      case 'stage':
        color = const Color(0xFF4CAF50);
        icon = LucideIcons.mapPin;
        title = m['name'] ?? 'Stage';
        details = [
          if ((m['location'] as String).isNotEmpty)
            _infoRow(LucideIcons.map, m['location']),
          _infoRow(LucideIcons.activity, 'Status: ${m['status']}'),
        ];
        break;
      default: // station
        color = const Color(0xFFFF9800);
        icon = LucideIcons.fuel;
        title = m['name'] ?? 'Station';
        details = [
          if ((m['location'] as String).isNotEmpty)
            _infoRow(LucideIcons.map, m['location']),
          _infoRow(LucideIcons.activity, 'Status: ${m['status']}'),
        ];
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                ...details,
              ],
            ),
          ),
          GestureDetector(
            onTap: () => setState(() {
              _selectedMarker = null;
              _selectedType = null;
            }),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: const Icon(LucideIcons.x, size: 14, color: Colors.black54),
            ),
          ),
        ],
      ),
    );
  }

  /// Returns a human-readable "last seen" string from an ISO-8601 timestamp.
  String _formatLastSeen(dynamic raw) {
    if (raw == null) return 'Last seen: unknown';
    try {
      final dt = DateTime.parse(raw.toString()).toLocal();
      final diff = DateTime.now().difference(dt);
      if (diff.inSeconds < 60) return 'Last seen: ${diff.inSeconds}s ago';
      if (diff.inMinutes < 60) return 'Last seen: ${diff.inMinutes}m ago';
      if (diff.inHours < 24) return 'Last seen: ${diff.inHours}h ago';
      return 'Last seen: ${diff.inDays}d ago';
    } catch (_) {
      return 'Last seen: unknown';
    }
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          Icon(icon, size: 11, color: Colors.grey.shade500),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // ── Markers ─────────────────────────────────────────────────────────────
  Marker _buildMarker({
    required Map<String, dynamic> data,
    required Color color,
    required IconData icon,
    required String label,
    required String? subtitle,
    required String type,
  }) {
    final isSelected = _selectedMarker == data;
    final circleSize = isSelected ? 42.0 : 34.0;
    return Marker(
      point: LatLng(data['lat'], data['lng']),
      width: 140,
      height: circleSize + (subtitle != null ? 34 : 22),
      child: GestureDetector(
        onTap: () => setState(() {
          _selectedMarker = data;
          _selectedType = type;
          _mapController.move(LatLng(data['lat'], data['lng']), 14.0);
        }),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: circleSize,
              height: circleSize,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? Colors.white : Colors.white.withOpacity(0.8),
                  width: isSelected ? 3 : 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.4),
                    blurRadius: isSelected ? 12 : 6,
                    spreadRadius: isSelected ? 2 : 0,
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 16),
            ),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black87.withOpacity(0.75),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 8),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Marker _riderMarker(Map<String, dynamic> rider) {
    final hasLocation = rider['hasLocation'] == true;
    final stageName = rider['stage_name'] as String?;
    final phone = rider['phone'] ?? '';
    // Subtitle priority: stage name > phone > location status
    final subtitle = stageName != null && stageName.isNotEmpty
        ? stageName
        : (phone.isNotEmpty ? phone : (hasLocation ? 'Active' : 'No location'));
    return _buildMarker(
      data: rider,
      color: hasLocation ? const Color(0xFF2196F3) : Colors.grey,
      icon: hasLocation ? LucideIcons.bike : LucideIcons.helpCircle,
      label: rider['name'] ?? 'Rider',
      subtitle: subtitle,
      type: 'rider',
    );
  }

  Marker _stageMarker(Map<String, dynamic> stage) {
    final loc = stage['location'] ?? '';
    return _buildMarker(
      data: stage,
      color: const Color(0xFF4CAF50),
      icon: LucideIcons.mapPin,
      label: stage['name'] ?? 'Stage',
      subtitle: loc.isNotEmpty ? loc : null,
      type: 'stage',
    );
  }

  Marker _stationMarker(Map<String, dynamic> station) {
    final loc = station['location'] ?? '';
    return _buildMarker(
      data: station,
      color: const Color(0xFFFF9800),
      icon: LucideIcons.fuel,
      label: station['name'] ?? 'Station',
      subtitle: loc.isNotEmpty ? loc : null,
      type: 'station',
    );
  }
}
