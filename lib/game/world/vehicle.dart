import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../player/stick_figure.dart';
import 'map_data.dart';

/// Signal phase at one highway × cross-street junction.
enum LightPhase { green, yellow, red }

/// What a vehicle needs from the town: signal phases, crosswalk
/// occupancy (player on the zebra) and the gap to the vehicle ahead.
/// Implemented by TownWorld; kept as an interface so this file has no
/// import cycle back into town_world.dart.
abstract class TrafficHost {
  LightPhase phaseAtJunction(int index);
  bool crossingBlocked(int index);

  /// Distance from the vehicle's front bumper to the nearest pedestrian
  /// or player ahead in its lane (null when the lane ahead is clear).
  /// Wanderers stick to sidewalks, so this only fires for genuine
  /// jaywalking/crossing — never a town-wide freeze.
  double? pedestrianAhead(VehicleComponent self);

  /// Bumper gap to the nearest vehicle ahead in the same lane.
  double? gapAhead(VehicleComponent self);

  /// Speed of that vehicle ahead (for smooth following).
  double? speedAhead(VehicleComponent self);
}

/// Town-wide signal timing. Each junction runs green → yellow → red on
/// a shared period with a staggered offset, so lights don't flip together.
class TrafficSystem {
  static const double period = 12.0;
  static const double greenT = 7.0;
  static const double yellowT = 1.5;

  final List<double> offsets;
  double t = 0;

  TrafficSystem({List<double>? offsets})
    : offsets = offsets ?? const [0.0, 3.0, 6.0, 9.0];

  void update(double dt) {
    t += dt;
  }

  LightPhase phaseAt(int junction) {
    final local = (t + offsets[junction % offsets.length]) % period;
    if (local < greenT) return LightPhase.green;
    if (local < greenT + yellowT) return LightPhase.yellow;
    return LightPhase.red;
  }
}

enum VehicleKind { car, bicycle }

/// A car or bicycle cruising its highway lane. Stops for red/yellow
/// signals, for the player on the crosswalk, and for the vehicle ahead;
/// wraps around the world edges. Never blocks the player physically
/// (roads stay walkable) — the stop behavior is the interaction.
class VehicleComponent extends PositionComponent {
  final TrafficHost host;
  final VehicleKind kind;
  final double highwayTop;
  final int junction;
  final int dir; // +1 eastbound, -1 westbound.
  final double cruiseSpeed;
  final Color color;

  double speed = 0;

  VehicleComponent({
    required this.host,
    required this.kind,
    required this.highwayTop,
    required this.junction,
    required this.dir,
    required Vector2 spawn,
    required this.cruiseSpeed,
    required this.color,
  }) : super(
         position: spawn.clone(),
         size: kind == VehicleKind.car ? Vector2(120, 52) : Vector2(76, 22),
         anchor: Anchor.center,
         priority: 50,
       ) {
    // Stagger rolling starts so traffic doesn't launch as one convoy.
    speed = cruiseSpeed * (0.4 + 0.6 * _kRandom.nextDouble());
  }

  static final Random _kRandom = Random();

  double get halfLen => size.x / 2;

  double get _accel => kind == VehicleKind.car ? 170 : 95;
  double get _brake => kind == VehicleKind.car ? 400 : 260;

