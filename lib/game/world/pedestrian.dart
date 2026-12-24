import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../player/stick_figure.dart';

/// What a townsperson is doing instead of walking right now.
enum PedestrianAction { none, wave, handshake, phone, stretch, lookAround }

/// A townsperson who wanders the sidewalks on their own.
///
/// Movement, like the player's, is resolved against the world's solids by
/// [TownWorld], which repaths anyone who walks into an obstacle. Walkers do
/// not treat traffic as a wall: cars never stop for them, and a moving
/// vehicle that reaches them knocks them down just like the player.
class Pedestrian extends PositionComponent {
  static const int renderPriority = 40;
  static const double kHeight = 72;

  /// How long someone lies on the ground after a vehicle hit (seconds).
  static const double hitDuration = 1.6;

  final Random random;
  final Color shirt;
  final Color skin;
  final Color hair;
  final double walkSpeed;

  /// Look variation (0-4): hair style, outfit style and face details.
  final int variant;

  /// Some townspeople jog instead of strolling.
  final bool runner;

  /// Position at the start of the current frame, for stable collision.
  final Vector2 previousPosition = Vector2.zero();

  Vector2 target;

  double _phase = 0;
  double _stride = 0;
  double _idle = 0;
  double _facing = 1;
  double _dirX = 1;
  double _dirY = 0;

  /// Knock-down state after a vehicle hit.
  double _hitTime = 0;
  double _knockDir = 1;
  bool _needsRespawn = false;

  /// Public-life action state (waving, handshake, phone, stretch, looking).
  PedestrianAction _action = PedestrianAction.none;
  double _actionTime = 0;
  double _cooldown = 0;
  double _actFaceX = 1;

  Pedestrian({
    required Vector2 spawn,
    required Vector2 target,
    required this.random,
    required this.shirt,
    this.skin = const Color(0xFFF2C9A4),
    this.hair = const Color(0xFF3E2C22),
    this.walkSpeed = 70,
    this.variant = 0,
    this.runner = false,
  }) : target = target.clone(),
       super(
         position: spawn,
         size: Vector2(kHeight * 44 / 96, kHeight),
         anchor: Anchor.bottomCenter,
         priority: renderPriority,
       ) {
    previousPosition.setFrom(spawn);
  }

  bool get hasArrived => position.distanceTo(target) < 14;

  /// Pose of the walk cycle, used by the first-person view to draw this
  /// person as a billboard with the same animation as the top-down sprite.
  double get walkPhase => _phase;
  double get walkStride => _stride;
  double get lookFacing => _facing;
  double get lookDirX => _dirX;
  double get lookDirY => _dirY;
  double get idlePhase => _idle;

  /// True while knocked down by a vehicle.
  bool get isHit => _hitTime > 0;

  /// Knock-down progress (0..1) while falling, used by the first-person
  /// renderer so the townsperson tumbles instead of vanishing.
  double get hitProgress =>
      _hitTime > 0 ? 1 - (_hitTime / hitDuration).clamp(0.0, 1.0) : 0.0;

  /// Direction of the knock-down tumble (+1 east/south, -1 west/north).
  double get knockDirection => _knockDir.toDouble();

  /// True while the walker is free to start a new public action.
  bool get canAct =>
      _hitTime <= 0 && _action == PedestrianAction.none && _cooldown <= 0;

  bool get isActing => _action != PedestrianAction.none;
  bool get isRunning => runner && _stride > 0.05 && !isActing;
  double get waveAmount => _action == PedestrianAction.wave ? 1.0 : 0.0;
  double get handshakeAmount =>
      _action == PedestrianAction.handshake ? 1.0 : 0.0;
  double get phoneAmount => _action == PedestrianAction.phone ? 1.0 : 0.0;
  double get stretchAmount =>
      _action == PedestrianAction.stretch ? 1.0 : 0.0;

  /// Starts a short public action facing [facingX] (+1 right, -1 left).
  void startAction(
    PedestrianAction action, {
    double facingX = 1,
    double duration = 1.6,
  }) {
    if (!canAct || action == PedestrianAction.none) return;
    _action = action;
    _actionTime = duration;
    _actFaceX = facingX >= 0 ? 1 : -1;
    _facing = _actFaceX;
    // Wait a few seconds before the next action so the town stays calm.
    _cooldown = duration + 2.2 + random.nextDouble() * 3.0;
  }

  /// Turns to face the point at [otherX].
  void faceToward(double otherX) {
    if ((otherX - position.x).abs() > 1) {
      _actFaceX = otherX >= position.x ? 1 : -1;
      _facing = _actFaceX;
    }
  }

  /// Starts the knock-down reaction. [direction] is the vehicle travel
  /// direction (+1 east/south, -1 west/north): the walker tumbles that way.
  void takeHit(double direction) {
    if (_hitTime > 0) return;
    _hitTime = hitDuration;
    _knockDir = direction >= 0 ? 1 : -1;
    _action = PedestrianAction.none;
    _actionTime = 0;
  }

  /// True once after the knock-down finishes, so [TownWorld] can stand the
  /// walker back up on a safe sidewalk.
  bool consumeRecovered() {
    if (_hitTime > 0 || !_needsRespawn) return false;
    _needsRespawn = false;
    return true;
  }

