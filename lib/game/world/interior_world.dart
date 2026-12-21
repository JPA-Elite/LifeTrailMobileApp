import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;
import '../player/stick_figure.dart';
import '../../models/prop_features.dart';
import 'interactable.dart';
import 'interior_data.dart';
import 'life_world.dart';

/// The scene *inside* a building: a room with walls, furniture and a doorway
/// back out to the town. Built from an [InteriorLayout].
class InteriorWorld extends LifeWorld {
  final InteriorLayout layout;
  final void Function(Interactable?) onNearestChanged;

  final List<PositionComponent> _solids = [];
  final List<Interactable> _interactables = [];
  final List<InteriorNpcBlock> _npcBlocks = [];
  ExitDoor? _exitDoor;

  /// Player feet position fed in by LifeGame each frame (like the town's
  /// traffic feed). Drives furniture depth-sorting below.
  Vector2? playerPosition;

  InteriorWorld({required this.layout, required this.onNearestChanged});

  static const double wallThickness = 24;
  static const double backWallHeight = 150;
  static const double doorHeight = 68;

  @override
  Vector2 get worldSize => Vector2(layout.width, layout.height);

  /// Center of the doorway in the bottom wall.
  Vector2 get doorPosition =>
      Vector2(layout.width / 2, layout.height - doorHeight / 2);

  /// Where the player appears when they walk in, just inside the doorway.
  Vector2 get entrySpawn => Vector2(layout.width / 2, layout.entryY);

  @override
  List<PositionComponent> solidBounds() => _solids;

  @override
  List<Interactable> interactables() => [?_exitDoor, ..._interactables];

  @override
  Future<void> onLoad() async {
    final w = layout.width;
    final h = layout.height;

    add(_FloorBackdrop(layout: layout));

    // Back wall along the top, then thinner side walls and a bottom wall
    // split by the doorway so the player can stand in the exit.
    _addSolid(
      RectangleComponent(
        position: Vector2.zero(),
        size: Vector2(w, backWallHeight),
        paint: Paint()..color = Color(layout.wallColor),
      ),
    );
    final trim = Paint()..color = Color(layout.trimColor);
    _addSolid(
      RectangleComponent(
        position: Vector2(0, backWallHeight),
        size: Vector2(wallThickness, h - backWallHeight),
        paint: trim,
      ),
    );
    _addSolid(
      RectangleComponent(
        position: Vector2(w - wallThickness, backWallHeight),
        size: Vector2(wallThickness, h - backWallHeight),
        paint: trim,
      ),
    );
    final doorHalf = layout.doorWidth / 2;
    _addSolid(
      RectangleComponent(
        position: Vector2(0, h - wallThickness),
        size: Vector2(w / 2 - doorHalf, wallThickness),
        paint: trim,
      ),
    );
    _addSolid(
      RectangleComponent(
        position: Vector2(w / 2 + doorHalf, h - wallThickness),
        size: Vector2(w / 2 - doorHalf, wallThickness),
        paint: trim,
      ),
    );

    // Interior partition walls: these split the floor into separate rooms
    // and block movement just like the outer walls.
    for (final wall in layout.walls) {
      _addSolid(
        InteriorWallBlock(
          wall: wall,
          wallColor: layout.wallColor,
          trimColor: layout.trimColor,
        ),
      );
    }

    // Glazed windows sit on the back wall, above every piece of furniture.
    // The one marked interactive is also a non-solid interaction target;
    // a small gold trigger marker shows where to stand.
    for (final window in layout.windows) {
      final block = InteriorWindowBlock(spec: window, layout: layout);
      add(block);
      if (window.interactive) {
        _interactables.add(block);
        add(
          TriggerMarker(
            at: Vector2(
              window.x + window.width / 2,
              window.y + window.height + 18,
            ),
          ),
        );
      }
    }

    for (final prop in layout.props) {
      final block = InteriorPropBlock(prop: prop, locationId: layout.id);
      _propBlocks.add(block);
      _addSolid(block);
      // Animated trigger point floating over the furniture, so the
      // interaction spot is visible without hunting for it.
      add(TriggerMarker(at: Vector2(prop.x + prop.w / 2, prop.y - 30)));
    }

    // Ambient people inside the room: they do not block movement, but the
    // player can walk up and talk to them.
    for (final npc in layout.npcs) {
      final block = InteriorNpcBlock(npc: npc);
      _npcBlocks.add(block);
      _interactables.add(block);
      add(block);
    }

    _exitDoor = ExitDoor(layout: layout, at: doorPosition);
    add(_exitDoor!);

    // Furniture art loads in the background (same pattern as TownWorld
    // lot sprites): gameplay / collision never waits for image decodes,
    // and the flat color rect renders until the art arrives.
    _loadPropArt();
  }

  /// Custom sprite art per furniture prop, assigned in the background.
  final List<InteriorPropBlock> _propBlocks = [];

  void _loadPropArt() {
    for (final block in _propBlocks) {
      final art = block.prop.art;
      if (art == null) continue;
      Sprite.load(art).then(block.setSprite).catchError((_) {});
    }
  }

  /// Depth-sort furniture against the player (Y-sort): collision only
  /// guards the feet box while the figure is 82px tall and always drawn
  /// on top, so without this the body visibly sinks INTO tall art when
  /// standing behind it. Furniture whose base is below the player's feet
  /// draws under them (101, over the player); anything else stays under
  /// the player (50, above floor and walls).
  @override
  void update(double dt) {
    super.update(dt);
    final py = playerPosition?.y;
    if (py == null) return;
    for (final block in _propBlocks) {
      final base = block.position.y + block.size.y;
      block.priority = py < base - 10 ? 101 : 50;
    }
    for (final npc in _npcBlocks) {
      npc.priority = py < npc.position.y - 10 ? 101 : 50;
    }
  }

  void _addSolid(PositionComponent component) {
    _solids.add(component);
    add(component);
  }
}

/// Doorway leading back to the town.
class ExitDoor extends PositionComponent implements Interactable {
  final InteriorLayout layout;

  ExitDoor({required this.layout, required Vector2 at})
    : super(
        position: at,
        size: Vector2(layout.doorWidth, InteriorWorld.doorHeight),
        anchor: Anchor.center,
      );

  @override
  String get interactId => 'exit_${layout.id}';

  @override
  String get interactLabel => 'Leave ${layout.title}';

  @override
  bool get isSeat => false;

  @override
  Vector2 get interactPosition => position;

  /// Body contact: the doorway's own box, extended onto the room side
  /// so the entry spawn (96px inside the door) still targets it.
  @override
  Rect get touchRect => toRect().expandToInclude(
    Rect.fromCenter(
      center: Offset(position.x, position.y - 100),
      width: size.x,
      height: 200,
    ),
  );

  @override
  Future<void> onInteract(LifeInteractContext ctx) => ctx.exitLocation();

