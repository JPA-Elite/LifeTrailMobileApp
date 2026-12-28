import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../player/stick_figure.dart';
import 'feet_collision.dart';

/// An in-world person who walks to the player during a 0-energy or
/// 0-happiness emergency, sits beside them to help, then walks away.
///
/// The figure lives in the active world so the top-down view draws it in
/// place. The first-person view draws the same state as a billboard through
/// [FirstPersonView].
class HelperNpc extends PositionComponent {
  static const double kWidth = 37;
  static const double kHeight = 82;
  static const int renderPriority = 105;

  /// True for the 0-energy scene (water and food); false for 0-happiness
  /// (sitting beside the player and encouraging them).
  final bool energy;

  /// Where the helper stops beside the player.
  final Vector2 _target;

  /// The fallen player's feet position; the helper turns toward it.
  final Vector2 _facePoint;

  /// Where the helper walks away to when the help scene is done.
  final Vector2 _leaveTarget;

  final List<PositionComponent> solids;

  final double _speed;
  bool _arrived = false;
  bool _leaving = false;
  bool _finishedLeaving = false;
  bool _sitting = false;
  double _reach = 0;
  double _wave = 0;
  double _bottle = 0;
  double _food = 0;

  Vector2 previousPosition = Vector2.zero();
  double _phase = 0;
  double _stride = 0;
  double _idle = 0;
  double _facing = 1;
  double _dirX = 1;
  double _dirY = 0;
  double _stuckFor = 0;

  static const List<Color> _shirts = [
    Color(0xFF3C7A62),
    Color(0xFF9B5E6D),
    Color(0xFF4A6FA5),
    Color(0xFFB8752E),
  ];

  HelperNpc({
    required Vector2 spawn,
    required Vector2 target,
    required Vector2 facePoint,
    required this.energy,
    required this.solids,
    double walkSpeed = 72,
    Vector2? leaveTarget,
    int variant = 0,
  }) : _target = target.clone(),
       _facePoint = facePoint.clone(),
       _leaveTarget = (leaveTarget ?? spawn).clone(),
       _speed = walkSpeed,
       super(
         position: spawn.clone(),
         size: Vector2(kWidth, kHeight),
         anchor: Anchor.bottomCenter,
         priority: renderPriority,
       ) {
    previousPosition.setFrom(position);
    variant = variant.abs();
    _shirt = _shirts[variant % _shirts.length];
    _variant = variant % 5;
  }

  late final Color _shirt;
  late final int _variant;

  bool get arrived => _arrived;
  bool get isLeaving => _leaving;
  bool get isFinishedLeaving => _finishedLeaving;
  bool get sitting => _sitting;
  double get reachAmount => _reach;
  double get waveAmount => _wave;
  double get bottleAmount => _bottle;
  double get foodAmount => _food;
  double get walkPhase => _phase;
  double get walkStride => _stride;
  double get idlePhase => _idle;
  double get lookFacing => _facing;
  double get lookDirX => _dirX;
  double get lookDirY => _dirY;
  Color get shirt => _shirt;
  int get variant => _variant;

  /// Drives the helping pose. [sitting] is the seated/kneeling posture used
  /// while helping; [bottle] and [food] show the held water bottle and
  /// sandwich; [reach] extends the front arm toward the player; [wave] is a
  /// gentle encouraging hand movement.
  void setPose({
    bool sitting = true,
    double bottle = 0,
    double food = 0,
    double reach = 0,
    double wave = 0,
  }) {
    _sitting = sitting;
    _bottle = bottle.clamp(0.0, 1.0).toDouble();
    _food = food.clamp(0.0, 1.0).toDouble();
    _reach = reach.clamp(0.0, 1.0).toDouble();
    _wave = wave.clamp(0.0, 1.0).toDouble();
  }

  /// Stands back up and walks away toward where the helper came from.
  void startLeaving() {
    _leaving = true;
    _arrived = false;
    _sitting = false;
    _reach = 0;
    _wave = 0;
    _bottle = 0;
    _food = 0;
    _stuckFor = 0;
  }

  @override
  void update(double dt) {
    if (dt > 0.05) dt = 0.05;
    previousPosition.setFrom(position);
    _idle += dt * (_sitting ? 1.7 : 2.2);

    if (_finishedLeaving) {
      super.update(dt);
      return;
    }

    final goal = _leaving ? _leaveTarget : _target;
    final to = goal - position;
    final dist = to.length;
    final moving = !_sitting && dist > 2.0;

    if (moving) {
      final before = position.clone();
      final dir = to / dist;
      final step = _speed * dt;
      position.x += dir.x * step;
      position.y += dir.y * step;
      resolveFeetCollision(
        position: position,
        previous: before,
        solids: solids,
      );
      _dirX = dir.x;
      _dirY = dir.y;
      if (dir.x.abs() > 0.15) _facing = dir.x >= 0 ? 1 : -1;
      _phase += dt * 10.5;
      _stride += (1.0 - _stride) * math.min(1.0, dt * 10);
      // Never let an obstacle trap the helper: if blocked for a while,
      // settle at the goal so the help scene still starts.
      if (position.distanceTo(before) < _speed * dt * 0.25) {
        _stuckFor += dt;
        if (_stuckFor > 1.4) {
          position.setFrom(goal);
          _settle();
        }
      } else {
        _stuckFor = 0;
      }
    } else {
      _stride += (0.0 - _stride) * math.min(1.0, dt * 10);
      if (!_arrived && !_leaving) _settle();
      if (_leaving) _finishLeaving();
    }
    super.update(dt);
  }

