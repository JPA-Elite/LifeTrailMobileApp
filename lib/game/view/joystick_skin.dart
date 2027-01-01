import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

/// The four cardinal push directions used for the joystick arrows.
const List<Offset> _cardinalDirs = [
  Offset(0, -1),
  Offset(1, 0),
  Offset(0, 1),
  Offset(-1, 0),
];

/// Draws a small filled arrow head pointing outward in [dir] at [distance]
/// from [center] on a disc of [radius].
void _paintArrow(
  Canvas canvas, {
  required Offset center,
  required Offset dir,
  required double distance,
  required double length,
  required double halfWidth,
  required Color color,
}) {
  final perp = Offset(-dir.dy, dir.dx);
  final base = center + dir * distance;
  final tip = center + dir * (distance + length);
  final path = Path()
    ..moveTo(base.dx - perp.dx * halfWidth, base.dy - perp.dy * halfWidth)
    ..lineTo(tip.dx, tip.dy)
    ..lineTo(base.dx + perp.dx * halfWidth, base.dy + perp.dy * halfWidth)
    ..close();
  canvas.drawPath(path, Paint()..color = color);
}

/// Shared helper: the unit push direction of the stick, or null when it rests
/// near the centre (small thumb tremor should not light an arrow).
Offset? _pushDirection(JoystickComponent? stick) {
  final delta = stick?.delta;
  if (delta == null) return null;
  final knobRadius = stick!.knobRadius;
  if (knobRadius <= 0) return null;
  final length = delta.length;
  if (length / knobRadius < 0.18) return null;
  return Offset(delta.x / length, delta.y / length);
}

/// Forest-green glass base for the on-screen movement joystick.
///
/// Four arrow heads sit in the middle of the outer rim (top, right, bottom,
/// left) and point outward. The arrow that matches the current push
/// direction lights up gold so the player can read the input at a glance.
class JoystickBase extends PositionComponent {
  JoystickBase({required double radius})
    : _radius = radius,
      super(size: Vector2.all(radius * 2));

  final double _radius;

  /// The owning stick, used to highlight the active arrow direction.
  JoystickComponent? stick;

  @override
  void render(Canvas canvas) {
    final r = _radius;
    final c = Offset(r, r);
    final bounds = Rect.fromCircle(center: c, radius: r);

    // Glass disc: pale slate-blue top-left fading to deep indigo.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.25, -0.35),
          radius: 1.05,
          colors: [Color(0x804A5070), Color(0x802C2D45), Color(0x80202438)],
          stops: [0.0, 0.62, 1.0],
        ).createShader(bounds),
    );
    // Outer rim and a faint inner guide ring.
    canvas.drawCircle(
      c,
      r - 1.0,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = const Color(0x77FFFFFF),
    );
    canvas.drawCircle(
      c,
      r * 0.64,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = const Color(0x1FFFFFFF),
    );

    final pushDir = _pushDirection(stick);
    for (final dir in _cardinalDirs) {
      final on = pushDir != null && (pushDir.dx * dir.dx + pushDir.dy * dir.dy) > 0.55;
      final color = on ? const Color(0xFF8FE8F5) : const Color(0xCCFFFFFF);
      // Arrows sit in the middle of the outer rim band.
      final distance = r * (on ? 0.64 : 0.65);
      final length = r * (on ? 0.27 : 0.24);
      final halfWidth = r * (on ? 0.10 : 0.085);
      _paintArrow(
        canvas,
        center: c,
        dir: dir,
        distance: distance,
        length: length,
        halfWidth: halfWidth,
        color: color,
      );
    }
  }
}

/// Inner pointer (the knob) of the joystick: a glossy jade disc with four
/// small outward arrows on its outer rim (top, right, bottom, left). The
/// arrow matching the push direction lights up gold, matching the base.
class JoystickKnob extends PositionComponent {
  JoystickKnob({required double radius})
    : _radius = radius,
      super(size: Vector2.all(radius * 2));

  final double _radius;

  /// The owning stick, used to highlight the active arrow direction.
  JoystickComponent? stick;

  @override
  void render(Canvas canvas) {
    final r = _radius;
    final c = Offset(r, r);
    final bounds = Rect.fromCircle(center: c, radius: r);

    // Translucent light-slate knob with a thin white rim.
    canvas.drawCircle(
      c,
      r - 0.8,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.45),
          radius: 1.15,
          colors: [Color(0xB36E7392), Color(0xB3444760), Color(0xB32A2C42)],
          stops: [0.0, 0.55, 1.0],
        ).createShader(bounds),
    );
    // Soft highlight on the upper-left shoulder.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(r * 0.72, r * 0.62),
        width: r * 0.9,
        height: r * 0.5,
      ),
      Paint()..color = const Color(0x38FFFFFF),
    );
    canvas.drawCircle(
      c,
      r - 1.1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xCCFFFFFF),
    );

    final pushDir = _pushDirection(stick);
    for (final dir in _cardinalDirs) {
      final on = pushDir != null && (pushDir.dx * dir.dx + pushDir.dy * dir.dy) > 0.55;
      final color = on ? const Color(0xFF8FE8F5) : const Color(0xE6B8F0F8);
      // Small arrows sit in the middle of the knob's outer rim band.
      _paintArrow(
        canvas,
        center: c,
        dir: dir,
        distance: r * 0.46,
        length: r * 0.30,
        halfWidth: r * 0.13,
        color: color,
      );
    }
  }
}
