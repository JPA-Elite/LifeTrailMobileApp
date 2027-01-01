import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/material.dart' hide DayPeriod;

import '../../models/game_time.dart';
import '../../models/location_dialogue.dart';
import '../player/stick_figure.dart';
import '../systems/transport_system.dart';
import '../weather.dart';
import '../world/entrance_gate.dart';
import '../world/fountain_plaza.dart';
import '../world/helper_npc.dart';
import '../world/interior_data.dart';
import '../world/interior_theme.dart';
import '../world/interior_world.dart';
import '../world/map_data.dart';
import '../world/pedestrian.dart';
import '../world/town_world.dart';
import '../world/umbrella.dart';
import '../world/vehicle.dart';

part 'first_person_geometry.dart';
part 'first_person_architecture.dart';
part 'first_person_lots.dart';
part 'first_person_props.dart';
part 'first_person_vehicles.dart';
part 'first_person_interior.dart';
part 'first_person_interior_decor.dart';
part 'first_person_interior_atmos.dart';
part 'first_person_interior_walls.dart';
part 'first_person_interior_overlay.dart';
part 'first_person_interior_heroes.dart';
part 'first_person_rides.dart';
part 'first_person_arms.dart';

/// Which side of the outer town border the player collided with.
enum WorldBorderSide { north, south, west, east }

/// First-person renderer: draws the active scene from the player's eyes
/// instead of the top-down map.
///
/// The town and the building interiors are still simulated on the same 2D
/// plane. This view puts a camera at the player's head height (eye height
/// 62 world units), looking along [yaw] (0 = north/up on the map), and
/// projects the same data into a painter's-algorithm 3D view: sky, ground
/// plane, building blocks with doors/windows/signs, room walls and
/// furniture, street props, people, vehicles and gates. Movement, solid
/// collision and interactions are untouched: only the picture changes.
class FirstPersonView {
  void render(
    Canvas canvas, {
    required Size screen,
    required Vector2 player,
    required double yaw,
    required double pitch,
    required double time,
    required DayPeriod period,
    TownWeather weather = TownWeather.sunny,
    double zoom = 1.0,
    double hail = 0,
    double umbrella = 0,
    RideViewData? ride,
    TownWorld? town,
    InteriorWorld? interior,
    HelperNpc? helper,
    double collapse = 0,
  }) {
    if (screen.width <= 0 || screen.height <= 0) return;
    final focal =
        math.max(screen.width, screen.height) * 0.62 * zoom.clamp(0.7, 2.2);
    final c = collapse.clamp(0.0, 1.0);
    if (interior != null) {
      final cam = _walkCam(
        player,
        yaw,
        pitch + 0.10 * c,
        focal,
        screen,
        eyeZ: _eyeZ - 55.0 * c,
      );
      final f = _frameFor(cam, screen, time, period, weather);
      _beginCollapseView(canvas, screen, c);
      _renderInterior(canvas, f, interior, helper: helper, town: town);
      _endCollapseView(canvas, c);
      if (umbrella > 0.001 && c < 0.05) {
        _paintFirstPersonUmbrellaTip(
          canvas,
          screen,
          time: time,
          open: umbrella,
        );
      }
      if (c > 0.001) _paintCollapseEyelids(canvas, screen, c);
      return;
    }
    if (town != null && ride != null) {
      // Seated passenger: the camera rides at the passenger seat, looks
      // along the vehicle's direction of travel, and renders the same live
      // town as on foot (skipping the vehicle's own outside model). The
      // cabin is drawn over it, with the window openings left clear.
      final speedRatio = (ride.speed / 150.0).clamp(0.0, 1.3).toDouble();
      final moving = speedRatio > 0.02;
      final bob = moving
          ? math.sin(time * (5.2 + speedRatio * 4.2)) *
                (0.10 + speedRatio * 0.34)
          : 0.0;
      final sway = moving
          ? math.sin(time * 1.6 + (ride.crossStreet ? 1.3 : 0.0)) *
                speedRatio *
                0.22
          : 0.0;
      final heading = ride.headingYaw;
      // [yaw] carries the vehicle heading plus any head turn inside the
      // cabin, so the passenger can look around from the seat.
      final cam = _Cam(
        x: ride.cameraPoint.x + math.cos(heading) * sway,
        y: ride.cameraPoint.y + math.sin(heading) * sway,
        yaw: yaw,
        pitch: pitch,
        focal: focal,
        cx: screen.width / 2,
        horizon: screen.height / 2,
        eyeZ: ride.eyeHeight + bob,
      );
      final f = _frameFor(cam, screen, time, period, weather);
      _renderTown(canvas, f, town, skipVehicle: ride.vehicle);
      _paintRideCabin(canvas, f, ride);
      return;
    }
    if (town != null) {
      final cam = _walkCam(
        player,
        yaw,
        pitch + 0.10 * c,
        focal,
        screen,
        eyeZ: _eyeZ - 55.0 * c,
      );
      final f = _frameFor(cam, screen, time, period, weather);
      _beginCollapseView(canvas, screen, c);
      _renderTown(canvas, f, town, helper: helper);
      _endCollapseView(canvas, c);
      if (umbrella > 0.001 && c < 0.05) {
        _paintFirstPersonUmbrellaTip(
          canvas,
          screen,
          time: time,
          open: umbrella,
        );
      }
      // Arms stay hidden during normal first-person play; only a hail
      // raises the right arm into view.
      if (hail > 0.001 && c < 0.05) {
        _paintFirstPersonHailArm(canvas, screen, time: time, hail: hail);
      }
      if (c > 0.001) _paintCollapseEyelids(canvas, screen, c);
    }
  }

  _Cam _walkCam(
    Vector2 eye,
    double yaw,
    double pitch,
    double focal,
    Size screen, {
    double eyeZ = _eyeZ,
  }) => _Cam(
    x: eye.x,
    y: eye.y,
    yaw: yaw,
    pitch: pitch,
    focal: focal,
    cx: screen.width / 2,
    horizon: screen.height / 2,
    eyeZ: eyeZ,
  );

  _Frame _frameFor(
    _Cam cam,
    Size screen,
    double time,
    DayPeriod period,
    TownWeather weather,
  ) => _Frame(
    cam: cam,
    screen: screen,
    time: time,
    period: period,
    weather: weather,
    borderRipples: _borderRipples,
  );

  /// Water ripples shown where the player pushed against the invisible
  /// outer border. Empty while the player is away from the border, so the
  /// barrier stays completely invisible until a real collision happens.
  final List<_BorderRipple> _borderRipples = [];

  /// Last frame time the player touched the border, used to tell a first
  /// touch from a held push.
  double _lastBorderTouchTime = double.negativeInfinity;
  double _lastBorderRippleTime = double.negativeInfinity;
  int _borderRippleSerial = 0;

  /// Minimum gap between ripple waves while the player keeps pushing, so a
  /// held stick makes gentle repeats instead of a pile of overlapping rings.
  static const double _rippleTriggerInterval = 0.65;
  static const int _maxBorderRipples = 6;

  /// Reports a real collision with the invisible town border. [side] is the
  /// border hit and [along] is the player's coordinate along it (map x for
  /// north/south, map y for west/east). The ripple centers exactly there.
  void borderContact({
    required double time,
    required WorldBorderSide side,
    required double along,
  }) {
    final pushing = time - _lastBorderTouchTime < 0.16;
    _lastBorderTouchTime = time;
    if (time - _lastBorderRippleTime < _rippleTriggerInterval) return;
    _lastBorderRippleTime = time;
    // A held push gives smaller follow-up ripples than the first contact.
    final strength = pushing ? 0.52 : 1.0;
    _borderRipples.add(
      _BorderRipple(
        side: side,
        along: along,
        start: time,
        // Follow-up ripples fade a little sooner so two held-push waves never
        // pile into a crowd of rings.
        duration: pushing
            ? _borderRippleDuration * 0.75
            : _borderRippleDuration,
        strength: strength,
        seed: _borderRippleSerial++,
      ),
    );
    while (_borderRipples.length > _maxBorderRipples) {
      _borderRipples.removeAt(0);
    }
  }

  /// Drops any ripple still fading, for example when changing scenes.
  void clearBorderRipples() {
    _borderRipples.clear();
    _lastBorderTouchTime = double.negativeInfinity;
    _lastBorderRippleTime = double.negativeInfinity;
  }

  /// Cuts the flashlight pool out of the night darkening layer, in the
  /// first-person view. Drawn with [BlendMode.dstOut] on the tint layer so
  /// the real environment shows through only where the beam lands: a bright
  /// pool ahead of the player with a narrow cone coming from the hand.
  void paintFlashlightCutout(Canvas canvas, Size screen, double amount) {
    final t = amount.clamp(0.0, 1.0).toDouble();
    if (t <= 0.01 || screen.width <= 0 || screen.height <= 0) return;
    final w = screen.width;
    final h = screen.height;
    // Main beam pool: an upright ellipse slightly below the horizon, where
    // the torch points ahead of the player.
    _paintLightEllipse(
      canvas,
      center: Offset(w * 0.5, h * 0.58),
      rx: w * 0.34,
      ry: h * 0.32,
      amount: t,
    );
  }

  /// Soft elliptical light hole erased from the night layer. White near the
  /// centre (full cut), fading to clear at the edge.
  void _paintLightEllipse(
    Canvas canvas, {
    required Offset center,
    required double rx,
    required double ry,
    required double amount,
  }) {
    if (rx <= 0 || ry <= 0 || amount <= 0.01) return;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1.0, ry / rx);
    final rect = Rect.fromCircle(center: Offset.zero, radius: rx);
    canvas.drawCircle(
      Offset.zero,
      rx,
      Paint()
        ..blendMode = BlendMode.dstOut
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: amount),
            Colors.white.withValues(alpha: 0.92 * amount),
            Colors.white.withValues(alpha: 0.45 * amount),
            Colors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.42, 0.72, 1.0],
        ).createShader(rect),
    );
    canvas.restore();
  }

  /// Draws the player's hand torch over the first-person view. Called on top
  /// of the night darkening layer, after the light hole is cut out.
  void paintFlashlightOverlay(Canvas canvas, Size screen, double amount) {
    final t = amount.clamp(0.0, 1.0).toDouble();
    if (t <= 0.01 || screen.width <= 0 || screen.height <= 0) return;
    final w = screen.width;
    final h = screen.height;
    // Visible hand torch at the lower centre-right, pointing into the view.
    final lens = Offset(w * 0.56, h * 0.78);
    final grip = Offset(w * 0.61, h * 0.90);
    final hand = Offset(w * 0.65, h * 1.0);
    final barrel = Paint()
      ..color = const Color(0xFF23272D)
      ..strokeWidth = math.max(5.0, h * 0.016)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(grip, lens, barrel);
    canvas.drawLine(
      grip,
      Offset(lens.dx + (grip.dx - lens.dx) * 0.16, lens.dy + (grip.dy - lens.dy) * 0.16),
      Paint()
        ..color = const Color(0xFF3A4047)
        ..strokeWidth = barrel.strokeWidth * 1.25
        ..strokeCap = StrokeCap.round,
    );
    final arm = Paint()
      ..color = kPlayerJacketColor
      ..strokeWidth = math.max(9.0, h * 0.030)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(hand, grip, arm);
    canvas.drawCircle(
      lens,
      math.max(6.0, h * 0.020),
      Paint()
        ..color = const Color(0xFFFFF7D6)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, math.max(2.0, h * 0.012)),
    );
    canvas.drawCircle(
      lens,
      math.max(3.0, h * 0.010),
      Paint()..color = const Color(0xFFFFFFFF),
    );
  }

  /// Closest the first-person eye may come to a wall, gate pillar, tower or
  /// room boundary. Kept just above [_Cam.near] so the structure in front of
  /// the player is never clipped away or skipped by the camera side test.
  static const double cameraClearance = 16;

  /// Eye position for the first-person camera at [player], pushed out of the
  /// nearby structures that can reach within camera clearance of the body:
  /// the church tower that stands proud of its wall, gate pillars, building
  /// walls when the body is squeezed, and the room boundary across the exit
  /// doorway. The body keeps its own feet collision; only the view moves.
  Vector2 eyePosition(
    Vector2 player, {
    TownWorld? town,
    InteriorWorld? interior,
  }) {
    final eye = player.clone();
    final blockers = interior != null
        ? _interiorCameraBlockers(interior)
        : town != null
        ? _townCameraBlockers(town)
        : const <_CamBlocker>[];
    _pushEyeOut(eye, blockers);
    return eye;
  }
}

