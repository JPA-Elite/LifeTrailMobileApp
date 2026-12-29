part of 'first_person_view.dart';

// ---------------------------------------------------------------------------
// Wall decor: wainscoting, wallpaper, framed art, signage, shelves, clocks,
// bookcases, columns, RGB tubes and emblem plaques.
// ---------------------------------------------------------------------------

_WallFinish _wallFinishForTheme(InteriorTheme theme) =>
    switch (theme.wallpaper) {
      WallpaperKind.none => _WallFinish.plain,
      WallpaperKind.stripes => _WallFinish.wallpaperStripes,
      WallpaperKind.dots => _WallFinish.wallpaperDots,
      WallpaperKind.diamond => _WallFinish.wallpaperDiamond,
    };

/// Sort depth for a flat feature mounted on a wall between [x0],[y0] and
/// [x1],[y1]. Walls are split into chunks that each sort at their own depth,
/// so a mounted feature has to sort at least as close as the nearest chunk it
/// overlaps or the wall paints over it when seen at an angle.
double _mountedWallDepth(_Frame f, double x0, double y0, double x1, double y1) {
  const pad = 14.0;
  final dx = x1 - x0;
  final dy = y1 - y0;
  final len = math.sqrt(dx * dx + dy * dy);
  final ux = len > 0.001 ? dx / len : 0.0;
  final uy = len > 0.001 ? dy / len : 0.0;
  final a = f.cam.depthOf(x0 - ux * pad, y0 - uy * pad);
  final b = f.cam.depthOf(x1 + ux * pad, y1 + uy * pad);
  return math.min(a, b);
}

List<(double, double)> _freeIntervals(
  double start,
  double end,
  List<(double, double)> blocked,
) {
  final sorted = [...blocked]..sort((a, b) => a.$1.compareTo(b.$1));
  final out = <(double, double)>[];
  var cur = start;
  for (final b in sorted) {
    if (b.$1 > cur) out.add((cur, math.min(b.$1, end)));
    cur = math.max(cur, b.$2);
    if (cur >= end) break;
  }
  if (cur < end) out.add((cur, end));
  return [
    for (final iv in out)
      if (iv.$2 - iv.$1 > 4) iv,
  ];
}

/// Clamped horizontal extent of each back-wall window (including casing).
List<(double, double)> _backWindowSpans(InteriorLayout layout) {
  final wMax = layout.width - 20.0;
  return [
    for (final win in layout.windows)
      () {
        final x0 = win.x.clamp(20.0, wMax - 40).toDouble();
        final x1 = (win.x + win.width).clamp(x0 + 60.0, wMax).toDouble();
        return (x0, x1);
      }(),
  ];
}

List<_Panel> _wainscotPanels(
  double len,
  InteriorTheme theme,
  Color base,
  Color trim,
) {
  final panels = <_Panel>[];
  if (theme.wainscot == WainscotKind.none) return panels;
  final h = theme.wainscotHeight.clamp(26.0, 86.0).toDouble();
  final dark = _mix(base, Colors.black, 0.22);
  final light = _mix(base, Colors.white, 0.22);
  panels.add(_Panel(u: 0, z: 0, w: len, h: h, color: base, bias: 0.045));
  switch (theme.wainscot) {
    case WainscotKind.tile:
      const cw = 38.0;
      final rows = h > 40 ? 2 : 1;
      final rh = h / rows;
      for (var c = 0; c * cw < len; c++) {
        for (var r = 0; r < rows; r++) {
          if ((c + r).isEven) continue;
          panels.add(
            _Panel(
              u: c * cw + 1,
              z: r * rh + 1,
              w: cw - 2,
              h: rh - 2,
              color: _mix(base, light, 0.5),
              bias: 0.05,
            ),
          );
        }
      }
      panels.add(
        _Panel(
          u: 0,
          z: h / 2 - 1,
          w: len,
          h: 2,
          color: _mix(base, dark, 0.55),
          bias: 0.052,
        ),
      );
      break;
    case WainscotKind.wood:
      const pw = 72.0;
      for (var x = 4.0; x + 30 < len; x += pw) {
        final ww = math.min(pw - 12, len - x - 4);
        if (ww < 16) break;
        panels.add(
          _Panel(
            u: x,
            z: 8,
            w: ww,
            h: h - 18,
            color: _tone(base, -0.08),
            bias: 0.05,
          ),
        );
        final iw = ww - 8;
        final ih = h - 26;
        if (iw > 4 && ih > 4) {
          panels.add(
            _Panel(
              u: x + 4,
              z: 12,
              w: iw,
              h: ih,
              color: _mix(base, light, 0.48),
              bias: 0.052,
            ),
          );
        }
      }
      break;
    case WainscotKind.brick:
      const bw = 32.0;
      const bh = 12.0;
      var row = 0;
      for (var z = 0.0; z < h - 4; z += bh, row++) {
        final off = row.isEven ? 0.0 : bw / 2;
        for (var x = -off; x < len; x += bw) {
          final x0 = math.max(0.0, x + 1.5);
          final x1 = math.min(len, x + bw - 1.5);
          if (x1 - x0 < 3) continue;
          final tint = ((x.round() ~/ 32) + row * 7).abs() % 3;
          final c = tint == 0
              ? _mix(base, light, 0.28)
              : tint == 1
              ? _mix(base, dark, 0.18)
              : base;
          panels.add(
            _Panel(
              u: x0,
              z: z + 1.5,
              w: x1 - x0,
              h: bh - 3,
              color: c,
              bias: 0.05,
            ),
          );
        }
      }
      break;
    case WainscotKind.beadboard:
      for (var x = 13.0; x < len; x += 26) {
        panels.add(
          _Panel(u: x - 1, z: 2, w: 2, h: h - 4, color: dark, bias: 0.05),
        );
        panels.add(
          _Panel(u: x + 1, z: 2, w: 1.4, h: h - 4, color: light, bias: 0.049),
        );
      }
      break;
    case WainscotKind.none:
      break;
  }
  panels.add(
    _Panel(
      u: 0,
      z: h - 4,
      w: len,
      h: 5,
      color: _mix(trim, Colors.white, 0.35),
      bias: 0.056,
    ),
  );
  panels.add(
    _Panel(
      u: 0,
      z: 0,
      w: len,
      h: 5,
      color: _mix(trim, Colors.black, 0.15),
      bias: 0.057,
    ),
  );
  return panels;
}

