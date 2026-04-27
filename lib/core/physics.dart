import '../models/aircraft.dart';
import '../models/position.dart';
import '../utils/geo_utils.dart';

class Physics {
  Physics._();

  static const double tickIntervalS    = 0.1;
  static const double maxTurnRateDegS  = 3.0;
  static const double speedAccelKnotsS = 15.0;
  static const double vertAccelFpmS    = 300.0;

  static Aircraft tick(
    Aircraft aircraft, {
    double throttleInput = 0.0,
    double headingInput  = 0.0,
    double altitudeInput = 0.0,
    double simSpeed      = 1.0,
  }) {
    if (!aircraft.isFlying) return aircraft;

    final double dt = tickIntervalS * simSpeed;

    final double newSpeed = (aircraft.speedKnots +
            throttleInput * speedAccelKnotsS * dt)
        .clamp(Aircraft.minCruiseSpeedKnots, Aircraft.maxSpeedKnots);

    final double newHeading = GeoUtils.normaliseHeading(
      aircraft.headingDeg + headingInput * maxTurnRateDegS * dt,
    );

    final double newVS =
        (aircraft.verticalSpeedFpm + altitudeInput * vertAccelFpmS * dt)
            .clamp(-Aircraft.maxVerticalSpeedFpm, Aircraft.maxVerticalSpeedFpm);

    final double newAlt = (aircraft.altitudeFt + newVS * dt / 60.0)
        .clamp(Aircraft.minAltitudeFt, Aircraft.maxAltitudeFt);

    final double clampedVS =
        (newAlt == Aircraft.minAltitudeFt || newAlt == Aircraft.maxAltitudeFt)
            ? 0.0
            : newVS;

    final AircraftPosition newPos = GeoUtils.destinationPoint(
      from: aircraft.position,
      bearingDeg: newHeading,
      distanceM: GeoUtils.knotsToMs(newSpeed) * dt,
    );

    return aircraft.copyWith(
      position: newPos.copyWith(altitudeFt: newAlt),
      speedKnots: newSpeed,
      headingDeg: newHeading,
      altitudeFt: newAlt,
      verticalSpeedFpm: clampedVS,
    );
  }
}
