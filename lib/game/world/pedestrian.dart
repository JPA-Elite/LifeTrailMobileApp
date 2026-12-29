import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../player/stick_figure.dart';
import 'umbrella.dart';

/// What a townsperson is doing instead of walking right now.
enum PedestrianAction {
  none,
  wave,
  handshake,
  phone,
  stretch,
  lookAround,
  talk,
}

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

  /// This townsperson's own umbrella: colours, pattern and canopy size.
  final UmbrellaDesign umbrella;

  /// Some townspeople carry a flashlight and switch it on at night. Picked
  /// from their spawn point, so the choice is stable and only a share of the
  /// crowd lights up (about 45%), which reads naturally.
  final bool hasFlashlight;

  /// True while the caller says it is night. Set by TownWorld each frame.
  bool _night = false;

  /// Eased flashlight amount (0 off .. 1 on).
  double _flashlight = 0;

  /// Rain and wind exposure (0..1), fed by TownWorld from the weather.
  double _rain = 0;
  double _wind = 0;

  /// Umbrella state: 0 = stowed/closed, 1 = open overhead. Eases toward the
  /// weather so people open up when rain starts and close when it stops.
  double _umbrella = 0;

  /// Canopy lean from walking direction and wind (-1..1).
  double _umbrellaTilt = 0;
  double _umbrellaClock = 0;
  final double _umbrellaPhase;

  /// How long someone lingers inside a building (set when they step in).
  String? _insideLocationId;
  String _insideActivity = '';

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

  /// Public-life action state (waving, handshake, phone, stretch, looking,
  /// talking to themselves).
  PedestrianAction _action = PedestrianAction.none;
  double _actionTime = 0;
  double _cooldown = 0;
  double _actFaceX = 1;

  /// Building entry: walk to a door point, disappear inside for a while, then
  /// come back out.
  bool _hidden = false;
  double _insideTimer = 0;
  bool _headingToDoor = false;

  /// Bench sitting: walk to a seat, sit for a while, then stand up.
  bool _sitting = false;
  bool _headingToSeat = false;
  double _seatFacing = 1;
  double _sitTimer = 0;

  /// Paused at the curb while a vehicle passes close by.
  bool paused = false;

  /// Seconds left of hurrying off the road for an approaching routed ride.
  double _hurry = 0;

  /// True while stepping quickly off the road for a routed passenger ride.
  bool get isClearing => _hurry > 0;

  /// Self-talk line shown in a speech bubble for a few seconds.
  String _speech = '';
  double _speechTime = 0;

  /// Set when a task ends so [TownWorld] can give a new destination.
  bool _needsNewTarget = false;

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
  }) : umbrella = UmbrellaDesign.fromSeed(random.nextInt(1 << 20)),
       hasFlashlight =
           ((spawn.x.toInt() * 73856093) ^
               (spawn.y.toInt() * 19349663) ^
               (spawn.x.toInt() * 17 + 31)) %
               100 <
           45,
       _umbrellaPhase = random.nextDouble() * pi * 2,
       target = target.clone(),
       super(
         position: spawn,
         size: Vector2(kHeight * 44 / 96, kHeight),
         anchor: Anchor.bottomCenter,
         priority: renderPriority,
       ) {
    previousPosition.setFrom(spawn);
  }

  /// Umbrella opening amount (0 stowed .. 1 fully open overhead).
  double get umbrellaOpen => _umbrella;

  /// Canopy lean from walking direction and wind (-1..1).
  double get umbrellaTilt => _umbrellaTilt;

  /// Gentle wind bob for the canopy.
  double get umbrellaSway =>
      sin(_umbrellaClock * 2.3 + _umbrellaPhase) * (0.35 + _wind * 0.9);

  /// True while the umbrella is up (used to move the speech bubble clear).
  bool get hasUmbrellaUp => _umbrella > 0.2;

  /// Told by TownWorld each frame how hard it is raining and blowing.
  void setWeatherExposure({required double rain, required double wind}) {
    _rain = rain;
    _wind = wind;
  }

  /// Told by TownWorld each frame whether it is night time.
  void setNight(bool night) {
    _night = night;
  }

  /// Current flashlight amount (0 off .. 1 on) for both views.
  double get flashlight => _flashlight;

  void _updateFlashlight(double dt) {
    final wantOn =
        _night &&
        hasFlashlight &&
        !_hidden &&
        !_sitting &&
        _hitTime <= 0;
    final target = wantOn ? 1.0 : 0.0;
    if (_flashlight < target) {
      _flashlight = min(target, _flashlight + dt * 4.0);
    } else if (_flashlight > target) {
      _flashlight = max(target, _flashlight - dt * 5.0);
    }
  }

  bool get hasArrived => position.distanceTo(target) < 14;

  /// Current ground speed in world units per second. People hurry a little
  /// when rain starts, even with an umbrella up.
  double get currentSpeed =>
      walkSpeed *
      (runner ? 1.85 : 1.0) *
      (_umbrella > 0.5 ? 1.12 : 1.0) *
      (_hurry > 0 ? 2.3 : 1.0);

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
      _hitTime <= 0 &&
      _action == PedestrianAction.none &&
      _cooldown <= 0 &&
      !_hidden &&
      !_sitting &&
      !_headingToDoor;

  bool get isActing => _action != PedestrianAction.none;
  bool get isRunning => runner && _stride > 0.05 && !isActing;

  /// True while inside a building (hidden from both views).
  bool get isHidden => _hidden;
  bool get isSitting => _sitting;
  bool get isHeadingToSeat => _headingToSeat;
  bool get isHeadingToDoor => _headingToDoor;

  /// Building this townsperson is currently inside, or null when outside.
  String? get insideLocationId => _hidden ? _insideLocationId : null;

  /// What they are doing inside the building (shopping, browsing, etc.).
  String get insideActivity => _hidden ? _insideActivity : '';

  /// Building this townsperson is walking toward, or null.
  String? get targetBuildingId => _headingToDoor ? _insideLocationId : null;

  /// True once when a sit or building visit ends, so [TownWorld] can pick the
  /// next thing to do.
  bool consumeNeedsTarget() {
    if (!_needsNewTarget) return false;
    _needsNewTarget = false;
    return true;
  }

  /// Text the walker is saying to themselves, or an empty string.
  String get speech => _speechTime > 0 ? _speech : '';
  double get talkAmount => _action == PedestrianAction.talk ? 1.0 : 0.0;
  double get waveAmount => _action == PedestrianAction.wave ? 1.0 : 0.0;
  double get handshakeAmount =>
      _action == PedestrianAction.handshake ? 1.0 : 0.0;
  double get phoneAmount => _action == PedestrianAction.phone ? 1.0 : 0.0;
  double get stretchAmount => _action == PedestrianAction.stretch ? 1.0 : 0.0;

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
    _headingToDoor = false;
    _headingToSeat = false;
    _sitting = false;
    _hidden = false;
    paused = false;
  }

  /// Sends the walker to [doorPoint] to go inside building [buildingId].
  void goEnterBuilding(Vector2 doorPoint, {String? buildingId}) {
    target = doorPoint.clone();
    _headingToDoor = true;
    _headingToSeat = false;
    _sitting = false;
    _insideLocationId = buildingId;
    _insideActivity = buildingId == null
        ? ''
        : insideActivitiesFor(buildingId)[random.nextInt(
            insideActivitiesFor(buildingId).length,
          )];
    _action = PedestrianAction.none;
    _actionTime = 0;
    paused = false;
  }

  /// Hurries to [spot] for [seconds], dropping any task that would keep
  /// the walker on the road. Used when a routed ride approaches.
  void dashTo(Vector2 spot, {double seconds = 1.4}) {
    target = spot.clone();
    _headingToDoor = false;
    _headingToSeat = false;
    _sitting = false;
    _insideLocationId = null;
    _insideActivity = '';
    _action = PedestrianAction.none;
    _actionTime = 0;
    paused = false;
    _hurry = max(_hurry, seconds);
  }

  /// Sends the walker to a bench seat to sit down.
  void goSitAt(Vector2 seat, {double facingX = 1}) {
    _seatFacing = facingX >= 0 ? 1 : -1;
    target = seat.clone();
    _headingToSeat = true;
    _sitting = false;
    _headingToDoor = false;
    _action = PedestrianAction.none;
    _actionTime = 0;
    paused = false;
  }

  /// Drops the current task and returns to normal wandering.
  void cancelTask() {
    _headingToDoor = false;
    _headingToSeat = false;
    _sitting = false;
    _insideLocationId = null;
    _insideActivity = '';
    paused = false;
  }

  /// Shows a short self-talk line and plays the talking gesture.
  void startTalking(String line, {double duration = 2.2}) {
    _speech = line;
    _speechTime = duration + 0.6;
    _action = PedestrianAction.talk;
    _actionTime = duration;
    _actFaceX = _facing;
    _dirX = _actFaceX;
    _dirY = 0;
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
  /// Walkers know the ground they stand on: they stay on their current
  /// pavement band and pick a clear spot there, and sometimes (when
  /// [allowCross] is true) cross the road to the paired pavement on the
  /// other side. [isFree] lets the town reject spots inside a tree, lamp,
  /// bench or other solid. They still wait for traffic before crossing (see
  /// TownWorld).
  void pickTarget(
    List<Rect> bands, {
    bool allowCross = true,
    bool Function(Vector2 point)? isFree,
  }) {
    if (bands.isEmpty) return;
    // Find the band the walker is standing on (or nearest one).
    var here = -1;
    for (var i = 0; i < bands.length; i++) {
      final b = bands[i].inflate(10);
      if (position.x >= b.left &&
          position.x <= b.right &&
          position.y >= b.top &&
          position.y <= b.bottom) {
        here = i;
        break;
      }
    }
    if (here < 0) {
      // Off the pavement (for example in the middle of a crossing): head
      // for the nearest pavement, never for a random far-away band.
      var best = double.infinity;
      for (var i = 0; i < bands.length; i++) {
        final b = bands[i];
        final dx = position.x < b.left
            ? b.left - position.x
            : (position.x > b.right ? position.x - b.right : 0.0);
        final dy = position.y < b.top
            ? b.top - position.y
            : (position.y > b.bottom ? position.y - b.bottom : 0.0);
        final d = dx * dx + dy * dy;
        if (d < best) {
          best = d;
          here = i;
        }
      }
    }
    bool clear(Vector2 p) => isFree == null || isFree(p);
    Vector2 spotOn(Rect b, {double? nearX, double? nearY}) {
      // Keep the chosen spot away from the road-facing edges of the band so
      // the walker's feet stay on the pavement while they stand and wait.
      final horizontal = b.width > b.height;
      final marginX = horizontal ? 16.0 : (b.width / 2 - 2).clamp(4.0, 14.0);
      final marginY = horizontal ? (b.height / 2 - 4).clamp(4.0, 14.0) : 16.0;
      for (var attempt = 0; attempt < 12; attempt++) {
        // First keep close to the crossing line; if that spot is blocked
        // (a street mouth, a bench), fall back to any clear spot on the band.
        final wide = attempt >= 8;
        final x = nearX != null && !wide
            ? (nearX + (random.nextDouble() - 0.5) * 60).clamp(
                b.left + marginX,
                b.right - marginX,
              )
            : b.left + marginX + random.nextDouble() * (b.width - 2 * marginX);
        final y = nearY != null && !wide
            ? (nearY + (random.nextDouble() - 0.5) * 60).clamp(
                b.top + marginY,
                b.bottom - marginY,
              )
            : b.top + marginY + random.nextDouble() * (b.height - 2 * marginY);
        final p = Vector2(x.toDouble(), y.toDouble());
        if (p.distanceTo(position) < 50) continue;
        if (clear(p)) return p;
      }
      return Vector2(b.center.dx, b.center.dy);
    }

    if (allowCross &&
        here >= 0 &&
        bands.length >= 2 &&
        random.nextDouble() < 0.22) {
      // Pairs are [north sidewalk, south sidewalk] per highway and
      // [left sidewalk, right sidewalk] per vertical-street segment.
      final partner = bands[here.isEven ? here + 1 : here - 1];
      final horizontal = partner.top != bands[here].top;
      target = horizontal
          ? spotOn(partner, nearX: position.x)
          : spotOn(partner, nearY: position.y);
      return;
    }
    target = spotOn(bands[here]);
  }

  /// Stops walking and settles into a standing pose (used when there is
  /// nowhere to go, e.g. while blocked).
  void waitABeat() {
    target = position.clone();
  }

  /// Eases the umbrella open in rain and stowed when it stops. The hand
  /// raises with the same value, so opening and closing read as natural.
  void _updateUmbrella(double dt) {
    _umbrellaClock += dt;
    final wantOpen = _rain > 0.35 && !_hidden && !_sitting && _hitTime <= 0;
    final target = wantOpen ? 1.0 : 0.0;
    final rate = wantOpen ? 1.6 : 2.2;
    if (_umbrella < target) {
      _umbrella = min(target, _umbrella + dt * rate);
    } else if (_umbrella > target) {
      _umbrella = max(target, _umbrella - dt * rate);
    }
    final tiltTarget = ((_dirX * 0.5) + _wind * 0.6).clamp(-1.0, 1.0);
    _umbrellaTilt += (tiltTarget - _umbrellaTilt) * (dt * 3.5).clamp(0.0, 1.0);
  }

  @override
  void update(double dt) {
    previousPosition.setFrom(position);
    _updateUmbrella(dt);
    _updateFlashlight(dt);
    if (_cooldown > 0) _cooldown = max(0, _cooldown - dt);
    if (_speechTime > 0) _speechTime = max(0, _speechTime - dt);
    if (_hurry > 0) _hurry = max(0, _hurry - dt);

    if (_hitTime > 0) {
      _hitTime = max(0, _hitTime - dt);
      position.x += _knockDir * 130 * dt;
      if (_hitTime <= 0) _needsRespawn = true;
      _stride += (0 - _stride) * (dt * 8).clamp(0.0, 1.0);
      _idle += dt * 2.2;
      super.update(dt);
      return;
    }

    // Visiting a building: stay inside with an activity for a while, then
    // come back out of the same door.
    if (_hidden) {
      _insideTimer -= dt;
      _stride += (0 - _stride) * (dt * 10).clamp(0.0, 1.0);
      _idle += dt * 2.2;
      if (_insideTimer <= 0) {
        _hidden = false;
        _insideLocationId = null;
        _insideActivity = '';
        _needsNewTarget = true;
      }
      super.update(dt);
      return;
    }

    // Sitting on a bench: hold the seated pose, then stand up.
    if (_sitting) {
      _sitTimer -= dt;
      _stride += (0 - _stride) * (dt * 10).clamp(0.0, 1.0);
      _idle += dt * 2.2;
      _speechTime = max(0, _speechTime - dt);
      if (_sitTimer <= 0) {
        _sitting = false;
        _needsNewTarget = true;
      }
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
    if (_hurry > 0 && toTarget.length <= 10) _hurry = 0;
    final moving = !paused && toTarget.length > 10;
    if (moving) {
      final direction = toTarget.normalized();
      // Ease the last few pixels so they do not overshoot their target.
      final speed = currentSpeed;
      final step = speed * dt;
      position += direction * (step > toTarget.length ? toTarget.length : step);
      _dirX = direction.x;
      _dirY = direction.y;
      if (direction.x.abs() > 0.15) {
        _facing = direction.x >= 0 ? 1 : -1;
      }
      _phase += dt * (runner ? 13.5 : 8.4);
    }

    // Reached the door point: step inside and stay for a varied visit.
    if (_headingToDoor && position.distanceTo(target) <= 14) {
      _headingToDoor = false;
      _hidden = true;
      _insideTimer = 7 + random.nextDouble() * 12;
      _stride += (0 - _stride) * (dt * 10).clamp(0.0, 1.0);
      _idle += dt * 2.2;
      super.update(dt);
      return;
    }

    // Reached the bench: sit down.
    if (_headingToSeat && position.distanceTo(target) <= 12) {
      _headingToSeat = false;
      _sitting = true;
      _sitTimer = 6 + random.nextDouble() * 9;
      _facing = _seatFacing;
      _dirX = _facing;
      _dirY = 0;
      _stride = 0;
      _idle += dt * 2.2;
      super.update(dt);
      return;
    }

    final wanted = moving ? 1.0 : 0.0;
    _stride += (wanted - _stride) * (dt * 8).clamp(0.0, 1.0);
    _idle += dt * 2.2 + (moving ? 0 : dt);

    super.update(dt);
  }

  /// Steps inside right away (the walker reached the door court).
  void enterNow() {
    _headingToDoor = false;
    _hidden = true;
    _insideTimer = 7 + random.nextDouble() * 12;
    _stride = 0;
  }

  @override
  void render(Canvas canvas) {
    if (_hidden) return;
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
      sitting: _sitting,
      wave: waveAmount,
      handshake: handshakeAmount,
      phone: phoneAmount,
      stretch: stretchAmount,
      umbrella: _umbrella,
      flashlight: _flashlight,
      shirt: shirt,
      skin: skin,
      hair: hair,
      variant: variant,
    );
    if (_flashlight > 0.02) {
      paintHandFlashlight(
        canvas,
        width: size.x,
        height: size.y,
        facing: _facing,
        amount: _flashlight,
      );
    }
    if (_umbrella > 0.02) {
      paintUmbrella(
        canvas,
        width: size.x,
        height: size.y,
        design: umbrella,
        open: _umbrella,
        tilt: _umbrellaTilt,
        sway: umbrellaSway,
      );
    }
    if (speech.isNotEmpty) _drawSpeechBubble(canvas, speech);
  }

  void _drawSpeechBubble(Canvas canvas, String text) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Color(0xFF2B211B),
          fontSize: 9,
          fontWeight: FontWeight.w600,
          height: 1.1,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 2,
    )..layout(maxWidth: 96);
    final w = tp.width + 10;
    final h = tp.height + 6;
    final cx = size.x / 2;
    // Lift the bubble above the open umbrella so the two never overlap.
    final top = -h - 8 - (_umbrella * 22);
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - w / 2, top, w, h),
      const Radius.circular(6),
    );
    canvas.drawRRect(rect, Paint()..color = const Color(0xFFFDF6EC));
    canvas.drawRRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFF6B5B4C),
    );
    // Little tail pointing to the speaker.
    final tail = Path()
      ..moveTo(cx - 4, top + h)
      ..lineTo(cx + 4, top + h)
      ..lineTo(cx, top + h + 5)
      ..close();
    canvas.drawPath(tail, Paint()..color = const Color(0xFFFDF6EC));
    tp.paint(canvas, Offset(cx - tp.width / 2, top + 3));
  }
}

