import 'dart:math' as math;
import 'dart:ui';

import '../../models/location_dialogue.dart';
import 'interior_data.dart';
import 'map_data.dart';

/// One rectangle of a minimap, optionally carrying a small label
/// (town buildings show their names).
class MiniMapBlock {
  final Rect rect;
  final Color color;
  final bool isMarker;
  final String? label;

  /// Shorter name for the small HUD map when [label] would turn into
  /// initials (for example "Billboard Fountain" -> "Fountain").
  final String? shortLabel;

  /// When set, the block is drawn as a filled circle of this radius around
  /// [rect]'s centre; with [ringWidth] it becomes a stroked ring instead.
  final double? circleRadius;
  final double? ringWidth;

  const MiniMapBlock(
    this.rect,
    this.color, {
    this.isMarker = false,
    this.label,
    this.shortLabel,
    this.circleRadius,
    this.ringWidth,
  });

  factory MiniMapBlock.at(double x, double y, double size, Color color) =>
      MiniMapBlock(
        Rect.fromCenter(center: Offset(x, y), width: size, height: size),
        color,
        isMarker: true,
      );
}

/// Everything needed to draw the map the player is currently standing in.
class MiniMapScene {
  final String title;
  final double width;
  final double height;
  final Color background;
  final List<MiniMapBlock> blocks;

  /// True when this is a room inside a building: its labels get larger,
  /// readable text on the small HUD map.
  final bool isInterior;

  const MiniMapScene({
    required this.title,
    required this.width,
    required this.height,
    required this.background,
    required this.blocks,
    this.isInterior = false,
  });

  /// The town: highways, sidewalks and every building with its doorway.
  factory MiniMapScene.town() {
    const centre = Offset(kFountainX, kFountainY);
    final blocks = <MiniMapBlock>[
      for (final strip in buildTownRoads())
        MiniMapBlock(
          Rect.fromLTWH(strip.x, strip.y, strip.w, strip.h),
          Color(strip.color),
        ),
      // New central circular space: park footpaths, ring highway and sides.
      for (final r in const [kParkWalkInnerRadius, kParkWalkOuterRadius])
        MiniMapBlock(
          Rect.fromCircle(center: centre, radius: r),
          const Color(0xFFDCD2BB),
          circleRadius: r,
          ringWidth: 34,
        ),
      for (var i = 0; i < 8; i++)
        MiniMapBlock(
          Rect.fromCircle(
            center: Offset(
              kFountainX +
                  math.cos(i * math.pi / 4) *
                      ((kFountainPlazaRadius + kParkRadius) / 2),
              kFountainY +
                  math.sin(i * math.pi / 4) *
                      ((kFountainPlazaRadius + kParkRadius) / 2),
            ),
            radius: 12,
          ),
          const Color(0xFFDCD2BB),
          circleRadius: 12,
        ),
      for (final (outer, inner, color) in [
        (kRingOuterSidewalkRadius, kParkRadius, const Color(0xFFC9C4B8)),
        (kRingOuterRadius, kRingInnerRadius, const Color(0xFF4A4A4A)),
      ])
        MiniMapBlock(
          Rect.fromCircle(center: centre, radius: (outer + inner) / 2),
          color,
          circleRadius: (outer + inner) / 2,
          ringWidth: outer - inner,
        ),
      // Connector roads that join the ring highway to the town grid. Drawn
      // after the ring so their asphalt opens the ring at each junction.
      for (final s in buildRingConnectorSidewalks())
        MiniMapBlock(Rect.fromLTWH(s.x, s.y, s.w, s.h), Color(s.color)),
      for (final r in buildRingConnectorRoads())
        MiniMapBlock(r, const Color(0xFF4A4A4A)),
      // Centre fountain: paved disc with blue water in the middle.
      MiniMapBlock(
        Rect.fromCenter(
          center: centre,
          width: kFountainPlazaRadius * 1.9,
          height: kFountainPlazaRadius * 1.9,
        ),
        const Color(0xFFE4D8BF),
      ),
      MiniMapBlock(
        Rect.fromCenter(
          center: centre,
          width: kFountainBasinRadius * 1.8,
          height: kFountainBasinRadius * 1.8,
        ),
        const Color(0xFF3E97C9),
      ),
      // Tag label for the billboard fountain landmark. The block is clear
      // (its colour has no alpha) and only carries the name, in a box wide
      // enough to read on the HUD minimap and the full-screen map.
      MiniMapBlock(
        Rect.fromCenter(center: centre, width: 1100, height: 220),
        const Color(0x00000000),
        label: kBillboardFountainName,
        shortLabel: 'Fountain',
      ),
      for (final LocationModel l in buildTownLocations())
        MiniMapBlock(
          Rect.fromLTWH(l.x, l.y, l.w, l.h),
          Color(l.color),
          label: l.name,
        ),
      for (final LocationModel l in buildTownLocations())
        MiniMapBlock.at(l.doorX, l.doorY, 70, const Color(0xFFFFF3D6)),
    ];
    return MiniMapScene(
      title: 'Town',
      width: kWorldWidth,
      height: kWorldHeight,
      background: const Color(0xFFCFE0B5),
      blocks: blocks,
    );
  }

