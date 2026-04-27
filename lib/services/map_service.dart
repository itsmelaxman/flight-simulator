import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/position.dart';

class MapService extends ChangeNotifier {
  final MapController mapController = MapController();

  static LatLng toLatLng(AircraftPosition pos) =>
      LatLng(pos.latitude, pos.longitude);

  static List<LatLng> trailToLatLng(List<AircraftPosition> trail) =>
      trail.map(toLatLng).toList();

  void followAircraft(AircraftPosition pos, {double zoom = 13.0}) {
    mapController.move(toLatLng(pos), zoom);
  }

  @override
  void dispose() {
    mapController.dispose();
    super.dispose();
  }
}