/// A structure footprint the first-person eye keeps away from. The eye must
/// stay at least [clearance] from [rect]; pushes use a rounded-corner outline,
/// so sliding past a corner is smooth and the camera never snaps.
class _CamBlocker {
  const _CamBlocker(
    this.rect, [
    this.clearance = FirstPersonView.cameraClearance,
  ]);

  final Rect rect;
  final double clearance;
}

List<_CamBlocker> _townCameraBlockers(TownWorld town) {
  final out = <_CamBlocker>[];
  for (final b in town.buildings) {
    final loc = b.location;
    out.add(_CamBlocker(Rect.fromLTWH(loc.x, loc.y, loc.w, loc.h)));
    if (loc.id == 'church') {
      // The 3D front tower stands proud of the church wall. Its blocker
      // starts on the line where the feet stop (18 in front of the wall) and
      // its clearance reaches camera clearance in front of the tower face:
      // the eye stays on the street side of the tower and never slips inside
      // the tower volume or around its front corners.
      const standoff = 18.0;
      final wall = loc.y + loc.h;
      final cx = loc.x + loc.w / 2;
      out.add(
        _CamBlocker(
          Rect.fromLTRB(
            cx - churchTowerHalfWidth,
            wall,
            cx + churchTowerHalfWidth,
            wall + standoff,
          ),
          FirstPersonView.cameraClearance + churchTowerDepth - standoff,
        ),
      );
    }
  }
  for (final gate in town.gates) {
    out.addAll(_gatePillarBlockers(gate));
  }
  return out;
}

List<_CamBlocker> _gatePillarBlockers(EntranceGate gate) {
  const offset = EntranceGate.openHalf + EntranceGate.pillarW / 2 + 1;
  const half = EntranceGate.pillarW / 2;
  return [
    for (final side in const [-1.0, 1.0])
      if (gate.doorOnLeft)
        _CamBlocker(
          Rect.fromLTRB(
            gate.doorX - half,
            gate.gateY + side * offset - half,
            gate.doorX + half,
            gate.gateY + side * offset + half,
          ),
        )
      else
        _CamBlocker(
          Rect.fromLTRB(
            gate.doorX + side * offset - half,
            gate.gateY - half,
            gate.doorX + side * offset + half,
            gate.gateY + half,
          ),
        ),
  ];
}

List<_CamBlocker> _interiorCameraBlockers(InteriorWorld room) {
  final layout = room.layout;
  final w = layout.width;
  final h = layout.height;
  const thick = InteriorWorld.wallThickness;
  return [
    _CamBlocker(Rect.fromLTWH(0, 0, w, thick)),
    _CamBlocker(Rect.fromLTWH(0, 0, thick, h)),
    _CamBlocker(Rect.fromLTWH(w - thick, 0, thick, h)),
    // The doorway is an opening for the body, but for the camera the wall
    // plane still runs across it: keep the eye on the room side so the
    // doorway frame and the view outside are never clipped.
    _CamBlocker(Rect.fromLTWH(0, h - thick, w, thick)),
    for (final wall in layout.walls)
      _CamBlocker(Rect.fromLTWH(wall.x, wall.y, wall.w, wall.h)),
  ];
}

void _pushEyeOut(Vector2 eye, List<_CamBlocker> blockers) {
  for (var pass = 0; pass < 6; pass++) {
    var moved = false;
    for (final b in blockers) {
      final r = b.rect;
      final c = b.clearance;
      final qx = eye.x.clamp(r.left, r.right);
      final qy = eye.y.clamp(r.top, r.bottom);
      final dx = eye.x - qx;
      final dy = eye.y - qy;
      if (dx == 0 && dy == 0) {
        // Inside the footprint: leave through the nearest edge.
        final dl = eye.x - r.left;
        final dr = r.right - eye.x;
        final dt = eye.y - r.top;
        final db = r.bottom - eye.y;
        final m = math.min(math.min(dl, dr), math.min(dt, db));
        if (m == dl) {
          eye.x = r.left - c;
        } else if (m == dr) {
          eye.x = r.right + c;
        } else if (m == dt) {
          eye.y = r.top - c;
        } else {
          eye.y = r.bottom + c;
        }
        moved = true;
        continue;
      }
      // Outside: distance to the closest point on the footprint, with
      // rounded clearance around the corners.
      final d2 = dx * dx + dy * dy;
      if (d2 < c * c) {
        final d = math.sqrt(d2);
        final k = c / d;
        eye.x = qx + dx * k;
        eye.y = qy + dy * k;
        moved = true;
      }
    }
    if (!moved) break;
  }
}

/// Eye height of the player, in world units (the player is 82 tall).
const double _eyeZ = 62;

/// Starts the first-person collapse view: fills the frame black so tilted
/// corners stay dark, then rolls and slightly zooms the whole scene.
void _beginCollapseView(Canvas canvas, Size screen, double collapse) {
  if (collapse <= 0.001) return;
  final w = screen.width;
  final h = screen.height;
  canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = Colors.black);
  canvas.save();
  final cx = w / 2;
  final cy = h / 2;
  canvas.translate(cx, cy);
  canvas.rotate(0.55 * collapse);
  canvas.scale(1.0 + 0.22 * collapse);
  canvas.translate(-cx, -cy);
}

/// Restores the canvas after [_beginCollapseView].
void _endCollapseView(Canvas canvas, double collapse) {
  if (collapse <= 0.001) return;
  canvas.restore();
}

/// Softening eyelids that close partway as the player sinks to the ground.
void _paintCollapseEyelids(Canvas canvas, Size screen, double collapse) {
  if (collapse <= 0.001) return;
  final w = screen.width;
  final h = screen.height;
  if (w <= 0 || h <= 0) return;
  final c = Curves.easeInOutCubic.transform(collapse.clamp(0.0, 1.0));
  final top = h * (0.02 + 0.24 * c);
  final bottom = h * (0.03 + 0.27 * c);
  final topRect = Rect.fromLTWH(0, 0, w, top);
  canvas.drawRect(
    topRect,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.black, Colors.transparent],
      ).createShader(topRect),
  );
  final bottomRect = Rect.fromLTWH(0, h - bottom, w, bottom);
  canvas.drawRect(
    bottomRect,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [Colors.black, Colors.transparent],
      ).createShader(bottomRect),
  );
}

/// Height of the outer room walls inside a building.
const double _roomWallHeight = 150;

// ---------------------------------------------------------------------------
// Camera and frame state
// ---------------------------------------------------------------------------

class _V {
  const _V(this.lat, this.dep, this.dz, this.hdep);
  final double lat;

  /// Forward distance in tilted camera space (used for projection/clipping).
  final double dep;

  /// Height relative to the tilted view axis (used for projection).
  final double dz;

  /// Forward distance on the flat map plane (used for depth sorting and
  /// haze). Keeping sorting independent of pitch stops tall walls from
  /// swapping draw order with ground objects when the player looks up/down.
  final double hdep;
}

class _Cam {
  _Cam({
    required this.x,
    required this.y,
    required this.yaw,
    required this.pitch,
    required this.focal,
    required this.cx,
    required this.horizon,
    required this.eyeZ,
  });

  final double x;
  final double y;
  final double yaw;

  /// Vertical look angle in radians: positive looks down, negative looks up.
  final double pitch;
  final double focal;
  final double cx;
  final double horizon;
  final double eyeZ;

  /// Near plane: anything closer than this is clipped.
  static const double near = 14;

  /// Looking along yaw: 0 = north (-y), +pi/2 = east (+x).
  late final double fx = math.sin(yaw);
  late final double fy = -math.cos(yaw);
  late final double rx = math.cos(yaw);
  late final double ry = math.sin(yaw);
  late final double _cosPitch = math.cos(pitch);
  late final double _sinPitch = math.sin(pitch);

  /// Screen y of the true horizon after tilting the camera.
  double get horizonY => horizon - focal * math.tan(pitch);

  _V toCam(double wx, double wy, double wz) {
    final dx = wx - x;
    final dy = wy - y;
    final lat = dx * rx + dy * ry;
    final dep = dx * fx + dy * fy;
    final dz = wz - eyeZ;
    return _V(
      lat,
      dep * _cosPitch - dz * _sinPitch,
      dep * _sinPitch + dz * _cosPitch,
      dep,
    );
  }

  double depthOf(double wx, double wy) => (wx - x) * fx + (wy - y) * fy;

  double dist2(double wx, double wy) {
    final dx = wx - x;
    final dy = wy - y;
    return dx * dx + dy * dy;
  }

  Offset project(_V v) =>
      Offset(cx + v.lat * focal / v.dep, horizon - v.dz * focal / v.dep);
}

class _Frame {
  _Frame({
    required this.cam,
    required this.screen,
    required this.time,
    required this.period,
    this.weather = TownWeather.sunny,
    this.borderRipples = const [],
  }) {
    final (top, horizon, fog) = _skyColors(period, weather);
    skyTop = top;
    skyHorizon = horizon;
    this.fog = fog;
  }

  final _Cam cam;
  final Size screen;
  final double time;
  final DayPeriod period;
  final TownWeather weather;
  final List<_BorderRipple> borderRipples;
  late final Color skyTop;
  late final Color skyHorizon;
  late final Color fog;

  /// Shared sorting depth for the composite object currently being added
  /// (a vehicle, an entrance gate, a tower). While set, every primitive
  /// without its own sort key uses this value, so the parts of one moving
  /// object keep a fixed order and never swap against each other or against
  /// the thing behind them.
  double? objectDepth;

  /// True distance from the camera to the composite object, used to pick
  /// simpler geometry when the object is far away.
  double? objectDistance;

  /// Interior-only haze colour and strength. When [interiorHaze] is set the
  /// room fades toward its own mood colour instead of the outdoor sky.
  Color? interiorHaze;
  double fogScale = 1.0;

  /// Near-plane clip distance for this frame. Entrance gates lower it while
  /// they draw so the gate pillars and arch stay visible when the eye comes
  /// right up to the gate line or stands in the doorway court behind it.
  double near = _Cam.near;

  /// Active distance-haze colour (interior mood colour or sky fog).
  Color get haze => interiorHaze ?? fog;

  /// Screen y where the sky meets the ground/ceiling.
  double get horizonY => cam.horizonY;

  /// Distance haze amount for [depth] (0 = clear, up to 0.8 = heavy).
  double fogAmount(double depth) =>
      (((depth - 420.0) / 1900.0) * fogScale).clamp(0.0, 0.8);

  /// Distance haze: far surfaces fade toward the horizon colour.
  Color fogged(Color color, double depth) {
    final t = fogAmount(depth);
    if (t <= 0) return color;
    return Color.lerp(color, haze, t)!;
  }

  bool get windowsLit =>
      period == DayPeriod.evening || period == DayPeriod.night;

  bool get lampsOn => windowsLit;
}

