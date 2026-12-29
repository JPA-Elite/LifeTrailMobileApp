part of 'first_person_view.dart';

// ---------------------------------------------------------------------------
// Hero set-pieces: one signature landmark for every venue.
// ---------------------------------------------------------------------------

void _addInteriorHeroes(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  switch (layout.id) {
    case 'home':
      _heroHomeFireplace(items, f, layout, theme);
    case 'school':
      _heroSchoolTrophies(items, f, layout, theme);
    case 'plaza':
      _heroPlazaBandstand(items, f, layout, theme);
    case 'church':
      _heroChurchRoseWindow(items, f, layout, theme);
    case 'park':
      _heroParkGazebo(items, f, layout, theme);
    case 'workplace':
      _heroWorkplaceEspresso(items, f, layout, theme);
    case 'bank':
      _heroBankVault(items, f, layout, theme);
    case 'mall':
      _heroMallBanners(items, f, layout, theme);
    case 'repair':
      _heroRepairEngine(items, f, layout, theme);
    case 'bookstore':
      _heroBookstoreNook(items, f, layout, theme);
    case 'supermarket':
      _heroProducePyramid(items, f, layout, theme);
    case 'pizzahut':
      _heroBrickOven(items, f, layout, theme);
    case 'hospital':
      _heroHospitalVitals(items, f, layout, theme);
    case 'restaurant':
      _heroWineBarrel(items, f, layout, theme);
    case 'laundry':
      _heroClothesline(items, f, layout, theme);
    case 'police':
      _heroPoliceBadge(items, f, layout, theme);
    case 'computer':
      _heroServerRack(items, f, layout, theme);
    case 'amusement':
      _heroAmusementMarquee(items, f, layout, theme);
    case 'beach':
      _heroTikiBar(items, f, layout, theme);
    case 'fishing':
      _heroLighthouse(items, f, layout, theme);
    case 'hotel':
      _heroHotelCart(items, f, layout, theme);
  }
}

// --- Shared helpers ---------------------------------------------------------

/// Quad in a plane of constant x, spanning [y0]..[y1] and [z0]..[z1].
void _heroQuadX(
  List<_Item> items,
  _Frame f,
  double x,
  double y0,
  double y1,
  double z0,
  double z1,
  Color color,
  double depth,
  double bias,
) {
  _addWorldPoly(
    items,
    f,
    [(x, y0, z0), (x, y1, z0), (x, y1, z1), (x, y0, z1)],
    color,
    sortDepth: depth,
    bias: bias,
  );
}

/// Quad in a plane of constant y, spanning [x0]..[x1] and [z0]..[z1].
void _heroQuadY(
  List<_Item> items,
  _Frame f,
  double y,
  double x0,
  double x1,
  double z0,
  double z1,
  Color color,
  double depth,
  double bias,
) {
  _addWorldPoly(
    items,
    f,
    [(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)],
    color,
    sortDepth: depth,
    bias: bias,
  );
}

/// Polygon on a plane of constant x, points are (y, z).
void _heroPolyX(
  List<_Item> items,
  _Frame f,
  double x,
  List<(double, double)> yz,
  Color color,
  double depth,
  double bias,
) {
  _addWorldPoly(
    items,
    f,
    [for (final p in yz) (x, p.$1, p.$2)],
    color,
    sortDepth: depth,
    bias: bias,
  );
}

/// Polygon on a plane of constant y, points are (x, z).
void _heroPolyY(
  List<_Item> items,
  _Frame f,
  double y,
  List<(double, double)> xz,
  Color color,
  double depth,
  double bias, {
  bool fog = true,
}) {
  _addWorldPoly(
    items,
    f,
    [for (final p in xz) (p.$1, y, p.$2)],
    color,
    sortDepth: depth,
    bias: bias,
    fog: fog,
  );
}

/// Unit horizontal direction from a world point toward the camera.
(double, double) _heroFacing(_Frame f, double x, double y) {
  final dx = f.cam.x - x;
  final dy = f.cam.y - y;
  final len = math.sqrt(dx * dx + dy * dy);
  if (len < 0.001) return (0, -1);
  return (dx / len, dy / len);
}

/// Star with [outer] / [inner] radii in a 2D plane.
List<(double, double)> _heroStar(
  double cx,
  double cz,
  double outer,
  double inner, {
  double rotation = -math.pi / 2,
}) {
  final out = <(double, double)>[];
  for (var i = 0; i < 10; i++) {
    final a = rotation + i * math.pi / 5;
    final r = i.isEven ? outer : inner;
    out.add((cx + math.cos(a) * r, cz + math.sin(a) * r));
  }
  return out;
}

/// Faceted cone roof made of alternating shaded triangles.
void _heroCone(
  List<_Item> items,
  _Frame f,
  double cx,
  double cy,
  double radius,
  double eaveZ,
  double peakZ,
  Color color, {
  int segments = 8,
  double phase = 0.0,
  double bias = 0.06,
  bool scallop = false,
}) {
  for (var i = 0; i < segments; i++) {
    final a0 = phase + i * 2 * math.pi / segments;
    final a1 = phase + (i + 1) * 2 * math.pi / segments;
    final r = scallop && i.isOdd ? radius * 0.94 : radius;
    final p0 = (cx + math.cos(a0) * r, cy + math.sin(a0) * r, eaveZ);
    final p1 = (cx + math.cos(a1) * r, cy + math.sin(a1) * r, eaveZ);
    final apex = (cx, cy, peakZ);
    _addWorldPoly(
      items,
      f,
      [p0, p1, apex],
      i.isEven ? color : _tone(color, -0.12),
      bias: bias,
    );
    if (scallop) {
      // Fringed thatch strands hanging from the eave.
      final mx = cx + math.cos((a0 + a1) / 2) * radius;
      final my = cy + math.sin((a0 + a1) / 2) * radius;
      _addPolyline3D(
        items,
        f,
        [(mx, my, eaveZ), (mx, my, eaveZ - 9)],
        color: _tone(color, -0.22),
        widthWorld: 2.6,
        minPx: 1.0,
        maxPx: 3.2,
        bias: bias + 0.05,
      );
    }
  }
}

/// Animated stylised flame built from soft nested billboards + a glow.
void _heroFlames(
  List<_Item> items,
  _Frame f,
  double x,
  double y,
  double baseZ,
  double size, {
  int count = 3,
  double seed = 0,
  double intensity = 1.0,
}) {
  final t = f.time;
  final (fx, fy) = _heroFacing(f, x, y);
  final rx = -fy;
  final ry = fx;
  final depth = f.cam.depthOf(x, y);
  for (var i = 0; i < count; i++) {
    final ph = seed + i * 1.9;
    final s =
        size *
        (0.78 + (i.isEven ? 0.26 : 0.1)) *
        (0.92 + 0.08 * math.sin(t * 3.1 + ph));
    final off = (i - (count - 1) / 2) * size * 0.36;
    final bx = x + rx * off;
    final by = y + ry * off;
    final sway = math.sin(t * (5.6 + i * 0.8) + ph) * s * 0.18;
    final lick = 0.85 + 0.2 * math.sin(t * (7.2 + i * 1.1) + ph * 1.3);
    void shape(double w, double h, double shift, Color c, double bias) {
      _addWorldPoly(
        items,
        f,
        [
          (bx - rx * w, by - ry * w, baseZ),
          (bx + rx * w, by + ry * w, baseZ),
          (
            bx + rx * (w * 0.55 + shift * 0.5),
            by + ry * (w * 0.55 + shift * 0.5),
            baseZ + h * 0.48,
          ),
          (bx + rx * shift, by + ry * shift, baseZ + h),
          (
            bx + rx * (-w * 0.5 + shift * 0.6),
            by + ry * (-w * 0.5 + shift * 0.6),
            baseZ + h * 0.52,
          ),
        ],
        c,
        sortDepth: depth,
        bias: bias,
        fog: false,
      );
    }

    shape(s * 0.5, s * lick, sway, const Color(0xFFFF5A1F), 0.5 + i * 0.002);
    shape(
      s * 0.33,
      s * 0.78 * lick,
      sway * 0.75,
      const Color(0xFFFFA326),
      0.52 + i * 0.002,
    );
    shape(
      s * 0.17,
      s * 0.5 * lick,
      sway * 0.45,
      const Color(0xFFFFE07A),
      0.54 + i * 0.002,
    );
  }
  _addGlow(
    items,
    f,
    x,
    y,
    baseZ + size * 0.45,
    size * 2.5 * intensity,
    _withAlpha(const Color(0xFFFF8A2A), (f.lampsOn ? 0.36 : 0.22) * intensity),
    bias: 0.62,
    sortDepth: depth,
  );
}

// --- Home: brick fireplace --------------------------------------------------

void _heroHomeFireplace(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final w = layout.width;
  final wd = w - InteriorWorld.wallThickness;
  const cy = 606.0;
  const halfY = 84.0;
  const depth = 46.0;
  final faceX = wd - depth - 0.8;
  const brick = Color(0xFF9C4A32);
  const brickDark = Color(0xFF6E3222);
  const stone = Color(0xFF7C7468);
  const oak = Color(0xFF5C3A22);
  final wallDepth = _mountedWallDepth(
    f,
    faceX,
    cy - halfY - 12,
    faceX,
    cy + halfY + 12,
  );

  // Stone hearth slab on the floor.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(wd - 112, cy - halfY - 8, wd, cy + halfY + 8),
    0,
    5,
    stone,
    topColor: const Color(0xFF958C7E),
    plinth: _tone(stone, -0.18),
    plinthH: 2,
  );

  // Lower fireplace breast and stepped upper chimney.
  final breast = Rect.fromLTRB(wd - depth, cy - halfY, wd, cy + halfY);
  _addRectBlock(
    items,
    f,
    breast,
    0,
    90,
    brick,
    finish: _WallFinish.brick,
    cornice: _tone(brick, 0.16),
    corniceH: 4,
    plinth: brickDark,
    plinthH: 8,
    depthBias: 0.02,
  );
  final upper = Rect.fromLTRB(wd - 36, cy - 54, wd, cy + 54);
  _addRectBlock(
    items,
    f,
    upper,
    90,
    _roomWallHeight,
    _tone(brick, -0.06),
    finish: _WallFinish.brick,
    depthBias: 0.01,
  );

  // Mantel shelf.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(wd - depth - 14, cy - halfY - 12, wd, cy + halfY + 12),
    86,
    95,
    oak,
    topColor: const Color(0xFF7A5334),
    cornice: _tone(oak, 0.22),
    corniceH: 3,
    plinth: _tone(oak, -0.24),
    plinthH: 4,
    depthBias: 0.05,
  );

  // Brick arch surround painted on the front face of the breast.
  const openHalf = 36.0;
  const openZ0 = 6.0;
  const openZ1 = 58.0;
  _heroQuadX(
    items,
    f,
    faceX,
    cy - openHalf - 10,
    cy + openHalf + 10,
    openZ1,
    openZ1 + 13,
    _tone(brick, 0.18),
    wallDepth,
    0.36,
  );
  _heroQuadX(
    items,
    f,
    faceX,
    cy - openHalf - 10,
    cy - openHalf,
    openZ0,
    openZ1,
    const Color(0xFFB36548),
    wallDepth,
    0.36,
  );
  _heroQuadX(
    items,
    f,
    faceX,
    cy + openHalf,
    cy + openHalf + 10,
    openZ0,
    openZ1,
    const Color(0xFFB36548),
    wallDepth,
    0.36,
  );
  // Dark firebox opening with an arched top.
  final firebox = <(double, double)>[
    (cy - openHalf, openZ0),
    (cy + openHalf, openZ0),
    (cy + openHalf, openZ1 - 8),
    (cy + openHalf * 0.55, openZ1),
    (cy - openHalf * 0.55, openZ1),
    (cy - openHalf, openZ1 - 8),
  ];
  _heroPolyX(
    items,
    f,
    faceX - 0.6,
    firebox,
    const Color(0xFF1B1210),
    wallDepth,
    0.4,
  );
  // Glowing ember bed.
  _heroQuadX(
    items,
    f,
    faceX - 0.9,
    cy - openHalf + 5,
    cy + openHalf - 5,
    openZ0 + 1,
    openZ0 + 6,
    const Color(0xFFB7401E),
    wallDepth,
    0.43,
  );

  // Stacked logs just inside the opening.
  const logColor = Color(0xFF4A2E1B);
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(wd - 104, cy - 24, wd - depth + 10, cy - 6),
    8,
    16,
    logColor,
    topColor: const Color(0xFF6B452A),
    depthBias: 0.06,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(wd - 100, cy - 2, wd - depth + 14, cy + 18),
    8,
    15,
    _tone(logColor, -0.12),
    topColor: const Color(0xFF5E3B23),
    depthBias: 0.07,
  );

  // Animated flames + embers.
  _heroFlames(
    items,
    f,
    wd - depth - 12,
    cy,
    15,
    40,
    count: 4,
    seed: 1.3,
    intensity: 1.1,
  );
  for (var i = 0; i < 5; i++) {
    final ph = i * 1.7;
    final sparkZ =
        26 + ((f.time * 22 + i * 17) % 34) + 3 * math.sin(f.time * 5 + ph);
    final sparkY = cy + math.sin(f.time * 2.3 + ph) * 18;
    _addSphere(
      items,
      f,
      wd - depth - 10 + math.cos(f.time * 1.9 + ph) * 4,
      sparkY,
      sparkZ,
      1.4,
      const Color(0xFFFFD27A),
      bias: 0.6,
      fog: false,
      minRadiusPx: 0.5,
    );
  }

  // Mantel ornaments: brass candlesticks, a little clock and a vase.
  for (final side in [-1.0, 1.0]) {
    final y = cy + side * 58;
    _addCylinder(
      items,
      f,
      cx: wd - depth - 6,
      cy: y,
      radius: 5,
      radiusTop: 3.4,
      z0: 95,
      z1: 99,
      color: const Color(0xFFB58B3A),
      segments: 10,
      bias: 0.1,
    );
    _addCylinder(
      items,
      f,
      cx: wd - depth - 6,
      cy: y,
      radius: 2.2,
      z0: 99,
      z1: 116,
      color: const Color(0xFFF2E4C4),
      segments: 8,
      bias: 0.1,
    );
    _addSphere(
      items,
      f,
      wd - depth - 6,
      y,
      120,
      2.6,
      const Color(0xFFFFD98A),
      bias: 0.12,
      fog: false,
      highlight: 0.9,
    );
    _addGlow(
      items,
      f,
      wd - depth - 8,
      y,
      120,
      20,
      _withAlpha(const Color(0xFFFFC66A), 0.24),
      bias: 0.5,
      sortDepth: wallDepth,
    );
  }
  // Little mantel clock.
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(wd - depth - 4, cy), width: 14, height: 26),
    95,
    117,
    const Color(0xFF6B4527),
    topColor: const Color(0xFF8A5C36),
    cornice: const Color(0xFFB58B3A),
    corniceH: 3,
    depthBias: 0.1,
  );
  _addDisc3D(
    items,
    f,
    center: (wd - depth - 11.4, cy, 106),
    ux: 0,
    uy: 1,
    radius: 7.5,
    color: const Color(0xFFF7EBD2),
    segments: 16,
    bias: 0.16,
  );
  _addGlow(
    items,
    f,
    wd - depth - 14,
    cy,
    106,
    26,
    _withAlpha(const Color(0xFFFFE0A0), 0.16),
    bias: 0.5,
    sortDepth: wallDepth,
  );

  // Framed painting on the upper chimney breast.
  final picX = wd - 36 - 0.8;
  _heroQuadX(
    items,
    f,
    picX,
    cy - 36,
    cy + 36,
    104,
    140,
    const Color(0xFF3F2A18),
    wallDepth,
    0.32,
  );
  _heroQuadX(
    items,
    f,
    picX - 0.2,
    cy - 31,
    cy + 31,
    108,
    136,
    const Color(0xFF324B63),
    wallDepth,
    0.34,
  );
  _heroQuadX(
    items,
    f,
    picX - 0.3,
    cy - 28,
    cy + 28,
    108,
    122,
    const Color(0xFF6F8C68),
    wallDepth,
    0.36,
  );
  _addDisc3D(
    items,
    f,
    center: (picX - 0.35, cy + 12, 126),
    ux: 0,
    uy: 1,
    radius: 6,
    color: const Color(0xFFF3C96B),
    segments: 12,
    bias: 0.4,
  );

  // Fire tools leaning beside the hearth.
  final toolX = wd - 24 - 2;
  _addLineBatch3D(
    items,
    f,
    [
      ((toolX, cy + halfY + 16, 0), (toolX, cy + halfY + 20, 46)),
      ((toolX, cy + halfY + 22, 0), (toolX, cy + halfY + 18, 44)),
    ],
    color: const Color(0xFF3B3530),
    widthWorld: 1.8,
    minPx: 1.2,
    maxPx: 3.5,
    sortDepth: f.cam.depthOf(toolX, cy + halfY + 18),
    bias: 0.2,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(wd - 40, cy + halfY + 10, wd - 24, cy + halfY + 30),
    0,
    5,
    const Color(0xFF403A34),
    depthBias: 0.05,
  );
}

// --- School: trophy cabinet -------------------------------------------------

void _heroTrophy(
  List<_Item> items,
  _Frame f,
  double x,
  double cy,
  double zBase,
  double s,
  double depth,
  Color gold,
  double bias,
) {
  final dark = _tone(gold, -0.32);
  final light = _mix(gold, Colors.white, 0.5);
  // Plinth.
  _heroPolyX(
    items,
    f,
    x,
    [
      (cy - s * 0.28, zBase),
      (cy + s * 0.28, zBase),
      (cy + s * 0.28, zBase + s * 0.14),
      (cy - s * 0.28, zBase + s * 0.14),
    ],
    dark,
    depth,
    bias,
  );
  // Stem.
  _heroPolyX(
    items,
    f,
    x,
    [
      (cy - s * 0.07, zBase + s * 0.14),
      (cy + s * 0.07, zBase + s * 0.14),
      (cy + s * 0.09, zBase + s * 0.36),
      (cy - s * 0.09, zBase + s * 0.36),
    ],
    gold,
    depth,
    bias + 0.005,
  );
  // Cup.
  _heroPolyX(
    items,
    f,
    x,
    [
      (cy - s * 0.11, zBase + s * 0.36),
      (cy + s * 0.11, zBase + s * 0.36),
      (cy + s * 0.34, zBase + s * 0.66),
      (cy + s * 0.30, zBase + s * 0.74),
      (cy - s * 0.30, zBase + s * 0.74),
      (cy - s * 0.34, zBase + s * 0.66),
    ],
    gold,
    depth,
    bias + 0.01,
  );
  // Handles.
  for (final side in [-1.0, 1.0]) {
    _heroPolyX(
      items,
      f,
      x,
      [
        (cy + side * s * 0.32, zBase + s * 0.68),
        (cy + side * s * 0.5, zBase + s * 0.66),
        (cy + side * s * 0.46, zBase + s * 0.46),
        (cy + side * s * 0.27, zBase + s * 0.46),
      ],
      dark,
      depth,
      bias + 0.008,
    );
    _heroPolyX(
      items,
      f,
      x,
      [
        (cy + side * s * 0.34, zBase + s * 0.64),
        (cy + side * s * 0.44, zBase + s * 0.62),
        (cy + side * s * 0.41, zBase + s * 0.5),
        (cy + side * s * 0.3, zBase + s * 0.5),
      ],
      gold,
      depth,
      bias + 0.012,
    );
  }
  // Highlight.
  _heroPolyX(
    items,
    f,
    x,
    [
      (cy - s * 0.21, zBase + s * 0.57),
      (cy - s * 0.13, zBase + s * 0.57),
      (cy - s * 0.09, zBase + s * 0.7),
      (cy - s * 0.19, zBase + s * 0.7),
    ],
    light,
    depth,
    bias + 0.016,
  );
}

