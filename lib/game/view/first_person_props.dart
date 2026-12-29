part of 'first_person_view.dart';

// ---------------------------------------------------------------------------
// Street props: trees, benches, lamps, hydrants, bushes, flowers, bins, ATMs
// ---------------------------------------------------------------------------

Color _foliageTone(int seed, double lift) {
  const greens = [
    Color(0xFF3F7A3B),
    Color(0xFF4C8C44),
    Color(0xFF356B34),
    Color(0xFF5A9A4D),
    Color(0xFF2F6033),
  ];
  return _tone(greens[seed.abs() % greens.length], lift);
}

/// A leafy street tree: tapered trunk, visible root flare and a canopy of
/// overlapping shaded spheres clustered above it so it reads as a real
/// volume from every side.
void _addTree(
  List<_Item> items,
  _Frame f,
  double x,
  double y,
  double size,
  int seed,
) {
  final k = (size / 132.0).clamp(0.7, 1.25);
  final trunkH = 72.0 * k;
  final trunkW = 15.0 * k;
  final cam = f.cam;
  final dist = math.sqrt((x - cam.x) * (x - cam.x) + (y - cam.y) * (y - cam.y));
  final near = dist < 650;
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(x, y), width: trunkW, height: trunkW),
    0,
    trunkH,
    const Color(0xFF6B4526),
    topColor: const Color(0xFF7D5432),
    plinth: near ? const Color(0xFF4E321C) : null,
    plinthH: 16 * k,
    cornice: near ? const Color(0xFF5A3A20) : null,
    corniceH: 5,
    drawTop: false,
    finish: near ? _WallFinish.wood : _WallFinish.plain,
  );
  if (dist < 1400) {
    // Root flare / mulch circle.
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(
        center: Offset(x, y),
        width: trunkW + 12,
        height: trunkW + 12,
      ),
      0,
      5,
      const Color(0xFF5A4128),
      topColor: const Color(0xFF6D5132),
      drawTop: true,
    );
  }
  // Main canopy mass plus offset lobes. Distant trees skip most lobes so
  // far streets and parks do not pay for invisible detail.
  final canopyBase = 95.0 * k;
  final r = 44.0 * k;
  _addSphere(
    items,
    f,
    x,
    y,
    canopyBase + r * 0.62,
    r,
    _foliageTone(seed, 0.0),
    bias: 0.18,
    highlight: 0.7,
  );
  final lobes = [
    (-0.62, 0.18, 0.24, 0.72, 0.10),
    (0.60, -0.22, 0.20, 0.70, -0.06),
    (0.12, 0.58, 0.28, 0.68, -0.02),
    (-0.18, -0.56, 0.34, 0.66, 0.14),
    (0.36, 0.20, 0.78, 0.56, 0.24),
    (-0.32, -0.10, 0.84, 0.58, 0.22),
  ];
  final lobeCount = dist < 500 ? lobes.length : (dist < 950 ? 3 : 1);
  for (var i = 0; i < lobeCount; i++) {
    final lobe = lobes[i];
    final lx = x + lobe.$1 * r;
    final ly = y + lobe.$2 * r;
    final lz = canopyBase + lobe.$4 * r + lobe.$3 * r * 0.4;
    _addSphere(
      items,
      f,
      lx,
      ly,
      lz,
      lobe.$4 * r,
      _foliageTone(seed + i * 3 + 1, lobe.$5),
      bias: 0.16 + i * 0.012,
      highlight: 0.62,
    );
  }
  // A few dark lower leaves to ground the canopy.
  if (dist < 750) {
    _addSphere(
      items,
      f,
      x - r * 0.42,
      y + r * 0.30,
      canopyBase + r * 0.20,
      r * 0.40,
      _foliageTone(seed + 2, -0.2),
      bias: 0.12,
      highlight: 0.3,
    );
  }
  if (dist < 450) {
    _addSphere(
      items,
      f,
      x + r * 0.46,
      y + r * 0.26,
      canopyBase + r * 0.18,
      r * 0.36,
      _foliageTone(seed + 4, -0.24),
      bias: 0.11,
      highlight: 0.3,
    );
  }
}

void _addBench(List<_Item> items, _Frame f, StreetProp prop) {
  final d = prop.decoration;
  final w = d.size.clamp(60.0, 110.0);
  final depth = 26.0;
  final l = _Local(d.x, d.y, 1, 0);
  // Backrest side: benches south of the road face north (-y), so the back
  // sits on the +y side; the opposite for north-side benches.
  final backT = prop.facesNorth ? 1.0 : -1.0;
  final wood = const Color(0xFF9B6B3E);
  final woodLight = const Color(0xFFB27C49);
  final metal = const Color(0xFF2E3238);
  final zSeat = 22.0;
  // Seat slats.
  for (var i = 0; i < 3; i++) {
    final t = (i - 1) * (depth / 3.4);
    _addOrientedBox(
      items,
      f,
      l,
      s0: -w / 2,
      s1: w / 2,
      t0: t - depth / 7.6,
      t1: t + depth / 7.6,
      z0: zSeat - 3,
      z1: zSeat,
      color: i == 1 ? woodLight : wood,
      topColor: _tone(woodLight, 0.2),
      plinth: _tone(wood, -0.28),
      plinthH: 2,
      drawTop: true,
    );
  }
  // Backrest slats leaning slightly back.
  for (var i = 0; i < 3; i++) {
    final z = zSeat + 9 + i * 9.0;
    final t = backT * (depth * 0.42 + i * 2.0);
    _addOrientedBox(
      items,
      f,
      l,
      s0: -w / 2,
      s1: w / 2,
      t0: t - 3.2,
      t1: t + 3.2,
      z0: z,
      z1: z + 6.5,
      color: wood,
      topColor: woodLight,
      plinth: _tone(wood, -0.3),
      plinthH: 1.6,
      cornice: _tone(wood, 0.16),
      corniceH: 1.4,
    );
  }
  // Cast iron legs and arm rests.
  for (final sx in const [-1.0, 1.0]) {
    final s = sx * (w / 2 - 9);
    _addOrientedBox(
      items,
      f,
      l,
      s0: s - 3,
      s1: s + 3,
      t0: -depth * 0.46,
      t1: backT * depth * 0.5,
      z0: 0,
      z1: 3.5,
      color: metal,
      topColor: _tone(metal, 0.18),
    );
    _addOrientedBox(
      items,
      f,
      l,
      s0: s - 2.4,
      s1: s + 2.4,
      t0: -depth * 0.42,
      t1: -depth * 0.42 + 4,
      z0: 0,
      z1: zSeat,
      color: metal,
      drawTop: false,
    );
    _addOrientedBox(
      items,
      f,
      l,
      s0: s - 2.4,
      s1: s + 2.4,
      t0: backT * depth * 0.42 - 2.6,
      t1: backT * depth * 0.42 + 2.6,
      z0: 0,
      z1: zSeat + 36,
      color: metal,
      drawTop: true,
    );
    // Armrest.
    _addOrientedBox(
      items,
      f,
      l,
      s0: s - 3.4,
      s1: s + 3.4,
      t0: -depth * 0.44,
      t1: backT * depth * 0.5,
      z0: zSeat + 14,
      z1: zSeat + 18,
      color: metal,
      topColor: _tone(metal, 0.22),
      plinth: _tone(metal, -0.2),
      plinthH: 1.5,
    );
  }
}