double _signBoardWidth(InteriorTheme theme) {
  final txt = theme.signText;
  if (txt == null || txt.isEmpty) return 0;
  return (txt.length * 15.0 + 52).clamp(110.0, 240).toDouble();
}

List<_Panel> _frameArtPanels(double u0, double z0, int seed) {
  final frameColors = const [
    Color(0xFFC9A24B),
    Color(0xFF5B3D28),
    Color(0xFF2E2A26),
    Color(0xFFD8D4CA),
  ];
  final frame = frameColors[seed % frameColors.length];
  const w = 54.0;
  const h = 42.0;
  final mat = const Color(0xFFF4EAD8);
  final out = <_Panel>[];
  out.add(_Panel(u: u0, z: z0, w: w, h: h, color: frame, bias: 0.062));
  out.add(
    _Panel(u: u0 + 4, z: z0 + 4, w: w - 8, h: h - 8, color: mat, bias: 0.065),
  );
  final ax = u0 + 8;
  final az = z0 + 8;
  final aw = w - 16;
  final ah = h - 16;
  switch (seed % 5) {
    case 0: // Landscape: sky, sun, hills, field.
      out.add(
        _Panel(
          u: ax,
          z: az,
          w: aw,
          h: ah,
          color: const Color(0xFFAED7F0),
          bias: 0.068,
        ),
      );
      out.add(
        _Panel(
          u: ax + aw * 0.62,
          z: az + ah * 0.58,
          w: 8,
          h: 8,
          color: const Color(0xFFFFD86B),
          bias: 0.07,
        ),
      );
      out.add(
        _Panel(
          u: ax,
          z: az,
          w: aw,
          h: ah * 0.34,
          color: const Color(0xFF6FA36B),
          bias: 0.072,
        ),
      );
      out.add(
        _Panel(
          u: ax + aw * 0.3,
          z: az,
          w: aw * 0.7,
          h: ah * 0.48,
          color: const Color(0xFF4F8458),
          bias: 0.074,
        ),
      );
      out.add(
        _Panel(
          u: ax,
          z: az,
          w: aw,
          h: ah * 0.14,
          color: const Color(0xFF7FB3D9),
          bias: 0.076,
        ),
      );
      break;
    case 1: // Abstract colour blocks.
      const palette = [
        Color(0xFFE07A5F),
        Color(0xFF3D405B),
        Color(0xFFF2CC8F),
        Color(0xFF81B29A),
      ];
      out.add(
        _Panel(
          u: ax,
          z: az,
          w: aw,
          h: ah,
          color: const Color(0xFFF7F0E3),
          bias: 0.068,
        ),
      );
      out.add(
        _Panel(
          u: ax + 3,
          z: az + 4,
          w: aw * 0.42,
          h: ah * 0.62,
          color: palette[seed % 4],
          bias: 0.07,
        ),
      );
      out.add(
        _Panel(
          u: ax + aw * 0.5,
          z: az,
          w: aw * 0.46,
          h: ah * 0.45,
          color: palette[(seed + 1) % 4],
          bias: 0.071,
        ),
      );
      out.add(
        _Panel(
          u: ax + aw * 0.34,
          z: az + ah * 0.52,
          w: aw * 0.4,
          h: ah * 0.36,
          color: palette[(seed + 2) % 4],
          bias: 0.072,
        ),
      );
      break;
    case 2: // Striped poster.
      final c1 = seed.isEven
          ? const Color(0xFFD9534F)
          : const Color(0xFF4A6FA5);
      out.add(
        _Panel(
          u: ax,
          z: az,
          w: aw,
          h: ah,
          color: const Color(0xFFF5EBDD),
          bias: 0.068,
        ),
      );
      for (var i = 0; i < 4; i++) {
        out.add(
          _Panel(
            u: ax + aw * (0.12 + i * 0.22),
            z: az + (i.isEven ? ah * 0.14 : ah * 0.34),
            w: aw * 0.12,
            h: ah * (i.isEven ? 0.68 : 0.44),
            color: i.isEven ? c1 : const Color(0xFFE8B44C),
            bias: 0.071,
          ),
        );
      }
      break;
    case 3: // Botanical print.
      out.add(
        _Panel(
          u: ax,
          z: az,
          w: aw,
          h: ah,
          color: const Color(0xFFEDF3E4),
          bias: 0.068,
        ),
      );
      out.add(
        _Panel(
          u: ax + aw * 0.46,
          z: az + ah * 0.1,
          w: 3,
          h: ah * 0.8,
          color: const Color(0xFF486B3F),
          bias: 0.071,
        ),
      );
      for (var i = 0; i < 4; i++) {
        out.add(
          _Panel(
            u: ax + aw * (i.isEven ? 0.2 : 0.52),
            z: az + ah * (0.18 + i * 0.16),
            w: aw * 0.28,
            h: 5,
            color: const Color(0xFF6E9A5C),
            bias: 0.073,
          ),
        );
      }
      break;
    default: // Night sky with moon over hills.
      out.add(
        _Panel(
          u: ax,
          z: az,
          w: aw,
          h: ah,
          color: const Color(0xFF27345C),
          bias: 0.068,
        ),
      );
      out.add(
        _Panel(
          u: ax + aw * 0.66,
          z: az + ah * 0.62,
          w: 8,
          h: 8,
          color: const Color(0xFFF4E6AE),
          bias: 0.07,
        ),
      );
      out.add(
        _Panel(
          u: ax,
          z: az,
          w: aw,
          h: ah * 0.32,
          color: const Color(0xFF18203B),
          bias: 0.072,
        ),
      );
      out.add(
        _Panel(
          u: ax + aw * 0.34,
          z: az,
          w: aw * 0.66,
          h: ah * 0.42,
          color: const Color(0xFF222C4C),
          bias: 0.074,
        ),
      );
      break;
  }
  return out;
}