(Color, Color, Color) _skyColors(DayPeriod period, TownWeather weather) {
  final (Color, Color, Color) base = switch (period) {
    DayPeriod.morning => (
      const Color(0xFF6FA8E8),
      const Color(0xFFFFE6C6),
      const Color(0xFFE9EEF2),
    ),
    DayPeriod.afternoon => (
      const Color(0xFF4C93DF),
      const Color(0xFFC7E4FA),
      const Color(0xFFDCEBF7),
    ),
    DayPeriod.evening => (
      const Color(0xFF3B3677),
      const Color(0xFFFF9F66),
      const Color(0xFFE9A47A),
    ),
    DayPeriod.night => (
      const Color(0xFF060A1F),
      const Color(0xFF1B2552),
      const Color(0xFF141C3C),
    ),
  };
  // How strongly each weather overrides the time-of-day sky.
  final (Color, Color, Color) target;
  final double blend;
  switch (weather) {
    case TownWeather.sunny:
      target = (
        const Color(0xFF3E8EE0),
        const Color(0xFFBFE2FB),
        const Color(0xFFD9EBF8),
      );
      // Normal weather keeps the plain time-of-day sky.
      blend = 0.0;
    case TownWeather.cloudy:
      target = (
        const Color(0xFF7F8C99),
        const Color(0xFFB5C0C8),
        const Color(0xFFC3CCD3),
      );
      blend = period == DayPeriod.night
          ? 0.55
          : (period == DayPeriod.evening ? 0.60 : 0.85);
    case TownWeather.rain:
      target = (
        const Color(0xFF3D4C60),
        const Color(0xFF6E7C8D),
        const Color(0xFF8A97A6),
      );
      blend = period == DayPeriod.night
          ? 0.50
          : (period == DayPeriod.evening ? 0.65 : 0.85);
    case TownWeather.snow:
      target = (
        const Color(0xFF8FA4BC),
        const Color(0xFFD3E0EE),
        const Color(0xFFE5EDF6),
      );
      blend = period == DayPeriod.night
          ? 0.55
          : (period == DayPeriod.evening ? 0.65 : 0.85);
    case TownWeather.windy:
      target = (
        const Color(0xFF5E9AD6),
        const Color(0xFFD2E6F3),
        const Color(0xFFDCE9F2),
      );
      blend = period == DayPeriod.night
          ? 0.15
          : (period == DayPeriod.evening ? 0.35 : 0.60);
    case TownWeather.spring:
      target = (
        const Color(0xFF7CB6EA),
        const Color(0xFFFFDFEA),
        const Color(0xFFF8E8EE),
      );
      blend = period == DayPeriod.night
          ? 0.15
          : (period == DayPeriod.evening ? 0.45 : 0.75);
  }
  if (blend <= 0) return base;
  return (
    Color.lerp(base.$1, target.$1, blend)!,
    Color.lerp(base.$2, target.$2, blend)!,
    Color.lerp(base.$3, target.$3, blend)!,
  );
}

// ---------------------------------------------------------------------------
// Projection helpers
// ---------------------------------------------------------------------------

/// Clips a camera-space polygon against the near plane and projects it to
/// screen space. Returns null when nothing is left in front of the camera.
List<Offset>? _projectPoly(
  _Cam cam,
  List<_V> vs, {
  double near = _Cam.near,
}) {
  final out = <Offset>[];
  final n = vs.length;
  for (var i = 0; i < n; i++) {
    final a = vs[i];
    final b = vs[(i + 1) % n];
    final aIn = a.dep >= near;
    final bIn = b.dep >= near;
    if (aIn) out.add(cam.project(a));
    if (aIn != bIn) {
      final t = (near - a.dep) / (b.dep - a.dep);
      out.add(
        cam.project(
          _V(
            a.lat + (b.lat - a.lat) * t,
            near,
            a.dz + (b.dz - a.dz) * t,
            a.hdep + (b.hdep - a.hdep) * t,
          ),
        ),
      );
    }
  }
  return out.length >= 3 ? out : null;
}

bool _onScreen(List<Offset> pts, Size screen) {
  var minX = double.infinity;
  var maxX = -double.infinity;
  var minY = double.infinity;
  var maxY = -double.infinity;
  for (final p in pts) {
    if (!p.dx.isFinite || !p.dy.isFinite) return false;
    if (p.dx < minX) minX = p.dx;
    if (p.dx > maxX) maxX = p.dx;
    if (p.dy < minY) minY = p.dy;
    if (p.dy > maxY) maxY = p.dy;
  }
  return maxX >= -2 &&
      minX <= screen.width + 2 &&
      maxY >= -2 &&
      minY <= screen.height + 2;
}

/// Sorting depth of a polygon: mean forward distance of its vertices on the
/// flat map plane, so tall walls and the panels painted on them always sort
/// together no matter how far the camera is tilted up or down.
double _polyDepth(List<_V> vs) {
  var sum = 0.0;
  for (final v in vs) {
    sum += v.hdep;
  }
  return sum / vs.length;
}

/// Distance from the camera to the nearest point of [r].
double _rectDistance(_Cam cam, Rect r) {
  final dx = cam.x < r.left
      ? r.left - cam.x
      : (cam.x > r.right ? cam.x - r.right : 0.0);
  final dy = cam.y < r.top
      ? r.top - cam.y
      : (cam.y > r.bottom ? cam.y - r.bottom : 0.0);
  return math.sqrt(dx * dx + dy * dy);
}

/// Cheap horizontal view-cone test for a world-space bounding circle.
/// Returns false when the whole object is behind the camera, past
/// [maxDistance], or well outside the left/right edges of the screen. Lets
/// the renderer skip building geometry for things the player cannot see.
bool _inView(
  _Frame f,
  double x,
  double y,
  double radius, {
  double maxDistance = 2600,
}) {
  final cam = f.cam;
  final dx = x - cam.x;
  final dy = y - cam.y;
  final dep = dx * cam.fx + dy * cam.fy;
  if (dep + radius < _Cam.near || dep - radius > maxDistance) return false;
  final lat = dx * cam.rx + dy * cam.ry;
  final tanHalf = (f.screen.width * 0.5 + 90) / cam.focal;
  final limit = (dep < 0 ? 0.0 : dep) * tanHalf + radius;
  return lat.abs() <= limit;
}

// Reusable paints for solid draw items. Canvas copies the paint settings on
// each draw call, so one shared Paint per kind avoids allocating thousands
// of Paint objects every frame.
final Paint _fillPaint = Paint();
final Paint _strokePaint = Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round;
final Paint _texturePaint = Paint()..filterQuality = FilterQuality.medium;

// ---------------------------------------------------------------------------
// Draw items
// ---------------------------------------------------------------------------

abstract class _Item {
  double get depth;
  void paint(Canvas canvas);
}

/// Paints [items] back-to-front. Ties keep the order the items were added, so
/// layers on one surface (wall, trim, window, glass) never swap between
/// frames when other objects enter or leave the scene.
void _paintItems(Canvas canvas, List<_Item> items) {
  final n = items.length;
  final order = List<int>.generate(n, (i) => i);
  order.sort((a, b) {
    final da = items[a].depth;
    final db = items[b].depth;
    final fa = da.isFinite ? da : double.maxFinite;
    final fb = db.isFinite ? db : double.maxFinite;
    final c = fb.compareTo(fa);
    return c != 0 ? c : a.compareTo(b);
  });
  for (final i in order) {
    items[i].paint(canvas);
  }
}

/// A stroked detail path clipped to the polygon it belongs to (brick
/// courses, siding boards, roof shingles, glass reflections...).
class _StrokeSpec {
  _StrokeSpec(this.path, this.color, this.strokeWidth);
  final Path path;
  final Color color;
  final double strokeWidth;
}

class _PolyItem implements _Item {
  _PolyItem(
    List<Offset> points,
    this.color,
    this.depth, {
    this._strokes = const [],
  }) : _path = Path()..addPolygon(points, true);

  final Path _path;
  final Color color;
  final List<_StrokeSpec> _strokes;
  @override
  final double depth;

  @override
  void paint(Canvas canvas) {
    canvas.drawPath(
      _path,
      _fillPaint
        ..shader = null
        ..color = color,
    );
    if (_strokes.isEmpty) return;
    canvas.save();
    canvas.clipPath(_path);
    for (final s in _strokes) {
      canvas.drawPath(
        s.path,
        _strokePaint
          ..strokeWidth = s.strokeWidth
          ..color = s.color,
      );
    }
    canvas.restore();
  }
}

/// One contact-triggered water ripple on the invisible outer border. It is
/// created only when the player actually collides with the border, lives for
/// [_borderRippleDuration] seconds, then disappears completely.
class _BorderRipple {
  const _BorderRipple({
    required this.side,
    required this.along,
    required this.start,
    required this.duration,
    required this.strength,
    required this.seed,
  });

  final WorldBorderSide side;
  final double along;
  final double start;
  final double duration;
  final double strength;
  final int seed;
}

/// One screen-space ring or highlight arc of a ripple.
class _RippleStroke {
  const _RippleStroke(this.path, this.color, this.width);
  final Path path;
  final Color color;
  final double width;
}

/// A water ripple on the barrier plane: a faint translucent membrane disc, a
/// short contact glint and expanding rings with refraction and highlights.
/// Sorts with the rest of the scene and fades before the item is removed.
class _BorderRippleItem implements _Item {
  _BorderRippleItem({
    required this.depth,
    required this.bodyPath,
    required this.bodyBounds,
    required this.bodyTop,
    required this.bodyMid,
    required this.bodyBottom,
    required this.glowPath,
    required this.glowColor,
    required this.strokes,
  });

  @override
  final double depth;
  final Path? bodyPath;
  final Rect? bodyBounds;
  final Color bodyTop;
  final Color bodyMid;
  final Color bodyBottom;
  final Path? glowPath;
  final Color glowColor;
  final List<_RippleStroke> strokes;

  @override
  void paint(Canvas canvas) {
    final body = bodyPath;
    final bounds = bodyBounds;
    if (body != null &&
        bounds != null &&
        (bodyTop.a > 0.005 || bodyMid.a > 0.005 || bodyBottom.a > 0.005)) {
      canvas.drawPath(
        body,
        _fillPaint
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [bodyTop, bodyMid, bodyBottom],
            stops: const [0.0, 0.52, 1.0],
          ).createShader(bounds)
          ..color = Colors.white,
      );
      _fillPaint.shader = null;
    }
    final glow = glowPath;
    if (glow != null && glowColor.a > 0.01) {
      canvas.drawPath(
        glow,
        _fillPaint
          ..shader = null
          ..color = glowColor,
      );
    }
    for (final s in strokes) {
      if (s.color.a <= 0.01) continue;
      canvas.drawPath(
        s.path,
        _strokePaint
          ..shader = null
          ..strokeWidth = s.width
          ..color = s.color,
      );
    }
  }
}

/// A textured polygon (image mapped onto a projected quad). Used for the
/// building wall art and furniture sprites taken from the top-down view.
class _TexturedPolyItem implements _Item {
  _TexturedPolyItem({
    required this.points,
    required this.uvs,
    required this.image,
    required this.depth,
    required this.darken,
    required this.fogColor,
    required this.fogAmount,
    this.tile = false,
  });

  final List<Offset> points;
  final List<Offset> uvs;
  final _AssetImage image;
  @override
  final double depth;
  final double darken;
  final Color fogColor;
  final double fogAmount;

  /// Repeat the image instead of clamping at its edges (tiled grass).
  final bool tile;

  @override
  void paint(Canvas canvas) {
    final tex = [
      for (final uv in uvs) Offset(uv.dx * image.width, uv.dy * image.height),
    ];
    final indices = <int>[];
    for (var i = 1; i < points.length - 1; i++) {
      indices
        ..add(0)
        ..add(i)
        ..add(i + 1);
    }
    final vertices = ui.Vertices(
      ui.VertexMode.triangles,
      points,
      textureCoordinates: tex,
      indices: indices,
    );
    // Shade and haze only the opaque pixels of the texture with a colour
    // matrix so transparent corners of the lot art leave the solid wall
    // behind them untouched.
    final d = darken.clamp(0.0, 1.0);
    final fog = fogAmount.clamp(0.0, 1.0);
    final _TexturePaint tp = d > 0.001 || fog > 0.001
        ? _shadedTexturePaint(image, d, fog, fogColor, tile)
        : (tile
              ? _TexturePaint(image.tilePaint, image.tileShader)
              : _TexturePaint(image.paint, image.shader));
    if (tp.shader == null) {
      canvas.drawVertices(vertices, BlendMode.srcOver, tp.paint);
    } else {
      _texturePaint
        ..shader = tp.shader
        ..colorFilter = tp.paint.colorFilter;
      canvas.drawVertices(vertices, BlendMode.srcOver, _texturePaint);
    }
  }
}