  @override
  void update(double dt) {
    super.update(dt);

    var target = cruiseSpeed;
    double? holdAt; // max forward step: stop lines and people cap motion.

    // 0. Pedestrian / player in this lane ahead: halt before reaching
    // them, then roll again once the lane is clear.
    final pedDist = host.pedestrianAhead(this);
    if (pedDist != null && pedDist < 300) {
      target = 0;
      holdAt = pedDist - 24;
    }

    // 1. Signal + crosswalk: must halt behind the stop line.
    final stopX = stopLineX(dir);
    final frontX = position.x + dir * halfLen;
    final distToLine = (stopX - frontX) * dir;
    final blocked =
        host.phaseAtJunction(junction) != LightPhase.green ||
        host.crossingBlocked(junction);
    if (blocked && distToLine > -12 && distToLine < 300) {
      target = 0;
    }

    // 2. Car following: match the leader's speed, full stop when close.
    final gap = host.gapAhead(this);
    if (gap != null && gap < 220) {
      target = min(target, host.speedAhead(this) ?? 0);
      if (gap < 90) target = 0;
    }

    // 3. Ease toward target, then roll. Never cross a stop line or a
    // person: both cap the forward step.
    if (target < speed) {
      speed = max(0.0, speed - _brake * dt);
    } else {
      speed = min(target, speed + _accel * dt);
    }
    var step = dir * speed * dt;
    double? cap;
    if (target == 0 && blocked && distToLine > -12 && distToLine < 300) {
      cap = distToLine - 6;
    }
    if (holdAt != null && (cap == null || holdAt < cap)) cap = holdAt;
    if (cap != null) {
      if (step * dir > cap) {
        step = dir * max(0.0, cap);
        if (cap <= 0) speed = 0;
      }
    }
    position.x += step;

    // Wrap around the world edges.
    if (dir > 0 && position.x - halfLen > kWorldWidth + 80) {
      position.x = -halfLen - 80;
    } else if (dir < 0 && position.x + halfLen < -80) {
      position.x = kWorldWidth + halfLen + 80;
    }
  }

  @override
  void render(Canvas canvas) {
    // Mirror westbound so the front always points at travel direction.
    canvas.save();
    if (dir < 0) {
      canvas.translate(size.x, 0);
      canvas.scale(-1, 1);
    }
    if (kind == VehicleKind.car) {
      _renderCar(canvas, size.x, size.y);
    } else {
      _renderBicycle(canvas, size.x, size.y);
    }
    canvas.restore();
  }

