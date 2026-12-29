part of 'first_person_view.dart';

// ---------------------------------------------------------------------------
// Interior atmosphere: ceiling beams, fans, dropped ceiling zones, arches,
// festival lights, skylight and the physical exit sign.
// ---------------------------------------------------------------------------

void _addInteriorAtmosphere(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final openAir = _isOpenLot(layout.id);
  if (openAir) return;
  _addCeilingFixtures(items, f, layout, theme);
  if (theme.beams) _addCeilingBeams(items, f, layout, theme);
  if (theme.fans > 0) _addCeilingFans(items, f, layout, theme);
  _addZoneStructure(items, f, layout, theme);
  if (theme.skylight) _addSkylight(items, f, layout, theme);
  if (theme.exitSign) _addExitSign(items, f, layout, theme);
  if (theme.stringLights) _addStringLights(items, f, layout, theme);
  if (theme.bunting) _addBunting(items, f, layout, theme);
}

void _addCeilingBeams(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final beam = theme.beamColor ?? const Color(0xFF4A3524);
  final w = layout.width.toDouble();
  final h = layout.height.toDouble();
  const thick = 24.0;
  final under = _tone(beam, -0.28);
  for (var y = 168.0; y < h - 150; y += 166) {
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(thick, y - 7, w - thick, y + 7),
      141,
      150,
      beam,
      topColor: _tone(beam, 0.12),
      plinth: under,
      plinthH: 2,
      drawTop: false,
      depthBias: 0.02,
    );
    // Iron straps across each beam.
    for (final x in [w * 0.25, w * 0.5, w * 0.75]) {
      _addWorldPoly(
        items,
        f,
        [
          (x - 5, y - 7.5, 141),
          (x + 5, y - 7.5, 141),
          (x + 5, y + 7.5, 141),
          (x - 5, y + 7.5, 141),
        ],
        _tone(beam, -0.45),
        bias: 0.035,
      );
    }
  }
  // One long ridge beam down the centre. The church skips it so the
  // vista down the nave stays clear for the rose window on the back wall.
  if (layout.id != 'church') {
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(w / 2 - 9, thick, w / 2 + 9, h - thick),
      144,
      150,
      _tone(beam, -0.08),
      topColor: _tone(beam, 0.08),
      plinth: _tone(beam, -0.34),
      plinthH: 2,
      drawTop: false,
      depthBias: 0.015,
    );
  }
}

void _addCeilingFans(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final n = theme.fans.clamp(0, 2);
  if (n <= 0) return;
  final w = layout.width.toDouble();
  final h = layout.height.toDouble();
  final anchors = _lampAnchors(layout);
  final spots = n == 1
      ? [Offset(w * 0.5, h * 0.40)]
      : [Offset(w * 0.34, h * 0.36), Offset(w * 0.66, h * 0.36)];
  for (var i = 0; i < n; i++) {
    var p = spots[i];
    // Keep blade sweep clear of hanging light fixtures.
    for (var k = 0; k < 3; k++) {
      final clash = anchors.any(
        (a) => (a.x - p.dx).abs() < 100 && (a.y - p.dy).abs() < 110,
      );
      if (!clash) break;
      p = p.translate(0, 130);
    }
    _addCeilingFan(items, f, p.dx, p.dy, theme, i);
  }
}