void _heroSchoolTrophies(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const thick = InteriorWorld.wallThickness;
  const cy = 538.0;
  const halfY = 68.0;
  const frontX = thick + 36;
  const oak = Color(0xFF8B5A2B);
  const oakDark = Color(0xFF5A3818);
  final depth = f.cam.depthOf(frontX, cy);

  // Cabinet body built against the left wall.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(thick, cy - halfY, frontX, cy + halfY),
    0,
    120,
    oak,
    finish: _WallFinish.wood,
    plinth: oakDark,
    plinthH: 12,
    cornice: _tone(oak, 0.24),
    corniceH: 6,
    depthBias: 0.03,
  );
  // Glass face.
  final glassX = frontX + 0.6;
  _heroQuadX(
    items,
    f,
    glassX,
    cy - halfY + 8,
    cy + halfY - 8,
    18,
    106,
    const Color(0xFF17243A),
    depth,
    0.32,
  );
  _heroQuadX(
    items,
    f,
    glassX - 0.3,
    cy - halfY + 10,
    cy + halfY - 10,
    80,
    104,
    const Color(0xFF223757),
    depth,
    0.34,
  );
  // Glass reflection streaks.
  _heroPolyX(
    items,
    f,
    glassX - 0.2,
    [
      (cy - halfY + 18, 20),
      (cy - halfY + 30, 20),
      (cy - halfY + 76, 104),
      (cy - halfY + 64, 104),
    ],
    const Color(0x22FFFFFF),
    depth,
    0.4,
  );
  _heroPolyX(
    items,
    f,
    glassX - 0.2,
    [
      (cy - halfY + 42, 20),
      (cy - halfY + 47, 20),
      (cy - halfY + 93, 104),
      (cy - halfY + 88, 104),
    ],
    const Color(0x16FFFFFF),
    depth,
    0.4,
  );

  // Shelves inside the cabinet.
  const shelfZ = [16.0, 46.0, 76.0];
  for (final z in shelfZ) {
    _heroQuadX(
      items,
      f,
      glassX - 0.5,
      cy - halfY + 8,
      cy + halfY - 8,
      z,
      z + 3.5,
      const Color(0xFFC89B5E),
      depth,
      0.38,
    );
  }

  // Golden trophies on the shelves.
  const gold = Color(0xFFE8C15A);
  _heroTrophy(items, f, glassX - 0.9, cy - 36, 49.5, 27, depth, gold, 0.42);
  _heroTrophy(items, f, glassX - 0.9, cy + 4, 49.5, 31, depth, gold, 0.42);
  _heroTrophy(
    items,
    f,
    glassX - 0.9,
    cy + 42,
    49.5,
    25,
    depth,
    _mix(gold, const Color(0xFFC0C7CF), 0.45),
    0.42,
  );
  _heroTrophy(items, f, glassX - 0.9, cy - 22, 19.5, 24, depth, gold, 0.42);
  _heroTrophy(
    items,
    f,
    glassX - 0.9,
    cy + 30,
    19.5,
    22,
    depth,
    _mix(gold, const Color(0xFFC0C7CF), 0.3),
    0.42,
  );
  _heroTrophy(items, f, glassX - 0.9, cy - 38, 79.5, 22, depth, gold, 0.42);
  // Participation ribbons / plaques on the top shelf.
  for (var i = 0; i < 3; i++) {
    final py = cy + 2 + i * 22;
    _heroQuadX(
      items,
      f,
      glassX - 0.9,
      py,
      py + 14,
      80,
      99,
      const Color(0xFFB8453A),
      depth,
      0.42,
    );
    _addDisc3D(
      items,
      f,
      center: (glassX - 1.0, py + 7, 96),
      ux: 0,
      uy: 1,
      radius: 4.5,
      color: gold,
      segments: 10,
      bias: 0.47,
    );
  }
  // Little brass nameplate under the cabinet.
  _heroQuadX(
    items,
    f,
    frontX + 0.8,
    cy - 28,
    cy + 28,
    116,
    122,
    const Color(0xFFC9A24B),
    depth,
    0.36,
  );

  // Soft glow so the gold catches the eye.
  _addGlow(
    items,
    f,
    frontX + 5,
    cy,
    66,
    56,
    _withAlpha(gold, f.lampsOn ? 0.2 : 0.1),
    bias: 0.5,
    sortDepth: depth,
  );
}

// --- Plaza: Victorian bandstand ---------------------------------------------

void _heroPlazaBandstand(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const cx = 1300.0;
  const cy = 185.0;
  const radius = 64.0;
  const cream = Color(0xFFF3EAD6);
  const teal = Color(0xFF2F5D62);
  final near = f.cam.depthOf(cx, cy) < 750;

  // Stone base and timber deck.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: radius + 12,
    z0: 0,
    z1: 10,
    color: const Color(0xFFD6CCB8),
    topColor: const Color(0xFFE7DFCC),
    segments: 16,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: radius,
    z0: 10,
    z1: 21,
    color: const Color(0xFFB98A54),
    topColor: const Color(0xFFD4A66C),
    segments: 16,
  );
  // Entry steps on the south side.
  for (var i = 0; i < 3; i++) {
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(
        center: Offset(cx, cy + radius + 16 + i * 9),
        width: 62 - i * 4,
        height: 18,
      ),
      0,
      15 - i * 4,
      const Color(0xFFD6CCB8),
      topColor: const Color(0xFFE7DFCC),
      depthBias: 0.04,
    );
  }

  // Eight turned posts with cornice caps.
  const posts = 8;
  final postR = radius - 7;
  for (var i = 0; i < posts; i++) {
    final a = i * 2 * math.pi / posts + math.pi / posts;
    final px = cx + math.cos(a) * postR;
    final py = cy + math.sin(a) * postR;
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(center: Offset(px, py), width: 8.5, height: 8.5),
      21,
      118,
      cream,
      topColor: _tone(cream, 0.12),
      plinth: teal,
      plinthH: 7,
      cornice: teal,
      corniceH: 5,
      drawTop: false,
      depthBias: 0.05,
    );
  }

  // Decorative railings between the posts, leaving the south bay open.
  const railC = Color(0xFFE7DCC4);
  for (var i = 0; i < posts; i++) {
    final a0 = i * 2 * math.pi / posts + math.pi / posts;
    final a1 = (i + 1) * 2 * math.pi / posts + math.pi / posts;
    final am = (a0 + a1) / 2;
    if (math.sin(am) > 0.82 && math.cos(am).abs() < 0.6) continue;
    final x0 = cx + math.cos(a0) * postR;
    final y0 = cy + math.sin(a0) * postR;
    final x1 = cx + math.cos(a1) * postR;
    final y1 = cy + math.sin(a1) * postR;
    final len = math.sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0));
    final l = _Local(
      (x0 + x1) / 2,
      (y0 + y1) / 2,
      (x1 - x0) / len,
      (y1 - y0) / len,
    );
    _addOrientedBox(
      items,
      f,
      l,
      s0: -len / 2,
      s1: len / 2,
      t0: -1.8,
      t1: 1.8,
      z0: 56,
      z1: 60,
      color: railC,
      topColor: _tone(railC, 0.12),
      depthBias: 0.04,
    );
    if (near) {
      for (var k = 1; k < 5; k++) {
        final bx = x0 + (x1 - x0) * k / 5;
        final by = y0 + (y1 - y0) * k / 5;
        _addRectBlock(
          items,
          f,
          Rect.fromCenter(center: Offset(bx, by), width: 2.4, height: 2.4),
          21,
          56,
          _tone(railC, -0.1),
          drawTop: false,
        );
      }
    }
  }

  // Entablature band under the roof.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: radius + 3,
    z0: 112,
    z1: 121,
    color: cream,
    topColor: _tone(cream, 0.1),
    segments: 16,
    drawTop: false,
    bias: 0.02,
  );

  // Conical copper roof, finial and flag.
  _heroCone(
    items,
    f,
    cx,
    cy,
    radius + 16,
    121,
    186,
    teal,
    segments: 8,
    phase: math.pi / 8,
    bias: 0.06,
  );
  _heroCone(
    items,
    f,
    cx,
    cy,
    13,
    184,
    196,
    const Color(0xFFD9B85C),
    segments: 8,
    phase: math.pi / 8,
    bias: 0.08,
  );
  _addSphere(
    items,
    f,
    cx,
    cy,
    199,
    5.5,
    const Color(0xFFE8C15A),
    bias: 0.2,
    rim: const Color(0xFF8A6A1E),
  );
  // Flagpole and fluttering pennant.
  _addLineBatch3D(
    items,
    f,
    [((cx, cy, 202), (cx, cy, 234))],
    color: const Color(0xFF3C342E),
    widthWorld: 1.6,
    minPx: 1.0,
    maxPx: 2.6,
    sortDepth: f.cam.depthOf(cx, cy),
    bias: 0.25,
  );
  final wave = math.sin(f.time * 3.4) * 4;
  _addWorldPoly(
    items,
    f,
    [
      (cx, cy, 232),
      (cx + 26, cy + wave * 0.4, 226),
      (cx + 25, cy + wave * 0.5, 216),
      (cx, cy, 220),
    ],
    const Color(0xFFD64B4B),
    sortDepth: f.cam.depthOf(cx, cy),
    bias: 0.3,
  );

  // Central lantern hanging under the roof.
  _addLineBatch3D(
    items,
    f,
    [((cx, cy, 160), (cx, cy, 128))],
    color: const Color(0xFF3C342E),
    widthWorld: 1.4,
    minPx: 0.8,
    maxPx: 2.4,
    sortDepth: f.cam.depthOf(cx, cy),
    bias: 0.1,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 10,
    radiusTop: 6,
    z0: 118,
    z1: 129,
    color: const Color(0xFF3C342E),
    topColor: const Color(0xFF3C342E),
    segments: 10,
    bias: 0.1,
  );
  _addSphere(
    items,
    f,
    cx,
    cy,
    121,
    7,
    const Color(0xFFFFE7A8),
    bias: 0.16,
    fog: false,
    highlight: 0.95,
  );
  _addGlow(
    items,
    f,
    cx,
    cy,
    121,
    80,
    _withAlpha(
      const Color(0xFFFFD58A),
      f.lampsOn ? 0.42 + 0.06 * math.sin(f.time * 3.1) : 0.18,
    ),
    bias: 0.7,
    sortDepth: f.cam.depthOf(cx, cy),
  );

  // Music stands and a drum kit hint on the deck.
  _addCylinder(
    items,
    f,
    cx: cx - 16,
    cy: cy - 8,
    radius: 17,
    z0: 21,
    z1: 37,
    color: const Color(0xFFB63B38),
    topColor: const Color(0xFFF3EAD6),
    segments: 12,
    bias: 0.05,
  );
  _addCylinder(
    items,
    f,
    cx: cx + 22,
    cy: cy + 4,
    radius: 12,
    z0: 21,
    z1: 33,
    color: const Color(0xFFB63B38),
    topColor: const Color(0xFFF3EAD6),
    segments: 12,
    bias: 0.05,
  );
  for (final pos in [(-42.0, 4.0), (42.0, 8.0), (4.0, -36.0)]) {
    final mx = cx + pos.$1;
    final my = cy + pos.$2;
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(center: Offset(mx, my), width: 18, height: 3),
      44,
      46.5,
      const Color(0xFF2E2A26),
      topColor: const Color(0xFF4A443C),
      depthBias: 0.05,
    );
    _addLineBatch3D(
      items,
      f,
      [((mx, my, 21), (mx, my, 44))],
      color: const Color(0xFF2E2A26),
      widthWorld: 1.6,
      minPx: 1.0,
      maxPx: 2.6,
      sortDepth: f.cam.depthOf(mx, my),
      bias: 0.06,
    );
  }
}

// --- Church: stained-glass rose window --------------------------------------

void _heroChurchRoseWindow(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const thick = InteriorWorld.wallThickness;
  final cx = layout.width / 2;
  const cz = 100.0;
  final wallDepth = _mountedWallDepth(f, cx - 51, thick, cx + 51, thick);
  final pulse = 0.85 + 0.15 * math.sin(f.time * 2.1);

  // Stone surround and dark leading disc.
  _addDisc3D(
    items,
    f,
    center: (cx, thick + 1.2, cz),
    ux: 1,
    uy: 0,
    radius: 51,
    color: const Color(0xFF6E6480),
    segments: 28,
    bias: 0.3,
    sortDepth: wallDepth,
  );
  _addDisc3D(
    items,
    f,
    center: (cx, thick + 1.8, cz),
    ux: 1,
    uy: 0,
    radius: 47,
    color: const Color(0xFF2A2433),
    segments: 28,
    bias: 0.34,
    sortDepth: wallDepth,
  );

  // Twelve jewel-toned petals arranged around the medallion.
  const jewels = [
    Color(0xFFB8405A),
    Color(0xFFE0B23E),
    Color(0xFF3F7FBF),
    Color(0xFF4E9A5C),
    Color(0xFF8E5BB5),
    Color(0xFFD97A2B),
  ];
  const petals = 12;
  for (var i = 0; i < petals; i++) {
    final a0 = i * 2 * math.pi / petals + 0.09;
    final a1 = (i + 1) * 2 * math.pi / petals - 0.09;
    const r0 = 17.0;
    const r1 = 44.5;
    const rm = 32.0;
    final c = jewels[i % jewels.length];
    final cLight = _mix(c, Colors.white, 0.35);
    _addWorldPoly(
      items,
      f,
      [
        (cx + math.cos(a0) * r0, thick + 2.4, cz + math.sin(a0) * r0),
        (cx + math.cos(a0) * rm, thick + 2.4, cz + math.sin(a0) * rm),
        (cx + math.cos(a1) * rm, thick + 2.4, cz + math.sin(a1) * rm),
        (cx + math.cos(a1) * r0, thick + 2.4, cz + math.sin(a1) * r0),
      ],
      _mix(c, Colors.black, 0.18),
      sortDepth: wallDepth,
      bias: 0.36 + i * 0.0006,
      fog: false,
    );
    _addWorldPoly(
      items,
      f,
      [
        (cx + math.cos(a0) * rm, thick + 2.5, cz + math.sin(a0) * rm),
        (cx + math.cos(a0) * r1, thick + 2.5, cz + math.sin(a0) * r1),
        (cx + math.cos(a1) * r1, thick + 2.5, cz + math.sin(a1) * r1),
        (cx + math.cos(a1) * rm, thick + 2.5, cz + math.sin(a1) * rm),
      ],
      cLight,
      sortDepth: wallDepth,
      bias: 0.36 + i * 0.0006,
      fog: false,
    );
    // Small gold bead at the outer tip of each petal.
    final am = (a0 + a1) / 2;
    _addDisc3D(
      items,
      f,
      center: (cx + math.cos(am) * 40.5, thick + 2.7, cz + math.sin(am) * 40.5),
      ux: 1,
      uy: 0,
      radius: 2.6,
      color: const Color(0xFFF3D37A),
      segments: 8,
      bias: 0.44,
      sortDepth: wallDepth,
      fog: false,
    );
  }

  // Leading spokes.
  final spokes = <(_P3, _P3)>[];
  for (var i = 0; i < petals; i++) {
    final a = i * 2 * math.pi / petals;
    spokes.add((
      (cx + math.cos(a) * 15.5, thick + 2.8, cz + math.sin(a) * 15.5),
      (cx + math.cos(a) * 46.5, thick + 2.8, cz + math.sin(a) * 46.5),
    ));
  }
  _addLineBatch3D(
    items,
    f,
    spokes,
    color: const Color(0xFF241E2C),
    widthWorld: 2.6,
    minPx: 1.2,
    maxPx: 5.5,
    sortDepth: wallDepth,
    bias: 0.5,
  );

  // Central medallion with a glowing cross.
  _addDisc3D(
    items,
    f,
    center: (cx, thick + 2.9, cz),
    ux: 1,
    uy: 0,
    radius: 16.5,
    color: const Color(0xFF241E2C),
    segments: 20,
    bias: 0.42,
    sortDepth: wallDepth,
    fog: false,
  );
  _addDisc3D(
    items,
    f,
    center: (cx, thick + 3.1, cz),
    ux: 1,
    uy: 0,
    radius: 13.5,
    color: const Color(0xFFB8405A),
    segments: 20,
    bias: 0.44,
    sortDepth: wallDepth,
    fog: false,
  );
  _heroPolyY(
    items,
    f,
    thick + 3.3,
    [
      (cx - 3, cz - 11),
      (cx + 3, cz - 11),
      (cx + 3, cz - 3),
      (cx + 10, cz - 3),
      (cx + 10, cz + 3),
      (cx + 3, cz + 3),
      (cx + 3, cz + 11),
      (cx - 3, cz + 11),
      (cx - 3, cz + 3),
      (cx - 10, cz + 3),
      (cx - 10, cz - 3),
      (cx - 3, cz - 3),
    ],
    const Color(0xFFF6D57C),
    wallDepth,
    0.48,
    fog: false,
  );

  // Soft coloured light spilling into the nave.
  _addGlow(
    items,
    f,
    cx,
    thick + 8,
    cz,
    98,
    _withAlpha(const Color(0xFFFFD98C), 0.18 * pulse),
    bias: 0.56,
    sortDepth: wallDepth,
  );
  _addGlow(
    items,
    f,
    cx,
    thick + 10,
    cz,
    58,
    _withAlpha(const Color(0xFF9EB8FF), 0.14 * pulse),
    bias: 0.58,
    sortDepth: wallDepth,
  );
}

// --- Park: rustic gazebo ----------------------------------------------------