/// Maps the unit square (0,0), (1,0), (1,1), (0,1) onto [dst] in that order.
/// Returns the 3x3 homography in row-major order (a, b, c, d, e, f, g, h, 1),
/// where x' = (a*u + b*v + c) / (g*u + h*v + 1) and y' is the same with d,e,f.
List<double> _squareToQuad(List<Offset> dst) {
  final x0 = dst[0].dx, y0 = dst[0].dy;
  final x1 = dst[1].dx, y1 = dst[1].dy;
  final x2 = dst[2].dx, y2 = dst[2].dy;
  final x3 = dst[3].dx, y3 = dst[3].dy;
  final dx1 = x1 - x2;
  final dx2 = x3 - x2;
  final dy1 = y1 - y2;
  final dy2 = y3 - y2;
  final sx = x0 - x1 + x2 - x3;
  final sy = y0 - y1 + y2 - y3;
  var g = 0.0;
  var h = 0.0;
  if (sx.abs() > 1e-6 || sy.abs() > 1e-6) {
    final den = dx1 * dy2 - dx2 * dy1;
    if (den.abs() > 1e-9) {
      g = (sx * dy2 - dx2 * sy) / den;
      h = (dx1 * sy - sx * dy1) / den;
    }
  }
  final a = x1 - x0 + g * x1;
  final b = x3 - x0 + h * x3;
  final d = y1 - y0 + g * y1;
  final e = y3 - y0 + h * y3;
  return [a, b, x0, d, e, y0, g, h, 1];
}

/// Screen quad drawn as a perspective-correct image: the picture's pixels are
/// mapped through a homography, so a wall or prop panel seen up close or at
/// a side angle keeps straight lines instead of shearing.
class _PerspectiveImageItem implements _Item {
  _PerspectiveImageItem({
    required this.transform,
    required this.image,
    required this.depth,
    required this.darken,
    required this.fogColor,
    required this.fogAmount,
    this.clip,
  });

  final Float64List transform;
  final _AssetImage image;
  @override
  final double depth;
  final double darken;
  final Color fogColor;
  final double fogAmount;

  /// Screen-space quad the image is clipped to. The homography maps the
  /// whole picture through the quad, so a piece that only shows a slice of
  /// the picture (a facade strip) must stay inside its own slice or it
  /// paints over whatever stands in front of the wall.
  final Path? clip;

  @override
  void paint(Canvas canvas) {
    final paint = _spritePaint(
      image,
      darken: darken,
      fogColor: fogColor,
      fogAmount: fogAmount,
    );
    canvas.save();
    final clip = this.clip;
    if (clip != null) canvas.clipPath(clip);
    canvas.transform(transform);
    canvas.drawImage(image.image, Offset.zero, paint);
    canvas.restore();
  }
}

// ---------------------------------------------------------------------------
// Image assets (the same sprites the top-down view shows)
// ---------------------------------------------------------------------------

class _TexturePaint {
  _TexturePaint(this.paint, this.shader);
  final Paint paint;
  final ui.ImageShader? shader;
}

// Small cache for tinted/hazed texture paints. Fog changes smoothly with
// distance, so amounts are snapped to 1/100 steps to keep the cache small.
final Map<int, Paint> _texturePaintCache = {};

_TexturePaint _shadedTexturePaint(
  _AssetImage image,
  double d,
  double fog,
  Color fogColor,
  bool tile,
) {
  final key =
      (identityHashCode(image) * 31 + fogColor.toARGB32()) * 100000 +
      d.round() * 100 +
      fog.round();
  final cached = _texturePaintCache[key];
  if (cached != null) return _TexturePaint(cached, null);
  double channel(Color c, int shift) => ((c.toARGB32() >> shift) & 0xFF) / 255;
  const dark = Color(0xFF121826);
  final darkR = channel(dark, 16);
  final darkG = channel(dark, 8);
  final darkB = channel(dark, 0);
  final fogR = channel(fogColor, 16);
  final fogG = channel(fogColor, 8);
  final fogB = channel(fogColor, 0);
  final keep = (1 - d) * (1 - fog);
  final addR = (darkR * d * (1 - fog) + fogR * fog) * 255;
  final addG = (darkG * d * (1 - fog) + fogG * fog) * 255;
  final addB = (darkB * d * (1 - fog) + fogB * fog) * 255;
  final paint = Paint()
    ..shader = tile ? image.tileShader : image.shader
    ..filterQuality = FilterQuality.medium
    ..colorFilter = ColorFilter.matrix([
      keep, 0, 0, 0, addR, //
      0, keep, 0, 0, addG, //
      0, 0, keep, 0, addB, //
      0, 0, 0, 1, 0, //
    ]);
  if (_texturePaintCache.length > 400) _texturePaintCache.clear();
  _texturePaintCache[key] = paint;
  return _TexturePaint(paint, null);
}

class _AssetImage {
  _AssetImage(this.image, this.width, this.height);

  final ui.Image image;
  final double width;
  final double height;

  double get aspect => height / width;

  /// Identity matrix for ImageShader (kept local to avoid the Matrix4
  /// name clash between Flame's and Flutter's vector_math exports).
  static final Float64List _identity = Float64List.fromList(const [
    1,
    0,
    0,
    0,
    0,
    1,
    0,
    0,
    0,
    0,
    1,
    0,
    0,
    0,
    0,
    1,
  ]);

  /// Image shader in image-pixel space, matching the UVs of textured quads.
  late final ui.ImageShader shader = ui.ImageShader(
    image,
    ui.TileMode.clamp,
    ui.TileMode.clamp,
    _identity,
    filterQuality: FilterQuality.medium,
  );

  late final Paint paint = Paint()
    ..shader = shader
    ..filterQuality = FilterQuality.medium;

  /// Repeating shader for tiled textures (the grass ground tile).
  late final ui.ImageShader tileShader = ui.ImageShader(
    image,
    ui.TileMode.repeated,
    ui.TileMode.repeated,
    _identity,
    filterQuality: FilterQuality.medium,
  );

  late final Paint tilePaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..shader = tileShader;

  late final Paint blitPaint = Paint()..filterQuality = FilterQuality.medium;
}

final Map<String, _AssetImage> _assetImages = {};
final Set<String> _assetLoading = {};
final Set<String> _assetFailed = {};

/// Returns the decoded image for [path] when ready, starting a background
/// decode on first request. Uses the same asset paths as the top-down view.
_AssetImage? _assetImage(String path) {
  final ready = _assetImages[path];
  if (ready != null) return ready;
  if (_assetFailed.contains(path)) return null;
  if (_assetLoading.add(path)) {
    Sprite.load(path)
        .then((sprite) {
          _assetImages[path] = _AssetImage(
            sprite.image,
            sprite.srcSize.x,
            sprite.srcSize.y,
          );
        })
        .catchError((_) {
          _assetFailed.add(path);
          _assetLoading.remove(path);
        });
  }
  return null;
}

/// LIFETRAIL billboard face, baked once from the shared design into a
/// texture image so the first-person screen maps it in true perspective.
_AssetImage? _billboardArtImage;

_AssetImage? _billboardArt() {
  final cached = _billboardArtImage;
  if (cached != null) return cached;
  try {
    final recorder = ui.PictureRecorder();
    paintLifeTrailBillboard(Canvas(recorder));
    final picture = recorder.endRecording();
    final image = picture.toImageSync(kBillboardArtWidth, kBillboardArtHeight);
    picture.dispose();
    return _billboardArtImage = _AssetImage(
      image,
      kBillboardArtWidth.toDouble(),
      kBillboardArtHeight.toDouble(),
    );
  } catch (_) {
    return null;
  }
}

/// Clips a camera-space polygon (with matching image UVs) against the near
/// plane and builds a textured draw item. Returns null when off-screen.
_TexturedPolyItem? _texturedPoly(
  _Frame f,
  List<_V> vs,
  List<Offset> uvs,
  _AssetImage image, {
  double darken = 0,
  double? sortDepth,
  bool tile = false,
}) {
  final cam = f.cam;
  final outV = <_V>[];
  final outUv = <Offset>[];
  final n = vs.length;
  for (var i = 0; i < n; i++) {
    final a = vs[i];
    final b = vs[(i + 1) % n];
    final ua = uvs[i];
    final ub = uvs[(i + 1) % n];
    final aIn = a.dep >= _Cam.near;
    final bIn = b.dep >= _Cam.near;
    if (aIn) {
      outV.add(a);
      outUv.add(ua);
    }
    if (aIn != bIn) {
      final t = (_Cam.near - a.dep) / (b.dep - a.dep);
      outV.add(
        _V(
          a.lat + (b.lat - a.lat) * t,
          _Cam.near,
          a.dz + (b.dz - a.dz) * t,
          a.hdep + (b.hdep - a.hdep) * t,
        ),
      );
      outUv.add(
        Offset(ua.dx + (ub.dx - ua.dx) * t, ua.dy + (ub.dy - ua.dy) * t),
      );
    }
  }
  if (outV.length < 3) return null;
  final pts = [for (final v in outV) cam.project(v)];
  if (!_onScreen(pts, f.screen)) return null;
  final depth = sortDepth ?? _polyDepth(outV);
  if (!depth.isFinite) return null;
  return _TexturedPolyItem(
    points: pts,
    uvs: outUv,
    image: image,
    depth: depth,
    darken: darken,
    fogColor: f.fog,
    fogAmount: f.fogAmount(depth),
    tile: tile,
  );
}