void _addCeilingFan(
  List<_Item> items,
  _Frame f,
  double cx,
  double cy,
  InteriorTheme theme,
  int index,
) {
  final depth = f.cam.depthOf(cx, cy);
  final metal = const Color(0xFF3B332C);
  final metalLight = const Color(0xFF685B4E);
  // Downrod and canopy.
  _addLineBatch3D(
    items,
    f,
    [((cx, cy, 150.0), (cx, cy, 141.0))],
    color: metal,
    widthWorld: 2.2,
    minPx: 1.0,
    maxPx: 5.0,
    sortDepth: depth,
    bias: 0.04,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 8,
    radiusTop: 5,
    z0: 147,
    z1: 150,
    color: metalLight,
    topColor: metalLight,
    segments: 10,
    bias: 0.04,
  );
  // Motor housing.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 9,
    radiusTop: 7,
    z0: 135,
    z1: 141,
    color: metalLight,
    topColor: _tone(metalLight, 0.15),
    segments: 12,
    bias: 0.05,
  );
  final angle = f.time * 2.4 + index * 1.7;
  final blade = _mix(const Color(0xFF6B4A32), theme.accent, 0.15);
  final bladeTop = _tone(blade, 0.14);
  final bladeUnder = _tone(blade, -0.26);
  const blades = 4;
  for (var k = 0; k < blades; k++) {
    final a = angle + k * 2 * math.pi / blades;
    final ux = math.cos(a);
    final uy = math.sin(a);
    final px = -uy;
    final py = ux;
    _P3 pt(double r, double side, double z) =>
        (cx + ux * r + px * side, cy + uy * r + py * side, z);
    final quad = [
      pt(7, -4.5, 139.8),
      pt(46, -8, 139.8),
      pt(46, 8, 139.8),
      pt(7, 4.5, 139.8),
    ];
    _addWorldPoly(items, f, quad, bladeTop, bias: 0.055, sortDepth: depth);
    final underQuad = [
      pt(7, -4.5, 138.8),
      pt(7, 4.5, 138.8),
      pt(46, 8, 138.8),
      pt(46, -8, 138.8),
    ];
    _addWorldPoly(
      items,
      f,
      underQuad,
      bladeUnder,
      bias: 0.05,
      sortDepth: depth,
    );
  }
  // Centre light kit.
  final lit = f.lampsOn;
  final bulbColor = lit
      ? _mix(theme.lampColor, Colors.white, 0.45)
      : const Color(0xFFD8D2C6);
  _addSphere(
    items,
    f,
    cx,
    cy,
    132.5,
    5.2,
    bulbColor,
    bias: 0.07,
    sortDepth: depth,
    highlight: 0.9,
    fog: false,
  );
  _addGlow(
    items,
    f,
    cx,
    cy,
    132,
    30,
    _withAlpha(theme.lampColor, lit ? 0.30 : 0.08),
    bias: 0.55,
    sortDepth: depth,
  );
}

/// Dropped ceiling bands over every partition wall plus arched portals where
/// a wall run opens into a doorway-sized gap.
void _addZoneStructure(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  if (layout.walls.isEmpty) return;
  final trim = Color(layout.trimColor);
  final wallColor = Color(layout.wallColor);
  final cornice = _mix(trim, Colors.white, 0.42);
  final soffit = _mix(wallColor, trim, 0.42);
  for (final spec in layout.walls) {
    final r = Rect.fromLTWH(spec.x, spec.y, spec.w, spec.h);
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(r.left - 3, r.top - 3, r.right + 3, r.bottom + 3),
      134,
      150,
      soffit,
      topColor: _tone(soffit, 0.08),
      cornice: cornice,
      corniceH: 3,
      plinth: _tone(soffit, -0.2),
      plinthH: 2,
      drawTop: false,
      depthBias: 0.02,
    );
  }
  final vertical = <double, List<InteriorWall>>{};
  final horizontal = <double, List<InteriorWall>>{};
  for (final s in layout.walls) {
    if (s.w <= 34 && s.h > s.w) {
      vertical.putIfAbsent(s.x.roundToDouble(), () => []).add(s);
    } else if (s.h <= 34 && s.w > s.h) {
      horizontal.putIfAbsent(s.y.roundToDouble(), () => []).add(s);
    }
  }
  for (final entry in vertical.entries) {
    final segs = entry.value..sort((a, b) => a.y.compareTo(b.y));
    for (var i = 0; i < segs.length - 1; i++) {
      final gapStart = segs[i].y + segs[i].h;
      final gapEnd = segs[i + 1].y;
      final gap = gapEnd - gapStart;
      if (gap < 60 || gap > 360) continue;
      _addInteriorArch(
        items,
        f,
        vertical: true,
        line: entry.key,
        gapStart: gapStart,
        gapEnd: gapEnd,
        bandColor: cornice,
        legColor: trim,
        accent: theme.accent,
      );
    }
  }
  for (final entry in horizontal.entries) {
    final segs = entry.value..sort((a, b) => a.x.compareTo(b.x));
    for (var i = 0; i < segs.length - 1; i++) {
      final gapStart = segs[i].x + segs[i].w;
      final gapEnd = segs[i + 1].x;
      final gap = gapEnd - gapStart;
      if (gap < 60 || gap > 360) continue;
      _addInteriorArch(
        items,
        f,
        vertical: false,
        line: entry.key,
        gapStart: gapStart,
        gapEnd: gapEnd,
        bandColor: cornice,
        legColor: trim,
        accent: theme.accent,
      );
    }
  }
}