void _heroParkGazebo(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const cx = 1300.0;
  const cy = 555.0;
  const radius = 60.0;
  const wood = Color(0xFF8A623C);
  const woodLight = Color(0xFFB08656);
  const roofC = Color(0xFF4F6B43);

  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: radius + 10,
    z0: 0,
    z1: 8,
    color: const Color(0xFFBFB39A),
    topColor: const Color(0xFFD3C8B2),
    segments: 14,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: radius,
    z0: 8,
    z1: 17,
    color: wood,
    topColor: woodLight,
    segments: 14,
  );
  // Short steps on the south side.
  for (var i = 0; i < 2; i++) {
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(
        center: Offset(cx, cy + radius + 12 + i * 8),
        width: 54 - i * 4,
        height: 14,
      ),
      0,
      12 - i * 4,
      const Color(0xFFBFB39A),
      topColor: const Color(0xFFD3C8B2),
    );
  }

  const posts = 8;
  final postR = radius - 6;
  for (var i = 0; i < posts; i++) {
    final a = i * 2 * math.pi / posts + math.pi / posts;
    final px = cx + math.cos(a) * postR;
    final py = cy + math.sin(a) * postR;
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(center: Offset(px, py), width: 7.5, height: 7.5),
      17,
      104,
      wood,
      topColor: _tone(wood, 0.12),
      plinth: const Color(0xFF5C4128),
      plinthH: 6,
      cornice: woodLight,
      corniceH: 4,
      drawTop: false,
      depthBias: 0.04,
    );
  }
  // Low timber railings, leaving the south entrance open.
  for (var i = 0; i < posts; i++) {
    final a0 = i * 2 * math.pi / posts + math.pi / posts;
    final a1 = (i + 1) * 2 * math.pi / posts + math.pi / posts;
    final am = (a0 + a1) / 2;
    if (math.sin(am) > 0.82 && math.cos(am).abs() < 0.6) continue;
    final x0 = cx + math.cos(a0) * postR;
    final y0 = cy + math.sin(a0) * postR;
    final x1 = cx + math.cos(a1) * postR;
    final y1 = cy + math.sin(a1) * postR;
    final len = math.sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0));
    final l = _Local(
      (x0 + x1) / 2,
      (y0 + y1) / 2,
      (x1 - x0) / len,
      (y1 - y0) / len,
    );
    for (final z in [42.0, 56.0]) {
      _addOrientedBox(
        items,
        f,
        l,
        s0: -len / 2,
        s1: len / 2,
        t0: -1.8,
        t1: 1.8,
        z0: z,
        z1: z + 4,
        color: woodLight,
        topColor: _tone(woodLight, 0.14),
        depthBias: 0.03,
      );
    }
  }
  // Fascia ring, shingled roof and finial.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: radius + 5,
    z0: 98,
    z1: 106,
    color: woodLight,
    topColor: wood,
    segments: 14,
    drawTop: false,
    bias: 0.02,
  );
  _heroCone(
    items,
    f,
    cx,
    cy,
    radius + 18,
    105,
    164,
    roofC,
    segments: 12,
    phase: math.pi / 12,
    bias: 0.06,
    scallop: true,
  );
  _addSphere(
    items,
    f,
    cx,
    cy,
    167,
    5,
    const Color(0xFFD9B85C),
    bias: 0.18,
    rim: const Color(0xFF8A6A1E),
  );

  // Hanging lantern under the roof.
  _addLineBatch3D(
    items,
    f,
    [((cx, cy, 148), (cx, cy, 118))],
    color: const Color(0xFF3C342E),
    widthWorld: 1.4,
    minPx: 0.8,
    maxPx: 2.2,
    sortDepth: f.cam.depthOf(cx, cy),
    bias: 0.1,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 8,
    radiusTop: 5,
    z0: 110,
    z1: 119,
    color: const Color(0xFF3C342E),
    topColor: const Color(0xFF3C342E),
    segments: 10,
    bias: 0.1,
  );
  _addSphere(
    items,
    f,
    cx,
    cy,
    113,
    6,
    const Color(0xFFFFE7A8),
    bias: 0.15,
    fog: false,
    highlight: 0.95,
  );
  _addGlow(
    items,
    f,
    cx,
    cy,
    113,
    72,
    _withAlpha(
      const Color(0xFFFFD58A),
      f.lampsOn ? 0.4 + 0.05 * math.sin(f.time * 2.8 + 1) : 0.16,
    ),
    bias: 0.66,
    sortDepth: f.cam.depthOf(cx, cy),
  );

  // Flower boxes on a couple of posts.
  for (final a in [
    math.pi * 0.25,
    math.pi * 0.75,
    math.pi * 1.25,
    math.pi * 1.75,
  ]) {
    final px = cx + math.cos(a) * (postR - 9);
    final py = cy + math.sin(a) * (postR - 9);
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(center: Offset(px, py), width: 22, height: 8),
      34,
      41,
      wood,
      topColor: const Color(0xFF5C4128),
      depthBias: 0.06,
    );
    for (var k = 0; k < 4; k++) {
      _addSphere(
        items,
        f,
        px - 7 + k * 4.6,
        py,
        43 + (k.isEven ? 2 : 0),
        3.2,
        k.isEven ? const Color(0xFFE4677A) : const Color(0xFF6FAE58),
        bias: 0.1,
        minRadiusPx: 0.5,
      );
    }
  }
}

// --- Workplace: copper espresso machine + steam -----------------------------

void _heroWorkplaceEspresso(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const cx = 800.0;
  const cy = 310.0;
  const copper = Color(0xFFB87333);
  const copperLight = Color(0xFFE0A15E);
  const chrome = Color(0xFFC8CED4);
  const dark = Color(0xFF2B2724);
  const wood = Color(0xFF5B3B22);
  final frontDepth = f.cam.depthOf(cx, 332);

  // Drip tray and main body on the counter.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(cx - 66, cy - 22, cx + 66, cy + 22),
    34,
    38,
    const Color(0xFF3B3A38),
    topColor: const Color(0xFF6B6862),
    cornice: chrome,
    corniceH: 1.5,
    depthBias: 0.06,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(cx - 58, cy - 18, cx + 58, cy + 16),
    38,
    76,
    copper,
    topColor: copperLight,
    cornice: chrome,
    corniceH: 4,
    plinth: _tone(copper, -0.22),
    plinthH: 4,
    depthBias: 0.08,
  );
  // Dark front fascia.
  final fy = cy + 16.4;
  _heroQuadY(items, f, fy, cx - 50, cx + 50, 44, 70, dark, frontDepth, 0.36);
  _heroQuadY(
    items,
    f,
    fy - 0.1,
    cx - 50,
    cx + 50,
    69,
    71,
    copperLight,
    frontDepth,
    0.38,
  );
  // Group heads + portafilter handles.
  for (final gx in [cx - 22, cx + 22]) {
    _addDisc3D(
      items,
      f,
      center: (gx, fy + 0.2, 56),
      ux: 1,
      uy: 0,
      radius: 9,
      color: chrome,
      segments: 14,
      bias: 0.42,
      sortDepth: frontDepth,
    );
    _addDisc3D(
      items,
      f,
      center: (gx, fy + 0.3, 56),
      ux: 1,
      uy: 0,
      radius: 5.5,
      color: const Color(0xFF4A4642),
      segments: 12,
      bias: 0.46,
      sortDepth: frontDepth,
    );
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(gx - 3, fy - 1, gx + 3, fy + 21),
      52,
      56,
      wood,
      topColor: _tone(wood, 0.18),
      depthBias: 0.12,
    );
  }
  // Pressure gauges.
  for (final gx in [cx - 38, cx + 38]) {
    _addDisc3D(
      items,
      f,
      center: (gx, fy + 0.3, 64),
      ux: 1,
      uy: 0,
      radius: 4.5,
      color: const Color(0xFFF3E8CF),
      segments: 12,
      bias: 0.44,
      sortDepth: frontDepth,
    );
    _addLineBatch3D(
      items,
      f,
      [((gx, fy + 0.5, 64), (gx + 2.2, fy + 0.5, 66.4))],
      color: const Color(0xFFB03A2E),
      widthWorld: 1,
      minPx: 1,
      maxPx: 2,
      sortDepth: frontDepth,
      bias: 0.5,
    );
  }
  // Side steam wands.
  final wands = <(_P3, _P3)>[
    ((cx - 60, cy + 12, 66), (cx - 68, cy + 16, 48)),
    ((cx - 68, cy + 16, 48), (cx - 64, cy + 22, 36)),
    ((cx + 60, cy + 12, 66), (cx + 68, cy + 16, 48)),
    ((cx + 68, cy + 16, 48), (cx + 64, cy + 22, 36)),
  ];
  _addLineBatch3D(
    items,
    f,
    wands,
    color: chrome,
    widthWorld: 2.2,
    minPx: 1.2,
    maxPx: 3.4,
    sortDepth: frontDepth,
    bias: 0.4,
  );
  // Warm cup stack on top of the machine.
  for (var i = 0; i < 4; i++) {
    final ux = cx - 36 + i * 24;
    _addCylinder(
      items,
      f,
      cx: ux,
      cy: cy - 4,
      radius: 6,
      radiusTop: 7,
      z0: 80,
      z1: 87,
      color: const Color(0xFFF3EEE2),
      topColor: const Color(0xFF6B4428),
      segments: 10,
      bias: 0.08,
    );
  }
  // Steam wisps curling up from the group heads.
  for (var i = 0; i < 6; i++) {
    final phase = (f.time * 0.36 + i / 6) % 1.0;
    final baseX = i.isEven ? cx - 22 : cx + 22;
    final rx = baseX + math.sin(f.time * 1.4 + i * 2.1) * (6 + phase * 10);
    final ry = cy + 8 + math.cos(f.time * 1.1 + i) * 5;
    final rz = 86 + phase * 46;
    _addSphere(
      items,
      f,
      rx,
      ry,
      rz,
      4 + phase * 8,
      _withAlpha(const Color(0xFFFFFFFF), (0.3 * (1 - phase)).clamp(0.0, 0.3)),
      bias: 0.2,
      fog: false,
      minRadiusPx: 0.5,
      highlight: 0.35,
    );
  }
  _addGlow(
    items,
    f,
    cx,
    cy + 6,
    72,
    62,
    _withAlpha(const Color(0xFFFFC27A), f.lampsOn ? 0.26 : 0.12),
    bias: 0.55,
    sortDepth: frontDepth,
  );
}

// --- Bank: round steel vault door -------------------------------------------

void _heroBankVault(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const cx = 1000.0;
  const thick = InteriorWorld.wallThickness;
  const cz = 78.0;
  final wallDepth = _mountedWallDepth(f, cx - 50, thick, cx + 50, thick);
  const steelDark = Color(0xFF353B42);
  const steel = Color(0xFF8C959D);
  const steelLight = Color(0xFFBCC5CC);
  const gold = Color(0xFFD9B45B);
  final pulse = 0.8 + 0.2 * math.sin(f.time * 1.8);

  // Outer bolted frame.
  _addDisc3D(
    items,
    f,
    center: (cx, thick + 1.4, cz),
    ux: 1,
    uy: 0,
    radius: 50,
    color: steelDark,
    segments: 26,
    bias: 0.3,
    sortDepth: wallDepth,
  );
  _addDisc3D(
    items,
    f,
    center: (cx, thick + 2.0, cz),
    ux: 1,
    uy: 0,
    radius: 45,
    color: steel,
    segments: 26,
    bias: 0.34,
    sortDepth: wallDepth,
  );
  _addDisc3D(
    items,
    f,
    center: (cx, thick + 2.5, cz),
    ux: 1,
    uy: 0,
    radius: 38,
    color: steelLight,
    segments: 24,
    bias: 0.38,
    sortDepth: wallDepth,
  );
  _addDisc3D(
    items,
    f,
    center: (cx, thick + 2.9, cz),
    ux: 1,
    uy: 0,
    radius: 29,
    color: const Color(0xFF6E777E),
    segments: 24,
    bias: 0.4,
    sortDepth: wallDepth,
  );
  _addDisc3D(
    items,
    f,
    center: (cx, thick + 3.3, cz),
    ux: 1,
    uy: 0,
    radius: 22,
    color: gold,
    segments: 22,
    bias: 0.42,
    sortDepth: wallDepth,
  );
  _addDisc3D(
    items,
    f,
    center: (cx, thick + 3.6, cz),
    ux: 1,
    uy: 0,
    radius: 16,
    color: steelDark,
    segments: 20,
    bias: 0.44,
    sortDepth: wallDepth,
  );
  _addDisc3D(
    items,
    f,
    center: (cx, thick + 3.9, cz),
    ux: 1,
    uy: 0,
    radius: 9,
    color: steel,
    segments: 16,
    bias: 0.46,
    sortDepth: wallDepth,
  );

  // Radial reinforcing spokes.
  final spokes = <(_P3, _P3)>[];
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4;
    spokes.add((
      (cx + math.cos(a) * 10, thick + 4.2, cz + math.sin(a) * 10),
      (cx + math.cos(a) * 27.5, thick + 4.2, cz + math.sin(a) * 27.5),
    ));
  }
  _addLineBatch3D(
    items,
    f,
    spokes,
    color: const Color(0xFF262B30),
    widthWorld: 2.8,
    minPx: 1.3,
    maxPx: 5.0,
    sortDepth: wallDepth,
    bias: 0.5,
  );
  // Outer rim bolts.
  for (var i = 0; i < 12; i++) {
    final a = i * math.pi / 6 + 0.12;
    _addDisc3D(
      items,
      f,
      center: (cx + math.cos(a) * 42, thick + 4.0, cz + math.sin(a) * 42),
      ux: 1,
      uy: 0,
      radius: 2.4,
      color: const Color(0xFF2D3238),
      segments: 8,
      bias: 0.5,
      sortDepth: wallDepth,
    );
  }
  // Handwheel: four spokes and a central hub.
  final wheel = <(_P3, _P3)>[];
  for (var i = 0; i < 4; i++) {
    final a = i * math.pi / 4 + 0.4;
    wheel.add((
      (cx - math.cos(a) * 15, thick + 5.0, cz - math.sin(a) * 15),
      (cx + math.cos(a) * 15, thick + 5.0, cz + math.sin(a) * 15),
    ));
  }
  _addLineBatch3D(
    items,
    f,
    wheel,
    color: const Color(0xFFD0D6DB),
    widthWorld: 3.2,
    minPx: 1.5,
    maxPx: 5.2,
    sortDepth: wallDepth,
    bias: 0.54,
  );
  _addSphere(
    items,
    f,
    cx,
    thick + 6.5,
    cz,
    7,
    steelDark,
    bias: 0.58,
    sortDepth: wallDepth,
    rim: steelLight,
  );
  // Hinge blocks flanking the door.
  for (final side in [-1.0, 1.0]) {
    _heroQuadY(
      items,
      f,
      thick + 3.0,
      cx + side * 45 - 4,
      cx + side * 45 + 4,
      cz - 34,
      cz + 34,
      steelDark,
      wallDepth,
      0.35,
    );
  }
  // Hanging "VAULT" lettering above the door.
  _addSignText(
    items,
    f,
    wx: cx,
    wy: thick + 5,
    wz: 139,
    wallDepth: wallDepth,
    text: 'VAULT',
    width: 76,
    height: 11,
    color: const Color(0xFFE7C36A),
  );
  _addGlow(
    items,
    f,
    cx,
    thick + 8,
    cz,
    66,
    _withAlpha(gold, (f.lampsOn ? 0.24 : 0.14) * pulse),
    bias: 0.6,
    sortDepth: wallDepth,
  );
}

// --- Mall: swaying sale banners ---------------------------------------------

void _heroMallBanners(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const bannerY = 470.0;
  const topZ = 146.0;
  const bottomZ = 92.0;
  const width = 58.0;
  const colors = [Color(0xFFD64B5A), Color(0xFF2F7F7A), Color(0xFF3F6BB5)];
  const labels = ['SALE', 'NEW', 'FUN'];
  const centers = [660.0, 800.0, 940.0];
  const gold = Color(0xFFF0D58A);
  for (var i = 0; i < centers.length; i++) {
    final cx = centers[i];
    final depth = f.cam.depthOf(cx, bannerY);
    final phase = i * 1.3;
    final sway = math.sin(f.time * 1.15 + phase) * 7.0;
    final ripple = math.sin(f.time * 1.8 + phase * 0.7) * 3.0;
    final base = colors[i];
    // Hanging rod.
    _addLineBatch3D(
      items,
      f,
      [
        (
          (cx - width / 2 - 8, bannerY, topZ + 3),
          (cx + width / 2 + 8, bannerY, topZ + 3),
        ),
      ],
      color: const Color(0xFF3B3128),
      widthWorld: 2.2,
      minPx: 1.2,
      maxPx: 3.6,
      sortDepth: depth,
      bias: 0.2,
    );
    // Main cloth with a gently rippling hem.
    final hem = 3 * math.sin(f.time * 1.6 + phase);
    _addWorldPoly(
      items,
      f,
      [
        (cx - width / 2, bannerY, topZ),
        (cx + width / 2, bannerY, topZ),
        (cx + width / 2 + sway, bannerY + ripple * 0.4, bottomZ + hem),
        (cx - width / 2 + sway, bannerY + ripple * 0.3, bottomZ - hem * 0.8),
      ],
      base,
      sortDepth: depth,
      bias: 0.22,
    );
    // Contrast border inset.
    _addWorldPoly(
      items,
      f,
      [
        (cx - width / 2 + 5, bannerY + 0.3, topZ - 5),
        (cx + width / 2 - 5, bannerY + 0.3, topZ - 5),
        (
          cx + width / 2 - 5 + sway * 0.85,
          bannerY + 0.3 + ripple * 0.3,
          bottomZ + 5 + hem,
        ),
        (
          cx - width / 2 + 5 + sway * 0.85,
          bannerY + 0.3 + ripple * 0.25,
          bottomZ + 5 - hem * 0.6,
        ),
      ],
      _mix(base, Colors.black, 0.35),
      sortDepth: depth,
      bias: 0.26,
    );
    _addWorldPoly(
      items,
      f,
      [
        (cx - width / 2 + 9, bannerY + 0.5, topZ - 9),
        (cx + width / 2 - 9, bannerY + 0.5, topZ - 9),
        (
          cx + width / 2 - 9 + sway * 0.75,
          bannerY + 0.5 + ripple * 0.24,
          bottomZ + 10 + hem,
        ),
        (
          cx - width / 2 + 9 + sway * 0.75,
          bannerY + 0.5 + ripple * 0.2,
          bottomZ + 10 - hem * 0.5,
        ),
      ],
      base,
      sortDepth: depth,
      bias: 0.28,
    );
    // Gold star emblem.
    final starCx = cx + sway * 0.55;
    _heroPolyY(
      items,
      f,
      bannerY + 0.8,
      _heroStar(starCx, 130, 15, 6.2),
      gold,
      depth,
      0.32,
    );
    _addSignText(
      items,
      f,
      wx: starCx,
      wy: bannerY + 1.2,
      wz: 108,
      wallDepth: depth,
      text: labels[i],
      width: width - 20,
      height: 12,
      color: const Color(0xFFFFF4DC),
    );
    // Soft glow to lift the cloth out of the hall shadows.
    _addGlow(
      items,
      f,
      cx + sway * 0.4,
      bannerY + 2,
      120,
      44,
      _withAlpha(gold, 0.1),
      bias: 0.5,
      sortDepth: depth,
    );
  }
}
// --- Repair shop: engine on a test stand ------------------------------------