  void _renderCar(Canvas canvas, double w, double h) {
    // Wheels.
    final wheel = Paint()..color = const Color(0xFF1F1A17);
    for (final wx in [w * 0.22, w * 0.78]) {
      for (final wy in [-4.0, h - 6.0]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(wx - 13, wy, 26, 10),
            const Radius.circular(4),
          ),
          wheel,
        );
      }
    }
    // Body.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, w, h),
        const Radius.circular(13),
      ),
      Paint()..color = color,
    );
    // Roof + windshield.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.3, 7, w * 0.34, h - 14),
        const Radius.circular(7),
      ),
      Paint()..color = const Color(0xFF2B3B4E).withValues(alpha: 0.85),
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.62, 9, 10, h - 18),
      Paint()..color = const Color(0xFFA8DADC).withValues(alpha: 0.9),
    );
    // Headlights + taillights.
    final lamp = Paint()..color = const Color(0xFFFFF3D6);
    canvas.drawCircle(Offset(w - 4, 10), 4, lamp);
    canvas.drawCircle(Offset(w - 4, h - 10), 4, lamp);
    final tail = Paint()..color = const Color(0xFFC0392B);
    canvas.drawCircle(const Offset(4, 10), 3.5, tail);
    canvas.drawCircle(Offset(4, h - 10), 3.5, tail);
  }

  void _renderBicycle(Canvas canvas, double w, double h) {
    final cy = h / 2;
    const ink = Color(0xFF1F1A17);

    // Key points of the bike (side view, front wheel on the right).
    final rearHub = Offset(13, cy);
    final frontHub = Offset(w - 13, cy);
    final bb = Offset(w * 0.45, cy + 3.0);
    final seatJoint = Offset(w * 0.35, cy - 12.0);
    final headTop = Offset(w * 0.76, cy - 9.0);
    final headBottom = Offset(w * 0.78, cy - 3.0);
    final barTop = Offset(w * 0.75, cy - 16.0);
    final grip = Offset(w * 0.87, cy - 16.0);
    final hip = Offset(w * 0.36, cy - 15.5);
    final shoulder = Offset(w * 0.53, cy - 34.0);
    final headC = Offset(w * 0.60, cy - 43.5);

    void limb(List<Offset> pts, Color c, double width) {
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = width + 2.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    void sneaker(Offset at, Color sole, Color upper) {
      final body = RRect.fromRectAndRadius(
        Rect.fromCenter(center: at, width: 8.4, height: 4.4),
        const Radius.circular(2.0),
      );
      canvas.drawRRect(
        body,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );
      canvas.drawRRect(body, Paint()..color = upper);
      canvas.drawLine(
        Offset(at.dx - 3.4, at.dy + 1.4),
        Offset(at.dx + 3.4, at.dy + 1.4),
        Paint()
          ..color = sole
          ..strokeWidth = 1.2
          ..strokeCap = StrokeCap.round,
      );
    }

    final jacket = kPlayerJacketColor;
    final jacketDark = Color.lerp(jacket, ink, 0.32)!;
    final pants = const Color(0xFF3B5B80);
    final pantsDark = Color.lerp(pants, ink, 0.3)!;
    const hoodie = Color(0xFFF4EFE6);
    const skin = Color(0xFFF7CDAE);
    const hair = Color(0xFF3A2A23);

    // ---- Far arm (behind the frame and torso) ------------------------------
    final farElbow = Offset(w * 0.64, cy - 26.0);
    limb(
      [shoulder, farElbow, Offset(grip.dx - 3, grip.dy + 2)],
      jacketDark,
      4.0,
    );
    canvas.drawCircle(
      Offset(grip.dx - 3, grip.dy + 2),
      2.0,
      Paint()..color = skin,
    );

    // ---- Far leg (darker jeans, foot on the high pedal) ---------------------
    final farKnee = Offset(w * 0.52, cy - 11.0);
    final farAnkle = Offset(bb.dx - 4.0, bb.dy - 4.0);
    limb([hip, farKnee, farAnkle], pantsDark, 5.6);
    sneaker(farAnkle + const Offset(1.0, 1.4), hoodie, pantsDark);

    // ---- Wheels ------------------------------------------------------------
    final wheel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = ink;
    final spoke = Paint()
      ..color = ink.withValues(alpha: 0.35)
      ..strokeWidth = 1.0;
    for (final hub in [rearHub, frontHub]) {
      canvas.drawCircle(hub, 8.6, wheel);
      canvas.drawLine(
        hub - const Offset(5.6, 0),
        hub + const Offset(5.6, 0),
        spoke,
      );
      canvas.drawLine(
        hub - const Offset(0, 5.6),
        hub + const Offset(0, 5.6),
        spoke,
      );
      canvas.drawCircle(hub, 2.0, Paint()..color = ink);
    }

    // ---- Frame -------------------------------------------------------------
    final frame = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..color = color;
    final frameInk = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round
      ..color = ink;
    for (final seg in [
      [rearHub, seatJoint],
      [rearHub, bb],
      [bb, seatJoint],
      [seatJoint, headTop],
      [bb, headTop],
      [headBottom, frontHub],
    ]) {
      canvas.drawLine(seg[0], seg[1], frameInk);
    }
    for (final seg in [
      [rearHub, seatJoint],
      [rearHub, bb],
      [bb, seatJoint],
      [seatJoint, headTop],
      [bb, headTop],
      [headBottom, frontHub],
    ]) {
      canvas.drawLine(seg[0], seg[1], frame);
    }
    // Stem, handlebar and saddle.
    canvas.drawLine(headTop, barTop, frameInk);
    canvas.drawLine(headTop, barTop, frame);
    canvas.drawLine(
      barTop,
      grip,
      Paint()
        ..color = ink
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(grip, 1.6, Paint()..color = ink);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: seatJoint + const Offset(-0.5, -1.6),
          width: 12.0,
          height: 3.6,
        ),
        const Radius.circular(1.8),
      ),
      Paint()..color = ink,
    );
    // Chainring and pedals.
    canvas.drawCircle(
      bb,
      2.8,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
    final nearPedal = Offset(bb.dx + 3.0, bb.dy + 4.2);
    final farPedal = Offset(bb.dx - 4.0, bb.dy - 4.2);
    canvas.drawLine(
      bb,
      nearPedal,
      Paint()
        ..color = ink
        ..strokeWidth = 1.4,
    );
    canvas.drawLine(
      bb,
      farPedal,
      Paint()
        ..color = ink
        ..strokeWidth = 1.4,
    );

    // ---- Near leg (bright jeans, foot on the low pedal) ---------------------
    final nearKnee = Offset(w * 0.56, cy - 8.0);
    final nearAnkle = Offset(nearPedal.dx, nearPedal.dy - 1.4);
    limb([hip, nearKnee, nearAnkle], pants, 5.8);
    // Rolled cuff and sneaker.
    canvas.drawLine(
      Offset(nearAnkle.dx - 2.4, nearAnkle.dy - 2.0),
      Offset(nearAnkle.dx + 2.4, nearAnkle.dy - 2.0),
      Paint()
        ..color = Color.lerp(pants, Colors.white, 0.4)!
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );
    sneaker(
      nearAnkle + const Offset(1.4, 2.0),
      hoodie,
      const Color(0xFF2E5EA8),
    );

    // ---- Backpack on the rider's back ---------------------------------------
    final torsoAngle = atan2(shoulder.dx - hip.dx, hip.dy - shoulder.dy);
    canvas.save();
    canvas.translate(hip.dx, hip.dy);
    canvas.rotate(torsoAngle);
    final bag = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(-5.6, -10.5), width: 9.6, height: 15.0),
      const Radius.circular(3.0),
    );
    canvas.drawRRect(bag, Paint()..color = const Color(0xFF2C2826));
    canvas.drawRRect(
      bag,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: const Offset(-5.2, -7.5),
          width: 5.6,
          height: 5.6,
        ),
        const Radius.circular(1.6),
      ),
      Paint()..color = const Color(0xFF3E3833),
    );
    canvas.restore();

    // ---- Torso leaning forward over the frame -------------------------------
    limb([hip, shoulder], jacket, 8.2);
    // Hoodie collar at the chest.
    canvas.save();
    canvas.translate(shoulder.dx - 1.0, shoulder.dy + 3.2);
    canvas.rotate(torsoAngle);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 6.0, height: 4.2),
        const Radius.circular(2.0),
      ),
      Paint()..color = hoodie,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 6.0, height: 4.2),
        const Radius.circular(2.0),
      ),
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.restore();

    // ---- Head (chibi side profile, facing forward) --------------------------
    // Hair mass behind the face.
    canvas.drawCircle(headC, 8.8, Paint()..color = hair);
    canvas.drawCircle(
      headC,
      8.8,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
    // Spiky fringe along the top.
    final fringe = Path()
      ..moveTo(headC.dx - 7.8, headC.dy - 2.4)
      ..lineTo(headC.dx - 6.4, headC.dy - 7.0)
      ..lineTo(headC.dx - 3.4, headC.dy - 5.6)
      ..lineTo(headC.dx - 2.4, headC.dy - 9.4)
      ..lineTo(headC.dx + 0.6, headC.dy - 6.6)
      ..lineTo(headC.dx + 2.6, headC.dy - 9.0)
      ..lineTo(headC.dx + 4.0, headC.dy - 5.2)
      ..lineTo(headC.dx + 6.8, headC.dy - 6.0)
      ..lineTo(headC.dx + 6.4, headC.dy - 1.4)
      ..close();
    canvas.drawPath(fringe, Paint()..color = hair);
    // Face in front (lower-right) of the head.
    final face = headC + const Offset(1.8, 1.9);
    canvas.drawCircle(face, 6.4, Paint()..color = skin);
    canvas.drawCircle(
      face,
      6.4,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
    // Bangs over the forehead.
    final bangs = Path()
      ..moveTo(headC.dx - 5.2, headC.dy - 3.0)
      ..quadraticBezierTo(
        headC.dx - 1.0,
        headC.dy - 1.2,
        headC.dx + 5.6,
        headC.dy - 3.6,
      )
      ..quadraticBezierTo(
        headC.dx + 4.0,
        headC.dy + 0.4,
        headC.dx + 2.8,
        headC.dy - 0.4,
      )
      ..quadraticBezierTo(
        headC.dx + 0.8,
        headC.dy + 1.0,
        headC.dx - 1.6,
        headC.dy - 0.6,
      )
      ..quadraticBezierTo(
        headC.dx - 4.0,
        headC.dy + 0.6,
        headC.dx - 5.2,
        headC.dy - 3.0,
      )
      ..close();
    canvas.drawPath(bangs, Paint()..color = hair);
    canvas.drawPath(
      bangs,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );
    // Eye, brow and smile.
    canvas.drawOval(
      Rect.fromCenter(
        center: headC + const Offset(4.4, 2.2),
        width: 2.8,
        height: 3.6,
      ),
      Paint()..color = const Color(0xFF5C3722),
    );
    canvas.drawCircle(
      headC + const Offset(5.0, 1.3),
      0.8,
      Paint()..color = Colors.white,
    );
    canvas.drawLine(
      headC + const Offset(2.6, -0.2),
      headC + const Offset(6.0, -0.6),
      Paint()
        ..color = hair
        ..strokeWidth = 1.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: headC + const Offset(4.6, 4.0),
        width: 3.6,
        height: 2.8,
      ),
      0.12,
      2.2,
      false,
      Paint()
        ..color = const Color(0xFF7A3E2E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      headC + const Offset(1.6, 3.8),
      1.3,
      Paint()..color = const Color(0x55FF6B6B),
    );

    // ---- Near arm (front jacket sleeve) reaching the handlebar --------------
    final nearElbow = Offset(w * 0.66, cy - 23.0);
    final nearHand = Offset(grip.dx - 1.0, grip.dy + 1.0);
    limb([shoulder, nearElbow, nearHand], jacket, 4.4);
    canvas.drawCircle(nearHand, 2.2, Paint()..color = skin);
    canvas.drawCircle(
      nearHand,
      2.2,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );
  }
}