/// Adds an upright textured quad (wall facade, prop panel) as a draw item with
/// perspective-correct texture mapping. A quad that crosses the camera's near
/// plane is split until its visible pieces are fully in front, so close walls
/// stay undistorted. Returns true when at least one piece was added.
bool _addTexturedQuad(
  List<_Item> items,
  _Frame f,
  List<_V> vs,
  List<Offset> uvs,
  _AssetImage image, {
  double darken = 0,
  double depthBias = 0,
  double? sortDepth,
  int level = 0,
}) {
  if (vs.length != 4 || uvs.length != 4) return false;
  if (!vs.any((v) => v.dep >= _Cam.near)) return false;
  final allFront = vs.every((v) => v.dep >= _Cam.near);
  if (!allFront) {
    if (level < 12) {
      final depthU =
          (vs[0].dep - vs[1].dep).abs() + (vs[3].dep - vs[2].dep).abs();
      final depthV =
          (vs[0].dep - vs[3].dep).abs() + (vs[1].dep - vs[2].dep).abs();
      _V midV(int a, int b) => _V(
        (vs[a].lat + vs[b].lat) / 2,
        (vs[a].dep + vs[b].dep) / 2,
        (vs[a].dz + vs[b].dz) / 2,
        (vs[a].hdep + vs[b].hdep) / 2,
      );
      Offset midUv(int a, int b) =>
          Offset((uvs[a].dx + uvs[b].dx) / 2, (uvs[a].dy + uvs[b].dy) / 2);
      var added = false;
      if (depthU >= depthV) {
        final m01 = midV(0, 1);
        final m32 = midV(3, 2);
        final u01 = midUv(0, 1);
        final u32 = midUv(3, 2);
        added |= _addTexturedQuad(
          items,
          f,
          [vs[0], m01, m32, vs[3]],
          [uvs[0], u01, u32, uvs[3]],
          image,
          darken: darken,
          depthBias: depthBias,
          sortDepth: sortDepth,
          level: level + 1,
        );
        added |= _addTexturedQuad(
          items,
          f,
          [m01, vs[1], vs[2], m32],
          [u01, uvs[1], uvs[2], u32],
          image,
          darken: darken,
          depthBias: depthBias,
          sortDepth: sortDepth,
          level: level + 1,
        );
      } else {
        final m03 = midV(0, 3);
        final m12 = midV(1, 2);
        final u03 = midUv(0, 3);
        final u12 = midUv(1, 2);
        added |= _addTexturedQuad(
          items,
          f,
          [vs[0], vs[1], m12, m03],
          [uvs[0], uvs[1], u12, u03],
          image,
          darken: darken,
          depthBias: depthBias,
          sortDepth: sortDepth,
          level: level + 1,
        );
        added |= _addTexturedQuad(
          items,
          f,
          [m03, m12, vs[2], vs[3]],
          [u03, u12, uvs[2], uvs[3]],
          image,
          darken: darken,
          depthBias: depthBias,
          sortDepth: sortDepth,
          level: level + 1,
        );
      }
      return added;
    }
    // Tiny leftover cell that still crosses the plane: clip and draw affine.
    final item = _texturedPoly(
      f,
      vs,
      uvs,
      image,
      darken: darken,
      sortDepth: sortDepth,
    );
    if (item == null) return false;
    items.add(item);
    return true;
  }
  final cam = f.cam;
  final pts = [for (final v in vs) cam.project(v)];
  for (final p in pts) {
    if (!p.dx.isFinite || !p.dy.isFinite) return false;
  }
  if (!_onScreen(pts, f.screen)) return false;
  // Match each projected corner with its texture corner. The piece is an
  // axis-aligned sub-rectangle of the texture, so compare each UV with the
  // middle of its own range (not the texture's 0.5 mark, which mislabels
  // pieces that sit entirely in one half of the image).
  var umin = uvs[0].dx, umax = uvs[0].dx;
  var vmin = uvs[0].dy, vmax = uvs[0].dy;
  for (final uv in uvs) {
    if (uv.dx < umin) umin = uv.dx;
    if (uv.dx > umax) umax = uv.dx;
    if (uv.dy < vmin) vmin = uv.dy;
    if (uv.dy > vmax) vmax = uv.dy;
  }
  final umid = (umin + umax) / 2;
  final vmid = (vmin + vmax) / 2;
  Offset? tl, tr, br, bl;
  for (var i = 0; i < 4; i++) {
    final left = uvs[i].dx <= umid;
    final top = uvs[i].dy <= vmid;
    if (left && top) {
      tl = pts[i];
    } else if (!left && top) {
      tr = pts[i];
    } else if (!left && !top) {
      br = pts[i];
    } else {
      bl = pts[i];
    }
  }
  final depth = (sortDepth ?? f.objectDepth ?? _polyDepth(vs)) - depthBias;
  if (!depth.isFinite) return false;
  // Map only this piece's part of the image (UV range) onto the quad.
  final du = math.max(umax - umin, 1e-6);
  final dv = math.max(vmax - vmin, 1e-6);
  final ax = 1 / (du);
  final ay = 1 / (dv);
  final bx = -umin / du;
  final by = -vmin / dv;
  if (tl == null || tr == null || br == null || bl == null) {
    final item = _texturedPoly(
      f,
      vs,
      uvs,
      image,
      darken: darken,
      sortDepth: depth,
    );
    if (item == null) return false;
    items.add(item);
    return true;
  }
  final h = _squareToQuad([tl, tr, br, bl]);
  for (final v in h) {
    if (!v.isFinite) return false;
  }
  // A projection that folds back on itself (denominator crossing zero)
  // would mirror the image. Draw that piece as a clipped textured polygon
  // instead of dropping it, so walls never lose a part while the player
  // walks past or turns.
  for (final p in const [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]) {
    if (h[6] * p.$1 + h[7] * p.$2 + 1 <= 0.01) {
      final item = _texturedPoly(
        f,
        vs,
        uvs,
        image,
        darken: darken,
        sortDepth: depth,
      );
      if (item == null) return false;
      items.add(item);
      return true;
    }
  }
  final iw = image.width;
  final ih = image.height;
  if (iw <= 0 || ih <= 0) return false;
  // Column-major 4x4 mapping image pixels to screen through the homography,
  // including the strip's UV offset and scale.
  final sx = ax / iw;
  final sy = ay / ih;
  final tx = bx;
  final ty = by;
  final m = Float64List(16);
  m[0] = h[0] * sx;
  m[4] = h[1] * sy;
  m[12] = h[0] * tx + h[1] * ty + h[2];
  m[1] = h[3] * sx;
  m[5] = h[4] * sy;
  m[13] = h[3] * tx + h[4] * ty + h[5];
  m[3] = h[6] * sx;
  m[7] = h[7] * sy;
  m[10] = 1;
  m[15] = h[6] * tx + h[7] * ty + h[8];
  items.add(
    _PerspectiveImageItem(
      transform: m,
      image: image,
      clip: Path()..addPolygon([tl, tr, br, bl], true),
      depth: depth,
      darken: darken,
      fogColor: f.fog,
      fogAmount: f.fogAmount(depth),
    ),
  );
  return true;
}

/// A 2D picture standing upright on a ground point, always facing the
/// camera (Doom-style billboard). Painted in world units with the origin at
/// the ground contact and negative y going up.
class _BillboardItem implements _Item {
  _BillboardItem({
    required this.px,
    required this.py,
    required this.scale,
    required this.depth,
    required this.paintLocal,
  });

  final double px;
  final double py;
  final double scale;
  @override
  final double depth;
  final void Function(Canvas canvas) paintLocal;

  @override
  void paint(Canvas canvas) {
    canvas.save();
    canvas.translate(px, py);
    canvas.scale(scale, scale);
    paintLocal(canvas);
    canvas.restore();
  }
}

/// Paint that draws an already-decoded sprite with optional darkening and
/// distance haze (same colour-matrix tint as textured polygons).
Paint _spritePaint(
  _AssetImage image, {
  double darken = 0,
  required Color fogColor,
  required double fogAmount,
}) {
  final paint = Paint()..filterQuality = FilterQuality.medium;
  final d = darken.clamp(0.0, 1.0);
  final fog = fogAmount.clamp(0.0, 1.0);
  if (d > 0.001 || fog > 0.001) {
    double channel(Color c, int shift) =>
        ((c.toARGB32() >> shift) & 0xFF) / 255;
    const dark = Color(0xFF121826);
    final darkR = channel(dark, 16);
    final darkG = channel(dark, 8);
    final darkB = channel(dark, 0);
    final fogR = channel(fogColor, 16);
    final fogG = channel(fogColor, 8);
    final fogB = channel(fogColor, 0);
    final keep = (1 - d) * (1 - fog);
    final addR = (darkR * d * (1 - fog) + fogR * fog) * 255;
    final addG = (darkG * d * (1 - fog) + fogG * fog) * 255;
    final addB = (darkB * d * (1 - fog) + fogB * fog) * 255;
    paint.colorFilter = ColorFilter.matrix([
      keep, 0, 0, 0, addR, //
      0, keep, 0, 0, addG, //
      0, 0, keep, 0, addB, //
      0, 0, 0, 1, 0, //
    ]);
  }
  return paint;
}

/// Draws a painted sprite asset as an upright, camera-facing cutout standing
/// on the ground at ([x], [y]). [width] and [height] are in world units;
/// when [height] is null it follows the image's own aspect ratio. Returns
/// false while the image is still decoding (caller keeps its fallback).
bool _addSpriteBillboard(
  List<_Item> items,
  _Frame f, {
  required String asset,
  required double x,
  required double y,
  required double width,
  double? height,
  double z0 = 0,
  double depthBias = 0.12,
  double darken = 0,
  double maxDistance = 2200,
  double sway = 0,
  bool shadow = false,
}) {
  final img = _assetImage(asset);
  if (img == null) return false;
  final w = width;
  final h = height ?? width * img.aspect;
  if (w <= 0 || h <= 0) return false;
  final cam = f.cam;
  final c = cam.toCam(x, y, z0);
  if (c.dep < _Cam.near || c.dep > maxDistance) return false;
  final p = cam.project(c);
  final scale = cam.focal / c.dep;
  final halfPx = w * scale / 2 + 8;
  if (p.dx + halfPx < 0 || p.dx - halfPx > f.screen.width) return false;
  if (p.dy - h * scale > f.screen.height + 30 || p.dy < -40) return false;
  final depth = c.hdep - depthBias;
  if (shadow && z0 <= 0.5) {
    // Soft contact shadow on the floor so the cutout does not float.
    _addGroundDisc(
      items,
      f,
      cx: x,
      cy: y,
      radius: math.max(w * 0.34, 12.0),
      z: 0.35,
      color: const Color(0x33000000),
      squashY: 0.45,
      bias: depthBias - 0.05,
    );
  }
  final paint = _spritePaint(
    img,
    darken: darken,
    fogColor: f.fog,
    fogAmount: f.fogAmount(depth),
  );
  final src = Rect.fromLTWH(0, 0, img.width, img.height);
  items.add(
    _BillboardItem(
      px: p.dx,
      py: p.dy,
      scale: scale,
      depth: depth,
      paintLocal: (canvas) {
        if (sway != 0) {
          canvas.rotate(math.sin(f.time * 1.35 + x * 0.047) * sway);
        }
        canvas.drawImageRect(
          img.image,
          src,
          Rect.fromLTWH(-w / 2, -h, w, h),
          paint,
        );
      },
    ),
  );
  return true;
}

/// Text drawn at a screen point, optionally inside a rounded chip.
class _LabelItem implements _Item {
  _LabelItem({
    required this.center,
    required this.painter,
    required this.depth,
    this.chip = false,
    this.background = const Color(0xB32B211B),
  }) : _bg = chip
           ? (Path()..addRRect(
               RRect.fromRectAndRadius(
                 Rect.fromCenter(
                   center: center,
                   width: painter.width + 12,
                   height: painter.height + 6,
                 ),
                 const Radius.circular(7),
               ),
             ))
           : null;

  final Offset center;
  final TextPainter painter;
  @override
  final double depth;
  final bool chip;
  final Color background;
  final Path? _bg;

  @override
  void paint(Canvas canvas) {
    final bg = _bg;
    if (bg != null) {
      canvas.drawPath(
        bg,
        _fillPaint
          ..shader = null
          ..color = background,
      );
    }
    painter.paint(
      canvas,
      Offset(center.dx - painter.width / 2, center.dy - painter.height / 2),
    );
  }
}

// ---------------------------------------------------------------------------
// Text cache
// ---------------------------------------------------------------------------

final Map<String, TextPainter> _textCache = {};

TextPainter _painterFor(
  String text,
  Color color,
  FontWeight weight,
  double px,
) {
  final size = px.round().clamp(7, 44);
  final key = '$text|$size|${color.toARGB32()}|${weight.value}';
  final cached = _textCache[key];
  if (cached != null) return cached;
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: size.toDouble(),
        fontWeight: weight,
        height: 1.05,
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  if (_textCache.length > 700) _textCache.clear();
  _textCache[key] = tp;
  return tp;
}

TextPainter _fittedText(
  String text,
  Color color,
  FontWeight weight,
  double px,
  double maxWidth,
) {
  var tp = _painterFor(text, color, weight, px);
  if (maxWidth.isFinite && tp.width > maxWidth && tp.width > 0) {
    final smaller = px * maxWidth / tp.width;
    if (smaller.round().clamp(7, 44) != px.round().clamp(7, 44)) {
      tp = _painterFor(text, color, weight, smaller);
    }
  }
  return tp;
}

// ---------------------------------------------------------------------------
// Sky, ground and haze
// ---------------------------------------------------------------------------

// Stars and clouds are stored as fixed sky directions (azimuth around the
// horizon, elevation above it) and projected through the camera. That keeps
// every cloud in one place in the world when the player turns or tilts the
// view, instead of sliding with the screen.
final List<(double, double, double)> _stars = (() {
  final r = math.Random(7);
  return [
    for (var i = 0; i < 70; i++)
      (
        (r.nextDouble() - 0.5) * math.pi * 2,
        0.03 + r.nextDouble() * 0.62,
        0.7 + r.nextDouble() * 1.3,
      ),
  ];
})();

final List<(double, double, double, double)> _clouds = (() {
  final r = math.Random(21);
  return [
    for (var i = 0; i < 8; i++)
      (
        (r.nextDouble() - 0.5) * 4.2,
        0.10 + r.nextDouble() * 0.34,
        0.7 + r.nextDouble() * 0.9,
        0.55 + r.nextDouble() * 0.9,
      ),
  ];
})();

/// Projects a fixed sky direction (azimuth, elevation in radians) to screen.
/// Returns null when the direction is behind the camera or too far up/down
/// for a stable tangent value.
Offset? _skyPoint(_Frame f, double az, double el) {
  var rel = az - f.cam.yaw;
  rel = math.atan2(math.sin(rel), math.cos(rel));
  if (rel.abs() > 1.25) return null;
  final total = el + f.cam.pitch;
  if (total < -1.25 || total > 1.25) return null;
  final x = f.cam.cx + math.tan(rel) * f.cam.focal;
  final y = f.cam.horizon - math.tan(total) * f.cam.focal;
  if (!x.isFinite || !y.isFinite) return null;
  return Offset(x, y);
}