  @override
  void render(Canvas canvas) {
    final opening = Paint()..color = const Color(0xFF3A2C26);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), opening);
    // Daylight spilling through the doorway.
    canvas.drawRect(
      Rect.fromLTWH(0, size.y - 16, size.x, 16),
      Paint()..color = const Color(0xFFFFF3D6),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.x, 8),
      Paint()..color = const Color(0xFF241A15),
    );
    drawCenteredLabel(canvas, size, 'EXIT', color: Colors.white, fontSize: 20);
  }
}

/// A solid partition wall that splits an open interior into rooms.
/// Painted from above as a light wall with an accent band and a shadow.
class InteriorWallBlock extends PositionComponent {
  final InteriorWall wall;
  final int wallColor;
  final int trimColor;

  InteriorWallBlock({
    required this.wall,
    required this.wallColor,
    required this.trimColor,
  }) : super(
         position: Vector2(wall.x, wall.y),
         size: Vector2(wall.w, wall.h),
         priority: 0,
       );

  @override
  void render(Canvas canvas) {
    final rect = Rect.fromLTWH(0, 0, size.x, size.y);
    final trim = Color(trimColor);
    // Soft shadow cast onto the floor below and to the right.
    canvas.drawRect(
      rect.shift(const Offset(2, 5)),
      Paint()..color = const Color(0x26000000),
    );
    // Wall body, slightly shaded from the room's wall colour.
    canvas.drawRect(
      rect,
      Paint()..color = _mixColor(Color(wallColor), Colors.black, 0.08),
    );
    // Light top edge.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.x, math.min(3, size.y)),
      Paint()..color = Colors.white.withAlpha(160),
    );
    // Thin accent band along the wall, echoing the building's trim.
    if (size.x >= size.y) {
      final y = (size.y - 5) / 2;
      canvas.drawRect(
        Rect.fromLTWH(3, y, size.x - 6, 5),
        Paint()..color = trim,
      );
    } else {
      final x = (size.x - 5) / 2;
      canvas.drawRect(
        Rect.fromLTWH(x, 3, 5, size.y - 6),
        Paint()..color = trim,
      );
    }
    // Dark edge so the wall separates cleanly from the floor tile.
    canvas.drawRect(
      rect.deflate(0.75),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = _mixColor(trim, Colors.black, 0.35),
    );
  }
}