/// Panels for one interior wall: wainscoting, framed art and the neon sign
/// backing. Windows and the chair rail are added by the caller.
List<_Panel> _interiorWallPanels({
  required String wall,
  required double len,
  required InteriorLayout layout,
  required InteriorTheme theme,
  required Color wallColor,
  required Color trim,
}) {
  final out = <_Panel>[];
  if (len <= 0) return out;
  final wainsBase = theme.wainscotColor ?? _mix(wallColor, trim, 0.35);
  out.addAll(_wainscotPanels(len, theme, wainsBase, trim));

  // Decide which frame indices belong to which wall.
  final order = theme.bookshelfWalls
      ? const ['back', 'front', 'left', 'right']
      : const ['back', 'front'];
  final frameIndices = <int>[];
  for (var i = 0; i < theme.frames; i++) {
    if (order[i % order.length] == wall) frameIndices.add(i);
  }

  var free = <(double, double)>[];
  const margin = 46.0;
  if (wall == 'back') {
    final spans = _backWindowSpans(layout);
    final blocked = <(double, double)>[
      for (final s in spans)
        (
          s.$1 - (layout.windows.isNotEmpty ? 28 : 14),
          s.$2 + (layout.windows.isNotEmpty ? 28 : 14),
        ),
    ];
    final signW = _signBoardWidth(theme);
    // Keep the center free for the sign plaque / rose window.
    blocked.add((
      len / 2 - math.max(signW, 90) / 2 - 12,
      len / 2 + math.max(signW, 90) / 2 + 12,
    ));
    final emblemBlock = _emblemBackWallBlock(layout, theme);
    if (emblemBlock != null) blocked.add(emblemBlock);
    final heroBlock = _heroBackWallBlock(layout);
    if (heroBlock != null) blocked.add(heroBlock);
    free = _freeIntervals(margin, len - margin, blocked);
    if (signW > 0) {
      final cx = len / 2;
      const z0 = 128.5;
      const h = 12.5;
      final frame = _mix(Color(layout.trimColor), Colors.black, 0.2);
      final board = _mix(
        theme.signColor ?? theme.accent,
        const Color(0xFF1B161C),
        0.72,
      );
      out.add(
        _Panel(
          u: cx - signW / 2,
          z: z0,
          w: signW,
          h: h,
          color: frame,
          bias: 0.06,
        ),
      );
      out.add(
        _Panel(
          u: cx - signW / 2 + 3,
          z: z0 + 3,
          w: signW - 6,
          h: h - 6,
          color: board,
          bias: 0.065,
        ),
      );
      out.add(
        _Panel(
          u: cx - signW / 2 + 6,
          z: z0 + h - 5,
          w: signW - 12,
          h: 1.6,
          color: _withAlpha(theme.signColor ?? theme.accent, 0.8),
          bias: 0.068,
        ),
      );
      out.add(
        _Panel(
          u: cx - signW / 2 + 6,
          z: z0 + 3.6,
          w: signW - 12,
          h: 1.6,
          color: _withAlpha(theme.signColor ?? theme.accent, 0.8),
          bias: 0.068,
        ),
      );
    }
  } else if (wall == 'front') {
    final cx = len / 2;
    final dh = layout.doorWidth / 2 + 20;
    free = _freeIntervals(margin, len - margin, [(cx - dh, cx + dh)]);
  } else {
    free = _freeIntervals(margin + 10, len - margin - 10, const []);
  }

  // Hang the frames into the free wall intervals, one slot each.
  final slots = <double>[];
  for (final iv in free) {
    var x = iv.$1 + 6;
    while (x + 54 <= iv.$2 - 2) {
      slots.add(x + 27);
      x += 54 + 18;
    }
  }
  for (var k = 0; k < frameIndices.length && k < slots.length; k++) {
    final idx = frameIndices[k];
    final zBase = (idx.isEven ? 84.0 : 86.0);
    out.addAll(
      _frameArtPanels(slots[k] - 27, zBase, idx * 7 + layout.id.length),
    );
  }

  // Tool pegboard on the repair shop's left wall.
  if (theme.pegboard && wall == 'left') {
    final pu = len * 0.52;
    const pw = 150.0;
    const ph = 56.0;
    const pz = 78.0;
    final board = const Color(0xFFB58652);
    out.add(
      _Panel(
        u: pu - pw / 2 - 4,
        z: pz - 4,
        w: pw + 8,
        h: ph + 8,
        color: const Color(0xFF5B4027),
        bias: 0.058,
      ),
    );
    out.add(
      _Panel(u: pu - pw / 2, z: pz, w: pw, h: ph, color: board, bias: 0.062),
    );
    for (var gx = 0; gx < 8; gx++) {
      for (var gz = 0; gz < 3; gz++) {
        out.add(
          _Panel(
            u: pu - pw / 2 + 10 + gx * 18,
            z: pz + 8 + gz * 18,
            w: 2.4,
            h: 2.4,
            color: const Color(0xFF8A6038),
            bias: 0.064,
          ),
        );
      }
    }
    final steel = const Color(0xFF3D434B);
    final steelLight = const Color(0xFF6C7682);
    // Wrench, hammer and saw silhouettes.
    out.add(
      _Panel(u: pu - 54, z: pz + 16, w: 5, h: 30, color: steel, bias: 0.068),
    );
    out.add(
      _Panel(u: pu - 58, z: pz + 42, w: 13, h: 8, color: steel, bias: 0.07),
    );
    out.add(
      _Panel(
        u: pu - 24,
        z: pz + 14,
        w: 4.5,
        h: 29,
        color: const Color(0xFF9A6B3C),
        bias: 0.068,
      ),
    );
    out.add(
      _Panel(
        u: pu - 34,
        z: pz + 40,
        w: 24,
        h: 9,
        color: steelLight,
        bias: 0.07,
      ),
    );
    out.add(
      _Panel(
        u: pu + 10,
        z: pz + 16,
        w: 30,
        h: 12,
        color: steelLight,
        bias: 0.068,
      ),
    );
    out.add(
      _Panel(
        u: pu + 12,
        z: pz + 28,
        w: 26,
        h: 22,
        color: const Color(0xFF9AA3AD),
        bias: 0.07,
      ),
    );
  }
  return out;
}