void _heroRepairEngine(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const cx = 380.0;
  const cy = 855.0;
  const block = Color(0xFF4C6A80);
  const blockDark = Color(0xFF314657);
  const steel = Color(0xFF8C959D);
  const steelLight = Color(0xFFC3CAD0);
  const accent = Color(0xFFD96A2B);
  const rubber = Color(0xFF232527);
  final frontDepth = f.cam.depthOf(cx, cy + 30);

  // Drip tray on the floor.
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: const Offset(cx, cy), width: 128, height: 78),
    0,
    4,
    const Color(0xFF3A3D40),
    topColor: const Color(0xFF5B5F63),
    cornice: steel,
    corniceH: 1.5,
    depthBias: 0.04,
  );
  // Stand legs and cross member.
  for (final dx in [-44.0, 44.0]) {
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(center: Offset(cx + dx, cy), width: 16, height: 66),
      4,
      42,
      blockDark,
      topColor: _tone(blockDark, 0.18),
      plinth: const Color(0xFF202B35),
      plinthH: 4,
      cornice: steel,
      corniceH: 2,
      depthBias: 0.05,
    );
  }
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: const Offset(cx, cy), width: 96, height: 14),
    16,
    26,
    blockDark,
    topColor: _tone(blockDark, 0.15),
    depthBias: 0.04,
  );
  // Engine block and cylinder head.
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: const Offset(cx, cy), width: 100, height: 58),
    42,
    80,
    block,
    finish: _WallFinish.panels,
    topColor: _tone(block, 0.15),
    plinth: blockDark,
    plinthH: 5,
    cornice: _tone(block, 0.2),
    corniceH: 3,
    depthBias: 0.07,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: const Offset(cx, cy), width: 88, height: 48),
    80,
    92,
    const Color(0xFF7C8A96),
    topColor: const Color(0xFF9BA7B1),
    depthBias: 0.08,
  );
  // Orange valve cover.
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: const Offset(cx, cy), width: 72, height: 38),
    92,
    101,
    accent,
    topColor: _tone(accent, 0.18),
    cornice: _tone(accent, -0.2),
    corniceH: 3,
    depthBias: 0.1,
  );
  for (var i = 0; i < 3; i++) {
    _addCylinder(
      items,
      f,
      cx: cx - 24 + i * 24,
      cy: cy,
      radius: 7,
      radiusTop: 6,
      z0: 101,
      z1: 107,
      color: const Color(0xFF2E3236),
      topColor: steel,
      segments: 10,
      bias: 0.1,
    );
  }
  // Intake filter canister on the right.
  _addCylinder(
    items,
    f,
    cx: cx + 62,
    cy: cy - 2,
    radius: 13,
    radiusTop: 11,
    z0: 56,
    z1: 78,
    color: const Color(0xFF2F3438),
    topColor: steel,
    segments: 12,
    bias: 0.08,
  );
  // Exhaust manifold pipes on the left.
  const exhaust = Color(0xFF5A4A40);
  _addLineBatch3D(
    items,
    f,
    [
      ((cx - 52, cy - 22, 78), (cx - 62, cy - 22, 64)),
      ((cx - 52, cy, 78), (cx - 64, cy, 60)),
      ((cx - 52, cy + 22, 78), (cx - 62, cy + 22, 64)),
      ((cx - 62, cy - 22, 64), (cx - 64, cy, 60)),
      ((cx - 62, cy + 22, 64), (cx - 64, cy, 60)),
      ((cx - 64, cy, 60), (cx - 70, cy, 24)),
    ],
    color: exhaust,
    widthWorld: 3.2,
    minPx: 1.4,
    maxPx: 4.8,
    sortDepth: f.cam.depthOf(cx, cy),
    bias: 0.16,
  );
  // Pulleys and belt on the front face.
  final py = cy + 29.5;
  final pulleys = [
    (cx - 28.0, 58.0, 15.0),
    (cx + 14.0, 69.0, 9.5),
    (cx + 38.0, 63.0, 11.0),
  ];
  for (final (px, pz, pr) in pulleys) {
    _addDisc3D(
      items,
      f,
      center: (px, py + 0.4, pz),
      ux: 1,
      uy: 0,
      radius: pr,
      color: const Color(0xFF484D52),
      segments: 16,
      bias: 0.2,
      sortDepth: frontDepth,
    );
    _addDisc3D(
      items,
      f,
      center: (px, py + 0.8, pz),
      ux: 1,
      uy: 0,
      radius: pr * 0.42,
      color: const Color(0xFFB58B3A),
      segments: 12,
      bias: 0.24,
      sortDepth: frontDepth,
    );
  }
  _addPolyline3D(
    items,
    f,
    [
      (cx - 42, py + 1.0, 55),
      (cx - 30, py + 1.0, 74),
      (cx + 12, py + 1.0, 79),
      (cx + 25, py + 1.0, 74),
      (cx + 48, py + 1.0, 70),
      (cx + 46, py + 1.0, 56),
      (cx + 26, py + 1.0, 54),
      (cx + 12, py + 1.0, 59),
      (cx - 16, py + 1.0, 54),
    ],
    color: rubber,
    widthWorld: 2.4,
    minPx: 1.3,
    maxPx: 3.6,
    sortDepth: frontDepth,
    bias: 0.26,
    closed: true,
  );
  // Spark plug leads.
  final leadColors = [
    const Color(0xFFC94B3F),
    const Color(0xFFE0B23E),
    const Color(0xFF4B7FBF),
  ];
  for (var i = 0; i < 3; i++) {
    final lx = cx - 22 + i * 22;
    _addPolyline3D(
      items,
      f,
      [
        (lx, cy - 8, 106),
        (lx + 6, cy - 16, 112),
        (lx + 12, cy - 28, 104 + i * 2),
        (cx + 34, cy - 28, 90 + i * 3),
      ],
      color: leadColors[i],
      widthWorld: 1.8,
      minPx: 1.1,
      maxPx: 2.6,
      sortDepth: frontDepth,
      bias: 0.18,
    );
  }
  // Front crank hub and brass nameplate.
  _addDisc3D(
    items,
    f,
    center: (cx - 28, py + 1.2, 58),
    ux: 1,
    uy: 0,
    radius: 5.5,
    color: steelLight,
    segments: 12,
    bias: 0.28,
    sortDepth: frontDepth,
  );
  _heroQuadY(
    items,
    f,
    py + 0.2,
    cx + 16,
    cx + 34,
    44,
    48,
    const Color(0xFFD9B45B),
    frontDepth,
    0.18,
  );
  // Small oil spot under the drip tray.
  _addGroundDisc(
    items,
    f,
    cx: cx + 6,
    cy: cy + 18,
    radius: 26,
    z: 0.6,
    color: const Color(0x55201C19),
    segments: 14,
    bias: 0.1,
    squashY: 0.6,
  );
}

// --- Bookstore: armchair reading nook ---------------------------------------

void _heroBookstoreNook(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const cx = 1462.0;
  const cy = 606.0;
  const fabric = Color(0xFF7A3F4E);
  const fabricLight = Color(0xFF9A5A6C);
  const fabricDark = Color(0xFF5E2E3C);
  const wood = Color(0xFF5A3A22);
  const brass = Color(0xFFB08A3E);
  const lampShade = Color(0xFFEACB8C);

  // Oval reading rug.
  _addGroundDisc(
    items,
    f,
    cx: cx - 4,
    cy: cy + 8,
    radius: 88,
    z: 0.5,
    color: const Color(0xFF6E3B2E),
    segments: 24,
    bias: 0.1,
    squashY: 0.85,
  );
  _addGroundDisc(
    items,
    f,
    cx: cx - 4,
    cy: cy + 8,
    radius: 68,
    z: 0.8,
    color: const Color(0xFF8A4C3A),
    segments: 24,
    bias: 0.12,
    squashY: 0.85,
  );

  // Armchair facing the aisle (south).
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(cx - 42, cy - 40, cx + 42, cy + 32),
    4,
    12,
    wood,
    plinth: const Color(0xFF3A2414),
    plinthH: 6,
    depthBias: 0.04,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(cx - 40, cy - 38, cx + 40, cy + 34),
    12,
    30,
    fabric,
    topColor: fabricLight,
    cornice: fabricDark,
    corniceH: 4,
    depthBias: 0.06,
  );
  // Seat cushion.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(cx - 32, cy - 6, cx + 32, cy + 32),
    30,
    38,
    fabricLight,
    topColor: _mix(fabricLight, Colors.white, 0.1),
    cornice: fabric,
    corniceH: 3,
    depthBias: 0.08,
  );
  // Backrest.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(cx - 42, cy - 48, cx + 42, cy - 24),
    20,
    76,
    fabric,
    topColor: _tone(fabric, 0.1),
    cornice: fabricDark,
    corniceH: 5,
    plinth: fabricDark,
    plinthH: 5,
    depthBias: 0.05,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(cx - 36, cy - 42, cx + 36, cy - 27),
    76,
    82,
    fabricLight,
    topColor: _mix(fabricLight, Colors.white, 0.12),
    depthBias: 0.06,
  );
  // Button tufting on the backrest front.
  final backDepth = f.cam.depthOf(cx, cy - 24);
  for (var r = 0; r < 2; r++) {
    for (var c = 0; c < 3; c++) {
      _addDisc3D(
        items,
        f,
        center: (cx - 22 + c * 22, cy - 23.6, 46 + r * 18),
        ux: 1,
        uy: 0,
        radius: 2.4,
        color: fabricDark,
        segments: 8,
        bias: 0.34,
        sortDepth: backDepth,
      );
    }
  }
  // Rolled armrests.
  for (final side in [-1.0, 1.0]) {
    final ax = cx + side * 48;
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(center: Offset(ax, cy - 2), width: 16, height: 68),
      22,
      58,
      fabric,
      topColor: fabricLight,
      cornice: fabricDark,
      corniceH: 4,
      plinth: wood,
      plinthH: 8,
      depthBias: 0.08,
    );
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(center: Offset(ax, cy - 2), width: 12, height: 60),
      58,
      63,
      fabricLight,
      topColor: _mix(fabricLight, Colors.white, 0.12),
      depthBias: 0.09,
    );
  }
  // Throw pillow.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(cx - 26, cy - 22, cx - 2, cy - 2),
    38,
    56,
    const Color(0xFFD8B25A),
    topColor: const Color(0xFFEACB7A),
    cornice: const Color(0xFF9A7A32),
    corniceH: 3,
    depthBias: 0.1,
  );

  // Floor lamp behind the chair.
  const lx = 1546.0;
  const ly = 548.0;
  _addCylinder(
    items,
    f,
    cx: lx,
    cy: ly,
    radius: 15,
    radiusTop: 12,
    z0: 0,
    z1: 3.5,
    color: brass,
    topColor: _tone(brass, 0.2),
    segments: 14,
  );
  _addLineBatch3D(
    items,
    f,
    [((lx, ly, 3), (lx, ly, 128))],
    color: brass,
    widthWorld: 2.4,
    minPx: 1.2,
    maxPx: 3.4,
    sortDepth: f.cam.depthOf(lx, ly),
    bias: 0.15,
  );
  _addCylinder(
    items,
    f,
    cx: lx,
    cy: ly,
    radius: 24,
    radiusTop: 13,
    z0: 110,
    z1: 134,
    color: lampShade,
    topColor: const Color(0xFF8A6A3A),
    segments: 14,
    bias: 0.08,
  );
  _addSphere(
    items,
    f,
    lx,
    ly,
    113,
    6.5,
    const Color(0xFFFFF0C0),
    bias: 0.12,
    fog: false,
    highlight: 0.95,
  );
  _addGlow(
    items,
    f,
    lx,
    ly,
    116,
    74,
    _withAlpha(
      const Color(0xFFFFD58A),
      f.lampsOn ? 0.42 + 0.04 * math.sin(f.time * 2.2) : 0.16,
    ),
    bias: 0.6,
    sortDepth: f.cam.depthOf(lx, ly),
  );

  // Side table with stacked books and a mug.
  const tx = 1532.0;
  const ty = 640.0;
  _addCylinder(
    items,
    f,
    cx: tx,
    cy: ty,
    radius: 5,
    radiusTop: 4,
    z0: 0,
    z1: 39,
    color: wood,
    topColor: wood,
    segments: 10,
  );
  _addCylinder(
    items,
    f,
    cx: tx,
    cy: ty,
    radius: 21,
    radiusTop: 21,
    z0: 39,
    z1: 44,
    color: wood,
    topColor: const Color(0xFF7C5232),
    segments: 16,
    bias: 0.05,
  );
  const bookColors = [Color(0xFF3F6B9A), Color(0xFF9A3F4E), Color(0xFFE0B44A)];
  for (var i = 0; i < 3; i++) {
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(
        center: Offset(tx - 2 + i * 0.8, ty - 2),
        width: 27 - i * 3,
        height: 20 - i * 2,
      ),
      44 + i * 3.6,
      47 + i * 3.6,
      bookColors[i],
      topColor: _mix(bookColors[i], Colors.white, 0.2),
      depthBias: 0.06,
    );
  }
  _addCylinder(
    items,
    f,
    cx: tx + 9,
    cy: ty + 11,
    radius: 4.6,
    radiusTop: 5.4,
    z0: 44,
    z1: 52,
    color: const Color(0xFFF0E8D8),
    topColor: const Color(0xFF5A3A22),
    segments: 10,
    bias: 0.06,
  );

  // A couple of books stacked on the floor by the chair.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(cx - 74, cy + 2, cx - 46, cy + 26),
    0.5,
    6,
    const Color(0xFF3F6B9A),
    topColor: const Color(0xFF5C86B4),
    depthBias: 0.06,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(cx - 72, cy + 5, cx - 49, cy + 25),
    6,
    11,
    const Color(0xFFC26A3A),
    topColor: const Color(0xFFDA8654),
    depthBias: 0.07,
  );
}

// --- Supermarket: tiered produce pyramid ------------------------------------

void _heroProducePyramid(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const cx = 680.0;
  const frontY = 560.0;
  const crate = Color(0xFFB4854A);
  const crateLight = Color(0xFFD3A56A);
  const crateDark = Color(0xFF7A562C);
  final frontDepth = f.cam.depthOf(cx, frontY);

  // Three stepped wooden crates.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(595, 440, 765, 560),
    0,
    24,
    crate,
    finish: _WallFinish.wood,
    topColor: crateLight,
    plinth: crateDark,
    plinthH: 5,
    cornice: crateLight,
    corniceH: 3,
    depthBias: 0.04,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(612, 452, 748, 548),
    24,
    48,
    _tone(crate, 0.04),
    finish: _WallFinish.wood,
    topColor: crateLight,
    plinth: crateDark,
    plinthH: 4,
    cornice: crateLight,
    corniceH: 3,
    depthBias: 0.05,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(629, 463, 731, 537),
    48,
    70,
    _tone(crate, -0.04),
    finish: _WallFinish.wood,
    topColor: crateLight,
    plinth: crateDark,
    plinthH: 4,
    cornice: crateLight,
    corniceH: 3,
    depthBias: 0.06,
  );

  // Green "FRESH" board on the front of the base crate.
  _heroQuadY(
    items,
    f,
    frontY + 0.6,
    cx - 56,
    cx + 56,
    8,
    21,
    const Color(0xFF2F6B4F),
    frontDepth,
    0.4,
  );
  _addSignText(
    items,
    f,
    wx: cx,
    wy: frontY + 1.4,
    wz: 14.5,
    wallDepth: frontDepth - 0.12,
    text: 'FRESH',
    width: 96,
    height: 12,
    color: const Color(0xFFFFF6DC),
  );

  const apple = Color(0xFFD6403A);
  const orange = Color(0xFFF08A24);
  const lemon = Color(0xFFF2D23C);
  const lime = Color(0xFF7DBB42);
  const grape = Color(0xFF7B4FA3);
  const tomato = Color(0xFFE0523A);
  const melon = Color(0xFF4E8B57);
  const peach = Color(0xFFF2A264);

  void pileRow(
    double y,
    double x0,
    double x1,
    double z,
    double step,
    Color Function(int) colorAt,
  ) {
    var i = 0;
    for (var x = x0; x <= x1 + 0.01; x += step, i++) {
      _addSphere(
        items,
        f,
        x,
        y,
        z + 1.5 * (i.isEven ? 1 : 0),
        6.6,
        colorAt(i),
        bias: 0.12,
        minRadiusPx: 0.5,
      );
    }
  }

  void pileCol(
    double x,
    double y0,
    double y1,
    double z,
    double step,
    Color Function(int) colorAt,
  ) {
    var i = 0;
    for (var y = y0; y <= y1 + 0.01; y += step, i++) {
      _addSphere(
        items,
        f,
        x,
        y,
        z + 1.5 * (i.isEven ? 1 : 0),
        6.6,
        colorAt(i),
        bias: 0.12,
        minRadiusPx: 0.5,
      );
    }
  }

  // Bottom tier rim: front tomatoes, back apples, sides limes.
  pileRow(553.5, 604, 756, 29, 21, (i) => i.isEven ? tomato : orange);
  pileRow(446.5, 604, 756, 29, 21, (i) => i.isEven ? apple : peach);
  pileCol(603, 458, 542, 29, 21, (i) => i.isEven ? lime : lemon);
  pileCol(757, 458, 542, 29, 21, (i) => i.isEven ? lime : grape);

  // Middle tier rim.
  pileRow(541.5, 622, 738, 53, 22, (i) => i.isEven ? orange : tomato);
  pileRow(458.5, 622, 738, 53, 22, (i) => i.isEven ? apple : lemon);
  pileCol(621, 470, 530, 53, 22, (i) => i.isEven ? melon : lime);
  pileCol(739, 470, 530, 53, 22, (i) => i.isEven ? grape : peach);

  // Top tier full of clustered produce.
  final tops = [
    [apple, apple, orange, peach],
    [apple, orange, orange, lemon],
    [melon, lime, lemon, lemon],
    [melon, lime, grape, grape],
  ];
  for (var r = 0; r < 4; r++) {
    for (var c = 0; c < 4; c++) {
      final px = 641.0 + c * 21.5 + (r.isOdd ? 2 : 0);
      final py = 468.0 + r * 17;
      _addSphere(
        items,
        f,
        px,
        py,
        76.5 + ((r + c).isEven ? 1.5 : 0),
        7.2,
        tops[r][c],
        bias: 0.14,
        minRadiusPx: 0.5,
      );
    }
  }
  // A few leafy crowns peeking out.
  for (final (px, py) in [
    (634.0, 473.0),
    (724.0, 473.0),
    (650.0, 500.0),
    (712.0, 528.0),
  ]) {
    _addSphere(
      items,
      f,
      px,
      py,
      84,
      5.5,
      const Color(0xFF4F8A3E),
      bias: 0.16,
      minRadiusPx: 0.5,
      highlight: 0.35,
    );
  }
}

// --- Pizza Hut: domed brick pizza oven --------------------------------------