  /// The inside of a building: floor finish, walkways, windows, walls,
  /// room names, furniture labels and the doorway. Rich enough to read like
  /// the town map that shows outside.
  factory MiniMapScene.interior(InteriorLayout layout) {
    const wallThickness = 24.0;
    const backWall = 150.0;
    final cx = layout.width / 2;
    final blocks = <MiniMapBlock>[
      // Painted floor paths and carpets first, so walls and furniture sit on
      // top of them like they do in the room.
      for (final path in layout.paths)
        MiniMapBlock(
          Rect.fromLTWH(path.x, path.y, path.w, path.h),
          Color(path.color),
        ),
      // Glazed windows on the back wall.
      for (final win in layout.windows)
        MiniMapBlock(
          Rect.fromLTWH(win.x, win.y, win.width, win.height),
          const Color(0xFFBFE2F5),
        ),
      MiniMapBlock(
        Rect.fromLTWH(0, 0, layout.width, backWall),
        Color(layout.wallColor),
      ),
      MiniMapBlock(
        Rect.fromLTWH(0, backWall, wallThickness, layout.height - backWall),
        Color(layout.trimColor),
      ),
      MiniMapBlock(
        Rect.fromLTWH(
          layout.width - wallThickness,
          backWall,
          wallThickness,
          layout.height - backWall,
        ),
        Color(layout.trimColor),
      ),
      MiniMapBlock(
        Rect.fromLTWH(
          0,
          layout.height - wallThickness,
          layout.width / 2 - layout.doorWidth / 2,
          wallThickness,
        ),
        Color(layout.trimColor),
      ),
      MiniMapBlock(
        Rect.fromLTWH(
          layout.width / 2 + layout.doorWidth / 2,
          layout.height - wallThickness,
          layout.width / 2 - layout.doorWidth / 2,
          wallThickness,
        ),
        Color(layout.trimColor),
      ),
      for (final wall in layout.walls)
        MiniMapBlock(
          Rect.fromLTWH(wall.x, wall.y, wall.w, wall.h),
          Color(layout.trimColor),
        ),
      for (final prop in layout.props)
        MiniMapBlock(
          Rect.fromLTWH(prop.x, prop.y, prop.w, prop.h),
          Color(prop.color),
          // Label only the larger pieces, so small items do not turn to
          // noise and the remaining names stay readable on the small map.
          label:
              (prop.label != null &&
                  prop.label!.isNotEmpty &&
                  prop.label!.length <= 12 &&
                  prop.w >= 140 &&
                  prop.h >= 70)
              ? prop.label!
              : null,
        ),
      // Painted room names, same as the first-person floor labels.
      for (final room in layout.roomLabels)
        MiniMapBlock(
          Rect.fromLTWH(room.x, room.y - 26, room.w, 34),
          const Color(0x00000000),
          label: room.text,
        ),
      MiniMapBlock.at(
        cx,
        layout.height - wallThickness / 2,
        90,
        const Color(0xFF3A2C26),
      ),
      MiniMapBlock(
        Rect.fromLTWH(cx - 65, layout.height - 92, 130, 34),
        const Color(0x00000000),
        label: 'EXIT',
      ),
    ];
    return MiniMapScene(
      title: layout.title,
      width: layout.width,
      height: layout.height,
      background: Color(layout.floorColor),
      blocks: blocks,
      isInterior: true,
    );
  }
}

/// Doorway metrics shared with the interior scene.
class InteriorWorldMetrics {
  static const double doorHeight = 68;
}

/// Long multi-word names don't fit small map blocks: use initials
/// ("Police Station" -> "PS"). Single words stay whole.
String shortMapLabel(String name) {
  final words = name.split(' ').where((w) => w.isNotEmpty).toList();
  if (words.length < 2) return name;
  return words.map((w) => w[0]).join().toUpperCase();
}

/// The minimap scene for [locationId], or the town when it is null.
MiniMapScene buildMiniMapScene(String? locationId) => locationId == null
    ? MiniMapScene.town()
    : MiniMapScene.interior(buildInterior(locationId));
