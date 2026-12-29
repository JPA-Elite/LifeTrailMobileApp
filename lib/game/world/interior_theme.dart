import 'package:flutter/material.dart';

// ---------------------------------------------------------------------------
// Interior look & feel: per-venue lighting mood, wall finishes, ceiling
// fixtures, wall decor and hero set-pieces for the first-person interiors.
// The first-person renderer reads these presets so every room gets its own
// personality without hand-placing every lamp, frame and shelf.
// ---------------------------------------------------------------------------

/// Hanging ceiling light style used for the room's warm light pools.
enum InteriorLampKind {
  /// Cord + cone shade + exposed bulb.
  pendant,

  /// Flush-mounted dome bowl on the ceiling.
  dome,

  /// Multi-arm chandelier with candles and crystals.
  chandelier,

  /// Long fluorescent strip fixture.
  strip,

  /// Hanging lantern with a glowing glass chamber.
  lantern,

  /// Frosted glass globe on a cord.
  globe,
}

/// Wallpaper pattern painted on the upper wall.
enum WallpaperKind { none, stripes, dots, diamond }

/// Lower-wall panelling style.
enum WainscotKind { none, tile, wood, brick, beadboard }

/// Small emblem plaque mounted on a wall.
enum InteriorEmblem { none, cross, star, books, tools, coffee }

/// What sits on the decorative wall shelves.
enum ShelfStyle { none, books, bottles, cups, plants }

/// Per-location interior styling. Every field has a safe default so a new
/// layout works with just a palette.
class InteriorTheme {
  const InteriorTheme({
    required this.accent,
    required this.accent2,
    required this.haze,
    required this.lampColor,
    this.lamp = InteriorLampKind.pendant,
    this.grade = const Color(0xFFFFE6C4),
    this.gradeAlpha = 0.05,
    this.vignette = 0.26,
    this.wallpaper = WallpaperKind.none,
    this.wallpaperColor = Colors.white,
    this.wainscot = WainscotKind.none,
    this.wainscotColor,
    this.wainscotHeight = 46,
    this.beams = false,
    this.beamColor,
    this.fans = 0,
    this.stringLights = false,
    this.bunting = false,
    this.signText,
    this.signColor,
    this.frames = 0,
    this.clock = false,
    this.shelves = ShelfStyle.none,
    this.bookshelfWalls = false,
    this.ladder = false,
    this.columns = false,
    this.columnColor,
    this.stainedGlass = false,
    this.skylight = false,
    this.rgbTubes = false,
    this.pegboard = false,
    this.tableCandles = false,
    this.steam = false,
    this.emblem = InteriorEmblem.none,
    this.dust = true,
    this.windowShafts = true,
    this.exitSign = true,
  });

  /// Primary decorative colour (lamp shades, flags, neon, accents).
  final Color accent;

  /// Secondary decorative colour.
  final Color accent2;

  /// Colour far walls fade toward inside the building (interior haze).
  final Color haze;

  /// Warm/cool colour of the light pools and bulbs.
  final Color lampColor;

  /// Ceiling fixture style.
  final InteriorLampKind lamp;

  /// Screen-space colour wash tint and its strength.
  final Color grade;
  final double gradeAlpha;

  /// Strength of the dark edge vignette (0 = none).
  final double vignette;

  final WallpaperKind wallpaper;
  final Color wallpaperColor;

  final WainscotKind wainscot;
  final Color? wainscotColor;
  final double wainscotHeight;

  /// Exposed ceiling beams along the room.
  final bool beams;
  final Color? beamColor;

  /// Number of slow ceiling fans (0-2).
  final int fans;

  /// Festoon string lights across the back wall / lot.
  final bool stringLights;

  /// Triangle flag bunting along the back wall.
  final bool bunting;

  /// Neon sign text on a side wall (null = no sign).
  final String? signText;
  final Color? signColor;

  /// Number of framed pictures hung on the walls.
  final int frames;

  /// Animated wall clock.
  final bool clock;

  /// Wall shelf style (one shelf per side wall).
  final ShelfStyle shelves;

  /// Floor-to-ceiling bookshelves on the side walls.
  final bool bookshelfWalls;

  /// Rolling ladder leaned against a bookshelf wall.
  final bool ladder;