/// A car or bicycle cruising one of the north-south streets.
///
/// Vertical traffic is deliberately sparse next to the highway fleet, and
/// it yields at every crossing it reaches: it waits for a red highway
/// signal where there is one, and otherwise only pulls through when the
/// junction is clear of highway traffic.
class CrossStreetVehicle extends VehicleComponent {
  /// Left edge of the north-south street this vehicle drives on.
  final double streetLeft;

  /// Whether junction [junction] is currently unsafe to enter.
  final bool Function(int junction)? junctionBlocked;

  /// Distance to the player when they stand in this lane ahead, or null
  /// when the lane is clear. Vertical traffic halts for them just like the
  /// highway cars do.
  final double? Function(CrossStreetVehicle self)? playerAhead;

  CrossStreetVehicle({
    required super.host,
    required super.kind,
    required this.streetLeft,
    required super.dir,
    required super.spawn,
    required super.cruiseSpeed,
    required super.color,
    this.junctionBlocked,
    this.playerAhead,
    // Highway fields are unused on a vertical vehicle, but the shared
    // kind/speed/collision plumbing lives on the base class.
  }) : super(highwayTop: -1, junction: 0) {
    size = kind == VehicleKind.car ? Vector2(52, 120) : Vector2(22, 76);
  }

  @override
  double get halfLen => size.y / 2;