/// A wooden-framed, glazed window set into the back wall of a room.
///
/// Hand-drawn with the room's trim colour for the casing and mullions.
/// The glass is a sky-blue gradient with soft clouds, a hedge line, and
/// slanted reflection bands so it reads as real glazing rather than a
/// flat blue rectangle. Sheer drapes hang at the sides. Interactive windows
/// are non-solid targets handled by GameScreen; the rest are purely visual.
class InteriorWindowBlock extends PositionComponent
    implements Interactable, WindowView {
  final InteriorWindow spec;
  final InteriorLayout layout;

  InteriorWindowBlock({required this.spec, required this.layout})
    : super(
        position: Vector2(spec.x, spec.y),
        size: Vector2(spec.width, spec.height),
        // Above the wall paint, below furniture (priority 50/101).
        priority: 1,
      );

  @override
  bool get opensWindowView => spec.interactive;

  @override
  bool get isSeat => false;

  @override
  String get interactId =>
      'window_${layout.id}_${spec.x.toInt()}_${spec.y.toInt()}';

  @override
  String get interactLabel => 'Look out the window';

  @override
  Vector2 get interactPosition =>
      Vector2(position.x + size.x / 2, position.y + size.y + 26);

  /// Extends the glass down to floor level so the player only has to stand
  /// beneath the window rather than touching the wall itself.
  @override
  Rect get touchRect =>
      Rect.fromLTWH(position.x - 10, position.y - 8, size.x + 20, size.y + 166);

  @override
  Future<void> onInteract(LifeInteractContext ctx) async {
    // The full-screen scene is dispatched by GameScreen's WindowView
    // marker. This fallback only runs if a caller invokes the world
    // directly (e.g. an engine-level test).
    ctx.showMessage('You lean closer to the glass and take in the street.');
  }

  static Color _shade(Color c, double amount) => amount >= 0
      ? Color.lerp(c, Colors.black, amount)!
      : Color.lerp(c, Colors.white, -amount)!;

  @override
  void render(Canvas canvas) {
    final w = size.x;
    final h = size.y;
    final wood = Color(layout.trimColor);
    final woodDark = _shade(wood, 0.38);
    final woodLight = _shade(wood, -0.28);

    // Soft shadow the casing casts onto the wall (down and to the right).
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(6, 8, w + 10, h + 12),
        const Radius.circular(12),
      ),
      Paint()..color = const Color(0x22000000),
    );

    // Outer casing, then the lighter face, giving the frame depth.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, w, h),
        const Radius.circular(10),
      ),
      Paint()..color = woodDark,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(3, 3, w - 6, h - 6),
        const Radius.circular(8),
      ),
      Paint()..color = wood,
    );

    final glassRect = Rect.fromLTWH(12, 12, w - 24, h - 24);
    final glass = RRect.fromRectAndRadius(glassRect, const Radius.circular(4));

    // Sky gradient behind the glass.
    canvas.drawRRect(
      glass,
      Paint()
        ..shader = ui.Gradient.linear(
          glassRect.topCenter,
          glassRect.bottomCenter,
          const [Color(0xFFD6EEFB), Color(0xFF9CCFEA), Color(0xFF6FA6C6)],
          const [0.0, 0.55, 1.0],
        ),
    );

    canvas.save();
    canvas.clipRRect(glass);
    _drawOutside(canvas, glassRect);
    _drawReflections(canvas, glassRect);
    canvas.restore();

    // Glass edge: thin bright inner highlight along the top and left.
    canvas.drawRRect(
      glass.deflate(1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withAlpha(120),
    );

    // Mullions: one vertical, one horizontal bar split the glazing.
    final bar = Paint()..color = wood;
    final barHi = Paint()..color = woodLight;
    final barShadow = Paint()
      ..color = Colors.black.withAlpha(45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final vBar = Rect.fromLTWH(w / 2 - 3.5, glassRect.top, 7, glassRect.height);
    final hBar = Rect.fromLTWH(
      glassRect.left,
      glassRect.top + glassRect.height * 0.56,
      glassRect.width,
      6,
    );
    canvas.drawRect(
      vBar.shift(const Offset(1.5, 1.5)),
      Paint()..color = const Color(0x33000000),
    );
    canvas.drawRect(vBar, bar);
    canvas.drawRect(
      hBar.shift(const Offset(1.5, 1.5)),
      Paint()..color = const Color(0x33000000),
    );
    canvas.drawRect(hBar, bar);
    canvas.drawLine(
      vBar.topLeft + const Offset(2, 0),
      vBar.bottomLeft + const Offset(2, 0),
      barHi..strokeWidth = 1.2,
    );
    canvas.drawLine(
      hBar.topLeft + const Offset(0, 2),
      hBar.topRight + const Offset(0, 2),
      barHi,
    );
    // Drawn stroke on the inside of the casing to seat the glass.
    canvas.drawRRect(glass.inflate(0.5), barShadow);

    // Brass latch where the glazing bars cross.
    canvas.drawCircle(
      Offset(w / 2, glassRect.top + glassRect.height * 0.56 + 4),
      3,
      Paint()..color = const Color(0xFFD9B75C),
    );

    // Sill under the window, with its own small shadow.
    final sillRect = Rect.fromLTWH(-8, h - 5, w + 16, 12);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        sillRect.shift(const Offset(0, 5)),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0x33000000),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(sillRect, const Radius.circular(4)),
      Paint()..color = woodLight,
    );
    canvas.drawLine(
      sillRect.topLeft + const Offset(4, 1.5),
      sillRect.topRight + const Offset(-4, 1.5),
      Paint()
        ..color = Colors.white.withAlpha(110)
        ..strokeWidth = 1.6,
    );

    if (spec.curtains) _drawCurtains(canvas, w, h, woodDark);
  }

  /// What you see through the glass: clouds and a hedge in the garden.
  void _drawOutside(Canvas canvas, Rect r) {
    // Warmer afternoon light pooling near the bottom of the pane.
    canvas.drawRect(
      r,
      Paint()
        ..shader = ui.Gradient.linear(
          r.topCenter,
          r.bottomCenter,
          [const Color(0x00FFF6D8), const Color(0x22FFF1C9)],
          const [0.55, 1.0],
        ),
    );

    final cloud = Paint()..color = Colors.white.withAlpha(200);
    void cloudAt(double cx, double cy, double s) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, cy), width: 52 * s, height: 16 * s),
        cloud,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx - 13 * s, cy - 7 * s),
          width: 30 * s,
          height: 18 * s,
        ),
        cloud,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + 12 * s, cy - 8 * s),
          width: 34 * s,
          height: 20 * s,
        ),
        cloud,
      );
    }

    cloudAt(r.left + r.width * 0.24, r.top + r.height * 0.30, 1.0);
    cloudAt(r.left + r.width * 0.74, r.top + r.height * 0.18, 0.72);

    // Distant hedge line along the bottom of the pane.
    final hedge = Paint()..color = const Color(0xFF8FBE76);
    final hedgeDark = Paint()..color = const Color(0xFF6E9A58);
    canvas.drawRect(
      Rect.fromLTWH(r.left, r.bottom - 16, r.width, 16),
      hedgeDark,
    );
    for (double cx = r.left - 8; cx < r.right + 14; cx += 24) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, r.bottom - 16),
          width: 34,
          height: 30,
        ),
        hedge,
      );
    }
    // A hint of a tree trunk and canopy behind the hedge.
    canvas.drawRect(
      Rect.fromLTWH(r.left + r.width * 0.82, r.bottom - 36, 4, 22),
      Paint()..color = const Color(0xFF8A6A4B),
    );
    canvas.drawCircle(
      Offset(r.left + r.width * 0.82 + 2, r.bottom - 40),
      17,
      Paint()..color = const Color(0xFF74A75F),
    );
  }

  /// Slanted white bands that read as sky reflections on the glass.
  void _drawReflections(Canvas canvas, Rect r) {
    void band(double start, double width) {
      final x = r.left + r.width * start;
      final slope = r.height * 0.6;
      final path = Path()
        ..moveTo(x, r.top)
        ..lineTo(x + r.width * width, r.top)
        ..lineTo(x + r.width * width - slope, r.bottom)
        ..lineTo(x - slope, r.bottom)
        ..close();
      canvas.drawPath(path, Paint()..color = const Color(0x2EFFFFFF));
    }

    band(-0.05, 0.22);
    band(0.42, 0.12);
  }

  /// Sheer drapes hanging from a rod above the casing.
  void _drawCurtains(Canvas canvas, double w, double h, Color rodColor) {
    const rodY = -12.0;
    final rodPaint = Paint()
      ..color = rodColor
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(-20, rodY), Offset(w + 20, rodY), rodPaint);
    final finial = Paint()..color = rodColor;
    canvas.drawCircle(const Offset(-20, rodY), 5, finial);
    canvas.drawCircle(Offset(w + 20, rodY), 5, finial);

    final fabric = Paint()..color = const Color(0xE0F4E4D2);
    final fold = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0x2E8A6844);

    final left = Path()
      ..moveTo(-16, rodY + 2)
      ..lineTo(22, rodY + 2)
      ..quadraticBezierTo(16, h * 0.5, 24, h + 6)
      ..lineTo(-22, h + 6)
      ..quadraticBezierTo(-14, h * 0.45, -16, rodY + 2)
      ..close();
    canvas.drawPath(left, fabric);
    for (final f in const [0.0, 0.45, 0.9]) {
      final x = -16 + f * 34;
      canvas.drawPath(
        Path()
          ..moveTo(x, rodY + 6)
          ..quadraticBezierTo(x + 5, h * 0.5, x + 2, h + 4),
        fold,
      );
    }

    final right = Path()
      ..moveTo(w + 16, rodY + 2)
      ..lineTo(w - 22, rodY + 2)
      ..quadraticBezierTo(w - 16, h * 0.5, w - 24, h + 6)
      ..lineTo(w + 22, h + 6)
      ..quadraticBezierTo(w + 14, h * 0.45, w + 16, rodY + 2)
      ..close();
    canvas.drawPath(right, fabric);
    for (final f in const [0.0, 0.45, 0.9]) {
      final x = w + 16 - f * 34;
      canvas.drawPath(
        Path()
          ..moveTo(x, rodY + 6)
          ..quadraticBezierTo(x - 5, h * 0.5, x - 2, h + 4),
        fold,
      );
    }
  }
}