// --- 3D wall fixtures -------------------------------------------------------

void _addInteriorWallDecor3D(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  _addWallSign(items, f, layout, theme);
  if (theme.clock) _addWallClock(items, f, layout, theme);
  if (theme.emblem != InteriorEmblem.none) {
    _addEmblemPlaque(items, f, layout, theme);
  }
  if (theme.bookshelfWalls) {
    _addBookshelfWalls(items, f, layout, theme);
  }
  if (theme.ladder) _addLibraryLadder(items, f, layout, theme);
  if (theme.columns) _addWallColumns(items, f, layout, theme);
  if (theme.shelves != ShelfStyle.none && !theme.bookshelfWalls) {
    _addWallShelves(items, f, layout, theme);
  }
  if (theme.rgbTubes) _addRgbTubes(items, f, layout, theme);
}

void _addWallSign(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final txt = theme.signText;
  if (txt == null || txt.isEmpty) return;
  final cx = layout.width / 2;
  const thick = InteriorWorld.wallThickness;
  const y = thick + 2.0;
  const z = 134.8;
  final halfSpan = math.max(
    math.max(110.0, _signBoardWidth(theme) - 18) / 2,
    64.0,
  );
  final depth = _mountedWallDepth(
    f,
    cx - halfSpan,
    thick,
    cx + halfSpan,
    thick,
  );
  final color = theme.signColor ?? theme.accent;
  final pulse = 0.86 + 0.14 * math.sin(f.time * 2.2 + layout.id.length);
  _addSignText(
    items,
    f,
    wx: cx,
    wy: y,
    wz: z,
    wallDepth: depth,
    text: txt,
    width: math.max(110.0, _signBoardWidth(theme) - 18),
    height: 13.5,
    color: _mix(color, Colors.white, 0.62),
  );
  _addGlow(
    items,
    f,
    cx,
    y + 4,
    z,
    64,
    _withAlpha(color, (f.lampsOn ? 0.34 : 0.18) * pulse),
    bias: 0.52,
    sortDepth: depth,
  );
}

void _addWallClock(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final thick = InteriorWorld.wallThickness;
  final w = layout.width.toDouble();
  final h = layout.height.toDouble();
  double x;
  double y;
  double z;
  if (theme.bookshelfWalls) {
    x = w * 0.30;
    y = h - thick - 0.8;
    z = 106;
  } else {
    x = w - thick - 0.8;
    y = h * 0.24;
    z = 106;
  }
  final wallX = w - thick;
  final wallY = h - thick;
  final depth = theme.bookshelfWalls
      ? _mountedWallDepth(f, w * 0.30 - 19, wallY, w * 0.30 + 19, wallY)
      : _mountedWallDepth(f, wallX, h * 0.24 - 19, wallX, h * 0.24 + 19);
  const radius = 16.0;
  final rim = _mix(Color(layout.trimColor), Colors.black, 0.15);
  const face = Color(0xFFF7F0DF);
  final horizontal = theme.bookshelfWalls; // on the front wall, u runs along x
  final ux = horizontal ? 1.0 : 0.0;
  final uy = horizontal ? 0.0 : 1.0;
  // Bracket/hanger shadow.
  _addDisc3D(
    items,
    f,
    center: (x, y, z),
    ux: ux,
    uy: uy,
    radius: radius + 3,
    color: rim,
    segments: 20,
    bias: 0.14,
    sortDepth: depth,
  );
  _addDisc3D(
    items,
    f,
    center: (x, y, z),
    ux: ux,
    uy: uy,
    radius: radius,
    color: face,
    segments: 20,
    bias: 0.16,
    sortDepth: depth,
    strokeColor: _tone(rim, -0.25),
    strokeWidth: 1.6,
  );
  // Hour ticks as short world lines on the wall plane.
  final tickColor = _mix(Color(layout.trimColor), Colors.black, 0.35);
  final segs = <(_P3, _P3)>[];
  _P3 pt(double a, double r) => horizontal
      ? (x + math.sin(a) * r, y - 0.4, z + math.cos(a) * r)
      : (x - 0.4, y + math.sin(a) * r, z + math.cos(a) * r);
  for (var i = 0; i < 12; i++) {
    final a = i * math.pi / 6;
    segs.add((pt(a, radius * 0.74), pt(a, radius * 0.88)));
  }
  _addLineBatch3D(
    items,
    f,
    segs,
    color: tickColor,
    widthWorld: 1.4,
    minPx: 1.0,
    maxPx: 2.4,
    sortDepth: depth,
    bias: 0.2,
  );
  // Animated hands: one minute sweep every 48 seconds.
  final minuteA = f.time * (2 * math.pi / 48);
  final hourA = minuteA / 12;
  final handColor = const Color(0xFF2A2622);
  _addLineBatch3D(
    items,
    f,
    [
      (pt(0, 0), pt(minuteA, radius * 0.72)),
      (pt(0, 0), pt(hourA, radius * 0.48)),
    ],
    color: handColor,
    widthWorld: 1.9,
    minPx: 1.2,
    maxPx: 3.6,
    sortDepth: depth,
    bias: 0.22,
  );
  final c = f.cam.toCam(x, y, z);
  if (c.dep > _Cam.near) {
    final p = f.cam.project(c);
    items.add(
      _BillboardItem(
        px: p.dx,
        py: p.dy,
        scale: f.cam.focal / math.max(c.dep, _Cam.near),
        depth: c.hdep - 0.24,
        paintLocal: (canvas) {
          canvas.drawCircle(
            Offset.zero,
            1.2,
            _fillPaint
              ..shader = null
              ..color = const Color(0xFF2A2622),
          );
        },
      ),
    );
  }
}