void _addLamp(List<_Item> items, _Frame f, StreetProp prop) {
  final d = prop.decoration;
  final x = d.x;
  final y = d.y;
  const post = Color(0xFF2E343B);
  const postLight = Color(0xFF4A525C);
  // Base.
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(x, y), width: 12, height: 12),
    0,
    20,
    postLight,
    topColor: _tone(postLight, 0.16),
    plinth: _tone(post, -0.2),
    plinthH: 5,
    drawTop: true,
  );
  // Tapered pole: lower and upper sections.
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(x, y), width: 7, height: 7),
    20,
    96,
    post,
    topColor: _tone(post, 0.18),
    cornice: postLight,
    corniceH: 3,
    drawTop: false,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(x, y), width: 5, height: 5),
    96,
    154,
    post,
    topColor: _tone(post, 0.18),
    drawTop: false,
  );
  // Arm reaching toward the nearest highway.
  var armDir = 1.0;
  var bestDist = double.infinity;
  for (final top in kHighwayTops) {
    final center = top + kHighwayHeight / 2;
    final dd = (center - y).abs();
    if (dd < bestDist) {
      bestDist = dd;
      armDir = center < y ? -1.0 : 1.0;
    }
  }
  final armY = y + armDir * 22;
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(x, y + armDir * 11), width: 4.5, height: 24),
    152,
    156,
    post,
    topColor: postLight,
    drawTop: true,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(x, armY), width: 14, height: 20),
    146,
    154,
    post,
    topColor: postLight,
    cornice: postLight,
    corniceH: 2,
    drawTop: true,
  );
  // Diffuser under the housing.
  final lit = f.lampsOn;
  final glass = lit ? const Color(0xFFFFF1C2) : const Color(0xFFE8ECEA);
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(x, armY), width: 10, height: 14),
    144,
    147,
    glass,
    topColor: glass,
    drawTop: false,
  );
  _addSphere(
    items,
    f,
    x,
    armY,
    141.5,
    5.5,
    lit ? const Color(0xFFFFE7A4) : const Color(0xFFF4F6F2),
    bias: 0.5,
    highlight: lit ? 1.0 : 0.6,
  );
  if (lit) {
    _addGlow(
      items,
      f,
      x,
      armY,
      141,
      64,
      const Color(0xFFFFD98A).withValues(alpha: 0.42),
      bias: 0.8,
    );
  }
}

void _addHydrant(List<_Item> items, _Frame f, StreetProp prop) {
  final d = prop.decoration;
  final x = d.x;
  final y = d.y;
  const red = Color(0xFFC93A2C);
  const redDark = Color(0xFF8E241A);
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(x, y), width: 18, height: 18),
    0,
    4,
    redDark,
    topColor: _tone(redDark, 0.14),
  );
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(x, y), width: 13, height: 13),
    4,
    28,
    red,
    topColor: red,
    plinth: redDark,
    plinthH: 4,
    cornice: _tone(red, 0.18),
    corniceH: 3,
    drawTop: false,
  );
  // Side nozzles.
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(x - 9, y), width: 8, height: 8),
    17,
    23,
    _tone(red, -0.08),
    topColor: _tone(red, 0.12),
    drawTop: true,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(x + 9, y), width: 8, height: 8),
    17,
    23,
    _tone(red, -0.08),
    topColor: _tone(red, 0.12),
    drawTop: true,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(x, y), width: 17, height: 17),
    28,
    32,
    _tone(red, 0.06),
    topColor: _tone(red, 0.2),
    drawTop: true,
  );
  _addSphere(items, f, x, y, 35, 8, _tone(red, 0.1), bias: 0.26, rim: redDark);
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(x, y), width: 5, height: 5),
    42,
    47,
    _tone(red, 0.2),
    topColor: _tone(red, 0.3),
    drawTop: true,
  );
}

void _addBush(List<_Item> items, _Frame f, StreetProp prop, int seed) {
  final d = prop.decoration;
  final r = d.size * 0.30;
  _addSphere(
    items,
    f,
    d.x,
    d.y,
    r * 0.72,
    r,
    _foliageTone(seed, 0.02),
    bias: 0.16,
    highlight: 0.55,
  );
  _addSphere(
    items,
    f,
    d.x - r * 0.72,
    d.y + r * 0.16,
    r * 0.56,
    r * 0.68,
    _foliageTone(seed + 1, -0.06),
    bias: 0.14,
    highlight: 0.5,
  );
  _addSphere(
    items,
    f,
    d.x + r * 0.74,
    d.y - r * 0.12,
    r * 0.52,
    r * 0.66,
    _foliageTone(seed + 2, 0.06),
    bias: 0.15,
    highlight: 0.5,
  );
  _addSphere(
    items,
    f,
    d.x + r * 0.1,
    d.y - r * 0.6,
    r * 0.46,
    r * 0.58,
    _foliageTone(seed + 3, -0.1),
    bias: 0.13,
    highlight: 0.45,
  );
}

void _addFlowers(List<_Item> items, _Frame f, StreetProp prop, int seed) {
  final d = prop.decoration;
  final rnd = math.Random(seed * 7919 + 13);
  const petalColors = [
    Color(0xFFE85D75),
    Color(0xFFF2C94C),
    Color(0xFFF7F1E8),
    Color(0xFFB57EDC),
    Color(0xFFF08A4B),
  ];
  // Low green base.
  _addSphere(
    items,
    f,
    d.x,
    d.y,
    d.size * 0.18,
    d.size * 0.34,
    const Color(0xFF4A8444),
    bias: 0.12,
    highlight: 0.4,
  );
  final n = 14;
  for (var i = 0; i < n; i++) {
    final a = rnd.nextDouble() * math.pi * 2;
    final rr = math.sqrt(rnd.nextDouble()) * d.size * 0.32;
    final fx = d.x + math.cos(a) * rr;
    final fy = d.y + math.sin(a) * rr;
    final fz = d.size * 0.26 + rnd.nextDouble() * d.size * 0.14;
    final color = petalColors[rnd.nextInt(petalColors.length)];
    _addSphere(
      items,
      f,
      fx,
      fy,
      fz,
      d.size * 0.085,
      color,
      bias: 0.22 + i * 0.004,
      highlight: 0.65,
      rim: _tone(color, -0.25),
    );
  }
}

void _addStreetProp(List<_Item> items, _Frame f, StreetProp prop) {
  final d = prop.decoration;
  if (!_inView(f, d.x, d.y, math.max(36.0, d.size * 0.6), maxDistance: 2300)) {
    return;
  }
  final c = f.cam.toCam(d.x, d.y, 0);
  if (c.dep < _Cam.near) return;
  final seed = (d.x * 7 + d.y * 3).round();
  // Painted sprites replace the hand-built shapes once the image is decoded;
  // before that (and for shapes with no art) the procedural 3D version runs.
  // Benches keep the 3D model so they read from every angle.
  if (d.kind != 'bench' && _addStreetPropSprite(items, f, prop)) return;
  switch (d.kind) {
    case 'tree':
      _addTree(items, f, d.x, d.y, d.size, seed);
    case 'bench':
      _addBench(items, f, prop);
    case 'lamp':
      _addLamp(items, f, prop);
    case 'hydrant':
      _addHydrant(items, f, prop);
    case 'bush':
      _addBush(items, f, prop, seed);
    case 'flowers':
      _addFlowers(items, f, prop, seed);
  }
}

