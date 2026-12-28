import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../../models/location_dialogue.dart';

/// Arch style of the fixed overthrow that spans the gate pillars.
enum GateArch { arch, gothic, flat, timber }

/// Finial that sits on top of each gate pillar.
enum GateFinial { lantern, ball, spear }

/// Small crest emblem set into the arch medallion.
enum GateEmblem {
  house,
  bell,
  cross,
  cup,
  coin,
  gear,
  book,
  cart,
  pizza,
  plus,
  forks,
  bubbles,
  flower,
  tree,
  bag,
  shield,
  chip,
  balloon,
  sun,
  fish,
  crown,
}

/// Per-building look of the entrance gate: pillar masonry, metal finish,
/// arch style, pillar finial and crest emblem.
class GateTheme {
  final Color pillar;
  final Color pillarShade;
  final Color cap;
  final Color metal;
  final Color accent;
  final Color light;
  final GateArch arch;
  final GateFinial finial;
  final GateEmblem emblem;

  const GateTheme({
    required this.pillar,
    required this.pillarShade,
    required this.cap,
    required this.metal,
    required this.accent,
    required this.light,
    required this.arch,
    required this.finial,
    required this.emblem,
  });
}

/// The gate look of every town building. Each one echoes the building it
/// guards: the church gets stone and a pointed gothic arch, the bank marble
/// columns with brass bars, the café timber posts with a lantern, and so on.
class GateThemes {
  static const GateTheme fallback = GateTheme(
    pillar: Color(0xFFC7C1B5),
    pillarShade: Color(0xFF9C968A),
    cap: Color(0xFF6E6A61),
    metal: Color(0xFF2C3034),
    accent: Color(0xFFB88A3E),
    light: Color(0xFFFFE08A),
    arch: GateArch.arch,
    finial: GateFinial.ball,
    emblem: GateEmblem.house,
  );

  static const Map<String, GateTheme> _themes = {
    'home': GateTheme(
      pillar: Color(0xFFE2CDA6),
      pillarShade: Color(0xFFC2A87E),
      cap: Color(0xFFB5654A),
      metal: Color(0xFF2F3437),
      accent: Color(0xFFD9734E),
      light: Color(0xFFFFE08A),
      arch: GateArch.arch,
      finial: GateFinial.lantern,
      emblem: GateEmblem.house,
    ),
    'school': GateTheme(
      pillar: Color(0xFFE9DFC4),
      pillarShade: Color(0xFFC9BC98),
      cap: Color(0xFF3E6FB0),
      metal: Color(0xFF2B3440),
      accent: Color(0xFFE0B33A),
      light: Color(0xFFFFE08A),
      arch: GateArch.arch,
      finial: GateFinial.ball,
      emblem: GateEmblem.bell,
    ),
    'church': GateTheme(
      pillar: Color(0xFFB9B4A8),
      pillarShade: Color(0xFF948F83),
      cap: Color(0xFF857F72),
      metal: Color(0xFF26262B),
      accent: Color(0xFF8E6BB8),
      light: Color(0xFFFFE4A0),
      arch: GateArch.gothic,
      finial: GateFinial.lantern,
      emblem: GateEmblem.cross,
    ),
    'workplace': GateTheme(
      pillar: Color(0xFF8B5E3C),
      pillarShade: Color(0xFF6B4429),
      cap: Color(0xFF3B2A1E),
      metal: Color(0xFF2A2A2A),
      accent: Color(0xFFE8C07A),
      light: Color(0xFFFFD98A),
      arch: GateArch.timber,
      finial: GateFinial.lantern,
      emblem: GateEmblem.cup,
    ),
    'bank': GateTheme(
      pillar: Color(0xFFE7E3D8),
      pillarShade: Color(0xFFC8C2B4),
      cap: Color(0xFFB9B3A2),
      metal: Color(0xFFC9A227),
      accent: Color(0xFFC9A227),
      light: Color(0xFFFFE08A),
      arch: GateArch.flat,
      finial: GateFinial.ball,
      emblem: GateEmblem.coin,
    ),
    'repair': GateTheme(
      pillar: Color(0xFF8796A1),
      pillarShade: Color(0xFF64727C),
      cap: Color(0xFFF2C230),
      metal: Color(0xFF2F3439),
      accent: Color(0xFFF2C230),
      light: Color(0xFFFFE08A),
      arch: GateArch.flat,
      finial: GateFinial.ball,
      emblem: GateEmblem.gear,
    ),
    'bookstore': GateTheme(
      pillar: Color(0xFFA8553A),
      pillarShade: Color(0xFF7F3E2A),
      cap: Color(0xFFE8DCC3),
      metal: Color(0xFF262626),
      accent: Color(0xFFD9A441),
      light: Color(0xFFFFE08A),
      arch: GateArch.arch,
      finial: GateFinial.lantern,
      emblem: GateEmblem.book,
    ),
    'supermarket': GateTheme(
      pillar: Color(0xFF6FAE84),
      pillarShade: Color(0xFF4E8561),
      cap: Color(0xFFF1F4EF),
      metal: Color(0xFF2E3A31),
      accent: Color(0xFFE2574C),
      light: Color(0xFFFFE08A),
      arch: GateArch.flat,
      finial: GateFinial.ball,
      emblem: GateEmblem.cart,
    ),
    'pizzahut': GateTheme(
      pillar: Color(0xFFB23A2E),
      pillarShade: Color(0xFF8A2A21),
      cap: Color(0xFFF3E9DA),
      metal: Color(0xFF262221),
      accent: Color(0xFFF2B233),
      light: Color(0xFFFFE08A),
      arch: GateArch.arch,
      finial: GateFinial.lantern,
      emblem: GateEmblem.pizza,
    ),
    'hospital': GateTheme(
      pillar: Color(0xFFF2F5F8),
      pillarShade: Color(0xFFD3DCE4),
      cap: Color(0xFF9FC6DD),
      metal: Color(0xFF7E93A3),
      accent: Color(0xFFD9534F),
      light: Color(0xFFFFF2CC),
      arch: GateArch.flat,
      finial: GateFinial.ball,
      emblem: GateEmblem.plus,
    ),
    'restaurant': GateTheme(
      pillar: Color(0xFFC97B4A),
      pillarShade: Color(0xFF9E5B32),
      cap: Color(0xFFF1E2C4),
      metal: Color(0xFF2B2622),
      accent: Color(0xFFE0A03C),
      light: Color(0xFFFFD98A),
      arch: GateArch.arch,
      finial: GateFinial.lantern,
      emblem: GateEmblem.forks,
    ),
    'laundry': GateTheme(
      pillar: Color(0xFF9CC7E8),
      pillarShade: Color(0xFF74A3C9),
      cap: Color(0xFFF4F8FB),
      metal: Color(0xFF3D6E93),
      accent: Color(0xFFBFE3F7),
      light: Color(0xFFE8F6FF),
      arch: GateArch.flat,
      finial: GateFinial.ball,
      emblem: GateEmblem.bubbles,
    ),
    'plaza': GateTheme(
      pillar: Color(0xFFC3BEB4),
      pillarShade: Color(0xFF9C978C),
      cap: Color(0xFF56704B),
      metal: Color(0xFF2E3133),
      accent: Color(0xFF7FA65A),
      light: Color(0xFFFFE08A),
      arch: GateArch.arch,
      finial: GateFinial.lantern,
      emblem: GateEmblem.flower,
    ),
    'park': GateTheme(
      pillar: Color(0xFF7A6142),
      pillarShade: Color(0xFF5C482F),
      cap: Color(0xFF46603A),
      metal: Color(0xFF2F3A2F),
      accent: Color(0xFF6FAE4B),
      light: Color(0xFFFFE08A),
      arch: GateArch.timber,
      finial: GateFinial.ball,
      emblem: GateEmblem.tree,
    ),
    'mall': GateTheme(
      pillar: Color(0xFFE8B7C7),
      pillarShade: Color(0xFFC48FA1),
      cap: Color(0xFFF5E7C8),
      metal: Color(0xFFB8865B),
      accent: Color(0xFFE06C8A),
      light: Color(0xFFFFE0E8),
      arch: GateArch.arch,
      finial: GateFinial.lantern,
      emblem: GateEmblem.bag,
    ),
    'police': GateTheme(
      pillar: Color(0xFF2C4470),
      pillarShade: Color(0xFF1E3050),
      cap: Color(0xFFC7D2E3),
      metal: Color(0xFF1C1F24),
      accent: Color(0xFF3E7BFA),
      light: Color(0xFF7FB2FF),
      arch: GateArch.flat,
      finial: GateFinial.lantern,
      emblem: GateEmblem.shield,
    ),
    'computer': GateTheme(
      pillar: Color(0xFF3E4C59),
      pillarShade: Color(0xFF2A353F),
      cap: Color(0xFF1F2A33),
      metal: Color(0xFF202A33),
      accent: Color(0xFF37E0D8),
      light: Color(0xFF7FF5EE),
      arch: GateArch.flat,
      finial: GateFinial.ball,
      emblem: GateEmblem.chip,
    ),
    'amusement': GateTheme(
      pillar: Color(0xFFF2C14E),
      pillarShade: Color(0xFFD19E2E),
      cap: Color(0xFFE2574C),
      metal: Color(0xFF2D2A2E),
      accent: Color(0xFF3E8FE0),
      light: Color(0xFFFFE08A),
      arch: GateArch.arch,
      finial: GateFinial.ball,
      emblem: GateEmblem.balloon,
    ),
    'beach': GateTheme(
      pillar: Color(0xFFD9C6A5),
      pillarShade: Color(0xFFB49F7C),
      cap: Color(0xFF39B7C4),
      metal: Color(0xFF5D6B70),
      accent: Color(0xFFF2B33D),
      light: Color(0xFFFFE9B0),
      arch: GateArch.timber,
      finial: GateFinial.lantern,
      emblem: GateEmblem.sun,
    ),
    'fishing': GateTheme(
      pillar: Color(0xFF4E86A8),
      pillarShade: Color(0xFF386584),
      cap: Color(0xFFD9C6A5),
      metal: Color(0xFF2B333A),
      accent: Color(0xFFE9D7A8),
      light: Color(0xFFFFE4A8),
      arch: GateArch.timber,
      finial: GateFinial.ball,
      emblem: GateEmblem.fish,
    ),
    'hotel': GateTheme(
      pillar: Color(0xFFEDE0C8),
      pillarShade: Color(0xFFCBB896),
      cap: Color(0xFFC9A227),
      metal: Color(0xFFC9A227),
      accent: Color(0xFFC9A227),
      light: Color(0xFFFFE08A),
      arch: GateArch.arch,
      finial: GateFinial.lantern,
      emblem: GateEmblem.crown,
    ),
  };