  @override
  void update(double dt) {
    var target = cruiseSpeed;
    double? cap;

    final frontY = position.y + dir * halfLen;

    // Nearest crossing ahead: stop at its line while it is not safe.
    int? junction;
    double? stopDistance;
    for (var j = 0; j < kHighwayTops.length; j++) {
      final top = kHighwayTops[j];
      final lineY = dir > 0 ? top - 46 : top + kHighwayHeight + 46;
      final distance = (lineY - frontY) * dir;
      if (distance > -12 &&
          distance < 320 &&
          (stopDistance == null || distance < stopDistance)) {
        stopDistance = distance;
        junction = j;
      }
    }
    if (junction != null && (junctionBlocked?.call(junction) ?? false)) {
      target = 0;
      cap = stopDistance! - 6;
    }

    final personDistance = playerAhead?.call(this);
    if (personDistance != null) {
      target = 0;
      final holdAt = personDistance - 24;
      if (cap == null || holdAt < cap) cap = holdAt;
    }

    if (target < speed) {
      speed = max(0.0, speed - _brake * dt);
    } else {
      speed = min(target, speed + _accel * dt);
    }
    var step = dir * speed * dt;
    if (cap != null && step * dir > cap) {
      step = dir * max(0.0, cap);
      if (cap <= 0) speed = 0;
    }
    position.y += step;

    // Wrap around the top and bottom edges.
    if (dir > 0 && position.y - halfLen > kWorldHeight + 80) {
      position.y = -halfLen - 80;
    } else if (dir < 0 && position.y + halfLen < -80) {
      position.y = kWorldHeight + halfLen + 80;
    }
  }

