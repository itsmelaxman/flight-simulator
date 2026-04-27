import 'package:flutter/material.dart';
import '../core/simulation_engine.dart';

const _speedPresets = [1.0, 2.0, 4.0, 8.0];

class ControlsWidget extends StatefulWidget {
  final SimulationEngine engine;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onReset;
  final VoidCallback onGps;

  const ControlsWidget({
    super.key,
    required this.engine,
    required this.onStart,
    required this.onPause,
    required this.onReset,
    required this.onGps,
  });

  @override
  State<ControlsWidget> createState() => _ControlsWidgetState();
}

class _ControlsWidgetState extends State<ControlsWidget> {
  double _throttle = 0.0;
  double _heading  = 0.0;
  double _altitude = 0.0;

  @override
  Widget build(BuildContext context) {
    final bool running  = widget.engine.isRunning;
    final double simSpd = widget.engine.simSpeed;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xF0080812),
        border: Border(top: BorderSide(color: Colors.white.withAlpha(18))),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ActionRow(
            running: running,
            onFly: widget.onStart,
            onPause: widget.onPause,
            onReset: widget.onReset,
            onGps: widget.onGps,
          ),
          const SizedBox(height: 12),
          _SpeedPresets(current: simSpd, onSelect: widget.engine.setSimSpeed),
          const SizedBox(height: 4),
          _ControlSlider(
            icon: Icons.speed_outlined,
            label: 'Throttle',
            value: _throttle,
            min: 0,
            max: 1,
            color: const Color(0xFFFFC107),
            onChanged: (v) {
              setState(() => _throttle = v);
              widget.engine.setThrottleInput(v);
            },
          ),
          _ControlSlider(
            icon: Icons.turn_right,
            label: 'Turn',
            value: _heading,
            min: -1,
            max: 1,
            color: const Color(0xFF40C4FF),
            onChanged: (v) {
              setState(() => _heading = v);
              widget.engine.setHeadingInput(v);
            },
            onChangeEnd: (_) {
              setState(() => _heading = 0.0);
              widget.engine.setHeadingInput(0.0);
            },
          ),
          _ControlSlider(
            icon: Icons.flight_takeoff,
            label: 'Climb',
            value: _altitude,
            min: -1,
            max: 1,
            color: const Color(0xFFCE93D8),
            onChanged: (v) {
              setState(() => _altitude = v);
              widget.engine.setAltitudeInput(v);
            },
            onChangeEnd: (_) {
              setState(() => _altitude = 0.0);
              widget.engine.setAltitudeInput(0.0);
            },
          ),
        ],
      ),
    );
  }
}

// ── Action row ────────────────────────────────────────────────────────────────

class _ActionRow extends StatelessWidget {
  final bool running;
  final VoidCallback onFly;
  final VoidCallback onPause;
  final VoidCallback onReset;
  final VoidCallback onGps;

  const _ActionRow({
    required this.running,
    required this.onFly,
    required this.onPause,
    required this.onReset,
    required this.onGps,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _ActionButton(
          icon: running ? Icons.pause_rounded : Icons.play_arrow_rounded,
          label: running ? 'Pause' : 'Take off',
          color: running ? Colors.orangeAccent : Colors.greenAccent,
          onTap: running ? onPause : onFly,
        ),
        _ActionButton(
          icon: Icons.refresh_rounded,
          label: 'Reset',
          color: Colors.redAccent,
          onTap: onReset,
        ),
        _ActionButton(
          icon: Icons.my_location_rounded,
          label: 'My location',
          color: Colors.cyanAccent,
          onTap: onGps,
        ),
      ],
    );
  }
}

class _ActionButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 80),
    lowerBound: 0.88,
    upperBound: 1.0,
    value: 1.0,
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    await _ctrl.reverse();
    await _ctrl.forward();
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      child: ScaleTransition(
        scale: _ctrl,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: widget.color.withAlpha(22),
                shape: BoxShape.circle,
                border:
                    Border.all(color: widget.color.withAlpha(80), width: 1),
              ),
              child: Icon(widget.icon, color: widget.color, size: 24),
            ),
            const SizedBox(height: 4),
            Text(
              widget.label,
              style: TextStyle(
                color: widget.color.withAlpha(200),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Sim speed presets ─────────────────────────────────────────────────────────

class _SpeedPresets extends StatelessWidget {
  final double current;
  final ValueChanged<double> onSelect;

  const _SpeedPresets({required this.current, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text(
          'SIM',
          style: TextStyle(
            color: Colors.white38,
            fontSize: 10,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(width: 8),
        ..._speedPresets.map((s) {
          final selected = (s - current).abs() < 0.01;
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: GestureDetector(
              onTap: () => onSelect(s),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.cyanAccent.withAlpha(30)
                      : Colors.white.withAlpha(10),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: selected ? Colors.cyanAccent : Colors.white24,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: Text(
                  '${s.toStringAsFixed(0)}×',
                  style: TextStyle(
                    color: selected ? Colors.cyanAccent : Colors.white54,
                    fontSize: 11,
                    fontWeight:
                        selected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
            ),
          );
        }),
        const Spacer(),
        Text(
          '${current.toStringAsFixed(1)}×',
          style: const TextStyle(
            color: Colors.cyanAccent,
            fontSize: 11,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }
}

// ── Control slider ────────────────────────────────────────────────────────────

class _ControlSlider extends StatelessWidget {
  final IconData icon;
  final String label;
  final double value;
  final double min;
  final double max;
  final Color color;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;

  const _ControlSlider({
    required this.icon,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
    this.onChangeEnd,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, color: color.withAlpha(200), size: 16),
          const SizedBox(width: 8),
          SizedBox(
            width: 56,
            child: Text(
              label,
              style: TextStyle(color: color.withAlpha(180), fontSize: 11),
            ),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 2,
                activeTrackColor: color,
                inactiveTrackColor: color.withAlpha(40),
                thumbColor: color,
                overlayColor: color.withAlpha(30),
                thumbShape:
                    const RoundSliderThumbShape(enabledThumbRadius: 6),
              ),
              child: Slider(
                value: value,
                min: min,
                max: max,
                onChanged: onChanged,
                onChangeEnd: onChangeEnd,
              ),
            ),
          ),
          SizedBox(
            width: 36,
            child: Text(
              value.toStringAsFixed(1),
              textAlign: TextAlign.right,
              style: const TextStyle(color: Colors.white30, fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }
}