/// Horizontal interval on the back wall reserved for a hero set-piece, so
/// frames and plaques never overlap it.
(double, double)? _heroBackWallBlock(InteriorLayout layout) =>
    switch (layout.id) {
      'church' => (690.0, 910.0),
      'bank' => (938.0, 1062.0),
      'hospital' => (922.0, 1128.0),
      'police' => (946.0, 1074.0),
      _ => null,
    };

(double, double)? _emblemBackWallBlock(
  InteriorLayout layout,
  InteriorTheme theme,
) {
  if (theme.emblem == InteriorEmblem.none) return null;
  final spans = _backWindowSpans(layout);
  final blocked = <(double, double)>[
    for (final s in spans) (s.$1 - 30, s.$2 + 30),
    (
      layout.width / 2 - math.max(_signBoardWidth(theme), 90) / 2 - 14,
      layout.width / 2 + math.max(_signBoardWidth(theme), 90) / 2 + 14,
    ),
  ];
  final hero = _heroBackWallBlock(layout);
  if (hero != null) blocked.add(hero);
  final free = _freeIntervals(46, layout.width - 46, blocked);
  for (final iv in free) {
    if (iv.$2 - iv.$1 >= 74) {
      final c = (iv.$1 + iv.$2) / 2;
      return (c - 40, c + 40);
    }
  }
  return null;
}

(int, double, double)? _emblemSpot(InteriorLayout layout, InteriorTheme theme) {
  // Prefer the back wall between the windows and the sign board.
  final backBlock = _emblemBackWallBlock(layout, theme);
  if (backBlock != null &&
      backBlock.$1 > 46 &&
      backBlock.$2 < layout.width - 46) {
    return (0, (backBlock.$1 + backBlock.$2) / 2, 98.0);
  }
  // Fall back to the front wall left of the doorway.
  final cx = layout.width / 2;
  final leftWidth = cx - layout.doorWidth / 2 - 30;
  if (leftWidth > 120) return (1, leftWidth * 0.5, 100.0);
  return null;
}

void _addEmblemPlaque(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final spot = _emblemSpot(layout, theme);
  if (spot == null) return;
  final (wall, u, z) = spot;
  final thick = InteriorWorld.wallThickness;
  final onBack = wall == 0;
  final wallPlane = onBack ? thick : layout.height - thick;
  final yWall = onBack ? thick + 0.6 : layout.height - thick - 0.6;
  final depth = _mountedWallDepth(f, u - 44, wallPlane, u + 44, wallPlane);
  // The plaque faces into the room: back wall normal +y, front wall -y.
  final inward = onBack ? 1.0 : -1.0;
  final baseColor = _mix(
    Color(layout.trimColor),
    const Color(0xFF3A2B20),
    0.35,
  );
  final gold = _mix(theme.accent2, const Color(0xFFD9B45B), 0.6);
  void poly(List<(double, double)> shape, Color color, double bias) {
    _addWorldPoly(
      items,
      f,
      [for (final s in shape) (u + s.$1, yWall + inward * 0.8, z + s.$2)],
      color,
      sortDepth: depth,
      bias: bias,
      fog: true,
    );
  }

  // Shield-shaped plaque built from overlapping quads.
  poly(
    [(-26, -14), (26, -14), (26, 6), (16, 22), (-16, 22), (-26, 6)],
    gold,
    0.14,
  );
  poly(
    [(-22, -11), (22, -11), (22, 5), (13, 18), (-13, 18), (-22, 5)],
    baseColor,
    0.16,
  );
  switch (theme.emblem) {
    case InteriorEmblem.cross:
      poly([(-4, -6), (4, -6), (4, 12), (-4, 12)], gold, 0.19);
      poly([(-11, 0), (11, 0), (11, 6), (-11, 6)], gold, 0.2);
      break;
    case InteriorEmblem.star:
      for (var i = 0; i < 5; i++) {
        final a = -math.pi / 2 + i * 2 * math.pi / 5;
        final a2 = a + math.pi / 5;
        poly(
          [
            (0, 4.5),
            (math.cos(a) * 14, 4.5 + math.sin(a) * 14),
            (math.cos(a + 0.35) * 7, 4.5 + math.sin(a + 0.35) * 7),
          ],
          gold,
          0.19 + i * 0.002,
        );
        poly(
          [
            (0, 4.5),
            (math.cos(a - 0.35) * 7, 4.5 + math.sin(a - 0.35) * 7),
            (math.cos(a2) * 14, 4.5 + math.sin(a2) * 14),
          ],
          gold,
          0.19 + i * 0.002,
        );
      }
      break;
    case InteriorEmblem.books:
      poly(
        [(-13, 3), (-1, 3), (-1, 13), (-13, 13)],
        _mix(gold, Colors.white, 0.2),
        0.19,
      );
      poly(
        [(1, 0), (13, 0), (13, 10), (1, 10)],
        _mix(theme.accent, Colors.white, 0.35),
        0.19,
      );
      poly(
        [(-14, -6), (14, -6), (14, -1), (-14, -1)],
        _mix(gold, Colors.black, 0.2),
        0.19,
      );
      break;
    case InteriorEmblem.tools:
      poly(
        [(-4, -4), (4, -4), (4, 13), (-4, 13)],
        _mix(const Color(0xFFC8CED6), Colors.white, 0.2),
        0.19,
      );
      poly(
        [(-11, 9), (11, 9), (11, 14), (-11, 14)],
        const Color(0xFF9AA3AD),
        0.19,
      );
      poly(
        [(-10, -1), (-5, -1), (-5, 8), (-10, 8)],
        const Color(0xFFC8CED6),
        0.19,
      );
      break;
    case InteriorEmblem.coffee:
      poly(
        [(-12, -2), (8, -2), (8, 10), (-12, 10)],
        _mix(gold, Colors.white, 0.35),
        0.19,
      );
      poly([(8, 1), (14, 1), (14, 7), (8, 7)], baseColor, 0.195);
      poly(
        [(-9, -7), (-6, -7), (-6, -3), (-9, -3)],
        Colors.white.withValues(alpha: 0.5),
        0.19,
      );
      poly(
        [(-2, -8), (1, -8), (1, -3), (-2, -3)],
        Colors.white.withValues(alpha: 0.5),
        0.19,
      );
      break;
    case InteriorEmblem.none:
      break;
  }
  final c = f.cam.toCam(u, yWall + inward * 1.5, z + 4);
  if (c.dep > _Cam.near) {
    _addGlow(
      items,
      f,
      u,
      yWall + inward * 3,
      z + 4,
      44,
      _withAlpha(gold, 0.16),
      bias: 0.55,
      sortDepth: depth,
    );
  }
}