void _paintSky(Canvas canvas, _Frame f, {required bool stars}) {
  final w = f.screen.width;
  final horizonY = f.horizonY;
  // Looking down far enough puts the horizon above the screen: no sky shows.
  if (horizonY <= 0) return;
  final rect = Rect.fromLTWH(0, 0, w, horizonY);
  canvas.drawRect(
    rect,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [f.skyTop, f.skyHorizon],
      ).createShader(rect),
  );
  final clearNight =
      f.weather == TownWeather.sunny ||
      f.weather == TownWeather.windy ||
      f.weather == TownWeather.spring;
  switch (f.period) {
    case DayPeriod.night:
      if (stars) {
        for (var i = 0; i < _stars.length; i++) {
          final s = _stars[i];
          final p = _skyPoint(f, s.$1, s.$2);
          if (p == null) continue;
          if (p.dx < -8 || p.dx > w + 8 || p.dy < -8 || p.dy > horizonY) {
            continue;
          }
          final twinkle = 0.55 + 0.45 * math.sin(f.time * 1.6 + i * 1.7);
          canvas.drawCircle(
            p,
            s.$3,
            Paint()
              ..color = Colors.white.withValues(
                alpha: 0.85 * twinkle * (clearNight ? 1 : 0.15),
              ),
          );
        }
      }
      // Moon with a soft halo, fixed in the sky.
      final moonPos = _skyPoint(f, 0.62, 0.52);
      if (moonPos != null) {
        final moonCenter = moonPos;
        canvas.drawCircle(
          moonCenter,
          70,
          Paint()
            ..shader = RadialGradient(
              colors: [
                const Color(0xFFDDE6FF).withValues(alpha: 0.35),
                const Color(0xFFDDE6FF).withValues(alpha: 0),
              ],
            ).createShader(Rect.fromCircle(center: moonCenter, radius: 70)),
        );
        canvas.drawCircle(
          moonCenter,
          24,
          Paint()..color = const Color(0xFFF3F1E2),
        );
        canvas.drawCircle(
          moonCenter + const Offset(-7, -5),
          4.5,
          Paint()..color = const Color(0xFFD9D6C4),
        );
        canvas.drawCircle(
          moonCenter + const Offset(6, 8),
          3.2,
          Paint()..color = const Color(0xFFD9D6C4),
        );
      }
    case DayPeriod.morning:
    case DayPeriod.afternoon:
    case DayPeriod.evening:
      final heavy =
          f.weather == TownWeather.cloudy ||
          f.weather == TownWeather.rain ||
          f.weather == TownWeather.snow;
      final cloudColor = switch (f.weather) {
        TownWeather.cloudy => const Color(0xFF6F7B86),
        TownWeather.rain => const Color(0xFF3F4B59),
        TownWeather.snow => const Color(0xFFE4ECF3),
        TownWeather.spring => const Color(0xFFFFF0F5),
        TownWeather.windy => const Color(0xFFF4F7FA),
        TownWeather.sunny =>
          f.period == DayPeriod.evening
              ? const Color(0xFFFFC7A8)
              : Colors.white,
      };
      final cloudAlpha = switch (f.weather) {
        TownWeather.cloudy => 0.80,
        TownWeather.rain => 0.85,
        TownWeather.snow => 0.80,
        TownWeather.windy => 0.50,
        TownWeather.spring => 0.50,
        TownWeather.sunny => 0.55,
      };
      final cloudSize = heavy ? 1.35 : 1.0;
      final cloudSpeed = f.weather == TownWeather.windy ? 0.016 : 0.0035;
      final paint = _fillPaint
        ..shader = null
        ..color = cloudColor.withValues(alpha: cloudAlpha);
      for (final c in _clouds) {
        // Fixed direction in the sky with a very slow drift in azimuth, so a
        // cloud stays put while the player turns the view.
        final az = c.$1 + f.time * cloudSpeed * c.$4;
        final p = _skyPoint(f, az, c.$2);
        if (p == null) continue;
        final x = p.dx;
        final y = p.dy;
        if (x < -260 || x > w + 260 || y < -140 || y > horizonY + 30) {
          continue;
        }
        // Scale with perspective: clouds high in the sky look smaller.
        final s = c.$3 * cloudSize * (f.cam.focal / 620).clamp(0.55, 1.7);
        // Soft cloud: no saveLayer (an offscreen layer per cloud every
        // frame is costly on phones); semi-transparent ovals read the same.
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: 150 * s, height: 34 * s),
          paint,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(x - 34 * s, y - 12 * s),
            width: 84 * s,
            height: 34 * s,
          ),
          paint,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(x + 38 * s, y - 10 * s),
            width: 74 * s,
            height: 30 * s,
          ),
          paint,
        );
      }
      if (f.period == DayPeriod.evening && !heavy) {
        final sun = Offset(w * 0.5, horizonY);
        canvas.drawCircle(
          sun,
          130,
          Paint()
            ..shader = RadialGradient(
              colors: [
                const Color(0xFFFFD28C).withValues(alpha: 0.6),
                const Color(0xFFFFD28C).withValues(alpha: 0),
              ],
            ).createShader(Rect.fromCircle(center: sun, radius: 130)),
        );
      }
  }
}

class _GroundSpec {
  const _GroundSpec(this.rect, this.color, this.order);
  final Rect rect;
  final Color color;
  final int order;
}

/// Town ground layers: driveways, road strips and lane markings, built from
/// the same data the top-down backdrop uses.
final List<_GroundSpec> _townGround = _buildTownGround();

List<_GroundSpec> _buildTownGround() {
  final out = <_GroundSpec>[];

  // Driveways: paved aprons from every door to the street.
  const width = 132.0;
  const reach = 150.0;
  for (final lot in buildTownLocations()) {
    final Rect rect;
    if (lot.doorOnLeft) {
      final doorY = lot.doorY;
      rect = Rect.fromLTWH(lot.x - reach, doorY - width / 2, reach + 6, width);
    } else {
      final doorX = lot.doorX;
      rect = lot.doorOnTop
          ? Rect.fromLTWH(doorX - width / 2, lot.y - reach, width, reach + 6)
          : Rect.fromLTWH(
              doorX - width / 2,
              lot.y + lot.h - 6,
              width,
              reach + 6,
            );
    }
    out.add(_GroundSpec(rect, const Color(0xFF4A4A4A), 1));
  }

  // Asphalt and sidewalks in the backdrop's own paint order.
  final strips = buildTownRoads();
  for (var i = 0; i < strips.length; i++) {
    final s = strips[i];
    out.add(
      _GroundSpec(Rect.fromLTWH(s.x, s.y, s.w, s.h), Color(s.color), 10 + i),
    );
  }

  // Dashed centre lines, solid shoulders, zebra crossings, stop lines and
  // the vertical streets' centre dashes.
  const dashColor = Color(0xFFF2F2F2);
  const shoulderColor = Color(0xFFEDEDED);
  const stopColor = Color(0xD9F2F2F2);
  const dashLength = 90.0;
  const gap = 70.0;
  for (final top in kHighwayTops) {
    final asphaltTop = top - kHighwayWiden;
    final bottom = top + kHighwayHeight + kHighwayWiden;
    final centreY = top + kHighwayHeight / 2;
    for (var x = 40.0; x < kWorldWidth - dashLength; x += dashLength + gap) {
      out.add(
        _GroundSpec(
          Rect.fromLTWH(x, centreY - 4, dashLength, 8),
          dashColor,
          100,
        ),
      );
    }
    for (final y in [asphaltTop + 12, bottom - 20]) {
      out.add(
        _GroundSpec(Rect.fromLTWH(0, y, kWorldWidth, 6), shoulderColor, 101),
      );
    }
    for (final left in kVerticalStreetLefts) {
      for (var x = left + 14; x < left + kCrossStreetWidth - 14; x += 34) {
        out.add(
          _GroundSpec(
            Rect.fromLTWH(
            x,
            asphaltTop + 6,
            20,
            kHighwayHeight + kHighwayWiden * 2 - 12,
          ),
            dashColor,
            103,
          ),
        );
      }
    }
    out.add(
      _GroundSpec(
        Rect.fromLTWH(stopLineX(1) - 5, laneCenterY(top, 1) - 30, 10, 60),
        stopColor,
        102,
      ),
    );
    out.add(
      _GroundSpec(
        Rect.fromLTWH(stopLineX(-1) - 5, laneCenterY(top, -1) - 30, 10, 60),
        stopColor,
        102,
      ),
    );
  }
  for (final left in kVerticalStreetLefts) {
    for (var y = 40.0; y < kWorldHeight - dashLength; y += dashLength + gap) {
      if (kHighwayTops.any((t) => y > t - 40 && y < t + kHighwayHeight + 40)) {
        continue;
      }
      out.add(
        _GroundSpec(
          Rect.fromLTWH(left + kCrossStreetWidth / 2 - 4, y, 8, dashLength),
          dashColor,
          100,
        ),
      );
    }
  }
  return out;
}

List<_GroundSpec> _interiorGroundSpecs(InteriorLayout layout) {
  final out = <_GroundSpec>[];
  var order = 10;
  for (final p in layout.paths) {
    out.add(
      _GroundSpec(Rect.fromLTWH(p.x, p.y, p.w, p.h), Color(p.color), order++),
    );
  }
  for (final m in layout.floorMarks) {
    switch (m.kind) {
      case FloorMarkKind.rug:
      case FloorMarkKind.safetyLine:
      case FloorMarkKind.hazardTape:
      case FloorMarkKind.bayOutline:
        out.add(
          _GroundSpec(
            Rect.fromLTWH(m.x, m.y, m.w, m.h),
            Color(m.color),
            order++,
          ),
        );
      case FloorMarkKind.oilStain:
      case FloorMarkKind.tireTrack:
      case FloorMarkKind.lamp:
        break;
    }
  }
  // Thin rugs and mats are props with almost no height: lay them flat.
  for (final p in layout.props) {
    if (_propHeight(p) <= 4) {
      out.add(
        _GroundSpec(Rect.fromLTWH(p.x, p.y, p.w, p.h), Color(p.color), order++),
      );
    }
  }
  // Exit mat in front of the doorway.
  out.add(
    _GroundSpec(
      Rect.fromLTWH(
        layout.width / 2 - layout.doorWidth / 2,
        layout.height - 86,
        layout.doorWidth,
        56,
      ),
      const Color(0xFF3F7D5A),
      900,
    ),
  );
  return out;
}

void _paintGroundLayers(Canvas canvas, _Frame f, List<_GroundSpec> specs) {
  final cam = f.cam;
  final draws = <(_GroundSpec, double)>[];
  for (final s in specs) {
    final r = s.rect;
    if (!_inView(
      f,
      r.center.dx,
      r.center.dy,
      math.sqrt(r.width * r.width + r.height * r.height) * 0.5 + 40,
      maxDistance: 3200,
    )) {
      continue;
    }
    final dx = r.center.dx - cam.x;
    final dy = r.center.dy - cam.y;
    draws.add((s, math.sqrt(dx * dx + dy * dy)));
  }
  draws.sort((a, b) {
    final o = a.$1.order.compareTo(b.$1.order);
    if (o != 0) return o;
    return b.$2.compareTo(a.$2);
  });
  for (final d in draws) {
    final r = d.$1.rect;
    final vs = [
      cam.toCam(r.left, r.top, 0),
      cam.toCam(r.right, r.top, 0),
      cam.toCam(r.right, r.bottom, 0),
      cam.toCam(r.left, r.bottom, 0),
    ];
    final pts = _projectPoly(cam, vs);
    if (pts == null || !_onScreen(pts, f.screen)) continue;
    final depth = _polyDepth(vs);
    canvas.drawPath(
      Path()..addPolygon(pts, true),
      _fillPaint
        ..shader = null
        ..color = f.fogged(d.$1.color, depth),
    );
  }
}

/// Paints the grass base from the horizon down to the bottom of the screen,
/// tiled with the same grass_tile.png texture the top-down backdrop uses.
/// Cells are kept small enough that the per-triangle texture mapping still
/// reads as a ground plane in perspective.
/// Row-major 3x3 helpers used by the ground-plane projection.
List<double> _invert3(List<double> m) {
  final a = m[0], b = m[1], c = m[2];
  final d = m[3], e = m[4], f = m[5];
  final g = m[6], h = m[7], i = m[8];
  final det = a * (e * i - f * h) - b * (d * i - f * g) + c * (d * h - e * g);
  if (det.abs() < 1e-12) return const [1, 0, 0, 0, 1, 0, 0, 0, 1];
  final inv = 1.0 / det;
  return [
    (e * i - f * h) * inv,
    (c * h - b * i) * inv,
    (b * f - c * e) * inv,
    (f * g - d * i) * inv,
    (a * i - c * g) * inv,
    (c * d - a * f) * inv,
    (d * h - e * g) * inv,
    (b * g - a * h) * inv,
    (a * e - b * d) * inv,
  ];
}