void _heroBrickOven(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final w = layout.width;
  const cy = 550.0;
  const brick = Color(0xFFA14A32);
  const brickLight = Color(0xFFC66B4A);
  const stone = Color(0xFF6E655A);
  const clay = Color(0xFFB05C38);
  final wallDepth = f.cam.depthOf(w - 70, cy);

  // Stone hearth.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(w - 132, cy - 60, w - 24, cy + 60),
    0,
    6,
    stone,
    topColor: const Color(0xFF8C8376),
    plinth: _tone(stone, -0.2),
    plinthH: 2,
    depthBias: 0.03,
  );
  // Brick base.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(w - 106, cy - 70, w - 24, cy + 70),
    6,
    72,
    brick,
    finish: _WallFinish.brick,
    plinth: stone,
    plinthH: 8,
    cornice: _tone(brick, 0.18),
    corniceH: 5,
    depthBias: 0.05,
  );
  // Stepped brick dome.
  final dcx = w - 72.0;
  _addCylinder(
    items,
    f,
    cx: dcx,
    cy: cy,
    radius: 46,
    radiusTop: 40,
    z0: 72,
    z1: 84,
    color: clay,
    topColor: _tone(clay, 0.14),
    segments: 18,
    bias: 0.05,
  );
  _addCylinder(
    items,
    f,
    cx: dcx,
    cy: cy,
    radius: 40,
    radiusTop: 30,
    z0: 84,
    z1: 96,
    color: _tone(clay, -0.04),
    segments: 18,
    bias: 0.05,
  );
  _addCylinder(
    items,
    f,
    cx: dcx,
    cy: cy,
    radius: 30,
    radiusTop: 19,
    z0: 96,
    z1: 105,
    color: _tone(clay, 0.06),
    segments: 18,
    bias: 0.05,
  );
  _addCylinder(
    items,
    f,
    cx: dcx,
    cy: cy,
    radius: 19,
    radiusTop: 9,
    z0: 105,
    z1: 112,
    color: _tone(clay, -0.06),
    topColor: _tone(clay, 0.1),
    segments: 16,
    bias: 0.05,
  );
  _addSphere(items, f, dcx, cy, 113, 5, _tone(clay, 0.2), bias: 0.1);
  // Chimney stack.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(w - 62, cy - 24, w - 34, cy + 8),
    110,
    _roomWallHeight,
    _tone(brick, -0.04),
    finish: _WallFinish.brick,
    cornice: stone,
    corniceH: 4,
    depthBias: 0.04,
  );

  // Arch surround and dark oven mouth on the front face (facing -x).
  final faceX = w - 106.0;
  final mouthDepth = f.cam.depthOf(faceX, cy);
  const half = 34.0;
  _heroQuadX(
    items,
    f,
    faceX - 0.6,
    cy - half - 9,
    cy + half + 9,
    42,
    56,
    brickLight,
    mouthDepth,
    0.38,
  );
  _heroQuadX(
    items,
    f,
    faceX - 0.6,
    cy - half - 9,
    cy - half,
    8,
    56,
    brickLight,
    mouthDepth,
    0.38,
  );
  _heroQuadX(
    items,
    f,
    faceX - 0.6,
    cy + half,
    cy + half + 9,
    8,
    56,
    brickLight,
    mouthDepth,
    0.38,
  );
  final mouth = <(double, double)>[
    (cy - half, 10),
    (cy + half, 10),
    (cy + half, 36),
    (cy + half * 0.55, 48),
    (cy - half * 0.55, 48),
    (cy - half, 36),
  ];
  _heroPolyX(
    items,
    f,
    faceX - 1.1,
    mouth,
    const Color(0xFF1C1210),
    mouthDepth,
    0.42,
  );
  // Glowing embers inside.
  _heroQuadX(
    items,
    f,
    faceX - 1.4,
    cy - half + 5,
    cy + half - 5,
    11,
    17,
    const Color(0xFFE0632B),
    mouthDepth,
    0.45,
  );
  _heroFlames(
    items,
    f,
    faceX - 5,
    cy,
    17,
    27,
    count: 3,
    seed: 3.1,
    intensity: 1.15,
  );
  // Keystone.
  _heroQuadX(
    items,
    f,
    faceX - 0.7,
    cy - 5,
    cy + 5,
    53,
    61,
    stone,
    mouthDepth,
    0.4,
  );

  // Split firewood stacked beside the oven.
  const log = Color(0xFF7A4E2A);
  for (var i = 0; i < 3; i++) {
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(w - 104 + (i.isOdd ? 6 : 0), cy + 78, w - 38, cy + 100),
      i * 9.0,
      9 + i * 9.0,
      i.isEven ? log : _tone(log, 0.12),
      topColor: const Color(0xFFA87442),
      depthBias: 0.05,
    );
  }
  _addGlow(
    items,
    f,
    faceX - 8,
    cy,
    26,
    78,
    _withAlpha(
      const Color(0xFFFF8A33),
      (f.lampsOn ? 0.46 : 0.3) + 0.05 * math.sin(f.time * 6.2),
    ),
    bias: 0.64,
    sortDepth: mouthDepth,
  );
  // Drifting sparks.
  for (var i = 0; i < 4; i++) {
    final ph = i * 1.9;
    final sparkZ = 30 + ((f.time * 20 + i * 19) % 40);
    _addSphere(
      items,
      f,
      faceX - 6 + math.cos(f.time * 2 + ph) * 6,
      cy + math.sin(f.time * 1.7 + ph) * 22,
      sparkZ,
      1.3,
      const Color(0xFFFFD27A),
      bias: 0.62,
      fog: false,
      minRadiusPx: 0.5,
    );
  }
  // Soft warm wall wash behind the oven.
  _addGlow(
    items,
    f,
    w - 24,
    cy,
    74,
    92,
    _withAlpha(const Color(0xFFFFA050), f.lampsOn ? 0.16 : 0.08),
    bias: 0.26,
    sortDepth: wallDepth,
  );
}

// --- Hospital: animated ECG / vitals monitor --------------------------------

List<(double, double)> _heroHeartPts(double cx, double cz, double scale) {
  final out = <(double, double)>[];
  for (var i = 0; i < 24; i++) {
    final t = i * 2 * math.pi / 24;
    final x = 16 * math.pow(math.sin(t), 3).toDouble();
    final y =
        13 * math.cos(t) -
        5 * math.cos(2 * t) -
        2 * math.cos(3 * t) -
        math.cos(4 * t);
    out.add((cx + x * scale, cz + y * scale));
  }
  return out;
}

double _heroEcgValue(double phase) {
  // Phase 0..1 across one heartbeat.
  if (phase > 0.14 && phase < 0.24) {
    return 2.4 * math.sin((phase - 0.14) / 0.10 * math.pi);
  }
  if (phase > 0.30 && phase < 0.33) {
    return -3.0 * math.sin((phase - 0.30) / 0.03 * math.pi);
  }
  if (phase >= 0.33 && phase < 0.385) {
    return 15.0 * math.sin((phase - 0.33) / 0.055 * math.pi);
  }
  if (phase >= 0.385 && phase < 0.43) {
    return -7.5 * math.sin((phase - 0.385) / 0.045 * math.pi);
  }
  if (phase > 0.52 && phase < 0.68) {
    return 4.4 * math.sin((phase - 0.52) / 0.16 * math.pi);
  }
  return 0.0;
}

void _heroHospitalVitals(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const thick = InteriorWorld.wallThickness;
  const cx = 1060.0;
  const cz = 107.0;
  final wallDepth = _mountedWallDepth(f, cx - 106, thick, cx + 106, thick);
  final pulse = 0.5 + 0.5 * math.sin(f.time * 5.4);

  // Mounting bracket + bezel.
  _heroQuadY(
    items,
    f,
    thick + 0.9,
    cx - 106,
    cx + 106,
    cz - 31,
    cz + 31,
    const Color(0xFF1E242A),
    wallDepth,
    0.3,
  );
  _heroQuadY(
    items,
    f,
    thick + 1.4,
    cx - 102,
    cx + 102,
    cz - 27,
    cz + 27,
    const Color(0xFF47535D),
    wallDepth,
    0.34,
  );
  _heroQuadY(
    items,
    f,
    thick + 1.8,
    cx - 97,
    cx + 97,
    cz - 22,
    cz + 22,
    const Color(0xFF08151B),
    wallDepth,
    0.38,
  );

  // Grid lines across the screen.
  final grid = <(_P3, _P3)>[];
  for (var gx = -72.0; gx <= 72.0; gx += 24.0) {
    grid.add((
      (cx + gx, thick + 2.0, cz - 21),
      (cx + gx, thick + 2.0, cz + 21),
    ));
  }
  for (var gz = -14.0; gz <= 14.0; gz += 14.0) {
    grid.add((
      (cx - 96, thick + 2.0, cz + gz),
      (cx + 96, thick + 2.0, cz + gz),
    ));
  }
  _addLineBatch3D(
    items,
    f,
    grid,
    color: const Color(0xFF1C3B45),
    widthWorld: 1.1,
    minPx: 0.8,
    maxPx: 1.8,
    sortDepth: wallDepth,
    bias: 0.42,
  );

  // Scrolling ECG trace on the left two-thirds.
  final ecg = <_P3>[];
  const traceX0 = 972.0;
  const traceW = 132.0;
  const traceZ = 107.0;
  const samples = 96;
  final scroll = f.time * 0.55;
  for (var i = 0; i <= samples; i++) {
    final t = i / samples;
    final phase = ((t * 3.2 + scroll) % 1.0);
    final v = _heroEcgValue(phase);
    ecg.add((traceX0 + traceW * t, thick + 2.4, traceZ + v));
  }
  _addPolyline3D(
    items,
    f,
    ecg,
    color: const Color(0xFF57FFA0),
    widthWorld: 2.1,
    minPx: 1.2,
    maxPx: 3.2,
    sortDepth: wallDepth,
    bias: 0.5,
  );
  // Cyan oxygen saturation wave below.
  final spo2 = <_P3>[];
  for (var i = 0; i <= 32; i++) {
    final t = i / 32;
    final v = 2.4 * math.sin(t * 12 + f.time * 2.1);
    spo2.add((traceX0 + traceW * t, thick + 2.4, 91.5 + v));
  }
  _addPolyline3D(
    items,
    f,
    spo2,
    color: const Color(0xFF5CD8FF),
    widthWorld: 1.6,
    minPx: 1.0,
    maxPx: 2.4,
    sortDepth: wallDepth,
    bias: 0.48,
  );

  // Right-hand vital panel: beating heart + bar graphs.
  final heartScale = 0.46 + 0.05 * pulse;
  _heroPolyY(
    items,
    f,
    thick + 2.2,
    _heroHeartPts(1129, 116, heartScale),
    Color.lerp(const Color(0xFFE0475A), const Color(0xFFFF9AA6), pulse * 0.55)!,
    wallDepth,
    0.46,
    fog: false,
  );
  _addGlow(
    items,
    f,
    cx + 69,
    thick + 5,
    116,
    22 + 10 * pulse,
    _withAlpha(const Color(0xFFFF5A6A), 0.2 + 0.24 * pulse),
    bias: 0.58,
    sortDepth: wallDepth,
  );
  const barColors = [
    Color(0xFF57FFA0),
    Color(0xFF5CD8FF),
    Color(0xFFFFD45A),
    Color(0xFFFF7A7A),
  ];
  for (var i = 0; i < 4; i++) {
    final wv = 0.55 + 0.35 * math.sin(f.time * (1.7 + i * 0.6) + i * 1.4);
    final bw = 26.0 * wv.abs().clamp(0.25, 1.0);
    final bz = 98.0 - i * 7.5;
    _heroQuadY(
      items,
      f,
      thick + 2.2,
      cx + 56,
      cx + 56 + 26,
      bz,
      bz + 4.2,
      const Color(0xFF17303A),
      wallDepth,
      0.44,
    );
    _heroQuadY(
      items,
      f,
      thick + 2.35,
      cx + 56,
      cx + 56 + bw,
      bz,
      bz + 4.2,
      barColors[i],
      wallDepth,
      0.48,
    );
  }
  // Blinking indicator LEDs along the top bezel.
  const ledColors = [
    Color(0xFF57FFA0),
    Color(0xFF57FFA0),
    Color(0xFFFFD45A),
    Color(0xFFFF5A6A),
  ];
  for (var i = 0; i < 4; i++) {
    final blink = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(f.time * 3.6 + i * 1.7));
    _addDisc3D(
      items,
      f,
      center: (cx - 90 + i * 11, thick + 2.0, cz + 24.5),
      ux: 1,
      uy: 0,
      radius: 1.9,
      color: _withAlpha(ledColors[i], blink.clamp(0.15, 1.0)),
      segments: 8,
      bias: 0.46,
      sortDepth: wallDepth,
      fog: false,
    );
  }
  // Small label strip for the monitors.
  _addSignText(
    items,
    f,
    wx: cx + 69,
    wy: thick + 2.6,
    wz: 128.5,
    wallDepth: wallDepth - 0.2,
    text: 'VITALS',
    width: 30,
    height: 6,
    color: const Color(0xFF9FE8FF),
  );
  // Green glow from the screen on the wall behind.
  _addGlow(
    items,
    f,
    cx - 20,
    thick + 7,
    cz,
    64,
    _withAlpha(const Color(0xFF57FFA0), 0.12 + 0.03 * pulse),
    bias: 0.3,
    sortDepth: wallDepth,
  );
}
// --- Restaurant: oak wine barrel on a cradle --------------------------------

void _heroWineBarrel(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const cx = 1480.0;
  const cy = 474.0;
  const oakA = Color(0xFF8A5A32);
  const oakB = Color(0xFF9C6B3D);
  const oakC = Color(0xFFAC7B4A);
  const iron = Color(0xFF2D2B29);
  const brass = Color(0xFFC9A24B);
  final depth = f.cam.depthOf(cx, cy);

  // Timber cradle beams.
  const cradle = Color(0xFF5A3A22);
  for (final y in [434.0, 514.0]) {
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(cx - 46, y - 8, cx + 46, y + 8),
      0,
      15,
      cradle,
      topColor: const Color(0xFF7A5232),
      cornice: _tone(cradle, 0.18),
      corniceH: 3,
      plinth: _tone(cradle, -0.24),
      plinthH: 3,
      depthBias: 0.04,
    );
  }
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(cx - 40, 428, cx + 40, 520),
    0,
    6,
    _tone(cradle, -0.15),
    topColor: _tone(cradle, 0.05),
    depthBias: 0.02,
  );

  // Bulging barrel staves built from stacked cylinders.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 22,
    radiusTop: 27,
    z0: 12,
    z1: 24,
    color: oakA,
    segments: 18,
    bias: 0.05,
    drawTop: false,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 27,
    radiusTop: 31,
    z0: 24,
    z1: 40,
    color: oakB,
    segments: 18,
    bias: 0.05,
    drawTop: false,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 31,
    radiusTop: 31,
    z0: 40,
    z1: 52,
    color: oakC,
    segments: 18,
    bias: 0.05,
    drawTop: false,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 31,
    radiusTop: 27,
    z0: 52,
    z1: 64,
    color: oakB,
    segments: 18,
    bias: 0.05,
    drawTop: false,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 27,
    radiusTop: 22,
    z0: 64,
    z1: 74,
    color: oakA,
    topColor: const Color(0xFF6B4526),
    segments: 18,
    bias: 0.05,
  );

  // Four iron hoops.
  for (final (z0, z1, r) in [
    (18.0, 22.0, 26.6),
    (34.0, 38.0, 30.7),
    (54.0, 58.0, 31.0),
    (67.0, 71.0, 27.0),
  ]) {
    _addCylinder(
      items,
      f,
      cx: cx,
      cy: cy,
      radius: r,
      radiusTop: r,
      z0: z0,
      z1: z1,
      color: iron,
      topColor: _tone(iron, 0.25),
      segments: 18,
      bias: 0.07,
      drawTop: false,
    );
  }
  // Vertical stave seams hinted by thin dark lines near the front.
  final seamDepth = depth;
  for (final dx in [-18.0, -6.0, 6.0, 18.0]) {
    final rel = dx / 31.0;
    if (rel.abs() >= 0.95) continue;
    final sy = cy + math.sqrt(1 - rel * rel) * 31.6;
    _addLineBatch3D(
      items,
      f,
      [
        (
          (cx + dx * 0.72, sy, 21),
          (
            cx + dx,
            cy + math.sqrt(math.max(0.0, 1 - (dx / 30) * (dx / 30))) * 30.2,
            40,
          ),
        ),
      ],
      color: _withAlpha(const Color(0xFF3A2412), 0.5),
      widthWorld: 1.1,
      minPx: 0.7,
      maxPx: 2.0,
      sortDepth: seamDepth,
      bias: 0.12,
    );
  }

  // Brass tap on the front face.
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: const Offset(cx, cy + 31), width: 8, height: 12),
    29,
    35,
    brass,
    topColor: _tone(brass, 0.25),
    depthBias: 0.12,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: const Offset(cx, cy + 35), width: 3.5, height: 9),
    23,
    29,
    brass,
    topColor: _tone(brass, 0.2),
    depthBias: 0.13,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: const Offset(cx, cy + 35), width: 14, height: 4),
    35,
    37.5,
    const Color(0xFF5A3A22),
    topColor: const Color(0xFF7A5232),
    depthBias: 0.14,
  );

  // Bottle, glass and a candle on top of the barrel.
  _addCylinder(
    items,
    f,
    cx: cx - 8,
    cy: cy - 2,
    radius: 4.2,
    radiusTop: 3.6,
    z0: 74,
    z1: 91,
    color: const Color(0xFF2E4A2E),
    topColor: const Color(0xFF3D5F3D),
    segments: 12,
    bias: 0.08,
  );
  _addCylinder(
    items,
    f,
    cx: cx - 8,
    cy: cy - 2,
    radius: 1.9,
    radiusTop: 1.9,
    z0: 91,
    z1: 100,
    color: const Color(0xFF2E4A2E),
    segments: 8,
    bias: 0.08,
  );
  _addSphere(
    items,
    f,
    cx - 8,
    cy - 2,
    101,
    2.2,
    const Color(0xFFC9A24B),
    bias: 0.1,
    minRadiusPx: 0.6,
  );
  _addQuadLabelGlass(
    items,
    f,
    cx - 8,
    cy + 2.6,
    82,
    7,
    13,
    const Color(0xFFF0E3C2),
  );

  // Wine glass.
  _addCylinder(
    items,
    f,
    cx: cx + 9,
    cy: cy - 5,
    radius: 0.8,
    z0: 74,
    z1: 84,
    color: const Color(0xFFDCE6EA),
    segments: 6,
    bias: 0.08,
  );
  _addCylinder(
    items,
    f,
    cx: cx + 9,
    cy: cy - 5,
    radius: 5,
    radiusTop: 5.8,
    z0: 84,
    z1: 95,
    color: _withAlpha(const Color(0xFFDCE6EA), 0.72),
    topColor: _withAlpha(const Color(0xFFDCE6EA), 0.45),
    segments: 10,
    bias: 0.09,
  );
  _addCylinder(
    items,
    f,
    cx: cx + 9,
    cy: cy - 5,
    radius: 4.4,
    radiusTop: 4.9,
    z0: 84,
    z1: 88.5,
    color: const Color(0xFF7A2E3A),
    topColor: const Color(0xFF9A3F4C),
    segments: 10,
    bias: 0.1,
  );
  // Candle.
  _addCylinder(
    items,
    f,
    cx: cx + 13,
    cy: cy + 14,
    radius: 2.8,
    radiusTop: 2.6,
    z0: 74,
    z1: 84,
    color: const Color(0xFFF2E2C0),
    topColor: const Color(0xFFF7EED8),
    segments: 8,
    bias: 0.08,
  );
  final flick = 0.8 + 0.2 * math.sin(f.time * 7.5 + 0.6);
  _addSphere(
    items,
    f,
    cx + 13,
    cy + 14,
    87,
    2.4 * flick,
    const Color(0xFFFFE08A),
    bias: 0.12,
    fog: false,
    highlight: 0.95,
  );
  _addGlow(
    items,
    f,
    cx + 13,
    cy + 14,
    87,
    24,
    _withAlpha(const Color(0xFFFFC66A), 0.28 * flick),
    bias: 0.5,
    sortDepth: depth,
  );
  // Warm rim glow around the barrel.
  _addGlow(
    items,
    f,
    cx,
    cy + 20,
    46,
    58,
    _withAlpha(const Color(0xFFFFB866), f.lampsOn ? 0.12 : 0.06),
    bias: 0.4,
    sortDepth: depth,
  );
}