  void _settle() {
    _arrived = true;
    _sitting = true;
    _stride = 0;
    final toPlayer = _facePoint - position;
    if (toPlayer.length > 0.01) {
      final dir = toPlayer.normalized();
      _dirX = dir.x;
      _dirY = dir.y;
      if (dir.x.abs() > 0.12) _facing = dir.x >= 0 ? 1 : -1;
    }
  }

  void _finishLeaving() {
    _finishedLeaving = true;
    if (parent != null) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    drawStickFigure(
      canvas,
      width: size.x,
      height: size.y,
      phase: _phase,
      stride: _sitting ? 0 : _stride,
      facing: _facing,
      idle: _idle,
      sitting: _sitting,
      reach: _reach,
      wave: _wave,
      shirt: _shirt,
      skin: const Color(0xFFF2C9A4),
      hair: const Color(0xFF3E2C22),
      shorts: const Color(0xFF3B5B80),
      variant: _variant,
    );
    paintHelperProps(
      canvas,
      width: size.x,
      height: size.y,
      facing: _facing,
      energy: energy,
      sitting: _sitting,
      reach: _reach,
      bottle: _bottle,
      food: _food,
      idle: _idle,
    );
  }
}

/// Draws the water bottle and sandwich the helper holds out to the fallen
/// player, in the same local coordinates as [drawStickFigure] (a 44x96
/// figure scaled to [width] x [height]).
void paintHelperProps(
  Canvas canvas, {
  required double width,
  required double height,
  required double facing,
  required bool energy,
  bool sitting = false,
  double reach = 0,
  double bottle = 0,
  double food = 0,
  double idle = 0,
}) {
  if (!energy) return;
  final showBottle = sitting && bottle > 0.02;
  final showFood = sitting && food > 0.02;
  if (!showBottle && !showFood) return;

  final s = height / 96;
  final cx = width / 2;
  final dir = facing >= 0 ? 1.0 : -1.0;
  final reachN = reach.clamp(0.0, 1.0).toDouble();

  canvas.save();
  // Mirror exactly like the figure so the props land in the held hand.
  canvas.translate(cx, 0);
  canvas.scale(dir, 1);
  canvas.translate(-cx, 0);

  final shoulder = Offset(cx + 9.6 * s, 46.0 * s + 3.0 * s);
  final lapHand = Offset(cx + 6.0 * s, 66.5 * s - 1.6 * s);
  final reachHand = Offset(
    shoulder.dx + 22.0 * s,
    shoulder.dy + 9.0 * s + math.sin(idle * 2.4) * 1.1 * s,
  );
  final hand = Offset.lerp(lapHand, reachHand, reachN)!;

  if (showBottle) {
    final a = bottle.clamp(0.0, 1.0).toDouble();
    // Tilt the bottle toward the player as the drink is offered.
    final tilt = -0.85 * a + math.sin(idle * 2.0) * 0.06 * a;
    canvas.save();
    canvas.translate(hand.dx + 5.0 * s, hand.dy - 4.0 * s);
    canvas.rotate(tilt);
    final bodyW = 7.2 * s;
    final bodyH = 18.0 * s;
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(0, -bodyH * 0.5),
        width: bodyW,
        height: bodyH,
      ),
      Radius.circular(2.6 * s),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xCCBFE6F5));
    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1 * s
        ..color = const Color(0xFF3E6B8C),
    );
    // Water line and label band.
    canvas.drawRect(
      Rect.fromLTWH(-bodyW * 0.36, -bodyH * 0.42, bodyW * 0.72, bodyH * 0.20),
      Paint()..color = const Color(0xFF4FA3D1),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, -bodyH * 0.75),
          width: bodyW * 0.62,
          height: bodyH * 0.16,
        ),
        Radius.circular(1.0 * s),
      ),
      Paint()..color = const Color(0xFF2E4A7D),
    );
    // Droplets falling from the bottle mouth toward the player.
    final mouth = Offset(bodyW * 0.18, -bodyH * 1.04);
    for (var i = 0; i < 3; i++) {
      final t = (idle * 0.9 + i * 0.33) % 1.0;
      final drop = mouth + Offset(6.0 * s * t, -3.0 * s + 11.0 * s * t);
      canvas.drawOval(
        Rect.fromCenter(center: drop, width: 2.1 * s, height: 3.1 * s),
        Paint()
          ..color = const Color(0xFF7FC4E8).withValues(alpha: 0.85 * (1 - t)),
      );
    }
    canvas.restore();
  }

  if (showFood) {
    final a = food.clamp(0.0, 1.0).toDouble();
    final center = Offset(hand.dx + 4.5 * s, hand.dy - 3.0 * s);
    // Small sandwich: bottom bread, filling, top bread.
    final w = 15.0 * s * (0.75 + 0.25 * a);
    final h = 4.2 * s;
    final bread = Paint()..color = const Color(0xFFF0C98A);
    final crust = Paint()
      ..color = const Color(0xFFB98543)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0 * s;
    final bottom = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center + Offset(0, h * 0.55),
        width: w,
        height: h,
      ),
      Radius.circular(h * 0.55),
    );
    canvas.drawRRect(bottom, bread);
    canvas.drawRRect(bottom, crust);
    // Filling peeks out between the slices.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: w * 0.92, height: h * 0.55),
        Radius.circular(h * 0.3),
      ),
      Paint()..color = const Color(0xFF6FA84F),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center + Offset(0, -h * 0.28),
          width: w * 0.9,
          height: h * 0.5,
        ),
        Radius.circular(h * 0.3),
      ),
      Paint()..color = const Color(0xFFE57B62),
    );
    final top = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center + Offset(0, -h * 0.62),
        width: w,
        height: h,
      ),
      Radius.circular(h * 0.55),
    );
    canvas.drawRRect(top, bread);
    canvas.drawRRect(top, crust);
  }
  canvas.restore();
}