  static GateTheme forId(String locationId) => _themes[locationId] ?? fallback;
}

/// A closed metal-bar gate in front of a town building's doorway.
///
/// The gate spans the driveway a short step outside the wall. While closed
/// its barred leaves block the way to the door, and the two short side
/// railings tie the pillars back to the wall so nobody can slip around.
/// Walking up to it swings the leaves open (they close again once the
/// player walks away), so the gate is the only way into the entrance.
class EntranceGate extends PositionComponent {
  final String locationId;

  /// Gate centre in world space. A left gate's [doorX] is the gate line
  /// beside the west wall and [gateY] is the centre of the opening.
  final double doorX;
  final double gateY;
  final double wallY;
  final bool doorOnTop;
  final bool doorOnLeft;
  final GateTheme theme;

  /// Distance from the building wall to the gate line.
  static const double clearance = 26;

  /// Half of the clear opening between the pillars.
  static const double openHalf = 56;

  static const double pillarW = 16;
  static const double pillarH = 60;

  /// The gate starts opening when the player is this close to its center.
  static const double openRadius = 40;

  /// The gate closes again once the player is this far away.
  static const double closeRadius = 96;

  static const double openSeconds = 0.45;
  static const double closeSeconds = 0.6;

  /// Maximum swing of each leaf, in radians (~76 degrees).
  static const double maxSwing = 1.33;

  /// Slope of the hotel's west wall in the lot art (world dx per dy). A
  /// left gate is drawn slanted by this angle so its line, pillars and
  /// paved court follow the slanted wall instead of cutting straight across.
  static const double leftWallSlant = 0.47;

  /// Slant angle of a left gate line, matched to [leftWallSlant].
  static final double leftWallAngle = math.atan(leftWallSlant);

  /// Local x of the slanted west wall at the door line, and the local y
  /// where the wall base starts below its vertical back edge (hotel.png).
  static const double _leftWallX = 57.3;
  static const double _leftWallCornerY = -29.3;

  /// Collision stays until the leaves are mostly open.
  static const double _passableAt = 0.72;

  /// Logical open state (true from the moment the player walks up).
  bool open = false;

  /// Animation progress: 0 = closed, 1 = fully open.
  double _amount = 0;

  EntranceGate._(LocationModel location)
    : locationId = location.id,
      doorX = location.doorOnLeft ? location.x - clearance : location.doorX,
      gateY = location.doorOnLeft
          ? location.doorY
          : (location.doorOnTop
                ? location.y - clearance
                : location.y + location.h + clearance),
      wallY = location.doorOnLeft
          ? location.x
          : (location.doorOnTop ? location.y : location.y + location.h),
      doorOnTop = location.doorOnTop,
      doorOnLeft = location.doorOnLeft,
      theme = GateThemes.forId(location.id),
      super(
        position: Vector2(
          location.doorOnLeft ? location.x - clearance : location.doorX,
          location.doorOnLeft
              ? location.doorY
              : (location.doorOnTop
                    ? location.y - clearance
                    : location.y + location.h + clearance),
        ),
        // Above pedestrians, vehicles and the player like the other
        // standing street pieces.
        priority: 110,
        anchor: Anchor.topLeft,
      );

  factory EntranceGate.forLocation(LocationModel location) =>
      EntranceGate._(location);

  /// The gate line in world space, used while the barred leaves block the
  /// doorway.
  Rect get gateRect => doorOnLeft
      ? Rect.fromLTRB(doorX - 4, gateY - openHalf, doorX + 4, gateY + openHalf)
      : Rect.fromLTRB(doorX - openHalf, gateY - 4, doorX + openHalf, gateY + 4);

  /// Solid post + side railing on the left of the opening.
  Rect get leftSideRect => _sideRect(left: true);

  /// Solid post + side railing on the right of the opening.
  Rect get rightSideRect => _sideRect(left: false);

  Rect _sideRect({required bool left}) {
    final inner = openHalf;
    final outer = openHalf + pillarW + 2;
    if (doorOnLeft) {
      final y0 = left ? gateY - outer : gateY + inner;
      final y1 = left ? gateY - inner : gateY + outer;
      // Front lip of the pillar base toward the street, back edge at the wall.
      final front = doorX - 6;
      return Rect.fromLTRB(front, y0, wallY, y1);
    }
    final x0 = left ? doorX - outer : doorX + inner;
    final x1 = left ? doorX - inner : doorX + outer;
    // Front lip of the pillar base toward the street, back edge at the wall.
    final front = gateY + (doorOnTop ? -6 : 6);
    final y0 = math.min(wallY, front);
    final y1 = math.max(wallY, front);
    return Rect.fromLTRB(x0, y0, x1, y1);
  }