List<double> _mul3(List<double> a, List<double> b) => [
  for (var r = 0; r < 3; r++)
    for (var c = 0; c < 3; c++)
      a[r * 3] * b[c] + a[r * 3 + 1] * b[3 + c] + a[r * 3 + 2] * b[6 + c],
];

/// Paints the grass base from the horizon down to the bottom of the screen.
/// The ground plane is drawn with one perspective-correct homography instead
/// of many big textured cells, so the tile stays fixed in the world and
/// never swims, cracks or shimmers while the player walks over it.
void _paintGrassGround(
  Canvas canvas,
  _Frame f,
  double groundTop,
  _AssetImage? grass,
) {
  final w = f.screen.width;
  final h = f.screen.height;
  if (groundTop >= h) return;
  final base = Rect.fromLTWH(0, groundTop, w, h - groundTop);
  canvas.drawRect(base, Paint()..color = const Color(0xFF6F9155));
  if (grass == null) return;
  final cam = f.cam;
  canvas.save();
  canvas.clipRect(base);
  // Build a world trapezoid that covers the whole visible ground between a
  // near depth and a far one. All four corners sit in front of the camera,
  // so the perspective transform stays stable at every look angle.
  final cosP = math.cos(cam.pitch);
  final sinP = math.sin(cam.pitch);
  // Use the actual camera eye height (standing or seated in a vehicle) so
  // the grass plane lines up with every other ground layer at any eye
  // height and any ride bob.
  final eyeZ = cam.eyeZ;
  final dep0 = math.max(15.0, eyeZ * sinP + 1.0);
  final dep1 = 2300.0;
  double hdepOf(double dep) => (dep - eyeZ * sinP) / math.max(cosP, 0.2);
  double lateralFor(double dep) => (w * 0.5 + 160) * dep / cam.focal;
  double wx(double d, double l) => cam.x + cam.fx * d + cam.rx * l;
  double wy(double d, double l) => cam.y + cam.fy * d + cam.ry * l;
  final h0 = hdepOf(dep0);
  final h1 = hdepOf(dep1);
  final l0 = lateralFor(dep0);
  final l1 = lateralFor(dep1);
  final world = [
    Offset(wx(h0, -l0), wy(h0, -l0)),
    Offset(wx(h0, l0), wy(h0, l0)),
    Offset(wx(h1, l1), wy(h1, l1)),
    Offset(wx(h1, -l1), wy(h1, -l1)),
  ];
  final screenPts = <Offset>[];
  for (final p in world) {
    final v = cam.toCam(p.dx, p.dy, 0);
    if (v.dep < _Cam.near) {
      canvas.restore();
      return;
    }
    final s = cam.project(v);
    if (!s.dx.isFinite || !s.dy.isFinite) {
      canvas.restore();
      return;
    }
    screenPts.add(s);
  }
  final hw = _squareToQuad(world);
  final hs = _squareToQuad(screenPts);
  final hws = _mul3(hs, _invert3(hw));
  final m = Float64List(16);
  m[0] = hws[0];
  m[4] = hws[1];
  m[12] = hws[2];
  m[1] = hws[3];
  m[5] = hws[4];
  m[13] = hws[5];
  m[3] = hws[6];
  m[7] = hws[7];
  m[15] = hws[8];
  m[10] = 1;
  canvas.transform(m);
  // Work in tile coordinates so the repeating grass image lines up with the
  // same world spacing the top-down map uses (one tile per 256 units).
  const tileWorld = 256.0;
  canvas.scale(tileWorld, tileWorld);
  final quad = Path()
    ..moveTo(world[0].dx / tileWorld, world[0].dy / tileWorld)
    ..lineTo(world[1].dx / tileWorld, world[1].dy / tileWorld)
    ..lineTo(world[2].dx / tileWorld, world[2].dy / tileWorld)
    ..lineTo(world[3].dx / tileWorld, world[3].dy / tileWorld)
    ..close();
  canvas.drawPath(quad, grass.tilePaint);
  canvas.restore();
}

void _paintHaze(Canvas canvas, _Frame f) {
  final h = f.screen.height;
  final y = f.horizonY;
  // Haze hugs the visible horizon; skip it when the horizon is off-screen.
  if (y <= 0 || y >= h) return;
  final rect = Rect.fromLTWH(0, y, f.screen.width, (h - y) * 0.3);
  canvas.drawRect(
    rect,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [f.fog, f.fog.withValues(alpha: 0)],
      ).createShader(rect),
  );
}

// ---------------------------------------------------------------------------
// Wall geometry
// ---------------------------------------------------------------------------

/// A vertical wall face: ground line A→B with an outward normal (nx, ny).
class _Face {
  const _Face(this.ax, this.ay, this.bx, this.by, this.nx, this.ny);
  final double ax;
  final double ay;
  final double bx;
  final double by;
  final double nx;
  final double ny;

  double get length {
    final dx = bx - ax;
    final dy = by - ay;
    return math.sqrt(dx * dx + dy * dy);
  }

  /// True when the camera is on the outward side of the wall plane.
  bool faces(_Cam cam) => (cam.x - ax) * nx + (cam.y - ay) * ny > 0;
}

List<_Face> _boxFaces(Rect r) => [
  _Face(r.left, r.top, r.right, r.top, 0, -1),
  _Face(r.left, r.bottom, r.right, r.bottom, 0, 1),
  _Face(r.left, r.top, r.left, r.bottom, -1, 0),
  _Face(r.right, r.top, r.right, r.bottom, 1, 0),
];

/// Directional light per wall orientation so blocks read as solid volumes.
/// The sun sits to the south-south-east: south faces are brightest, north
/// faces sit in shade, and east/west faces get distinct side tones.
double _faceShade(_Face face) {
  final s = 0.865 + 0.115 * face.ny + 0.06 * face.nx;
  return s.clamp(0.70, 1.0);
}

Color _shaded(Color c, double light) {
  if (light >= 1) return c;
  return Color.lerp(c, const Color(0xFF121826), 1 - light)!;
}

/// A rectangle painted onto a wall face: [u] along the face from A, [z] up
/// from the ground, [w] × [h] in world units. [bias] moves the draw order
/// slightly forward so panels sit on top of their wall.
class _Panel {
  const _Panel({
    required this.u,
    required this.z,
    required this.w,
    required this.h,
    required this.color,
    this.bias = 0.08,
  });
  final double u;
  final double z;
  final double w;
  final double h;
  final Color color;
  final double bias;
}

void _addWallQuad(
  List<_Item> items,
  _Frame f,
  _Face face,
  double u0,
  double u1,
  double z0,
  double z1,
  Color color, {
  double bias = 0.0,
  double? sortDepth,
  double? fogDepth,
}) {
  if (u1 <= u0 || z1 <= z0) return;
  final cam = f.cam;
  final len = face.length;
  if (len <= 0.001) return;
  final ux = (face.bx - face.ax) / len;
  final uy = (face.by - face.ay) / len;
  final x0 = face.ax + ux * u0;
  final y0 = face.ay + uy * u0;
  final x1 = face.ax + ux * u1;
  final y1 = face.ay + uy * u1;
  final vs = [
    cam.toCam(x0, y0, z0),
    cam.toCam(x1, y1, z0),
    cam.toCam(x1, y1, z1),
    cam.toCam(x0, y0, z1),
  ];
  final pts = _projectPoly(cam, vs, near: f.near);
  if (pts == null || !_onScreen(pts, f.screen)) return;
  final depth = (sortDepth ?? f.objectDepth ?? _polyDepth(vs)) - bias;
  if (!depth.isFinite) return;
  items.add(_PolyItem(pts, f.fogged(color, fogDepth ?? depth), depth));
}

// ---------------------------------------------------------------------------
// Labels and floating markers
// ---------------------------------------------------------------------------

void _addLabel(
  List<_Item> items,
  _Frame f,
  double wx,
  double wy,
  double wz,
  String text, {
  Color color = Colors.white,
  Color background = const Color(0xB32B211B),
  double worldHeight = 15,
  double maxDistance = 1300,
  FontWeight weight = FontWeight.w700,
  double minPx = 9.0,
  double maxPx = 22.0,
}) {
  if (text.isEmpty) return;
  final cam = f.cam;
  final c = cam.toCam(wx, wy, wz);
  if (c.dep < _Cam.near || c.dep > maxDistance) return;
  final p = cam.project(c);
  if (p.dx < -100 || p.dx > f.screen.width + 100) return;
  if (p.dy < -60 || p.dy > f.screen.height + 60) return;
  final px = (worldHeight * cam.focal / c.dep).clamp(minPx, maxPx);
  final tp = _fittedText(text, color, weight, px, f.screen.width * 0.55);
  items.add(
    _LabelItem(
      center: p,
      painter: tp,
      depth: c.hdep - 0.25,
      chip: true,
      background: background,
    ),
  );
}

/// Pulsing white ring that marks an interaction point, mirroring the
/// floating trigger markers of the top-down view.
void _addMarker(List<_Item> items, _Frame f, double wx, double wy, double wz) {
  final cam = f.cam;
  final c = cam.toCam(wx, wy, wz);
  if (c.dep < _Cam.near || c.dep > 1100) return;
  final p = cam.project(c);
  if (p.dx < -40 || p.dx > f.screen.width + 40) return;
  if (p.dy < -40 || p.dy > f.screen.height + 40) return;
  final pulse = (math.sin(f.time * 2.5) + 1) / 2;
  final scale = cam.focal / c.dep;
  final px = (4.5 + 2.5 * pulse) * scale;
  if (px < 2.5) return;
  items.add(
    _BillboardItem(
      px: p.dx,
      py: p.dy + math.sin(f.time * 2.5) * 1.5 * scale,
      scale: scale,
      depth: c.hdep - 0.3,
      paintLocal: (canvas) {
        canvas.drawCircle(
          Offset.zero,
          4.5 + 2.5 * pulse + 1.0,
          _strokePaint
            ..color = Colors.white.withValues(alpha: 40 + 120 * (1 - pulse))
            ..strokeWidth = 1.4,
        );
        canvas.drawCircle(
          Offset.zero,
          1.8,
          _fillPaint
            ..shader = null
            ..color = Colors.white.withValues(alpha: 0.86),
        );
      },
    ),
  );
}

// ---------------------------------------------------------------------------
// Contact-triggered border water ripples
// ---------------------------------------------------------------------------

/// Height of the ripple center on the border plane, just below eye height.
const double _rippleCenterZ = 54;

/// Furthest radius one ripple ring reaches before it fades out.
const double _rippleMaxRadius = 50;

/// How long a single ripple lives, in seconds.
const double _borderRippleDuration = 1.45;

/// Height below which the border plane meets the ground.
const double _rippleGroundZ = 1.5;

/// How far outside the map the invisible border plane stands. The body stops
/// at the map clamp, inside this plane, so the ripple always sits in front of
/// the camera where it can be seen.
const double _borderRippleOffset = 40;

/// A point on the outer border plane: [along] runs along the border and [z]
/// is height above the ground.
(double, double, double) _borderPlanePoint(
  WorldBorderSide side,
  double along,
  double z,
) {
  const off = _borderRippleOffset;
  return switch (side) {
    WorldBorderSide.north => (along, -off, z),
    WorldBorderSide.south => (along, kWorldHeight + off, z),
    WorldBorderSide.west => (-off, along, z),
    WorldBorderSide.east => (kWorldWidth + off, along, z),
  };
}

/// Draws every ripple that is still fading. Nothing is drawn when the list is
/// empty, so the barrier is invisible except right after a real collision.
void _addWorldBorderRipples(List<_Item> items, _Frame f) {
  for (final ripple in f.borderRipples) {
    final age = f.time - ripple.start;
    if (age < 0 || age >= ripple.duration) continue;
    _addBorderRipple(items, f, ripple, age);
  }
}