List<_Panel> _bookcasePanels(double len, int seed) {
  final out = <_Panel>[];
  final wood = const Color(0xFF6D4829);
  final woodLight = _tone(wood, 0.18);
  const dark = Color(0xFF2E1E12);
  final shelves = 4;
  final rowH = 104.0 / shelves;
  final rnd = math.Random(seed);
  const palette = [
    Color(0xFFB04A3F),
    Color(0xFF3F6FA3),
    Color(0xFF4E8C5A),
    Color(0xFFC99A3C),
    Color(0xFF7A5AA6),
    Color(0xFFD5C4A1),
    Color(0xFF46687A),
    Color(0xFF9C5B3A),
  ];
  for (var r = 0; r < shelves; r++) {
    final z = 6.0 + r * (rowH + 2);
    out.add(
      _Panel(u: 1, z: z, w: len - 2, h: rowH - 4, color: dark, bias: 0.05),
    );
    var x = 5.0;
    while (x < len - 8) {
      final bw = 4.0 + rnd.nextDouble() * 5;
      if (x + bw > len - 4) break;
      final bh = rowH * (0.62 + rnd.nextDouble() * 0.24);
      final c = palette[rnd.nextInt(palette.length)];
      out.add(_Panel(u: x, z: z + 2, w: bw, h: bh, color: c, bias: 0.06));
      out.add(
        _Panel(
          u: x,
          z: z + 2 + bh - 3,
          w: bw,
          h: 3,
          color: _tone(c, 0.28),
          bias: 0.062,
        ),
      );
      x += bw + 0.7;
      if (rnd.nextDouble() < 0.12) x += 6;
    }
    out.add(
      _Panel(u: 0, z: z - 2.5, w: len, h: 3.5, color: woodLight, bias: 0.07),
    );
  }
  out.add(_Panel(u: -3, z: 0, w: 4, h: 118, color: wood, bias: 0.075));
  out.add(_Panel(u: len - 1, z: 0, w: 4, h: 118, color: wood, bias: 0.075));
  out.add(_Panel(u: 0, z: 110, w: len, h: 8, color: woodLight, bias: 0.075));
  out.add(
    _Panel(u: 0, z: 0, w: len, h: 6, color: _tone(wood, -0.2), bias: 0.075),
  );
  return out;
}

void _addBookshelfWalls(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const thick = InteriorWorld.wallThickness;
  const depth = 22.0;
  final h = layout.height.toDouble();
  final w = layout.width.toDouble();
  final wood = const Color(0xFF5C3C22);
  final woodLight = _tone(wood, 0.16);
  var seg = 0;
  for (var y = 150.0; y + 96 < h - 120; y += 98) {
    const len = 96.0;
    // Left wall run.
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(thick, y, thick + depth, y + len),
      0,
      120,
      wood,
      topColor: woodLight,
      cornice: woodLight,
      corniceH: 4,
      plinth: _tone(wood, -0.25),
      plinthH: 6,
      panels: {
        _BoxSide.front: _bookcasePanels(len, layout.id.length * 31 + seg * 7),
      },
      depthBias: 0.03,
    );
    // Right wall run.
    _addRectBlock(
      items,
      f,
      Rect.fromLTRB(w - thick - depth, y, w - thick, y + len),
      0,
      120,
      wood,
      topColor: woodLight,
      cornice: woodLight,
      corniceH: 4,
      plinth: _tone(wood, -0.25),
      plinthH: 6,
      panels: {
        _BoxSide.back: _bookcasePanels(len, layout.id.length * 17 + seg * 11),
      },
      depthBias: 0.03,
    );
    seg++;
  }
}