  /// Animation progress of the leaves: 0 = closed, 1 = fully open.
  double get openAmount => _amount;

  /// True when the barred leaves stop the player. Collision follows the
  /// swing so the gate is passable only once it is mostly open.
  bool get blocks => _amount < _passableAt;

  /// True when the doorway behind the gate can be used: the player must
  /// have reached the gate and opened it.
  bool get allowsEntry => open;

  @override
  Rect toRect() =>
      blocks ? gateRect : const Rect.fromLTWH(-100000, -100000, 0, 0);

  /// Opens the gate as the player (or a visiting townsperson, [walkerNear])
  /// walks up, closes it again once they walk away. `dt` drives the leaf
  /// swing; closing waits for the leaves so nobody is snapped through a
  /// half-closed gate.
  void updateState(
    double dt,
    double playerX,
    double playerY, {
    bool walkerNear = false,
  }) {
    final dx = playerX - doorX;
    final dy = playerY - gateY;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist <= openRadius || walkerNear) {
      open = true;
    } else if (dist >= closeRadius) {
      open = false;
    }
    if (open) {
      _amount = math.min(1, _amount + dt / openSeconds);
    } else {
      _amount = math.max(0, _amount - dt / closeSeconds);
    }
  }

  // ---------------------------------------------------------------------
  // Painting
  // ---------------------------------------------------------------------

  @override
  void render(Canvas canvas) {
    if (doorOnLeft) {
      canvas.save();
      canvas.rotate(-leftWallAngle);
      _paintLeftRails(canvas);
      _paintLeftLeaves(canvas);
      _paintLeftArch(canvas);
      _paintLeftPillar(canvas, -1);
      _paintLeftPillar(canvas, 1);
      canvas.restore();
      return;
    }
    // Everything is drawn in local space: x=0 is the center of the opening,
    // y=0 the gate line on the ground, negative y rising toward the camera.
    _paintWings(canvas);
    _paintLeaves(canvas);
    _paintArch(canvas);
    _paintPillar(canvas, -1);
    _paintPillar(canvas, 1);
  }

  /// Paves the gate floor and draws its ground shadow. A separate, low
  /// priority [GateFloor] component calls this so the player always draws
  /// above the floor connected to every gate.
  void renderFloor(Canvas canvas) {
    if (doorOnLeft) {
      canvas.save();
      canvas.rotate(-leftWallAngle);
      _paintLeftApron(canvas);
      canvas.restore();
      return;
    }
    _paintForecourt(canvas);
    _paintShadow(canvas);
  }

  double get _inward => doorOnTop ? 1.0 : -1.0;
  double get _outward => -_inward;

  // ---------------------------------------------------------------------
  // Left-facing gate drawn from directly above
  // ---------------------------------------------------------------------
  //
  // The other gates face the camera, so their front elevation reads well in
  // the top view. A gate on a west wall cannot show a front elevation, so it
  // is drawn as a true overhead view instead: x=0 is the gate line, +x runs
  // east to the building wall, and y runs north-south along the opening.
  // The hotel's west wall is slanted in its lot art, so the whole left gate
  // (floor included) is rotated by [leftWallAngle] to follow that wall.

  /// Local x of the building wall at [localY] in the slanted gate frame.
  double _leftWallLocalX(double localY) => localY <= _leftWallCornerY
      ? _leftWallX + leftWallSlant * (_leftWallCornerY - localY)
      : _leftWallX;

  /// Paved apron between the gate line and the west wall.
  void _paintLeftApron(Canvas canvas) {
    final top = -(openHalf + pillarW + 4);
    // Run the paved apron under the wall so the building art hides its far
    // edge and the court visibly joins the slanted wall.
    final rect = Rect.fromLTRB(-5, top, _leftWallLocalX(top) + 3, -top);
    final base = Color.lerp(
      const Color(0xFFA39F97),
      theme.accent,
      0.12,
    )!.withValues(alpha: 0.95);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(4)),
      Paint()..color = base,
    );
    // Brick courses for a hand-laid look.
    final joint = Paint()
      ..color = Colors.black.withValues(alpha: 0.14)
      ..strokeWidth = 1;
    final width = rect.width;
    for (final f in const [0.34, 0.67]) {
      final x = rect.left + width * f;
      canvas.drawLine(Offset(x, rect.top + 3), Offset(x, rect.bottom - 3), joint);
    }
    for (final dy in const [-36.0, 0.0, 36.0]) {
      canvas.drawLine(
        Offset(rect.left + 2, dy),
        Offset(rect.left + width * 0.34, dy),
        joint,
      );
      canvas.drawLine(
        Offset(rect.left + width * 0.67, dy + 18),
        Offset(rect.right - 2, dy + 18),
        joint,
      );
    }
    // Threshold slab across the gate line.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: const Offset(0, 0),
          width: 10,
          height: openHalf * 2 + 6,
        ),
        const Radius.circular(3),
      ),
      Paint()..color = Color.lerp(theme.cap, Colors.black, 0.12)!,
    );
  }

  /// Short iron railings that tie each gate pillar back to the west wall.
  void _paintLeftRails(Canvas canvas) {
    final metal = Paint()
      ..color = theme.metal
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    final shadow = Paint()
      ..color = const Color(0x30000000)
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;
    for (final side in const [-1.0, 1.0]) {
      final y = side * (openHalf + pillarW / 2);
      final x0 = 0.0; // hidden under the pillar cap
      final x1 = _leftWallLocalX(y) - 1;
      canvas.drawLine(
        Offset(x0 + 1.5, y + 3),
        Offset(x1 + 1.5, y + 3),
        shadow,
      );
      canvas.drawLine(Offset(x0, y), Offset(x1, y), metal);
      // Spear finial pointing into the wall end.
      final tip = Path()
        ..moveTo(x1 + 5, y)
        ..lineTo(x1 - 0.5, y - 3.2)
        ..lineTo(x1 - 2, y)
        ..lineTo(x1 - 0.5, y + 3.2)
        ..close();
      canvas.drawPath(tip, Paint()..color = theme.metal);
      canvas.drawCircle(
        Offset(x1 - 1.8, y),
        1.9,
        Paint()..color = theme.accent,
      );
    }
  }

  /// Both barred gate leaves seen from above, swinging outward (west) from
  /// the pillars along the ground plane.
  void _paintLeftLeaves(Canvas canvas) {
    final t = _amount;
    final swing = t * t * (3 - 2 * t);
    final theta = maxSwing * swing;
    final cosT = math.cos(theta);
    final sinT = math.sin(theta);
    const len = openHalf;
    // The leaves sit a little inside the arch so both stay readable from
    // above: the arch is the outer gold bow, the barred leaves sit under it.
    const baseX = 4.0;
    final leafMetal = Color.lerp(theme.metal, Colors.black, 0.2)!;
    final metal = Paint()
      ..color = leafMetal
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final dark = Paint()..color = Color.lerp(theme.metal, Colors.black, 0.4)!;

    for (final s in const [-1.0, 1.0]) {
      final hinge = Offset(baseX, s * openHalf);
      final dir = Offset(-sinT, -s * cosT);
      final perp = Offset(-dir.dy, dir.dx);
      Offset at(double u) => hinge + dir * (len * u);

      // Soft shadow on the ground under the leaf.
      canvas.drawLine(
        at(0.05) + const Offset(2.5, 3.5),
        at(0.95) + const Offset(2.5, 3.5),
        Paint()
          ..color = const Color(0x33000000)
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round,
      );

      // Side rails of the leaf frame.
      metal.strokeWidth = 2.4;
      for (final o in const [-3.0, 3.0]) {
        canvas.drawLine(at(0.02) + perp * o, at(0.98) + perp * o, metal);
      }
      // Thin light edge so the leaf reads over the stone apron.
      canvas.drawLine(
        at(0.02) + perp * -3.6,
        at(0.98) + perp * -3.6,
        Paint()
          ..color = theme.light.withValues(alpha: 0.45)
          ..strokeWidth = 0.9
          ..strokeCap = StrokeCap.round,
      );
      // Cross rungs.
      for (final u in const [0.14, 0.32, 0.5, 0.68, 0.86]) {
        final p = at(u);
        canvas.drawLine(
          p - perp * 3.6,
          p + perp * 3.6,
          metal..strokeWidth = 2.0,
        );
        // Spear top seen as a small gold finial on the rail.
        canvas.drawCircle(p, 2.0, Paint()..color = theme.accent);
        canvas.drawCircle(
          p - const Offset(0.6, 0.6),
          0.7,
          Paint()..color = Colors.white.withValues(alpha: 0.55),
        );
      }
      // Ornamental rosette near the meeting edge.
      final r = at(0.8);
      canvas.drawCircle(r, 4.8, dark);
      canvas.drawCircle(r, 4.0, Paint()..color = theme.metal);
      canvas.drawCircle(r, 2.3, Paint()..color = theme.accent);
      canvas.drawCircle(r, 1.0, dark);

      // Hinge shaft.
      canvas.drawCircle(hinge, 3.6, dark);
      canvas.drawCircle(
        hinge - const Offset(0.7, 0.7),
        1.2,
        Paint()..color = Colors.white.withValues(alpha: 0.4),
      );
    }
  }

  /// Fixed overthrow above the leaves, seen from above as a gold beam that
  /// bows toward the street with the building's crest medallion.
  void _paintLeftArch(Canvas canvas) {
    final py = openHalf + pillarW / 2;
    Path bow(double dx) => Path()
      ..moveTo(0, -py)
      ..quadraticBezierTo(dx, 0, 0, py);

    canvas.save();
    canvas.translate(3, 4);
    canvas.drawPath(
      bow(-16),
      Paint()
        ..color = const Color(0x33000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();

    canvas.drawPath(
      bow(-16),
      Paint()
        ..color = theme.metal
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.6
        ..strokeCap = StrokeCap.round,
    );
    // Thin highlight along the street-side edge of the beam.
    canvas.drawPath(
      bow(-18.8),
      Paint()
        ..color = theme.light.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
    _drawMedallion(canvas, const Offset(-8, 0), 14.5);
  }

  /// One pillar seen from above: base block, cap slab and finial top.
  void _paintLeftPillar(Canvas canvas, double side) {
    final cy = side * (openHalf + pillarW / 2);
    const cx = 0.0;

    // Ground shadow.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + 3.5, cy + 3),
        width: 36,
        height: 27,
      ),
      Paint()..color = const Color(0x33000000),
    );

    // Masonry shaft block.
    final base = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy), width: 28, height: 28),
      const Radius.circular(4),
    );
    canvas.drawRRect(base, Paint()..color = theme.pillar);
    canvas.save();
    canvas.clipRRect(base);
    canvas.drawRect(
      Rect.fromLTRB(cx, cy - 14, cx + 14, cy + 14),
      Paint()..color = theme.pillarShade.withValues(alpha: 0.6),
    );
    canvas.drawRect(
      Rect.fromLTRB(cx - 14, cy - 14, cx - 10, cy + 14),
      Paint()..color = Colors.white.withValues(alpha: 0.3),
    );
    canvas.restore();
    canvas.drawRRect(
      base,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // Cap slab.
    final cap = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy), width: 20, height: 20),
      const Radius.circular(4),
    );
    canvas.drawRRect(cap, Paint()..color = theme.cap);
    canvas.drawRRect(
      cap,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    canvas.drawRect(
      Rect.fromLTWH(cx - 8, cy - 8, 16, 2),
      Paint()..color = Colors.white.withValues(alpha: 0.32),
    );

    // Finial on top of the cap.
    switch (theme.finial) {
      case GateFinial.lantern:
        canvas.drawCircle(
          Offset(cx, cy),
          16,
          Paint()..color = theme.light.withValues(alpha: 0.28),
        );
        canvas.drawCircle(Offset(cx, cy), 8.6, Paint()..color = theme.metal);
        canvas.drawCircle(Offset(cx, cy), 6.2, Paint()..color = theme.light);
        canvas.drawCircle(
          Offset(cx - 2, cy - 2.2),
          2.0,
          Paint()..color = Colors.white.withValues(alpha: 0.75),
        );
        break;
      case GateFinial.ball:
        canvas.drawCircle(
          Offset(cx, cy),
          6.4,
          Paint()..color = Color.lerp(theme.cap, Colors.black, 0.22)!,
        );
        canvas.drawCircle(
          Offset(cx - 1.8, cy - 2.0),
          1.8,
          Paint()..color = Colors.white.withValues(alpha: 0.55),
        );
        break;
      case GateFinial.spear:
        final tip = Path()
          ..moveTo(cx, cy - 8)
          ..lineTo(cx + 3.2, cy)
          ..lineTo(cx, cy + 8)
          ..lineTo(cx - 3.2, cy)
          ..close();
        canvas.drawPath(tip, Paint()..color = theme.metal);
        canvas.drawCircle(Offset(cx, cy), 2.0, Paint()..color = theme.accent);
        break;
    }
  }

  /// Paved entrance court between the gate and the building wall.
  void _paintForecourt(Canvas canvas) {
    final top = math.min(_inward * clearance, 0.0);
    const depth = clearance;
    final rect = Rect.fromLTWH(-openHalf, top, openHalf * 2, depth);
    final base = Color.lerp(
      const Color(0xFF8E8A84),
      theme.accent,
      0.24,
    )!.withValues(alpha: 0.92);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(4)),
      Paint()..color = base,
    );
    // Brick courses for a hand-laid look.
    final joint = Paint()
      ..color = Colors.black.withValues(alpha: 0.14)
      ..strokeWidth = 1;
    for (final f in const [0.34, 0.67]) {
      final y = top + depth * f;
      canvas.drawLine(Offset(-openHalf + 3, y), Offset(openHalf - 3, y), joint);
    }
    for (final dx in const [-28.0, 0.0, 28.0]) {
      canvas.drawLine(
        Offset(dx, top + 2),
        Offset(dx, top + depth * 0.34),
        joint,
      );
      canvas.drawLine(
        Offset(dx + 14, top + depth * 0.67),
        Offset(dx + 14, top + depth - 2),
        joint,
      );
    }
    // Threshold slab across the gate line.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: const Offset(0, 1),
          width: openHalf * 2 + 6,
          height: 10,
        ),
        const Radius.circular(3),
      ),
      Paint()..color = Color.lerp(theme.cap, Colors.black, 0.12)!,
    );
  }

  void _paintShadow(Canvas canvas) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(0, 5 + _outward * 4),
        width: openHalf * 2 + 44,
        height: 20,
      ),
      Paint()..color = const Color(0x2A000000),
    );
  }

  /// Short iron railings that tie each gate pillar back to the building
  /// wall, closing the sides of the entrance court.
  void _paintWings(Canvas canvas) {
    final metal = Paint()
      ..color = theme.metal
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    final rail = Paint()
      ..color = theme.metal
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    final end = _inward * clearance;
    final y0 = math.min(0.0, end);
    final y1 = math.max(0.0, end);
    for (final side in const [-1.0, 1.0]) {
      final x = side * (openHalf + pillarW / 2);
      // Two rails running back to the wall.
      for (final h in const [24.0, 11.0]) {
        canvas.drawLine(Offset(x, y0 - h), Offset(x, y1 - h), rail);
      }
      // Bar with a spear finial at the wall end.
      final gy = end;
      canvas.drawLine(Offset(x, gy - 3), Offset(x, gy - 27), metal);
      _spear(canvas, Offset(x, gy - 27), 5.5);
    }
  }

  void _spear(Canvas canvas, Offset top, double h) {
    final p = Path()
      ..moveTo(top.dx, top.dy - h)
      ..lineTo(top.dx + 2.4, top.dy - h * 0.35)
      ..lineTo(top.dx, top.dy + 0.5)
      ..lineTo(top.dx - 2.4, top.dy - h * 0.35)
      ..close();
    canvas.drawPath(p, Paint()..color = theme.metal);
    canvas.drawCircle(
      Offset(top.dx, top.dy - h - 2),
      1.9,
      Paint()..color = theme.accent,
    );
  }

  /// Both barred gate leaves, swinging outward from the pillars.
  void _paintLeaves(Canvas canvas) {
    final t = _amount;
    final swing = t * t * (3 - 2 * t);
    final theta = maxSwing * swing;
    final cosT = math.cos(theta);
    final sinT = math.sin(theta);
    final rise = switch (theme.arch) {
      GateArch.arch => 10.0,
      GateArch.gothic => 16.0,
      GateArch.flat => 0.0,
      GateArch.timber => 0.0,
    };
    final baseH = theme.arch == GateArch.timber ? 38.0 : 44.0;
    const len = openHalf;

    final metal = Paint()
      ..color = theme.metal
      ..strokeCap = StrokeCap.round;
    final dark = Paint()..color = Color.lerp(theme.metal, Colors.black, 0.35)!;

    for (final s in const [-1.0, 1.0]) {
      Offset ground(double u) =>
          Offset(s * openHalf - s * len * u * cosT, _outward * len * u * sinT);
      double topH(double u) => baseH + rise * u;

      // Soft shadow on the ground under the leaf.
      final g0 = ground(0.05);
      final g1 = ground(0.95);
      canvas.drawLine(
        g0 + const Offset(0, 3),
        g1 + const Offset(0, 3),
        Paint()
          ..color = const Color(0x26000000)
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round,
      );

      // Bottom rail.
      metal.strokeWidth = 3.2;
      canvas.drawLine(
        ground(0.04) - const Offset(0, 6),
        ground(0.97) - const Offset(0, 6),
        metal,
      );

      // Top rail, rising toward the center so the closed pair forms an arch.
      metal.strokeWidth = 3.0;
      final topPath = Path();
      for (var i = 0; i <= 8; i++) {
        final u = 0.03 + 0.94 * i / 8;
        final p = ground(u) - Offset(0, topH(u));
        if (i == 0) {
          topPath.moveTo(p.dx, p.dy);
        } else {
          topPath.lineTo(p.dx, p.dy);
        }
      }
      canvas.drawPath(topPath, metal..style = PaintingStyle.stroke);
      metal.style = PaintingStyle.fill;

      // Mid rail for extra depth (skipped on the flat modern styles).
      if (theme.arch == GateArch.arch || theme.arch == GateArch.gothic) {
        final mid = Paint()
          ..color = theme.metal
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round;
        final mp = Path();
        for (var i = 0; i <= 6; i++) {
          final u = 0.05 + 0.9 * i / 6;
          final p = ground(u) - Offset(0, topH(u) * 0.55);
          if (i == 0) {
            mp.moveTo(p.dx, p.dy);
          } else {
            mp.lineTo(p.dx, p.dy);
          }
        }
        canvas.drawPath(mp, mid);
      }

      // Vertical bars with spear tips.
      for (var i = 1; i <= 6; i++) {
        final u = i / 7;
        final g = ground(u);
        final top = g - Offset(0, topH(u));
        metal.strokeWidth = 2.0;
        canvas.drawLine(g - const Offset(0, 6), top, metal);
        _spear(canvas, top, 6.5);
      }

      // Ornamental ring near the meeting edge.
      final g = ground(0.8);
      final ringC = Offset(g.dx, g.dy - topH(0.8) * 0.56);
      final rx = 8.5 * math.max(0.28, cosT);
      canvas.drawOval(
        Rect.fromCenter(center: ringC, width: rx * 2, height: 15),
        Paint()
          ..color = theme.metal
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
      canvas.drawOval(
        Rect.fromCenter(center: ringC, width: rx * 0.8, height: 5.5),
        Paint()
          ..color = theme.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );

      // Hinge shaft.
      dark.strokeWidth = 3.4;
      canvas.drawLine(
        ground(0) - const Offset(0, 5),
        ground(0) - Offset(0, baseH + 8),
        dark,
      );
    }
  }

  /// Fixed overthrow above the leaves: arch, gothic braces, flat beam or a
  /// timber headboard, with the building's crest medallion in the center.
  void _paintArch(Canvas canvas) {
    final px = openHalf + pillarW / 2;
    final bar = Paint()
      ..color = theme.metal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final thin = Paint()
      ..color = theme.metal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    double medallionY;
    switch (theme.arch) {
      case GateArch.arch:
        final p = Path()
          ..moveTo(-px, -pillarH)
          ..quadraticBezierTo(0, -pillarH - 46, px, -pillarH);
        canvas.drawPath(p, bar);
        final inner = Path()
          ..moveTo(-openHalf + 4, -pillarH + 6)
          ..quadraticBezierTo(0, -pillarH - 22, openHalf - 4, -pillarH + 6);
        canvas.drawPath(inner, thin);
        for (final dx in const [-36.0, -18.0, 18.0, 36.0]) {
          final y = -pillarH - 23 * (1 - (dx * dx) / (px * px)) + 2;
          canvas.drawLine(Offset(dx, y), Offset(dx, -pillarH + 8), thin);
        }
        medallionY = -pillarH - 23;
        break;
      case GateArch.gothic:
        final p = Path()
          ..moveTo(-px, -pillarH)
          ..lineTo(0, -pillarH - 32)
          ..lineTo(px, -pillarH);
        canvas.drawPath(p, bar);
        // Stone trefoil under the apex.
        for (final o in const [
          Offset(0, -pillarH - 14),
          Offset(-13, -pillarH - 4),
          Offset(13, -pillarH - 4),
        ]) {
          canvas.drawCircle(o, 5.6, thin);
        }
        medallionY = -pillarH - 34;
        break;
      case GateArch.flat:
        final beamTop = -pillarH - 12.0;
        final beamBottom = -pillarH - 4.0;
        canvas.drawLine(Offset(-px - 2, beamTop), Offset(px + 2, beamTop), bar);
        canvas.drawLine(
          Offset(-px - 2, beamBottom),
          Offset(px + 2, beamBottom),
          bar,
        );
        for (final dx in [-px - 2, px + 2]) {
          canvas.drawLine(Offset(dx, beamTop), Offset(dx, beamBottom), bar);
        }
        for (final dx in const [-38.0, -19.0, 19.0, 38.0]) {
          canvas.drawLine(Offset(dx, beamTop), Offset(dx, beamBottom), thin);
        }
        medallionY = -pillarH - 8;
        break;
      case GateArch.timber:
        final beam = RRect.fromRectAndRadius(
          Rect.fromLTWH(-px - 4, -pillarH - 16, (px + 4) * 2, 11),
          const Radius.circular(3),
        );
        canvas.drawRRect(beam, Paint()..color = theme.cap);
        canvas.drawRRect(
          beam,
          Paint()
            ..color = Colors.black.withValues(alpha: 0.22)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
        // Corner brackets tying the beam into the posts.
        for (final s in const [-1.0, 1.0]) {
          final brace = Path()
            ..moveTo(s * (px - 2), -pillarH + 8)
            ..lineTo(s * (px - 2), -pillarH - 5)
            ..lineTo(s * (px - 16), -pillarH - 5);
          canvas.drawPath(brace, thin);
        }
        medallionY = -pillarH - 9;
        break;
    }
    _drawMedallion(canvas, Offset(0, medallionY), 13.5);
  }

  void _paintPillar(Canvas canvas, double side) {
    final cx = side * (openHalf + pillarW / 2);
    const w = pillarW;
    final bodyTop = -pillarH + 6;
    final bodyH = pillarH + 2;

    // Ground shadow.
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, 4), width: w + 18, height: 14),
      Paint()..color = const Color(0x30000000),
    );

    // Masonry shaft.
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - w / 2, bodyTop, w, bodyH),
      const Radius.circular(2),
    );
    canvas.drawRRect(body, Paint()..color = theme.pillar);
    canvas.drawRect(
      Rect.fromLTWH(cx + 0.5, bodyTop, w / 2 - 0.5, bodyH),
      Paint()..color = theme.pillarShade.withValues(alpha: 0.6),
    );
    canvas.drawRect(
      Rect.fromLTWH(cx - w / 2, bodyTop, 2.4, bodyH),
      Paint()..color = Colors.white.withValues(alpha: 0.3),
    );
    // Block courses.
    final joint = Paint()
      ..color = theme.pillarShade
      ..strokeWidth = 1.3;
    for (final f in const [0.3, 0.6]) {
      final y = bodyTop + bodyH * f;
      canvas.drawLine(Offset(cx - w / 2, y), Offset(cx + w / 2, y), joint);
    }
    // Accent stripe on the front face.
    canvas.drawRect(
      Rect.fromLTWH(cx - w / 2 + 2, bodyTop + 9, w - 4, 5),
      Paint()..color = theme.accent,
    );

    // Cap slab.
    final cap = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - w / 2 - 4, -pillarH - 6, w + 8, 12),
      const Radius.circular(3),
    );
    canvas.drawRRect(cap, Paint()..color = theme.cap);
    canvas.drawRect(
      Rect.fromLTWH(cx - w / 2 - 4, -pillarH + 3, w + 8, 3),
      Paint()..color = Colors.black.withValues(alpha: 0.22),
    );

    // Finial on top of the cap.
    final topY = -pillarH - 6;
    switch (theme.finial) {
      case GateFinial.lantern:
        // Soft halo.
        canvas.drawCircle(
          Offset(cx, topY - 13),
          15,
          Paint()..color = theme.light.withValues(alpha: 0.22),
        );
        // Bracket, glass and roof.
        canvas.drawRect(
          Rect.fromLTWH(cx - 2, topY - 4, 4, 5),
          Paint()..color = theme.metal,
        );
        final glass = RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 5.5, topY - 17, 11, 13),
          const Radius.circular(2),
        );
        canvas.drawRRect(glass, Paint()..color = theme.light);
        canvas.drawRRect(
          glass,
          Paint()
            ..color = theme.metal
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
        canvas.drawLine(
          Offset(cx, topY - 16),
          Offset(cx, topY - 5),
          Paint()
            ..color = theme.metal.withValues(alpha: 0.55)
            ..strokeWidth = 1,
        );
        final roof = Path()
          ..moveTo(cx - 7.5, topY - 16)
          ..lineTo(cx, topY - 23)
          ..lineTo(cx + 7.5, topY - 16)
          ..close();
        canvas.drawPath(roof, Paint()..color = theme.metal);
        break;
      case GateFinial.ball:
        canvas.drawCircle(
          Offset(cx, topY - 7),
          6.2,
          Paint()..color = Color.lerp(theme.cap, Colors.black, 0.22)!,
        );
        canvas.drawCircle(
          Offset(cx - 1.8, topY - 9),
          1.8,
          Paint()..color = Colors.white.withValues(alpha: 0.55),
        );
        break;
      case GateFinial.spear:
        canvas.drawRect(
          Rect.fromLTWH(cx - 2, topY - 8, 4, 8),
          Paint()..color = theme.metal,
        );
        _spear(canvas, Offset(cx, topY - 8), 11);
        break;
    }
  }

  void _drawMedallion(Canvas canvas, Offset c, double r) {
    canvas.drawCircle(
      c + const Offset(0, 1.5),
      r + 1,
      Paint()..color = const Color(0x40000000),
    );
    canvas.drawCircle(c, r, Paint()..color = theme.accent);
    canvas.drawCircle(c, r * 0.82, Paint()..color = const Color(0xFF20262B));
    canvas.drawCircle(
      c,
      r * 0.82,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
    final fg = Color.lerp(theme.accent, Colors.white, 0.55)!;
    _drawEmblem(canvas, c, r * 0.5, fg, const Color(0xFF20262B));
  }

  void _drawEmblem(Canvas canvas, Offset c, double r, Color fg, Color bg) {
    final fill = Paint()..color = fg;
    final line = Paint()
      ..color = fg
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.3, r * 0.3)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final punch = Paint()..color = bg;

    switch (theme.emblem) {
      case GateEmblem.house:
        canvas.drawPath(
          Path()
            ..moveTo(c.dx - r, c.dy - r * 0.05)
            ..lineTo(c.dx, c.dy - r)
            ..lineTo(c.dx + r, c.dy - r * 0.05)
            ..close(),
          fill,
        );
        canvas.drawRect(
          Rect.fromLTRB(
            c.dx - r * 0.62,
            c.dy - r * 0.05,
            c.dx + r * 0.62,
            c.dy + r * 0.9,
          ),
          fill,
        );
        canvas.drawRect(
          Rect.fromLTRB(
            c.dx - r * 0.16,
            c.dy + r * 0.3,
            c.dx + r * 0.16,
            c.dy + r * 0.9,
          ),
          punch,
        );
        break;
      case GateEmblem.bell:
        canvas.drawPath(
          Path()
            ..moveTo(c.dx - r * 0.8, c.dy + r * 0.35)
            ..quadraticBezierTo(
              c.dx - r * 0.72,
              c.dy - r * 0.85,
              c.dx,
              c.dy - r * 0.9,
            )
            ..quadraticBezierTo(
              c.dx + r * 0.72,
              c.dy - r * 0.85,
              c.dx + r * 0.8,
              c.dy + r * 0.35,
            )
            ..close(),
          fill,
        );
        canvas.drawCircle(Offset(c.dx, c.dy - r * 0.98), r * 0.18, fill);
        canvas.drawCircle(Offset(c.dx, c.dy + r * 0.62), r * 0.22, fill);
        break;
      case GateEmblem.cross:
        canvas.drawRect(
          Rect.fromLTRB(c.dx - r * 0.17, c.dy - r, c.dx + r * 0.17, c.dy + r),
          fill,
        );
        canvas.drawRect(
          Rect.fromLTRB(
            c.dx - r * 0.65,
            c.dy - r * 0.42,
            c.dx + r * 0.65,
            c.dy - r * 0.08,
          ),
          fill,
        );
        break;
      case GateEmblem.cup:
        canvas.drawPath(
          Path()
            ..moveTo(c.dx - r * 0.68, c.dy - r * 0.45)
            ..lineTo(c.dx - r * 0.48, c.dy + r * 0.5)
            ..lineTo(c.dx + r * 0.38, c.dy + r * 0.5)
            ..lineTo(c.dx + r * 0.62, c.dy - r * 0.45)
            ..close(),
          fill,
        );
        canvas.drawArc(
          Rect.fromCircle(
            center: Offset(c.dx + r * 0.62, c.dy),
            radius: r * 0.32,
          ),
          -1.4,
          2.8,
          false,
          line,
        );
        canvas.drawRect(
          Rect.fromLTRB(
            c.dx - r * 0.85,
            c.dy + r * 0.72,
            c.dx + r * 0.85,
            c.dy + r * 0.95,
          ),
          fill,
        );
        break;
      case GateEmblem.coin:
        canvas.drawCircle(c, r * 0.95, line..strokeWidth = r * 0.28);
        line.strokeWidth = math.max(1.3, r * 0.26);
        canvas.drawLine(
          Offset(c.dx, c.dy - r * 0.58),
          Offset(c.dx, c.dy + r * 0.58),
          line,
        );
        canvas.drawLine(
          Offset(c.dx - r * 0.32, c.dy - r * 0.18),
          Offset(c.dx + r * 0.32, c.dy - r * 0.18),
          line,
        );
        canvas.drawLine(
          Offset(c.dx - r * 0.32, c.dy + r * 0.18),
          Offset(c.dx + r * 0.32, c.dy + r * 0.18),
          line,
        );
        break;
      case GateEmblem.gear:
        canvas.drawCircle(c, r * 0.58, fill);
        final tooth = Paint()
          ..color = fg
          ..strokeWidth = r * 0.34
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          canvas.drawLine(
            c + Offset(math.cos(a), math.sin(a)) * r * 0.68,
            c + Offset(math.cos(a), math.sin(a)) * r * 0.98,
            tooth,
          );
        }
        canvas.drawCircle(c, r * 0.26, punch);
        break;
      case GateEmblem.book:
        canvas.drawPath(
          Path()
            ..moveTo(c.dx - r, c.dy - r * 0.55)
            ..quadraticBezierTo(
              c.dx - r * 0.5,
              c.dy - r * 0.88,
              c.dx,
              c.dy - r * 0.45,
            )
            ..lineTo(c.dx, c.dy + r * 0.82)
            ..quadraticBezierTo(
              c.dx - r * 0.5,
              c.dy + r * 0.42,
              c.dx - r,
              c.dy + r * 0.72,
            )
            ..close(),
          fill,
        );
        canvas.drawPath(
          Path()
            ..moveTo(c.dx + r, c.dy - r * 0.55)
            ..quadraticBezierTo(
              c.dx + r * 0.5,
              c.dy - r * 0.88,
              c.dx,
              c.dy - r * 0.45,
            )
            ..lineTo(c.dx, c.dy + r * 0.82)
            ..quadraticBezierTo(
              c.dx + r * 0.5,
              c.dy + r * 0.42,
              c.dx + r,
              c.dy + r * 0.72,
            )
            ..close(),
          fill,
        );
        canvas.drawLine(
          Offset(c.dx, c.dy - r * 0.45),
          Offset(c.dx, c.dy + r * 0.82),
          line
            ..strokeWidth = math.max(1.1, r * 0.18)
            ..color = bg,
        );
        line.color = fg;
        break;
      case GateEmblem.cart:
        canvas.drawLine(
          Offset(c.dx - r * 0.95, c.dy - r * 0.62),
          Offset(c.dx - r * 0.55, c.dy - r * 0.62),
          line,
        );
        canvas.drawLine(
          Offset(c.dx - r * 0.55, c.dy - r * 0.62),
          Offset(c.dx - r * 0.28, c.dy + r * 0.3),
          line,
        );
        canvas.drawLine(
          Offset(c.dx - r * 0.28, c.dy + r * 0.3),
          Offset(c.dx + r * 0.72, c.dy + r * 0.3),
          line,
        );
        canvas.drawLine(
          Offset(c.dx - r * 0.55, c.dy - r * 0.2),
          Offset(c.dx + r * 0.92, c.dy - r * 0.2),
          line,
        );
        canvas.drawLine(
          Offset(c.dx + r * 0.92, c.dy - r * 0.2),
          Offset(c.dx + r * 0.72, c.dy + r * 0.3),
          line,
        );
        canvas.drawCircle(
          Offset(c.dx - r * 0.2, c.dy + r * 0.72),
          r * 0.17,
          fill,
        );
        canvas.drawCircle(
          Offset(c.dx + r * 0.55, c.dy + r * 0.72),
          r * 0.17,
          fill,
        );
        break;
      case GateEmblem.pizza:
        canvas.drawPath(
          Path()
            ..moveTo(c.dx, c.dy + r * 0.95)
            ..lineTo(c.dx - r * 0.85, c.dy - r * 0.55)
            ..quadraticBezierTo(
              c.dx,
              c.dy - r * 0.92,
              c.dx + r * 0.85,
              c.dy - r * 0.55,
            )
            ..close(),
          fill,
        );
        for (final o in const [
          Offset(0, -0.28),
          Offset(-0.3, 0.02),
          Offset(0.32, 0.05),
        ]) {
          canvas.drawCircle(c + Offset(o.dx * r, o.dy * r), r * 0.14, punch);
        }
        break;
      case GateEmblem.plus:
        canvas.drawRect(
          Rect.fromLTRB(c.dx - r * 0.26, c.dy - r, c.dx + r * 0.26, c.dy + r),
          fill,
        );
        canvas.drawRect(
          Rect.fromLTRB(c.dx - r, c.dy - r * 0.26, c.dx + r, c.dy + r * 0.26),
          fill,
        );
        break;
      case GateEmblem.forks:
        final fx = c.dx - r * 0.4;
        final tine = Paint()
          ..color = fg
          ..strokeWidth = r * 0.2
          ..strokeCap = StrokeCap.round;
        for (final dx in const [-0.32, 0.0, 0.32]) {
          canvas.drawLine(
            Offset(fx + r * dx, c.dy - r * 0.95),
            Offset(fx + r * dx, c.dy - r * 0.18),
            tine,
          );
        }
        canvas.drawLine(
          Offset(fx - r * 0.32, c.dy - r * 0.18),
          Offset(fx + r * 0.32, c.dy - r * 0.18),
          tine,
        );
        canvas.drawLine(
          Offset(fx, c.dy - r * 0.18),
          Offset(fx, c.dy + r * 0.9),
          tine,
        );
        final kx = c.dx + r * 0.42;
        canvas.drawPath(
          Path()
            ..moveTo(kx, c.dy - r * 0.95)
            ..quadraticBezierTo(
              kx + r * 0.32,
              c.dy - r * 0.35,
              kx,
              c.dy + r * 0.05,
            )
            ..lineTo(kx - r * 0.2, c.dy + r * 0.05)
            ..lineTo(kx - r * 0.2, c.dy - r * 0.95)
            ..close(),
          fill,
        );
        canvas.drawLine(
          Offset(kx - r * 0.1, c.dy + r * 0.05),
          Offset(kx - r * 0.1, c.dy + r * 0.9),
          tine,
        );
        break;
      case GateEmblem.bubbles:
        canvas.drawCircle(
          Offset(c.dx - r * 0.35, c.dy + r * 0.28),
          r * 0.44,
          line,
        );
        canvas.drawCircle(
          Offset(c.dx + r * 0.45, c.dy - r * 0.08),
          r * 0.32,
          line,
        );
        canvas.drawCircle(
          Offset(c.dx - r * 0.05, c.dy - r * 0.55),
          r * 0.2,
          fill,
        );
        break;
      case GateEmblem.flower:
        for (var i = 0; i < 5; i++) {
          final a = -math.pi / 2 + i * 2 * math.pi / 5;
          canvas.drawCircle(
            c + Offset(math.cos(a), math.sin(a)) * r * 0.52,
            r * 0.33,
            fill,
          );
        }
        canvas.drawCircle(c, r * 0.27, punch);
        break;
      case GateEmblem.tree:
        canvas.drawRect(
          Rect.fromLTRB(
            c.dx - r * 0.14,
            c.dy + r * 0.2,
            c.dx + r * 0.14,
            c.dy + r * 0.95,
          ),
          fill,
        );
        canvas.drawCircle(Offset(c.dx, c.dy - r * 0.25), r * 0.58, fill);
        canvas.drawCircle(
          Offset(c.dx - r * 0.42, c.dy + r * 0.05),
          r * 0.38,
          fill,
        );
        canvas.drawCircle(
          Offset(c.dx + r * 0.42, c.dy + r * 0.05),
          r * 0.38,
          fill,
        );
        break;
      case GateEmblem.bag:
        canvas.drawPath(
          Path()
            ..moveTo(c.dx - r * 0.68, c.dy - r * 0.35)
            ..lineTo(c.dx + r * 0.68, c.dy - r * 0.35)
            ..lineTo(c.dx + r * 0.82, c.dy + r * 0.88)
            ..lineTo(c.dx - r * 0.82, c.dy + r * 0.88)
            ..close(),
          fill,
        );
        canvas.drawArc(
          Rect.fromCircle(
            center: Offset(c.dx, c.dy - r * 0.38),
            radius: r * 0.42,
          ),
          math.pi,
          math.pi,
          false,
          line,
        );
        break;
      case GateEmblem.shield:
        canvas.drawPath(
          Path()
            ..moveTo(c.dx, c.dy - r * 0.95)
            ..quadraticBezierTo(
              c.dx + r * 0.85,
              c.dy - r * 0.72,
              c.dx + r * 0.86,
              c.dy - r * 0.1,
            )
            ..quadraticBezierTo(
              c.dx + r * 0.82,
              c.dy + r * 0.62,
              c.dx,
              c.dy + r * 0.95,
            )
            ..quadraticBezierTo(
              c.dx - r * 0.82,
              c.dy + r * 0.62,
              c.dx - r * 0.86,
              c.dy - r * 0.1,
            )
            ..quadraticBezierTo(
              c.dx - r * 0.85,
              c.dy - r * 0.72,
              c.dx,
              c.dy - r * 0.95,
            )
            ..close(),
          fill,
        );
        canvas.drawCircle(Offset(c.dx, c.dy), r * 0.24, punch);
        break;
      case GateEmblem.chip:
        final box = RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: r * 1.15, height: r * 1.15),
          Radius.circular(r * 0.18),
        );
        canvas.drawRRect(box, fill);
        final pin = Paint()
          ..color = fg
          ..strokeWidth = math.max(1.2, r * 0.2)
          ..strokeCap = StrokeCap.round;
        for (final o in const [-0.3, 0.3]) {
          final d = r * o;
          canvas.drawLine(
            Offset(c.dx + d, c.dy - r * 0.6),
            Offset(c.dx + d, c.dy - r * 0.95),
            pin,
          );
          canvas.drawLine(
            Offset(c.dx + d, c.dy + r * 0.6),
            Offset(c.dx + d, c.dy + r * 0.95),
            pin,
          );
          canvas.drawLine(
            Offset(c.dx - r * 0.6, c.dy + d),
            Offset(c.dx - r * 0.95, c.dy + d),
            pin,
          );
          canvas.drawLine(
            Offset(c.dx + r * 0.6, c.dy + d),
            Offset(c.dx + r * 0.95, c.dy + d),
            pin,
          );
        }
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c, width: r * 0.5, height: r * 0.5),
            Radius.circular(r * 0.08),
          ),
          punch,
        );
        break;
      case GateEmblem.balloon:
        canvas.drawCircle(Offset(c.dx, c.dy - r * 0.28), r * 0.66, fill);
        canvas.drawPath(
          Path()
            ..moveTo(c.dx - r * 0.16, c.dy + r * 0.38)
            ..lineTo(c.dx + r * 0.16, c.dy + r * 0.38)
            ..lineTo(c.dx, c.dy + r * 0.56)
            ..close(),
          fill,
        );
        canvas.drawPath(
          Path()
            ..moveTo(c.dx, c.dy + r * 0.56)
            ..quadraticBezierTo(
              c.dx - r * 0.3,
              c.dy + r * 0.78,
              c.dx + r * 0.12,
              c.dy + r * 0.95,
            ),
          line,
        );
        break;
      case GateEmblem.sun:
        canvas.drawCircle(c, r * 0.48, fill);
        final ray = Paint()
          ..color = fg
          ..strokeWidth = math.max(1.4, r * 0.22)
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          canvas.drawLine(
            c + Offset(math.cos(a), math.sin(a)) * r * 0.72,
            c + Offset(math.cos(a), math.sin(a)) * r * 1.0,
            ray,
          );
        }
        break;
      case GateEmblem.fish:
        canvas.drawOval(
          Rect.fromCenter(center: c, width: r * 1.7, height: r * 0.95),
          fill,
        );
        canvas.drawPath(
          Path()
            ..moveTo(c.dx + r * 0.62, c.dy)
            ..lineTo(c.dx + r * 1.05, c.dy - r * 0.5)
            ..lineTo(c.dx + r * 1.05, c.dy + r * 0.5)
            ..close(),
          fill,
        );
        canvas.drawCircle(
          Offset(c.dx - r * 0.42, c.dy - r * 0.08),
          r * 0.13,
          punch,
        );
        break;
      case GateEmblem.crown:
        canvas.drawPath(
          Path()
            ..moveTo(c.dx - r * 0.9, c.dy + r * 0.5)
            ..lineTo(c.dx - r * 0.95, c.dy - r * 0.5)
            ..lineTo(c.dx - r * 0.42, c.dy - r * 0.05)
            ..lineTo(c.dx, c.dy - r * 0.8)
            ..lineTo(c.dx + r * 0.42, c.dy - r * 0.05)
            ..lineTo(c.dx + r * 0.95, c.dy - r * 0.5)
            ..lineTo(c.dx + r * 0.9, c.dy + r * 0.5)
            ..close(),
          fill,
        );
        canvas.drawRect(
          Rect.fromLTRB(
            c.dx - r * 0.9,
            c.dy + r * 0.62,
            c.dx + r * 0.9,
            c.dy + r * 0.92,
          ),
          fill,
        );
        for (final dx in const [-0.95, 0.0, 0.95]) {
          canvas.drawCircle(
            Offset(c.dx + dx * r, c.dy - r * (dx == 0 ? 0.86 : 0.56)),
            r * 0.14,
            fill,
          );
        }
        break;
    }
  }
}

/// Paved floor and ground shadow of an [EntranceGate].
///
/// Kept on its own low-priority component so it draws beneath the buildings,
/// the player and the gate structure itself: the player always walks on top
/// of the floor connected to every gate.
class GateFloor extends PositionComponent {
  final EntranceGate gate;

  GateFloor(this.gate)
    : super(
        position: gate.position.clone(),
        priority: 5,
        anchor: Anchor.topLeft,
      );

  @override
  void render(Canvas canvas) => gate.renderFloor(canvas);
}
