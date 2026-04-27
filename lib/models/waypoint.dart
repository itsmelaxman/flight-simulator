import 'position.dart';

class Waypoint {
  final String id;
  final String label;
  final AircraftPosition position;
  final bool reached;

  const Waypoint({
    required this.id,
    required this.label,
    required this.position,
    this.reached = false,
  });

  Waypoint copyWith({
    String? id,
    String? label,
    AircraftPosition? position,
    bool? reached,
  }) {
    return Waypoint(
      id: id ?? this.id,
      label: label ?? this.label,
      position: position ?? this.position,
      reached: reached ?? this.reached,
    );
  }
}