void _addLibraryLadder(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final thick = InteriorWorld.wallThickness;
  final y0 = layout.height * 0.44;
  const railGap = 46.0;
  final topX = thick + 34.0;
  final footX = thick + 82.0;
  const topZ = 112.0;
  final wood = const Color(0xFF8A5A32);
  final segs = <(_P3, _P3)>[];
  for (final dy in [0.0, railGap]) {
    segs.add(((footX, y0 + dy, 2.0), (topX, y0 + dy, topZ)));
  }
  const rungs = 8;
  for (var i = 1; i <= rungs; i++) {
    final t = i / (rungs + 1);
    final x = footX + (topX - footX) * t;
    final z = 2.0 + (topZ - 2.0) * t;
    segs.add(((x, y0, z), (x, y0 + railGap, z)));
  }
  _addLineBatch3D(
    items,
    f,
    segs,
    color: wood,
    widthWorld: 2.6,
    minPx: 1.4,
    maxPx: 6.0,
    sortDepth: f.cam.depthOf((footX + topX) / 2, y0 + railGap / 2),
    bias: 0.16,
  );
}

void _addWallColumns(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const thick = InteriorWorld.wallThickness;
  final w = layout.width.toDouble();
  final h = layout.height.toDouble();
  final color = theme.columnColor ?? const Color(0xFFEDE6D8);
  final cap = _tone(color, 0.14);
  final base = _tone(color, -0.16);
  const radius = 13.0;
  const inset = 30.0;
  for (var y = 168.0; y < h - 150; y += 176) {
    for (final left in [true, false]) {
      final cx = left ? thick + inset : w - thick - inset;
      // Plinth and base.
      _addRectBlock(
        items,
        f,
        Rect.fromCenter(center: Offset(cx, y), width: 34, height: 34),
        0,
        10,
        base,
        topColor: _tone(base, 0.12),
        plinth: _tone(base, -0.2),
        plinthH: 4,
      );
      _addCylinder(
        items,
        f,
        cx: cx,
        cy: y,
        radius: radius + 4,
        radiusTop: radius,
        z0: 10,
        z1: 18,
        color: base,
        topColor: base,
        segments: 14,
      );
      // Shaft.
      _addCylinder(
        items,
        f,
        cx: cx,
        cy: y,
        radius: radius,
        z0: 18,
        z1: 130,
        color: color,
        topColor: cap,
        segments: 16,
      );
      // Fluting highlights: thin vertical strips on the room-facing side.
      _addLineBatch3D(
        items,
        f,
        [
          (
            (
              cx + (left ? radius * 0.7 : -radius * 0.7),
              y - radius * 0.5,
              22.0,
            ),
            (
              cx + (left ? radius * 0.7 : -radius * 0.7),
              y - radius * 0.5,
              128.0,
            ),
          ),
          (
            (
              cx + (left ? radius * 0.7 : -radius * 0.7),
              y + radius * 0.5,
              22.0,
            ),
            (
              cx + (left ? radius * 0.7 : -radius * 0.7),
              y + radius * 0.5,
              128.0,
            ),
          ),
        ],
        color: _tone(color, -0.2),
        widthWorld: 1.2,
        minPx: 0.8,
        maxPx: 2.6,
        sortDepth: f.cam.depthOf(cx, y),
        bias: 0.06,
      );
      // Capital.
      _addCylinder(
        items,
        f,
        cx: cx,
        cy: y,
        radius: radius + 4,
        radiusTop: radius + 7,
        z0: 130,
        z1: 136,
        color: cap,
        topColor: cap,
        segments: 14,
      );
      _addRectBlock(
        items,
        f,
        Rect.fromCenter(center: Offset(cx, y), width: 42, height: 42),
        136,
        141,
        cap,
        topColor: _tone(cap, 0.16),
        plinth: base,
        plinthH: 3,
        drawTop: false,
      );
    }
  }
}