/// Tiny flat glass/paper label on the front of a bottle.
void _addQuadLabelGlass(
  List<_Item> items,
  _Frame f,
  double x,
  double y,
  double zCenter,
  double w,
  double h,
  Color color,
) {
  final depth = f.cam.depthOf(x, y);
  _heroQuadY(
    items,
    f,
    y,
    x - w / 2,
    x + w / 2,
    zCenter - h / 2,
    zCenter + h / 2,
    color,
    depth,
    0.2,
  );
}

// --- Laundry: swaying clothesline -------------------------------------------

void _heroClothesline(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const cy = 600.0;
  const postL = 176.0;
  const postR = 1424.0;
  const topZ = 120.0;
  const wood = Color(0xFF7C6650);
  final t = f.time;

  // Posts and base blocks.
  for (final px in [postL, postR]) {
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(center: Offset(px, cy), width: 22, height: 22),
      0,
      7,
      const Color(0xFF4A4A4C),
      topColor: const Color(0xFF6B6B6E),
      depthBias: 0.04,
    );
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(center: Offset(px, cy), width: 7, height: 7),
      7,
      topZ + 7,
      wood,
      topColor: _tone(wood, 0.16),
      cornice: _tone(wood, 0.24),
      corniceH: 4,
      plinth: _tone(wood, -0.2),
      plinthH: 4,
      drawTop: false,
      depthBias: 0.05,
    );
    // Small cross-arm at the top.
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(center: Offset(px, cy), width: 30, height: 4),
      topZ + 2,
      topZ + 5.5,
      wood,
      topColor: _tone(wood, 0.18),
      depthBias: 0.06,
    );
  }

  double ropeZ(double u) => topZ - 9.5 * math.sin(math.pi * u);

  // Rope with a gentle catenary sag.
  final rope = <_P3>[];
  const ropeSegs = 32;
  for (var i = 0; i <= ropeSegs; i++) {
    final u = i / ropeSegs;
    rope.add((postL + (postR - postL) * u, cy, ropeZ(u)));
  }
  _addPolyline3D(
    items,
    f,
    rope,
    color: const Color(0xFF4B4238),
    widthWorld: 1.4,
    minPx: 0.9,
    maxPx: 2.2,
    bias: 0.2,
  );

  final fuchsia = Color(0xFFC95B8A);
  final teal = Color(0xFF3E8E8A);
  final mustard = Color(0xFFE0B44A);
  final denim = Color(0xFF46618C);
  final cream = Color(0xFFF0E7D6);
  final rust = Color(0xFFC0603A);
  final pool = [fuchsia, teal, mustard, cream, denim, rust, teal, fuchsia];

  // Garments spaced along the line.
  const ts = [0.09, 0.19, 0.30, 0.41, 0.52, 0.63, 0.74, 0.85, 0.93];
  for (var i = 0; i < ts.length; i++) {
    final u = ts[i];
    final ax = postL + (postR - postL) * u;
    final az = ropeZ(u);
    final col = pool[i % pool.length];
    final phase = i * 1.37;
    final swing = math.sin(t * 1.25 + phase) * 3.6;
    final flutter = math.cos(t * 1.08 + phase * 0.8) * 4.5;
    final depth = f.cam.depthOf(ax, cy);
    final kind = i % 4;

    List<_P3> cloth(List<(double, double)> pts, double yOff, double bias) {
      return [
        for (final p in pts)
          (
            ax +
                p.$1 +
                (p.$2 < -10
                    ? swing * ((-p.$2 - 10) / 26).clamp(0.0, 1.0)
                    : 0.0),
            cy +
                yOff +
                (p.$2 < -10
                    ? flutter * ((-p.$2 - 10) / 26).clamp(0.0, 1.0)
                    : 0.0),
            az - 2 + p.$2,
          ),
      ];
    }

    if (kind == 0) {
      // T-shirt with sleeves.
      const w = 16.0;
      const sleeve = 27.0;
      const drop = 30.0;
      final pts = cloth(
        [
          (-w, 0),
          (w, 0),
          (sleeve, -7),
          (sleeve - 5, -17),
          (w, -13),
          (w, -drop),
          (-w, -drop),
          (-w, -13),
          (-sleeve + 5, -17),
          (-sleeve, -7),
        ],
        0,
        0.24,
      );
      _addWorldPoly(items, f, pts, col, sortDepth: depth, bias: 0.24);
      // Collar and chest stripe.
      _addWorldPoly(
        items,
        f,
        cloth([(-w, -19), (w, -19), (w, -23), (-w, -23)], 0.3, 0.24),
        _withAlpha(Colors.white, 0.55),
        sortDepth: depth,
        bias: 0.3,
      );
      _addWorldPoly(
        items,
        f,
        cloth([(-7, -1), (7, -1), (0, -7)], 0.4, 0.24),
        _mix(col, Colors.black, 0.28),
        sortDepth: depth,
        bias: 0.3,
      );
    } else if (kind == 1) {
      // Pair of socks.
      for (final side in [-1.0, 1.0]) {
        final sx = side * 8.5;
        final sockPts = cloth(
          [
            (sx - 5, 0),
            (sx + 5, 0),
            (sx + 5, -15),
            (sx + 11, -17),
            (sx + 11, -23),
            (sx - 4, -23),
            (sx - 5, -18),
          ],
          0,
          0.26,
        );
        _addWorldPoly(items, f, sockPts, col, sortDepth: depth, bias: 0.26);
        _addWorldPoly(
          items,
          f,
          cloth(
            [(sx - 5, -1), (sx + 5, -1), (sx + 5, -6), (sx - 5, -6)],
            0.3,
            0.26,
          ),
          _withAlpha(Colors.white, 0.75),
          sortDepth: depth,
          bias: 0.31,
        );
      }
    } else if (kind == 2) {
      // Hanging towel with stripes.
      const w = 17.0;
      const drop = 36.0;
      _addWorldPoly(
        items,
        f,
        cloth([(-w, 0), (w, 0), (w, -drop), (-w, -drop)], 0, 0.23),
        col,
        sortDepth: depth,
        bias: 0.23,
      );
      for (final z in [-8.0, -12.0, -29.0, -33.0]) {
        _addWorldPoly(
          items,
          f,
          cloth([(-w, z), (w, z), (w, z - 2.6), (-w, z - 2.6)], 0.3, 0.23),
          _withAlpha(_mix(col, Colors.white, 0.8), 0.85),
          sortDepth: depth,
          bias: 0.29,
        );
      }
      // Folded over the line at the top.
      _addWorldPoly(
        items,
        f,
        cloth([(-w, 0), (w, 0), (w + 2, 5), (-w - 2, 5)], 0.4, 0.23),
        _mix(col, Colors.black, 0.16),
        sortDepth: depth,
        bias: 0.29,
      );
    } else {
      // Trousers.
      const w = 14.0;
      const drop = 38.0;
      final pts = cloth(
        [
          (-w, 0),
          (w, 0),
          (w + 2, -drop),
          (3, -drop),
          (0, -16),
          (-3, -drop),
          (-w - 2, -drop),
        ],
        0,
        0.24,
      );
      _addWorldPoly(items, f, pts, col, sortDepth: depth, bias: 0.24);
      // Waistband.
      _addWorldPoly(
        items,
        f,
        cloth([(-w, -2), (w, -2), (w, -6), (-w, -6)], 0.3, 0.24),
        _mix(col, Colors.black, 0.22),
        sortDepth: depth,
        bias: 0.3,
      );
      _addWorldPoly(
        items,
        f,
        cloth(
          [
            (-w + 3, -12),
            (-w + 7, -12),
            (-w + 6, -drop + 4),
            (-w + 3, -drop + 4),
          ],
          0.3,
          0.24,
        ),
        _withAlpha(Colors.white, 0.22),
        sortDepth: depth,
        bias: 0.3,
      );
    }

    // Wooden clothespins at the top corners.
    final pinOffsets = kind == 0
        ? [-13.0, 13.0]
        : (kind == 1 ? [-11.5, -5.5, 5.5, 11.5] : [-14.0, 14.0]);
    for (final po in pinOffsets) {
      final pinX = ax + po;
      final pinTop = az - 0.5;
      _addLineBatch3D(
        items,
        f,
        [((pinX, cy, pinTop + 2.5), (pinX, cy, pinTop - 4.0))],
        color: const Color(0xFFC89B62),
        widthWorld: 1.6,
        minPx: 1.0,
        maxPx: 2.6,
        sortDepth: depth,
        bias: 0.36,
      );
    }
  }

  // A stray sock fallen on the floor beneath the line.
  _addGroundDisc(
    items,
    f,
    cx: 980,
    cy: 634,
    radius: 11,
    z: 0.8,
    color: const Color(0xFF3E8E8A),
    segments: 10,
    bias: 0.1,
    squashY: 0.55,
  );
  _addGroundDisc(
    items,
    f,
    cx: 986,
    cy: 630,
    radius: 6,
    z: 1.0,
    color: const Color(0xFFF0E7D6),
    segments: 8,
    bias: 0.11,
    squashY: 0.55,
  );
}

// --- Police: gold badge + flashing red/blue beacons -------------------------

void _heroPoliceBadge(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const cx = 1010.0;
  const thick = InteriorWorld.wallThickness;
  final wallDepth = _mountedWallDepth(f, cx - 164, thick, cx + 164, thick);
  const gold = Color(0xFFE0B94F);
  const goldDark = Color(0xFFA97F24);
  const navy = Color(0xFF1F3557);

  // Gold "POLICE" ribbon above the shield.
  _heroQuadY(
    items,
    f,
    thick + 1.2,
    cx - 52,
    cx + 52,
    132,
    146,
    goldDark,
    wallDepth,
    0.3,
  );
  _heroQuadY(
    items,
    f,
    thick + 1.8,
    cx - 48,
    cx + 48,
    133.5,
    144.5,
    gold,
    wallDepth,
    0.34,
  );
  _addSignText(
    items,
    f,
    wx: cx,
    wy: thick + 3.2,
    wz: 139,
    wallDepth: wallDepth - 0.18,
    text: 'POLICE',
    width: 86,
    height: 11,
    color: const Color(0xFF1B2A44),
  );

  // Shield silhouette.
  List<(double, double)> shield(double s, double zTop) => [
    (cx - 33 * s, zTop),
    (cx + 33 * s, zTop),
    (cx + 33 * s, zTop - 26 * s),
    (cx + 25 * s, zTop - 44 * s),
    (cx, zTop - 64 * s),
    (cx - 25 * s, zTop - 44 * s),
    (cx - 33 * s, zTop - 26 * s),
  ];
  // Drop shadow.
  _heroPolyY(
    items,
    f,
    thick + 1.0,
    shield(1.0, 126).map((p) => (p.$1 + 2.5, p.$2 - 2.5)).toList(),
    const Color(0x66000000),
    wallDepth,
    0.28,
  );
  // Outer gold rim, inner gold face, navy enamel field.
  _heroPolyY(
    items,
    f,
    thick + 1.6,
    shield(1.0, 127),
    goldDark,
    wallDepth,
    0.32,
  );
  _heroPolyY(items, f, thick + 2.0, shield(0.94, 126), gold, wallDepth, 0.36);
  _heroPolyY(items, f, thick + 2.4, shield(0.8, 121), navy, wallDepth, 0.4);
  _heroPolyY(
    items,
    f,
    thick + 2.7,
    shield(0.72, 119),
    const Color(0xFF27426E),
    wallDepth,
    0.43,
  );

  // Gold star in the centre.
  _heroPolyY(
    items,
    f,
    thick + 3.1,
    _heroStar(cx, 104, 21, 8.8),
    gold,
    wallDepth,
    0.48,
    fog: false,
  );
  _heroPolyY(
    items,
    f,
    thick + 3.3,
    _heroStar(cx, 104, 10, 4.2, rotation: -math.pi / 2 + 0.3),
    const Color(0xFFFFE59A),
    wallDepth,
    0.5,
    fog: false,
  );
  // Flanking dots on the navy field.
  for (final side in [-1.0, 1.0]) {
    for (var i = 0; i < 3; i++) {
      _addDisc3D(
        items,
        f,
        center: (cx + side * (37 - i * 4.0), thick + 3.0, 113 - i * 8),
        ux: 1,
        uy: 0,
        radius: 2.0,
        color: gold,
        segments: 8,
        bias: 0.47,
        sortDepth: wallDepth,
      );
    }
  }
  _addSignText(
    items,
    f,
    wx: cx,
    wy: thick + 3.4,
    wz: 78,
    wallDepth: wallDepth - 0.2,
    text: 'CITY',
    width: 30,
    height: 7,
    color: const Color(0xFFE8C96A),
  );

  // Wall-mounted red / blue beacons on either side.
  final redPulse = 0.5 + 0.5 * math.sin(f.time * 4.6);
  final bluePulse = 0.5 + 0.5 * math.sin(f.time * 4.6 + math.pi);
  for (final side in [-1.0, 1.0]) {
    final bx = cx + side * 86;
    final isRed = side < 0;
    final pulse = isRed ? redPulse : bluePulse;
    final base = isRed ? const Color(0xFFE04747) : const Color(0xFF3F7FE8);
    final bright = isRed ? const Color(0xFFFF8A8A) : const Color(0xFF8AC0FF);
    // Bracket mount.
    _addDisc3D(
      items,
      f,
      center: (bx, thick + 2.0, 112),
      ux: 1,
      uy: 0,
      radius: 13,
      color: const Color(0xFF2E343B),
      segments: 16,
      bias: 0.34,
      sortDepth: wallDepth,
    );
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(center: Offset(bx, thick + 5), width: 10, height: 5),
      118,
      126,
      const Color(0xFF3B424A),
      topColor: const Color(0xFF5B646E),
      depthBias: 0.1,
    );
    _addSphere(
      items,
      f,
      bx,
      thick + 12,
      112,
      10,
      Color.lerp(base, bright, pulse * 0.85)!,
      bias: 0.55,
      sortDepth: wallDepth,
      fog: false,
      highlight: 0.9,
    );
    _addGlow(
      items,
      f,
      bx,
      thick + 14,
      112,
      60 + 18 * pulse,
      _withAlpha(base, 0.12 + 0.42 * pulse),
      bias: 0.62,
      sortDepth: wallDepth,
    );
  }
  // Faint wash across the badge from whichever beacon is bright.
  _addGlow(
    items,
    f,
    cx - 40,
    thick + 8,
    108,
    56,
    _withAlpha(const Color(0xFFFF5A5A), 0.08 + 0.14 * redPulse),
    bias: 0.55,
    sortDepth: wallDepth,
  );
  _addGlow(
    items,
    f,
    cx + 40,
    thick + 8,
    108,
    56,
    _withAlpha(const Color(0xFF5A9CFF), 0.08 + 0.14 * bluePulse),
    bias: 0.55,
    sortDepth: wallDepth,
  );
  // Gold sheen on the badge.
  _addGlow(
    items,
    f,
    cx,
    thick + 8,
    100,
    48,
    _withAlpha(gold, f.lampsOn ? 0.18 : 0.1),
    bias: 0.52,
    sortDepth: wallDepth,
  );
}

// --- Computer shop: RGB server rack -----------------------------------------