/// Contextual things a townsperson might do inside [buildingId]. Used when
/// someone decides to visit a building, and shown in their interior line.
const Map<String, List<String>> _insideActivities = {
  'repair': [
    'waiting for a repair',
    'browsing tools',
    'chatting with the mechanic',
  ],
  'bookstore': ['browsing books', 'reading a few pages', 'buying a notebook'],
  'supermarket': [
    'grocery shopping',
    'comparing prices',
    'paying at the counter',
  ],
  'pizzahut': ['ordering a pizza', 'eating a slice', 'chatting with friends'],
  'hospital': [
    'waiting at the clinic',
    'visiting a patient',
    'buying medicine',
  ],
  'restaurant': ['eating a meal', 'ordering food', 'chatting at a table'],
  'laundry': ['doing laundry', 'waiting for a wash', 'folding clothes'],
  'school': [
    'attending class',
    'studying in the library',
    'chatting in the hall',
  ],
  'church': ['praying', 'sitting quietly', 'lighting a candle'],
  'park': ['strolling in the park', 'sitting on a bench', 'watching the birds'],
  'home': ['visiting', 'resting for a moment', 'chatting'],
  'plaza': [
    'strolling around the plaza',
    'sitting by the fountain',
    'meeting friends',
  ],
  'workplace': [
    'ordering coffee',
    'sitting at the café',
    'working on a laptop',
  ],
  'bank': ['depositing money', 'waiting in line', 'talking to the teller'],
  'mall': ['shopping', 'browsing shops', 'trying on clothes'],
  'police': ['filing a report', 'asking for help', 'waiting at the desk'],
  'computer': ['browsing the net', 'printing a document', 'chatting online'],
  'amusement': ['riding rides', 'playing games', 'buying snacks'],
  'beach': ['swimming', 'relaxing on the sand', 'walking by the water'],
  'fishing': ['fishing', 'waiting for a bite', 'resting by the water'],
  'hotel': ['checking in', 'resting in a room', 'asking at the desk'],
};

/// Activities for a building; falls back to a generic list.
List<String> insideActivitiesFor(String buildingId) =>
    _insideActivities[buildingId] ??
    const ['looking around', 'waiting a while', 'chatting'];

/// What a visitor says when the player talks to them inside a building.
String insideMessageFor(String activity) => 'I came in for $activity.';