/// Draws tree / bench / lamp / hydrant art as an upright 3D cutout using the
/// same sprite as the top-down map. Returns false when that image is not
/// ready yet or the kind has no sprite, so the procedural fallback stays.
bool _addStreetPropSprite(List<_Item> items, _Frame f, StreetProp prop) {
  final d = prop.decoration;
  final asset = prop.artAsset;
  // Benches always use the full 3D model: a flat picture panel loses the
  // slats, legs and backrest when seen from the side or up close.
  if (asset == null || d.kind == 'bench') return false;
  final img = _assetImage(asset);
  if (img == null) return false;
  // Heights in world units (eye height 62, two-storey shop 178). The
  // picture width follows its own aspect ratio, so no sprite is squashed.
  final double height;
  final bool sway;
  switch (d.kind) {
    case 'tree':
      height = 236;
      sway = true;
    case 'lamp':
      height = 212;
      sway = false;
    case 'hydrant':
      height = 44;
      sway = false;
    default:
      return false;
  }
  final width = height * img.width / img.height;
  return _addSpriteBillboard(
    items,
    f,
    asset: asset,
    x: d.x,
    y: d.y,
    width: width,
    height: height,
    depthBias: 0.12,
    maxDistance: 2300,
    sway: sway ? 0.012 : 0,
    shadow: true,
  );
}

void _addTrashBin(List<_Item> items, _Frame f, TrashBinProp bin) {
  final d = bin.decoration;
  final c = f.cam.toCam(d.x, d.y, 0);
  if (c.dep < _Cam.near || c.dep > 1400) return;
  final p = f.cam.project(c);
  if (p.dx < -80 || p.dx > f.screen.width + 80) return;
  final green = ((d.x + d.y).round() % 2) == 0;
  final body = green ? const Color(0xFF2E8B57) : const Color(0xFF3A7CA5);
  final dark = _tone(body, -0.32);
  final l = _Local(d.x, d.y, 1, 0);
  // Body.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -17,
    s1: 17,
    t0: -13,
    t1: 13,
    z0: 4,
    z1: 32,
    color: body,
    topColor: _tone(body, 0.12),
    sideColors: {
      _BoxSide.front: _tone(body, 0.08),
      _BoxSide.back: _tone(body, -0.12),
      _BoxSide.left: _tone(body, -0.06),
      _BoxSide.right: _tone(body, -0.16),
    },
    cornice: _tone(body, 0.18),
    corniceH: 3,
    plinth: dark,
    plinthH: 5,
    drawTop: false,
    panels: {
      _BoxSide.front: [
        _Panel(
          u: 7,
          z: 22,
          w: 20,
          h: 5,
          color: const Color(0xFF15191E),
          bias: 0.08,
        ),
        _Panel(u: 9, z: 9, w: 16, h: 9, color: _tone(body, 0.28), bias: 0.08),
      ],
      _BoxSide.back: [
        _Panel(
          u: 7,
          z: 22,
          w: 20,
          h: 5,
          color: const Color(0xFF15191E),
          bias: 0.08,
        ),
      ],
    },
  );
  // Feet.
  for (final sx in const [-12.0, 12.0]) {
    _addOrientedBox(
      items,
      f,
      l,
      s0: sx - 3,
      s1: sx + 3,
      t0: -11,
      t1: -7,
      z0: 0,
      z1: 4,
      color: dark,
      drawTop: false,
    );
    _addOrientedBox(
      items,
      f,
      l,
      s0: sx - 3,
      s1: sx + 3,
      t0: 7,
      t1: 11,
      z0: 0,
      z1: 4,
      color: dark,
      drawTop: false,
    );
  }
  // Domed lid.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -19,
    s1: 19,
    t0: -15,
    t1: 15,
    z0: 32,
    z1: 37,
    color: _tone(body, 0.06),
    topColor: _tone(body, 0.22),
    plinth: dark,
    plinthH: 2,
    drawTop: true,
  );
  _addOrientedBox(
    items,
    f,
    l,
    s0: -12,
    s1: 12,
    t0: -9,
    t1: 9,
    z0: 37,
    z1: 41,
    color: _tone(body, 0.12),
    topColor: _tone(body, 0.28),
    drawTop: true,
  );
}

void _addAtm(List<_Item> items, _Frame f, AtmProp atm) {
  final rect = atm.toRect();
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  final c = f.cam.toCam(cx, cy, 0);
  if (c.dep < _Cam.near || c.dep > 1500) return;
  final p = f.cam.project(c);
  if (p.dx < -100 || p.dx > f.screen.width + 100) return;
  final l = _Local(cx, cy, 0, 1);
  const body = Color(0xFF2D5F7E);
  const bodyLight = Color(0xFF3F7D9E);
  const trim = Color(0xFFDCE5EA);
  final lit = f.windowsLit;
  final screen = lit ? const Color(0xFF9FE4FF) : const Color(0xFF7FC7E8);
  _addOrientedBox(
    items,
    f,
    l,
    s0: -24,
    s1: 24,
    t0: -22,
    t1: 22,
    z0: 0,
    z1: 96,
    color: body,
    topColor: _tone(bodyLight, 0.2),
    sideColors: {
      _BoxSide.front: bodyLight,
      _BoxSide.back: _tone(body, -0.15),
      _BoxSide.left: _tone(body, -0.06),
      _BoxSide.right: _tone(body, -0.18),
    },
    cornice: trim,
    corniceH: 7,
    plinth: _tone(body, -0.35),
    plinthH: 8,
    drawTop: true,
  );
  // Top cap / roof lip.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -28,
    s1: 28,
    t0: -26,
    t1: 26,
    z0: 96,
    z1: 103,
    color: trim,
    topColor: const Color(0xFFF2F6F8),
    plinth: _tone(trim, -0.24),
    plinthH: 3,
    drawTop: true,
  );
  // Front face details (facing south, +y).
  final face = _orientedBoxFaces(l, -24, 24, -22, 22, 96).front;
  final panels = <_Panel>[
    // Header band.
    _Panel(
      u: 6,
      z: 78,
      w: 36,
      h: 14,
      color: const Color(0xFF1B3F56),
      bias: 0.08,
    ),
    // Screen bezel and screen.
    _Panel(
      u: 9,
      z: 44,
      w: 30,
      h: 26,
      color: const Color(0xFF14222E),
      bias: 0.08,
    ),
    _Panel(u: 12, z: 47, w: 24, h: 18, color: screen, bias: 0.1),
    // Keypad.
    _Panel(
      u: 12,
      z: 27,
      w: 24,
      h: 11,
      color: const Color(0xFF9AAAB6),
      bias: 0.08,
    ),
    _Panel(u: 14, z: 30, w: 6, h: 5, color: const Color(0xFF2A3742), bias: 0.1),
    _Panel(u: 22, z: 30, w: 6, h: 5, color: const Color(0xFF2A3742), bias: 0.1),
    _Panel(u: 30, z: 30, w: 4, h: 5, color: const Color(0xFF2A3742), bias: 0.1),
    // Cash slot.
    _Panel(
      u: 10,
      z: 18,
      w: 28,
      h: 5,
      color: const Color(0xFF11181F),
      bias: 0.08,
    ),
    _Panel(
      u: 12,
      z: 19.5,
      w: 24,
      h: 1.6,
      color: const Color(0xFF2BB673),
      bias: 0.1,
    ),
  ];
  _addWall3(
    items,
    f,
    face,
    0,
    96,
    bodyLight,
    panels: panels,
    chunk: 999,
    depthBias: 0.02,
    wall: false,
  );
  final textP = _facePoint(face, 24, 85, 0.6);
  final faceDepth = f.cam.depthOf(textP.$1, textP.$2);
  _addSignText(
    items,
    f,
    wx: textP.$1,
    wy: textP.$2,
    wz: textP.$3,
    wallDepth: faceDepth,
    text: 'ATM',
    width: 34,
    height: 12,
    color: const Color(0xFF9FE4FF),
  );
  // Illuminated sign strip at night.
  if (lit) {
    final gp = _facePoint(face, 24, 92, 3);
    _addGlow(
      items,
      f,
      gp.$1,
      gp.$2,
      gp.$3,
      42,
      const Color(0xFF6FD3FF).withValues(alpha: 0.3),
    );
  }
  _addLabel(items, f, cx, cy, 128, 'ATM');
}