void _heroServerRack(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final w = layout.width;
  const y0 = 430.0;
  const y1 = 554.0;
  final cy = (y0 + y1) / 2;
  final faceX = w - 24 - 66.0; // 1510
  final front = faceX - 0.8;
  final frontDepth = f.cam.depthOf(faceX, cy);
  const body = Color(0xFF232830);
  const bodyLight = Color(0xFF39414B);
  const panel = Color(0xFF12161C);

  // Rack cabinet.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(faceX, y0, w - 24, y1),
    0,
    134,
    body,
    topColor: _tone(body, 0.18),
    plinth: const Color(0xFF15181D),
    plinthH: 8,
    cornice: bodyLight,
    corniceH: 4,
    depthBias: 0.04,
  );
  // Front face recess.
  _heroQuadX(items, f, front, y0 + 9, y1 - 9, 12, 122, panel, frontDepth, 0.34);
  // Top vent louvres.
  final vents = <(_P3, _P3)>[];
  for (var i = 0; i < 5; i++) {
    final vz = 124 + i * 1.8;
    vents.add(((front - 0.2, y0 + 16, vz), (front - 0.2, y1 - 16, vz)));
  }

  // Server blades.
  const rows = 8;
  const bladeH = 10.0;
  const bladeGap = 2.2;
  final startZ = 22.0;
  final ledPalette = [
    const Color(0xFF57FF9A),
    const Color(0xFF57FF9A),
    const Color(0xFF54D6FF),
    const Color(0xFFFFD45A),
    const Color(0xFFFF5A6A),
  ];
  for (var r = 0; r < rows; r++) {
    final z0 = startZ + r * (bladeH + bladeGap);
    final z1 = z0 + bladeH;
    _heroQuadX(
      items,
      f,
      front - 0.35,
      y0 + 14,
      y1 - 14,
      z0,
      z1,
      r.isEven ? const Color(0xFF1C222B) : const Color(0xFF202732),
      frontDepth,
      0.4,
    );
    _heroQuadX(
      items,
      f,
      front - 0.45,
      y0 + 14,
      y1 - 14,
      z0 + bladeH - 1.3,
      z1,
      const Color(0xFF2B3440),
      frontDepth,
      0.42,
    );
    // Vent slot dashes.
    final slotSegs = <(_P3, _P3)>[];
    for (var s = 0; s < 4; s++) {
      final sy = y0 + 22 + s * 6.5;
      slotSegs.add((
        (front - 0.5, sy, z0 + 2.6),
        (front - 0.5, sy + 4, z0 + 2.6),
      ));
      slotSegs.add((
        (front - 0.5, sy, z0 + 5.2),
        (front - 0.5, sy + 4, z0 + 5.2),
      ));
      slotSegs.add((
        (front - 0.5, sy, z0 + 7.8),
        (front - 0.5, sy + 4, z0 + 7.8),
      ));
    }
    _addLineBatch3D(
      items,
      f,
      slotSegs,
      color: const Color(0xFF394554),
      widthWorld: 1.0,
      minPx: 0.7,
      maxPx: 1.8,
      sortDepth: frontDepth,
      bias: 0.46,
    );
    // Blinking status LEDs on the right end of each blade.
    for (var l = 0; l < 4; l++) {
      final blink =
          0.25 +
          0.75 *
              (0.5 +
                  0.5 * math.sin(f.time * (2.4 + l * 0.9) + r * 1.7 + l * 2.1));
      final c = ledPalette[(r + l) % ledPalette.length];
      _addDisc3D(
        items,
        f,
        center: (front - 0.6, y1 - 16 - l * 4.2, z0 + bladeH * 0.5),
        ux: 0,
        uy: 1,
        radius: 1.5,
        color: _withAlpha(c, blink.clamp(0.2, 1.0)),
        segments: 8,
        bias: 0.52,
        sortDepth: frontDepth,
        fog: false,
      );
    }
    // Small drive bay handle on the left.
    _heroQuadX(
      items,
      f,
      front - 0.55,
      y0 + 17,
      y0 + 22,
      z0 + 2.2,
      z1 - 2.2,
      const Color(0xFF576572),
      frontDepth,
      0.46,
    );
  }

  // Animated RGB strips running down both front edges.
  const stripSegs = 10;
  for (final strip in [0, 1]) {
    final sy0 = strip == 0 ? y0 + 11.5 : y1 - 16.5;
    final sy1 = sy0 + 5.0;
    for (var s = 0; s < stripSegs; s++) {
      final sz0 = 14.0 + s * (108.0 / stripSegs);
      final sz1 = sz0 + 108.0 / stripSegs - 0.8;
      final hue = (f.time * 0.14 + s / stripSegs * 0.7 + strip * 0.35) % 1.0;
      final c = HSVColor.fromAHSV(1, hue * 360, 0.82, 1).toColor();
      _heroQuadX(items, f, front - 0.7, sy0, sy1, sz0, sz1, c, frontDepth, 0.5);
    }
  }
  // Glass door reflection.
  _heroPolyX(
    items,
    f,
    front - 0.85,
    [(y0 + 20, 118), (y0 + 30, 118), (y0 + 46, 20), (y0 + 36, 20)],
    _withAlpha(Colors.white, 0.07),
    frontDepth,
    0.545,
  );
  _heroPolyX(
    items,
    f,
    front - 0.85,
    [(y0 + 36, 118), (y0 + 41, 118), (y0 + 57, 20), (y0 + 52, 20)],
    _withAlpha(Colors.white, 0.045),
    frontDepth,
    0.545,
  );
  // Top status strip.
  _heroQuadX(
    items,
    f,
    front - 0.2,
    y0 + 12,
    y1 - 12,
    126,
    130,
    const Color(0xFF0B1A22),
    frontDepth,
    0.36,
  );
  for (var i = 0; i < 5; i++) {
    final bx = y0 + 26 + i * 16;
    final blink = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(f.time * 3.1 + i * 1.3));
    _addDisc3D(
      items,
      f,
      center: (front - 0.4, bx, 128),
      ux: 0,
      uy: 1,
      radius: 1.8,
      color: _withAlpha(
        HSVColor.fromAHSV(1, (i * 60 + f.time * 40) % 360, 0.7, 1).toColor(),
        blink.clamp(0.2, 1.0),
      ),
      segments: 8,
      bias: 0.44,
      sortDepth: frontDepth,
      fog: false,
    );
  }
  // Rainbow glow cast by the strips.
  final glowHue = (f.time * 0.11) % 1.0;
  _addGlow(
    items,
    f,
    faceX - 8,
    cy,
    72,
    78,
    _withAlpha(
      HSVColor.fromAHSV(1, glowHue * 360, 0.72, 1).toColor(),
      0.16 + 0.05 * math.sin(f.time * 2.4),
    ),
    bias: 0.6,
    sortDepth: frontDepth,
  );
  // Cable conduit rising from the rack top toward the ceiling.
  _addLineBatch3D(
    items,
    f,
    [
      ((faceX + 12, cy - 8, 134), (faceX + 12, cy - 8, _roomWallHeight)),
      ((faceX + 26, cy + 14, 134), (faceX + 26, cy + 14, _roomWallHeight)),
    ],
    color: const Color(0xFF2B3038),
    widthWorld: 2.2,
    minPx: 1.2,
    maxPx: 3.4,
    sortDepth: f.cam.depthOf(faceX + 12, cy),
    bias: 0.15,
  );
  // Floor cable leading away.
  _addPolyline3D(
    items,
    f,
    [
      (faceX - 2, cy - 6, 1.2),
      (faceX - 22, cy - 14, 1.2),
      (faceX - 38, cy - 6, 1.2),
      (faceX - 52, cy - 18, 1.2),
    ],
    color: const Color(0xFF1E2228),
    widthWorld: 2.6,
    minPx: 1.2,
    maxPx: 3.6,
    bias: 0.3,
  );
}
// --- Amusement park: illuminated FUN ZONE marquee arch ----------------------

void _heroAmusementMarquee(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const cx = 800.0;
  const postY = 205.0;
  const boardY0 = 196.0;
  const boardY1 = 216.0;
  const boardZ0 = 152.0;
  const boardZ1 = 194.0;
  const halfSpan = 188.0;
  const red = Color(0xFFC43B36);
  const cream = Color(0xFFF6E9CF);
  const gold = Color(0xFFE6BE55);
  final boardDepth = f.cam.depthOf(cx, boardY1);

  // Striped candy posts at either end.
  for (final side in [-1.0, 1.0]) {
    final px = cx + side * halfSpan;
    // Stone foot.
    const bandH = 25.0;
    for (var b = 0; b < 6; b++) {
      final z0 = b * bandH;
      final z1 = z0 + bandH;
      _addRectBlock(
        items,
        f,
        Rect.fromCenter(center: Offset(px, postY), width: 22, height: 22),
        z0,
        z1,
        b.isEven ? cream : red,
        topColor: b.isEven ? _tone(cream, 0.08) : _tone(red, 0.14),
        plinth: b == 0 ? const Color(0xFF5A5148) : null,
        plinthH: 8,
        depthBias: 0.04,
      );
    }
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(center: Offset(px, postY), width: 28, height: 28),
      144,
      152,
      gold,
      topColor: _tone(gold, 0.2),
      cornice: const Color(0xFF8A6A1E),
      corniceH: 3,
      depthBias: 0.05,
    );
    _addSphere(
      items,
      f,
      px,
      postY,
      152,
      8,
      gold,
      bias: 0.16,
      rim: const Color(0xFF8A6A1E),
    );
  }

  // Marquee board bridging the posts.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(cx - halfSpan - 28, boardY0, cx + halfSpan + 28, boardY1),
    boardZ0,
    boardZ1,
    red,
    topColor: _tone(red, 0.16),
    cornice: gold,
    corniceH: 5,
    plinth: gold,
    plinthH: 4,
    depthBias: 0.06,
  );
  // Inset dark letter panel facing the midway.
  final frontY = boardY1 + 0.6;
  _heroQuadY(
    items,
    f,
    frontY,
    cx - halfSpan + 8,
    cx + halfSpan - 8,
    boardZ0 + 5,
    boardZ1 - 5,
    const Color(0xFF4A1519),
    boardDepth,
    0.32,
  );
  _addSignText(
    items,
    f,
    wx: cx,
    wy: frontY + 1.0,
    wz: 173,
    wallDepth: boardDepth - 0.14,
    text: 'FUN ZONE',
    width: 320,
    height: 31,
    color: const Color(0xFFFFE486),
  );

  // Chasing bulbs around the marquee border.
  final bulbs = <(double, double)>[];
  const stepX = 24.0;
  for (var x = cx - halfSpan + 12; x <= cx + halfSpan - 11; x += stepX) {
    bulbs.add((x, boardZ1 - 1.5));
    bulbs.add((x, boardZ0 + 1.5));
  }
  for (var z = boardZ0 + 15; z <= boardZ1 - 15; z += 12) {
    bulbs.add((cx - halfSpan + 6, z));
    bulbs.add((cx + halfSpan - 6, z));
  }
  final bulbY = frontY + 1.3;
  for (var i = 0; i < bulbs.length; i++) {
    final (bx, bz) = bulbs[i];
    final wave = math.sin(f.time * 4.4 - i * 0.62);
    final b = math.pow(math.max(0.0, wave), 2.2).toDouble();
    final c = Color.lerp(
      const Color(0xFF7A5228),
      const Color(0xFFFFF3B8),
      0.25 + 0.75 * b,
    )!;
    _addSphere(
      items,
      f,
      bx,
      bulbY,
      bz,
      3.5,
      c,
      bias: 0.56,
      sortDepth: boardDepth,
      fog: false,
      highlight: 0.9,
      minRadiusPx: 0.7,
    );
    if (b > 0.45) {
      _addGlow(
        items,
        f,
        bx,
        bulbY + 1,
        bz,
        15,
        _withAlpha(const Color(0xFFFFD66A), 0.3 * b),
        bias: 0.58,
        sortDepth: boardDepth,
      );
    }
  }

  // Gold star crown on top of the sign.
  final starPulse = 0.5 + 0.5 * math.sin(f.time * 2.4);
  _heroPolyY(
    items,
    f,
    boardY1 + 1.5,
    _heroStar(cx, 208, 23, 9.8),
    _mix(const Color(0xFFFFD86A), const Color(0xFFFFF4C4), starPulse),
    boardDepth,
    0.52,
    fog: false,
  );
  _addGlow(
    items,
    f,
    cx,
    boardY1 + 6,
    208,
    40 + 10 * starPulse,
    _withAlpha(const Color(0xFFFFD86A), 0.25 + 0.2 * starPulse),
    bias: 0.62,
    sortDepth: boardDepth,
  );
  // Overall warm glow under the marquee.
  _addGlow(
    items,
    f,
    cx,
    frontY + 8,
    170,
    130,
    _withAlpha(const Color(0xFFFFB95A), f.lampsOn ? 0.2 : 0.12),
    bias: 0.5,
    sortDepth: boardDepth,
  );
  // Small pennant sprigs on the post finials.
  for (final side in [-1.0, 1.0]) {
    final px = cx + side * halfSpan;
    final flap = math.sin(f.time * 3.0 + side) * 4;
    _addWorldPoly(
      items,
      f,
      [
        (px, postY, 161),
        (px + side * 26, postY + flap * 0.4, 155),
        (px + side * 24, postY + flap * 0.5, 146),
        (px, postY, 152),
      ],
      side < 0 ? theme.accent2 : theme.accent,
      sortDepth: f.cam.depthOf(px, postY),
      bias: 0.25,
    );
  }
}

// --- Beach: thatched tiki bar -----------------------------------------------

void _heroTikiBar(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const cx = 530.0;
  const cy = 520.0;
  const counterR = 50.0;
  const topR = 63.0;
  const wood = Color(0xFF8A623E);
  const woodDark = Color(0xFF5C4027);
  const bamboo = Color(0xFFB08A58);
  const straw = Color(0xFFC9A45C);
  final baseDepth = f.cam.depthOf(cx, cy);

  // Round sand mat under the hut.
  _addGroundDisc(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 116,
    z: 0.4,
    color: const Color(0x66D9C28E),
    segments: 24,
    bias: 0.1,
  );

  // Stacked timber counter drum.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: counterR,
    radiusTop: counterR + 2,
    z0: 0,
    z1: 14,
    color: wood,
    segments: 20,
    bias: 0.03,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: counterR + 2,
    radiusTop: counterR + 2,
    z0: 14,
    z1: 27,
    color: const Color(0xFF9A724A),
    segments: 20,
    bias: 0.03,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: counterR + 2,
    radiusTop: counterR,
    z0: 27,
    z1: 37,
    color: woodDark,
    segments: 20,
    bias: 0.03,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: topR,
    radiusTop: topR - 2,
    z0: 37,
    z1: 44,
    color: const Color(0xFFB88752),
    topColor: const Color(0xFFD6A66C),
    segments: 22,
    bias: 0.05,
  );
  // Bamboo slat bands around the counter.
  for (var i = 0; i < 12; i++) {
    final a = i * 2 * math.pi / 12 + 0.12;
    final sx = cx + math.cos(a) * (counterR + 2.6);
    final sy = cy + math.sin(a) * (counterR + 2.6);
    if (math.sin(a) > 0.1) {
      _addLineBatch3D(
        items,
        f,
        [((sx, sy, 15), (sx, sy, 37))],
        color: bamboo,
        widthWorld: 2.2,
        minPx: 1.2,
        maxPx: 3.2,
        sortDepth: baseDepth,
        bias: 0.14,
      );
    }
  }

  // Thatched roof on bamboo posts.
  const postR = 76.0;
  const postCount = 8;
  for (var i = 0; i < postCount; i++) {
    final a = i * 2 * math.pi / postCount + math.pi / 8;
    final px = cx + math.cos(a) * postR;
    final py = cy + math.sin(a) * postR;
    _addCylinder(
      items,
      f,
      cx: px,
      cy: py,
      radius: 4.6,
      radiusTop: 4.2,
      z0: 0,
      z1: 103,
      color: bamboo,
      topColor: _tone(bamboo, 0.15),
      segments: 8,
      bias: 0.05,
    );
    for (final ringZ in [26.0, 54.0, 82.0]) {
      _addCylinder(
        items,
        f,
        cx: px,
        cy: py,
        radius: 5.6,
        z0: ringZ,
        z1: ringZ + 2.6,
        color: woodDark,
        segments: 8,
        drawTop: false,
        bias: 0.06,
      );
    }
  }
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: postR + 6,
    radiusTop: postR + 6,
    z0: 99,
    z1: 106,
    color: woodDark,
    topColor: wood,
    segments: 18,
    drawTop: false,
    bias: 0.02,
  );
  _heroCone(
    items,
    f,
    cx,
    cy,
    104,
    105,
    160,
    straw,
    segments: 16,
    phase: math.pi / 16,
    bias: 0.07,
    scallop: true,
  );
  _heroCone(
    items,
    f,
    cx,
    cy,
    14,
    159,
    168,
    _tone(straw, -0.12),
    segments: 8,
    bias: 0.09,
  );
  // Ridge vine leaves around the crown.
  for (var i = 0; i < 5; i++) {
    final a = i * 2 * math.pi / 5 + f.time * 0.02;
    _addSphere(
      items,
      f,
      cx + math.cos(a) * 12,
      cy + math.sin(a) * 12,
      160,
      5.5,
      const Color(0xFF5F9144),
      bias: 0.12,
      minRadiusPx: 0.5,
      highlight: 0.3,
    );
  }

  // Hanging lanterns under the eaves.
  for (var i = 0; i < 3; i++) {
    final a = math.pi * 0.28 + i * math.pi * 0.72 / 2 + math.pi * 0.22;
    final lx = cx + math.cos(a) * 54;
    final ly = cy + math.sin(a) * 54;
    final lz = 86.0;
    _addLineBatch3D(
      items,
      f,
      [((lx, ly, 103), (lx, ly, lz + 9))],
      color: woodDark,
      widthWorld: 1.2,
      minPx: 0.8,
      maxPx: 2.0,
      sortDepth: f.cam.depthOf(lx, ly),
      bias: 0.14,
    );
    _addCylinder(
      items,
      f,
      cx: lx,
      cy: ly,
      radius: 8,
      radiusTop: 5,
      z0: lz + 4,
      z1: lz + 10,
      color: woodDark,
      topColor: woodDark,
      segments: 8,
      bias: 0.14,
    );
    _addSphere(
      items,
      f,
      lx,
      ly,
      lz,
      6.5,
      const Color(0xFFFFE29A),
      bias: 0.18,
      fog: false,
      highlight: 0.95,
    );
    _addGlow(
      items,
      f,
      lx,
      ly,
      lz,
      48,
      _withAlpha(
        const Color(0xFFFFCB72),
        f.lampsOn ? 0.4 + 0.05 * math.sin(f.time * 3 + i) : 0.18,
      ),
      bias: 0.6,
      sortDepth: f.cam.depthOf(lx, ly),
    );
  }

  // Stools along the south side of the counter.
  for (final a in [1.36, 1.57, 1.78]) {
    final sx = cx + math.cos(a) * 86;
    final sy = cy + math.sin(a) * 86;
    _addCylinder(
      items,
      f,
      cx: sx,
      cy: sy,
      radius: 3.5,
      z0: 0,
      z1: 25,
      color: woodDark,
      topColor: woodDark,
      segments: 8,
      bias: 0.05,
    );
    _addCylinder(
      items,
      f,
      cx: sx,
      cy: sy,
      radius: 11.5,
      radiusTop: 12.5,
      z0: 25,
      z1: 31,
      color: const Color(0xFFC95B4A),
      topColor: const Color(0xFFE07A66),
      segments: 12,
      bias: 0.07,
    );
  }

  // Cocktails, coconut cups and a little candle on the bar top.
  const tops = [
    (cx - 22.0, cy + 24.0, 0xFFF2E1B8, 0xFFE0607A),
    (cx + 4.0, cy + 34.0, 0xFF8FD3C7, 0xFFF2D45A),
    (cx + 28.0, cy + 20.0, 0xFFF7D98A, 0xFF4A9A8E),
  ];
  for (var i = 0; i < tops.length; i++) {
    final (tx, ty, cup, drink) = tops[i];
    _addCylinder(
      items,
      f,
      cx: tx,
      cy: ty,
      radius: 4.2,
      radiusTop: 5.6,
      z0: 44,
      z1: 54,
      color: Color(cup),
      topColor: Color(drink),
      segments: 10,
      bias: 0.1,
    );
    final tx2 = tx + 4;
    _addLineBatch3D(
      items,
      f,
      [((tx, ty, 46), (tx2, ty, 62))],
      color: Color(drink),
      widthWorld: 1.4,
      minPx: 0.9,
      maxPx: 2.0,
      sortDepth: f.cam.depthOf(tx, ty),
      bias: 0.14,
    );
    _addSphere(
      items,
      f,
      tx - 3,
      ty,
      56,
      2.4,
      const Color(0xFFE4677A),
      bias: 0.12,
      minRadiusPx: 0.5,
    );
  }
  // Fresh pineapple display.
  _addCylinder(
    items,
    f,
    cx: cx - 20,
    cy: cy + 10,
    radius: 7,
    radiusTop: 8,
    z0: 44,
    z1: 58,
    color: const Color(0xFFC98A3A),
    topColor: const Color(0xFFD9A050),
    segments: 10,
    bias: 0.08,
  );
  for (var i = 0; i < 5; i++) {
    final a = i * 2 * math.pi / 5;
    _addLineBatch3D(
      items,
      f,
      [
        (
          (cx - 20, cy + 10, 58),
          (
            cx - 20 + math.cos(a) * 7,
            cy + 10 + math.sin(a) * 7,
            68 + (i.isEven ? 3 : 0),
          ),
        ),
      ],
      color: const Color(0xFF4F8A3E),
      widthWorld: 2.4,
      minPx: 1.0,
      maxPx: 2.6,
      sortDepth: f.cam.depthOf(cx - 20, cy + 10),
      bias: 0.12,
    );
  }

  // Tiki torches flanking the entrance path.
  for (final side in [-1.0, 1.0]) {
    final tx = cx + side * 96;
    final ty = cy + 76;
    _addLineBatch3D(
      items,
      f,
      [((tx, ty, 0), (tx, ty, 82))],
      color: const Color(0xFF6B4A2A),
      widthWorld: 3.0,
      minPx: 1.4,
      maxPx: 3.4,
      sortDepth: f.cam.depthOf(tx, ty),
      bias: 0.12,
    );
    _addCylinder(
      items,
      f,
      cx: tx,
      cy: ty,
      radius: 5.5,
      radiusTop: 7,
      z0: 80,
      z1: 89,
      color: const Color(0xFF3B2F25),
      topColor: const Color(0xFF5A4634),
      segments: 8,
      bias: 0.14,
    );
    _heroFlames(
      items,
      f,
      tx,
      ty,
      89,
      15,
      count: 2,
      seed: side * 2.1 + 4.2,
      intensity: 0.9,
    );
  }

  // Festoon lights around the eave.
  final bulbs = <(_P3, Color)>[];
  for (var i = 0; i < 14; i++) {
    final a = i * 2 * math.pi / 14 + 0.1;
    final bx = cx + math.cos(a) * 88;
    final by = cy + math.sin(a) * 88;
    final c = i % 3 == 0
        ? const Color(0xFFFF6B6B)
        : (i % 3 == 1 ? const Color(0xFFFFD45A) : const Color(0xFF6BD6C2));
    _addSphere(
      items,
      f,
      bx,
      by,
      102,
      3.4,
      c,
      bias: 0.18,
      minRadiusPx: 0.6,
      highlight: 0.85,
    );
    bulbs.add(((bx, by, 102), c));
  }
  // Soft warm wash under the whole hut.
  _addGlow(
    items,
    f,
    cx,
    cy + 12,
    68,
    118,
    _withAlpha(const Color(0xFFFFC070), f.lampsOn ? 0.16 : 0.08),
    bias: 0.45,
    sortDepth: baseDepth,
  );
}