/// A furniture item the player can examine, or that opens the location menu.
/// Chairs, benches, pews and sofas are sittable: they call `sitDown` so the
/// player rests and recovers energy.
class InteriorPropBlock extends RectangleComponent
    implements
        Interactable,
        RelaxationSeat,
        Wardrobe,
        Television,
        CookingStation,
        DiningTable,
        VenueScenario {
  final InteriorProp prop;
  final String locationId;

  /// Custom art for [prop.art], assigned in the background by
  /// [InteriorWorld]. Falls back to the flat color rect until it arrives.
  Sprite? _sprite;

  void setSprite(Sprite sprite) {
    _sprite = sprite;
  }

  InteriorPropBlock({required this.prop, required this.locationId})
    : super(
        position: Vector2(prop.x, prop.y),
        size: Vector2(prop.w, prop.h),
        paint: Paint()..color = Color(prop.color),
      );

  /// Labels that count as seats (case-insensitive substring match).
  static const _seatHints = [
    'bench',
    'pew',
    'chair',
    'sofa',
    'stool',
    'couch',
    'booth',
  ];

  bool get _sittable =>
      (prop.sit ?? false) ||
      _seatHints.any(
        (h) =>
            (prop.label ?? '').toLowerCase().contains(h) ||
            (prop.interactLabel ?? '').toLowerCase().contains(h),
      );

  @override
  bool get isSeat => _sittable;

  /// True for actual benches (not a WORKBENCH or bench-side counter): they
  /// open the outdoor bench relaxation scene. The word-boundary check keeps
  /// "workbench" from matching.
  static final RegExp _benchWord = RegExp(r'\bbench\b');

  bool get _isBench =>
      _benchWord.hasMatch((prop.label ?? '').toLowerCase()) ||
      _benchWord.hasMatch((prop.interactLabel ?? '').toLowerCase());

  @override
  bool get opensRelaxScene =>
      prop.relaxScene ||
      prop.repairRelax != null ||
      prop.bookstoreRelax ||
      prop.townRelax != null ||
      _isBench;

  @override
  RelaxSpot get relaxSpot => prop.relaxScene
      ? RelaxSpot.sofa
      : prop.repairRelax == RepairRelaxArea.workbench
      ? RelaxSpot.workbench
      : prop.repairRelax == RepairRelaxArea.waitingChair
      ? RelaxSpot.waitingChair
      : prop.bookstoreRelax
      ? RelaxSpot.readingChair
      : prop.townRelax != null
      ? RelaxSpot.town
      : RelaxSpot.bench;

  @override
  String? get relaxVenueId => prop.townRelax;

  @override
  bool get opensWardrobe => prop.wardrobe;

  @override
  bool get opensTvScene => prop.tvScene;

  @override
  bool get opensCookingScene => prop.cookScene;

  @override
  bool get opensDiningScene => prop.diningScene;

  /// Secondary furniture feature key (from [PropFeatureCatalog] or the
  /// stateful repair-shop scenes) when this prop has no other dedicated scene
  /// or seat action. Home props keep their own scenes and return null here.
  String? get _featureKey =>
      PropFeatureCatalog.isFeatureArt(prop.art) ? prop.art : null;

  /// True when this furniture has its own feature scene and no dedicated
  /// relaxation seat, even if its label reads like a seat (the Pizza Hut
  /// booths). The feature scene wins over the plain sit-down fallback.
  bool get _opensOwnFeature =>
      _featureKey != null &&
      !_isBench &&
      !prop.venueScene &&
      !prop.relaxScene &&
      prop.repairRelax == null &&
      !prop.bookstoreRelax &&
      prop.townRelax == null;

  @override
  bool get opensVenueScene =>
      prop.venueScene ||
      (_featureKey != null && !_isBench && (!_sittable || _opensOwnFeature));

  @override
  String get venueId => locationId;

  @override
  String? get venuePropId =>
      prop.venueScene || _isBench || !opensVenueScene ? null : _featureKey;

  @override
  String get interactId =>
      'prop_${locationId}_${prop.x.toInt()}_${prop.y.toInt()}';

  @override
  String get interactLabel {
    if (_opensOwnFeature && (prop.interactLabel ?? '').isNotEmpty) {
      return prop.interactLabel!;
    }
    if (_sittable) {
      final what = (prop.label ?? '').isNotEmpty
          ? prop.label!.toLowerCase()
          : 'seat';
      return 'Sit on the $what';
    }
    return prop.interactLabel ?? (prop.opensMenu ? 'Open menu' : 'Look around');
  }

  @override
  Vector2 get interactPosition => center;

  /// Body contact: a generous halo around all four sides of the furniture,
  /// so brushing ANY outside surface (top, bottom, left, right) triggers
  /// it. Collision stops the feet just outside the solid, which is what
  /// the margin covers. Overlapping zones resolve to the nearest target
  /// by distance.
  @override
  Rect get touchRect => toRect().inflate(64);

  @override
  Future<void> onInteract(LifeInteractContext ctx) async {
    if (prop.sleep) {
      ctx.sleepInBed();
      return;
    }
    if (_sittable) {
      ctx.sitDown();
      return;
    }
    if (prop.atm) {
      ctx.useAtm();
      return;
    }
    if (prop.opensMenu) {
      ctx.openLocationMenu(locationId);
      return;
    }
    ctx.showMessage(prop.message ?? 'Nothing interesting here.');
  }

  @override
  void render(Canvas canvas) {
    // Sprite art replaces the flat rect + text label (the art speaks for
    // itself). Contain-fit: never crops, transparent margins blend into
    // the room floor. No menu highlight on art: the stroke reads as a
    // frame around detailed sprites, and the touch button already names
    // the action (it stays for procedurally drawn props).
    final sprite = _sprite;
    if (sprite != null) {
      // Rotated art (e.g. the dining table turned 90° CCW): spin the
      // canvas around the rect center, then fit into the swapped box.
      // Positive [artTurns] = counter-clockwise.
      if (prop.artTurns != 0) {
        final src = sprite.srcSize;
        final eff = Vector2(size.y, size.x);
        final fit = (eff.x / src.x < eff.y / src.y)
            ? eff.x / src.x
            : eff.y / src.y;
        final drawSize = Vector2(src.x * fit, src.y * fit);
        canvas.save();
        canvas.translate(size.x / 2, size.y / 2);
        canvas.rotate(-math.pi / 2 * prop.artTurns);
        sprite.render(canvas, position: -drawSize / 2, size: drawSize);
        canvas.restore();
        return;
      }
      final src = sprite.srcSize;
      final fit = (size.x / src.x < size.y / src.y)
          ? size.x / src.x
          : size.y / src.y;
      final drawSize = Vector2(src.x * fit, src.y * fit);
      final offset = (size - drawSize) / 2;
      sprite.render(canvas, position: offset, size: drawSize);
      return;
    }
    super.render(canvas);
    final label = prop.label;
    if (label == null || label.isEmpty) return;
    // Highlight items that open the action menu.
    if (prop.opensMenu) {
      canvas.drawRect(
        Rect.fromLTWH(3, 3, size.x - 6, size.y - 6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color(0xFFFFF3D6),
      );
    }
    drawCenteredLabel(
      canvas,
      size,
      label,
      color: Colors.white,
      fontSize: 20,
      shadow: true,
    );
  }
}

Color _mixColor(Color a, Color b, double t) => Color.lerp(a, b, t)!;

/// Paints the room floor: base colour, tile / plank / grass pattern, then
/// any decorative walkways. Recorded once into a picture, so each frame
/// costs a single draw call.
class _FloorBackdrop extends PositionComponent {
  final InteriorLayout layout;
  ui.Picture? _picture;

  _FloorBackdrop({required this.layout})
    : super(
        position: Vector2.zero(),
        size: Vector2(layout.width, layout.height),
        priority: -1,
      );

  @override
  void render(Canvas canvas) {
    final pic = _picture ??= _record();
    canvas.drawPicture(pic);
  }

  ui.Picture _record() {
    final recorder = ui.PictureRecorder();
    final c = Canvas(recorder, Rect.fromLTWH(0, 0, size.x, size.y));
    _paintFloor(c);
    for (final p in layout.paths) {
      _paintPath(c, p);
    }
    for (final mark in layout.floorMarks) {
      _paintFloorMark(c, mark);
    }
    for (final label in layout.roomLabels) {
      c.save();
      c.translate(label.x, label.y);
      drawCenteredLabel(
        c,
        Vector2(label.w, label.h),
        label.text,
        color: Color(label.color),
        fontSize: label.h * 0.78,
      );
      c.restore();
    }
    return recorder.endRecording();
  }

  void _paintFloor(Canvas canvas) {
    final w = layout.width;
    final h = layout.height;
    final base = Color(layout.floorColor);
    final accent = layout.floorAccent != null
        ? Color(layout.floorAccent!)
        : _mixColor(base, Colors.black, 0.09);
    final seed = layout.id.codeUnits.fold<int>(
      17,
      (a, b) => (a * 31 + b) & 0x7fffffff,
    );
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = base);
    switch (layout.floorStyle) {
      case FloorStyle.plain:
        break;
      case FloorStyle.wood:
        _paintWood(canvas, w, h, base, seed);
        break;
      case FloorStyle.checker:
        _paintChecker(canvas, w, h, base, accent);
        break;
      case FloorStyle.tile:
        _paintTile(canvas, w, h, base);
        break;
      case FloorStyle.marble:
        _paintMarble(canvas, w, h, base, seed);
        break;
      case FloorStyle.concrete:
        _paintConcrete(canvas, w, h, base, seed);
        break;
      case FloorStyle.grass:
        _paintGrass(canvas, w, h, base, seed);
        break;
      case FloorStyle.sand:
        _paintSand(canvas, w, h, base, seed);
        break;
      case FloorStyle.pavers:
        _paintPavers(canvas, w, h, base);
        break;
    }
  }

  void _paintWood(Canvas canvas, double w, double h, Color base, int seed) {
    const boardH = 64.0;
    const plankW = 280.0;
    final seam = Paint()
      ..color = _mixColor(base, const Color(0xFF5B3A1E), 0.22)
      ..strokeWidth = 2;
    final grain = Paint()
      ..color = _mixColor(base, const Color(0xFF5B3A1E), 0.10)
      ..strokeWidth = 1.4;
    final rnd = math.Random(seed);
    var row = 0;
    for (double y = 0; y < h; y += boardH, row++) {
      final tone = row.isEven
          ? _mixColor(base, Colors.white, 0.05)
          : _mixColor(base, Colors.black, 0.035);
      canvas.drawRect(Rect.fromLTWH(0, y, w, boardH), Paint()..color = tone);
      canvas.drawLine(Offset(0, y), Offset(w, y), seam);
      final offset = row.isEven ? 70.0 : 200.0;
      for (double x = offset; x < w; x += plankW) {
        canvas.drawLine(Offset(x, y), Offset(x, y + boardH), seam);
      }
      for (double x = 20; x < w; x += 180) {
        final gy = y + 12 + rnd.nextDouble() * (boardH - 24);
        final gx = x + rnd.nextDouble() * 80;
        canvas.drawLine(
          Offset(gx, gy),
          Offset(gx + 34 + rnd.nextDouble() * 40, gy),
          grain,
        );
      }
    }
  }

  void _paintChecker(Canvas canvas, double w, double h, Color a, Color b) {
    const t = 100.0;
    final dark = Paint()..color = b;
    var row = 0;
    for (double y = 0; y < h; y += t, row++) {
      for (double x = 0; x < w; x += t) {
        if ((row + (x / t).round()).isOdd) {
          canvas.drawRect(Rect.fromLTWH(x, y, t, t), dark);
        }
      }
    }
    final grout = Paint()
      ..color = _mixColor(a, Colors.black, 0.07)
      ..strokeWidth = 2;
    for (double x = 0; x <= w; x += t) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), grout);
    }
    for (double y = 0; y <= h; y += t) {
      canvas.drawLine(Offset(0, y), Offset(w, y), grout);
    }
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(w, h), const [
          Color(0x14FFFFFF),
          Color(0x00000000),
        ]),
    );
  }

  void _paintTile(Canvas canvas, double w, double h, Color base) {
    const t = 100.0;
    final alt = Paint()..color = _mixColor(base, Colors.black, 0.028);
    var row = 0;
    for (double y = 0; y < h; y += t, row++) {
      for (double x = 0; x < w; x += t) {
        if ((row + (x / t).round()).isOdd) {
          canvas.drawRect(Rect.fromLTWH(x, y, t, t), alt);
        }
      }
    }
    final grout = Paint()
      ..color = _mixColor(base, Colors.black, 0.13)
      ..strokeWidth = 2;
    for (double x = 0; x <= w; x += t) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), grout);
    }
    for (double y = 0; y <= h; y += t) {
      canvas.drawLine(Offset(0, y), Offset(w, y), grout);
    }
  }

  void _paintMarble(Canvas canvas, double w, double h, Color base, int seed) {
    const t = 160.0;
    final rnd = math.Random(seed);
    final slabTone = Paint()..color = _mixColor(base, Colors.black, 0.025);
    final vein = Paint()
      ..color = _mixColor(base, const Color(0xFF8C8C99), 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    var row = 0;
    for (double y = 0; y < h; y += t, row++) {
      for (double x = 0; x < w; x += t) {
        if ((row + (x / t).round()).isOdd) {
          canvas.drawRect(Rect.fromLTWH(x, y, t, t), slabTone);
        }
        final sx = x + 20 + rnd.nextDouble() * 90;
        final sy = y + 16 + rnd.nextDouble() * 80;
        canvas.drawPath(
          Path()
            ..moveTo(sx, sy)
            ..quadraticBezierTo(
              sx + 26,
              sy + 22,
              sx + 52 + rnd.nextDouble() * 30,
              sy + 46,
            ),
          vein,
        );
      }
    }
    final seam = Paint()
      ..color = _mixColor(base, const Color(0xFF6B6B7A), 0.26)
      ..strokeWidth = 2.4;
    for (double x = 0; x <= w; x += t) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), seam);
    }
    for (double y = 0; y <= h; y += t) {
      canvas.drawLine(Offset(0, y), Offset(w, y), seam);
    }
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(w * 0.6, h), const [
          Color(0x1FFFFFFF),
          Color(0x00FFFFFF),
        ]),
    );
  }

  void _paintConcrete(Canvas canvas, double w, double h, Color base, int seed) {
    final rnd = math.Random(seed);
    final dots = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 420; i++) {
      final x = rnd.nextDouble() * w;
      final y = rnd.nextDouble() * h;
      dots.color = (rnd.nextBool() ? Colors.black : Colors.white).withAlpha(
        24 + rnd.nextInt(22),
      );
      canvas.drawCircle(Offset(x, y), 1 + rnd.nextDouble() * 1.8, dots);
    }
    for (var i = 0; i < 5; i++) {
      final cx = 120 + rnd.nextDouble() * (w - 240);
      final cy = 260 + rnd.nextDouble() * (h - 360);
      final rx = 30 + rnd.nextDouble() * 44;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: rx * 2,
          height: rx * 1.2,
        ),
        Paint()..color = const Color(0x14000000),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx - 6, cy - 4),
          width: rx * 1.1,
          height: rx * 0.5,
        ),
        Paint()..color = const Color(0x10FFFFFF),
      );
    }
    final joint = Paint()
      ..color = _mixColor(base, Colors.black, 0.16)
      ..strokeWidth = 2.4;
    for (double x = 0; x <= w; x += 200) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), joint);
    }
    for (double y = 0; y <= h; y += 200) {
      canvas.drawLine(Offset(0, y), Offset(w, y), joint);
    }
  }

  void _paintGrass(Canvas canvas, double w, double h, Color base, int seed) {
    final rnd = math.Random(seed);
    const stripe = 90.0;
    var row = 0;
    for (double y = 0; y < h; y += stripe, row++) {
      final tone = row.isEven
          ? _mixColor(base, Colors.white, 0.07)
          : _mixColor(base, Colors.black, 0.05);
      canvas.drawRect(Rect.fromLTWH(0, y, w, stripe), Paint()..color = tone);
    }
    final blade = Paint()
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 260; i++) {
      final x = rnd.nextDouble() * w;
      final y = rnd.nextDouble() * h;
      blade.color = _mixColor(
        base,
        Colors.black,
        0.16 + rnd.nextDouble() * 0.12,
      );
      canvas.drawLine(
        Offset(x, y),
        Offset(x - 3 + rnd.nextDouble() * 6, y - 4 - rnd.nextDouble() * 5),
        blade,
      );
    }
    for (var i = 0; i < 26; i++) {
      canvas.drawCircle(
        Offset(rnd.nextDouble() * w, 160 + rnd.nextDouble() * (h - 180)),
        2.2,
        Paint()..color = const Color(0x66FFF6C2),
      );
    }
  }

  void _paintSand(Canvas canvas, double w, double h, Color base, int seed) {
    final rnd = math.Random(seed);
    final ripple = Paint()
      ..color = _mixColor(base, const Color(0xFFC99A63), 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    var row = 0;
    for (double y = 30; y < h; y += 46, row++) {
      for (double x = (row.isEven ? -40.0 : 20.0); x < w; x += 130) {
        canvas.drawPath(
          Path()
            ..moveTo(x, y)
            ..quadraticBezierTo(x + 40, y - 8, x + 80, y)
            ..quadraticBezierTo(x + 96, y + 4, x + 110, y),
          ripple,
        );
      }
    }
    for (var i = 0; i < 220; i++) {
      canvas.drawCircle(
        Offset(rnd.nextDouble() * w, rnd.nextDouble() * h),
        1.2,
        Paint()
          ..color = _mixColor(
            base,
            const Color(0xFFB98A55),
            0.25 + rnd.nextDouble() * 0.25,
          ),
      );
    }
  }

  void _paintPavers(Canvas canvas, double w, double h, Color base) {
    const rowH = 80.0;
    const stoneW = 160.0;
    final grout = Paint()
      ..color = _mixColor(base, Colors.black, 0.12)
      ..strokeWidth = 2.5;
    final alt = Paint()..color = _mixColor(base, Colors.black, 0.055);
    var row = 0;
    for (double y = 0; y < h; y += rowH, row++) {
      canvas.drawRect(
        Rect.fromLTWH(0, y, w, rowH),
        Paint()
          ..color = row.isEven
              ? _mixColor(base, Colors.white, 0.06)
              : _mixColor(base, Colors.black, 0.03),
      );
      canvas.drawLine(Offset(0, y), Offset(w, y), grout);
      final offset = row.isEven ? 40.0 : 120.0;
      var i = 0;
      for (double x = offset; x < w; x += stoneW, i++) {
        canvas.drawLine(Offset(x, y), Offset(x, y + rowH), grout);
        if ((i + row) % 4 == 0 && x + stoneW < w) {
          canvas.drawRect(
            Rect.fromLTWH(x + 4, y + 4, stoneW - 8, rowH - 8),
            alt,
          );
        }
      }
    }
  }

  void _paintPath(Canvas canvas, InteriorPath p) {
    final rect = Rect.fromLTWH(p.x, p.y, p.w, p.h);
    final color = Color(p.color);
    final border = p.borderColor != null
        ? Color(p.borderColor!)
        : _mixColor(color, Colors.black, 0.18);
    switch (p.style) {
      case PathStyle.lane:
        final r = RRect.fromRectAndRadius(rect, const Radius.circular(10));
        canvas.drawRRect(r.inflate(4), Paint()..color = border.withAlpha(70));
        canvas.drawRRect(r, Paint()..color = color);
        canvas.drawRRect(
          r.deflate(6),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = Colors.white.withAlpha(90),
        );
        break;
      case PathStyle.carpet:
        canvas.drawRect(
          rect.inflate(6),
          Paint()..color = const Color(0x22000000),
        );
        canvas.drawRect(rect, Paint()..color = border);
        canvas.drawRect(rect.deflate(8), Paint()..color = color);
        canvas.drawRect(
          rect.deflate(18),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = Colors.white.withAlpha(70),
        );
        break;
      case PathStyle.paver:
        canvas.drawRect(
          rect.inflate(4),
          Paint()..color = const Color(0x22000000),
        );
        canvas.drawRect(rect, Paint()..color = color);
        canvas.save();
        canvas.clipRect(rect);
        final joint = Paint()
          ..color = border
          ..strokeWidth = 2;
        if (p.h >= p.w) {
          for (double y = rect.top + 60; y < rect.bottom; y += 60) {
            canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), joint);
          }
        } else {
          for (double x = rect.left + 90; x < rect.right; x += 90) {
            canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), joint);
          }
        }
        canvas.restore();
        canvas.drawRect(
          rect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..color = border,
        );
        break;
      case PathStyle.zone:
        canvas.drawRect(rect, Paint()..color = color);
        if (p.borderColor != null) {
          canvas.drawRect(
            rect.deflate(2),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..color = Color(p.borderColor!),
          );
        }
        break;
      case PathStyle.boardwalk:
        canvas.drawRect(
          rect.inflate(5),
          Paint()..color = const Color(0x22000000),
        );
        canvas.drawRect(rect, Paint()..color = border);
        final planks = rect.deflate(7);
        canvas.drawRect(planks, Paint()..color = color);
        final seam = Paint()
          ..color = _mixColor(color, const Color(0xFF5B3A1E), 0.4)
          ..strokeWidth = 2;
        final nail = Paint()..color = _mixColor(color, Colors.black, 0.45);
        for (double y = planks.top + 30; y < planks.bottom; y += 30) {
          canvas.drawLine(
            Offset(planks.left, y),
            Offset(planks.right, y),
            seam,
          );
        }
        for (double y = planks.top + 15; y < planks.bottom; y += 30) {
          canvas.drawCircle(Offset(planks.left + 12, y), 2, nail);
          canvas.drawCircle(Offset(planks.right - 12, y), 2, nail);
        }
        break;
    }
  }

  /// Paints one floor detail on top of the floor finish: painted bay lines,
  /// hazard tape, oil stains, tire marks, or a warm pool under a hanging lamp.
  void _paintFloorMark(Canvas canvas, InteriorFloorMark m) {
    final rect = Rect.fromLTWH(m.x, m.y, m.w, m.h);
    final color = Color(m.color);
    switch (m.kind) {
      case FloorMarkKind.safetyLine:
        canvas.drawRect(
          rect.inflate(1.5),
          Paint()..color = color.withValues(alpha: 0.25),
        );
        canvas.drawRect(rect, Paint()..color = color.withValues(alpha: 0.85));
        break;
      case FloorMarkKind.bayOutline:
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(6)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6
            ..color = color.withValues(alpha: 0.65),
        );
        break;
      case FloorMarkKind.hazardTape:
        canvas.save();
        canvas.clipRect(rect);
        canvas.drawRect(rect, Paint()..color = const Color(0xFF232323));
        final stripe = Paint()..color = color;
        const stripeW = 12.0;
        for (
          double x = rect.left - rect.height;
          x < rect.right + rect.height;
          x += stripeW * 2
        ) {
          final path = Path()
            ..moveTo(x, rect.bottom)
            ..lineTo(x + rect.height, rect.top)
            ..lineTo(x + rect.height + stripeW, rect.top)
            ..lineTo(x + stripeW, rect.bottom)
            ..close();
          canvas.drawPath(path, stripe);
        }
        canvas.restore();
        canvas.drawRect(
          rect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = const Color(0x66000000),
        );
        break;
      case FloorMarkKind.oilStain:
        final rnd = math.Random((m.x * 31 + m.y * 17).round());
        for (var i = 0; i < 5; i++) {
          final cx =
              rect.center.dx + (rnd.nextDouble() - 0.5) * rect.width * 0.45;
          final cy =
              rect.center.dy + (rnd.nextDouble() - 0.5) * rect.height * 0.4;
          final rw = rect.width * (0.35 + rnd.nextDouble() * 0.35);
          final rh = rect.height * (0.35 + rnd.nextDouble() * 0.3);
          canvas.drawOval(
            Rect.fromCenter(center: Offset(cx, cy), width: rw, height: rh),
            Paint()..color = color.withValues(alpha: 0.16),
          );
        }
        canvas.drawOval(
          Rect.fromCenter(
            center: rect.center - Offset(rect.width * 0.08, rect.height * 0.1),
            width: rect.width * 0.28,
            height: rect.height * 0.12,
          ),
          Paint()..color = const Color(0x14FFFFFF),
        );
        break;
      case FloorMarkKind.tireTrack:
        final vertical = m.h >= m.w;
        final band = Paint()..color = color.withValues(alpha: 0.32);
        final tread = Paint()
          ..color = color.withValues(alpha: 0.52)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round;
        if (vertical) {
          final bw = rect.width * 0.16;
          final x1 = rect.left + rect.width * 0.20;
          final x2 = rect.left + rect.width * 0.64;
          for (final x in [x1, x2]) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(x, rect.top, bw, rect.height),
                const Radius.circular(5),
              ),
              band,
            );
            for (double y = rect.top + 8; y < rect.bottom; y += 14) {
              canvas.drawLine(Offset(x + 1, y), Offset(x + bw - 1, y), tread);
            }
          }
        } else {
          final bh = rect.height * 0.16;
          final y1 = rect.top + rect.height * 0.20;
          final y2 = rect.top + rect.height * 0.64;
          for (final y in [y1, y2]) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(rect.left, y, rect.width, bh),
                const Radius.circular(5),
              ),
              band,
            );
            for (double x = rect.left + 8; x < rect.right; x += 14) {
              canvas.drawLine(Offset(x, y + 1), Offset(x, y + bh - 1), tread);
            }
          }
        }
        break;
      case FloorMarkKind.lamp:
        final c = rect.center;
        final radius = math.max(rect.width, rect.height) / 2;
        canvas.drawOval(
          rect,
          Paint()
            ..shader = ui.Gradient.radial(
              c,
              radius,
              [
                color.withValues(alpha: 0.34),
                color.withValues(alpha: 0.12),
                color.withValues(alpha: 0.0),
              ],
              const [0.0, 0.5, 1.0],
            ),
        );
        // Hanging lamp shade seen from above.
        canvas.drawCircle(
          Offset(c.dx + 2, c.dy + 3),
          20,
          Paint()..color = const Color(0x33000000),
        );
        canvas.drawCircle(c, 18, Paint()..color = const Color(0xFF3A3F45));
        canvas.drawCircle(c, 14, Paint()..color = const Color(0xFFF5D27A));
        canvas.drawCircle(c, 6, Paint()..color = const Color(0xFFFFF3C4));
        canvas.drawCircle(
          c,
          18,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..color = const Color(0xFF23272B),
        );
        break;
      case FloorMarkKind.rug:
        // A woven rug with a darker border, cream inner trim and a diamond
        // weave. Sits under the furniture as a soft patch of colour.
        final rr = RRect.fromRectAndRadius(rect, const Radius.circular(16));
        canvas.drawRRect(
          rr.shift(const Offset(4, 6)),
          Paint()..color = const Color(0x33000000),
        );
        canvas.drawRRect(rr, Paint()..color = color.withValues(alpha: 0.92));
        canvas.drawRRect(
          rr,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..color = _mixColor(color, Colors.black, 0.28),
        );
        canvas.drawRRect(
          rr.deflate(13),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = _mixColor(
              color,
              const Color(0xFFF4E3C0),
              0.55,
            ).withValues(alpha: 0.9),
        );
        final weave = Paint()
          ..color = _mixColor(
            color,
            const Color(0xFFF4E3C0),
            0.45,
          ).withValues(alpha: 0.45)
          ..strokeWidth = 2;
        canvas.save();
        canvas.clipRRect(rr.deflate(18));
        for (
          double x = rect.left - rect.height;
          x < rect.right + rect.height;
          x += 34
        ) {
          canvas.drawLine(
            Offset(x, rect.top),
            Offset(x + rect.height, rect.bottom),
            weave,
          );
          canvas.drawLine(
            Offset(x + rect.height, rect.top),
            Offset(x, rect.bottom),
            weave,
          );
        }
        canvas.restore();
        break;
    }
  }
}