// ---------------------------------------------------------------------------
// Entrance gates: 3D pillars, finials, arch and sliding barred leaves
// ---------------------------------------------------------------------------

void _addGateFinial(
  List<_Item> items,
  _Frame f,
  EntranceGate gate,
  double x,
  double y,
  double z,
) {
  final theme = gate.theme;
  switch (theme.finial) {
    case GateFinial.lantern:
      _addRectBlock(
        items,
        f,
        Rect.fromCenter(center: Offset(x, y), width: 13, height: 13),
        z,
        z + 5,
        theme.accent,
        topColor: _tone(theme.accent, 0.22),
        drawTop: true,
      );
      final lit = f.lampsOn;
      _addRectBlock(
        items,
        f,
        Rect.fromCenter(center: Offset(x, y), width: 9, height: 9),
        z + 5,
        z + 16,
        lit ? const Color(0xFFFFE7A4) : const Color(0xFFF1E7D0),
        topColor: const Color(0xFFFFF3CE),
        drawTop: false,
      );
      _addRectBlock(
        items,
        f,
        Rect.fromCenter(center: Offset(x, y), width: 13, height: 13),
        z + 16,
        z + 20,
        theme.cap,
        topColor: _tone(theme.cap, 0.2),
        drawTop: true,
      );
      _addSphere(
        items,
        f,
        x,
        y,
        z + 23,
        5,
        theme.accent,
        bias: 0.4,
        rim: _tone(theme.accent, -0.3),
      );
      if (lit) {
        _addGlow(
          items,
          f,
          x,
          y,
          z + 11,
          46,
          theme.light.withValues(alpha: 0.42),
        );
      }
    case GateFinial.ball:
      _addRectBlock(
        items,
        f,
        Rect.fromCenter(center: Offset(x, y), width: 12, height: 12),
        z,
        z + 4,
        theme.accent,
        topColor: _tone(theme.accent, 0.22),
        drawTop: true,
      );
      _addSphere(
        items,
        f,
        x,
        y,
        z + 12,
        8.5,
        theme.accent,
        bias: 0.36,
        rim: _tone(theme.accent, -0.32),
      );
    case GateFinial.spear:
      _addRectBlock(
        items,
        f,
        Rect.fromCenter(center: Offset(x, y), width: 10, height: 10),
        z,
        z + 5,
        theme.accent,
        topColor: _tone(theme.accent, 0.2),
        drawTop: true,
      );
      _addPolyline3D(
        items,
        f,
        [(x, y, z + 5), (x, y, z + 28)],
        color: theme.accent,
        widthWorld: 3.4,
        minPx: 1.2,
        maxPx: 5,
        bias: 0.34,
      );
      _addPolyline3D(
        items,
        f,
        [
          (x - 7, y, z + 5),
          (x - 7, y, z + 15),
          (x, y, z + 26),
          (x + 7, y, z + 15),
          (x + 7, y, z + 5),
        ],
        color: theme.accent,
        widthWorld: 2.4,
        minPx: 1,
        maxPx: 4,
        bias: 0.34,
      );
  }
}

void _addGateArch(
  List<_Item> items,
  _Frame f,
  EntranceGate gate,
  double span,
  double baseZ,
) {
  final theme = gate.theme;
  final y = gate.gateY;
  final x = gate.doorX;
  // Outward normal of the doorway; the gate line runs across it.
  final ox = gate.doorOnLeft ? -1.0 : 0.0;
  final oy = gate.doorOnLeft ? 0.0 : (gate.doorOnTop ? -1.0 : 1.0);
  final local = _Local(x, y, ox, oy);
  // local t axis = right of the outward normal; the arch is symmetric.
  _P3 pt(double t, double z, [double out = 0]) => local.p(out, t, z);

  switch (theme.arch) {
    case GateArch.flat:
      _addOrientedBox(
        items,
        f,
        local,
        s0: -5,
        s1: 6,
        t0: -span,
        t1: span,
        z0: baseZ,
        z1: baseZ + 15,
        color: theme.accent,
        topColor: _tone(theme.accent, 0.24),
        plinth: _tone(theme.accent, -0.28),
        plinthH: 3,
        cornice: _tone(theme.accent, 0.16),
        corniceH: 3,
        chunk: 8,
      );
    case GateArch.timber:
      final wood = theme.cap;
      _addOrientedBox(
        items,
        f,
        local,
        s0: -6,
        s1: 7,
        t0: -span,
        t1: span,
        z0: baseZ,
        z1: baseZ + 16,
        color: wood,
        topColor: _tone(wood, 0.2),
        plinth: _tone(wood, -0.3),
        plinthH: 3,
        finish: _WallFinish.wood,
        chunk: 8,
      );
      for (final side in const [-1.0, 1.0]) {
        _addPolyline3D(
          items,
          f,
          [
            pt(side * (span - 8), baseZ, 3),
            pt(side * (span - 46), baseZ - 24, 3),
          ],
          color: wood,
          widthWorld: 6,
          minPx: 2,
          maxPx: 9,
          bias: 0.3,
        );
      }
    case GateArch.arch:
    case GateArch.gothic:
      final gothic = theme.arch == GateArch.gothic;
      final rise = gothic ? 44.0 : 24.0;
      final steps = 12;
      final backCol = _tone(theme.accent, -0.06);
      final frontCol = _tone(theme.accent, 0.12);
      final topCol = _tone(theme.accent, 0.24);
      // Two half arcs meeting at the apex (pointed for gothic, round for arch).
      for (var i = 0; i < steps; i++) {
        final t0 = i / steps;
        final t1 = (i + 1) / steps;
        double zAt(double t, double offset) {
          if (gothic) {
            return baseZ + rise * (0.35 + 0.65 * math.sqrt(1 - t * t)) + offset;
          }
          return baseZ + rise * math.sqrt(math.max(0.0, 1 - t * t)) + offset;
        }

        for (final side in const [-1.0, 1.0]) {
          final a0 = side * span * (1 - t0);
          final a1 = side * span * (1 - t1);
          final z0 = zAt(t0, 0);
          final z1 = zAt(t1, 0);
          // Each small arch piece sorts at its own depth, so the wall or
          // painted facade beside the doorway can never cover the part of
          // the arch nearest the camera.
          final mid = pt((a0 + a1) / 2, (z0 + z1) / 2 + 7, 0.5);
          final segDepth = f.cam.depthOf(mid.$1, mid.$2);
          _addWorldPoly(
            items,
            f,
            [
              pt(a0, z0, -3),
              pt(a1, z1, -3),
              pt(a1, z1 + 14, -3),
              pt(a0, z0 + 14, -3),
            ],
            backCol,
            sortDepth: segDepth,
            bias: 0.06,
          );
          _addWorldPoly(
            items,
            f,
            [
              pt(a0, z0 + 14, 4),
              pt(a1, z1 + 14, 4),
              pt(a1, z1, 4),
              pt(a0, z0, 4),
            ],
            frontCol,
            sortDepth: segDepth,
            bias: 0.06,
          );
          _addWorldPoly(
            items,
            f,
            [
              pt(a0, z0 + 14, 4),
              pt(a1, z1 + 14, 4),
              pt(a1, z1 + 14, -3),
              pt(a0, z0 + 14, -3),
            ],
            topCol,
            sortDepth: segDepth,
            bias: 0.04,
          );
        }
      }
      if (gothic) {
        // Small stone gable block at the apex.
        _addRectBlock(
          items,
          f,
          Rect.fromCenter(
            center: Offset(x, y),
            width: gate.doorOnLeft ? 10 : 14,
            height: gate.doorOnLeft ? 14 : 10,
          ),
          baseZ + rise + 2,
          baseZ + rise + 14,
          _tone(theme.accent, 0.04),
          topColor: _tone(theme.accent, 0.24),
          drawTop: true,
        );
      }
  }

  // Emblem medallion on the arch. The flat and timber beams sit just above
  // the eye, so their emblem is mounted on the beam face instead of hanging
  // below it: nothing hangs at head height in the gateway where the player
  // walks, so the camera cannot pass through and clip the emblem away.
  final medZ = switch (theme.arch) {
    GateArch.flat => baseZ + 8,
    GateArch.timber => baseZ + 8.5,
    GateArch.arch => baseZ + 12,
    GateArch.gothic => baseZ + 20,
  };
  final medR = switch (theme.arch) {
    GateArch.flat || GateArch.timber => 7.5,
    _ => 11.0,
  };
  if (medZ > 30) {
    final center = pt(0, medZ, 6);
    final depth = f.objectDepth ?? f.cam.depthOf(center.$1, center.$2);
    final k = medR / 11.0;
    _addDisc3D(
      items,
      f,
      center: center,
      ux: local.rx,
      uy: local.ry,
      radius: medR,
      color: theme.accent,
      segments: 18,
      bias: 0.24,
      sortDepth: depth,
      strokeColor: _tone(theme.accent, -0.34),
      strokeWidth: 1.6,
    );
    _addDisc3D(
      items,
      f,
      center: pt(0, medZ, 0.5),
      ux: local.rx,
      uy: local.ry,
      radius: 7 * k,
      color: _tone(theme.accent, 0.2),
      segments: 14,
      bias: 0.28,
      sortDepth: depth,
    );
    // Tiny emblem mark.
    _addPolyline3D(
      items,
      f,
      [
        pt(-4 * k, medZ, 7),
        pt(0, medZ + 4.5 * k, 7),
        pt(4 * k, medZ, 7),
        pt(0, medZ - 4.5 * k, 7),
        pt(-4 * k, medZ, 7),
      ],
      color: _tone(theme.accent, -0.42),
      widthWorld: 2.0,
      minPx: 0.9,
      maxPx: 3.2,
      sortDepth: depth,
      bias: 0.4,
    );
  }
}

