import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;
import '../player/stick_figure.dart';
import '../../models/prop_features.dart';
import 'interactable.dart';
import 'interior_data.dart';
import 'interior_theme.dart';
import 'life_world.dart';
import 'top_view_props.dart';

part 'interior_top_theme.dart';

/// The scene *inside* a building: a room with walls, furniture and a doorway
/// back out to the town. Built from an [InteriorLayout].
class InteriorWorld extends LifeWorld {
  final InteriorLayout layout;
  final void Function(Interactable?) onNearestChanged;

  final List<PositionComponent> _solids = [];
  final List<Interactable> _interactables = [];
  final List<InteriorNpcBlock> _npcBlocks = [];
  ExitDoor? _exitDoor;

  /// Townspeople who walked in from the street and are visiting right now.
  /// Their look and activity come from the live town crowd, so they keep
  /// their identity between the street and the room.
  final List<InteriorNpc> visitors;

  /// Player feet position fed in by LifeGame each frame (like the town's
  /// traffic feed). Drives furniture depth-sorting below.
  Vector2? playerPosition;

  /// True when it is night inside the room: some people turn on flashlights.
  bool isNight = false;

  /// Tells every person in the room whether it is night.
  void setNight(bool night) {
    if (isNight == night) return;
    isNight = night;
    for (final npc in _npcBlocks) {
      npc.setNight(night);
    }
  }

  InteriorWorld({
    required this.layout,
    required this.onNearestChanged,
    this.visitors = const [],
  });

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

  /// Ambient people in the room (used by the first-person view).
  List<InteriorNpcBlock> get npcBlocks => _npcBlocks;

  @override
  List<Interactable> interactables() => [?_exitDoor, ..._interactables];

  @override
  Future<void> onLoad() async {
    final w = layout.width;
    final h = layout.height;
    final theme = interiorThemeFor(layout.id);

    add(_FloorBackdrop(layout: layout, theme: theme));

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
    // Theme-dressed wall faces, wallpaper, wainscot, framed art, shelves,
    // signage and ceiling-adjacent trim drawn over the flat wall paint.
    // Windows (priority 1) stay untouched, props (50+) draw above it.
    add(InteriorWallThemeBlock(layout: layout, theme: theme));

    for (final wall in layout.walls) {
      _addSolid(
        InteriorWallBlock(
          wall: wall,
          wallColor: layout.wallColor,
          trimColor: layout.trimColor,
          theme: theme,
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

    // Ambient people inside the room, plus any townspeople who walked in
    // from the street. They do not block movement, but the player can walk
    // up and talk to them.
    for (final npc in [...layout.npcs, ...visitors]) {
      final block = InteriorNpcBlock(npc: npc);
      // Inside people know the room: they stop instead of walking through
      // furniture or through the player.
      block.canWalkTo = _canNpcStand;
      block.setNight(isNight);
      _npcBlocks.add(block);
      _interactables.add(block);
      add(block);
    }

    _exitDoor = ExitDoor(layout: layout, at: doorPosition);
    add(_exitDoor!);

    // Signature per-venue hero landmark and the small living details
    // (candle flames, steam wisps) that bring the room to life above the
    // furniture layer and below the player.
    add(InteriorHeroBlock(layout: layout, theme: theme));
    add(InteriorAmbienceBlock(layout: layout, theme: theme));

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
      if (block.isTree) {
        block.priority = InteriorPropBlock.treePriority;
        continue;
      }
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

  /// True when an indoor NPC may stand at [point] without overlapping a
  /// furniture solid or the player's feet.
  bool _canNpcStand(Vector2 point) {
    final body = Rect.fromCenter(
      center: Offset(point.x, point.y - 14),
      width: 22,
      height: 16,
    );
    for (final solid in _solids) {
      if (body.overlaps(solid.toRect())) return false;
    }
    final p = playerPosition;
    if (p != null) {
      final feet = Rect.fromCenter(
        center: Offset(p.x, p.y - 12),
        width: 34,
        height: 34,
      );
      if (body.overlaps(feet)) return false;
    }
    return true;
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
  Future<void> onInteract(LifeInteractContext ctx) async => ctx.exitLocation();

  @override
  void render(Canvas canvas) {
    final theme = interiorThemeFor(layout.id);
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
    if (theme.exitSign) {
      // Soft green emergency glow washing the threshold and jambs.
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, 0, size.x, size.y));
      final glow = Rect.fromCenter(
        center: Offset(size.x / 2, 18),
        width: size.x * 0.9,
        height: 64,
      );
      canvas.drawRect(
        glow,
        Paint()
          ..shader = ui.Gradient.radial(
            glow.center,
            glow.width * 0.5,
            [
              const Color(0xFF6BFFA8).withValues(alpha: 0.26),
              const Color(0xFF6BFFA8).withValues(alpha: 0.0),
            ],
          ),
      );
      canvas.restore();
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(size.x / 2, 28),
            width: 74,
            height: 24,
          ),
          const Radius.circular(5),
        ),
        Paint()..color = const Color(0xFF123B25),
      );
      drawCenteredLabel(
        canvas,
        Vector2(size.x, 44),
        'EXIT',
        color: const Color(0xFFB8FFD2),
        fontSize: 17,
      );
      return;
    }
    drawCenteredLabel(canvas, size, 'EXIT', color: Colors.white, fontSize: 20);
  }
}

/// A solid partition wall that splits an open interior into rooms.
/// Painted from above as a light wall with an accent band and a shadow.
class InteriorWallBlock extends PositionComponent {
  final InteriorWall wall;
  final int wallColor;
  final int trimColor;
  final InteriorTheme? theme;

  InteriorWallBlock({
    required this.wall,
    required this.wallColor,
    required this.trimColor,
    this.theme,
  }) : super(
         position: Vector2(wall.x, wall.y),
         size: Vector2(wall.w, wall.h),
         priority: 0,
       );