/// An ambient townsperson inside a room. Stands still or walks a short
/// back-and-forth route, and offers a Talk action when the player is
/// close. Never blocks movement.
class InteriorNpcBlock extends PositionComponent implements Interactable {
  final InteriorNpc npc;
  static const double kHeight = 72;

  /// Walk path: a straight two-point back-and-forth, a multi-stop route, or a
  /// single point for someone who stays put.
  late final List<Vector2> _points;
  late final List<double> _cum;
  late final List<double> _pauses;
  late final List<String> _lines;
  int _lineIndex = 0;

  bool get _walks => _points.length > 1;
  double get _total => _cum.isEmpty ? 0 : _cum.last;

  double _s = 0;
  double _dir = 1;
  double _pause = 0;
  double _phase = 0;
  double _stride = 0;
  double _idle = 0;
  double _facing;
  late final TextPainter _namePainter;

  InteriorNpcBlock({required this.npc})
    : _facing = npc.facing,
      super(
        position: Vector2(npc.x, npc.y),
        size: Vector2(kHeight * 44 / 96, kHeight),
        anchor: Anchor.bottomCenter,
        priority: 50,
      ) {
    final route = npc.route;
    if (route != null && route.length >= 2) {
      _points = [for (final p in route) Vector2(p.x, p.y)];
      _pauses = [for (final p in route) p.pause];
    } else if (npc.walkToX != null && npc.walkToY != null) {
      _points = [Vector2(npc.x, npc.y), Vector2(npc.walkToX!, npc.walkToY!)];
      _pauses = const [1.2, 1.2];
    } else {
      _points = [Vector2(npc.x, npc.y)];
      _pauses = const [0.0];
    }
    _cum = [0];
    for (var i = 1; i < _points.length; i++) {
      _cum.add(_cum[i - 1] + _points[i - 1].distanceTo(_points[i]));
    }
    _lines = [npc.message, ...npc.extraLines];
    if (_walks) {
      _pause = 0.6;
      position.setFrom(_points.first);
    }
    _namePainter = TextPainter(
      text: TextSpan(
        text: npc.name,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
  }

  @override
  String get interactId => 'npc_${npc.name}_${npc.x.toInt()}_${npc.y.toInt()}';

  @override
  String get interactLabel => 'Talk to ${npc.name}';

  @override
  bool get isSeat => false;

  @override
  Vector2 get interactPosition => Vector2(position.x, position.y - 34);

  @override
  Rect get touchRect => Rect.fromCenter(
    center: Offset(position.x, position.y - 26),
    width: 104,
    height: 118,
  );

  @override
  Future<void> onInteract(LifeInteractContext ctx) async {
    final line = _lines[_lineIndex % _lines.length];
    _lineIndex++;
    ctx.showMessage(line);
  }

  /// Index of the polyline segment that holds distance [s].
  int _segmentAt(double s) {
    for (var i = 0; i < _points.length - 1; i++) {
      if (s <= _cum[i + 1]) return i;
    }
    return _points.length - 2;
  }

  @override
  void update(double dt) {
    var moving = false;
    if (_walks) {
      if (_pause > 0) {
        _pause -= dt;
      } else {
        final prevSeg = _segmentAt(_s);
        var next = _s + _dir * npc.speed * dt;
        var hitEnd = false;
        if (next >= _total) {
          next = _total;
          _dir = -1;
          _pause = _pauses.last;
          hitEnd = true;
        } else if (next <= 0) {
          next = 0;
          _dir = 1;
          _pause = _pauses.first;
          hitEnd = true;
        }
        _s = next;
        final seg = _segmentAt(_s);
        // Pause briefly when arriving at an intermediate route stop.
        if (!hitEnd && seg != prevSeg) {
          final idx = _dir > 0 ? seg : seg + 1;
          if (idx > 0 && idx < _points.length - 1 && _pauses[idx] > 0) {
            _pause = _pauses[idx];
          }
        }
        final a = _points[seg];
        final b = _points[seg + 1];
        final segLen = _cum[seg + 1] - _cum[seg];
        final t = segLen <= 0
            ? 0.0
            : ((_s - _cum[seg]) / segLen).clamp(0.0, 1.0);
        final target = a + (b - a) * t;
        if (target.distanceTo(position) > 0.01) moving = true;
        position.setFrom(target);
        final dx = (b.x - a.x) * _dir;
        if (dx.abs() > 4) _facing = dx > 0 ? 1 : -1;
        if (moving) _phase += dt * 8.4;
      }
    }
    final wanted = moving ? 1.0 : 0.0;
    _stride += (wanted - _stride) * (dt * 8).clamp(0.0, 1.0);
    _idle += dt * 2.2 + (moving ? 0 : dt);
    super.update(dt);
  }

  @override
  void render(Canvas canvas) {
    final variant =
        npc.name.codeUnits.fold<int>(0, (sum, unit) => sum + unit) % 5;
    drawStickFigure(
      canvas,
      width: size.x,
      height: size.y,
      phase: _phase,
      stride: _stride,
      facing: _facing,
      idle: _idle,
      shirt: Color(npc.shirt),
      skin: Color(npc.skin),
      hair: Color(npc.hair),
      shorts: const Color(0xFF5B6E8C),
      variant: variant,
    );
    // Small name chip above the head.
    final tp = _namePainter;
    final cx = size.x / 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, -8),
          width: tp.width + 14,
          height: tp.height + 6,
        ),
        const Radius.circular(7),
      ),
      Paint()..color = const Color(0xB32B211B),
    );
    tp.paint(canvas, Offset(cx - tp.width / 2, -8 - tp.height / 2));
  }
}