void _addGate(List<_Item> items, _Frame f, EntranceGate gate) {
  final theme = gate.theme;
  final x = gate.doorX;
  final y = gate.gateY;
  // Keep the gate while any part of it is still in front of the camera, even
  // if its centre point sits just behind the near plane.
  if (!_inView(f, x, y, 150, maxDistance: 2300)) return;
  // Every part of the gate sorts on its own depth, like the walls around it.
  // One depth for the whole gate let the wall or facade on the near side
  // cover a pillar, arch or leaf when the player looked at the gate from an
  // angle. Clear any shared depth inherited from the caller.
  final prevDepth = f.objectDepth;
  f.objectDepth = null;
  // Gate parts sit right on the gate line the player walks through and
  // stands beside in the doorway court. They use a tighter near plane while
  // drawing so the pillars and arch do not disappear when the eye comes
  // within the normal near distance of the gate.
  final prevNear = f.near;
  f.near = 1.5;
  final offset = EntranceGate.openHalf + EntranceGate.pillarW / 2 + 1;
  // Local frame along the gate line: s runs from pillar to pillar.
  final l = gate.doorOnLeft ? _Local(x, y, 0, 1) : _Local(x, y, 1, 0);
  // Pillars either side of the opening.
  for (final side in const [-1.0, 1.0]) {
    final sx = side * offset;
    _addOrientedBox(
      items,
      f,
      l,
      s0: sx - EntranceGate.pillarW / 2,
      s1: sx + EntranceGate.pillarW / 2,
      t0: -EntranceGate.pillarW / 2,
      t1: EntranceGate.pillarW / 2,
      z0: 0,
      z1: EntranceGate.pillarH,
      color: theme.pillar,
      finish: _WallFinish.stone,
      cornice: theme.cap,
      corniceH: 8,
      plinth: theme.pillarShade,
      plinthH: 9,
      topColor: _tone(theme.pillar, 0.14),
      chunk: 8,
      drawTop: true,
    );
    // Pillar cap slab.
    _addOrientedBox(
      items,
      f,
      l,
      s0: sx - EntranceGate.pillarW / 2 - 3,
      s1: sx + EntranceGate.pillarW / 2 + 3,
      t0: -EntranceGate.pillarW / 2 - 3,
      t1: EntranceGate.pillarW / 2 + 3,
      z0: EntranceGate.pillarH,
      z1: EntranceGate.pillarH + 6,
      color: theme.cap,
      topColor: _tone(theme.cap, 0.22),
      plinth: _tone(theme.cap, -0.24),
      plinthH: 2,
      chunk: 8,
      drawTop: true,
    );
    final pillar = l.xy(side * offset, 0);
    _addGateFinial(
      items,
      f,
      gate,
      pillar.$1,
      pillar.$2,
      EntranceGate.pillarH + 6,
    );
    // Side railing running from the pillar outward.
    final railOut = side * (offset + EntranceGate.pillarW / 2 + 26);
    _addOrientedBox(
      items,
      f,
      l,
      s0: side > 0 ? sx + EntranceGate.pillarW / 2 : railOut,
      s1: side > 0 ? railOut : sx - EntranceGate.pillarW / 2,
      t0: -2.2,
      t1: 2.2,
      z0: 46,
      z1: 51,
      color: theme.metal,
      topColor: _tone(theme.metal, 0.24),
      plinth: _tone(theme.metal, -0.25),
      plinthH: 1.6,
      chunk: 8,
    );
    _addOrientedBox(
      items,
      f,
      l,
      s0: side > 0 ? sx + EntranceGate.pillarW / 2 : railOut,
      s1: side > 0 ? railOut : sx - EntranceGate.pillarW / 2,
      t0: -2.2,
      t1: 2.2,
      z0: 10,
      z1: 14,
      color: theme.metal,
      topColor: _tone(theme.metal, 0.2),
      chunk: 8,
    );
    for (final k in const [0.3, 0.65]) {
      final post = l.xy(
        sx + side * EntranceGate.pillarW / 2 + side * 26 * k,
        0,
      );
      _addRectBlock(
        items,
        f,
        Rect.fromCenter(
          center: Offset(post.$1, post.$2),
          width: 3.6,
          height: 3.6,
        ),
        10,
        46,
        theme.metal,
        drawTop: false,
      );
    }
  }
  // Arch spanning the pillars.
  _addGateArch(
    items,
    f,
    gate,
    EntranceGate.openHalf + EntranceGate.pillarW / 2 + 1,
    EntranceGate.pillarH + 10,
  );

  // Sliding barred leaves across the opening; each leaf retracts toward its
  // pillar as the gate opens, just like the top-down view.
  final open = gate.openAmount.clamp(0.0, 1.0);
  final gap = EntranceGate.openHalf * 2 - 8;
  // The leaves slide back toward the pillars as the gate opens, but keep a
  // small folded width so the barred gate never vanishes completely while
  // the player walks through the doorway.
  final leafW = math.max(10.0, (gap / 2) * (1 - open));
  const barH = 56.0;
  final ox = gate.doorOnLeft ? -1.0 : 0.0;
  final oy = gate.doorOnLeft ? 0.0 : (gate.doorOnTop ? -1.0 : 1.0);
  final face = gate.doorOnLeft
      ? _Face(x, y - gap / 2, x, y + gap / 2, ox, oy)
      : _Face(x - gap / 2, y, x + gap / 2, y, ox, oy);
  for (final left in const [true, false]) {
    final u0 = left ? 0.0 : gap - leafW;
    final panels = <_Panel>[
      _Panel(u: u0, z: barH - 6, w: leafW, h: 5, color: theme.metal, bias: 0.1),
      _Panel(u: u0, z: 5, w: leafW, h: 5, color: theme.metal, bias: 0.1),
      _Panel(
        u: u0 + 2,
        z: barH - 14,
        w: leafW - 4,
        h: 2.4,
        color: _tone(theme.metal, 0.24),
        bias: 0.1,
      ),
      _Panel(u: u0, z: 17, w: 2, h: barH - 23, color: theme.accent, bias: 0.1),
      _Panel(
        u: u0 + leafW - 2,
        z: 17,
        w: 2,
        h: barH - 23,
        color: theme.accent,
        bias: 0.1,
      ),
    ];
    const bars = 5;
    for (var i = 0; i < bars; i++) {
      final bu = u0 + (leafW - 3.2) * (i / (bars - 1));
      panels.add(
        _Panel(
          u: bu,
          z: 5,
          w: 3.2,
          h: barH - 6,
          color: theme.metal,
          bias: 0.12,
        ),
      );
      panels.add(
        _Panel(
          u: bu + 0.7,
          z: 5,
          w: 1.0,
          h: barH - 6,
          color: _tone(theme.metal, 0.28),
          bias: 0.13,
        ),
      );
    }
    // Spear tips on the bars.
    _addWall3(
      items,
      f,
      face,
      4,
      barH,
      theme.metal,
      panels: panels,
      wall: false,
      chunk: 8,
    );
    // Each spear tip gets its own local depth: one shared depth for the whole
    // leaf let a wall on the near side hide the tips on the far side.
    for (var i = 0; i < bars; i++) {
      final along = u0 + leafW * (i / (bars - 1)) + 1.6;
      if (gate.doorOnLeft) {
        final tipY = y - gap / 2 + along;
        _addPolyline3D(
          items,
          f,
          [(x, tipY - 2.6, barH), (x, tipY, barH + 9), (x, tipY + 2.6, barH)],
          color: theme.accent,
          widthWorld: 2.2,
          minPx: 1,
          maxPx: 3.6,
          bias: 0.3,
        );
      } else {
        final tipX = x - gap / 2 + along;
        _addPolyline3D(
          items,
          f,
          [(tipX - 2.6, y, barH), (tipX, y, barH + 9), (tipX + 2.6, y, barH)],
          color: theme.accent,
          widthWorld: 2.2,
          minPx: 1,
          maxPx: 3.6,
          bias: 0.3,
        );
      }
    }
  }
  f.objectDepth = prevDepth;
  f.near = prevNear;
}