void _addInteriorArch(
  List<_Item> items,
  _Frame f, {
  required bool vertical,
  required double line,
  required double gapStart,
  required double gapEnd,
  required Color bandColor,
  required Color legColor,
  required Color accent,
}) {
  const spring = 98.0;
  const rise = 34.0;
  const band = 11.0;
  const halfDepth = 8.0;
  const segs = 10;
  final gap = gapEnd - gapStart;
  if (gap <= 10) return;
  double curve(double t) => spring + rise * math.sin(math.pi * t);
  _P3 pt(double along, double z, double off) =>
      vertical ? (line + off, along, z) : (along, line + off, z);
  final under = _tone(bandColor, -0.28);
  final sideA = bandColor;
  final sideB = _tone(bandColor, -0.08);
  for (var i = 0; i < segs; i++) {
    final t0 = i / segs;
    final t1 = (i + 1) / segs;
    final a0 = gapStart + gap * t0;
    final a1 = gapStart + gap * t1;
    final b0 = curve(t0);
    final b1 = curve(t1);
    for (final off in [-halfDepth, halfDepth]) {
      _addWorldPoly(
        items,
        f,
        [
          pt(a0, b0, off),
          pt(a1, b1, off),
          pt(a1, b1 + band, off),
          pt(a0, b0 + band, off),
        ],
        off < 0 ? sideB : sideA,
        bias: 0.06,
      );
    }
    _addWorldPoly(
      items,
      f,
      [
        pt(a0, b0, -halfDepth),
        pt(a0, b0, halfDepth),
        pt(a1, b1, halfDepth),
        pt(a1, b1, -halfDepth),
      ],
      under,
      bias: 0.05,
    );
  }
  Rect legRect(double a) => vertical
      ? Rect.fromLTRB(line - 16, a - 9, line + 16, a + 9)
      : Rect.fromLTRB(a - 9, line - 16, a + 9, line + 16);
  for (final a in [gapStart, gapEnd]) {
    _addRectBlock(
      items,
      f,
      legRect(a),
      0,
      spring + band + 2,
      legColor,
      topColor: _tone(legColor, 0.15),
      cornice: bandColor,
      corniceH: 4,
      plinth: _tone(legColor, -0.24),
      plinthH: 8,
      depthBias: 0.02,
    );
    _addRectBlock(
      items,
      f,
      legRect(a).inflate(3),
      spring + 2,
      spring + band + 4,
      bandColor,
      topColor: _tone(bandColor, 0.15),
      depthBias: 0.025,
      drawTop: false,
    );
  }
  // Accent keystone at the crown.
  final mid = (gapStart + gapEnd) / 2;
  final apex = spring + rise;
  final keyRect = vertical
      ? Rect.fromCenter(center: Offset(line, mid), width: 20, height: 16)
      : Rect.fromCenter(center: Offset(mid, line), width: 16, height: 20);
  _addRectBlock(
    items,
    f,
    keyRect,
    apex - 1,
    apex + band + 5,
    accent,
    topColor: _tone(accent, 0.2),
    depthBias: 0.03,
    drawTop: false,
  );
}

