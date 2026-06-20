class LocationItem {
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final String hours;

  LocationItem({
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.hours,
  });

  // Calculate distance from user (simplified - using approximate formula)
  double distanceFrom(double userLat, double userLng) {
    const double earthRadius = 6371; // km
    final dLat = _toRadians(latitude - userLat);
    final dLng = _toRadians(longitude - userLng);
    final a =
        (dLat / 2) * (dLat / 2) +
        _toRadians(userLat) * _toRadians(latitude) * (dLng / 2) * (dLng / 2);
    final c = 2 * (a < 0 ? -((-a).abs().clamp(0, 1)) : a.abs().clamp(0, 1));
    return earthRadius * c;
  }

  double _toRadians(double degrees) {
    return degrees * 3.14159265359 / 180;
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'hours': hours,
    };
  }

  factory LocationItem.fromDb(Map<String, dynamic> json) {
    return LocationItem(
      name: json['name'],
      address: json['address'],
      latitude: json['latitude'],
      longitude: json['longitude'],
      hours: json['hours'],
    );
  }
}