// ---------------------------------------------------------------------------
// Gate entry arrow: animated GTA-style marker floating over each gate
// ---------------------------------------------------------------------------

/// Hover height of the gate entry arrow. Kept low enough to stay on screen
/// when the player stands close to the gate, and clear of each arch/medallion.
double _gateArrowZ(GateTheme theme) {
  return switch (theme.arch) {
    GateArch.flat => EntranceGate.pillarH + 40.0,
    GateArch.timber => EntranceGate.pillarH + 40.0,
    GateArch.arch => EntranceGate.pillarH + 48.0,
    GateArch.gothic => EntranceGate.pillarH + 58.0,
  };
}

/// Floating golden arrow over a building gate, like the entry marker in
/// GTA San Andreas: it bobs above the arch, glows and twinkles while small
/// chevrons drift down toward the doorway and a beacon ring pulses on the
/// ground in the gateway, so the way in is clear from the street.
void _addGateEntryArrow(
  List<_Item> items,
  List<_Item> ground,
  _Frame f,
  EntranceGate gate,
) {
  final x = gate.doorX;
  final y = gate.gateY;
  if (!_inView(f, x, y, 170, maxDistance: 1700)) return;
  final cam = f.cam;
  final depth = cam.depthOf(x, y);
  if (!depth.isFinite) return;
  final t = f.time;
  final bob = math.sin(t * 2.6) * 4.5;
  final pulse = (math.sin(t * 3.4) + 1) / 2;
  final z = _gateArrowZ(gate.theme) + bob;
  final c = cam.toCam(x, y, z);
  if (c.dep < _Cam.near || c.dep > 1700) return;
  final p = cam.project(c);
  if (p.dx < -90 ||
      p.dx > f.screen.width + 90 ||
      p.dy < -90 ||
      p.dy > f.screen.height + 90) {
    return;
  }
  final scale = cam.focal / c.dep;
  const arrowTop = Color(0xFFFFF6B0);
  const arrowMid = Color(0xFFFFD23F);
  const arrowLow = Color(0xFFFF9F1C);
  const arrowEdge = Color(0xFF6A3F00);
  final accent = gate.theme.accent;

  // Soft pulsing halo behind the arrow.
  _addGlow(
    items,
    f,
    x,
    y,
    z,
    34 + 10 * pulse,
    Color.lerp(
      const Color(0xFFFFD24A),
      accent,
      0.25,
    )!.withValues(alpha: 0.30 + 0.16 * pulse),
    bias: 0.55,
    sortDepth: depth,
  );

  // Pulsing beacon ring + faint light pad on the ground in the gateway.
  const segs = 28;
  final ringR = 25 + 5 * pulse;
  const ringW = 3.0;
  final ringPolys = <(List<_P3>, Color)>[];
  for (var i = 0; i < segs; i++) {
    final a0 = i * 2 * math.pi / segs;
    final a1 = (i + 1) * 2 * math.pi / segs;
    final ri = math.max(ringR - ringW, 0.0);
    ringPolys.add((
      [
        (x + math.cos(a0) * ri, y + math.sin(a0) * ri, 0.42),
        (x + math.cos(a0) * ringR, y + math.sin(a0) * ringR, 0.42),
        (x + math.cos(a1) * ringR, y + math.sin(a1) * ringR, 0.42),
        (x + math.cos(a1) * ri, y + math.sin(a1) * ri, 0.42),
      ],
      const Color(0xFFFFD24A).withValues(alpha: 0.50 + 0.25 * pulse),
    ));
  }
  // The gateway floor ring and pad are ground decals: they go in the
  // low ground pass so they always sit below the gate, buildings and the
  // player's view.
  _addPolyBatch(ground, f, ringPolys, sortDepth: depth, bias: -0.2);
  _addGroundDisc(
    ground,
    f,
    cx: x,
    cy: y,
    radius: ringR - 4,
    z: 0.38,
    color: const Color(0xFFFFC83D).withValues(alpha: 0.10 + 0.06 * pulse),
    bias: -0.25,
  );

  items.add(
    _BillboardItem(
      px: p.dx,
      py: p.dy,
      scale: scale,
      depth: depth - 0.55,
      paintLocal: (canvas) {
        canvas.save();
        canvas.rotate(math.sin(t * 2.6) * 0.05);
        // Two chevrons sliding down toward the doorway.
        for (var k = 0; k < 2; k++) {
          final u = (t * 1.15 + k * 0.5) % 1.0;
          final cy = 21 + u * 13;
          final fade = (1 - u) * 0.7;
          final chev = Path()
            ..moveTo(-8, cy)
            ..lineTo(0, cy + 6)
            ..lineTo(8, cy);
          canvas.drawPath(
            chev,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.4
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round
              ..color = arrowMid.withValues(alpha: fade),
          );
        }
        // Arrow body: bright gold shaft and big downward head.
        final path = Path()
          ..moveTo(-4.5, -16)
          ..lineTo(4.5, -16)
          ..lineTo(4.5, 3)
          ..lineTo(11.5, 3)
          ..lineTo(0, 16)
          ..lineTo(-11.5, 3)
          ..lineTo(-4.5, 3)
          ..close();
        // Soft drop shadow under the arrow.
        canvas.save();
        canvas.translate(1.2, 2.0);
        canvas.drawPath(
          path,
          Paint()..color = Colors.black.withValues(alpha: 0.30),
        );
        canvas.restore();
        // Dark outline so it reads over any building color.
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..strokeJoin = StrokeJoin.round
            ..color = arrowEdge,
        );
        canvas.drawPath(
          path,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [arrowTop, arrowMid, arrowLow],
            ).createShader(const Rect.fromLTWH(-12, -16, 24, 32)),
        );
        // Glossy highlight along the shaft.
        canvas.drawLine(
          const Offset(-2.4, -12.5),
          const Offset(-2.4, 1.5),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.55)
            ..strokeWidth = 1.8
            ..strokeCap = StrokeCap.round,
        );
        // Three twinkling sparkles orbit the arrow.
        for (var s = 0; s < 3; s++) {
          final a = t * 2.1 + s * 2.094;
          final sx = math.cos(a) * 17;
          final sy = math.sin(a) * 5 - 5;
          final tw = 0.5 + 0.5 * math.sin(t * 5 + s * 2.1);
          final sr = 1.3 + 1.7 * tw;
          final star = Path();
          for (var j = 0; j < 8; j++) {
            final ang = j * math.pi / 4;
            final rr = j.isEven ? sr : sr * 0.4;
            final px = sx + math.cos(ang) * rr;
            final py = sy + math.sin(ang) * rr;
            if (j == 0) {
              star.moveTo(px, py);
            } else {
              star.lineTo(px, py);
            }
          }
          star.close();
          canvas.drawPath(
            star,
            Paint()..color = Colors.white.withValues(alpha: 0.55 + 0.40 * tw),
          );
        }
        canvas.restore();
      },
    ),
  );
}

