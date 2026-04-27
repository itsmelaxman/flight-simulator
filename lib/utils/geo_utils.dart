import 'dart:math' as math;
import '../models/position.dart';

class GeoUtils {
  GeoUtils._();

  static const double _earthRadiusM = 6371000.0;

  static double _toRad(double deg) => deg * math.pi / 180.0;
  static double _toDeg(double rad) => rad * 180.0 / math.pi;

  static double knotsToMs(double knots) => knots * 0.514444;

  static AircraftPosition destinationPoint({
    required AircraftPosition from,
    required double bearingDeg,
    required double distanceM,
  }) {
    final double d    = distanceM / _earthRadiusM;
    final double b    = _toRad(bearingDeg);
    final double lat1 = _toRad(from.latitude);
    final double lng1 = _toRad(from.longitude);

    final double lat2 = math.asin(
      math.sin(lat1) * math.cos(d) +
          math.cos(lat1) * math.sin(d) * math.cos(b),
    );
    final double lng2 = lng1 +
        math.atan2(
          math.sin(b) * math.sin(d) * math.cos(lat1),
          math.cos(d) - math.sin(lat1) * math.sin(lat2),
        );

    return AircraftPosition(
      latitude: _toDeg(lat2),
      longitude: _toDeg(lng2),
      altitudeFt: from.altitudeFt,
    );
  }

  static double distanceM(AircraftPosition a, AircraftPosition b) {
    final double dLat = _toRad(b.latitude - a.latitude);
    final double dLng = _toRad(b.longitude - a.longitude);
    final double h =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRad(a.latitude)) *
            math.cos(_toRad(b.latitude)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return 2 * _earthRadiusM * math.asin(math.sqrt(h));
  }

  static double bearingDeg(AircraftPosition a, AircraftPosition b) {
    final double lat1 = _toRad(a.latitude);
    final double lat2 = _toRad(b.latitude);
    final double dLng = _toRad(b.longitude - a.longitude);
    final double y    = math.sin(dLng) * math.cos(lat2);
    final double x    = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
    return (_toDeg(math.atan2(y, x)) + 360) % 360;
  }

  static double normaliseHeading(double deg) => ((deg % 360) + 360) % 360;
}