void _addSkylight(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final r = _skylightRect(layout);
  const z = 149.2;
  final night = f.period == DayPeriod.night;
  final glass = night
      ? const Color(0xFF1C2548)
      : _mix(f.skyHorizon, Colors.white, 0.35);
  final frame = _mix(Color(layout.trimColor), Colors.black, 0.15);
  // Frame band around the opening.
  _addWorldPoly(
    items,
    f,
    [
      (r.left - 9, r.top - 9, z),
      (r.right + 9, r.top - 9, z),
      (r.right + 9, r.top + 9, z),
      (r.left - 9, r.top + 9, z),
    ],
    frame,
    bias: 0.03,
    fog: false,
  );
  _addWorldPoly(
    items,
    f,
    [
      (r.left - 9, r.bottom - 9, z),
      (r.right + 9, r.bottom - 9, z),
      (r.right + 9, r.bottom + 9, z),
      (r.left - 9, r.bottom + 9, z),
    ],
    frame,
    bias: 0.03,
    fog: false,
  );
  _addWorldPoly(
    items,
    f,
    [
      (r.left - 9, r.top - 9, z),
      (r.left + 9, r.top - 9, z),
      (r.left + 9, r.bottom + 9, z),
      (r.left - 9, r.bottom + 9, z),
    ],
    frame,
    bias: 0.03,
    fog: false,
  );
  _addWorldPoly(
    items,
    f,
    [
      (r.right - 9, r.top - 9, z),
      (r.right + 9, r.top - 9, z),
      (r.right + 9, r.bottom + 9, z),
      (r.right - 9, r.bottom + 9, z),
    ],
    frame,
    bias: 0.03,
    fog: false,
  );
  // Glass panes split by mullions.
  _addWorldPoly(
    items,
    f,
    [
      (r.left, r.top, z - 0.2),
      (r.right, r.top, z - 0.2),
      (r.right, r.bottom, z - 0.2),
      (r.left, r.bottom, z - 0.2),
    ],
    glass,
    bias: 0.035,
    fog: false,
  );
  for (final t in [0.33, 0.66]) {
    final mx = r.left + r.width * t;
    _addWorldPoly(
      items,
      f,
      [
        (mx - 3, r.top, z - 0.5),
        (mx + 3, r.top, z - 0.5),
        (mx + 3, r.bottom, z - 0.5),
        (mx - 3, r.bottom, z - 0.5),
      ],
      frame,
      bias: 0.04,
      fog: false,
    );
    final my = r.top + r.height * t;
    _addWorldPoly(
      items,
      f,
      [
        (r.left, my - 3, z - 0.5),
        (r.right, my - 3, z - 0.5),
        (r.right, my + 3, z - 0.5),
        (r.left, my + 3, z - 0.5),
      ],
      frame,
      bias: 0.04,
      fog: false,
    );
  }
  _addGlow(
    items,
    f,
    r.center.dx,
    r.center.dy,
    z - 6,
    120,
    night
        ? const Color(0x332B3E7A)
        : _withAlpha(_mix(glass, Colors.white, 0.4), 0.26),
    bias: 0.4,
    sortDepth: f.cam.depthOf(r.center.dx, r.center.dy),
  );
  // A faint light shaft hanging under the glass.
  _addWorldPoly(
    items,
    f,
    [
      (r.left + 14, r.center.dy, z - 2),
      (r.right - 14, r.center.dy, z - 2),
      (r.right + 26, r.center.dy + 50, 6),
      (r.left - 26, r.center.dy + 50, 6),
    ],
    _withAlpha(night ? const Color(0xFF6F82C4) : const Color(0xFFFFF3D8), 0.08),
    bias: 0.3,
    fog: false,
  );
}

void _addExitSign(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final cx = layout.width / 2;
  final thick = InteriorWorld.wallThickness;
  final y = layout.height - thick;
  final face = _Face(0, y, layout.width.toDouble(), y, 0, -1);
  final depth = f.cam.depthOf(cx, y);
  _addWallQuad(
    items,
    f,
    face,
    cx - 40,
    cx + 40,
    95,
    113,
    const Color(0xFF0F3324),
    bias: 0.16,
    sortDepth: depth,
    fogDepth: depth,
  );
  _addWallQuad(
    items,
    f,
    face,
    cx - 36,
    cx + 36,
    98,
    110,
    const Color(0xFF28A868),
    bias: 0.17,
    sortDepth: depth,
    fogDepth: depth,
  );
  _addWallQuad(
    items,
    f,
    face,
    cx - 34,
    cx + 34,
    108,
    109.5,
    const Color(0xFF7FF0B4),
    bias: 0.18,
    sortDepth: depth,
    fogDepth: depth,
  );
  _addSignText(
    items,
    f,
    wx: cx,
    wy: y - 3,
    wz: 103.2,
    wallDepth: depth,
    text: 'EXIT',
    width: 68,
    height: 10.5,
    color: const Color(0xFFF2FFF6),
  );
  _addGlow(
    items,
    f,
    cx,
    y - 6,
    104,
    46,
    const Color(0x4D3CE08C),
    bias: 0.5,
    sortDepth: depth,
  );
}

