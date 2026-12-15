import 'dart:math' as math;

/// A point on the map (degrees). Only public places and area centres use
/// it: never a person's home or live location (SPEC 19).
class MapPoint {
  const MapPoint(this.lat, this.lng);

  final double lat;
  final double lng;

  /// Great-circle distance in km (haversine).
  double distanceKmTo(MapPoint other) {
    const double earthRadiusKm = 6371;
    double rad(double deg) => deg * math.pi / 180;
    final double dLat = rad(other.lat - lat);
    final double dLng = rad(other.lng - lng);
    final double a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat)) *
            math.cos(rad(other.lat)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * earthRadiusKm * math.asin(math.min(1, math.sqrt(a)));
  }

  @override
  bool operator ==(Object other) =>
      other is MapPoint && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);
}

/// Approximate centres of Qatar's municipalities (public, approximate).
/// Used only to estimate "about N km" and to sort by "nearest".
abstract final class AreaCentres {
  static const Map<String, MapPoint> byId = <String, MapPoint>{
    'doha': MapPoint(25.2854, 51.5310),
    'al_rayyan': MapPoint(25.2919, 51.4244),
    'al_wakrah': MapPoint(25.1659, 51.5976),
    'al_khor': MapPoint(25.6839, 51.5058),
    'al_shamal': MapPoint(26.1290, 51.2000),
    'umm_salal': MapPoint(25.4152, 51.4065),
    'al_daayen': MapPoint(25.4190, 51.4900),
    'al_shahaniya': MapPoint(25.3900, 51.2000),
  };

  /// Whole km from the centre of [areaId] to [point], at least 1.
  /// Null when either is unknown.
  static int? roundedKm(String? areaId, MapPoint? point) {
    final MapPoint? centre = byId[areaId];
    if (centre == null || point == null) return null;
    return math.max(1, centre.distanceKmTo(point).round());
  }
}
