import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/simulation_engine.dart';
import '../models/position.dart';
import '../services/location_service.dart';
import '../services/map_service.dart';
import 'controls_widget.dart';

// ── Mapbox tile styles ────────────────────────────────────────────────────────

enum _MapStyle {
  navigationNight('Navigation Night', Icons.nightlight_round),
  streets('Streets', Icons.map_outlined),
  satellite('Satellite', Icons.satellite_alt),
  light('Light', Icons.wb_sunny_outlined);

  const _MapStyle(this.label, this.icon);
  final String label;
  final IconData icon;
}

String _tileUrl(_MapStyle style, String token) {
  const base = 'https://api.mapbox.com/styles/v1/mapbox';
  final slug = switch (style) {
    _MapStyle.navigationNight => 'navigation-night-v1',
    _MapStyle.streets         => 'streets-v12',
    _MapStyle.satellite       => 'satellite-streets-v12',
    _MapStyle.light           => 'light-v11',
  };
  return '$base/$slug/tiles/256/{z}/{x}/{y}@2x?access_token=$token';
}

// ── MapScreen ─────────────────────────────────────────────────────────────────

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  late final SimulationEngine _engine;
  late final MapService _mapService;
  late final String _mapboxToken;

  _MapStyle _currentStyle  = _MapStyle.navigationNight;
  bool _followAircraft     = true;
  bool _showWaypointList   = false;
  bool _clearView          = false;

  @override
  void initState() {
    super.initState();
    _mapboxToken = dotenv.env['MAPBOX_API_KEY'] ?? '';
    _engine      = SimulationEngine();
    _mapService  = MapService();
    _engine.addListener(_onEngineUpdate);
  }

  @override
  void dispose() {
    _engine.removeListener(_onEngineUpdate);
    _engine.dispose();
    _mapService.dispose();
    super.dispose();
  }

  void _onEngineUpdate() {
    if (!mounted) return;
    if (_followAircraft) {
      final double speed = _engine.aircraft.speedKnots;
      final double zoom  = (15.0 - speed / 55.0).clamp(8.0, 15.0);
      _mapService.followAircraft(_engine.aircraft.position, zoom: zoom);
    }
    setState(() {});
  }

  void _handleStart() => _engine.start();
  void _handlePause() => _engine.pause();

  void _handleReset() {
    _engine.reset();
    setState(() {});
  }

  Future<void> _handleGps() async {
    final pos = await LocationService.getCurrentPosition();
    if (pos == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not get GPS position.')),
        );
      }
      return;
    }
    _engine.setStartPosition(pos);
    _mapService.followAircraft(pos, zoom: 14);
    setState(() {});
  }

  void _handleLongPress(TapPosition _, LatLng latlng) {
    _engine.addWaypoint(
      AircraftPosition(latitude: latlng.latitude, longitude: latlng.longitude),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Waypoint added: ${latlng.latitude.toStringAsFixed(4)}, '
          '${latlng.longitude.toStringAsFixed(4)}',
        ),
        duration: const Duration(seconds: 1),
        backgroundColor: Colors.black87,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final aircraft  = _engine.aircraft;
    final trail     = _engine.trail;
    final waypoints = _engine.waypoints;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── Map ──────────────────────────────────────────────────────────
          FlutterMap(
            mapController: _mapService.mapController,
            options: MapOptions(
              initialCenter: const LatLng(27.6966, 85.3591),
              initialZoom: 11.0,
              onLongPress: _handleLongPress,
              onPositionChanged: (_, hasGesture) {
                if (hasGesture) setState(() => _followAircraft = false);
              },
            ),
            children: [
              TileLayer(
                urlTemplate: _tileUrl(_currentStyle, _mapboxToken),
                userAgentPackageName: 'com.example.flight',
                maxNativeZoom: 22,
                tileProvider: NetworkTileProvider(),
              ),

              // Planned route
              if (waypoints.length > 1)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: waypoints
                          .map((w) => MapService.toLatLng(w.position))
                          .toList(),
                      strokeWidth: 1.5,
                      color: Colors.amber.withAlpha(140),
                      pattern: StrokePattern.dotted(),
                    ),
                  ],
                ),

              // Flight trail
              if (trail.length > 1)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: MapService.trailToLatLng(trail),
                      strokeWidth: 2.5,
                      color: Colors.cyanAccent.withAlpha(200),
                    ),
                  ],
                ),

              // Waypoint pins
              if (waypoints.isNotEmpty)
                MarkerLayer(
                  markers: waypoints.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final w   = entry.value;
                    return Marker(
                      point: MapService.toLatLng(w.position),
                      width: 36,
                      height: 36,
                      child: GestureDetector(
                        onTap: () => _engine.removeWaypoint(w.id),
                        child: _WaypointPin(
                          label: w.label,
                          reached: w.reached,
                          active: idx == _engine.activeWaypointIndex &&
                              !w.reached,
                        ),
                      ),
                    );
                  }).toList(),
                ),

              // TIA airport label
              MarkerLayer(
                markers: [
                  Marker(
                    point: const LatLng(27.6966, 85.3591),
                    width: 130,
                    height: 28,
                    child: const _AirportLabel(name: 'TIA · Kathmandu'),
                  ),
                ],
              ),

              // Aircraft marker
              MarkerLayer(
                markers: [
                  Marker(
                    point: MapService.toLatLng(aircraft.position),
                    width: 56,
                    height: 56,
                    child: Transform.rotate(
                      angle: aircraft.headingDeg * math.pi / 180.0,
                      child: Image.asset(
                        'assets/images/marker.png',
                        width: 56,
                        height: 56,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // ── HUD ──────────────────────────────────────────────────────────
          if (!_clearView) _HudOverlay(engine: _engine),

          // ── Top-right toolbar ─────────────────────────────────────────────
          if (!_clearView)
            Positioned(
              top: 12,
              right: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _TopButton(
                    icon: _currentStyle.icon,
                    tooltip: 'Map style',
                    onTap: _showStylePicker,
                  ),
                  const SizedBox(height: 8),
                  _TopButton(
                    icon: Icons.route,
                    tooltip: 'Waypoints',
                    badge: waypoints.isNotEmpty ? '${waypoints.length}' : null,
                    active: _showWaypointList,
                    onTap: () =>
                        setState(() => _showWaypointList = !_showWaypointList),
                  ),
                  if (!_followAircraft) ...[
                    const SizedBox(height: 8),
                    _TopButton(
                      icon: Icons.center_focus_strong,
                      tooltip: 'Re-centre',
                      onTap: () {
                        setState(() => _followAircraft = true);
                        _mapService.followAircraft(aircraft.position);
                      },
                    ),
                  ],
                ],
              ),
            ),

          // ── Waypoint panel ────────────────────────────────────────────────
          if (!_clearView && _showWaypointList)
            _WaypointPanel(engine: _engine),

          // ── Hint banner ───────────────────────────────────────────────────
          if (!_clearView && waypoints.isEmpty && !_engine.isRunning)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _InfoBanner(text: '✦  Long-press the map to add waypoints'),
            ),

          // ── Controls ──────────────────────────────────────────────────────
          if (!_clearView)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: ControlsWidget(
                engine: _engine,
                onStart: _handleStart,
                onPause: _handlePause,
                onReset: _handleReset,
                onGps: _handleGps,
              ),
            ),

          // ── Clear-view toggle (always visible) ────────────────────────────
          Positioned(
            bottom: _clearView ? 20 : null,
            top: _clearView ? null : 12,
            left: 12,
            child: GestureDetector(
              onTap: () => setState(() => _clearView = !_clearView),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _clearView
                      ? Colors.cyanAccent.withAlpha(200)
                      : Colors.black.withAlpha(180),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _clearView ? Colors.cyanAccent : Colors.white24,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _clearView ? Icons.view_quilt : Icons.visibility_off,
                      size: 14,
                      color: _clearView ? Colors.black : Colors.white70,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _clearView ? 'Show UI' : 'Clear View',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _clearView ? Colors.black : Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showStylePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A2E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Map Style',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: _MapStyle.values.map((style) {
                final selected = style == _currentStyle;
                return GestureDetector(
                  onTap: () {
                    setState(() => _currentStyle = style);
                    Navigator.pop(context);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.cyanAccent.withAlpha(30)
                          : Colors.white10,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected ? Colors.cyanAccent : Colors.white24,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          style.icon,
                          color:
                              selected ? Colors.cyanAccent : Colors.white54,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          style.label,
                          style: TextStyle(
                            color: selected
                                ? Colors.cyanAccent
                                : Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

// ── _TopButton ────────────────────────────────────────────────────────────────

class _TopButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final String? badge;
  final bool active;

  const _TopButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.badge,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: active
                ? Colors.cyanAccent.withAlpha(40)
                : Colors.black.withAlpha(180),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active ? Colors.cyanAccent : Colors.white24,
              width: active ? 1.5 : 1,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                icon,
                color: active ? Colors.cyanAccent : Colors.white70,
                size: 20,
              ),
              if (badge != null)
                Positioned(
                  top: 4,
                  right: 4,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.amberAccent,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      badge!,
                      style: const TextStyle(
                        fontSize: 8,
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── _WaypointPin ──────────────────────────────────────────────────────────────

class _WaypointPin extends StatelessWidget {
  final String label;
  final bool reached;
  final bool active;

  const _WaypointPin({
    required this.label,
    required this.reached,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    final Color col = reached
        ? Colors.white24
        : active
            ? Colors.amberAccent
            : Colors.amber;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.black.withAlpha(200),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: col, width: 1),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: col,
              fontSize: 9,
              fontWeight: FontWeight.bold,
              fontFamily: 'monospace',
            ),
          ),
        ),
        CustomPaint(size: const Size(8, 6), painter: _PinArrow(col)),
      ],
    );
  }
}

class _PinArrow extends CustomPainter {
  final Color color;
  const _PinArrow(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      ui.Path()
        ..moveTo(0, 0)
        ..lineTo(size.width / 2, size.height)
        ..lineTo(size.width, 0)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_PinArrow old) => old.color != color;
}

// ── _WaypointPanel ────────────────────────────────────────────────────────────

class _WaypointPanel extends StatelessWidget {
  final SimulationEngine engine;
  const _WaypointPanel({required this.engine});

  @override
  Widget build(BuildContext context) {
    final waypoints = engine.waypoints;
    return Positioned(
      top: 12,
      right: 60,
      child: Container(
        width: 210,
        constraints: const BoxConstraints(maxHeight: 300),
        decoration: BoxDecoration(
          color: const Color(0xE6101020),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.route,
                      color: Colors.amberAccent, size: 16),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Route',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: engine.clearWaypoints,
                    child: const Text(
                      'Clear',
                      style: TextStyle(
                          color: Colors.redAccent, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Colors.white12),
            if (waypoints.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Long-press map to add',
                  style: TextStyle(color: Colors.white38, fontSize: 11),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: waypoints.length,
                  itemBuilder: (_, i) {
                    final w        = waypoints[i];
                    final isActive =
                        i == engine.activeWaypointIndex && !w.reached;
                    return ListTile(
                      dense: true,
                      leading: Icon(
                        w.reached
                            ? Icons.check_circle_outline
                            : isActive
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                        color: w.reached
                            ? Colors.white24
                            : isActive
                                ? Colors.amberAccent
                                : Colors.amber,
                        size: 16,
                      ),
                      title: Text(
                        w.label,
                        style: TextStyle(
                          color: w.reached
                              ? Colors.white38
                              : Colors.white,
                          fontSize: 12,
                          fontFamily: 'monospace',
                          decoration: w.reached
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      subtitle: Text(
                        '${w.position.latitude.toStringAsFixed(3)}, '
                        '${w.position.longitude.toStringAsFixed(3)}',
                        style: const TextStyle(
                          color: Colors.white38,
                          fontSize: 10,
                        ),
                      ),
                      trailing: GestureDetector(
                        onTap: () => engine.removeWaypoint(w.id),
                        child: const Icon(Icons.close,
                            color: Colors.white30, size: 14),
                      ),
                    );
                  },
                ),
              ),
            const Divider(height: 1, color: Colors.white12),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.auto_fix_high,
                      color: Colors.greenAccent, size: 15),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Autopilot',
                      style: TextStyle(
                          color: Colors.white70, fontSize: 12),
                    ),
                  ),
                  Switch.adaptive(
                    value: engine.autopilot,
                    onChanged: (_) => engine.toggleAutopilot(),
                    activeThumbColor: Colors.greenAccent,
                    activeTrackColor: Colors.greenAccent.withAlpha(80),
                    inactiveThumbColor: Colors.white30,
                    inactiveTrackColor: Colors.white12,
                    materialTapTargetSize:
                        MaterialTapTargetSize.shrinkWrap,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── _InfoBanner ───────────────────────────────────────────────────────────────

class _InfoBanner extends StatelessWidget {
  final String text;
  const _InfoBanner({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black54,
      padding: const EdgeInsets.symmetric(vertical: 6),
      alignment: Alignment.center,
      child: Text(
        text,
        style: const TextStyle(color: Colors.white54, fontSize: 12),
      ),
    );
  }
}

// ── _AirportLabel ─────────────────────────────────────────────────────────────

class _AirportLabel extends StatelessWidget {
  final String name;
  const _AirportLabel({required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xCC0A1628),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
            color: Colors.cyanAccent.withAlpha(120), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.local_airport,
              color: Colors.cyanAccent, size: 10),
          const SizedBox(width: 4),
          Text(
            name,
            style: const TextStyle(
              color: Colors.cyanAccent,
              fontSize: 9,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

// ── _HudOverlay ───────────────────────────────────────────────────────────────

class _HudOverlay extends StatelessWidget {
  final SimulationEngine engine;
  const _HudOverlay({required this.engine});

  @override
  Widget build(BuildContext context) {
    final ac   = engine.aircraft;
    final apOn = engine.autopilot;

    return Positioned(
      top: 16,
      left: 16,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.black.withAlpha(170),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: apOn
                ? Colors.greenAccent.withAlpha(220)
                : Colors.cyanAccent.withAlpha(160),
            width: 1,
          ),
        ),
        child: DefaultTextStyle(
          style: TextStyle(
            color: apOn ? Colors.greenAccent : Colors.cyanAccent,
            fontFamily: 'monospace',
            fontSize: 13,
            height: 1.65,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (apOn)
                _row('MODE', 'AUTOPILOT',
                    valueColor: Colors.greenAccent),
              _row('SPD',
                  '${ac.speedKnots.toStringAsFixed(0)} kts'),
              _row('HDG',
                  '${ac.headingDeg.toStringAsFixed(0)}°'),
              _row('ALT',
                  '${ac.altitudeFt.toStringAsFixed(0)} ft'),
              _row(
                'V/S',
                '${ac.verticalSpeedFpm >= 0 ? '+' : ''}'
                '${ac.verticalSpeedFpm.toStringAsFixed(0)} fpm',
              ),
              _row('LAT',
                  ac.position.latitude.toStringAsFixed(4)),
              _row('LNG',
                  ac.position.longitude.toStringAsFixed(4)),
              if (engine.waypoints.isNotEmpty &&
                  engine.activeWaypointIndex <
                      engine.waypoints.length)
                _row(
                  'WPT',
                  engine
                      .waypoints[engine.activeWaypointIndex]
                      .label,
                  valueColor: Colors.amberAccent,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value, {Color? valueColor}) {
    return Row(
      children: [
        SizedBox(
          width: 42,
          child: Text(
            label,
            style: const TextStyle(
                color: Colors.white54, fontSize: 11),
          ),
        ),
        Text(
          value,
          style: valueColor != null
              ? TextStyle(color: valueColor, fontSize: 13)
              : null,
        ),
      ],
    );
  }
}
