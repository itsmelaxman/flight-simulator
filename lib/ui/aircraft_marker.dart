import 'dart:math' as math;
import 'package:flutter/material.dart';

class AircraftPainter extends CustomPainter {
  final double headingDeg;
  final Color color;

  const AircraftPainter({required this.headingDeg, this.color = Colors.white});

  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width / 2;
    final double cy = size.height / 2;

    canvas.translate(cx, cy);
    canvas.rotate(headingDeg * math.pi / 180.0);

    final Paint bodyPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final Paint outlinePaint = Paint()
      ..color = Colors.black54
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // ── Fuselage ──────────────────────────────────────────────────────────
    final Path fuselage = Path()
      ..moveTo(0, -cy * 0.85) // nose
      ..lineTo(cx * 0.18, cy * 0.55) // rear-right
      ..lineTo(0, cy * 0.40) // tail
      ..lineTo(-cx * 0.18, cy * 0.55) // rear-left
      ..close();

    // ── Main wings ────────────────────────────────────────────────────────
    final Path wings = Path()
      ..moveTo(0, -cy * 0.05) // wing root front
      ..lineTo(cx * 0.95, cy * 0.22) // right wingtip
      ..lineTo(cx * 0.80, cy * 0.35) // right wing trailing
      ..lineTo(0, cy * 0.20) // wing root rear
      ..lineTo(-cx * 0.80, cy * 0.35) // left wing trailing
      ..lineTo(-cx * 0.95, cy * 0.22) // left wingtip
      ..close();

    // ── Horizontal stabilisers ────────────────────────────────────────────
    final Path tail = Path()
      ..moveTo(0, cy * 0.35)
      ..lineTo(cx * 0.42, cy * 0.62)
      ..lineTo(cx * 0.30, cy * 0.72)
      ..lineTo(0, cy * 0.60)
      ..lineTo(-cx * 0.30, cy * 0.72)
      ..lineTo(-cx * 0.42, cy * 0.62)
      ..close();

    canvas.drawPath(wings, bodyPaint);
    canvas.drawPath(wings, outlinePaint);
    canvas.drawPath(tail, bodyPaint);
    canvas.drawPath(tail, outlinePaint);
    canvas.drawPath(fuselage, bodyPaint);
    canvas.drawPath(fuselage, outlinePaint);

    // ── Engine nacelles ───────────────────────────────────────────────────
    final Paint nacelPaint = Paint()
      ..color = color.withAlpha(200)
      ..style = PaintingStyle.fill;
    for (final double xOff in [cx * 0.50, -cx * 0.50]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(xOff, cy * 0.10),
          width: cx * 0.22,
          height: cy * 0.30,
        ),
        nacelPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(xOff, cy * 0.10),
          width: cx * 0.22,
          height: cy * 0.30,
        ),
        outlinePaint,
      );
    }
  }

  @override
  bool shouldRepaint(AircraftPainter oldDelegate) =>
      oldDelegate.headingDeg != headingDeg || oldDelegate.color != color;
}

/// A widget that renders the [AircraftPainter] at a given size.
class AircraftMarker extends StatelessWidget {
  final double headingDeg;
  final double size;
  final Color color;

  const AircraftMarker({
    super.key,
    required this.headingDeg,
    this.size = 48.0,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: AircraftPainter(headingDeg: headingDeg, color: color),
      ),
    );
  }
}