  /// Sends this townsperson somewhere new inside one of [bands].
  ///
  /// Most of the time they stay on the pavement. Sometimes they jaywalk
  /// straight across the highway to the opposite sidewalk, which is what
  /// makes them share the road (and its hazards) with the player.
  void pickTarget(List<Rect> bands, {bool allowCross = true}) {
    if (bands.isEmpty) return;
    if (allowCross && bands.length >= 8 && random.nextDouble() < 0.38) {
      int? idx;
      for (var i = 0; i < 8; i++) {
        final b = bands[i];
        if (position.y >= b.top - 8 && position.y <= b.bottom + 8) {
          idx = i;
          break;
        }
      }
      if (idx != null) {
        // Pairs are [north sidewalk, south sidewalk] per highway.
        final pair = idx.isEven ? idx + 1 : idx - 1;
        final b = bands[pair];
        final x = (position.x + (random.nextDouble() - 0.5) * 50).clamp(
          b.left,
          b.right,
        );
        target = Vector2(x, b.top + random.nextDouble() * b.height);
        return;
      }
    }
    final band = bands[random.nextInt(bands.length)];
    target = Vector2(
      band.left + random.nextDouble() * band.width,
      band.top + random.nextDouble() * band.height,
    );
  }

  /// Stops walking and settles into a standing pose (used when there is
  /// nowhere to go, e.g. while blocked).
  void waitABeat() {
    target = position.clone();
  }

  @override
  void update(double dt) {
    previousPosition.setFrom(position);
    if (_cooldown > 0) _cooldown = max(0, _cooldown - dt);

    if (_hitTime > 0) {
      _hitTime = max(0, _hitTime - dt);
      position.x += _knockDir * 130 * dt;
      if (_hitTime <= 0) _needsRespawn = true;
      _stride += (0 - _stride) * (dt * 8).clamp(0.0, 1.0);
      _idle += dt * 2.2;
      super.update(dt);
      return;
    }

    if (_action != PedestrianAction.none) {
      _actionTime -= dt;
      if (_actionTime <= 0) {
        _action = PedestrianAction.none;
        _actionTime = 0;
      } else {
        _dirX = _actFaceX;
        _dirY = 0;
        _facing = _actFaceX;
        _stride += (0 - _stride) * (dt * 8).clamp(0.0, 1.0);
        // Faster idle clock drives the waving / handshake motion.
        _idle += dt * 4.6;
        super.update(dt);
        return;
      }
    }

    final toTarget = target - position;
    final moving = toTarget.length > 10;
    if (moving) {
      final direction = toTarget.normalized();
      // Ease the last few pixels so they do not overshoot their target.
      final speed = walkSpeed * (runner ? 1.85 : 1.0);
      final step = speed * dt;
      position += direction * (step > toTarget.length ? toTarget.length : step);
      _dirX = direction.x;
      _dirY = direction.y;
      if (direction.x.abs() > 0.15) {
        _facing = direction.x >= 0 ? 1 : -1;
      }
      _phase += dt * (runner ? 13.5 : 8.4);
    }

    final wanted = moving ? 1.0 : 0.0;
    _stride += (wanted - _stride) * (dt * 8).clamp(0.0, 1.0);
    _idle += dt * 2.2 + (moving ? 0 : dt);

    super.update(dt);
  }

  @override
  void render(Canvas canvas) {
    if (_hitTime > 0) {
      // Tumble over onto the road, then wait to be stood back up.
      final progress = 1 - (_hitTime / hitDuration).clamp(0.0, 1.0);
      final fall = (progress / 0.22).clamp(0.0, 1.0);
      final easeFall = Curves.easeOutCubic.transform(fall);
      canvas.save();
      canvas.translate(size.x / 2, size.y);
      canvas.rotate(_knockDir * easeFall * 1.32);
      canvas.translate(-size.x / 2, -size.y);
      drawStickFigure(
        canvas,
        width: size.x,
        height: size.y,
        phase: _phase,
        stride: 0,
        facing: _facing,
        idle: _idle,
        shirt: shirt,
        skin: skin,
        hair: hair,
        variant: variant,
      );
      canvas.restore();
      // Dizzy stars circling above the fallen walker.
      if (progress > 0.2) {
        final starPaint = Paint()..color = const Color(0xFFFFD54F);
        for (var i = 0; i < 3; i++) {
          final a = _idle * 1.4 + i * (2 * pi / 3);
          final sx = size.x / 2 + cos(a) * 13;
          final sy = size.y - 78 + sin(a) * 4;
          canvas.drawCircle(Offset(sx, sy), 2.6, starPaint);
        }
      }
      return;
    }
    drawStickFigure(
      canvas,
      width: size.x,
      height: size.y,
      phase: _phase,
      stride: _stride,
      facing: _facing,
      idle: _idle,
      running: isRunning,
      wave: waveAmount,
      handshake: handshakeAmount,
      phone: phoneAmount,
      stretch: stretchAmount,
      shirt: shirt,
      skin: skin,
      hair: hair,
      variant: variant,
    );
  }
}