// ---------------------------------------------------------------------------
// Pedestrians and NPC markers
// ---------------------------------------------------------------------------

void _addPedestrian(List<_Item> items, _Frame f, Pedestrian ped) {
  // Townspeople inside a building are hidden until they come back out.
  if (ped.isHidden) return;
  // A hit townsperson tumbles onto the road instead of disappearing, then
  // gets back up on the sidewalk when the knock-down timer ends.
  final fall = ped.isHit
      ? Curves.easeOutCubic.transform(
              (ped.hitProgress / 0.22).clamp(0.0, 1.0),
            ) *
            1.32 *
            ped.knockDirection
      : 0.0;
  _addFigure(
    items,
    f,
    x: ped.position.x,
    y: ped.position.y,
    height: Pedestrian.kHeight,
    phase: ped.walkPhase,
    stride: ped.isHit ? 0 : ped.walkStride,
    facing: ped.lookFacing,
    dirX: ped.lookDirX,
    dirY: ped.lookDirY,
    idle: ped.idlePhase,
    fallAngle: fall,
    running: ped.isRunning,
    sitting: ped.isSitting,
    wave: ped.isHit ? 0 : ped.waveAmount,
    handshake: ped.isHit ? 0 : ped.handshakeAmount,
    phone: ped.isHit ? 0 : ped.phoneAmount,
    stretch: ped.isHit ? 0 : ped.stretchAmount,
    umbrella: ped.isHit ? 0 : ped.umbrellaOpen,
    flashlight: ped.isHit ? 0 : ped.flashlight,
    umbrellaDesign: ped.umbrella,
    umbrellaTilt: ped.umbrellaTilt,
    umbrellaSway: ped.umbrellaSway,
    shirt: ped.shirt,
    skin: ped.skin,
    hair: ped.hair,
    shorts: const Color(0xFF5B6E8C),
    variant: ped.variant,
  );
  if (ped.speech.isNotEmpty) {
    _addLabel(
      items,
      f,
      ped.position.x,
      ped.position.y,
      Pedestrian.kHeight + 14,
      ped.speech,
      color: const Color(0xFF2B211B),
      background: const Color(0xE6FDF6EC),
      maxDistance: 900,
      weight: FontWeight.w600,
    );
  }
}

/// Emergency helper walking to or sitting beside the fallen player. Drawn
/// with the same billboard figure as townspeople so both views match.
void _addHelper(List<_Item> items, _Frame f, HelperNpc helper) {
  final w = HelperNpc.kHeight * 44 / 96;
  _addFigure(
    items,
    f,
    x: helper.position.x,
    y: helper.position.y,
    height: HelperNpc.kHeight,
    phase: helper.walkPhase,
    stride: helper.sitting ? 0 : helper.walkStride,
    facing: helper.lookFacing,
    dirX: helper.lookDirX,
    dirY: helper.lookDirY,
    idle: helper.idlePhase,
    sitting: helper.sitting,
    reach: helper.sitting ? helper.reachAmount : 0,
    wave: helper.sitting ? helper.waveAmount : 0,
    shirt: helper.shirt,
    skin: const Color(0xFFF2C9A4),
    hair: const Color(0xFF3E2C22),
    shorts: const Color(0xFF3B5B80),
    variant: helper.variant,
    extraPaint: (canvas) => paintHelperProps(
      canvas,
      width: w,
      height: HelperNpc.kHeight,
      facing: helper.lookFacing,
      energy: helper.energy,
      sitting: helper.sitting,
      reach: helper.reachAmount,
      bottle: helper.bottleAmount,
      food: helper.foodAmount,
      idle: helper.idlePhase,
    ),
  );
}

void _addNpcMarker(List<_Item> items, _Frame f, NpcMarker marker) {
  final hash = marker.npcId.codeUnits.fold<int>(
    0,
    (a, b) => (a * 31 + b) & 0x7fffffff,
  );
  const shirts = [
    Color(0xFFE06666),
    Color(0xFF6FA8DC),
    Color(0xFF8E7CC3),
    Color(0xFF6AA84F),
    Color(0xFFE69138),
    Color(0xFF4DB6AC),
  ];
  _addFigure(
    items,
    f,
    x: marker.position.x,
    y: marker.position.y,
    height: 82,
    phase: 0,
    stride: 0,
    facing: 1,
    idle: f.time * 2.2 + hash,
    shirt: shirts[hash % shirts.length],
    skin: const Color(0xFFF2C9A4),
    hair: const Color(0xFF3E2C22),
    shorts: const Color(0xFF3B5B80),
    variant: hash % 5,
  );
  _addLabel(
    items,
    f,
    marker.position.x,
    marker.position.y,
    100,
    marker.npcName,
  );
}

