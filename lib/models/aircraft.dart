import 'position.dart';

class Aircraft {
  final AircraftPosition position;
  final double speedKnots;
  final double headingDeg;
  final double altitudeFt;
  final double verticalSpeedFpm;
  final bool isFlying;

  static const double maxSpeedKnots       = 550.0;
  static const double minCruiseSpeedKnots = 0.0;
  static const double maxAltitudeFt       = 45000.0;
  static const double minAltitudeFt       = 0.0;
  static const double maxVerticalSpeedFpm = 3000.0;

  const Aircraft({
    required this.position,
    this.speedKnots = 0.0,
    this.headingDeg = 0.0,
    this.altitudeFt = 0.0,
    this.verticalSpeedFpm = 0.0,
    this.isFlying = false,
  });

  Aircraft copyWith({
    AircraftPosition? position,
    double? speedKnots,
    double? headingDeg,
    double? altitudeFt,
    double? verticalSpeedFpm,
    bool? isFlying,
  }) {
    return Aircraft(
      position: position ?? this.position,
      speedKnots: speedKnots ?? this.speedKnots,
      headingDeg: headingDeg ?? this.headingDeg,
      altitudeFt: altitudeFt ?? this.altitudeFt,
      verticalSpeedFpm: verticalSpeedFpm ?? this.verticalSpeedFpm,
      isFlying: isFlying ?? this.isFlying,
    );
  }
}
