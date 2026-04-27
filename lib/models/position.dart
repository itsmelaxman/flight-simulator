class AircraftPosition {
  final double latitude;
  final double longitude;
  final double altitudeFt;

  const AircraftPosition({
    required this.latitude,
    required this.longitude,
    this.altitudeFt = 0.0,
  });

  AircraftPosition copyWith({
    double? latitude,
    double? longitude,
    double? altitudeFt,
  }) {
    return AircraftPosition(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      altitudeFt: altitudeFt ?? this.altitudeFt,
    );
  }

  @override
  String toString() =>
      'AircraftPosition(${latitude.toStringAsFixed(5)}, '
      '${longitude.toStringAsFixed(5)}, '
      '${altitudeFt.toStringAsFixed(0)} ft)';
}
