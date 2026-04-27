import 'package:geolocator/geolocator.dart';
import '../models/position.dart';

class LocationService {
  LocationService._();

  static Future<AircraftPosition?> getCurrentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) return null;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }
    if (permission == LocationPermission.deniedForever) return null;

    final Position pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.best),
    );

    return AircraftPosition(
      latitude: pos.latitude,
      longitude: pos.longitude,
      altitudeFt: pos.altitude * 3.28084,
    );
  }
}