/// Floating trigger point over a furniture prop: a gently pulsing gold
/// ring that marks exactly where an interaction lives. Purely visual —
/// never solid, never an interactable itself.
class TriggerMarker extends PositionComponent {
  double _phase = 0.0;

  TriggerMarker({required Vector2 at})
    : super(
        position: at,
        size: Vector2(48, 48),
        anchor: Anchor.center,
        // Above furniture and the player: the trigger point must stay
        // visible even when its prop is drawn over the player.
        priority: 102,
      );

  @override
  void update(double dt) {
    super.update(dt);
    _phase += dt * 2.5;
  }

  @override
  void render(Canvas canvas) {
    final pulse = (math.sin(_phase) + 1) / 2; // 0..1
    canvas.save();
    canvas.translate(0, math.sin(_phase) * 4);
    final center = Offset(size.x / 2, size.y / 2);
    canvas.drawCircle(
      center,
      10 + 7 * pulse,
      Paint()
        ..color = Colors.white.withAlpha((40 + 120 * (1 - pulse)).toInt())
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawCircle(center, 4, Paint()..color = Colors.white.withAlpha(220));
    canvas.restore();
  }
}

/// Draws a bold centred label inside [size], used by interior components.
///
/// Text layout is cached per unique style: these labels are static, and
/// laying out a TextPainter every frame for every building (~20 × 60fps)
/// was a major frame-time cost on phones (visible as camera stutter
/// while walking zoomed).
final Map<String, TextPainter> _labelCache = {};

void drawCenteredLabel(
  Canvas canvas,
  Vector2 size,
  String text, {
  required Color color,
  required double fontSize,
  bool shadow = false,
}) {
  final key = '$text|$fontSize|${color.toARGB32()}|$shadow';
  var painter = _labelCache[key];
  if (painter == null) {
    painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          shadows: shadow
              ? const [Shadow(color: Colors.black54, blurRadius: 3)]
              : null,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    _labelCache[key] = painter;
  }
  painter.paint(
    canvas,
    Offset((size.x - painter.width) / 2, (size.y - painter.height) / 2),
  );
}