void _addWallShelves(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const thick = InteriorWorld.wallThickness;
  final w = layout.width.toDouble();
  final h = layout.height.toDouble();
  final uCenter = h * 0.62;
  const halfLen = 62.0;
  const boardZ = 96.0;
  const depth = 15.0;
  final wood = _mix(Color(layout.trimColor), const Color(0xFF6B4A2C), 0.5);
  final rnd = math.Random(layout.id.length * 53 + 7);
  for (final left in [true, false]) {
    if (!left && layout.id == 'home') continue;
    final x0 = left ? thick : w - thick - depth;
    final x1 = left ? thick + depth : w - thick;
    final rect = Rect.fromLTRB(x0, uCenter - halfLen, x1, uCenter + halfLen);
    _addRectBlock(
      items,
      f,
      rect,
      boardZ,
      boardZ + 4,
      wood,
      topColor: _tone(wood, 0.18),
      plinth: _tone(wood, -0.28),
      plinthH: 2,
      cornice: _tone(wood, 0.1),
      corniceH: 1.5,
    );
    // Two support brackets.
    for (final dy in [-halfLen + 14, halfLen - 14]) {
      _addRectBlock(
        items,
        f,
        Rect.fromLTRB(x0, uCenter + dy - 2.5, x1, uCenter + dy + 2.5),
        boardZ - 10,
        boardZ,
        _tone(wood, -0.18),
        drawTop: false,
        depthBias: 0.02,
      );
    }
    final topZ = boardZ + 4;
    final shelfX = left ? thick + depth * 0.5 : w - thick - depth * 0.5;
    final baseDepth = f.cam.depthOf(shelfX, uCenter);
    switch (theme.shelves) {
      case ShelfStyle.books:
        var y = uCenter - halfLen + 10;
        while (y < uCenter + halfLen - 10) {
          final bw = 4.0 + rnd.nextDouble() * 4;
          final bh = 15.0 + rnd.nextDouble() * 10;
          final c = _shelfBookColor(rnd);
          _addRectBlock(
            items,
            f,
            Rect.fromCenter(
              center: Offset(shelfX, y + bw / 2),
              width: 10,
              height: bw,
            ),
            topZ,
            topZ + bh,
            c,
            topColor: _tone(c, 0.22),
            plinth: Colors.white.withValues(alpha: 0.6),
            plinthH: 1.6,
            depthBias: 0.03,
          );
          y += bw + 1.2;
          if (rnd.nextDouble() < 0.15) y += 5;
        }
        break;
      case ShelfStyle.bottles:
        for (var i = 0; i < 6; i++) {
          final y = uCenter - halfLen + 12 + i * 18.5;
          final c = const [
            Color(0xFF2F5D3A),
            Color(0xFF6B2C3A),
            Color(0xFFC99A3C),
          ][i % 3];
          _addCylinder(
            items,
            f,
            cx: shelfX,
            cy: y,
            radius: 4.2,
            z0: topZ,
            z1: topZ + 17,
            color: c,
            topColor: _tone(c, 0.25),
            radiusTop: 3.6,
            segments: 10,
            bias: 0.03,
          );
          _addCylinder(
            items,
            f,
            cx: shelfX,
            cy: y,
            radius: 1.7,
            z0: topZ + 17,
            z1: topZ + 25,
            color: c,
            topColor: _tone(c, 0.3),
            segments: 8,
            bias: 0.035,
          );
        }
        break;
      case ShelfStyle.cups:
        for (var i = 0; i < 5; i++) {
          final y = uCenter - halfLen + 14 + i * 22.5;
          final c = const [
            Color(0xFFF3E7D2),
            Color(0xFFD9A45B),
            Color(0xFF7FA6C9),
            Color(0xFFE7D8C8),
          ][i % 4];
          _addCylinder(
            items,
            f,
            cx: shelfX,
            cy: y,
            radius: 5.2,
            radiusTop: 6.2,
            z0: topZ,
            z1: topZ + 10,
            color: c,
            topColor: _tone(c, 0.2),
            segments: 12,
            bias: 0.03,
          );
          _addCylinder(
            items,
            f,
            cx: shelfX,
            cy: y,
            radius: 6.4,
            z0: topZ - 1.2,
            z1: topZ + 1.2,
            color: _tone(c, -0.15),
            topColor: _tone(c, 0.1),
            segments: 12,
            bias: 0.032,
          );
        }
        break;
      case ShelfStyle.plants:
        for (var i = 0; i < 4; i++) {
          final y = uCenter - halfLen + 18 + i * 29;
          final pot = const Color(0xFFB56A4C);
          _addCylinder(
            items,
            f,
            cx: shelfX,
            cy: y,
            radius: 6.2,
            radiusTop: 5.4,
            z0: topZ,
            z1: topZ + 9,
            color: pot,
            topColor: _tone(pot, 0.15),
            segments: 10,
            bias: 0.03,
          );
          final leaf = const Color(0xFF5E9A58);
          _addSphere(
            items,
            f,
            shelfX,
            y,
            topZ + 14,
            6.5 + i * 0.5,
            leaf,
            bias: 0.04,
            sortDepth: baseDepth,
          );
          _addSphere(
            items,
            f,
            shelfX + (left ? 2 : -2),
            y + 3,
            topZ + 18,
            4.6,
            _tone(leaf, 0.18),
            bias: 0.045,
            sortDepth: baseDepth,
          );
          // Trailing vine.
          _addLineBatch3D(
            items,
            f,
            [((shelfX, y + 4, topZ + 8), (shelfX, y + 8, topZ - 6))],
            color: _tone(leaf, -0.1),
            widthWorld: 1.6,
            minPx: 1.0,
            maxPx: 3.0,
            sortDepth: baseDepth,
            bias: 0.05,
          );
        }
        break;
      case ShelfStyle.none:
        break;
    }
  }
}

Color _shelfBookColor(math.Random rnd) {
  const palette = [
    Color(0xFFB04A3F),
    Color(0xFF3F6FA3),
    Color(0xFF4E8C5A),
    Color(0xFFC99A3C),
    Color(0xFF7A5AA6),
    Color(0xFFD5C4A1),
    Color(0xFF46687A),
    Color(0xFF9C5B3A),
  ];
  return palette[rnd.nextInt(palette.length)];
}

void _addRgbTubes(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const thick = InteriorWorld.wallThickness;
  final w = layout.width.toDouble();
  final h = layout.height.toDouble();
  const z = 120.0;
  const halfZ = 2.4;
  const segLen = 96.0;
  for (final left in [true, false]) {
    final wx = left ? thick + 2.0 : w - thick - 2.0;
    var i = 0;
    for (var y = 80.0; y + segLen < h - 110; y += segLen + 8, i++) {
      final hue = (f.time * 0.16 + i * 0.115 + (left ? 0.0 : 0.05)) % 1.0;
      final c = HSVColor.fromAHSV(1.0, hue, 0.78, 1.0).toColor();
      final depth = _mountedWallDepth(f, wx, y, wx, y + segLen);
      _addWorldPoly(
        items,
        f,
        [
          (wx, y, z - halfZ),
          (wx, y + segLen, z - halfZ),
          (wx, y + segLen, z + halfZ),
          (wx, y, z + halfZ),
        ],
        c,
        sortDepth: depth,
        bias: 0.12,
        fog: false,
      );
      // Caps.
      for (final yy in [y, y + segLen]) {
        _addWorldPoly(
          items,
          f,
          [
            (wx, yy - 2.5, z - halfZ - 1.5),
            (wx, yy + 2.5, z - halfZ - 1.5),
            (wx, yy + 2.5, z + halfZ + 1.5),
            (wx, yy - 2.5, z + halfZ + 1.5),
          ],
          const Color(0xFF2B2E38),
          sortDepth: depth,
          bias: 0.13,
        );
      }
      if (i.isEven) {
        _addGlow(
          items,
          f,
          left ? wx + 14 : wx - 14,
          y + segLen / 2,
          z,
          38,
          _withAlpha(c, 0.22),
          bias: 0.5,
          sortDepth: depth,
        );
      }
    }
  }
}