void _addFigure(
  List<_Item> items,
  _Frame f, {
  required double x,
  required double y,
  required double height,
  required double phase,
  required double stride,
  required double facing,
  required double idle,
  double dirX = 0,
  double dirY = 0,
  double fallAngle = 0,
  bool running = false,
  bool sitting = false,
  double wave = 0,
  double handshake = 0,
  double phone = 0,
  double stretch = 0,
  double umbrella = 0,
  double flashlight = 0,
  UmbrellaDesign? umbrellaDesign,
  double umbrellaTilt = 0,
  double umbrellaSway = 0,
  double reach = 0,
  required Color shirt,
  required Color skin,
  required Color hair,
  Color? shorts,
  int variant = 0,
  void Function(Canvas canvas)? extraPaint,
}) {
  final cam = f.cam;
  final c = cam.toCam(x, y, 0);
  if (c.dep < _Cam.near || c.dep > 1600) return;
  final p = cam.project(c);
  final scale = cam.focal / c.dep;
  final w = height * 44 / 96;
  // The open umbrella makes the silhouette taller and wider.
  final halfPx = w * scale * (0.5 + umbrella * 0.65) + 6;
  if (p.dx + halfPx < 0 || p.dx - halfPx > f.screen.width) return;
  if (p.dy - height * scale * (1.1 + umbrella * 0.35) > f.screen.height ||
      p.dy < -20) {
    return;
  }
  // Turn the figure to the side it walks toward, but always keep the face
  // drawn: hiding it for walkers heading away made some NPCs look faceless
  // when the player stared at them in first person.
  var drawFacing = facing;
  const backView = false;
  if (dirX != 0 || dirY != 0) {
    final dl = math.sqrt(dirX * dirX + dirY * dirY);
    if (dl > 0.001) {
      final nx = dirX / dl;
      final ny = dirY / dl;
      final screenDir = nx * cam.rx + ny * cam.ry;
      if (screenDir.abs() > 0.08) drawFacing = screenDir >= 0 ? 1 : -1;
    }
  }
  items.add(
    _BillboardItem(
      px: p.dx,
      py: p.dy,
      scale: scale,
      depth: c.hdep - 0.2,
      paintLocal: (canvas) {
        canvas.translate(-w / 2, -height);
        if (fallAngle != 0) {
          // Tumble around the feet, matching the top-down knock-down pose.
          canvas.translate(w / 2, height);
          canvas.rotate(fallAngle);
          canvas.translate(-w / 2, -height);
        }
        drawStickFigure(
          canvas,
          width: w,
          height: height,
          phase: phase,
          stride: stride,
          facing: drawFacing,
          idle: idle,
          running: running,
          sitting: sitting,
          reach: reach,
          backView: backView,
          wave: wave,
          handshake: handshake,
          phone: phone,
          stretch: stretch,
          umbrella: umbrella,
          flashlight: flashlight,
          shirt: shirt,
          skin: skin,
          hair: hair,
          shorts: shorts,
          variant: variant,
        );
        if (flashlight > 0.02) {
          paintHandFlashlight(
            canvas,
            width: w,
            height: height,
            facing: drawFacing,
            amount: flashlight,
          );
        }
        final design = umbrellaDesign;
        if (design != null && umbrella > 0.02) {
          paintUmbrella(
            canvas,
            width: w,
            height: height,
            design: design,
            open: umbrella,
            tilt: umbrellaTilt,
            sway: umbrellaSway,
          );
        }
        extraPaint?.call(canvas);
      },
    ),
  );
}

// ---------------------------------------------------------------------------
// Traffic signals: pole, housing and glowing 3D lenses
// ---------------------------------------------------------------------------

void _addSignal(List<_Item> items, _Frame f, TrafficLightProp s) {
  final sx = s.position.x;
  final sy = s.position.y;
  final cam = f.cam;
  final c = cam.toCam(sx, sy, 0);
  if (c.dep < _Cam.near || c.dep > 1700) return;
  final p = cam.project(c);
  if (p.dx < -80 || p.dx > f.screen.width + 80) return;
  // One shared depth for the whole signal so its pole, housing, visors and
  // lenses layer by bias and never swap while the player moves.
  final prevDepth = f.objectDepth;
  f.objectDepth = cam.depthOf(sx, sy);
  final phase = s.host.phaseAtJunction(s.junction);
  // Orient the housing to face the camera so the lenses stay readable.
  var fx = cam.x - sx;
  var fy = cam.y - sy;
  final len = math.sqrt(fx * fx + fy * fy);
  if (len < 0.001) {
    fx = 0;
    fy = -1;
  } else {
    fx /= len;
    fy /= len;
  }
  final l = _Local(sx, sy, fx, fy);
  const metal = Color(0xFF343B43);
  const metalLight = Color(0xFF4C5661);
  // Concrete base and pole.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -8,
    s1: 8,
    t0: -8,
    t1: 8,
    z0: 0,
    z1: 9,
    color: const Color(0xFF8E9499),
    topColor: const Color(0xFFA5ABB0),
    drawTop: true,
  );
  _addOrientedBox(
    items,
    f,
    l,
    s0: -3.2,
    s1: 3.2,
    t0: -3.2,
    t1: 3.2,
    z0: 9,
    z1: 150,
    color: metal,
    sideColors: {
      _BoxSide.front: metalLight,
      _BoxSide.back: _tone(metal, -0.14),
      _BoxSide.left: _tone(metal, 0.06),
      _BoxSide.right: _tone(metal, -0.06),
    },
    drawTop: false,
  );
  // Housing: dark box with a rounded-ish head.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -5.5,
    s1: 5.5,
    t0: -13,
    t1: 13,
    z0: 150,
    z1: 199,
    color: const Color(0xFF1F2430),
    topColor: const Color(0xFF2E3543),
    cornice: const Color(0xFF2E3543),
    corniceH: 4,
    plinth: const Color(0xFF151922),
    plinthH: 4,
    drawTop: true,
  );
  // Yellow-ish backplate rim, behind the housing face.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -2.4,
    s1: -1.0,
    t0: -16,
    t1: 16,
    z0: 145,
    z1: 204,
    color: const Color(0xFFD9A521),
    topColor: const Color(0xFFE6B63A),
    plinth: const Color(0xFF8A6410),
    plinthH: 4,
    cornice: const Color(0xFFF0C453),
    corniceH: 4,
    depthBias: -0.2,
    drawTop: true,
  );
  const lamps = [LightPhase.red, LightPhase.yellow, LightPhase.green];
  const colors = [Color(0xFFFF4A36), Color(0xFFFFCC33), Color(0xFF3FE06A)];
  const darkColors = [Color(0xFF5A2620), Color(0xFF5C4D1E), Color(0xFF1E4A2B)];
  final frontS = 5.5;
  for (var i = 0; i < 3; i++) {
    final on = phase == lamps[i];
    final z = 187.5 - i * 14.5;
    final center = l.p(frontS + 0.6, 0, z);
    final depth = f.objectDepth ?? cam.depthOf(center.$1, center.$2);
    // Black visor hood.
    _addOrientedBox(
      items,
      f,
      l,
      s0: frontS,
      s1: frontS + 5,
      t0: -6.5,
      t1: 6.5,
      z0: z - 6.5,
      z1: z + 7.5,
      color: const Color(0xFF161B23),
      topColor: const Color(0xFF242B36),
      drawTop: true,
    );
    _addDisc3D(
      items,
      f,
      center: l.p(frontS + 0.75, 0, z),
      ux: l.rx,
      uy: l.ry,
      radius: 6.2,
      color: on ? colors[i] : darkColors[i],
      segments: 16,
      bias: 0.24,
      sortDepth: depth,
      strokeColor: const Color(0xFF0D1016),
      strokeWidth: 1.4,
    );
    if (on) {
      _addDisc3D(
        items,
        f,
        center: l.p(frontS + 0.9, -1.8, z + 1.8),
        ux: l.rx,
        uy: l.ry,
        radius: 2.2,
        color: Colors.white.withValues(alpha: 0.75),
        segments: 10,
        bias: 0.3,
        sortDepth: depth,
      );
      _addGlow(
        items,
        f,
        center.$1,
        center.$2,
        center.$3,
        36,
        colors[i].withValues(alpha: 0.42),
        bias: 0.8,
      );
    }
  }
  f.objectDepth = prevDepth;
}