void _addBorderRipple(
  List<_Item> items,
  _Frame f,
  _BorderRipple ripple,
  double age,
) {
  final cam = f.cam;
  final t = (age / ripple.duration).clamp(0.0, 1.0).toDouble();
  final wc = _borderPlanePoint(ripple.side, ripple.along, _rippleCenterZ);
  if (!_inView(f, wc.$1, wc.$2, _rippleMaxRadius + 24, maxDistance: 700)) {
    return;
  }
  final centerCam = cam.toCam(wc.$1, wc.$2, wc.$3);
  if (centerCam.hdep <= _Cam.near || !centerCam.hdep.isFinite) return;
  final depth = centerCam.hdep;
  final scale = cam.focal / math.max(depth, 30.0);
  final appear = (age / 0.07).clamp(0.0, 1.0).toDouble();
  final fade = math.pow(1.0 - t, 1.8).toDouble();
  final strength = ripple.strength * appear * fade;
  if (strength <= 0.01) return;
  // Slightly softer at night so the ripples do not glow in the dark.
  final light = f.windowsLit ? 0.82 : 1.0;
  final highlightBase = f.fogged(const Color(0xFFF0FEFF), depth);
  final ringBase = f.fogged(const Color(0xFFB9F1FF), depth);
  final deepBase = f.fogged(const Color(0xFF2C8FC8), depth);
  final centerScreen = centerCam.dep >= _Cam.near
      ? cam.project(centerCam)
      : null;

  Path? bodyPath;
  Rect? bodyBounds;
  final strokes = <_RippleStroke>[];
  // Trailing rings are drawn first, so the leading wave stays crisp on top.
  // Follow-up ripples from a held push keep only two rings, to stay subtle.
  const delays = [0.0, 0.14, 0.28];
  const scales = [1.0, 0.93, 0.86];
  const alphas = [1.0, 0.55, 0.36];
  final ringCount = ripple.strength < 0.8 ? 2 : delays.length;
  for (var i = ringCount - 1; i >= 0; i--) {
    final delay = delays[i];
    if (t <= delay) continue;
    final rp = ((t - delay) / (1 - delay)).clamp(0.0, 1.0).toDouble();
    final expand = 1 - math.pow(1 - rp, 2.4).toDouble();
    final radius = _rippleMaxRadius * scales[i] * (0.06 + 0.94 * expand);
    final ringAlpha =
        ripple.strength *
        appear *
        math.pow(1 - rp, 1.6).toDouble() *
        alphas[i] *
        light;
    if (ringAlpha <= 0.012) continue;
    final phase = ripple.seed * 2.399 + i * 1.7;
    final pts = _sampleRippleRing(
      cam,
      ripple.side,
      ripple.along,
      radius,
      0.035 + i * 0.008,
      phase,
    );
    if (pts == null) continue;
    final width = ((0.36 - i * 0.05) * scale).clamp(1.1, 4.2).toDouble();
    final ringPath = _ripplePath(pts, close: true);
    final shiftLen = (radius * scale * 0.012).clamp(0.8, 3.0).toDouble();
    final refractPath = _ripplePath(
      pts,
      shift: Offset(shiftLen, shiftLen * 0.7),
      close: true,
    );
    // Darker offset rim: a cheap refraction body behind the bright ring.
    strokes.add(
      _RippleStroke(
        refractPath,
        _withAlpha(deepBase, 0.26 * ringAlpha),
        width * 1.15,
      ),
    );
    strokes.add(
      _RippleStroke(ringPath, _withAlpha(ringBase, 0.62 * ringAlpha), width),
    );
    if (centerScreen != null) {
      final radiusPx = radius * scale;
      // Bright top rim and a short upper-left glint.
      final topPts = [
        for (final p in pts)
          p != null && p.dy < centerScreen.dy - radiusPx * 0.12 ? p : null,
      ];
      final topPath = _ripplePath(topPts);
      strokes.add(
        _RippleStroke(
          topPath,
          _withAlpha(highlightBase, 0.78 * ringAlpha),
          width * 0.62,
        ),
      );
      final glintPts = [
        for (final p in pts)
          p != null &&
                  p.dx < centerScreen.dx &&
                  p.dy < centerScreen.dy - radiusPx * 0.35
              ? p
              : null,
      ];
      final glintPath = _ripplePath(glintPts);
      strokes.add(
        _RippleStroke(
          glintPath,
          _withAlpha(Colors.white, 0.92 * ringAlpha),
          width * 0.5,
        ),
      );
    }
    if (i == 0 && bodyPath == null) {
      bodyPath = _closedRipplePath(pts);
      if (bodyPath != null) bodyBounds = bodyPath.getBounds();
    }
  }
  // Faint membrane disc: the leading wave briefly shows the water surface.
  final bodyFade =
      ripple.strength * appear * math.pow(1 - t, 2.2).toDouble() * light;
  // Short contact glint hugging the exact collision point.
  Path? glowPath;
  var glowColor = Colors.transparent;
  final glowT = (t / 0.35).clamp(0.0, 1.0).toDouble();
  final glowAlpha =
      ripple.strength * appear * math.pow(1 - glowT, 2.2).toDouble() * 0.3;
  if (glowAlpha > 0.01) {
    final glowPts = _sampleRippleRing(
      cam,
      ripple.side,
      ripple.along,
      _rippleMaxRadius * (0.1 + 0.22 * glowT),
      0.0,
      0.0,
    );
    if (glowPts != null) glowPath = _closedRipplePath(glowPts);
    glowColor = _withAlpha(highlightBase, glowAlpha * light);
  }
  items.add(
    _BorderRippleItem(
      depth: depth - 0.02,
      bodyPath: bodyPath,
      bodyBounds: bodyBounds,
      bodyTop: _withAlpha(highlightBase, 0.075 * bodyFade),
      bodyMid: _withAlpha(ringBase, 0.05 * bodyFade),
      bodyBottom: _withAlpha(deepBase, 0.065 * bodyFade),
      glowPath: glowPath,
      glowColor: glowColor,
      strokes: strokes,
    ),
  );
}

/// Samples a circle on the border plane around the collision point and
/// projects it to screen space. Points below the ground or behind the camera
/// become null, so paths break there instead of crossing the view.
List<Offset?>? _sampleRippleRing(
  _Cam cam,
  WorldBorderSide side,
  double along,
  double radius,
  double wobble,
  double phase,
) {
  const steps = 44;
  final out = List<Offset?>.filled(steps, null);
  var visible = 0;
  for (var i = 0; i < steps; i++) {
    final angle = i * 2 * math.pi / steps;
    final rr =
        radius *
        (1 +
            wobble *
                (math.sin(2 * angle + phase) * 0.6 +
                    math.sin(3 * angle - phase * 1.7) * 0.4));
    final z = _rippleCenterZ + rr * math.sin(angle);
    if (z < _rippleGroundZ) continue;
    final w = _borderPlanePoint(side, along + rr * math.cos(angle), z);
    final c = cam.toCam(w.$1, w.$2, w.$3);
    if (c.dep < _Cam.near) continue;
    final p = cam.project(c);
    if (!p.dx.isFinite || !p.dy.isFinite) continue;
    out[i] = p;
    visible++;
  }
  return visible == 0 ? null : out;
}

/// Builds a stroked path from sampled ring points, lifting the pen where a
/// point is not visible so the line never jumps across the screen. A full
/// ring is closed so the first and last samples meet without a seam.
Path _ripplePath(
  List<Offset?> pts, {
  Offset shift = Offset.zero,
  bool close = false,
}) {
  final path = Path();
  var penDown = false;
  var allVisible = true;
  for (final p in pts) {
    if (p == null) {
      penDown = false;
      allVisible = false;
      continue;
    }
    final q = p + shift;
    if (penDown) {
      path.lineTo(q.dx, q.dy);
    } else {
      path.moveTo(q.dx, q.dy);
      penDown = true;
    }
  }
  if (close && allVisible && penDown) path.close();
  return path;
}

/// Closed filled path for the membrane disc; null when any point is hidden.
Path? _closedRipplePath(List<Offset?> pts) {
  if (pts.any((p) => p == null)) return null;
  return Path()..addPolygon([for (final p in pts) p!], true);
}

// ---------------------------------------------------------------------------
// Town
// ---------------------------------------------------------------------------

void _renderTown(
  Canvas canvas,
  _Frame f,
  TownWorld town, {
  VehicleComponent? skipVehicle,
  HelperNpc? helper,
  String? skipLocationId,
}) {
  _paintSky(canvas, f, stars: true);

  // Grass base under everything, tiled with the same grass_tile.png as the
  // top-down backdrop. Looking up pushes the horizon below the screen (no
  // ground visible); looking down moves it up, possibly off the top edge.
  final groundTop = f.horizonY.clamp(0.0, f.screen.height);
  if (groundTop < f.screen.height) {
    _paintGrassGround(canvas, f, groundTop, _assetImage('grass_tile.png'));
  }

  _paintGroundLayers(canvas, f, _townGround);
  // New central circular space: park footpaths, ring highway and sides.
  if (_inView(
    f,
    kFountainX,
    kFountainY,
    kRingOuterSidewalkRadius + 80,
    maxDistance: 2600,
  )) {
    _paintTownRingGround(canvas, f);
  }
  // Roads that join the ring highway to the town grid.
  _paintRingConnectorsGround(canvas, f);

  // Flat painted ground covers for the open-air lots (park, plaza, beach,
  // fishing area, amusement park).
  for (final b in town.buildings) {
    if (b.location.id == skipLocationId) continue;
    if (_isOpenLot(b.location.id)) {
      final loc = b.location;
      final radius = math.sqrt(loc.w * loc.w + loc.h * loc.h) * 0.5 + 80;
      if (_inView(
        f,
        loc.x + loc.w * 0.5,
        loc.y + loc.h * 0.5,
        radius,
        maxDistance: 2400,
      )) {
        _paintOpenLotGround(canvas, f, loc);
      }
    }
  }

  // Landmark centre fountain plaza at the heart of the town.
  if (_inView(
    f,
    kFountainX,
    kFountainY,
    kFountainPlazaRadius + 70,
    maxDistance: 2400,
  )) {
    _paintCenterFountainGround(canvas, f);
  }

  // Soft contact/cast shadows sit on the ground beneath every solid thing.
  _paintTownShadows(canvas, f, town);

  _paintHaze(canvas, f);

  final items = <_Item>[];
  // Ground decals under the depth-sorted scene (gate floor rings/pads and
  // the like), so they never draw over the player, buildings or the gate.
  final groundItems = <_Item>[];

  for (final b in town.buildings) {
    if (b.location.id == skipLocationId) continue;
    if (_isOpenLot(b.location.id)) {
      _addOpenLotObjects(items, f, b.location);
    } else {
      _addBuilding(items, f, b);
    }
  }
  if (_inView(
    f,
    kFountainX,
    kFountainY,
    kFountainPlazaRadius + 150,
    maxDistance: 2400,
  )) {
    _addCenterFountain(items, f);
  }
  for (final g in town.gates) {
    _addGate(items, f, g);
    _addGateEntryArrow(items, groundItems, f, g);
  }
  for (final prop in town.streetProps) {
    _addStreetProp(items, f, prop);
  }
  for (final bin in town.trashBins) {
    _addTrashBin(items, f, bin);
  }
  for (final atm in town.children.whereType<AtmProp>()) {
    _addAtm(items, f, atm);
  }
  for (final ped in town.pedestrians) {
    _addPedestrian(items, f, ped);
  }
  for (final marker in town.children.whereType<NpcMarker>()) {
    _addNpcMarker(items, f, marker);
  }
  if (helper != null) _addHelper(items, f, helper);
  for (final v in town.vehicles) {
    if (!identical(v, skipVehicle)) _addVehicle(items, f, v);
  }
  for (final v in town.crossVehicles) {
    if (!identical(v, skipVehicle)) _addVehicle(items, f, v);
  }
  for (final s in town.signals) {
    _addSignal(items, f, s);
  }

  _addWorldBorderRipples(items, f);

  _paintItems(canvas, groundItems);
  _paintItems(canvas, items);
}
