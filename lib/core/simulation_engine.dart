import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import '../models/aircraft.dart';
import '../models/position.dart';
import '../models/waypoint.dart';
import '../utils/geo_utils.dart';
import 'physics.dart';

class SimulationEngine extends ChangeNotifier {
  static const AircraftPosition _defaultPosition = AircraftPosition(
    latitude: 27.6966,
    longitude: 85.3591,
  );

  Aircraft _aircraft = const Aircraft(position: _defaultPosition);

  Aircraft get aircraft => _aircraft;

  final List<AircraftPosition> _trail = [];
  List<AircraftPosition> get trail => List.unmodifiable(_trail);
  static const int _maxTrailLength = 600;

  // ── Waypoints ──────────────────────────────────────────────────────────────

  final List<Waypoint> _waypoints = [];
  List<Waypoint> get waypoints => List.unmodifiable(_waypoints);

  static const double _waypointRadiusM      = 1500.0;
  static const double _autopilotCruiseKnots = 250.0;
  static const double _apTurnRateDegS       = 15.0;

  int _activeWaypointIndex = 0;
  int get activeWaypointIndex => _activeWaypointIndex;

  bool _autopilot = false;
  bool get autopilot => _autopilot;

  int _waypointCounter = 1;

  void toggleAutopilot() {
    _autopilot = !_autopilot;
    notifyListeners();
  }

  void addWaypoint(AircraftPosition pos) {
    final label = 'WP${_waypointCounter.toString().padLeft(2, '0')}';
    _waypoints.add(Waypoint(id: label, label: label, position: pos));
    _waypointCounter++;
    notifyListeners();
  }

  void clearWaypoints() {
    _waypoints.clear();
    _activeWaypointIndex = 0;
    _waypointCounter = 1;
    notifyListeners();
  }

  void removeWaypoint(String id) {
    _waypoints.removeWhere((w) => w.id == id);
    _activeWaypointIndex =
        math.min(_activeWaypointIndex, math.max(0, _waypoints.length - 1));
    notifyListeners();
  }

  // ── Inputs ─────────────────────────────────────────────────────────────────

  double _throttleInput = 0.0;
  double _headingInput  = 0.0;
  double _altitudeInput = 0.0;

  double _simSpeed = 1.0;
  double get simSpeed => _simSpeed;

  void setThrottleInput(double v) => _throttleInput = v.clamp(-1.0, 1.0);
  void setHeadingInput(double v)  => _headingInput  = v.clamp(-1.0, 1.0);
  void setAltitudeInput(double v) => _altitudeInput = v.clamp(-1.0, 1.0);

  void setSimSpeed(double v) {
    _simSpeed = v.clamp(0.5, 8.0);
    notifyListeners();
  }

  // ── Timer ──────────────────────────────────────────────────────────────────

  Timer? _timer;
  bool get isRunning => _timer?.isActive ?? false;

  void start() {
    if (isRunning) return;
    _aircraft = _aircraft.copyWith(isFlying: true);
    _timer = Timer.periodic(
      Duration(milliseconds: (Physics.tickIntervalS * 1000).round()),
      _onTick,
    );
    notifyListeners();
  }

  void pause() {
    _timer?.cancel();
    _timer = null;
    notifyListeners();
  }

  void reset({AircraftPosition? startPosition}) {
    _timer?.cancel();
    _timer = null;
    _trail.clear();
    _activeWaypointIndex = 0;
    for (int i = 0; i < _waypoints.length; i++) {
      _waypoints[i] = _waypoints[i].copyWith(reached: false);
    }
    _aircraft = Aircraft(
      position: startPosition ?? _defaultPosition,
    );
    notifyListeners();
  }

  void setStartPosition(AircraftPosition pos) {
    if (isRunning) return;
    _aircraft = _aircraft.copyWith(position: pos);
    notifyListeners();
  }

  // ── Autopilot ──────────────────────────────────────────────────────────────

  void _applyAutopilot() {
    if (!_autopilot || _waypoints.isEmpty) return;

    while (_activeWaypointIndex < _waypoints.length &&
        _waypoints[_activeWaypointIndex].reached) {
      _activeWaypointIndex++;
    }

    if (_activeWaypointIndex >= _waypoints.length) {
      _autopilot = false;
      pause();
      return;
    }

    final target = _waypoints[_activeWaypointIndex].position;
    final dist   = GeoUtils.distanceM(_aircraft.position, target);

    if (dist < _waypointRadiusM) {
      _waypoints[_activeWaypointIndex] =
          _waypoints[_activeWaypointIndex].copyWith(reached: true);
      _activeWaypointIndex++;
      return;
    }

    final double bearing = GeoUtils.bearingDeg(_aircraft.position, target);
    final double current = _aircraft.headingDeg;
    final double diff    = ((bearing - current + 540) % 360) - 180;
    final double maxTurn = _apTurnRateDegS * Physics.tickIntervalS * _simSpeed;

    _aircraft = _aircraft.copyWith(
      headingDeg: GeoUtils.normaliseHeading(
        current + diff.clamp(-maxTurn, maxTurn),
      ),
    );
    _headingInput = 0.0;

    _throttleInput =
        ((_autopilotCruiseKnots - _aircraft.speedKnots) / 50.0).clamp(-1.0, 1.0);
    _altitudeInput = 0.0;
  }

  // ── Tick ───────────────────────────────────────────────────────────────────

  void _onTick(Timer _) {
    if (_autopilot) _applyAutopilot();

    _aircraft = Physics.tick(
      _aircraft,
      throttleInput: _throttleInput,
      headingInput: _headingInput,
      altitudeInput: _altitudeInput,
      simSpeed: _simSpeed,
    );

    _trail.add(_aircraft.position);
    if (_trail.length > _maxTrailLength) _trail.removeAt(0);

    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