  @override
  void render(Canvas canvas) {
    final rect = Rect.fromLTWH(0, 0, size.x, size.y);
    final trim = Color(trimColor);
    final themed = theme;
    final wains = themed?.wainscot ?? WainscotKind.none;
    final band = themed != null && wains != WainscotKind.none
        ? (themed.wainscotColor ?? trim)
        : trim;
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
    // A subtle tonal edge on one face keeps partitions from looking flat.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, [
          Colors.white.withValues(alpha: 0.08),
          Colors.black.withValues(alpha: 0.06),
        ]),
    );
    // Light top edge.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.x, math.min(3, size.y)),
      Paint()..color = Colors.white.withAlpha(160),
    );
    // Thin accent band along the wall, echoing the themed wainscot/trim.
    if (size.x >= size.y) {
      final y = (size.y - 5) / 2;
      canvas.drawRect(
        Rect.fromLTWH(3, y, size.x - 6, 5),
        Paint()..color = band,
      );
      // Little panel ticks so the band reads as wainscoting from above.
      final tick = Paint()
        ..color = _mixColor(band, Colors.black, 0.22)
        ..strokeWidth = 1.2;
      for (double x = 12; x < size.x - 8; x += 26) {
        canvas.drawLine(Offset(x, y), Offset(x, y + 5), tick);
      }
    } else {
      final x = (size.x - 5) / 2;
      canvas.drawRect(
        Rect.fromLTWH(x, 3, 5, size.y - 6),
        Paint()..color = band,
      );
      final tick = Paint()
        ..color = _mixColor(band, Colors.black, 0.22)
        ..strokeWidth = 1.2;
      for (double y = 12; y < size.y - 8; y += 26) {
        canvas.drawLine(Offset(x, y), Offset(x + 5, y), tick);
      }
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
    switch (layout.id) {
      case 'school':
        _paintSchool(canvas, size.x, size.y);
        return;
      case 'church':
        _paintChurch(canvas, size.x, size.y);
        return;
      case 'workplace':
        _paintWorkplace(canvas, size.x, size.y);
        return;
      case 'bank':
        _paintBank(canvas, size.x, size.y);
        return;
      case 'mall':
        _paintMall(canvas, size.x, size.y);
        return;
      case 'repair':
        _paintRepair(canvas, size.x, size.y);
        return;
      case 'bookstore':
        _paintBookstore(canvas, size.x, size.y);
        return;
      case 'supermarket':
        _paintSupermarket(canvas, size.x, size.y);
        return;
      case 'pizzahut':
        _paintPizzahut(canvas, size.x, size.y);
        return;
      case 'hospital':
        _paintHospital(canvas, size.x, size.y);
        return;
      case 'restaurant':
        _paintRestaurant(canvas, size.x, size.y);
        return;
      case 'laundry':
        _paintLaundry(canvas, size.x, size.y);
        return;
      case 'police':
        _paintPolice(canvas, size.x, size.y);
        return;
      case 'computer':
        _paintComputer(canvas, size.x, size.y);
        return;
      case 'hotel':
        _paintHotel(canvas, size.x, size.y);
        return;
    }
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
    if (layout.id == 'home') _drawFlowerBox(canvas, w, h);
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

  // ---- Per-building window styles -------------------------------------

  void _windowShadow(
    Canvas canvas,
    double w,
    double h, {
    double radius = 12,
    double dx = 6,
    double dy = 8,
  }) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(dx, dy, w, h),
        Radius.circular(radius),
      ),
      Paint()..color = const Color(0x22000000),
    );
  }

  void _frameRect(
    Canvas canvas,
    double w,
    double h,
    Color light,
    Color dark, {
    double radius = 10,
    double thickness = 6,
  }) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, w, h),
        Radius.circular(radius),
      ),
      Paint()..color = dark,
    );
    final t = thickness * 0.45;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(t, t, w - t * 2, h - t * 2),
        Radius.circular(math.max(1, radius - 2)),
      ),
      Paint()..color = light,
    );
  }

  void _glaze(
    Canvas canvas,
    RRect glass,
    void Function(Canvas, Rect) view, {
    bool reflections = true,
  }) {
    canvas.save();
    canvas.clipRRect(glass);
    view(canvas, glass.outerRect);
    if (reflections) _drawReflections(canvas, glass.outerRect);
    canvas.restore();
    canvas.drawRRect(
      glass.deflate(0.8),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withAlpha(115),
    );
  }

  void _sill(Canvas canvas, double w, double h, Color color) {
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
      Paint()..color = color,
    );
    canvas.drawLine(
      sillRect.topLeft + const Offset(4, 1.5),
      sillRect.topRight + const Offset(-4, 1.5),
      Paint()
        ..color = Colors.white.withAlpha(110)
        ..strokeWidth = 1.6,
    );
  }

  void _sky(Canvas canvas, Rect r, List<Color> colors, [List<double>? stops]) {
    final effStops =
        stops ?? (colors.length == 3 ? const [0.0, 0.5, 1.0] : null);
    canvas.drawRect(
      r,
      Paint()
        ..shader = ui.Gradient.linear(
          r.topCenter,
          r.bottomCenter,
          colors,
          effStops,
        ),
    );
  }

  void _cloud(
    Canvas canvas,
    Offset c,
    double s, {
    Color color = const Color(0xD9FFFFFF),
  }) {
    final p = Paint()..color = color;
    canvas.drawOval(
      Rect.fromCenter(center: c, width: 44 * s, height: 13 * s),
      p,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(-10 * s, -5 * s),
        width: 24 * s,
        height: 14 * s,
      ),
      p,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(10 * s, -6 * s),
        width: 28 * s,
        height: 16 * s,
      ),
      p,
    );
  }

  void _blinds(Canvas canvas, Rect r, double fraction, Color color) {
    final bottom = r.top + r.height * fraction;
    canvas.save();
    canvas.clipRect(r);
    for (double y = r.top + 2; y < bottom - 4; y += 7) {
      canvas.drawRect(
        Rect.fromLTWH(r.left, y, r.width, 4.6),
        Paint()..color = color,
      );
      canvas.drawRect(
        Rect.fromLTWH(r.left, y + 4.6, r.width, 1.4),
        Paint()..color = const Color(0x44000000),
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(r.left, bottom - 4, r.width, 5),
        const Radius.circular(2),
      ),
      Paint()..color = _shade(color, 0.25),
    );
    canvas.restore();
  }

  void _stringLights(Canvas canvas, Rect r, {double sag = 14, int count = 8}) {
    final start = Offset(r.left + 4, r.top);
    final end = Offset(r.right - 4, r.top);
    final ctrl = Offset(r.center.dx, r.top + sag);
    final wire = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(ctrl.dx, ctrl.dy, end.dx, end.dy);
    canvas.drawPath(
      wire,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = const Color(0xFF3E2A1A),
    );
    for (int i = 0; i < count; i++) {
      final t = (i + 0.5) / count;
      final mt = 1 - t;
      final x = mt * mt * start.dx + 2 * mt * t * ctrl.dx + t * t * end.dx;
      final y = mt * mt * start.dy + 2 * mt * t * ctrl.dy + t * t * end.dy;
      canvas.drawCircle(
        Offset(x, y + 2.5),
        5.2,
        Paint()..color = const Color(0x44FFD27A),
      );
      canvas.drawCircle(
        Offset(x, y + 2.5),
        2.4,
        Paint()..color = const Color(0xFFFFE9AE),
      );
    }
  }

  // ---- School: white classroom panes looking onto the schoolyard ----

  void _paintSchool(Canvas canvas, double w, double h) {
    const frame = Color(0xFFF4F1E8);
    const frameDk = Color(0xFFB9B3A2);
    const frameHi = Color(0xFFFFFFFF);
    _windowShadow(canvas, w, h, radius: 8);
    _frameRect(canvas, w, h, frame, frameDk, radius: 8, thickness: 8);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4, 4, w - 8, h - 8),
        const Radius.circular(6),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = frameHi,
    );
    final gr = Rect.fromLTWH(14, 14, w - 28, h - 28);
    final glass = RRect.fromRectAndRadius(gr, const Radius.circular(3));
    _glaze(canvas, glass, _viewSchoolyard);

    // White 2 x 2 classroom panes.
    final bar = Paint()..color = frame;
    final vx = w / 2 - 3.5;
    final hy = gr.top + gr.height / 2 - 3.5;
    canvas.drawRect(
      Rect.fromLTWH(vx + 1.6, gr.top, 7, gr.height),
      Paint()..color = const Color(0x33000000),
    );
    canvas.drawRect(Rect.fromLTWH(vx, gr.top, 7, gr.height), bar);
    canvas.drawRect(
      Rect.fromLTWH(gr.left, hy + 1.6, gr.width, 7),
      Paint()..color = const Color(0x33000000),
    );
    canvas.drawRect(Rect.fromLTWH(gr.left, hy, gr.width, 7), bar);
    canvas.drawLine(
      Offset(vx + 2, gr.top),
      Offset(vx + 2, gr.bottom),
      Paint()
        ..color = frameHi
        ..strokeWidth = 1.2,
    );
    canvas.drawLine(
      Offset(gr.left, hy + 2),
      Offset(gr.right, hy + 2),
      Paint()
        ..color = frameHi
        ..strokeWidth = 1.2,
    );
    canvas.drawRRect(
      glass.inflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = frameDk,
    );

    // Gold star sticker and a paper note taped to the glass.
    canvas.save();
    canvas.clipRRect(glass);
    final starCenter = Offset(gr.left + 16, gr.top + 15);
    final star = Path();
    for (int i = 0; i < 10; i++) {
      final rad = i.isEven ? 7.0 : 3.2;
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = starCenter + Offset(math.cos(a) * rad, math.sin(a) * rad);
      if (i == 0) {
        star.moveTo(p.dx, p.dy);
      } else {
        star.lineTo(p.dx, p.dy);
      }
    }
    star.close();
    canvas.drawPath(star, Paint()..color = const Color(0xFFFFD45C));
    final note = Rect.fromLTWH(gr.right - 34, gr.top + 8, 24, 20);
    canvas.drawRect(
      note.shift(const Offset(1, 1.5)),
      Paint()..color = const Color(0x22000000),
    );
    canvas.drawRect(note, Paint()..color = const Color(0xFFFFF7D6));
    canvas.drawRect(
      Rect.fromLTWH(note.left + 4, note.top + 5, 16, 1.6),
      Paint()..color = const Color(0xFF9C8A6A),
    );
    canvas.drawRect(
      Rect.fromLTWH(note.left + 4, note.top + 10, 12, 1.6),
      Paint()..color = const Color(0xFF9C8A6A),
    );
    canvas.restore();
    _sill(canvas, w, h, const Color(0xFFC99A55));
  }

  /// Bright schoolyard: schoolhouse, flagpole, tree and grass.
  void _viewSchoolyard(Canvas canvas, Rect r) {
    _sky(canvas, r, const [
      Color(0xFF9FD8FA),
      Color(0xFFD9F1FF),
      Color(0xFFF2FBFF),
    ]);
    canvas.drawCircle(
      Offset(r.right - r.width * 0.18, r.top + r.height * 0.2),
      14,
      Paint()..color = const Color(0xFFFFF1A8),
    );
    _cloud(
      canvas,
      Offset(r.left + r.width * 0.22, r.top + r.height * 0.2),
      0.8,
    );
    _cloud(
      canvas,
      Offset(r.left + r.width * 0.55, r.top + r.height * 0.12),
      0.55,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        r.left,
        r.bottom - r.height * 0.18,
        r.width,
        r.height * 0.18,
      ),
      Paint()..color = const Color(0xFF8ECF6E),
    );
    final b = Rect.fromLTWH(
      r.left + r.width * 0.2,
      r.top + r.height * 0.38,
      r.width * 0.56,
      r.height * 0.44,
    );
    canvas.drawRect(b, Paint()..color = const Color(0xFFF4E3BD));
    final roof = Path()
      ..moveTo(b.left - 8, b.top)
      ..lineTo(b.right + 8, b.top)
      ..lineTo(b.right - 10, b.top - 16)
      ..lineTo(b.left + 10, b.top - 16)
      ..close();
    canvas.drawPath(roof, Paint()..color = const Color(0xFFC0503F));
    for (int i = 0; i < 4; i++) {
      final wx = b.left + 12 + i * (b.width - 24) / 4;
      final ww = (b.width - 24) / 4 - 8;
      final pane = Rect.fromLTWH(wx, b.top + 12, ww, b.height * 0.26);
      canvas.drawRect(pane, Paint()..color = const Color(0xFF6FA6D8));
      canvas.drawRect(
        Rect.fromLTWH(pane.center.dx - 1, pane.top, 2, pane.height),
        Paint()..color = const Color(0xFFF4E3BD),
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(b.center.dx - 9, b.bottom - 26, 18, 26),
      Paint()..color = const Color(0xFF7A4A2A),
    );
    canvas.drawCircle(
      Offset(b.center.dx, b.top - 10),
      7,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(b.center.dx, b.top - 10),
      7,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF5B4636),
    );
    final fx = r.left + r.width * 0.82;
    canvas.drawLine(
      Offset(fx, r.bottom - r.height * 0.18),
      Offset(fx, r.top + r.height * 0.22),
      Paint()
        ..color = const Color(0xFFB8C2CC)
        ..strokeWidth = 2.5,
    );
    final flag = Path()
      ..moveTo(fx, r.top + r.height * 0.22)
      ..lineTo(fx + 22, r.top + r.height * 0.27)
      ..lineTo(fx, r.top + r.height * 0.33)
      ..close();
    canvas.drawPath(flag, Paint()..color = const Color(0xFFD64541));
    canvas.drawRect(
      Rect.fromLTWH(r.left + r.width * 0.08, r.bottom - 34, 5, 24),
      Paint()..color = const Color(0xFF7A5A3A),
    );
    canvas.drawCircle(
      Offset(r.left + r.width * 0.08 + 2, r.bottom - 40),
      16,
      Paint()..color = const Color(0xFF63A857),
    );
  }

  // ---- Church: gothic pointed arch with stained glass ----

  void _paintChurch(Canvas canvas, double w, double h) {
    const stone = Color(0xFF6F6486);
    const stoneDk = Color(0xFF453B58);
    const stoneHi = Color(0xFF9F95B5);
    _windowShadow(canvas, w, h, radius: 18);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, w, h),
        const Radius.circular(18),
      ),
      Paint()..color = stoneDk,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4, 4, w - 8, h - 8),
        const Radius.circular(14),
      ),
      Paint()..color = stone,
    );
    final joint = Paint()
      ..color = stoneDk.withAlpha(90)
      ..strokeWidth = 1.2;
    for (double y = 30; y < h - 16; y += 26) {
      canvas.drawLine(Offset(4, y), Offset(w * 0.14, y), joint);
      canvas.drawLine(Offset(w * 0.86, y), Offset(w - 4, y), joint);
    }

    const inset = 15.0;
    final left = inset;
    final right = w - inset;
    final top = inset;
    final bottom = h - inset;
    final midX = w / 2;
    final springY = top + (bottom - top) * 0.34;
    final arch = Path()
      ..moveTo(left, bottom)
      ..lineTo(left, springY)
      ..quadraticBezierTo(
        left + (midX - left) * 0.2,
        top + (bottom - top) * 0.05,
        midX,
        top,
      )
      ..quadraticBezierTo(
        right - (right - midX) * 0.2,
        top + (bottom - top) * 0.05,
        right,
        springY,
      )
      ..lineTo(right, bottom)
      ..close();

    canvas.save();
    canvas.clipPath(arch);
    _viewStainedGlass(
      canvas,
      Rect.fromLTWH(left, top, right - left, bottom - top),
    );
    canvas.restore();

    canvas.drawPath(
      arch,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = stoneDk,
    );
    canvas.drawPath(
      arch,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = stoneHi.withAlpha(150),
    );
    final key = Path()
      ..moveTo(midX - 9, top - 10)
      ..lineTo(midX + 9, top - 10)
      ..lineTo(midX + 5, top + 9)
      ..lineTo(midX - 5, top + 9)
      ..close();
    canvas.drawPath(key, Paint()..color = stoneHi);
    canvas.drawPath(
      key,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = stoneDk,
    );
    _sill(canvas, w, h, stoneHi);
  }

  /// Jewel-coloured mosaic panes with a rose window and a soft glow.
  void _viewStainedGlass(Canvas canvas, Rect r) {
    canvas.drawRect(r, Paint()..color = const Color(0xFF211A33));
    const palette = [
      Color(0xFF3F5FD6),
      Color(0xFFD9414A),
      Color(0xFFF2B233),
      Color(0xFF3FA05A),
      Color(0xFF8E57C8),
      Color(0xFF36B3C9),
    ];
    const cols = 4;
    const rows = 7;
    final cw = r.width / cols;
    final ch = r.height / rows;
    for (int row = 0; row < rows; row++) {
      for (int col = 0; col < cols; col++) {
        final c = palette[(row * 3 + col * 2 + col * row) % palette.length];
        final tile = Rect.fromLTWH(
          r.left + col * cw + 1.5,
          r.top + row * ch + 1.5,
          cw - 3,
          ch - 3,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(tile, const Radius.circular(2)),
          Paint()..color = c,
        );
        canvas.drawRect(
          Rect.fromLTWH(tile.left + 2, tile.top + 2, tile.width * 0.42, 2),
          Paint()..color = Colors.white.withAlpha(55),
        );
      }
    }
    final center = Offset(r.center.dx, r.top + r.height * 0.3);
    final rr = math.min(r.width, r.height) * 0.2;
    canvas.drawCircle(center, rr + 3, Paint()..color = const Color(0xFF1A1428));
    canvas.drawCircle(center, rr, Paint()..color = const Color(0xFFF2B233));
    const petals = [
      Color(0xFFD9414A),
      Color(0xFF3F5FD6),
      Color(0xFF3FA05A),
      Color(0xFF8E57C8),
      Color(0xFF36B3C9),
      Color(0xFFD9414A),
      Color(0xFF3F5FD6),
      Color(0xFFF2B233),
    ];
    for (int i = 0; i < 8; i++) {
      final a0 = i * math.pi / 4;
      final a1 = a0 + math.pi / 8;
      final a2 = a0 + math.pi / 4;
      final p = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(
          center.dx + math.cos(a0) * (rr - 3),
          center.dy + math.sin(a0) * (rr - 3),
        )
        ..quadraticBezierTo(
          center.dx + math.cos(a1) * (rr - 1),
          center.dy + math.sin(a1) * (rr - 1),
          center.dx + math.cos(a2) * (rr - 3),
          center.dy + math.sin(a2) * (rr - 3),
        )
        ..close();
      canvas.drawPath(p, Paint()..color = petals[i]);
      canvas.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..color = const Color(0xFF1A1428),
      );
    }
    canvas.drawCircle(
      center,
      rr * 0.32,
      Paint()..color = const Color(0xFFFFE9A0),
    );
    canvas.drawCircle(
      center,
      rr * 0.32,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = const Color(0xFF1A1428),
    );
    canvas.drawRect(
      r,
      Paint()
        ..shader = ui.Gradient.linear(
          r.topCenter,
          r.bottomCenter,
          const [Color(0x44FFF3C4), Color(0x00FFF3C4), Color(0x22FFE9A0)],
          const [0.0, 0.5, 1.0],
        ),
    );
  }

  // ---- Workplace: office window with half-lowered blinds and city view ----

  void _paintWorkplace(Canvas canvas, double w, double h) {
    const frame = Color(0xFF3F4B5B);
    const frameDk = Color(0xFF222B37);
    const frameHi = Color(0xFF66768B);
    _windowShadow(canvas, w, h, radius: 4);
    _frameRect(canvas, w, h, frame, frameDk, radius: 4, thickness: 8);
    final gr = Rect.fromLTWH(12, 12, w - 24, h - 24);
    final glass = RRect.fromRectAndRadius(gr, const Radius.circular(2));
    _glaze(canvas, glass, _viewCity);
    canvas.save();
    canvas.clipRRect(glass);
    _blinds(canvas, gr, 0.46, const Color(0xFFA9B8C9));
    canvas.drawLine(
      Offset(gr.right - 16, gr.top + gr.height * 0.46),
      Offset(gr.right - 16, gr.bottom - 3),
      Paint()
        ..color = const Color(0xFFDDE6EF)
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(
      Offset(gr.right - 16, gr.bottom - 2),
      2.2,
      Paint()..color = const Color(0xFFDDE6EF),
    );
    canvas.restore();
    final vx = w * 0.62;
    canvas.drawRect(
      Rect.fromLTWH(vx, gr.top, 4, gr.height),
      Paint()..color = frame,
    );
    canvas.drawRect(
      Rect.fromLTWH(vx, gr.top, 1.2, gr.height),
      Paint()..color = frameHi,
    );
    canvas.drawRRect(
      glass.inflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = frameDk,
    );
    _sill(canvas, w, h, const Color(0xFF566578));
  }

  /// City skyline, in daylight or at night with lit windows.
  void _viewCity(Canvas canvas, Rect r, {bool night = false}) {
    if (night) {
      _sky(canvas, r, const [
        Color(0xFF101736),
        Color(0xFF27305E),
        Color(0xFF4B3F72),
      ]);
      canvas.drawCircle(
        Offset(r.right - r.width * 0.2, r.top + r.height * 0.24),
        11,
        Paint()..color = const Color(0xFFF4EEC8),
      );
    } else {
      _sky(canvas, r, const [
        Color(0xFF9AD3F5),
        Color(0xFFCDEBFA),
        Color(0xFFEFF9FF),
      ]);
      canvas.drawCircle(
        Offset(r.right - r.width * 0.2, r.top + r.height * 0.22),
        13,
        Paint()..color = const Color(0xFFFFF4B8),
      );
      _cloud(
        canvas,
        Offset(r.left + r.width * 0.26, r.top + r.height * 0.2),
        0.7,
      );
    }
    const bldgs = <List<double>>[
      [0.04, 0.12, 0.46],
      [0.17, 0.10, 0.62],
      [0.28, 0.14, 0.38],
      [0.43, 0.10, 0.56],
      [0.54, 0.13, 0.44],
      [0.68, 0.11, 0.66],
      [0.80, 0.15, 0.40],
    ];
    const dayBodies = [Color(0xFFB7C8DC), Color(0xFF9FB4CC), Color(0xFFAFC2D8)];
    for (int i = 0; i < bldgs.length; i++) {
      final b = bldgs[i];
      final rect = Rect.fromLTWH(
        r.left + r.width * b[0],
        r.bottom - r.height * b[2],
        r.width * b[1],
        r.height * b[2],
      );
      canvas.drawRect(
        rect,
        Paint()..color = night ? const Color(0xFF1B2148) : dayBodies[i % 3],
      );
      final lit = Paint()
        ..color = night ? const Color(0xFFFFD97A) : const Color(0xFFE6F1FA);
      for (double wy = rect.top + 6; wy < rect.bottom - 4; wy += 9) {
        for (double wx = rect.left + 4; wx < rect.right - 5; wx += 8) {
          if (night && ((wx + wy).toInt() % 3) == 0) continue;
          canvas.drawRect(Rect.fromLTWH(wx, wy, 3.5, 4.5), lit);
        }
      }
    }
  }

  // ---- Bank: classical stone frame with brass security grille ----

  void _paintBank(Canvas canvas, double w, double h) {
    const stone = Color(0xFFCFC8B8);
    const stoneDk = Color(0xFF877E6C);
    const stoneHi = Color(0xFFE9E3D5);
    const brass = Color(0xFFC9A44C);
    const brassDk = Color(0xFF755A1C);
    _windowShadow(canvas, w, h, radius: 4);
    _frameRect(canvas, w, h, stone, stoneDk, radius: 3, thickness: 8);
    for (final x in [4.0, w - 17.0]) {
      canvas.drawRect(
        Rect.fromLTWH(x, 10, 13, h - 20),
        Paint()..color = stoneHi,
      );
      canvas.drawRect(
        Rect.fromLTWH(x + 4, 14, 2, h - 28),
        Paint()..color = stoneDk.withAlpha(110),
      );
      canvas.drawRect(
        Rect.fromLTWH(x + 8, 14, 2, h - 28),
        Paint()..color = stoneDk.withAlpha(110),
      );
    }
    final gr = Rect.fromLTWH(19, 14, w - 38, h - 28);
    final glass = RRect.fromRectAndRadius(gr, const Radius.circular(2));
    _glaze(canvas, glass, _viewCity);

    canvas.save();
    canvas.clipRRect(glass);
    final bar = Paint()..color = brass;
    final barDk = Paint()..color = brassDk;
    for (final f in [0.25, 0.5, 0.75]) {
      final x = gr.left + gr.width * f - 2.2;
      canvas.drawRect(
        Rect.fromLTWH(x + 1.2, gr.top, 4.4, gr.height),
        Paint()..color = const Color(0x33000000),
      );
      canvas.drawRect(Rect.fromLTWH(x, gr.top, 4.4, gr.height), bar);
      canvas.drawRect(
        Rect.fromLTWH(x + 1, gr.top, 1.2, gr.height),
        Paint()..color = const Color(0x88FFF0C0),
      );
    }
    final hy = gr.top + gr.height * 0.5 - 2.2;
    canvas.drawRect(Rect.fromLTWH(gr.left, hy, gr.width, 4.4), bar);
    canvas.drawRect(Rect.fromLTWH(gr.left, hy + 3, gr.width, 1.4), barDk);
    final plate = Rect.fromLTWH(gr.right - 28, gr.bottom - 18, 22, 11);
    canvas.drawRRect(
      RRect.fromRectAndRadius(plate, const Radius.circular(2)),
      Paint()..color = brass,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(plate, const Radius.circular(2)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = brassDk,
    );
    canvas.restore();

    final key = Path()
      ..moveTo(w / 2 - 12, 2)
      ..lineTo(w / 2 + 12, 2)
      ..lineTo(w / 2 + 8, 20)
      ..lineTo(w / 2 - 8, 20)
      ..close();
    canvas.drawPath(key, Paint()..color = stoneHi);
    canvas.drawPath(
      key,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = stoneDk,
    );
    canvas.drawCircle(Offset(w / 2, 11), 4.4, Paint()..color = brass);
    canvas.drawCircle(
      Offset(w / 2, 11),
      4.4,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = brassDk,
    );
    _sill(canvas, w, h, stoneHi);
    canvas.drawRect(
      Rect.fromLTWH(-6, h + 5, w + 12, 2),
      Paint()..color = const Color(0x33000000),
    );
  }

  // ---- Mall: chrome display window with bunting and sale tag ----

  void _paintMall(Canvas canvas, double w, double h) {
    const chrome = Color(0xFFDCE2EA);
    const chromeDk = Color(0xFF8B94A3);
    const chromeHi = Color(0xFFF7FAFD);
    _windowShadow(canvas, w, h, radius: 12);
    _frameRect(canvas, w, h, chrome, chromeDk, radius: 12, thickness: 8);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4, 4, w - 8, h - 8),
        const Radius.circular(10),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = chromeHi,
    );
    final gr = Rect.fromLTWH(14, 14, w - 28, h - 28);
    final glass = RRect.fromRectAndRadius(gr, const Radius.circular(6));
    _glaze(canvas, glass, _viewMallDisplay);

    final bar = Paint()..color = chrome;
    final vx = w / 2 - 3;
    final hy = gr.top + gr.height * 0.66 - 2.5;
    canvas.drawRect(Rect.fromLTWH(vx, gr.top, 6, gr.height), bar);
    canvas.drawRect(
      Rect.fromLTWH(vx, gr.top, 1.6, gr.height),
      Paint()..color = chromeHi,
    );
    canvas.drawRect(Rect.fromLTWH(gr.left, hy, gr.width, 5), bar);
    canvas.drawRect(
      Rect.fromLTWH(gr.left, hy, gr.width, 1.4),
      Paint()..color = chromeHi,
    );
    canvas.drawRect(
      Rect.fromLTWH(gr.left, hy + 5, gr.width, 1.3),
      Paint()..color = const Color(0x33000000),
    );
    canvas.drawRRect(
      glass.inflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = chromeDk,
    );
    _sill(canvas, w, h, const Color(0xFFC3CCD9));
  }

  /// Shop-window display: lights, bunting, gifts and a hanging sale tag.
  void _viewMallDisplay(Canvas canvas, Rect r) {
    _sky(canvas, r, const [
      Color(0xFFFDEFF7),
      Color(0xFFE8F2FB),
      Color(0xFFD6E9F8),
    ]);
    final bokeh = Paint()..color = Colors.white.withAlpha(105);
    for (final s in const <List<double>>[
      [0.16, 0.26, 12.0],
      [0.36, 0.18, 8.0],
      [0.68, 0.22, 14.0],
      [0.86, 0.32, 7.0],
    ]) {
      canvas.drawCircle(
        Offset(r.left + r.width * s[0], r.top + r.height * s[1]),
        s[2],
        bokeh,
      );
    }
    // Bunting strung across the window.
    final startY = r.top + 6;
    final ctrlY = r.top + r.height * 0.26;
    final bunt = Path()
      ..moveTo(r.left + 4, startY)
      ..quadraticBezierTo(r.center.dx, ctrlY, r.right - 4, startY);
    canvas.drawPath(
      bunt,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xFF7A6A80),
    );
    const flagColors = [
      Color(0xFFEF6A6A),
      Color(0xFFF6C453),
      Color(0xFF6CC5B0),
      Color(0xFF7B9BE8),
      Color(0xFFE08BB8),
    ];
    for (int i = 0; i < 5; i++) {
      final t = (i + 0.5) / 5;
      final mt = 1 - t;
      final x = r.left + 4 + (r.width - 8) * t;
      final y = mt * mt * startY + 2 * mt * t * ctrlY + t * t * startY;
      final fpath = Path()
        ..moveTo(x - 7, y)
        ..lineTo(x + 7, y)
        ..lineTo(x, y + 13)
        ..close();
      canvas.drawPath(fpath, Paint()..color = flagColors[i]);
    }
    // Hanging sale tag.
    final tag = Rect.fromLTWH(
      r.left + r.width * 0.44,
      r.top + r.height * 0.28,
      26,
      18,
    );
    canvas.drawLine(
      Offset(tag.center.dx, r.top),
      Offset(tag.center.dx, tag.top),
      Paint()
        ..color = const Color(0xFF9A8C9E)
        ..strokeWidth = 1,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(tag, const Radius.circular(3)),
      Paint()..color = const Color(0xFFFFD45C),
    );
    canvas.drawCircle(
      Offset(tag.left + 6, tag.center.dy),
      2.2,
      Paint()..color = const Color(0xFFB8862B),
    );
    final pct = Paint()
      ..color = const Color(0xFFB03A2E)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(tag.left + 12, tag.top + 5),
      Offset(tag.left + 20, tag.bottom - 5),
      pct,
    );
    canvas.drawCircle(
      Offset(tag.left + 13, tag.top + 5),
      1.6,
      Paint()..color = const Color(0xFFB03A2E),
    );
    canvas.drawCircle(
      Offset(tag.left + 19, tag.bottom - 5),
      1.6,
      Paint()..color = const Color(0xFFB03A2E),
    );
    // Display plinths with a gift box and a shopping bag.
    canvas.drawRect(
      Rect.fromLTWH(r.left + r.width * 0.22, r.bottom - 22, r.width * 0.2, 22),
      Paint()..color = const Color(0xFFF7FBFF),
    );
    canvas.drawRect(
      Rect.fromLTWH(r.left + r.width * 0.22, r.bottom - 22, r.width * 0.2, 3),
      Paint()..color = const Color(0xFFC7D6E6),
    );
    final gx = r.left + r.width * 0.26;
    canvas.drawRect(
      Rect.fromLTWH(gx, r.bottom - 42, 20, 20),
      Paint()..color = const Color(0xFFE96A8B),
    );
    canvas.drawRect(
      Rect.fromLTWH(gx + 8, r.bottom - 42, 4, 20),
      Paint()..color = const Color(0xFFFFE08A),
    );
    canvas.drawRect(
      Rect.fromLTWH(gx - 2, r.bottom - 46, 24, 5),
      Paint()..color = const Color(0xFFF7C873),
    );
    canvas.drawRect(
      Rect.fromLTWH(r.left + r.width * 0.58, r.bottom - 18, r.width * 0.2, 18),
      Paint()..color = const Color(0xFFF7FBFF),
    );
    final bx = r.left + r.width * 0.64;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(bx, r.bottom - 44, 22, 26),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF7BB2E8),
    );
    canvas.drawArc(
      Rect.fromLTWH(bx + 5, r.bottom - 52, 12, 16),
      math.pi,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF3E6DA6),
    );
  }

  // ---- Repair shop: riveted steel workshop window ----

  void _paintRepair(Canvas canvas, double w, double h) {
    const steel = Color(0xFF4B5158);
    const steelDk = Color(0xFF272B30);
    const steelHi = Color(0xFF7F8993);
    _windowShadow(canvas, w, h, radius: 3);
    _frameRect(canvas, w, h, steel, steelDk, radius: 4, thickness: 9);
    final gr = Rect.fromLTWH(15, 15, w - 30, h - 30);
    final glass = RRect.fromRectAndRadius(gr, const Radius.circular(2));
    _glaze(canvas, glass, _viewWorkshop);

    final bar = Paint()..color = steel;
    for (final f in const [1 / 3, 2 / 3]) {
      final x = gr.left + gr.width * f - 2.2;
      canvas.drawRect(Rect.fromLTWH(x, gr.top, 4.4, gr.height), bar);
      canvas.drawRect(
        Rect.fromLTWH(x, gr.top, 1.1, gr.height),
        Paint()..color = steelHi,
      );
    }
    final hy = gr.top + gr.height / 2 - 2.2;
    canvas.drawRect(Rect.fromLTWH(gr.left, hy, gr.width, 4.4), bar);
    canvas.drawRect(
      Rect.fromLTWH(gr.left, hy, gr.width, 1.1),
      Paint()..color = steelHi,
    );

    // A hairline crack in one pane.
    canvas.save();
    canvas.clipRRect(glass);
    final crack = Path()
      ..moveTo(gr.left + gr.width * 0.56, gr.top + gr.height * 0.2)
      ..lineTo(gr.left + gr.width * 0.63, gr.top + gr.height * 0.32)
      ..lineTo(gr.left + gr.width * 0.6, gr.top + gr.height * 0.42);
    canvas.drawPath(
      crack,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withAlpha(140),
    );
    canvas.restore();

    for (final p in [
      const Offset(6, 6),
      Offset(w - 6, 6),
      Offset(6, h - 6),
      Offset(w - 6, h - 6),
    ]) {
      canvas.drawCircle(p, 2.6, Paint()..color = steelHi);
      canvas.drawCircle(p, 1.2, Paint()..color = steelDk);
    }
    _sill(canvas, w, h, steelHi);

    // Yellow-black hazard strip along the front of the sill.
    final strip = Rect.fromLTWH(-6, h + 5, w + 12, 5);
    canvas.save();
    canvas.clipRect(strip);
    canvas.drawRect(strip, Paint()..color = const Color(0xFFF2C230));
    final black = Paint()..color = const Color(0xFF23262A);
    for (double x = strip.left - 8; x < strip.right + 8; x += 14) {
      final s = Path()
        ..moveTo(x, strip.bottom)
        ..lineTo(x + 7, strip.top)
        ..lineTo(x + 14, strip.top)
        ..lineTo(x + 7, strip.bottom)
        ..close();
      canvas.drawPath(s, black);
    }
    canvas.restore();
  }

  /// Workshop yard: brick factory with chimney, smoke and steel-grey sky.
  void _viewWorkshop(Canvas canvas, Rect r) {
    _sky(canvas, r, const [
      Color(0xFF9DB3C7),
      Color(0xFFC9D8E4),
      Color(0xFFE6EDF2),
    ]);
    final smoke = Paint()..color = const Color(0x99E8EEF2);
    canvas.drawCircle(
      Offset(r.left + r.width * 0.72, r.top + r.height * 0.16),
      9,
      smoke,
    );
    canvas.drawCircle(
      Offset(r.left + r.width * 0.78, r.top + r.height * 0.1),
      12,
      smoke,
    );
    canvas.drawCircle(
      Offset(r.left + r.width * 0.86, r.top + r.height * 0.15),
      8,
      smoke,
    );
    final fx = r.left + r.width * 0.2;
    final fy = r.top + r.height * 0.36;
    final fw = r.width * 0.62;
    final fh = r.height * 0.46;
    canvas.drawRect(
      Rect.fromLTWH(fx, fy, fw, fh),
      Paint()..color = const Color(0xFF9C5B45),
    );
    final saw = Path()..moveTo(fx, fy);
    for (double sx = fx; sx < fx + fw - 0.1; sx += fw / 4) {
      saw.lineTo(sx + fw / 8, fy - 11);
      saw.lineTo(sx + fw / 4, fy);
    }
    saw.close();
    canvas.drawPath(saw, Paint()..color = const Color(0xFF6D3F32));
    canvas.drawRect(
      Rect.fromLTWH(fx + fw * 0.74, fy - 32, 12, 32),
      Paint()..color = const Color(0xFF844C3B),
    );
    final wp = Paint()..color = const Color(0xFFFFD97A);
    for (int i = 0; i < 4; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          fx + 10 + i * (fw - 20) / 4,
          fy + 12,
          (fw - 20) / 4 - 6,
          11,
        ),
        wp,
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(
        r.left,
        r.bottom - r.height * 0.18,
        r.width,
        r.height * 0.18,
      ),
      Paint()..color = const Color(0xFF7E8389),
    );
    canvas.drawRect(
      Rect.fromLTWH(r.left + r.width * 0.08, r.bottom - 24, 18, 16),
      Paint()..color = const Color(0xFFA87A4A),
    );
    canvas.drawCircle(
      Offset(r.left + r.width * 0.9, r.bottom - 12),
      9,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = const Color(0xFF3E4247),
    );
  }

  // ---- Book store: walnut shop panes with a book display ----

  void _paintBookstore(Canvas canvas, double w, double h) {
    const walnut = Color(0xFF5A3A20);
    const walnutDk = Color(0xFF311E0E);
    const walnutHi = Color(0xFF8C6038);
    const brass = Color(0xFFD9B75C);
    _windowShadow(canvas, w, h, radius: 8);
    _frameRect(canvas, w, h, walnut, walnutDk, radius: 8, thickness: 8);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4, 4, w - 8, h - 8),
        const Radius.circular(6),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = walnutHi,
    );
    final gr = Rect.fromLTWH(13, 13, w - 26, h - 26);
    final glass = RRect.fromRectAndRadius(gr, const Radius.circular(4));
    _glaze(canvas, glass, _viewBookshopStreet);

    final bar = Paint()..color = walnut;
    for (final f in const [1 / 3, 2 / 3]) {
      final x = gr.left + gr.width * f - 3;
      canvas.drawRect(
        Rect.fromLTWH(x + 1.2, gr.top, 6, gr.height),
        Paint()..color = const Color(0x33000000),
      );
      canvas.drawRect(Rect.fromLTWH(x, gr.top, 6, gr.height), bar);
      canvas.drawRect(
        Rect.fromLTWH(x + 1.2, gr.top, 1.4, gr.height),
        Paint()..color = walnutHi,
      );
    }
    final ty = gr.top + gr.height * 0.24;
    canvas.drawRect(Rect.fromLTWH(gr.left, ty, gr.width, 5), bar);
    canvas.drawRect(
      Rect.fromLTWH(gr.left, ty + 1, gr.width, 1.2),
      Paint()..color = walnutHi,
    );
    canvas.drawCircle(Offset(w / 2, ty + 2.5), 3, Paint()..color = brass);
    canvas.drawCircle(
      Offset(w / 2, ty + 2.5),
      3,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = walnutDk,
    );

    // Book display along the bottom of the glass.
    canvas.save();
    canvas.clipRRect(glass);
    const covers = [
      Color(0xFFC0504D),
      Color(0xFF4F81BD),
      Color(0xFF9BBB59),
      Color(0xFFE69138),
      Color(0xFF8064A2),
      Color(0xFF4BACC6),
      Color(0xFFD99694),
    ];
    double bx = gr.left + 7;
    int i = 0;
    while (bx < gr.right - 12) {
      final bw = 6.0 + (i % 3);
      final bh = 16.0 + (i % 4) * 3;
      final cover = covers[i % covers.length];
      canvas.drawRect(
        Rect.fromLTWH(bx, gr.bottom - bh, bw, bh),
        Paint()..color = cover,
      );
      canvas.drawRect(
        Rect.fromLTWH(bx, gr.bottom - bh, bw, 2),
        Paint()..color = Colors.white.withAlpha(100),
      );
      canvas.drawRect(
        Rect.fromLTWH(bx + 1, gr.bottom - bh + 4, bw - 2, 1.4),
        Paint()..color = const Color(0x55FFFFFF),
      );
      bx += bw + 1.5;
      i++;
    }
    canvas.drawRect(
      Rect.fromLTWH(gr.left, gr.bottom - 4, gr.width, 4),
      Paint()..color = const Color(0x66FFFFFF),
    );
    canvas.restore();
    canvas.drawRRect(
      glass.inflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = walnutDk,
    );
    _sill(canvas, w, h, walnutHi);
    for (final f in const [0.18, 0.82]) {
      canvas.drawRect(
        Rect.fromLTWH(w * f - 2, h + 6, 4, 7),
        Paint()..color = brass,
      );
    }
  }

  /// Leafy autumn street with a lamp post outside the shop.
  void _viewBookshopStreet(Canvas canvas, Rect r) {
    _sky(canvas, r, const [
      Color(0xFFBFD9C9),
      Color(0xFFDCEBDD),
      Color(0xFFF3F0DE),
    ]);
    _cloud(canvas, Offset(r.left + r.width * 0.3, r.top + r.height * 0.2), 0.7);
    canvas.drawRect(
      Rect.fromLTWH(r.left, r.bottom - 22, r.width, 22),
      Paint()..color = const Color(0xFF8E8676),
    );
    canvas.drawRect(
      Rect.fromLTWH(r.left, r.bottom - 10, r.width, 10),
      Paint()..color = const Color(0xFFB5AC98),
    );
    canvas.drawRect(
      Rect.fromLTWH(
        r.left + r.width * 0.4,
        r.top + r.height * 0.42,
        r.width * 0.34,
        r.height * 0.42,
      ),
      Paint()..color = const Color(0xFFD8C6A8),
    );
    canvas.drawRect(
      Rect.fromLTWH(
        r.left + r.width * 0.44,
        r.top + r.height * 0.5,
        r.width * 0.09,
        r.height * 0.14,
      ),
      Paint()..color = const Color(0xFF7EA6C4),
    );
    final tx = r.left + r.width * 0.22;
    canvas.drawRect(
      Rect.fromLTWH(tx, r.bottom - 42, 6, 26),
      Paint()..color = const Color(0xFF6B4E35),
    );
    canvas.drawCircle(
      Offset(tx + 3, r.bottom - 50),
      20,
      Paint()..color = const Color(0xFFD98B3A),
    );
    canvas.drawCircle(
      Offset(tx - 10, r.bottom - 44),
      12,
      Paint()..color = const Color(0xFFE7A650),
    );
    canvas.drawCircle(
      Offset(tx + 16, r.bottom - 44),
      12,
      Paint()..color = const Color(0xFFC7742E),
    );
    final lx = r.left + r.width * 0.76;
    canvas.drawRect(
      Rect.fromLTWH(lx, r.top + r.height * 0.24, 3.5, r.height * 0.66),
      Paint()..color = const Color(0xFF3C4248),
    );
    canvas.drawCircle(
      Offset(lx + 1.7, r.top + r.height * 0.24),
      7,
      Paint()..color = const Color(0xFFFFF0B5),
    );
    canvas.drawCircle(
      Offset(lx + 1.7, r.top + r.height * 0.24),
      7,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xFF3C4248),
    );
  }

  // ---- Supermarket: green storefront glass with promo stickers ----

  void _paintSupermarket(Canvas canvas, double w, double h) {
    const frame = Color(0xFF3B8C3F);
    const frameDk = Color(0xFF1E5724);
    _windowShadow(canvas, w, h, radius: 6);
    _frameRect(canvas, w, h, frame, frameDk, radius: 6, thickness: 8);
    final gr = Rect.fromLTWH(14, 14, w - 28, h - 28);
    final glass = RRect.fromRectAndRadius(gr, const Radius.circular(3));
    _glaze(canvas, glass, _viewMarket);

    // Sliding-door seam in the centre.
    canvas.drawRect(
      Rect.fromLTWH(w / 2 - 2, gr.top, 4, gr.height),
      Paint()..color = const Color(0xFFDDE4E0),
    );
    canvas.drawRect(
      Rect.fromLTWH(w / 2 + 1, gr.top, 1.5, gr.height),
      Paint()..color = const Color(0x55000000),
    );

    canvas.save();
    canvas.clipRRect(glass);
    final band = Rect.fromLTWH(gr.left, gr.top, gr.width, gr.height * 0.22);
    canvas.drawRect(band, Paint()..color = const Color(0xFFFFD83D));
    canvas.drawRect(
      Rect.fromLTWH(gr.left, band.bottom - 3, gr.width, 3),
      Paint()..color = const Color(0xFFD64541),
    );
    canvas.drawRect(
      Rect.fromLTWH(gr.left, band.top, gr.width, 2),
      Paint()..color = const Color(0xFFD64541),
    );
    // Red starburst sale tag at the left of the band.
    final c = Offset(gr.left + 20, band.center.dy);
    final burst = Path();
    for (int i = 0; i < 16; i++) {
      final rad = i.isEven ? 10.0 : 6.8;
      final a = i * math.pi / 8;
      final p = c + Offset(math.cos(a) * rad, math.sin(a) * rad);
      if (i == 0) {
        burst.moveTo(p.dx, p.dy);
      } else {
        burst.lineTo(p.dx, p.dy);
      }
    }
    burst.close();
    canvas.drawPath(burst, Paint()..color = const Color(0xFFD64541));
    canvas.drawCircle(c, 5, Paint()..color = const Color(0xFFFFF3C4));
    canvas.drawLine(
      c + const Offset(-2.4, 2.4),
      c + const Offset(2.4, -2.4),
      Paint()
        ..color = const Color(0xFFD64541)
        ..strokeWidth = 1.4,
    );
    // Price stickers on the lower corners.
    for (final p in [
      Offset(gr.left + 14, gr.bottom - 14),
      Offset(gr.right - 14, gr.bottom - 16),
    ]) {
      canvas.drawCircle(p, 7, Paint()..color = const Color(0xFFFFE07A));
      canvas.drawCircle(
        p,
        7,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0xFFC79A2B),
      );
      canvas.drawCircle(p, 1.8, Paint()..color = const Color(0xFFD64541));
    }
    canvas.restore();
    canvas.drawRRect(
      glass.inflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = frameDk,
    );
    _sill(canvas, w, h, const Color(0xFFDCE6DC));
  }

  /// Supermarket car park: store front, parking lines, a car and a tree.
  void _viewMarket(Canvas canvas, Rect r) {
    _sky(canvas, r, const [
      Color(0xFF9AD3F5),
      Color(0xFFD6EDFB),
      Color(0xFFF2FAFF),
    ]);
    _cloud(
      canvas,
      Offset(r.left + r.width * 0.28, r.top + r.height * 0.22),
      0.8,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        r.left + r.width * 0.08,
        r.top + r.height * 0.38,
        r.width * 0.5,
        r.height * 0.32,
      ),
      Paint()..color = const Color(0xFFE8E2D4),
    );
    canvas.drawRect(
      Rect.fromLTWH(
        r.left + r.width * 0.08,
        r.top + r.height * 0.38,
        r.width * 0.5,
        8,
      ),
      Paint()..color = const Color(0xFF3B8C3F),
    );
    canvas.drawRect(
      Rect.fromLTWH(r.left, r.bottom - r.height * 0.3, r.width, r.height * 0.3),
      Paint()..color = const Color(0xFF8E949B),
    );
    final lineP = Paint()
      ..color = Colors.white.withAlpha(170)
      ..strokeWidth = 2;
    for (double px = r.left + 14; px < r.right; px += 34) {
      canvas.drawLine(
        Offset(px, r.bottom - r.height * 0.24),
        Offset(px - 6, r.bottom - 4),
        lineP,
      );
    }
    final carBody = Rect.fromLTWH(
      r.left + r.width * 0.54,
      r.bottom - r.height * 0.24,
      r.width * 0.28,
      r.height * 0.14,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(carBody, const Radius.circular(5)),
      Paint()..color = const Color(0xFF5B9BD5),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          carBody.left + 10,
          carBody.top - 7,
          carBody.width - 22,
          10,
        ),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFBBD9F2),
    );
    canvas.drawCircle(
      Offset(carBody.left + 12, carBody.bottom),
      4.5,
      Paint()..color = const Color(0xFF2B2B30),
    );
    canvas.drawCircle(
      Offset(carBody.right - 12, carBody.bottom),
      4.5,
      Paint()..color = const Color(0xFF2B2B30),
    );
    canvas.drawRect(
      Rect.fromLTWH(r.left + r.width * 0.84, r.bottom - 34, 4, 22),
      Paint()..color = const Color(0xFF7A5A3A),
    );
    canvas.drawCircle(
      Offset(r.left + r.width * 0.84 + 2, r.bottom - 40),
      14,
      Paint()..color = const Color(0xFF63A857),
    );
  }

  // ---- Pizza Hut: red frame, checkered valance and neon slice ----

  void _paintPizzahut(Canvas canvas, double w, double h) {
    const red = Color(0xFFB02A20);
    const redDk = Color(0xFF6A150F);
    const redHi = Color(0xFFE05548);
    _windowShadow(canvas, w, h, radius: 8);
    _frameRect(canvas, w, h, red, redDk, radius: 8, thickness: 8);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4, 4, w - 8, h - 8),
        const Radius.circular(6),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = redHi,
    );
    final gr = Rect.fromLTWH(14, 14, w - 28, h - 28);
    final glass = RRect.fromRectAndRadius(gr, const Radius.circular(5));
    _glaze(canvas, glass, _viewBistroDusk);

    canvas.save();
    canvas.clipRRect(glass);
    canvas.drawRect(gr, Paint()..color = const Color(0x22FFB347));
    // Red-and-white checkered valance across the top.
    const tile = 9.0;
    final valanceBottom = gr.top + 18;
    int row = 0;
    for (double y = gr.top; y < valanceBottom - 0.1; y += tile, row++) {
      int col = 0;
      for (double x = gr.left; x < gr.right; x += tile, col++) {
        final white = (row + col).isEven;
        canvas.drawRect(
          Rect.fromLTWH(x, y, tile, tile),
          Paint()
            ..color = white ? const Color(0xFFFDF6EC) : const Color(0xFFC8202A),
        );
      }
    }
    for (double x = gr.left + tile / 2; x < gr.right; x += tile) {
      canvas.drawCircle(
        Offset(x, valanceBottom),
        tile / 2,
        Paint()..color = const Color(0xFFB02A20),
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(gr.left, valanceBottom - 2, gr.width, 2),
      Paint()..color = const Color(0xFF6A150F),
    );
    _stringLights(
      canvas,
      Rect.fromLTWH(gr.left, gr.top + 24, gr.width, gr.height - 24),
      sag: 12,
    );
    // Glowing neon pizza slice in the right pane.
    final sliceC = Offset(gr.left + gr.width * 0.76, gr.top + gr.height * 0.58);
    final slice = Path()
      ..moveTo(sliceC.dx, sliceC.dy - 14)
      ..lineTo(sliceC.dx + 12, sliceC.dy + 9)
      ..lineTo(sliceC.dx - 12, sliceC.dy + 9)
      ..close();
    canvas.drawPath(
      slice,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = const Color(0x55FFB347),
    );
    canvas.drawPath(
      slice,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = const Color(0xFFFFD24A),
    );
    canvas.drawCircle(
      sliceC + const Offset(-3, 2),
      1.8,
      Paint()..color = const Color(0xFFFF7A45),
    );
    canvas.drawCircle(
      sliceC + const Offset(4, 3),
      1.8,
      Paint()..color = const Color(0xFFFF7A45),
    );
    canvas.restore();

    final bar = Paint()..color = red;
    canvas.drawRect(Rect.fromLTWH(w / 2 - 3, gr.top, 6, gr.height), bar);
    canvas.drawRect(
      Rect.fromLTWH(w / 2 - 3, gr.top, 1.4, gr.height),
      Paint()..color = redHi,
    );
    canvas.drawRRect(
      glass.inflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = redDk,
    );
    _sill(canvas, w, h, redHi);
  }

  /// Evening street: old buildings, lit windows and a street lamp.
  void _viewBistroDusk(Canvas canvas, Rect r) {
    _sky(canvas, r, const [
      Color(0xFF4A3B6B),
      Color(0xFFB55F62),
      Color(0xFFFFC07A),
    ]);
    canvas.drawRect(
      Rect.fromLTWH(
        r.left,
        r.bottom - r.height * 0.36,
        r.width * 0.22,
        r.height * 0.36,
      ),
      Paint()..color = const Color(0xFF3A2E4E),
    );
    canvas.drawRect(
      Rect.fromLTWH(
        r.left + r.width * 0.8,
        r.bottom - r.height * 0.42,
        r.width * 0.2,
        r.height * 0.42,
      ),
      Paint()..color = const Color(0xFF3A2E4E),
    );
    final lit = Paint()..color = const Color(0xFFFFD98A);
    for (double wy = r.bottom - r.height * 0.3; wy < r.bottom - 16; wy += 12) {
      canvas.drawRect(Rect.fromLTWH(r.left + 8, wy, 7, 7), lit);
      canvas.drawRect(Rect.fromLTWH(r.right - 18, wy, 7, 7), lit);
    }
    final lx = r.left + r.width * 0.62;
    canvas.drawLine(
      Offset(lx, r.bottom),
      Offset(lx, r.top + r.height * 0.22),
      Paint()
        ..color = const Color(0xFF2B2233)
        ..strokeWidth = 2.5,
    );
    canvas.drawCircle(
      Offset(lx, r.top + r.height * 0.2),
      10,
      Paint()..color = const Color(0x55FFD98A),
    );
    canvas.drawCircle(
      Offset(lx, r.top + r.height * 0.2),
      4.5,
      Paint()..color = const Color(0xFFFFE7A8),
    );
    canvas.drawRect(
      Rect.fromLTWH(r.left, r.bottom - 8, r.width, 8),
      Paint()..color = const Color(0xFF3E3348),
    );
  }

  // ---- Hospital: clinical frame, frosted glass and red cross sign ----

  void _paintHospital(Canvas canvas, double w, double h) {
    const frame = Color(0xFFF7FAFC);
    const frameDk = Color(0xFFA7B6C2);
    const frameHi = Color(0xFFFFFFFF);
    _windowShadow(canvas, w, h, radius: 8);
    _frameRect(canvas, w, h, frame, frameDk, radius: 10, thickness: 8);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4, 4, w - 8, h - 8),
        const Radius.circular(8),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = frameHi,
    );
    final gr = Rect.fromLTWH(14, 14, w - 28, h - 28);
    final glass = RRect.fromRectAndRadius(gr, const Radius.circular(6));
    _glaze(canvas, glass, _viewFrosted, reflections: false);

    canvas.save();
    canvas.clipRRect(glass);
    _blinds(canvas, gr, 0.32, const Color(0xFFD8E4EC));
    _drawReflections(canvas, gr);
    // Red cross sign in the top-left corner of the glass.
    final sign = RRect.fromRectAndRadius(
      Rect.fromLTWH(gr.left + 8, gr.top + 8, 20, 20),
      const Radius.circular(4),
    );
    canvas.drawRRect(
      sign.shift(const Offset(1, 1.5)),
      Paint()..color = const Color(0x22000000),
    );
    canvas.drawRRect(sign, Paint()..color = Colors.white);
    canvas.drawRRect(
      sign,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFFD64541),
    );
    final cc = sign.outerRect.center;
    final cross = Paint()..color = const Color(0xFFD64541);
    canvas.drawRect(Rect.fromLTWH(cc.dx - 2.2, cc.dy - 6, 4.4, 12), cross);
    canvas.drawRect(Rect.fromLTWH(cc.dx - 6, cc.dy - 2.2, 12, 4.4), cross);
    canvas.restore();

    // Sliding glass seam and chrome handle.
    canvas.drawRect(
      Rect.fromLTWH(w / 2 - 1.6, gr.top, 3.2, gr.height),
      Paint()..color = const Color(0xFFC3D0DA),
    );
    canvas.drawRect(
      Rect.fromLTWH(w / 2 + 1, gr.top, 1.2, gr.height),
      Paint()..color = const Color(0x55000000),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w / 2 + 5, gr.top + gr.height * 0.45, 3.4, 16),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF8C9CA8),
    );
    canvas.drawRRect(
      glass.inflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = frameDk,
    );
    _sill(canvas, w, h, const Color(0xFFDDE7EE));
  }

  /// Soft blurry shapes seen through frosted clinical glass.
  void _viewFrosted(Canvas canvas, Rect r) {
    _sky(canvas, r, const [
      Color(0xFFE6F2F8),
      Color(0xFFCFE4EE),
      Color(0xFFB9D6E4),
    ]);
    final soft = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    soft.color = const Color(0xFF8FBF8A);
    canvas.drawCircle(Offset(r.left + r.width * 0.22, r.bottom - 8), 28, soft);
    canvas.drawCircle(Offset(r.left + r.width * 0.74, r.bottom - 4), 34, soft);
    soft.color = const Color(0xFF9AAFC4);
    canvas.drawRect(
      Rect.fromLTWH(
        r.left + r.width * 0.38,
        r.top + r.height * 0.4,
        r.width * 0.24,
        r.height * 0.6,
      ),
      soft,
    );
    canvas.drawRect(r, Paint()..color = Colors.white.withAlpha(110));
    final bandPaint = Paint()..color = Colors.white.withAlpha(150);
    for (double bx = r.left + 8; bx < r.right - 8; bx += 34) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(bx, r.top + r.height * 0.24, 22, r.height * 0.1),
          const Radius.circular(4),
        ),
        bandPaint,
      );
    }
  }

  // ---- Restaurant: warm bistro window with cafe curtain and lights ----

  void _paintRestaurant(Canvas canvas, double w, double h) {
    const wood = Color(0xFF6B3E26);
    const woodDk = Color(0xFF3A1E10);
    const woodHi = Color(0xFF9F6538);
    _windowShadow(canvas, w, h, radius: 9);
    _frameRect(canvas, w, h, wood, woodDk, radius: 9, thickness: 8);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4, 4, w - 8, h - 8),
        const Radius.circular(7),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = woodHi,
    );
    final gr = Rect.fromLTWH(14, 14, w - 28, h - 28);
    final glass = RRect.fromRectAndRadius(gr, const Radius.circular(4));
    _glaze(canvas, glass, _viewBistroDusk);

    canvas.save();
    canvas.clipRRect(glass);
    // Raised venetian blind stack at the top.
    final stackBottom = gr.top + 12;
    for (double y = gr.top + 1; y < stackBottom; y += 4) {
      canvas.drawRect(
        Rect.fromLTWH(gr.left, y, gr.width, 2.6),
        Paint()..color = const Color(0xFFE8D6B8),
      );
      canvas.drawRect(
        Rect.fromLTWH(gr.left, y + 2.6, gr.width, 1),
        Paint()..color = const Color(0x33000000),
      );
    }
    _stringLights(
      canvas,
      Rect.fromLTWH(gr.left, gr.top + 24, gr.width, gr.height - 24),
      sag: 12,
    );
    // Cafe half-curtain across the bottom third.
    final curtainTop = gr.top + gr.height * 0.68;
    canvas.drawRect(
      Rect.fromLTWH(gr.left, curtainTop, gr.width, gr.bottom - curtainTop),
      Paint()..color = const Color(0xE6F6E8D2),
    );
    final stripe = Paint()
      ..color = const Color(0x33B03A2E)
      ..strokeWidth = 1.6;
    for (double x = gr.left + 5; x < gr.right; x += 9) {
      canvas.drawLine(Offset(x, curtainTop + 2), Offset(x, gr.bottom), stripe);
    }
    for (double x = gr.left + 6; x < gr.right; x += 12) {
      canvas.drawCircle(
        Offset(x, curtainTop),
        6,
        Paint()..color = const Color(0xE6F6E8D2),
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(gr.left, curtainTop - 1.5, gr.width, 3),
      Paint()..color = woodHi,
    );
    canvas.restore();

    canvas.drawRect(
      Rect.fromLTWH(w / 2 - 3, gr.top, 6, gr.height),
      Paint()..color = wood,
    );
    canvas.drawRect(
      Rect.fromLTWH(w / 2 - 3, gr.top, 1.3, gr.height),
      Paint()..color = woodHi,
    );
    canvas.drawRRect(
      glass.inflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = woodDk,
    );
    _sill(canvas, w, h, woodHi);
  }

  // ---- Laundry shop: steel porthole with soap bubbles ----

  void _paintLaundry(Canvas canvas, double w, double h) {
    final outerR = math.min(w, h) * 0.48;
    final innerR = outerR - 7;
    final center = Offset(w / 2, h / 2);
    canvas.drawCircle(
      center + const Offset(4, 6),
      outerR,
      Paint()..color = const Color(0x22000000),
    );
    canvas.drawCircle(center, outerR, Paint()..color = const Color(0xFF7C8996));
    canvas.drawCircle(
      center,
      outerR - 2.5,
      Paint()..color = const Color(0xFFDCE4EC),
    );
    canvas.drawCircle(
      center,
      outerR - 5,
      Paint()..color = const Color(0xFFB4C0CC),
    );
    const rivets = 10;
    for (int i = 0; i < rivets; i++) {
      final a = i * 2 * math.pi / rivets;
      final p =
          center +
          Offset(math.cos(a) * (outerR - 3.8), math.sin(a) * (outerR - 3.8));
      canvas.drawCircle(p, 2.1, Paint()..color = const Color(0xFF6E7A88));
      canvas.drawCircle(
        p + const Offset(-0.5, -0.5),
        0.9,
        Paint()..color = const Color(0xFFE8EEF4),
      );
    }
    final glass = RRect.fromRectAndRadius(
      Rect.fromCircle(center: center, radius: innerR),
      Radius.circular(innerR),
    );
    _glaze(canvas, glass, _viewLaundryBubbles);
    canvas.drawCircle(
      center,
      innerR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFF69757F),
    );
    canvas.drawCircle(
      center,
      innerR - 2.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withAlpha(110),
    );
  }

  /// Soapy water and floating bubbles behind the round glass.
  void _viewLaundryBubbles(Canvas canvas, Rect r) {
    _sky(canvas, r, const [
      Color(0xFFD8F4FC),
      Color(0xFFA9E1F2),
      Color(0xFF79C6E0),
    ]);
    final wave = Paint()
      ..color = Colors.white.withAlpha(80)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    for (double y = r.top + r.height * 0.4; y < r.bottom; y += 16) {
      final path = Path()..moveTo(r.left, y);
      for (double x = r.left; x < r.right; x += 20) {
        path.quadraticBezierTo(x + 5, y - 5, x + 10, y);
        path.quadraticBezierTo(x + 15, y + 5, x + 20, y);
      }
      canvas.drawPath(path, wave);
    }
    final bubble = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = Colors.white.withAlpha(220);
    final fill = Paint()..color = Colors.white.withAlpha(45);
    for (final s in const <List<double>>[
      [0.28, 0.34, 9.0],
      [0.66, 0.28, 6.0],
      [0.52, 0.56, 12.0],
      [0.78, 0.66, 7.5],
      [0.34, 0.72, 5.5],
      [0.62, 0.78, 4.0],
    ]) {
      final c = Offset(r.left + r.width * s[0], r.top + r.height * s[1]);
      final rad = s[2];
      canvas.drawCircle(c, rad, fill);
      canvas.drawCircle(c, rad, bubble);
      canvas.drawCircle(
        c + Offset(-rad * 0.3, -rad * 0.3),
        rad * 0.22,
        Paint()..color = Colors.white.withAlpha(210),
      );
    }
  }

  // ---- Police station: navy frame with heavy iron bars and beacon glow ----

  void _paintPolice(Canvas canvas, double w, double h) {
    const navy = Color(0xFF1D3557);
    const navyDk = Color(0xFF0C1A2C);
    const navyHi = Color(0xFF4D74A8);
    _windowShadow(canvas, w, h, radius: 5);
    _frameRect(canvas, w, h, navy, navyDk, radius: 5, thickness: 9);
    final gr = Rect.fromLTWH(15, 15, w - 30, h - 30);
    final glass = RRect.fromRectAndRadius(gr, const Radius.circular(3));
    _glaze(canvas, glass, _viewPoliceNight);

    canvas.save();
    canvas.clipRRect(glass);
    final iron = Paint()..color = const Color(0xFF252A32);
    final ironHi = Paint()..color = const Color(0xFF6A7480);
    for (final f in const [0.2, 0.4, 0.6, 0.8]) {
      final x = gr.left + gr.width * f - 3;
      canvas.drawRect(
        Rect.fromLTWH(x + 1.4, gr.top, 6, gr.height),
        Paint()..color = const Color(0x33000000),
      );
      canvas.drawRect(Rect.fromLTWH(x, gr.top, 6, gr.height), iron);
      canvas.drawRect(Rect.fromLTWH(x + 1, gr.top, 1.5, gr.height), ironHi);
    }
    for (final f in const [0.34, 0.68]) {
      final y = gr.top + gr.height * f - 2.5;
      canvas.drawRect(Rect.fromLTWH(gr.left, y, gr.width, 5), iron);
      canvas.drawRect(Rect.fromLTWH(gr.left, y, gr.width, 1.2), ironHi);
    }
    canvas.restore();

    // Gold shield badge on the bottom casing.
    final sc = Offset(w / 2, h - 17);
    final shield = Path()
      ..moveTo(sc.dx - 9, sc.dy - 7)
      ..lineTo(sc.dx + 9, sc.dy - 7)
      ..lineTo(sc.dx + 9, sc.dy)
      ..quadraticBezierTo(sc.dx + 9, sc.dy + 7, sc.dx, sc.dy + 10)
      ..quadraticBezierTo(sc.dx - 9, sc.dy + 7, sc.dx - 9, sc.dy)
      ..close();
    canvas.drawPath(shield, Paint()..color = const Color(0xFFD9B75C));
    canvas.drawPath(
      shield,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xFF7A5E1E),
    );
    canvas.drawCircle(sc + const Offset(0, 0.5), 2.6, Paint()..color = navy);
    canvas.drawRRect(
      glass.inflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = navyDk,
    );
    _sill(canvas, w, h, navyHi);
  }

  /// Night street with red and blue police lights flashing at the edges.
  void _viewPoliceNight(Canvas canvas, Rect r) {
    _viewCity(canvas, r, night: true);
    final blueGlow = Paint()
      ..color = const Color(0x553D7BFF)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawCircle(
      Offset(r.left + r.width * 0.2, r.top + r.height * 0.16),
      16,
      blueGlow,
    );
    final redGlow = Paint()
      ..color = const Color(0x44FF4444)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawCircle(
      Offset(r.left + r.width * 0.8, r.top + r.height * 0.16),
      14,
      redGlow,
    );
  }

  // ---- Computer shop: neon-edged frame with HUD overlay and LED strip ----

  void _paintComputer(Canvas canvas, double w, double h) {
    const dark = Color(0xFF1B1E2A);
    const cyan = Color(0xFF00E5FF);
    const magenta = Color(0xFFFF2ED2);
    _windowShadow(canvas, w, h, radius: 12);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, w, h),
        const Radius.circular(12),
      ),
      Paint()..color = dark,
    );
    final neonRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(8, 8, w - 16, h - 16),
      const Radius.circular(8),
    );
    canvas.drawRRect(
      neonRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = cyan.withAlpha(70)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawRRect(
      neonRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = cyan,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.18, 3, w * 0.24, 3.4),
        const Radius.circular(2),
      ),
      Paint()..color = magenta,
    );

    final gr = Rect.fromLTWH(14, 14, w - 28, h - 28);
    final glass = RRect.fromRectAndRadius(gr, const Radius.circular(6));
    _glaze(canvas, glass, _viewNeonNight);

    canvas.save();
    canvas.clipRRect(glass);
    final scan = Paint()
      ..color = cyan.withAlpha(26)
      ..strokeWidth = 1;
    for (double y = gr.top + 4; y < gr.bottom; y += 6) {
      canvas.drawLine(Offset(gr.left, y), Offset(gr.right, y), scan);
    }
    final hud = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = cyan.withAlpha(200)
      ..strokeCap = StrokeCap.square;
    const b = 10.0;
    for (int corner = 0; corner < 4; corner++) {
      final right = corner == 1 || corner == 3;
      final bottom = corner == 2 || corner == 3;
      final x = right ? gr.right - 6 : gr.left + 6;
      final y = bottom ? gr.bottom - 6 : gr.top + 6;
      canvas.drawLine(Offset(x, y), Offset(x + (right ? -b : b), y), hud);
      canvas.drawLine(Offset(x, y), Offset(x, y + (bottom ? -b : b)), hud);
    }
    final bars = Paint()..color = magenta.withAlpha(210);
    for (int i = 0; i < 4; i++) {
      final bh = 4.0 + i * 2.2;
      canvas.drawRect(
        Rect.fromLTWH(gr.right - 26 + i * 4.5, gr.bottom - 14 - bh, 2.6, bh),
        bars,
      );
    }
    canvas.restore();

    _sill(canvas, w, h, const Color(0xFF2C3040));
    // LED status lights on the bottom rail.
    const leds = [Color(0xFF3DFF8B), cyan, magenta, Color(0xFFFFD54F)];
    for (int i = 0; i < leds.length; i++) {
      final p = Offset(w - 22 - i * 7.5, h - 4.5);
      canvas.drawCircle(p, 3.4, Paint()..color = leds[i].withAlpha(70));
      canvas.drawCircle(p, 1.9, Paint()..color = leds[i]);
    }
    canvas.drawRect(
      Rect.fromLTWH(-6, h + 4, w + 12, 1.8),
      Paint()..color = cyan.withAlpha(150),
    );
  }

  /// Dark city skyline with bright neon signs glowing through the glass.
  void _viewNeonNight(Canvas canvas, Rect r) {
    _viewCity(canvas, r, night: true);
    const signs = <List<dynamic>>[
      [0.14, 0.3, 0.12, 0.07, Color(0xFF00E5FF)],
      [0.52, 0.24, 0.14, 0.06, Color(0xFFFF2ED2)],
      [0.74, 0.4, 0.1, 0.08, Color(0xFFFFD54F)],
    ];
    for (final s in signs) {
      final rect = Rect.fromLTWH(
        r.left + r.width * (s[0] as double),
        r.top + r.height * (s[1] as double),
        r.width * (s[2] as double),
        r.height * (s[3] as double),
      );
      final color = s[4] as Color;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(2)),
        Paint()
          ..color = color.withAlpha(60)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(2)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = color,
      );
    }
  }

  // ---- Hotel: grand arched window with gold trim and velvet drapes ----

  void _paintHotel(Canvas canvas, double w, double h) {
    const gold = Color(0xFFC9A44C);
    const goldDk = Color(0xFF7C5C1C);
    const goldHi = Color(0xFFEAD087);
    const velvet = Color(0xFF6D4A9C);
    _windowShadow(canvas, w, h, radius: 22);
    final outer = RRect.fromRectAndCorners(
      Rect.fromLTWH(0, 0, w, h),
      topLeft: Radius.circular(w * 0.34),
      topRight: Radius.circular(w * 0.34),
      bottomLeft: const Radius.circular(6),
      bottomRight: const Radius.circular(6),
    );
    canvas.drawRRect(outer, Paint()..color = goldDk);
    final middle = outer.deflate(4);
    canvas.drawRRect(middle, Paint()..color = gold);
    final glass = middle.deflate(8);
    _glaze(canvas, glass, _viewHotelDusk);

    canvas.save();
    canvas.clipRRect(glass);
    final gr = glass.outerRect;
    final bar = Paint()..color = gold;
    final barHi = Paint()..color = goldHi;
    canvas.drawRect(
      Rect.fromLTWH(gr.center.dx - 2.5, gr.top, 5, gr.height),
      bar,
    );
    canvas.drawRect(
      Rect.fromLTWH(gr.center.dx - 2.5, gr.top, 1.2, gr.height),
      barHi,
    );
    final hy = gr.top + gr.height * 0.52;
    canvas.drawRect(Rect.fromLTWH(gr.left, hy - 2.5, gr.width, 5), bar);
    canvas.drawRect(Rect.fromLTWH(gr.left, hy - 2.5, gr.width, 1.2), barHi);

    // Velvet swag valance draped across the top of the glass.
    final swag = Path()
      ..moveTo(gr.left, gr.top + gr.height * 0.2)
      ..quadraticBezierTo(
        gr.left + gr.width * 0.14,
        gr.top + gr.height * 0.3,
        gr.left + gr.width * 0.26,
        gr.top + gr.height * 0.14,
      )
      ..quadraticBezierTo(
        gr.center.dx,
        gr.top + gr.height * 0.34,
        gr.right - gr.width * 0.26,
        gr.top + gr.height * 0.14,
      )
      ..quadraticBezierTo(
        gr.right - gr.width * 0.14,
        gr.top + gr.height * 0.3,
        gr.right,
        gr.top + gr.height * 0.2,
      )
      ..lineTo(gr.right, gr.top)
      ..lineTo(gr.left, gr.top)
      ..close();
    canvas.drawPath(swag, Paint()..color = velvet);
    canvas.drawPath(
      swag,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = goldHi,
    );
    for (final f in const [0.08, 0.26, 0.5, 0.74, 0.92]) {
      final x = gr.left + gr.width * f;
      final y = gr.top + gr.height * 0.18;
      canvas.drawLine(
        Offset(x, y),
        Offset(x, y + 7),
        Paint()
          ..color = goldHi
          ..strokeWidth = 1.4,
      );
      canvas.drawCircle(Offset(x, y + 8.5), 2.2, Paint()..color = gold);
    }
    canvas.restore();
    canvas.drawRRect(
      glass.inflate(0.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = goldDk,
    );
    _drawHotelDrapes(canvas, w, h, velvet, goldHi, goldDk);
    _sill(canvas, w, h, goldHi);
  }

  /// Sunset courtyard with a palm tree and a sparkling pool.
  void _viewHotelDusk(Canvas canvas, Rect r) {
    _sky(canvas, r, const [
      Color(0xFF5C4B8E),
      Color(0xFFC77A7A),
      Color(0xFFFFC98A),
    ]);
    canvas.drawCircle(
      Offset(r.left + r.width * 0.72, r.top + r.height * 0.56),
      15,
      Paint()..color = const Color(0xFFFFE6A0),
    );
    canvas.drawRect(
      Rect.fromLTWH(r.left, r.bottom - 26, r.width, 26),
      Paint()..color = const Color(0xFF6E4F86),
    );
    canvas.drawRect(
      Rect.fromLTWH(r.left, r.bottom - 14, r.width, 14),
      Paint()..color = const Color(0xFF57C4D8),
    );
    final glint = Paint()..color = Colors.white.withAlpha(130);
    for (double gx = r.left + 8; gx < r.right; gx += 22) {
      canvas.drawRect(Rect.fromLTWH(gx, r.bottom - 10, 12, 1.6), glint);
    }
    final px = r.left + r.width * 0.2;
    final trunk = Path()
      ..moveTo(px, r.bottom - 12)
      ..quadraticBezierTo(
        px + 8,
        r.bottom - r.height * 0.42,
        px + 3,
        r.top + r.height * 0.28,
      );
    canvas.drawPath(
      trunk,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF3A2B4A),
    );
    final frond = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF2E4A3A);
    final crown = Offset(px + 3, r.top + r.height * 0.28);
    for (final ang in const [-2.7, -2.1, -1.5, -0.9, -0.3, 0.3]) {
      final end = crown + Offset(math.cos(ang) * 24, math.sin(ang) * 16 + 7);
      final path = Path()
        ..moveTo(crown.dx, crown.dy)
        ..quadraticBezierTo(
          (crown.dx + end.dx) / 2,
          crown.dy - 8,
          end.dx,
          end.dy,
        );
      canvas.drawPath(path, frond);
    }
  }

  /// Rich velvet drapes tied back with gold cords at both sides.
  void _drawHotelDrapes(
    Canvas canvas,
    double w,
    double h,
    Color velvet,
    Color goldHi,
    Color goldDk,
  ) {
    const rodY = -12.0;
    final rod = Paint()
      ..color = goldDk
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(-18, rodY), Offset(w + 18, rodY), rod);
    canvas.drawCircle(const Offset(-18, rodY), 5, Paint()..color = goldHi);
    canvas.drawCircle(Offset(w + 18, rodY), 5, Paint()..color = goldHi);

    final fabric = Paint()..color = velvet.withAlpha(235);
    final fold = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0x33000000);
    final left = Path()
      ..moveTo(-14, 4)
      ..lineTo(20, 4)
      ..quadraticBezierTo(16, h * 0.56, 24, h + 2)
      ..lineTo(-20, h + 2)
      ..quadraticBezierTo(-12, h * 0.5, -14, 4)
      ..close();
    canvas.drawPath(left, fabric);
    for (final f in const [0.0, 0.45, 0.9]) {
      final x = -14 + f * 32;
      canvas.drawPath(
        Path()
          ..moveTo(x, 8)
          ..quadraticBezierTo(x + 5, h * 0.52, x + 2, h - 2),
        fold,
      );
    }
    final right = Path()
      ..moveTo(w + 14, 4)
      ..lineTo(w - 20, 4)
      ..quadraticBezierTo(w - 16, h * 0.56, w - 24, h + 2)
      ..lineTo(w + 20, h + 2)
      ..quadraticBezierTo(w + 12, h * 0.5, w + 14, 4)
      ..close();
    canvas.drawPath(right, fabric);
    for (final f in const [0.0, 0.45, 0.9]) {
      final x = w + 14 - f * 32;
      canvas.drawPath(
        Path()
          ..moveTo(x, 8)
          ..quadraticBezierTo(x - 5, h * 0.52, x - 2, h - 2),
        fold,
      );
    }
    for (final x in [8.0, w - 8.0]) {
      final tie = RRect.fromRectAndRadius(
        Rect.fromLTWH(x - 10, h * 0.55, 20, 6),
        const Radius.circular(3),
      );
      canvas.drawRRect(tie, Paint()..color = goldHi);
      canvas.drawRRect(
        tie,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = goldDk,
      );
    }
  }

  /// A terracotta flower box on the home windowsill: leaves and blooms.
  void _drawFlowerBox(Canvas canvas, double w, double h) {
    final box = Rect.fromLTWH(w * 0.18, h + 7, w * 0.64, 12);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        box.shift(const Offset(0, 3)),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0x33000000),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(3)),
      Paint()..color = const Color(0xFFB4673E),
    );
    canvas.drawRect(
      Rect.fromLTWH(box.left + 3, box.top + 1.5, box.width - 6, 2.2),
      Paint()..color = const Color(0xFFD88E62),
    );
    final leaf = Paint()..color = const Color(0xFF5E9E54);
    const bloom = [
      Color(0xFFE9667A),
      Color(0xFFF5C451),
      Color(0xFFE9667A),
      Color(0xFFB98BE0),
      Color(0xFFF5C451),
    ];
    const count = 5;
    for (int i = 0; i < count; i++) {
      final f = (i + 0.5) / count;
      final x = box.left + box.width * f;
      final top = box.top - 6 - (i.isEven ? 3 : 0);
      canvas.drawOval(Rect.fromLTWH(x - 7, top + 2, 7, 9), leaf);
      canvas.drawOval(Rect.fromLTWH(x, top + 2, 7, 9), leaf);
      canvas.drawCircle(Offset(x, top), 3.6, Paint()..color = bloom[i]);
      canvas.drawCircle(
        Offset(x, top),
        1.3,
        Paint()..color = const Color(0xFFFFF3B0),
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

  /// Trees always draw over people, NPCs and vehicles.
  static const int treePriority = 120;

  /// True for tree art (the park trees), which stays above everyone.
  bool get isTree => (prop.art ?? '').contains('tree');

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
      ) {
    if (isTree) priority = treePriority;
  }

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
    final rect = Rect.fromLTWH(0, 0, size.x, size.y);
    // Benches use a level top-down drawing instead of their perspective
    // photo art, so outside and inside benches all line up horizontally.
    if (_isBench) {
      drawTopViewBench(canvas, rect);
      return;
    }
    // Seats, sofas, tables and the other flat furniture use level top-down
    // drawings in every building: the perspective photos read as furniture
    // tipped on its side when seen from above.
    switch (prop.art) {
      case 'home_sofa.png':
        drawTopViewSofa(canvas, rect);
        return;
      case 'home_tv.png':
        drawTopViewTv(canvas, rect);
        return;
      case 'town_sofa.png':
        drawTopViewTownSofa(canvas, rect);
        return;
      case 'church_pew.png':
        drawTopViewPew(canvas, rect);
        return;
      case 'cafe_table.png':
        drawTopViewCafeTable(canvas, rect);
        return;
      case 'restaurant_table.png':
        drawTopViewRestaurantTable(canvas, rect);
        return;
      case 'school_desk.png':
        drawTopViewSchoolDesk(canvas, rect);
        return;
      case 'pizzahut_booth.png':
        drawTopViewBooth(canvas, rect);
        return;
      case 'hotel_lounge.png':
        drawTopViewLounge(canvas, rect);
        return;
      case 'repair_waiting_chairs.png':
        drawTopViewWaitingChairs(
          canvas,
          rect,
          seat: const Color(0xFF45BFD0),
          seatLight: const Color(0xFF7BD8E4),
          seatDark: const Color(0xFF1F7D8F),
        );
        return;
      case 'hospital_waiting.png':
        drawTopViewWaitingChairs(
          canvas,
          rect,
          seat: const Color(0xFF7BD7BE),
          seatLight: const Color(0xFFB5EFDD),
          seatDark: const Color(0xFF2F8F79),
        );
        return;
      case 'bookstore_reading_chair.png':
        drawTopViewReadingChair(canvas, rect);
        return;
    }
    // Sprite art replaces the flat rect + text label. In the top view the
    // asset draws alone: no colored plate, shadow, or rim behind it.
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
      } else {
        final src = sprite.srcSize;
        final fit = (size.x / src.x < size.y / src.y)
            ? size.x / src.x
            : size.y / src.y;
        final drawSize = Vector2(src.x * fit, src.y * fit);
        final offset = (size - drawSize) / 2;
        sprite.render(canvas, position: offset, size: drawSize);
      }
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
  final InteriorTheme theme;
  ui.Picture? _picture;

  _FloorBackdrop({required this.layout, required this.theme})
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
    // Rugs, markings and stains go down first.
    for (final mark in layout.floorMarks) {
      if (mark.kind == FloorMarkKind.lamp) continue;
      _paintFloorMark(c, mark);
    }
    // Then the venue's lighting mood: window shafts, skylight patches,
    // neon spill and a soft edge vignette from the theme palette.
    _paintTopFloorLighting(c, layout, theme);
    // Lamp pools and their hanging shades sit above the floor lighting.
    var lampCount = 0;
    for (final mark in layout.floorMarks) {
      if (mark.kind != FloorMarkKind.lamp) continue;
      _paintTopLampMark(c, mark, layout, theme);
      lampCount++;
    }
    if (lampCount == 0 && !_topOpenAir(layout.id)) {
      _paintTopFallbackLamps(c, layout, theme);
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
        // Lamp marks are painted in a themed pass of their own.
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

  /// World knowledge: returns false when the next step would walk into a
  /// furniture solid or the player, so the NPC waits instead.
  bool Function(Vector2 point)? canWalkTo;

  bool get _walks => _points.length > 1;
  double get _total => _cum.isEmpty ? 0 : _cum.last;

  double _s = 0;
  double _dir = 1;
  double _pause = 0;
  double _phase = 0;
  double _stride = 0;
  double _idle = 0;
  double _facing;
  double _dirX;
  double _dirY = 0;
  late final TextPainter _namePainter;

  /// About half of the people carry a flashlight (picked from their name).
  late final bool hasFlashlight =
      (npc.name.codeUnits.fold<int>(0, (a, b) => (a * 31 + b) & 0x7fffffff) %
          100) <
      48;
  bool _night = false;
  double _flashlight = 0;

  /// Current flashlight amount (0 off .. 1 on).
  double get flashlight => _flashlight;

  /// Sets whether it is night for this person.
  void setNight(bool night) => _night = night;

  InteriorNpcBlock({required this.npc})
    : _facing = npc.facing,
      _dirX = npc.facing >= 0 ? 1.0 : -1.0,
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

  /// Pose of the walk cycle, used by the first-person view to draw this
  /// person as a billboard with the same animation as the top-down sprite.
  double get walkPhase => _phase;
  double get walkStride => _stride;
  double get lookFacing => _facing;
  double get lookDirX => _dirX;
  double get lookDirY => _dirY;
  double get idlePhase => _idle;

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
        var nextDir = _dir;
        var nextPause = _pause;
        var hitEnd = false;
        if (next >= _total) {
          next = _total;
          nextDir = -1;
          nextPause = _pauses.last;
          hitEnd = true;
        } else if (next <= 0) {
          next = 0;
          nextDir = 1;
          nextPause = _pauses.first;
          hitEnd = true;
        }
        final seg = _segmentAt(next);
        // Pause briefly when arriving at an intermediate route stop.
        if (!hitEnd && seg != prevSeg) {
          final idx = nextDir > 0 ? seg : seg + 1;
          if (idx > 0 && idx < _points.length - 1 && _pauses[idx] > 0) {
            nextPause = _pauses[idx];
          }
        }
        final a = _points[seg];
        final b = _points[seg + 1];
        final segLen = _cum[seg + 1] - _cum[seg];
        final t = segLen <= 0
            ? 0.0
            : ((next - _cum[seg]) / segLen).clamp(0.0, 1.0);
        final target = a + (b - a) * t;
        if (canWalkTo != null && !canWalkTo!(target)) {
          // Someone or something is in the way: hold position, wait a
          // moment, then try again.
          _pause = 0.25;
          moving = false;
        } else {
          _s = next;
          _dir = nextDir;
          _pause = nextPause;
          if (target.distanceTo(position) > 0.01) moving = true;
          position.setFrom(target);
          final dx = (b.x - a.x) * _dir;
          final dy = (b.y - a.y) * _dir;
          if (dx.abs() > 4) _facing = dx > 0 ? 1 : -1;
          final segMove = math.sqrt(dx * dx + dy * dy);
          if (segMove > 0.001) {
            _dirX = dx / segMove;
            _dirY = dy / segMove;
          }
          if (moving) _phase += dt * 8.4;
        }
      }
    }
    final wanted = moving ? 1.0 : 0.0;
    _stride += (wanted - _stride) * (dt * 8).clamp(0.0, 1.0);
    _idle += dt * 2.2 + (moving ? 0 : dt);
    final wantLight = _night && hasFlashlight ? 1.0 : 0.0;
    if (_flashlight < wantLight) {
      _flashlight = math.min(wantLight, _flashlight + dt * 4.0);
    } else if (_flashlight > wantLight) {
      _flashlight = math.max(wantLight, _flashlight - dt * 5.0);
    }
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
      flashlight: _flashlight,
      shirt: Color(npc.shirt),
      skin: Color(npc.skin),
      hair: Color(npc.hair),
      shorts: const Color(0xFF5B6E8C),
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