  /// Decorative columns along the side walls.
  final bool columns;
  final Color? columnColor;

  /// Stained-glass window overlays + coloured floor patches.
  final bool stainedGlass;

  /// Bright ceiling skylight with a light shaft.
  final bool skylight;

  /// Animated RGB light tubes along the side walls.
  final bool rgbTubes;

  /// Tool pegboard on a side wall.
  final bool pegboard;

  /// Lit candles on tables.
  final bool tableCandles;

  /// Rising steam over kitchen/coffee counters.
  final bool steam;

  /// Emblem plaque on a wall.
  final InteriorEmblem emblem;

  /// Floating dust motes in the window light.
  final bool dust;

  /// Coloured sun shafts from the windows.
  final bool windowShafts;

  /// Glowing EXIT sign above the doorway.
  final bool exitSign;
}

/// Interior theme for each location id. Open-air lots only use the palette
/// (lamp pools, festival lights).
InteriorTheme interiorThemeFor(String id) => switch (id) {
  'home' => const InteriorTheme(
    accent: Color(0xFFF2A65A),
    accent2: Color(0xFF8FBCB0),
    haze: Color(0xFF33241E),
    lampColor: Color(0xFFFFD9A0),
    lamp: InteriorLampKind.pendant,
    grade: Color(0xFFFFD9A8),
    gradeAlpha: 0.05,
    vignette: 0.22,
    wallpaper: WallpaperKind.stripes,
    wallpaperColor: Color(0xFFFFF4E6),
    wainscot: WainscotKind.beadboard,
    wainscotColor: Color(0xFFF6E9DA),
    wainscotHeight: 44,
    fans: 1,
    frames: 3,
    clock: true,
    shelves: ShelfStyle.plants,
  ),
  'school' => const InteriorTheme(
    accent: Color(0xFFF2C14E),
    accent2: Color(0xFF5B8DEF),
    haze: Color(0xFF262B38),
    lampColor: Color(0xFFFFF3D4),
    lamp: InteriorLampKind.dome,
    grade: Color(0xFFFFE9C4),
    gradeAlpha: 0.04,
    wainscot: WainscotKind.wood,
    wainscotColor: Color(0xFFC9A26B),
    wainscotHeight: 46,
    bunting: true,
    frames: 3,
    clock: true,
    emblem: InteriorEmblem.books,
    fans: 2,
  ),
  'workplace' => const InteriorTheme(
    accent: Color(0xFFE09A5B),
    accent2: Color(0xFF7A4B2A),
    haze: Color(0xFF2E2118),
    lampColor: Color(0xFFFFD79A),
    lamp: InteriorLampKind.pendant,
    grade: Color(0xFFFFDDB0),
    gradeAlpha: 0.06,
    wallpaper: WallpaperKind.stripes,
    wallpaperColor: Color(0xFFFFF2D8),
    wainscot: WainscotKind.wood,
    wainscotColor: Color(0xFFA9713F),
    wainscotHeight: 46,
    stringLights: true,
    signText: 'CAFÉ',
    frames: 3,
    shelves: ShelfStyle.cups,
    fans: 1,
    tableCandles: true,
    steam: true,
    emblem: InteriorEmblem.coffee,
  ),
  'plaza' => const InteriorTheme(
    accent: Color(0xFF93C47D),
    accent2: Color(0xFFFFD966),
    haze: Color(0xFF2B3328),
    lampColor: Color(0xFFFFE8B0),
  ),
  'church' => const InteriorTheme(
    accent: Color(0xFFC9B3E8),
    accent2: Color(0xFFFFD86B),
    haze: Color(0xFF221A30),
    lampColor: Color(0xFFFFE5A8),
    lamp: InteriorLampKind.chandelier,
    grade: Color(0xFFE2D4FF),
    gradeAlpha: 0.04,
    vignette: 0.34,
    beams: true,
    beamColor: Color(0xFF4A3B63),
    columns: true,
    columnColor: Color(0xFFE3DBEE),
    stainedGlass: true,
    frames: 2,
    emblem: InteriorEmblem.cross,
  ),
  'park' => const InteriorTheme(
    accent: Color(0xFF9CCC65),
    accent2: Color(0xFFFFD54F),
    haze: Color(0xFF2B3328),
    lampColor: Color(0xFFFFE8B0),
  ),
  'bank' => const InteriorTheme(
    accent: Color(0xFFD9B24A),
    accent2: Color(0xFF5B7FA6),
    haze: Color(0xFF1D2330),
    lampColor: Color(0xFFFFEFCB),
    lamp: InteriorLampKind.chandelier,
    grade: Color(0xFFEAF2FF),
    gradeAlpha: 0.04,
    wainscot: WainscotKind.wood,
    wainscotColor: Color(0xFF9FB6D4),
    wainscotHeight: 44,
    columns: true,
    columnColor: Color(0xFFECE6D8),
    signText: 'BANK',
    frames: 2,
    clock: true,
  ),
  'mall' => const InteriorTheme(
    accent: Color(0xFFE78FB3),
    accent2: Color(0xFF9B7EDE),
    haze: Color(0xFF2A2030),
    lampColor: Color(0xFFFFF4DC),
    lamp: InteriorLampKind.dome,
    grade: Color(0xFFFFE8F4),
    gradeAlpha: 0.04,
    skylight: true,
    bunting: true,
    columns: true,
    columnColor: Color(0xFFF3E3EC),
    frames: 4,
    fans: 2,
  ),
  'repair' => const InteriorTheme(
    accent: Color(0xFFF2A33A),
    accent2: Color(0xFF4FC3F7),
    haze: Color(0xFF1E2328),
    lampColor: Color(0xFFEAF4FF),
    lamp: InteriorLampKind.strip,
    grade: Color(0xFFE8F2FF),
    gradeAlpha: 0.04,
    signText: 'REPAIR',
    pegboard: true,
    emblem: InteriorEmblem.tools,
    clock: true,
    fans: 2,
  ),
  'bookstore' => const InteriorTheme(
    accent: Color(0xFFE0A55E),
    accent2: Color(0xFF7FB069),
    haze: Color(0xFF2A1F14),
    lampColor: Color(0xFFFFD58A),
    lamp: InteriorLampKind.pendant,
    grade: Color(0xFFFFE2B0),
    gradeAlpha: 0.06,
    wainscot: WainscotKind.wood,
    wainscotColor: Color(0xFF7A4B28),
    wainscotHeight: 46,
    beams: true,
    beamColor: Color(0xFF5C3A1E),
    bookshelfWalls: true,
    ladder: true,
    signText: 'BOOKS',
    frames: 2,
    clock: true,
  ),
  'supermarket' => const InteriorTheme(
    accent: Color(0xFFFFD24A),
    accent2: Color(0xFF6AA84F),
    haze: Color(0xFF1F2A26),
    lampColor: Color(0xFFF4FBFF),
    lamp: InteriorLampKind.strip,
    grade: Color(0xFFF2FFF4),
    gradeAlpha: 0.03,
    wainscot: WainscotKind.tile,
    wainscotColor: Color(0xFFE9F2EC),
    wainscotHeight: 44,
    bunting: true,
    signText: 'FRESH',
    frames: 4,
    clock: true,
    fans: 2,
  ),
  'pizzahut' => const InteriorTheme(
    accent: Color(0xFFD9534F),
    accent2: Color(0xFFFFD966),
    haze: Color(0xFF2C1A14),
    lampColor: Color(0xFFFFD08A),
    lamp: InteriorLampKind.pendant,
    grade: Color(0xFFFFD9B8),
    gradeAlpha: 0.06,
    wainscot: WainscotKind.brick,
    wainscotColor: Color(0xFFB56A54),
    wainscotHeight: 48,
    stringLights: true,
    signText: 'PIZZA',
    frames: 2,
    tableCandles: true,
    steam: true,
  ),
  'hospital' => const InteriorTheme(
    accent: Color(0xFF3FB8AF),
    accent2: Color(0xFFE06666),
    haze: Color(0xFF1D2A2E),
    lampColor: Color(0xFFF2FBFF),
    lamp: InteriorLampKind.strip,
    grade: Color(0xFFE4FAF7),
    gradeAlpha: 0.04,
    wainscot: WainscotKind.tile,
    wainscotColor: Color(0xFFDDF1EF),
    wainscotHeight: 48,
    frames: 3,
    clock: true,
    emblem: InteriorEmblem.cross,
  ),
  'restaurant' => const InteriorTheme(
    accent: Color(0xFFF2A649),
    accent2: Color(0xFFA64D5B),
    haze: Color(0xFF2B1B13),
    lampColor: Color(0xFFFFD08A),
    lamp: InteriorLampKind.lantern,
    grade: Color(0xFFFFDDB5),
    gradeAlpha: 0.06,
    wainscot: WainscotKind.wood,
    wainscotColor: Color(0xFF8A5A36),
    wainscotHeight: 46,
    stringLights: true,
    signText: 'BISTRO',
    frames: 3,
    shelves: ShelfStyle.bottles,
    fans: 1,
    tableCandles: true,
    steam: true,
  ),
  'laundry' => const InteriorTheme(
    accent: Color(0xFF6FA8DC),
    accent2: Color(0xFFEAF6FF),
    haze: Color(0xFF16232F),
    lampColor: Color(0xFFEAF6FF),
    lamp: InteriorLampKind.strip,
    grade: Color(0xFFE8F6FF),
    gradeAlpha: 0.04,
    wainscot: WainscotKind.tile,
    wainscotColor: Color(0xFFDCEEF8),
    wainscotHeight: 46,
    signText: 'LAUNDRY',
    frames: 2,
    clock: true,
    steam: true,
  ),
  'police' => const InteriorTheme(
    accent: Color(0xFF1D3557),
    accent2: Color(0xFFFFD966),
    haze: Color(0xFF121A28),
    lampColor: Color(0xFFF0F6FF),
    lamp: InteriorLampKind.strip,
    grade: Color(0xFFE9F1FF),
    gradeAlpha: 0.04,
    wainscot: WainscotKind.wood,
    wainscotColor: Color(0xFF3D5A80),
    wainscotHeight: 46,
    signText: 'POLICE',
    frames: 3,
    clock: true,
    emblem: InteriorEmblem.star,
    fans: 1,
  ),
  'computer' => const InteriorTheme(
    accent: Color(0xFFB388FF),
    accent2: Color(0xFF00E5FF),
    haze: Color(0xFF130D2A),
    lampColor: Color(0xFFDCD4FF),
    lamp: InteriorLampKind.strip,
    grade: Color(0xFFD9C7FF),
    gradeAlpha: 0.07,
    vignette: 0.36,
    signText: 'GAME ON',
    rgbTubes: true,
    frames: 2,
  ),
  'amusement' => const InteriorTheme(
    accent: Color(0xFFFF7AA2),
    accent2: Color(0xFFFFD84A),
    haze: Color(0xFF2A1C2E),
    lampColor: Color(0xFFFFE08A),
    stringLights: true,
    vignette: 0.16,
  ),
  'beach' => const InteriorTheme(
    accent: Color(0xFF4DB6AC),
    accent2: Color(0xFFFFD54F),
    haze: Color(0xFF22343A),
    lampColor: Color(0xFFFFE8B0),
    vignette: 0.12,
  ),
  'fishing' => const InteriorTheme(
    accent: Color(0xFF4A90A4),
    accent2: Color(0xFFFFB74D),
    haze: Color(0xFF1F2E36),
    lampColor: Color(0xFFFFE0A0),
    vignette: 0.14,
  ),
  'hotel' => const InteriorTheme(
    accent: Color(0xFFE3C16F),
    accent2: Color(0xFFA6404E),
    haze: Color(0xFF241912),
    lampColor: Color(0xFFFFE2A8),
    lamp: InteriorLampKind.chandelier,
    grade: Color(0xFFFFE7C2),
    gradeAlpha: 0.06,
    wainscot: WainscotKind.wood,
    wainscotColor: Color(0xFF8C6A45),
    wainscotHeight: 46,
    columns: true,
    columnColor: Color(0xFFF0E2C4),
    stringLights: true,
    signText: 'HOTEL',
    frames: 3,
    clock: true,
  ),
  _ => const InteriorTheme(
    accent: Color(0xFFE2B15C),
    accent2: Color(0xFF7FA6C9),
    haze: Color(0xFF242526),
    lampColor: Color(0xFFFFE2AC),
  ),
};