// --- Fishing: striped lighthouse with rotating beam -------------------------

void _heroLighthouse(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const cx = 140.0;
  const cy = 480.0;
  const white = Color(0xFFF0EDE4);
  const red = Color(0xFFC7463C);
  const iron = Color(0xFF2E333A);
  final lampDepth = f.cam.depthOf(cx, cy);
  final t = f.time;

  double radiusAt(double z) {
    final u = ((z - 6) / 154).clamp(0.0, 1.0);
    return 38 - 13 * u;
  }

  // Rocky plinth.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 48,
    radiusTop: 43,
    z0: 0,
    z1: 7,
    color: const Color(0xFF6E6A62),
    topColor: const Color(0xFF8C877D),
    segments: 16,
  );
  // Scattered boulders.
  for (final (dx, dy, r) in [
    (-42.0, 16.0, 9.0),
    (38.0, 28.0, 8.0),
    (22.0, -40.0, 10.0),
    (-24.0, -36.0, 7.0),
  ]) {
    _addSphere(
      items,
      f,
      cx + dx,
      cy + dy,
      5,
      r,
      const Color(0xFF77736B),
      bias: 0.08,
      rim: const Color(0xFF4E4A44),
    );
  }

  // Five alternating red / white tower bands.
  const bands = 5;
  const bandH = 30.8;
  for (var i = 0; i < bands; i++) {
    final z0 = 7 + i * bandH;
    final z1 = z0 + bandH;
    final c = i.isEven ? white : red;
    _addCylinder(
      items,
      f,
      cx: cx,
      cy: cy,
      radius: radiusAt(z0),
      radiusTop: radiusAt(z1),
      z0: z0,
      z1: z1,
      color: c,
      topColor: _tone(c, 0.08),
      segments: 20,
      bias: 0.04,
      drawTop: false,
    );
  }
  // Small dark tower windows on the south face.
  for (final (wz, wh) in [(64.0, 14.0), (116.0, 12.0)]) {
    final r = radiusAt(wz + wh / 2);
    _heroQuadY(
      items,
      f,
      cy + r - 0.6,
      cx - 4.5,
      cx + 4.5,
      wz,
      wz + wh,
      const Color(0xFF26303C),
      f.cam.depthOf(cx, cy + r),
      0.16,
    );
    _addDisc3D(
      items,
      f,
      center: (cx, cy + r - 0.4, wz + wh),
      ux: 1,
      uy: 0,
      radius: 4.5,
      color: const Color(0xFF26303C),
      segments: 10,
      bias: 0.18,
      sortDepth: f.cam.depthOf(cx, cy + r),
    );
  }
  // Door at the base.
  final doorR = radiusAt(7) - 0.3;
  _heroPolyY(
    items,
    f,
    cy + doorR,
    [
      (cx - 8, 8),
      (cx + 8, 8),
      (cx + 8, 28),
      (cx + 4, 34),
      (cx - 4, 34),
      (cx - 8, 28),
    ],
    const Color(0xFF4A3423),
    f.cam.depthOf(cx, cy + doorR),
    0.2,
  );
  _addSphere(
    items,
    f,
    cx + 4.5,
    cy + doorR + 0.8,
    20,
    1.6,
    const Color(0xFFD9B45B),
    bias: 0.26,
    sortDepth: f.cam.depthOf(cx, cy + doorR),
    minRadiusPx: 0.6,
  );

  // Gallery deck and railing.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 32,
    radiusTop: 32,
    z0: 160,
    z1: 166,
    color: iron,
    topColor: const Color(0xFF565D66),
    segments: 18,
    bias: 0.05,
  );
  final railSegs = <(_P3, _P3)>[];
  for (var i = 0; i < 12; i++) {
    final a = i * math.pi / 6;
    final px = cx + math.cos(a) * 30;
    final py = cy + math.sin(a) * 30;
    railSegs.add(((px, py, 166), (px, py, 178)));
  }
  for (var i = 0; i < 12; i++) {
    final a0 = i * math.pi / 6;
    final a1 = (i + 1) * math.pi / 6;
    for (final rz in [172.0, 178.0]) {
      railSegs.add((
        (cx + math.cos(a0) * 30, cy + math.sin(a0) * 30, rz),
        (cx + math.cos(a1) * 30, cy + math.sin(a1) * 30, rz),
      ));
    }
  }
  _addLineBatch3D(
    items,
    f,
    railSegs,
    color: const Color(0xFF2A2F36),
    widthWorld: 1.5,
    minPx: 0.9,
    maxPx: 2.4,
    sortDepth: lampDepth,
    bias: 0.2,
  );

  // Lantern room.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 18,
    radiusTop: 18,
    z0: 166,
    z1: 188,
    color: const Color(0xFFFFE08A),
    topColor: const Color(0xFF3A3F47),
    segments: 16,
    bias: 0.07,
    drawTop: false,
  );
  final mullions = <(_P3, _P3)>[];
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4;
    mullions.add((
      (cx + math.cos(a) * 18.4, cy + math.sin(a) * 18.4, 166),
      (cx + math.cos(a) * 18.4, cy + math.sin(a) * 18.4, 188),
    ));
  }
  _addLineBatch3D(
    items,
    f,
    mullions,
    color: const Color(0xFF2D3239),
    widthWorld: 1.9,
    minPx: 1.0,
    maxPx: 2.8,
    sortDepth: lampDepth,
    bias: 0.16,
  );
  // Roof cap, vent ball and lightning rod.
  _heroCone(
    items,
    f,
    cx,
    cy,
    24,
    188,
    208,
    const Color(0xFF8F2F2A),
    segments: 16,
    bias: 0.08,
  );
  _addSphere(
    items,
    f,
    cx,
    cy,
    210,
    5,
    const Color(0xFF3B3F46),
    bias: 0.16,
    rim: const Color(0xFF202327),
  );
  _addLineBatch3D(
    items,
    f,
    [((cx, cy, 214), (cx, cy, 228))],
    color: const Color(0xFF2D3239),
    widthWorld: 1.4,
    minPx: 0.9,
    maxPx: 2.2,
    sortDepth: lampDepth,
    bias: 0.2,
  );

  // Rotating twin light beams.
  final angle = t * 0.85;
  final beamAlpha =
      (f.windowsLit ? 0.16 : 0.07) * (0.85 + 0.15 * math.sin(t * 2.7));
  for (final offset in [0.0, math.pi]) {
    for (final (spread, length, alphaMul) in [
      (0.17, 330.0, 1.0),
      (0.08, 330.0, 0.55),
    ]) {
      final a0 = angle + offset - spread;
      final a1 = angle + offset + spread;
      _addWorldPoly(
        items,
        f,
        [
          (cx, cy, 177),
          (cx + math.cos(a0) * length, cy + math.sin(a0) * length, 177),
          (cx + math.cos(a1) * length, cy + math.sin(a1) * length, 177),
        ],
        _withAlpha(const Color(0xFFFFE9A0), beamAlpha * alphaMul),
        sortDepth: lampDepth,
        bias: 0.55,
        fog: false,
      );
    }
  }

  // Lamp core and pulsing halo.
  final pulse = 0.7 + 0.3 * math.sin(t * 2.6);
  _addSphere(
    items,
    f,
    cx,
    cy,
    177,
    8,
    const Color(0xFFFFF6D0),
    bias: 0.44,
    sortDepth: lampDepth,
    fog: false,
    highlight: 1.0,
  );
  _addGlow(
    items,
    f,
    cx,
    cy,
    177,
    54 + 16 * pulse,
    _withAlpha(const Color(0xFFFFE7A0), 0.34 + 0.2 * pulse),
    bias: 0.6,
    sortDepth: lampDepth,
  );
  // A moving glint out along the beam.
  final gx = cx + math.cos(angle) * 46;
  final gy = cy + math.sin(angle) * 46;
  _addGlow(
    items,
    f,
    gx,
    gy,
    177,
    28,
    _withAlpha(const Color(0xFFFFE9A0), 0.18 + 0.08 * pulse),
    bias: 0.56,
    sortDepth: lampDepth,
  );
}

// --- Hotel: brass luggage cart ----------------------------------------------

void _heroHotelCart(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const cx = 1490.0;
  const cy = 576.0;
  const brass = Color(0xFFC9A24B);
  const brassLight = Color(0xFFE2C070);
  const brassDark = Color(0xFF8A6A2E);
  const leather = Color(0xFF6B4526);
  final depth = f.cam.depthOf(cx, cy);

  // Platform deck.
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(cx - 62, cy - 26, cx + 62, cy + 26),
    11,
    17,
    brass,
    topColor: brassLight,
    plinth: brassDark,
    plinthH: 3,
    cornice: brassLight,
    corniceH: 2,
    depthBias: 0.05,
  );
  // Four caster wheels with brass hubs.
  for (final dx in [-46.0, 46.0]) {
    for (final dy in [-19.0, 19.0]) {
      _addSphere(
        items,
        f,
        cx + dx,
        cy + dy,
        8.5,
        8.5,
        const Color(0xFF282522),
        bias: 0.1,
        rim: const Color(0xFF4E4840),
        highlight: 0.5,
      );
      _addSphere(
        items,
        f,
        cx + dx - 2.5,
        cy + dy + 2.5,
        8.5,
        3.4,
        brass,
        bias: 0.14,
        minRadiusPx: 0.5,
      );
    }
  }
  // Corner posts.
  for (final dx in [-52.0, 52.0]) {
    for (final dy in [-19.0, 19.0]) {
      _addRectBlock(
        items,
        f,
        Rect.fromCenter(
          center: Offset(cx + dx, cy + dy),
          width: 4.8,
          height: 4.8,
        ),
        17,
        106,
        brass,
        topColor: brassLight,
        depthBias: 0.06,
      );
    }
  }
  // Top guard rails.
  for (final dy in [-19.0, 19.0]) {
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(cx - 54, cy + dy - 2.4, cx + 54, cy + dy + 2.4),
      102,
      107,
      brass,
      topColor: brassLight,
      cornice: brassLight,
      corniceH: 1.5,
      depthBias: 0.07,
    );
  }
  for (final dx in [-52.0, 52.0]) {
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(cx + dx - 2.4, cy - 20, cx + dx + 2.4, cy + 20),
      102,
      107,
      brass,
      topColor: brassLight,
      depthBias: 0.07,
    );
  }
  // Arched push handle at the right end.
  for (final dy in [-19.0, 19.0]) {
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(
        center: Offset(cx + 52, cy + dy),
        width: 4.4,
        height: 4.4,
      ),
      106,
      124,
      brass,
      topColor: brassLight,
      depthBias: 0.07,
    );
  }
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(cx + 49, cy - 21, cx + 55, cy + 21),
    122,
    127,
    brass,
    topColor: brassLight,
    cornice: brassLight,
    corniceH: 1.5,
    depthBias: 0.08,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(cx + 49, cy - 8, cx + 55, cy + 8),
    121,
    131,
    leather,
    topColor: _tone(leather, 0.2),
    depthBias: 0.09,
  );
  // Hanging garment rail along the cart.
  _addLineBatch3D(
    items,
    f,
    [((cx - 46, cy, 101), (cx + 46, cy, 101))],
    color: brass,
    widthWorld: 2.4,
    minPx: 1.2,
    maxPx: 3.2,
    sortDepth: depth,
    bias: 0.12,
  );

  // Suitcase 1: large navy case.
  const navy = Color(0xFF2F466B);
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(cx - 44, cy - 16, cx + 14, cy + 16),
    17,
    47,
    navy,
    topColor: const Color(0xFF3F5C88),
    cornice: const Color(0xFF22324C),
    corniceH: 3,
    plinth: const Color(0xFF22324C),
    plinthH: 3,
    depthBias: 0.1,
  );
  final s1Front = f.cam.depthOf(cx - 15, cy + 16);
  for (final sx in [cx - 32.0, cx - 2.0]) {
    _heroQuadY(items, f, cy + 16.6, sx, sx + 6, 19, 45, leather, s1Front, 0.36);
  }
  for (final (sx, sz) in [
    (cx - 43.0, 19.0),
    (cx + 9.0, 19.0),
    (cx - 43.0, 41.0),
    (cx + 9.0, 41.0),
  ]) {
    _heroQuadY(
      items,
      f,
      cy + 16.5,
      sx,
      sx + 4,
      sz,
      sz + 4,
      brass,
      s1Front,
      0.38,
    );
  }
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(cx - 24, cy - 3, cx - 6, cy + 3),
    47,
    51,
    leather,
    topColor: _tone(leather, 0.2),
    depthBias: 0.12,
  );

  // Suitcase 2: burgundy case.
  const wine = Color(0xFF7B2F3A);
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(cx - 32, cy - 13, cx + 18, cy + 13),
    48,
    70,
    wine,
    topColor: const Color(0xFF983D4A),
    cornice: const Color(0xFF54202A),
    corniceH: 2.5,
    plinth: const Color(0xFF54202A),
    plinthH: 2.5,
    depthBias: 0.12,
  );
  final s2Front = f.cam.depthOf(cx - 7, cy + 13);
  for (final sx in [cx - 22.0, cx + 4.0]) {
    _heroQuadY(
      items,
      f,
      cy + 13.5,
      sx,
      sx + 5.5,
      50,
      68,
      const Color(0xFFE3D3B4),
      s2Front,
      0.38,
    );
  }
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(cx - 14, cy - 3, cx + 2, cy + 3),
    70,
    73.5,
    leather,
    topColor: _tone(leather, 0.2),
    depthBias: 0.13,
  );
  // Suitcase 3: tan train case.
  const tan = Color(0xFFC99A5A);
  _addRectBlock(
    items,
    f,
    Rect.fromLTRB(cx - 16, cy - 11, cx + 20, cy + 11),
    73,
    89,
    tan,
    topColor: const Color(0xFFDBB074),
    cornice: const Color(0xFF8A6234),
    corniceH: 2.5,
    plinth: const Color(0xFF8A6234),
    plinthH: 2.5,
    depthBias: 0.14,
  );
  final s3Front = f.cam.depthOf(cx + 2, cy + 11);
  _heroQuadY(
    items,
    f,
    cy + 11.5,
    cx - 1,
    cx + 5,
    75,
    87,
    leather,
    s3Front,
    0.4,
  );
  _heroQuadY(
    items,
    f,
    cy + 11.55,
    cx + 6,
    cx + 8,
    77,
    85,
    brass,
    s3Front,
    0.42,
  );
  // Silk scarf draped over the top rail.
  final sway = math.sin(f.time * 1.7) * 2.2;
  _addWorldPoly(
    items,
    f,
    [
      (cx - 22, cy - 21, 108),
      (cx - 4, cy - 21, 108),
      (cx - 2 + sway, cy - 21, 82),
      (cx - 12 + sway, cy - 21, 78),
      (cx - 20 + sway, cy - 21, 84),
    ],
    const Color(0xFFD66A8A),
    sortDepth: f.cam.depthOf(cx - 12, cy - 21),
    bias: 0.16,
  );
  _addWorldPoly(
    items,
    f,
    [
      (cx - 20, cy - 20.6, 107),
      (cx - 8, cy - 20.6, 107),
      (cx - 7 + sway, cy - 20.6, 88),
      (cx - 14 + sway, cy - 20.6, 85),
      (cx - 19 + sway, cy - 20.6, 88),
    ],
    const Color(0xFFF0B8C8),
    sortDepth: f.cam.depthOf(cx - 12, cy - 21),
    bias: 0.18,
  );

  // A small brass bell resting on the front corner of the platform.
  _addCylinder(
    items,
    f,
    cx: cx + 36,
    cy: cy + 18,
    radius: 6.5,
    radiusTop: 3.5,
    z0: 17,
    z1: 25,
    color: brassLight,
    topColor: brass,
    segments: 12,
    bias: 0.12,
  );
  _addSphere(
    items,
    f,
    cx + 36,
    cy + 18,
    26.5,
    2.2,
    brassDark,
    bias: 0.16,
    minRadiusPx: 0.5,
  );
  _addGlow(
    items,
    f,
    cx,
    cy + 8,
    52,
    56,
    _withAlpha(const Color(0xFFFFD58A), f.lampsOn ? 0.14 : 0.06),
    bias: 0.5,
    sortDepth: depth,
  );
}