  @override
  void render(Canvas canvas) {
    final length = kind == VehicleKind.car ? 120.0 : 76.0;
    final width = kind == VehicleKind.car ? 52.0 : 22.0;
    canvas.save();
    canvas.translate(size.x / 2, size.y / 2);
    // Local +x maps onto the direction of travel.
    canvas.rotate(dir > 0 ? pi / 2 : -pi / 2);
    canvas.translate(-length / 2, -width / 2);
    if (kind == VehicleKind.car) {
      _renderCar(canvas, length, width);
    } else {
      _renderBicycle(canvas, length, width);
    }
    canvas.restore();
  }
}

/// A signal pole at one junction corner. Purely visual (non-solid);
/// the phase comes from the host's traffic system.
class TrafficLightProp extends PositionComponent {
  final TrafficHost host;
  final int junction;

  TrafficLightProp({
    required this.host,
    required this.junction,
    required Vector2 at,
  }) : super(
         position: at.clone(),
         size: Vector2(20, 76),
         anchor: Anchor.bottomCenter,
         priority: 55,
       );

  @override
  void render(Canvas canvas) {
    final phase = host.phaseAtJunction(junction);
    // Pole.
    canvas.drawRect(
      Rect.fromLTWH(size.x / 2 - 3, 18, 6, size.y - 18),
      Paint()..color = const Color(0xFF4A4A4A),
    );
    // Head box.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.x, 34),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF1F1A17),
    );
    // Lamps: red on top, yellow middle, green bottom.
    final lamps = [LightPhase.red, LightPhase.yellow, LightPhase.green];
    for (var i = 0; i < 3; i++) {
      final on = phase == lamps[i];
      final c = switch (lamps[i]) {
        LightPhase.red => const Color(0xFFE06666),
        LightPhase.yellow => const Color(0xFFFFD966),
        LightPhase.green => const Color(0xFF6AA84F),
      };
      canvas.drawCircle(
        Offset(size.x / 2, 6 + i * 11),
        4.5,
        Paint()..color = on ? c : c.withValues(alpha: 0.25),
      );
    }
    if (phase == LightPhase.green) {
      canvas.drawCircle(
        Offset(size.x / 2, 28),
        7,
        Paint()..color = const Color(0xFF6AA84F).withValues(alpha: 0.3),
      );
    }
  }
}