void _addStringLights(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final w = layout.width.toDouble();
  const y = 48.0;
  final x0 = 64.0;
  final x1 = w - 64;
  double zAt(double t) => 136 - 17 * (4 * t * (1 - t));
  final pts = <_P3>[
    for (var i = 0; i <= 16; i++) (x0 + (x1 - x0) * i / 16, y, zAt(i / 16)),
  ];
  _addLineBatch3D(
    items,
    f,
    [for (var i = 0; i < 16; i++) (pts[i], pts[i + 1])],
    color: const Color(0xFF332A22),
    widthWorld: 1.2,
    minPx: 0.7,
    maxPx: 2.6,
    sortDepth: f.cam.depthOf((x0 + x1) / 2, y),
    bias: 0.05,
  );
  final lit = f.lampsOn;
  const count = 16;
  for (var i = 0; i < count; i++) {
    final t = (i + 0.5) / count;
    final bx = x0 + (x1 - x0) * t;
    final bz = zAt(t) - 2.4;
    final twinkle = 0.72 + 0.28 * math.sin(f.time * 2.1 + i * 1.9);
    final d = f.cam.depthOf(bx, y);
    _addSphere(
      items,
      f,
      bx,
      y,
      bz,
      2.7,
      lit
          ? _mix(theme.lampColor, Colors.white, 0.5)
          : _tone(theme.lampColor, 0.15),
      bias: 0.08,
      sortDepth: d,
      fog: false,
      highlight: 0.95,
    );
    _addGlow(
      items,
      f,
      bx,
      y,
      bz,
      lit ? 17 * (0.86 + 0.14 * twinkle) : 9,
      _withAlpha(theme.lampColor, (lit ? 0.42 : 0.10) * twinkle),
      bias: 0.56,
      sortDepth: d,
    );
  }
}

void _addBunting(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final w = layout.width.toDouble();
  const y = 44.0;
  final x0 = 56.0;
  final x1 = w - 56;
  double zAt(double t) => 139 - 13 * (4 * t * (1 - t));
  final pts = <_P3>[
    for (var i = 0; i <= 14; i++) (x0 + (x1 - x0) * i / 14, y, zAt(i / 14)),
  ];
  _addLineBatch3D(
    items,
    f,
    [for (var i = 0; i < 14; i++) (pts[i], pts[i + 1])],
    color: const Color(0xFF4A4038),
    widthWorld: 1.2,
    minPx: 0.7,
    maxPx: 2.6,
    sortDepth: f.cam.depthOf((x0 + x1) / 2, y),
    bias: 0.05,
  );
  final palette = [
    theme.accent,
    theme.accent2,
    const Color(0xFFF7F2E6),
    _mix(theme.accent, theme.accent2, 0.5),
  ];
  final count = ((x1 - x0) / 36).floor();
  for (var i = 0; i < count; i++) {
    final t = (i + 0.5) / count;
    final fx = x0 + (x1 - x0) * t;
    final topZ = zAt(t) - 1.5;
    final sway = math.sin(f.time * 1.8 + i * 0.9) * 2.0;
    final color = palette[i % palette.length];
    _addWorldPoly(
      items,
      f,
      [(fx - 9, y, topZ), (fx + 9, y, topZ), (fx + sway, y, topZ - 24)],
      color,
      sortDepth: f.cam.depthOf(fx, y) - 0.2,
      bias: 0.1,
    );
  }
}
