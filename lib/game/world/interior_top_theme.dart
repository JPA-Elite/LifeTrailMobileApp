part of 'interior_world.dart';

// ---------------------------------------------------------------------------
// Top-view interior theming: wallpaper, wainscot, wall decor, lamp light
// pools, window shafts, per-venue 2D hero set-pieces and living ambience.
// Reads the same [InteriorTheme] presets as the first-person renderer so the
// map view matches the upgraded rooms.
// ---------------------------------------------------------------------------

const Set<String> _topOpenAirInteriors = {
  'park',
  'plaza',
  'beach',
  'fishing',
  'amusement',
};

bool _topOpenAir(String id) => _topOpenAirInteriors.contains(id);

Color _topTone(Color c, double amount) => amount >= 0
    ? Color.lerp(c, Colors.white, amount)!
    : Color.lerp(c, Colors.black, -amount)!;

Color _topAlpha(Color c, double alpha) => c.withValues(alpha: alpha);

/// Rect [rect] with [holes] punched out via path subtraction.
Path _topRectMinus(Rect rect, List<Rect> holes) {
  var path = Path()..addRect(rect);
  for (final hole in holes) {
    path = Path.combine(
      PathOperation.difference,
      path,
      Path()..addRect(hole),
    );
  }
  return path;
}

List<(double, double)> _topFreeIntervals(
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
      if (iv.$2 - iv.$1 > 6) iv,
  ];
}

/// Horizontal span reserved on the back wall by a venue's mounted hero.
(double, double)? _topHeroWallBlock(InteriorLayout layout) =>
    switch (layout.id) {
      'church' => (692.0, 910.0),
      'bank' => (936.0, 1064.0),
      'hospital' => (868.0, 1182.0),
      'police' => (944.0, 1076.0),
      _ => null,
    };

void _paintTopText(
  Canvas canvas,
  Rect rect,
  String text,
  Color color,
  double fontSize, {
  bool shadow = false,
}) {
  canvas.save();
  canvas.translate(rect.left, rect.top);
  drawCenteredLabel(
    canvas,
    Vector2(rect.width, rect.height),
    text,
    color: color,
    fontSize: fontSize,
    shadow: shadow,
  );
  canvas.restore();
}

// --- Wall and floor decor plan ---------------------------------------------

class _TopWallDecorPlan {
  Offset? signSpot;
  double signWidth = 0;
  Offset? emblemSpot;
  Offset? clockSpot;
  Offset? pegboardSpot;
  final List<double> shelfCenters = [];
  final List<(Offset, int)> frames = [];
}

_TopWallDecorPlan _planTopWallDecor(
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final plan = _TopWallDecorPlan();
  if (_topOpenAir(layout.id)) return plan;
  final w = layout.width.toDouble();
  final blocked = <(double, double)>[
    for (final win in layout.windows)
      (
        win.x.toDouble() - 4,
        (win.x + win.width).toDouble() + 4,
      ),
  ];
  final heroBlock = _topHeroWallBlock(layout);
  if (heroBlock != null) blocked.add(heroBlock);
  final free = _topFreeIntervals(34, w - 34, blocked);

  Offset? take(double width, double targetX) {
    var bestI = -1;
    var bestC = 0.0;
    var bestD = double.infinity;
    for (var i = 0; i < free.length; i++) {
      final (a, b) = free[i];
      if (b - a < width) continue;
      final c = targetX.clamp(a + width / 2, b - width / 2).toDouble();
      final d = (c - targetX).abs();
      if (d < bestD) {
        bestD = d;
        bestI = i;
        bestC = c;
      }
    }
    if (bestI < 0) return null;
    final (a, b) = free.removeAt(bestI);
    final leftEnd = bestC - width / 2;
    final rightStart = bestC + width / 2;
    if (leftEnd - a > 10) free.add((a, leftEnd));
    if (b - rightStart > 10) free.add((rightStart, b));
    free.sort((x, y) => x.$1.compareTo(y.$1));
    return Offset(bestC, 0);
  }

  final signText = theme.signText;
  if (signText != null && signText.isNotEmpty) {
    final sw = (signText.length * 11.0 + 36.0).clamp(78.0, 176.0).toDouble();
    final p = take(sw + 14, w / 2);
    if (p != null) {
      plan.signSpot = p;
      plan.signWidth = sw;
    }
  }
  if (theme.emblem != InteriorEmblem.none) {
    final p =
        take(62, w / 2) ??
        take(62, w * 0.24) ??
        take(62, w * 0.76) ??
        take(62, w * 0.5);
    if (p != null) plan.emblemSpot = Offset(p.dx, 82);
  }
  if (theme.clock) {
    final p =
        take(58, w * 0.72) ??
        take(58, w * 0.28) ??
        take(58, w / 2) ??
        take(58, w * 0.5);
    if (p != null) plan.clockSpot = Offset(p.dx, 80);
  }
  if (theme.pegboard) {
    final p =
        take(132, w * 0.3) ??
        take(132, w * 0.7) ??
        take(132, w / 2);
    if (p != null) plan.pegboardSpot = Offset(p.dx, 84);
  }
  if (theme.shelves != ShelfStyle.none && !theme.bookshelfWalls) {
    final targets = [w * 0.27, w * 0.73];
    final count = layout.id == 'home' ? 1 : 2;
    for (var i = 0; i < count; i++) {
      final p = take(140, targets[i]) ?? take(140, w / 2);
      if (p != null) plan.shelfCenters.add(p.dx);
    }
  }
  if (theme.frames > 0) {
    final targets = [w * 0.16, w * 0.84, w * 0.34, w * 0.66, w * 0.5];
    for (var i = 0; i < theme.frames; i++) {
      final p =
          take(56, targets[i % targets.length]) ??
          take(56, w * 0.5);
      if (p == null) break;
      plan.frames.add((
        Offset(p.dx, i.isEven ? 78 : 88),
        layout.id.length * 7 + i * 11 + 3,
      ));
    }
  }
  return plan;
}

// --- Wall theme block ------------------------------------------------------

class InteriorWallThemeBlock extends PositionComponent {
  final InteriorLayout layout;
  final InteriorTheme theme;
  double _clock = 0;
  ui.Picture? _picture;

  late final _TopWallDecorPlan _plan = _planTopWallDecor(layout, theme);

  InteriorWallThemeBlock({required this.layout, required this.theme})
    : super(
        position: Vector2.zero(),
        size: Vector2(layout.width, layout.height),
        priority: 2,
      );

  @override
  void update(double dt) {
    _clock += dt;
    super.update(dt);
  }

  @override
  void render(Canvas canvas) {
    final pic = _picture ??= _record();
    canvas.drawPicture(pic);
    final clockSpot = _plan.clockSpot;
    if (clockSpot != null) {
      _paintTopClockHands(canvas, clockSpot, _clock);
    }
  }

  ui.Picture _record() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(
      recorder,
      Rect.fromLTWH(0, 0, layout.width.toDouble(), layout.height.toDouble()),
    );
    if (_topOpenAir(layout.id)) {
      _paintTopOpenLotWalls(canvas, layout, theme);
      return recorder.endRecording();
    }
    _paintTopClosedWalls(canvas, layout, theme);
    if (theme.bookshelfWalls) {
      _paintTopBookshelfWalls(canvas, layout, theme);
      if (theme.ladder) _paintTopLadder(canvas, layout);
    }
    if (theme.columns) _paintTopColumns(canvas, layout, theme);
    final plan = _plan;
    final signSpot = plan.signSpot;
    if (signSpot != null) {
      _paintTopSign(canvas, signSpot, plan.signWidth, theme);
    }
    final emblemSpot = plan.emblemSpot;
    if (emblemSpot != null) {
      _paintTopEmblem(canvas, emblemSpot, layout, theme);
    }
    final clockSpot = plan.clockSpot;
    if (clockSpot != null) {
      _paintTopClockFace(canvas, clockSpot, layout, theme);
    }
    final pegSpot = plan.pegboardSpot;
    if (pegSpot != null) _paintTopPegboard(canvas, pegSpot, theme);
    for (final cx in plan.shelfCenters) {
      _paintTopShelf(canvas, cx, layout, theme);
    }
    for (final (center, seed) in plan.frames) {
      _paintTopFrame(canvas, center, seed);
    }
    if (theme.bunting) _paintTopBunting(canvas, layout, theme);
    if (theme.stringLights) _paintTopStringLights(canvas, layout, theme);
    if (theme.rgbTubes) _paintTopRgbTubes(canvas, layout, theme);
    return recorder.endRecording();
  }
}

void _paintTopOpenLotWalls(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final w = layout.width.toDouble();
  final h = layout.height.toDouble();
  const t = InteriorWorld.wallThickness;
  const bh = InteriorWorld.backWallHeight;
  final base = Color(layout.wallColor);
  final trim = Color(layout.trimColor);
  final doorHalf = layout.doorWidth / 2;
  final bands = <Rect>[
    Rect.fromLTWH(0, 0, w, bh),
    Rect.fromLTWH(0, bh, t, h - bh),
    Rect.fromLTWH(w - t, bh, t, h - bh),
    Rect.fromLTWH(0, h - t, w / 2 - doorHalf, t),
    Rect.fromLTWH(w / 2 + doorHalf, h - t, w / 2 - doorHalf, t),
  ];
  final sideBase = _mixColor(trim, base, 0.3);
  for (var i = 0; i < bands.length; i++) {
    final r = bands[i];
    if (r.width <= 0 || r.height <= 0) continue;
    canvas.drawRect(r, Paint()..color = i == 0 ? base : sideBase);
    canvas.drawRect(
      r,
      Paint()
        ..shader = ui.Gradient.linear(r.topLeft, r.bottomRight, [
          Colors.white.withValues(alpha: 0.12),
          Colors.black.withValues(alpha: 0.10),
        ]),
    );
  }
  // Accent stripes along the inner edge of the lot perimeter.
  final accent = theme.accent;
  final inner = Rect.fromLTRB(t, bh, w - t, h - t);
  canvas.drawRect(
    Rect.fromLTRB(inner.left, inner.top - 3, inner.right, inner.top),
    Paint()..color = _topTone(base, -0.22),
  );
  canvas.drawRect(
    Rect.fromLTRB(inner.left - 2, inner.top, inner.left, inner.bottom),
    Paint()..color = _topAlpha(accent, 0.55),
  );
  canvas.drawRect(
    Rect.fromLTRB(inner.right, inner.top, inner.right + 2, inner.bottom),
    Paint()..color = _topAlpha(accent, 0.55),
  );
  canvas.drawRect(
    Rect.fromLTWH(0, 0, w, 3),
    Paint()..color = _topTone(base, 0.16),
  );
  if (theme.stringLights) _paintTopStringLights(canvas, layout, theme);
}

void _paintTopClosedWalls(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final w = layout.width.toDouble();
  final h = layout.height.toDouble();
  const t = InteriorWorld.wallThickness;
  const bh = InteriorWorld.backWallHeight;
  final base = Color(layout.wallColor);
  final trim = Color(layout.trimColor);
  final wainsBase = theme.wainscotColor ?? _mixColor(base, trim, 0.35);
  final wainsH = theme.wainscot == WainscotKind.none
      ? 0.0
      : theme.wainscotHeight.clamp(26.0, 86.0).toDouble();
  final windowRects = [
    for (final win in layout.windows)
      Rect.fromLTWH(win.x, win.y, win.width, win.height),
  ];

  // Back wall face: base paint, wallpaper pattern, wainscot and baseboard,
  // clipped around the glazed window openings.
  final backArea = Rect.fromLTWH(0, 0, w, bh);
  canvas.save();
  canvas.clipPath(_topRectMinus(backArea, windowRects));
  canvas.drawRect(backArea, Paint()..color = base);
  canvas.drawRect(
    backArea,
    Paint()
      ..shader = ui.Gradient.linear(Offset(0, 0), Offset(0, bh), [
        Colors.white.withValues(alpha: 0.12),
        Colors.transparent,
        Colors.black.withValues(alpha: 0.12),
      ], const [0.0, 0.45, 1.0]),
  );
  if (theme.wallpaper != WallpaperKind.none) {
    _paintTopWallpaper(canvas, backArea, theme);
  }
  if (wainsH > 0) {
    final bandRect = Rect.fromLTRB(0, bh - wainsH, w, bh);
    _paintTopWainscot(canvas, bandRect, theme, wainsBase, horizontal: true);
    canvas.drawRect(
      Rect.fromLTWH(0, bandRect.top - 3.5, w, 3.5),
      Paint()..color = _topTone(trim, -0.16),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, bandRect.top, w, 1.2),
      Paint()..color = Colors.white.withValues(alpha: 0.24),
    );
  }
  // Baseboard along the floor edge of the back wall.
  canvas.drawRect(
    Rect.fromLTWH(0, bh - 4, w, 4),
    Paint()..color = _topTone(trim, -0.35),
  );
  canvas.restore();

  // Cornice strip along the very top of the back wall.
  canvas.drawRect(
    Rect.fromLTWH(0, 0, w, 3),
    Paint()..color = _topTone(trim, -0.18),
  );
  canvas.drawRect(
    Rect.fromLTWH(0, 3, w, 1.4),
    Paint()..color = Colors.white.withValues(alpha: 0.22),
  );

  // Side and front walls: themed wainscot colour with fine pattern detail.
  final sideBase = theme.wainscot != WainscotKind.none
      ? wainsBase
      : _mixColor(trim, base, 0.18);
  final sideRects = <Rect>[
    Rect.fromLTWH(0, bh, t, h - bh - t),
    Rect.fromLTWH(w - t, bh, t, h - bh - t),
    Rect.fromLTWH(0, h - t, w / 2 - layout.doorWidth / 2, t),
    Rect.fromLTWH(w / 2 + layout.doorWidth / 2, h - t, w / 2 - layout.doorWidth / 2, t),
  ];
  for (final r in sideRects) {
    if (r.width <= 0 || r.height <= 0) continue;
    canvas.drawRect(r, Paint()..color = sideBase);
    canvas.drawRect(
      r,
      Paint()
        ..shader = ui.Gradient.linear(r.topLeft, r.bottomRight, [
          Colors.white.withValues(alpha: 0.12),
          Colors.black.withValues(alpha: 0.12),
        ]),
    );
    if (theme.wainscot != WainscotKind.none) {
      _paintTopWainscot(
        canvas,
        r,
        theme,
        sideBase,
        horizontal: r.width > r.height,
        horizontalBands: false,
      );
    } else if (theme.wallpaper != WallpaperKind.none) {
      canvas.save();
      canvas.clipRect(r);
      _paintTopWallpaper(canvas, r, theme);
      canvas.restore();
    }
  }

  // Crisp inner edges separating the walls from the room floor.
  final edgeDark = _mixColor(trim, Colors.black, 0.38);
  canvas.drawRect(
    Rect.fromLTWH(t - 2, bh, 2, h - bh - t),
    Paint()..color = edgeDark,
  );
  canvas.drawRect(
    Rect.fromLTWH(w - t, bh, 2, h - bh - t),
    Paint()..color = edgeDark,
  );
  canvas.drawRect(
    Rect.fromLTWH(0, h - t, w / 2 - layout.doorWidth / 2, 2),
    Paint()..color = edgeDark,
  );
  canvas.drawRect(
    Rect.fromLTWH(w / 2 + layout.doorWidth / 2, h - t, w / 2 - layout.doorWidth / 2, 2),
    Paint()..color = edgeDark,
  );
}

void _paintTopWallpaper(
  Canvas canvas,
  Rect rect,
  InteriorTheme theme,
) {
  canvas.save();
  canvas.clipRect(rect);
  switch (theme.wallpaper) {
    case WallpaperKind.none:
      break;
    case WallpaperKind.stripes:
      const pitch = 30.0;
      const band = 12.0;
      final hi = Paint()..color = Colors.white.withValues(alpha: 0.14);
      final pin = Paint()
        ..color = const Color(0xFF6B4E3A).withValues(alpha: 0.10)
        ..strokeWidth = 1.5;
      for (double x = rect.left - pitch; x < rect.right + pitch; x += pitch) {
        canvas.drawRect(
          Rect.fromLTWH(x + 5, rect.top, band, rect.height),
          hi,
        );
        canvas.drawLine(
          Offset(x + 22, rect.top),
          Offset(x + 22, rect.bottom),
          pin,
        );
      }
      break;
    case WallpaperKind.dots:
      const stepX = 28.0;
      const stepY = 26.0;
      final dot = Paint()..color = Colors.white.withValues(alpha: 0.20);
      var row = 0;
      for (double y = rect.top + stepY / 2; y < rect.bottom; y += stepY, row++) {
        final off = row.isEven ? 0.0 : stepX / 2;
        for (double x = rect.left + stepX / 2 - off; x < rect.right; x += stepX) {
          canvas.drawCircle(Offset(x, y), 2.2, dot);
        }
      }
      break;
    case WallpaperKind.diamond:
      const step = 30.0;
      final line = Paint()
        ..color = Colors.white.withValues(alpha: 0.16)
        ..strokeWidth = 1.5;
      for (double b = rect.left - rect.height; b < rect.right + rect.height; b += step) {
        canvas.drawLine(Offset(b, rect.bottom), Offset(b + rect.height, rect.top), line);
      }
      for (double b = rect.left; b < rect.right + rect.height; b += step) {
        canvas.drawLine(Offset(b, rect.top), Offset(b + rect.height, rect.bottom), line);
      }
      break;
  }
  canvas.restore();
}

void _paintTopWainscot(
  Canvas canvas,
  Rect rect,
  InteriorTheme theme,
  Color base, {
  required bool horizontal,
  bool horizontalBands = true,
}) {
  if (rect.width <= 0 || rect.height <= 0) return;
  canvas.save();
  canvas.clipRect(rect);
  canvas.drawRect(rect, Paint()..color = base);
  final dark = _mixColor(base, Colors.black, 0.22);
  final light = _mixColor(base, Colors.white, 0.22);
  switch (theme.wainscot) {
    case WainscotKind.none:
      break;
    case WainscotKind.tile:
      const tile = 22.0;
      final alt = Paint()..color = _mixColor(base, light, 0.5);
      var row = 0;
      for (double y = rect.top; y < rect.bottom; y += tile, row++) {
        var col = 0;
        for (double x = rect.left; x < rect.right; x += tile, col++) {
          if ((row + col).isOdd) {
            canvas.drawRect(Rect.fromLTWH(x + 0.8, y + 0.8, tile - 1.6, tile - 1.6), alt);
          }
        }
      }
      final grout = Paint()
        ..color = _mixColor(base, dark, 0.65)
        ..strokeWidth = 1.4;
      for (double x = rect.left; x <= rect.right; x += tile) {
        canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), grout);
      }
      for (double y = rect.top; y <= rect.bottom; y += tile) {
        canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), grout);
      }
      break;
    case WainscotKind.wood:
      const panel = 76.0;
      final seam = Paint()
        ..color = dark
        ..strokeWidth = 1.6;
      if (horizontal) {
        for (double x = rect.left + 4; x + 34 < rect.right; x += panel) {
          final ww = math.min(panel - 12, rect.right - x - 4);
          if (ww < 18) break;
          final inner = Rect.fromLTWH(x + 4, rect.top + 7, ww - 8, rect.height - 14);
          if (inner.width > 4 && inner.height > 4) {
            canvas.drawRect(inner, Paint()..color = _topTone(base, -0.08));
            canvas.drawRect(
              inner.deflate(3),
              Paint()..color = _mixColor(base, light, 0.48),
            );
            canvas.drawRect(
              inner,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.2
                ..color = seam.color,
            );
          }
        }
      } else {
        for (double y = rect.top + 4; y + 34 < rect.bottom; y += panel) {
          final hh = math.min(panel - 12, rect.bottom - y - 4);
          if (hh < 18) break;
          final inner = Rect.fromLTWH(rect.left + 7, y + 4, rect.width - 14, hh - 8);
          if (inner.width > 4 && inner.height > 4) {
            canvas.drawRect(inner, Paint()..color = _topTone(base, -0.08));
            canvas.drawRect(
              inner.deflate(3),
              Paint()..color = _mixColor(base, light, 0.48),
            );
            canvas.drawRect(
              inner,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.2
                ..color = seam.color,
            );
          }
        }
      }
      break;
    case WainscotKind.brick:
      const bw = 32.0;
      const bh = 12.0;
      var row = 0;
      for (double y = rect.top; y < rect.bottom; y += bh, row++) {
        final off = row.isEven ? 0.0 : bw / 2;
        for (double x = rect.left - off; x < rect.right; x += bw) {
          final x0 = math.max(rect.left, x + 1.2);
          final x1 = math.min(rect.right, x + bw - 1.2);
          if (x1 - x0 < 3) continue;
          final tint = ((x.round() ~/ 32) + row * 7).abs() % 3;
          final c = tint == 0
              ? _mixColor(base, light, 0.28)
              : tint == 1
              ? _mixColor(base, dark, 0.18)
              : base;
          canvas.drawRect(
            Rect.fromLTRB(x0, y + 1.2, x1, math.min(rect.bottom, y + bh - 1.2)),
            Paint()..color = c,
          );
        }
      }
      final mortar = Paint()
        ..color = _topAlpha(dark, 0.55)
        ..strokeWidth = 1.2;
      for (double y = rect.top; y <= rect.bottom; y += bh) {
        canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), mortar);
      }
      break;
    case WainscotKind.beadboard:
      final groove = Paint()
        ..color = _topAlpha(dark, 0.75)
        ..strokeWidth = 1.4;
      final hi = Paint()
        ..color = _topAlpha(light, 0.6)
        ..strokeWidth = 1.0;
      if (horizontal) {
        for (double x = rect.left + 12; x < rect.right; x += 13) {
          canvas.drawLine(Offset(x, rect.top + 2), Offset(x, rect.bottom - 2), groove);
          canvas.drawLine(Offset(x + 1.6, rect.top + 2), Offset(x + 1.6, rect.bottom - 2), hi);
        }
      } else {
        for (double y = rect.top + 12; y < rect.bottom; y += 13) {
          canvas.drawLine(Offset(rect.left + 2, y), Offset(rect.right - 2, y), groove);
          canvas.drawLine(Offset(rect.left + 2, y + 1.6), Offset(rect.right - 2, y + 1.6), hi);
        }
      }
      break;
  }
  canvas.restore();
}

void _paintTopBookshelfWalls(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const thick = InteriorWorld.wallThickness;
  const depth = 22.0;
  final w = layout.width.toDouble();
  final h = layout.height.toDouble();
  const wood = Color(0xFF5C3C22);
  final woodLight = _topTone(wood, 0.16);
  final woodDark = _topTone(wood, -0.25);
  const dark = Color(0xFF2E1E12);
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
  var seg = 0;
  for (double y = 150.0; y + 96 < h - 120; y += 98) {
    for (final left in [true, false]) {
      final rect = left
          ? Rect.fromLTRB(thick, y, thick + depth, y + 96)
          : Rect.fromLTRB(w - thick - depth, y, w - thick, y + 96);
      canvas.drawRect(
        rect.shift(const Offset(3, 4)),
        Paint()..color = const Color(0x2B000000),
      );
      canvas.drawRect(rect, Paint()..color = wood);
      canvas.drawRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = woodDark,
      );
      final inner = rect.deflate(2.6);
      canvas.drawRect(inner, Paint()..color = dark);
      final rnd = math.Random(
        layout.id.length * 31 + seg * 7 + (left ? 1 : 17),
      );
      double by = inner.top + 1;
      while (by < inner.bottom - 2) {
        final thickness = 4.0 + rnd.nextDouble() * 4.2;
        final bt = math.min(thickness, inner.bottom - 1 - by);
        if (bt < 2.2) break;
        final c = palette[rnd.nextInt(palette.length)];
        canvas.drawRect(
          Rect.fromLTRB(inner.left + 1.4, by, inner.right - 1.4, by + bt - 0.6),
          Paint()..color = c,
        );
        canvas.drawRect(
          Rect.fromLTRB(inner.left + 1.4, by, inner.left + 4.2, by + bt - 0.6),
          Paint()..color = _topTone(c, 0.25),
        );
        by += bt + 0.5;
      }
      canvas.drawRect(
        Rect.fromLTWH(rect.left, rect.top, rect.width, 3.2),
        Paint()..color = woodLight,
      );
      canvas.drawRect(
        Rect.fromLTWH(rect.left, rect.bottom - 3.2, rect.width, 3.2),
        Paint()..color = woodDark,
      );
      canvas.drawRect(
        Rect.fromLTWH(
          left ? rect.right - 3.4 : rect.left,
          rect.top,
          3.4,
          rect.height,
        ),
        Paint()..color = woodLight,
      );
    }
    seg++;
  }
}

void _paintTopLadder(Canvas canvas, InteriorLayout layout) {
  final h = layout.height.toDouble();
  const wood = Color(0xFF8A5A32);
  final y0 = h * 0.42;
  final rail = Paint()
    ..color = wood
    ..strokeWidth = 4.2
    ..strokeCap = StrokeCap.round;
  final shadow = Paint()
    ..color = const Color(0x33000000)
    ..strokeWidth = 4.2
    ..strokeCap = StrokeCap.round;
  final topRail = [Offset(27, y0), Offset(84, y0 + 7)];
  final bottomRail = [Offset(27, y0 + 34), Offset(84, y0 + 41)];
  for (final railPts in [topRail, bottomRail]) {
    canvas.drawLine(
      railPts[0] + const Offset(2, 3),
      railPts[1] + const Offset(2, 3),
      shadow,
    );
    canvas.drawLine(railPts[0], railPts[1], rail);
  }
  for (var i = 1; i <= 4; i++) {
    final t = i / 5;
    final p0 = Offset.lerp(topRail[0], topRail[1], t)!;
    final p1 = Offset.lerp(bottomRail[0], bottomRail[1], t)!;
    canvas.drawLine(p0 + const Offset(1.5, 2), p1 + const Offset(1.5, 2), shadow);
    canvas.drawLine(
      p0,
      p1,
      Paint()
        ..color = _topTone(wood, 0.12)
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round,
    );
  }
}

void _paintTopColumns(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final w = layout.width.toDouble();
  final h = layout.height.toDouble();
  final color = theme.columnColor ?? const Color(0xFFEDE6D8);
  final light = _topTone(color, 0.18);
  final base = _topTone(color, -0.16);
  final dark = _topTone(color, -0.34);
  for (double y = 168.0; y < h - 150; y += 176) {
    for (final left in [true, false]) {
      final cx = left ? 54.0 : w - 54.0;
      final c = Offset(cx, y);
      canvas.drawCircle(
        c + const Offset(3, 4),
        19,
        Paint()..color = const Color(0x2B000000),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: 34, height: 34),
          const Radius.circular(6),
        ),
        Paint()..color = base,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: 34, height: 34),
          const Radius.circular(6),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = dark,
      );
      canvas.drawCircle(c, 15, Paint()..color = _topTone(base, 0.1));
      canvas.drawCircle(
        c,
        13,
        Paint()
          ..shader = ui.Gradient.radial(
            c - const Offset(3.5, 3.5),
            16,
            [light, color, _topTone(color, -0.12)],
            const [0.0, 0.55, 1.0],
          ),
      );
      canvas.drawCircle(
        c,
        13,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = dark,
      );
      canvas.drawCircle(
        c,
        7,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = _topAlpha(dark, 0.45),
      );
      canvas.drawCircle(
        c,
        2.2,
        Paint()..color = _topAlpha(light, 0.85),
      );
    }
  }
}

// --- Wall decor drawing ----------------------------------------------------

void _paintTopSign(
  Canvas canvas,
  Offset spot,
  double width,
  InteriorTheme theme,
) {
  final accent = theme.signColor ?? theme.accent;
  final board = _mixColor(accent, const Color(0xFF1B161C), 0.70);
  final frame = _topTone(accent, -0.22);
  final rect = Rect.fromCenter(
    center: Offset(spot.dx, 66),
    width: width,
    height: 30,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(rect.inflate(12), const Radius.circular(18)),
    Paint()
      ..shader = ui.Gradient.radial(rect.center, width * 0.72, [
        _topAlpha(accent, 0.26),
        _topAlpha(accent, 0.0),
      ]),
  );
  final outer = RRect.fromRectAndRadius(rect, const Radius.circular(6));
  canvas.drawRRect(
    outer.shift(const Offset(2, 3)),
    Paint()..color = const Color(0x33000000),
  );
  canvas.drawRRect(outer, Paint()..color = _mixColor(frame, Colors.black, 0.25));
  final inner = rect.deflate(3);
  final innerRR = RRect.fromRectAndRadius(inner, const Radius.circular(4));
  canvas.drawRRect(innerRR, Paint()..color = board);
  canvas.drawRRect(
    innerRR,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = _topAlpha(accent, 0.75),
  );
  final txt = theme.signText ?? '';
  if (txt.isNotEmpty) {
    final fs = math.min(18.0, (inner.width - 14) / (txt.length * 0.68));
    _paintTopText(
      canvas,
      inner,
      txt,
      _mixColor(accent, Colors.white, 0.55),
      fs,
      shadow: true,
    );
  }
  for (final x in [rect.left + 5, rect.right - 5]) {
    canvas.drawCircle(
      Offset(x, rect.top + 5),
      1.6,
      Paint()..color = _topAlpha(Colors.white, 0.55),
    );
  }
}

Path _topStarPath(Offset center, double outer, double inner, {int points = 5}) {
  final path = Path();
  for (var i = 0; i < points * 2; i++) {
    final a = -math.pi / 2 + i * math.pi / points;
    final r = i.isEven ? outer : inner;
    final p = Offset(center.dx + math.cos(a) * r, center.dy + math.sin(a) * r);
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  path.close();
  return path;
}

void _paintTopEmblem(
  Canvas canvas,
  Offset spot,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final cx = spot.dx;
  final cy = spot.dy;
  final baseColor = _mixColor(
    Color(layout.trimColor),
    const Color(0xFF3A2B20),
    0.35,
  );
  final gold = _mixColor(theme.accent2, const Color(0xFFD9B45B), 0.6);
  Path shield(Rect r) {
    final p = Path()
      ..moveTo(r.left, r.top)
      ..lineTo(r.right, r.top)
      ..lineTo(r.right, r.top + r.height * 0.48)
      ..quadraticBezierTo(
        r.right - r.width * 0.04,
        r.top + r.height * 0.8,
        r.center.dx,
        r.bottom,
      )
      ..quadraticBezierTo(
        r.left + r.width * 0.04,
        r.top + r.height * 0.8,
        r.left,
        r.top + r.height * 0.48,
      )
      ..close();
    return p;
  }

  final outer = shield(Rect.fromCenter(center: Offset(cx, cy), width: 44, height: 46));
  final inner = shield(Rect.fromCenter(center: Offset(cx, cy), width: 36, height: 38));
  canvas.drawPath(
    outer.shift(const Offset(2, 3)),
    Paint()..color = const Color(0x33000000),
  );
  canvas.drawPath(outer, Paint()..color = gold);
  canvas.drawPath(
    outer,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = _topTone(gold, -0.35),
  );
  canvas.drawPath(inner, Paint()..color = baseColor);
  switch (theme.emblem) {
    case InteriorEmblem.none:
      break;
    case InteriorEmblem.cross:
      canvas.drawRect(
        Rect.fromCenter(center: Offset(cx, cy - 1), width: 6, height: 22),
        Paint()..color = gold,
      );
      canvas.drawRect(
        Rect.fromCenter(center: Offset(cx, cy - 4), width: 16, height: 6),
        Paint()..color = gold,
      );
      break;
    case InteriorEmblem.star:
      canvas.drawPath(
        _topStarPath(Offset(cx, cy), 12, 5),
        Paint()..color = gold,
      );
      break;
    case InteriorEmblem.books:
      final cols = [gold, _mixColor(theme.accent, Colors.white, 0.35), _topTone(gold, -0.2)];
      for (var i = 0; i < 3; i++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(cx - 9 + i * 9, cy + 2),
              width: 8,
              height: 16 - i * 2,
            ),
            const Radius.circular(1.5),
          ),
          Paint()..color = cols[i],
        );
      }
      canvas.drawRect(
        Rect.fromCenter(center: Offset(cx, cy + 11), width: 24, height: 3),
        Paint()..color = _topTone(gold, -0.15),
      );
      break;
    case InteriorEmblem.tools:
      final steel = const Color(0xFFC8CED6);
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(-0.6);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-2.4, -12, 4.8, 24),
          const Radius.circular(2),
        ),
        Paint()..color = steel,
      );
      canvas.drawCircle(const Offset(0, -10), 4.2, Paint()..color = steel);
      canvas.restore();
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(0.75);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-1.8, -11, 3.6, 18),
          const Radius.circular(1.6),
        ),
        Paint()..color = const Color(0xFF9A6B3C),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-6, -13, 12, 5.5),
          const Radius.circular(1.6),
        ),
        Paint()..color = steel,
      );
      canvas.restore();
      break;
    case InteriorEmblem.coffee:
      final cup = _mixColor(gold, Colors.white, 0.35);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx - 2, cy + 2), width: 17, height: 13),
          const Radius.circular(3),
        ),
        Paint()..color = cup,
      );
      canvas.drawCircle(
        Offset(cx + 8, cy + 2),
        4,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = cup,
      );
      final steam = Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(cx - 6, cy - 7), Offset(cx - 4, cy - 11), steam);
      canvas.drawLine(Offset(cx + 1, cy - 7), Offset(cx + 3, cy - 11), steam);
      break;
  }
}

void _paintTopClockFace(
  Canvas canvas,
  Offset spot,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final rim = _mixColor(Color(layout.trimColor), Colors.black, 0.15);
  canvas.drawCircle(
    spot + const Offset(2, 3),
    23,
    Paint()..color = const Color(0x33000000),
  );
  canvas.drawCircle(spot, 22, Paint()..color = rim);
  canvas.drawCircle(spot, 19.5, Paint()..color = const Color(0xFFF7F0DF));
  canvas.drawCircle(
    spot,
    22,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = _topTone(rim, -0.25),
  );
  final tick = Paint()
    ..color = _mixColor(Color(layout.trimColor), Colors.black, 0.35)
    ..strokeWidth = 1.5
    ..strokeCap = StrokeCap.round;
  for (var i = 0; i < 12; i++) {
    final a = i * math.pi / 6;
    final inner = i % 3 == 0 ? 14.5 : 16.0;
    canvas.drawLine(
      Offset(spot.dx + math.cos(a) * inner, spot.dy + math.sin(a) * inner),
      Offset(spot.dx + math.cos(a) * 18, spot.dy + math.sin(a) * 18),
      tick,
    );
  }
  canvas.drawCircle(spot, 2.0, Paint()..color = const Color(0xFF2A2622));
}

void _paintTopClockHands(Canvas canvas, Offset spot, double time) {
  final minuteA = time * (2 * math.pi / 48) - math.pi / 2;
  final hourA = minuteA / 12 - math.pi / 2;
  final hand = Paint()
    ..color = const Color(0xFF2A2622)
    ..strokeWidth = 2.6
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(
    spot,
    Offset(
      spot.dx + math.cos(hourA) * 9,
      spot.dy + math.sin(hourA) * 9,
    ),
    hand,
  );
  canvas.drawLine(
    spot,
    Offset(
      spot.dx + math.cos(minuteA) * 14,
      spot.dy + math.sin(minuteA) * 14,
    ),
    hand..strokeWidth = 2.0,
  );
  canvas.drawCircle(spot, 2.2, Paint()..color = const Color(0xFFB03A2E));
}

void _paintTopPegboard(
  Canvas canvas,
  Offset spot,
  InteriorTheme theme,
) {
  final board = const Color(0xFFB58652);
  final rect = Rect.fromCenter(center: spot, width: 118, height: 62);
  final frame = const Color(0xFF5B4027);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      rect.shift(const Offset(2, 3)),
      const Radius.circular(5),
    ),
    Paint()..color = const Color(0x33000000),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(rect.inflate(4), const Radius.circular(6)),
    Paint()..color = frame,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(rect, const Radius.circular(4)),
    Paint()..color = board,
  );
  final hole = Paint()..color = const Color(0xFF8A6038);
  for (var gx = 0; gx < 7; gx++) {
    for (var gy = 0; gy < 3; gy++) {
      canvas.drawCircle(
        Offset(rect.left + 12 + gx * 16, rect.top + 12 + gy * 19),
        1.7,
        hole,
      );
    }
  }
  final steel = const Color(0xFF3D434B);
  final steelLight = const Color(0xFF6C7682);
  // Wrench.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(rect.left + 28, rect.center.dy),
        width: 5,
        height: 32,
      ),
      const Radius.circular(2),
    ),
    Paint()..color = steel,
  );
  canvas.drawCircle(Offset(rect.left + 28, rect.center.dy + 15), 6.5, Paint()..color = steel);
  canvas.drawCircle(Offset(rect.left + 28, rect.center.dy + 15), 2.6, Paint()..color = board);
  // Hammer.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(rect.center.dx - 4, rect.center.dy + 2),
        width: 4.5,
        height: 31,
      ),
      const Radius.circular(2),
    ),
    Paint()..color = const Color(0xFF9A6B3C),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(rect.center.dx - 4, rect.center.dy - 13),
        width: 22,
        height: 8,
      ),
      const Radius.circular(2),
    ),
    Paint()..color = steelLight,
  );
  // Saw.
  final saw = Path()
    ..moveTo(rect.right - 46, rect.center.dy - 12)
    ..lineTo(rect.right - 14, rect.center.dy - 12)
    ..lineTo(rect.right - 14, rect.center.dy + 4)
    ..lineTo(rect.right - 46, rect.center.dy + 12)
    ..close();
  canvas.drawPath(saw, Paint()..color = steelLight);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(rect.right - 51, rect.center.dy),
        width: 11,
        height: 16,
      ),
      const Radius.circular(3),
    ),
    Paint()..color = const Color(0xFF8A5A32),
  );
  if (theme.emblem == InteriorEmblem.none) {
    canvas.drawCircle(
      Offset(rect.right - 26, rect.top + 10),
      1.6,
      Paint()..color = _topAlpha(theme.accent, 0.65),
    );
  }
}

void _paintTopShelf(
  Canvas canvas,
  double centerX,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final wood = _mixColor(Color(layout.trimColor), const Color(0xFF6B4A2C), 0.5);
  final board = Rect.fromCenter(
    center: Offset(centerX, 102),
    width: 126,
    height: 7,
  );
  canvas.drawRect(
    board.shift(const Offset(2, 3)),
    Paint()..color = const Color(0x33000000),
  );
  canvas.drawRect(board, Paint()..color = wood);
  canvas.drawRect(
    Rect.fromLTWH(board.left, board.top, board.width, 2),
    Paint()..color = _topTone(wood, 0.22),
  );
  // Angle brackets under each end.
  for (final x in [board.left + 10, board.right - 10]) {
    final bracket = Path()
      ..moveTo(x - 4, board.bottom)
      ..lineTo(x + 4, board.bottom)
      ..lineTo(x, board.bottom + 9)
      ..close();
    canvas.drawPath(bracket, Paint()..color = _topTone(wood, -0.22));
  }
  final rnd = math.Random(centerX.round() * 13 + layout.id.length * 7);
  final top = board.top;
  switch (theme.shelves) {
    case ShelfStyle.none:
      break;
    case ShelfStyle.books:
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
      var x = board.left + 8;
      while (x < board.right - 10) {
        final bw = 5.5 + rnd.nextDouble() * 5;
        final bh = 18 + rnd.nextDouble() * 11;
        final c = palette[rnd.nextInt(palette.length)];
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, top - bh, bw, bh),
            const Radius.circular(1.2),
          ),
          Paint()..color = c,
        );
        canvas.drawRect(
          Rect.fromLTWH(x, top - bh + 3, bw, 1.5),
          Paint()..color = _topAlpha(_topTone(c, 0.4), 0.8),
        );
        x += bw + 1.2;
        if (rnd.nextDouble() < 0.15) x += 5;
      }
      break;
    case ShelfStyle.bottles:
      final cols = [
        const Color(0xFF2F5D3A),
        const Color(0xFF6B2C3A),
        const Color(0xFFC99A3C),
      ];
      for (var i = 0; i < 6; i++) {
        final bx = board.left + 16 + i * 18.5;
        final c = cols[i % cols.length];
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(bx - 4.2, top - 15, 8.4, 15),
            const Radius.circular(2.2),
          ),
          Paint()..color = c,
        );
        canvas.drawRect(
          Rect.fromLTWH(bx - 1.7, top - 24, 3.4, 10),
          Paint()..color = c,
        );
        canvas.drawRect(
          Rect.fromLTWH(bx - 2.3, top - 26, 4.6, 2.6),
          Paint()..color = _topTone(c, 0.3),
        );
        canvas.drawRect(
          Rect.fromLTWH(bx - 2.6, top - 13, 1.4, 10),
          Paint()..color = _topAlpha(Colors.white, 0.25),
        );
      }
      break;
    case ShelfStyle.cups:
      final cols = [
        const Color(0xFFF3E7D2),
        const Color(0xFFD9A45B),
        const Color(0xFF7FA6C9),
        const Color(0xFFE7D8C8),
      ];
      for (var i = 0; i < 5; i++) {
        final cx = board.left + 17 + i * 22.5;
        final c = cols[i % cols.length];
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, top - 7), width: 12, height: 13),
            const Radius.circular(2.5),
          ),
          Paint()..color = c,
        );
        canvas.drawCircle(
          Offset(cx + 7.2, top - 7),
          3.4,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = _topTone(c, -0.15),
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, top - 13), width: 11, height: 3),
          Paint()..color = _topTone(c, 0.2),
        );
      }
      break;
    case ShelfStyle.plants:
      for (var i = 0; i < 3; i++) {
        final cx = board.left + 28 + i * 35.0;
        final pot = Path()
          ..moveTo(cx - 8, top - 11)
          ..lineTo(cx + 8, top - 11)
          ..lineTo(cx + 5.5, top)
          ..lineTo(cx - 5.5, top)
          ..close();
        canvas.drawPath(pot, Paint()..color = const Color(0xFFB5673F));
        canvas.drawRect(
          Rect.fromLTWH(cx - 9, top - 13, 18, 3.4),
          Paint()..color = const Color(0xFFC97B52),
        );
        final leaf = Paint()
          ..color = i.isEven
              ? const Color(0xFF4E8C5A)
              : const Color(0xFF6FA36B);
        for (var l = 0; l < 5; l++) {
          final a = -math.pi / 2 + (l - 2) * 0.55;
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(
                cx + math.cos(a) * 9,
                top - 16 + math.sin(a) * 8,
              ),
              width: 8,
              height: 12,
            ),
            Paint()..color = _topTone(leaf.color, (l % 2) * 0.14),
          );
        }
      }
      break;
  }
}

void _paintTopFrame(Canvas canvas, Offset center, int seed) {
  const frameColors = [
    Color(0xFFC9A24B),
    Color(0xFF5B3D28),
    Color(0xFF2E2A26),
    Color(0xFFD8D4CA),
  ];
  final frameColor = frameColors[seed % frameColors.length];
  final outer = Rect.fromCenter(center: center, width: 40, height: 34);
  canvas.drawRect(
    outer.shift(const Offset(2, 3)),
    Paint()..color = const Color(0x33000000),
  );
  canvas.drawRect(outer, Paint()..color = frameColor);
  canvas.drawRect(
    outer,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = _topTone(frameColor, -0.3),
  );
  final mat = outer.deflate(4);
  canvas.drawRect(mat, Paint()..color = const Color(0xFFF4EAD8));
  final art = mat.deflate(4);
  canvas.save();
  canvas.clipRect(art);
  switch (seed % 5) {
    case 0: // Landscape.
      canvas.drawRect(art, Paint()..color = const Color(0xFFAED7F0));
      canvas.drawRect(
        Rect.fromLTRB(art.left, art.top + art.height * 0.58, art.right, art.bottom),
        Paint()..color = const Color(0xFF6FA36B),
      );
      canvas.drawOval(
        Rect.fromLTWH(
          art.left + art.width * 0.62,
          art.top + art.height * 0.16,
          7,
          7,
        ),
        Paint()..color = const Color(0xFFFFD86B),
      );
      canvas.drawRect(
        Rect.fromLTRB(
          art.left + art.width * 0.28,
          art.top + art.height * 0.52,
          art.right,
          art.top + art.height * 0.72,
        ),
        Paint()..color = const Color(0xFF4F8458),
      );
      break;
    case 1: // Abstract colour blocks.
      const palette = [
        Color(0xFFE07A5F),
        Color(0xFF3D405B),
        Color(0xFFF2CC8F),
        Color(0xFF81B29A),
      ];
      canvas.drawRect(art, Paint()..color = const Color(0xFFF7F0E3));
      canvas.drawRect(
        Rect.fromLTWH(art.left + 2, art.top + 3, art.width * 0.42, art.height * 0.6),
        Paint()..color = palette[seed % 4],
      );
      canvas.drawRect(
        Rect.fromLTWH(art.left + art.width * 0.52, art.top, art.width * 0.44, art.height * 0.45),
        Paint()..color = palette[(seed + 1) % 4],
      );
      canvas.drawRect(
        Rect.fromLTWH(art.left + art.width * 0.34, art.top + art.height * 0.55, art.width * 0.4, art.height * 0.35),
        Paint()..color = palette[(seed + 2) % 4],
      );
      break;
    case 2: // Striped poster.
      canvas.drawRect(art, Paint()..color = const Color(0xFFF5EBDD));
      final c1 = seed.isEven
          ? const Color(0xFFD9534F)
          : const Color(0xFF4A6FA5);
      for (var i = 0; i < 4; i++) {
        canvas.drawRect(
          Rect.fromLTWH(
            art.left + art.width * (0.12 + i * 0.22),
            art.top + art.height * (i.isEven ? 0.14 : 0.34),
            art.width * 0.12,
            art.height * (i.isEven ? 0.68 : 0.44),
          ),
          Paint()..color = i.isEven ? c1 : const Color(0xFFE8B44C),
        );
      }
      break;
    case 3: // Botanical print.
      canvas.drawRect(art, Paint()..color = const Color(0xFFEDF3E4));
      final stem = Paint()
        ..color = const Color(0xFF486B3F)
        ..strokeWidth = 2;
      canvas.drawLine(
        Offset(art.center.dx, art.bottom - 2),
        Offset(art.center.dx, art.top + 3),
        stem,
      );
      for (var i = 0; i < 3; i++) {
        final y = art.top + art.height * (0.34 + i * 0.2);
        canvas.drawOval(
          Rect.fromLTWH(
            art.center.dx + (i.isEven ? 0 : -art.width * 0.34),
            y,
            art.width * 0.34,
            art.height * 0.15,
          ),
          Paint()..color = const Color(0xFF6E9A5C),
        );
      }
      break;
    default: // Night sky.
      canvas.drawRect(art, Paint()..color = const Color(0xFF27345C));
      canvas.drawCircle(
        Offset(art.left + art.width * 0.7, art.top + art.height * 0.34),
        3.2,
        Paint()..color = const Color(0xFFF4E6AE),
      );
      canvas.drawRect(
        Rect.fromLTRB(art.left, art.top + art.height * 0.68, art.right, art.bottom),
        Paint()..color = const Color(0xFF18203B),
      );
      break;
  }
  // Glass highlight.
  canvas.drawLine(
    Offset(art.left + 2, art.bottom - 4),
    Offset(art.right - 5, art.top + 3),
    Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..strokeWidth = 2.4,
  );
  canvas.restore();
}

void _paintTopBunting(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final w = layout.width.toDouble();
  const x0 = 56.0;
  final x1 = w - 56.0;
  double curveY(double t) => 5.5 + 4.5 * (4 * t * (1 - t));
  final line = Path()..moveTo(x0, curveY(0));
  for (var i = 1; i <= 20; i++) {
    final t = i / 20;
    line.lineTo(x0 + (x1 - x0) * t, curveY(t));
  }
  canvas.drawPath(
    line,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xFF4A4038),
  );
  final palette = [
    theme.accent,
    theme.accent2,
    const Color(0xFFF7F2E6),
    _mixColor(theme.accent, theme.accent2, 0.5),
  ];
  final count = ((x1 - x0) / 34).floor();
  for (var i = 0; i < count; i++) {
    final t = (i + 0.5) / count;
    final fx = x0 + (x1 - x0) * t;
    final top = curveY(t) - 0.6;
    final path = Path()
      ..moveTo(fx - 9, top)
      ..lineTo(fx + 9, top)
      ..lineTo(fx, top + 12)
      ..close();
    canvas.drawPath(path, Paint()..color = palette[i % palette.length]);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = Colors.black.withValues(alpha: 0.16),
    );
  }
}

void _paintTopStringLights(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final w = layout.width.toDouble();
  final x0 = 58.0;
  final x1 = w - 58.0;
  double curveY(double t) => 7.0 + 6.0 * (4 * t * (1 - t));
  final line = Path()..moveTo(x0, curveY(0));
  for (var i = 1; i <= 24; i++) {
    final t = i / 24;
    line.lineTo(x0 + (x1 - x0) * t, curveY(t));
  }
  canvas.drawPath(
    line,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0xFF332A22),
  );
  const count = 17;
  final glowColor = theme.lampColor;
  for (var i = 0; i < count; i++) {
    final t = (i + 0.5) / count;
    final bx = x0 + (x1 - x0) * t;
    final by = curveY(t) + 3.2;
    final c = i % 5 == 0 ? theme.accent : glowColor;
    canvas.drawCircle(
      Offset(bx, by),
      10,
      Paint()
        ..shader = ui.Gradient.radial(Offset(bx, by), 10, [
          _topAlpha(c, 0.38),
          _topAlpha(c, 0.0),
        ]),
    );
    canvas.drawLine(
      Offset(bx, by - 4.5),
      Offset(bx, by - 1.8),
      Paint()
        ..color = const Color(0xFF332A22)
        ..strokeWidth = 1.4,
    );
    canvas.drawCircle(
      Offset(bx, by),
      2.9,
      Paint()..color = _mixColor(c, Colors.white, 0.55),
    );
    canvas.drawCircle(
      Offset(bx - 0.8, by - 0.9),
      1.0,
      Paint()..color = Colors.white.withValues(alpha: 0.8),
    );
  }
}

void _paintTopRgbTubes(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final w = layout.width.toDouble();
  final h = layout.height.toDouble();
  const colors = [
    Color(0xFFFF4FD8),
    Color(0xFF33E6FF),
    Color(0xFF9B5CFF),
    Color(0xFF4F8CFF),
    Color(0xFFFF5C8A),
  ];
  var idx = 0;
  for (double y = 170.0; y + 50 < h - 40; y += 76) {
    for (final x in [12.0, w - 12.0]) {
      final c = colors[idx % colors.length];
      canvas.drawLine(
        Offset(x, y),
        Offset(x, y + 50),
        Paint()
          ..color = _topAlpha(c, 0.30)
          ..strokeWidth = 13
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        Offset(x, y),
        Offset(x, y + 50),
        Paint()
          ..color = c
          ..strokeWidth = 4.5
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        Offset(x, y + 3),
        Offset(x, y + 47),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.6)
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round,
      );
      idx++;
    }
    idx++;
  }
}

// --- Themed floor lighting and lamps ---------------------------------------

void _paintTopFloorLighting(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final w = layout.width.toDouble();
  final h = layout.height.toDouble();
  const t = InteriorWorld.wallThickness;
  const bh = InteriorWorld.backWallHeight;
  final floorRect = Rect.fromLTRB(t, bh, w - t, h - t);
  if (floorRect.width <= 0 || floorRect.height <= 0) return;
  final openAir = _topOpenAir(layout.id);
  canvas.save();
  canvas.clipRect(floorRect);

  if (!openAir) {
    if (theme.stainedGlass) {
      const palette = [
        Color(0xFFDA6B8A),
        Color(0xFFF0C24B),
        Color(0xFF7C8FE0),
        Color(0xFF6EC6A8),
      ];
      for (final win in layout.windows) {
        final x0 = win.x.clamp(t.toDouble() + 8, w - 72).toDouble();
        final x1 = (win.x + win.width)
            .clamp(x0 + 56, w - t.toDouble() - 8)
            .toDouble();
        final ww = x1 - x0;
        for (var i = 0; i < 4; i++) {
          final fx0 = x0 + ww * (0.08 + i * 0.22);
          final fx1 = fx0 + ww * 0.17;
          final poly = Path()
            ..moveTo(fx0, bh.toDouble())
            ..lineTo(fx1, bh.toDouble())
            ..lineTo(fx1 + 30, bh + 190.0)
            ..lineTo(fx0 + 30, bh + 190.0)
            ..close();
          canvas.drawPath(
            poly,
            Paint()..color = _topAlpha(palette[i % palette.length], 0.15),
          );
        }
      }
    } else if (theme.windowShafts) {
      final sunColor = theme.lampColor;
      for (final win in layout.windows) {
        final x0 = win.x.clamp(t.toDouble() + 8, w - 72).toDouble();
        final x1 = (win.x + win.width)
            .clamp(x0 + 56, w - t.toDouble() - 8)
            .toDouble();
        final cx = (x0 + x1) / 2;
        final hw = (x1 - x0) / 2;
        for (var layer = 0; layer < 2; layer++) {
          final k = layer == 0 ? 1.0 : 0.62;
          final len = layer == 0 ? 176.0 : 162.0;
          final poly = Path()
            ..moveTo(cx - hw * k, bh.toDouble())
            ..lineTo(cx + hw * k, bh.toDouble())
            ..lineTo(cx + hw * k * 0.82 + 36, bh + len)
            ..lineTo(cx - hw * k * 0.82 + 36, bh + len)
            ..close();
          canvas.drawPath(
            poly,
            Paint()
              ..color = _topAlpha(
                _mixColor(sunColor, Colors.white, 0.35),
                layer == 0 ? 0.11 : 0.08,
              ),
          );
        }
      }
    }
    if (theme.skylight) {
      final trimColor = Color(layout.trimColor);
      final center = Offset(w * 0.5, h * 0.36);
      for (var layer = 0; layer < 2; layer++) {
        final rw = layer == 0 ? 250.0 : 150.0;
        final rh = layer == 0 ? 140.0 : 88.0;
        final r = RRect.fromRectAndRadius(
          Rect.fromCenter(center: center, width: rw, height: rh),
          const Radius.circular(10),
        );
        canvas.drawRRect(
          r,
          Paint()
            ..color = _topAlpha(
              const Color(0xFFFFF6E0),
              layer == 0 ? 0.16 : 0.13,
            ),
        );
      }
      final frame = RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: 246, height: 136),
        const Radius.circular(8),
      );
      canvas.drawRRect(
        frame,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..color = _topAlpha(trimColor, 0.35),
      );
      canvas.drawLine(
        Offset(center.dx - 118, center.dy),
        Offset(center.dx + 118, center.dy),
        Paint()
          ..color = _topAlpha(trimColor, 0.32)
          ..strokeWidth = 3,
      );
      canvas.drawLine(
        Offset(center.dx, center.dy - 64),
        Offset(center.dx, center.dy + 64),
        Paint()
          ..color = _topAlpha(trimColor, 0.32)
          ..strokeWidth = 3,
      );
    }
  }

  if (theme.rgbTubes) {
    for (final left in [true, false]) {
      final rect = left
          ? Rect.fromLTWH(floorRect.left, floorRect.top, 78, floorRect.height)
          : Rect.fromLTWH(floorRect.right - 78, floorRect.top, 78, floorRect.height);
      final colors = left
          ? [
              const Color(0xFFFF4FD8).withValues(alpha: 0.16),
              const Color(0xFF33E6FF).withValues(alpha: 0.0),
            ]
          : [
              const Color(0xFF33E6FF).withValues(alpha: 0.16),
              const Color(0xFF9B5CFF).withValues(alpha: 0.0),
            ];
      canvas.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(
            left ? rect.topLeft : rect.topRight,
            left ? rect.topRight : rect.bottomLeft,
            colors,
          ),
      );
    }
  }

  // Colour grade wash.
  final gradeAlpha = openAir ? theme.gradeAlpha * 0.7 : theme.gradeAlpha;
  if (gradeAlpha > 0.002) {
    canvas.drawRect(
      floorRect,
      Paint()..color = _topAlpha(theme.grade, gradeAlpha),
    );
  }
  // Darkened edges (subtle top-view vignette) for interior depth.
  final vig = (openAir ? theme.vignette * 0.55 : theme.vignette) * 0.24;
  if (vig > 0.004) {
    final shade = theme.haze;
    const edge = 74.0;
    void edgeGradient(Rect r, Offset from, Offset to) {
      canvas.drawRect(
        r,
        Paint()
          ..shader = ui.Gradient.linear(from, to, [
            Colors.black.withValues(alpha: vig),
            Colors.black.withValues(alpha: 0.0),
          ]),
      );
    }
    edgeGradient(
      Rect.fromLTWH(floorRect.left, floorRect.top, floorRect.width, edge),
      floorRect.topCenter,
      Offset(floorRect.center.dx, floorRect.top + edge),
    );
    edgeGradient(
      Rect.fromLTWH(floorRect.left, floorRect.bottom - edge, floorRect.width, edge),
      floorRect.bottomCenter,
      Offset(floorRect.center.dx, floorRect.bottom - edge),
    );
    edgeGradient(
      Rect.fromLTWH(floorRect.left, floorRect.top, edge, floorRect.height),
      floorRect.centerLeft,
      Offset(floorRect.left + edge, floorRect.center.dy),
    );
    edgeGradient(
      Rect.fromLTWH(floorRect.right - edge, floorRect.top, edge, floorRect.height),
      floorRect.centerRight,
      Offset(floorRect.right - edge, floorRect.center.dy),
    );
    // Warm/cool haze wash from the venue's interior palette.
    canvas.drawRect(
      floorRect,
      Paint()..color = _topAlpha(shade, vig * 0.55),
    );
  }
  canvas.restore();
}

void _paintTopLampFixture(
  Canvas canvas,
  Offset center,
  InteriorTheme theme,
) {
  final rim = const Color(0xFF2E3237);
  final shade = _mixColor(theme.accent, const Color(0xFF3A3F45), 0.55);
  final glass = _mixColor(theme.lampColor, Colors.white, 0.25);
  final hot = _mixColor(theme.lampColor, Colors.white, 0.72);
  canvas.drawCircle(
    center + const Offset(2.5, 3.5),
    19,
    Paint()..color = const Color(0x2E000000),
  );
  switch (theme.lamp) {
    case InteriorLampKind.pendant:
      canvas.drawCircle(center, 18, Paint()..color = shade);
      canvas.drawCircle(center, 14.5, Paint()..color = glass);
      canvas.drawCircle(center, 7, Paint()..color = hot);
      canvas.drawCircle(
        center,
        18,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..color = rim,
      );
      canvas.drawCircle(center, 2.6, Paint()..color = Colors.white);
      break;
    case InteriorLampKind.dome:
      canvas.drawCircle(center, 19, Paint()..color = shade);
      canvas.drawCircle(
        center,
        16,
        Paint()
          ..shader = ui.Gradient.radial(
            center - const Offset(4, 4),
            18,
            [hot, glass, theme.lampColor],
            const [0.0, 0.55, 1.0],
          ),
      );
      canvas.drawCircle(
        center,
        19,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..color = rim,
      );
      canvas.drawCircle(
        center,
        4.5,
        Paint()..color = Colors.white.withValues(alpha: 0.9),
      );
      break;
    case InteriorLampKind.chandelier:
      final arm = Paint()
        ..color = _mixColor(theme.accent2, const Color(0xFFC9A24B), 0.65)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 6; i++) {
        final a = i * math.pi / 3 + 0.2;
        final p = center + Offset(math.cos(a) * 15, math.sin(a) * 15);
        canvas.drawLine(center, p, arm);
        canvas.drawCircle(p, 5.1, Paint()..color = rim);
        canvas.drawCircle(p, 3.6, Paint()..color = hot);
        canvas.drawCircle(p, 1.6, Paint()..color = Colors.white);
        final crystal = center + Offset(math.cos(a + 0.5) * 10, math.sin(a + 0.5) * 10);
        canvas.drawCircle(
          crystal,
          1.5,
          Paint()..color = Colors.white.withValues(alpha: 0.7),
        );
      }
      canvas.drawCircle(
        center,
        6.5,
        Paint()..color = _mixColor(theme.accent2, const Color(0xFFC9A24B), 0.55),
      );
      canvas.drawCircle(center, 3.2, Paint()..color = hot);
      canvas.drawCircle(
        center,
        18.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = _topAlpha(theme.accent2, 0.5),
      );
      break;
    case InteriorLampKind.strip:
      final body = RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: 66, height: 16),
        const Radius.circular(5),
      );
      canvas.drawRRect(
        body.shift(const Offset(2, 3)),
        Paint()..color = const Color(0x2B000000),
      );
      canvas.drawRRect(body, Paint()..color = rim);
      final tube = RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: 58, height: 9),
        const Radius.circular(4),
      );
      canvas.drawRRect(
        tube,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(center.dx - 29, center.dy),
            Offset(center.dx + 29, center.dy),
            [glass, hot, glass],
            const [0.0, 0.5, 1.0],
          ),
      );
      break;
    case InteriorLampKind.lantern:
      final framePath = Path();
      for (var i = 0; i < 6; i++) {
        final a = i * math.pi / 3 + math.pi / 6;
        final p = center + Offset(math.cos(a) * 17, math.sin(a) * 17);
        if (i == 0) {
          framePath.moveTo(p.dx, p.dy);
        } else {
          framePath.lineTo(p.dx, p.dy);
        }
      }
      framePath.close();
      canvas.drawPath(framePath, Paint()..color = shade);
      final inner = Path();
      for (var i = 0; i < 6; i++) {
        final a = i * math.pi / 3 + math.pi / 6;
        final p = center + Offset(math.cos(a) * 12, math.sin(a) * 12);
        if (i == 0) {
          inner.moveTo(p.dx, p.dy);
        } else {
          inner.lineTo(p.dx, p.dy);
        }
      }
      inner.close();
      canvas.drawPath(inner, Paint()..color = glass);
      canvas.drawCircle(center, 5.4, Paint()..color = hot);
      canvas.drawPath(
        framePath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..color = rim,
      );
      canvas.drawCircle(
        center,
        19.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = _topAlpha(theme.accent, 0.6),
      );
      break;
    case InteriorLampKind.globe:
      canvas.drawCircle(center, 18.5, Paint()..color = rim);
      canvas.drawCircle(
        center,
        16.5,
        Paint()
          ..shader = ui.Gradient.radial(
            center - const Offset(4.5, 4.5),
            19,
            [Colors.white, glass, theme.lampColor],
            const [0.0, 0.55, 1.0],
          ),
      );
      canvas.drawCircle(
        center,
        5.5,
        Paint()..color = hot.withValues(alpha: 0.84),
      );
      canvas.drawCircle(
        center,
        18.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..color = _topAlpha(const Color(0xFF3A3F45), 0.85),
      );
      canvas.drawCircle(
        center - const Offset(5.5, 5.5),
        2.4,
        Paint()..color = Colors.white.withValues(alpha: 0.65),
      );
      break;
  }
}

void _paintTopLampGlow(
  Canvas canvas,
  Offset center,
  double radius,
  InteriorTheme theme,
) {
  final lamp = theme.lampColor;
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..shader = ui.Gradient.radial(
        center,
        radius,
        [
          _topAlpha(lamp, 0.34),
          _topAlpha(lamp, 0.14),
          _topAlpha(lamp, 0.0),
        ],
        const [0.0, 0.5, 1.0],
      ),
  );
}

void _paintTopLampMark(
  Canvas canvas,
  InteriorFloorMark m,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final rect = Rect.fromLTWH(m.x, m.y, m.w, m.h);
  final center = rect.center;
  final radius = math.max(rect.width, rect.height) / 2;
  _paintTopLampGlow(canvas, center, radius, theme);
  _paintTopLampFixture(canvas, center, theme);
}

void _paintTopFallbackLamps(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final w = layout.width.toDouble();
  final h = layout.height.toDouble();
  for (var i = 0; i < 3; i++) {
    final center = Offset(w * (i + 0.5) / 3, h * 0.44);
    _paintTopLampGlow(canvas, center, 135, theme);
    _paintTopLampFixture(canvas, center, theme);
  }
}

// --- Hero set-pieces (top view) --------------------------------------------

Path _topOctagon(Offset c, double r, {double rotation = 0}) {
  final p = Path();
  for (var i = 0; i < 8; i++) {
    final a = rotation + i * math.pi / 4;
    final x = c.dx + math.cos(a) * r;
    final y = c.dy + math.sin(a) * r;
    if (i == 0) {
      p.moveTo(x, y);
    } else {
      p.lineTo(x, y);
    }
  }
  return p..close();
}

void _topHeroShadow(
  Canvas canvas,
  RRect r, {
  Offset offset = const Offset(4, 6),
}) {
  canvas.drawRRect(
    r.shift(offset),
    Paint()..color = const Color(0x33000000),
  );
}

void _topHeroGlow(
  Canvas canvas,
  Offset c,
  double r,
  Color color, [
  double alpha = 0.26,
]) {
  canvas.drawCircle(
    c,
    r,
    Paint()
      ..shader = ui.Gradient.radial(c, r, [
        _topAlpha(color, alpha),
        _topAlpha(color, alpha * 0.4),
        _topAlpha(color, 0.0),
      ], const [0.0, 0.5, 1.0]),
  );
}

void _topFlame(
  Canvas canvas,
  Offset base,
  double w,
  double h,
  Color outer,
  Color inner, {
  double wobble = 0,
}) {
  final path = Path()
    ..moveTo(base.dx - w / 2, base.dy)
    ..quadraticBezierTo(
      base.dx - w * 0.62 + wobble,
      base.dy - h * 0.52,
      base.dx + wobble * 0.6,
      base.dy - h,
    )
    ..quadraticBezierTo(
      base.dx + w * 0.62 + wobble,
      base.dy - h * 0.52,
      base.dx + w / 2,
      base.dy,
    )
    ..close();
  canvas.drawPath(path, Paint()..color = outer);
  final innerPath = Path()
    ..moveTo(base.dx - w * 0.26, base.dy)
    ..quadraticBezierTo(
      base.dx - w * 0.32 + wobble * 0.4,
      base.dy - h * 0.34,
      base.dx + wobble * 0.3,
      base.dy - h * 0.62,
    )
    ..quadraticBezierTo(
      base.dx + w * 0.34 + wobble * 0.4,
      base.dy - h * 0.34,
      base.dx + w * 0.26,
      base.dy,
    )
    ..close();
  canvas.drawPath(innerPath, Paint()..color = inner);
}

class InteriorHeroBlock extends PositionComponent {
  final InteriorLayout layout;
  final InteriorTheme theme;
  double _clock = 0;
  ui.Picture? _picture;

  InteriorHeroBlock({required this.layout, required this.theme})
    : super(
        position: Vector2.zero(),
        size: Vector2(layout.width, layout.height),
        priority: 3,
      );

  @override
  void update(double dt) {
    _clock += dt;
    super.update(dt);
  }

  @override
  void render(Canvas canvas) {
    final pic = _picture ??= _record();
    canvas.drawPicture(pic);
    _paintTopHeroLive(canvas, layout, theme, _clock);
  }

  ui.Picture _record() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(
      recorder,
      Rect.fromLTWH(0, 0, layout.width.toDouble(), layout.height.toDouble()),
    );
    switch (layout.id) {
      case 'home':
        _topHeroHome(canvas, layout, theme);
        break;
      case 'school':
        _topHeroSchool(canvas, layout, theme);
        break;
      case 'plaza':
        _topHeroPlaza(canvas, layout, theme);
        break;
      case 'church':
        _topHeroChurch(canvas, layout, theme);
        break;
      case 'park':
        _topHeroPark(canvas, layout, theme);
        break;
      case 'workplace':
        _topHeroWorkplace(canvas, layout, theme);
        break;
      case 'bank':
        _topHeroBank(canvas, layout, theme);
        break;
      case 'mall':
        _topHeroMall(canvas, layout, theme);
        break;
      case 'repair':
        _topHeroRepair(canvas, layout, theme);
        break;
      case 'bookstore':
        _topHeroBookstore(canvas, layout, theme);
        break;
      case 'supermarket':
        _topHeroSupermarket(canvas, layout, theme);
        break;
      case 'pizzahut':
        _topHeroPizza(canvas, layout, theme);
        break;
      case 'hospital':
        _topHeroHospital(canvas, layout, theme);
        break;
      case 'restaurant':
        _topHeroRestaurant(canvas, layout, theme);
        break;
      case 'laundry':
        _topHeroLaundry(canvas, layout, theme);
        break;
      case 'police':
        _topHeroPolice(canvas, layout, theme);
        break;
      case 'computer':
        _topHeroComputer(canvas, layout, theme);
        break;
      case 'amusement':
        _topHeroAmusement(canvas, layout, theme);
        break;
      case 'beach':
        _topHeroBeach(canvas, layout, theme);
        break;
      case 'fishing':
        _topHeroFishing(canvas, layout, theme);
        break;
      case 'hotel':
        _topHeroHotel(canvas, layout, theme);
        break;
    }
    return recorder.endRecording();
  }
}

// --- Home: brick fireplace on the right wall --------------------------------

void _topHeroHome(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const w = 1576.0;
  const cy = 606.0;
  final stone = Rect.fromLTRB(w - 86, 514, w, 698);
  _topHeroShadow(
    canvas,
    RRect.fromRectAndRadius(stone, const Radius.circular(10)),
    offset: const Offset(-4, 6),
  );
  final rr = RRect.fromRectAndRadius(stone, const Radius.circular(10));
  canvas.drawRRect(rr, Paint()..color = const Color(0xFF6E655D));
  // Irregular stone blocks around the firebox.
  const blockCols = [
    Color(0xFF7E756C),
    Color(0xFF655C54),
    Color(0xFF8A8177),
    Color(0xFF5C544D),
  ];
  var idx = 0;
  for (var row = 0; row < 5; row++) {
    for (var col = 0; col < 3; col++) {
      final bx = stone.left + 4 + col * 27.0 + (row.isOdd ? 8 : 0);
      final by = stone.top + 4 + row * 36.0;
      final r = Rect.fromLTWH(bx, by, 23, 30);
      if (r.right > stone.right - 4) continue;
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(3.5)),
        Paint()..color = blockCols[idx++ % blockCols.length],
      );
    }
  }
  // Firebox cavity.
  final firebox = Rect.fromLTRB(w - 58, 548, w - 2, 664);
  canvas.drawRRect(
    RRect.fromRectAndRadius(firebox, const Radius.circular(9)),
    Paint()..color = const Color(0xFF1B1110),
  );
  _topHeroGlow(
    canvas,
    const Offset(w - 30, cy),
    62,
    const Color(0xFFFF8A3D),
    0.44,
  );
  // Logs with glowing ends.
  for (final ly in [cy - 16, cy + 10]) {
    final logRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w - 50, ly, 42, 11),
      const Radius.circular(5),
    );
    canvas.drawRRect(logRect, Paint()..color = const Color(0xFF4A2E1C));
    canvas.drawRRect(
      logRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFF2A1A10),
    );
    canvas.drawCircle(
      Offset(w - 48, ly + 5.5),
      2.4,
      Paint()..color = const Color(0xFFFFB04A),
    );
  }
  // Embers.
  for (final (ex, ey) in [(1536.0, 628.0), (1546.0, 633.0), (1558.0, 627.0)]) {
    canvas.drawCircle(
      Offset(ex, ey),
      2.2,
      Paint()..color = const Color(0xFFFF7A2A).withValues(alpha: 0.85),
    );
  }
  // Mantel shelf.
  final mantel = Rect.fromLTRB(w - 96, 520, w - 2, 542);
  _topHeroShadow(
    canvas,
    RRect.fromRectAndRadius(mantel, const Radius.circular(4)),
    offset: const Offset(-2, 3),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(mantel, const Radius.circular(4)),
    Paint()..color = const Color(0xFF6B4226),
  );
  canvas.drawRect(
    Rect.fromLTWH(mantel.left + 4, mantel.top + 2, mantel.width - 10, 3),
    Paint()..color = const Color(0xFF9A6A42),
  );
  // Mantel candles + framed photo.
  for (final cx in [1512.0, 1526.0]) {
    canvas.drawRect(
      Rect.fromCenter(center: Offset(cx, 531), width: 5, height: 12),
      Paint()..color = const Color(0xFFF0E3C6),
    );
    canvas.drawCircle(
      Offset(cx, 523),
      2.6,
      Paint()..color = const Color(0xFFFFD66A),
    );
  }
  canvas.drawRect(
    Rect.fromCenter(center: const Offset(1552, 531), width: 22, height: 15),
    Paint()..color = const Color(0xFFC9A24B),
  );
  canvas.drawRect(
    Rect.fromCenter(center: const Offset(1552, 531), width: 16, height: 10),
    Paint()..color = const Color(0xFF9CC3D9),
  );
}

// --- School: trophy display cabinet on the left wall ------------------------

void _topTrophy(
  Canvas canvas,
  Offset base,
  double h, {
  required Color gold,
  required Color dark,
  required Color light,
}) {
  final w = h * 0.55;
  final bowl = Path()
    ..moveTo(base.dx - w / 2, base.dy - h)
    ..lineTo(base.dx + w / 2, base.dy - h)
    ..quadraticBezierTo(
      base.dx + w / 2,
      base.dy - h * 0.5,
      base.dx + w * 0.12,
      base.dy - h * 0.42,
    )
    ..lineTo(base.dx - w * 0.12, base.dy - h * 0.42)
    ..quadraticBezierTo(
      base.dx - w / 2,
      base.dy - h * 0.5,
      base.dx - w / 2,
      base.dy - h,
    )
    ..close();
  canvas.drawPath(bowl, Paint()..color = gold);
  canvas.drawPath(
    bowl,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = dark,
  );
  final handle = Rect.fromCenter(
    center: Offset(base.dx - w * 0.62, base.dy - h * 0.76),
    width: w * 0.34,
    height: h * 0.3,
  );
  canvas.drawOval(
    handle,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = gold,
  );
  canvas.drawOval(
    handle,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = dark,
  );
  canvas.drawRect(
    Rect.fromCenter(
      center: Offset(base.dx, base.dy - h * 0.28),
      width: 2.6,
      height: h * 0.24,
    ),
    Paint()..color = dark,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(base.dx, base.dy - h * 0.15),
        width: w * 0.6,
        height: 3.4,
      ),
      const Radius.circular(1.4),
    ),
    Paint()..color = gold,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(base.dx, base.dy - h * 0.06),
        width: w * 0.86,
        height: h * 0.12,
      ),
      const Radius.circular(1.4),
    ),
    Paint()..color = dark,
  );
  canvas.drawLine(
    Offset(base.dx - w * 0.26, base.dy - h * 0.88),
    Offset(base.dx - w * 0.26, base.dy - h * 0.62),
    Paint()
      ..color = light
      ..strokeWidth = 1.2,
  );
}

void _topHeroSchool(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final cabinet = RRect.fromRectAndRadius(
    const Rect.fromLTRB(26, 468, 70, 608),
    const Radius.circular(5),
  );
  _topHeroShadow(canvas, cabinet);
  canvas.drawRRect(cabinet, Paint()..color = const Color(0xFF5A3A22));
  canvas.drawRRect(
    cabinet.deflate(3),
    Paint()
      ..shader = ui.Gradient.linear(
        const Offset(30, 472),
        const Offset(66, 604),
        [
          const Color(0xFF33495A).withValues(alpha: 0.92),
          const Color(0xFF7FB4CB).withValues(alpha: 0.55),
        ],
      ),
  );
  final shelf = Paint()
    ..color = const Color(0xFF8A623C)
    ..strokeWidth = 3;
  for (final y in [516.0, 562.0]) {
    canvas.drawLine(Offset(31, y), Offset(65, y), shelf);
  }
  const gold = Color(0xFFE3B94E);
  const dark = Color(0xFF7A5A1E);
  const light = Color(0xFFFFF2B8);
  _topTrophy(
    canvas,
    const Offset(42, 514),
    30,
    gold: gold,
    dark: dark,
    light: light,
  );
  _topTrophy(
    canvas,
    const Offset(56, 514),
    24,
    gold: gold,
    dark: dark,
    light: light,
  );
  _topTrophy(
    canvas,
    const Offset(48, 560),
    26,
    gold: gold,
    dark: dark,
    light: light,
  );
  _topTrophy(
    canvas,
    const Offset(42, 600),
    32,
    gold: gold,
    dark: dark,
    light: light,
  );
  _topTrophy(
    canvas,
    const Offset(56, 600),
    28,
    gold: gold,
    dark: dark,
    light: light,
  );
  canvas.drawLine(
    const Offset(36, 596),
    const Offset(62, 476),
    Paint()
      ..color = Colors.white.withValues(alpha: 0.24)
      ..strokeWidth = 3.2,
  );
  canvas.drawRRect(
    cabinet,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFF2E1E12),
  );
}

// --- Plaza: octagonal bandstand ---------------------------------------------

void _topHeroPlaza(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const c = Offset(1300, 185);
  _topHeroGlow(canvas, c, 96, theme.accent2, 0.16);
  canvas.drawCircle(
    c + const Offset(5, 7),
    64,
    Paint()..color = const Color(0x38000000),
  );
  final deck = _topOctagon(c, 66, rotation: math.pi / 8);
  canvas.drawPath(deck, Paint()..color = const Color(0xFFB98A52));
  canvas.save();
  canvas.clipPath(deck);
  for (double y = 130; y < 250; y += 12) {
    canvas.drawLine(
      Offset(1230, y),
      Offset(1370, y + 8),
      Paint()
        ..color = const Color(0xFF8A6438).withValues(alpha: 0.4)
        ..strokeWidth = 1.2,
    );
  }
  canvas.restore();
  canvas.drawPath(
    deck,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = const Color(0xFF6B4A2A),
  );
  const roofCols = [Color(0xFFB85C4A), Color(0xFFF2E2C4)];
  for (var i = 0; i < 8; i++) {
    final a0 = i * math.pi / 4 + math.pi / 8;
    final a1 = a0 + math.pi / 4;
    final p = Path()
      ..moveTo(c.dx, c.dy)
      ..lineTo(c.dx + math.cos(a0) * 54, c.dy + math.sin(a0) * 54)
      ..lineTo(c.dx + math.cos(a1) * 54, c.dy + math.sin(a1) * 54)
      ..close();
    canvas.drawPath(p, Paint()..color = roofCols[i % 2]);
    canvas.drawLine(
      c,
      Offset(c.dx + math.cos(a0) * 54, c.dy + math.sin(a0) * 54),
      Paint()
        ..color = const Color(0xFF5C3A2E).withValues(alpha: 0.45)
        ..strokeWidth = 1.4,
    );
  }
  final roofEdge = _topOctagon(c, 54, rotation: math.pi / 8);
  canvas.drawPath(
    roofEdge,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0xFF7A3E34),
  );
  canvas.drawCircle(c, 10, Paint()..color = const Color(0xFFC9A24B));
  canvas.drawCircle(c, 6, Paint()..color = const Color(0xFFF4DFA0));
  canvas.drawCircle(
    c,
    10,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xFF7A5A1E),
  );
  final steps = RRect.fromRectAndRadius(
    const Rect.fromLTWH(1272, 244, 56, 16),
    const Radius.circular(4),
  );
  canvas.drawRRect(steps, Paint()..color = const Color(0xFFA87A46));
  canvas.drawRRect(
    steps,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xFF6B4A2A),
  );
  canvas.drawLine(
    const Offset(1276, 252),
    const Offset(1324, 252),
    Paint()
      ..color = const Color(0xFF6B4A2A)
      ..strokeWidth = 1.2,
  );
}

// --- Church: stained-glass rose window over the back wall window ------------

void _topHeroChurch(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const c = Offset(800, 77);
  _topHeroGlow(canvas, c, 78, theme.accent2, 0.24);
  canvas.drawCircle(
    c + const Offset(2, 4),
    59,
    Paint()..color = const Color(0x40000000),
  );
  // Stone surround.
  canvas.drawCircle(c, 58, Paint()..color = const Color(0xFFB9B0CF));
  canvas.drawCircle(
    c,
    58,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0xFF6E6480),
  );
  canvas.drawCircle(c, 52, Paint()..color = const Color(0xFF2A2433));
  // Twelve jewel-toned petals.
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
    final c0 = jewels[i % jewels.length];
    final p = Path()
      ..moveTo(c.dx + math.cos(a0) * 15, c.dy + math.sin(a0) * 15)
      ..lineTo(c.dx + math.cos(a0) * 31, c.dy + math.sin(a0) * 31)
      ..lineTo(c.dx + math.cos(a1) * 31, c.dy + math.sin(a1) * 31)
      ..lineTo(c.dx + math.cos(a1) * 15, c.dy + math.sin(a1) * 15)
      ..close();
    canvas.drawPath(p, Paint()..color = _topTone(c0, -0.08));
    // Rounded outer tip.
    canvas.drawCircle(
      Offset(c.dx + math.cos((a0 + a1) / 2) * 40, c.dy + math.sin((a0 + a1) / 2) * 40),
      7.5,
      Paint()..color = c0,
    );
    canvas.drawCircle(
      Offset(c.dx + math.cos((a0 + a1) / 2) * 40, c.dy + math.sin((a0 + a1) / 2) * 40),
      4,
      Paint()..color = _topTone(c0, 0.35),
    );
    // Lead came outline.
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = const Color(0xFF1B1724),
    );
  }
  // Inner tracery ring + center boss.
  canvas.drawCircle(
    c,
    47.5,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..color = const Color(0xFF6E6480),
  );
  canvas.drawCircle(c, 14, Paint()..color = const Color(0xFFE0B23E));
  canvas.drawCircle(c, 9, Paint()..color = const Color(0xFFF6D97A));
  canvas.drawCircle(c, 4.5, Paint()..color = const Color(0xFFFFF4C8));
  canvas.drawCircle(
    c,
    14,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xFF5B4A1E),
  );
  // Tiny jewel dots between petals.
  for (var i = 0; i < petals; i++) {
    final a = (i + 0.5) * 2 * math.pi / petals;
    canvas.drawCircle(
      Offset(c.dx + math.cos(a) * 48, c.dy + math.sin(a) * 48),
      2.2,
      Paint()..color = const Color(0xFFFFE7A8).withValues(alpha: 0.85),
    );
  }
  canvas.drawLine(
    Offset(c.dx - 30, c.dy - 28),
    Offset(c.dx + 12, c.dy + 32),
    Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..strokeWidth = 6,
  );
}

// --- Park: hexagonal/octagonal gazebo ---------------------------------------

void _topHeroPark(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const c = Offset(1300, 555);
  _topHeroGlow(canvas, c, 90, theme.accent2, 0.14);
  canvas.drawCircle(
    c + const Offset(5, 7),
    62,
    Paint()..color = const Color(0x38000000),
  );
  final deck = _topOctagon(c, 62, rotation: math.pi / 8);
  canvas.drawPath(deck, Paint()..color = const Color(0xFF9A7A52));
  canvas.save();
  canvas.clipPath(deck);
  for (double y = 498; y < 620; y += 11) {
    canvas.drawLine(
      Offset(1230, y),
      Offset(1370, y),
      Paint()
        ..color = const Color(0xFF6B5436).withValues(alpha: 0.4)
        ..strokeWidth = 1.1,
    );
  }
  canvas.restore();
  // Railing posts around the deck.
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4 + math.pi / 8;
    final p = Offset(c.dx + math.cos(a) * 61, c.dy + math.sin(a) * 61);
    canvas.drawCircle(p, 3, Paint()..color = const Color(0xFFF0E6D2));
    canvas.drawCircle(
      p,
      3,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFF5A4A34),
    );
  }
  // Green shingle roof.
  const roofA = Color(0xFF6F9660);
  const roofB = Color(0xFF557A4C);
  for (var i = 0; i < 8; i++) {
    final a0 = i * math.pi / 4 + math.pi / 8;
    final a1 = a0 + math.pi / 4;
    final p = Path()
      ..moveTo(c.dx, c.dy)
      ..lineTo(c.dx + math.cos(a0) * 52, c.dy + math.sin(a0) * 52)
      ..lineTo(c.dx + math.cos(a1) * 52, c.dy + math.sin(a1) * 52)
      ..close();
    canvas.drawPath(p, Paint()..color = i.isEven ? roofA : roofB);
    canvas.drawLine(
      c,
      Offset(c.dx + math.cos(a0) * 52, c.dy + math.sin(a0) * 52),
      Paint()
        ..color = const Color(0xFF3C5834).withValues(alpha: 0.5)
        ..strokeWidth = 1.6,
    );
  }
  final roofEdge = _topOctagon(c, 52, rotation: math.pi / 8);
  canvas.drawPath(
    roofEdge,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..color = const Color(0xFF3C5834),
  );
  canvas.drawCircle(c, 9, Paint()..color = const Color(0xFFD9B45B));
  canvas.drawCircle(c, 5, Paint()..color = const Color(0xFFF6E3A0));
  canvas.drawCircle(
    c,
    9,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFF6B4A1E),
  );
  final steps = RRect.fromRectAndRadius(
    const Rect.fromLTWH(1273, 613, 54, 14),
    const Radius.circular(4),
  );
  canvas.drawRRect(steps, Paint()..color = const Color(0xFF8A6C48));
  canvas.drawRRect(
    steps,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFF5A452C),
  );
}

// --- Workplace: compact espresso cart in the centre aisle --------------------

void _topHeroWorkplace(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const c = Offset(800, 430);
  _topHeroGlow(canvas, c, 78, theme.lampColor, 0.18);
  final cart = RRect.fromRectAndRadius(
    Rect.fromCenter(center: c, width: 112, height: 58),
    const Radius.circular(9),
  );
  _topHeroShadow(canvas, cart, offset: const Offset(3, 5));
  canvas.drawRRect(cart, Paint()..color = const Color(0xFF5B3A24));
  canvas.drawRRect(
    cart.deflate(4),
    Paint()..color = const Color(0xFF8A5A34),
  );
  // Steel counter top strip.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTRB(752, 404, 848, 416),
      const Radius.circular(5),
    ),
    Paint()..color = const Color(0xFFB8C0C8),
  );
  canvas.drawLine(
    const Offset(756, 407),
    const Offset(844, 407),
    Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..strokeWidth = 1.6,
  );
  // Espresso machine body.
  final machine = RRect.fromRectAndRadius(
    const Rect.fromLTRB(770, 414, 834, 452),
    const Radius.circular(5),
  );
  canvas.drawRRect(
    machine.shift(const Offset(2, 2)),
    Paint()..color = const Color(0x33000000),
  );
  canvas.drawRRect(machine, Paint()..color = const Color(0xFFB34A3E));
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTRB(773, 416, 831, 427),
      const Radius.circular(4),
    ),
    Paint()..color = const Color(0xFFD9DEE4),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTRB(778, 430, 826, 438),
      const Radius.circular(3),
    ),
    Paint()..color = const Color(0xFF3A2E2A),
  );
  // Group heads + portafilter handles.
  for (final gx in [786.0, 802.0, 818.0]) {
    canvas.drawCircle(
      Offset(gx, 436),
      5.5,
      Paint()..color = const Color(0xFF2A2624),
    );
    canvas.drawCircle(
      Offset(gx, 436),
      2.6,
      Paint()..color = const Color(0xFF8D98A4),
    );
    canvas.drawLine(
      Offset(gx, 439),
      Offset(gx + 5, 452),
      Paint()
        ..color = const Color(0xFF2A2624)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
  }
  // Steam wand.
  final wand = Path()
    ..moveTo(832, 424)
    ..quadraticBezierTo(844, 432, 838, 448);
  canvas.drawPath(
    wand,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFD9DEE4),
  );
  // Bean hopper + cup stack.
  canvas.drawCircle(
    const Offset(774, 422),
    7,
    Paint()..color = const Color(0xFF4A3122),
  );
  canvas.drawCircle(
    const Offset(774, 420),
    2.4,
    Paint()..color = Colors.white.withValues(alpha: 0.35),
  );
  for (var i = 0; i < 3; i++) {
    canvas.drawCircle(
      Offset(846 - i * 0.5, 428.0 + i * 5),
      3.6,
      Paint()..color = const Color(0xFFF6EEDC),
    );
    canvas.drawCircle(
      Offset(846 - i * 0.5, 428.0 + i * 5),
      3.6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = const Color(0xFFB09A7A),
    );
  }
  // Brass push handle + wheels.
  for (final wx in [762.0, 838.0]) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(wx, 459), width: 12, height: 5),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF2A2624),
    );
  }
  canvas.drawLine(
    const Offset(746, 442),
    const Offset(746, 458),
    Paint()
      ..color = const Color(0xFFC9A24B)
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round,
  );
  // Fresh pastry tray on the left of the counter.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTRB(755, 423, 768, 448),
      const Radius.circular(3),
    ),
    Paint()..color = const Color(0xFF3E5A6A),
  );
  for (var i = 0; i < 3; i++) {
    canvas.drawCircle(
      Offset(761.5, 429.0 + i * 8),
      3.2,
      Paint()..color = const Color(0xFFE8B86A),
    );
  }
}

// --- Bank: vault door mounted on the back wall ------------------------------

void _topHeroBank(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const c = Offset(1000, 86);
  _topHeroGlow(canvas, c, 78, theme.accent, 0.18);
  canvas.drawCircle(
    c + const Offset(2, 4),
    58,
    Paint()..color = const Color(0x40000000),
  );
  canvas.drawCircle(c, 58, Paint()..color = const Color(0xFF3E4A5C));
  canvas.drawCircle(
    c,
    58,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0xFF232C38),
  );
  canvas.drawCircle(
    c,
    52,
    Paint()
      ..shader = ui.Gradient.radial(
        c - const Offset(14, 14),
        64,
        [
          const Color(0xFF93A3B8),
          const Color(0xFF6C7E96),
          const Color(0xFF495A70),
        ],
        const [0.0, 0.55, 1.0],
      ),
  );
  // Bolts around the rim.
  for (var i = 0; i < 12; i++) {
    final a = i * math.pi / 6;
    final p = Offset(c.dx + math.cos(a) * 48, c.dy + math.sin(a) * 48);
    canvas.drawCircle(p, 4.2, Paint()..color = const Color(0xFF2B3544));
    canvas.drawCircle(p, 2.1, Paint()..color = const Color(0xFF8A9BB2));
  }
  // Inner door plate.
  canvas.drawCircle(c, 40, Paint()..color = const Color(0xFF5E7189));
  canvas.drawCircle(
    c,
    40,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = const Color(0xFF2B3544),
  );
  canvas.drawCircle(
    c,
    34,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xFF90A2B8).withValues(alpha: 0.6),
  );
  // Combination dial offset at the top.
  const dial = Offset(1000, 59);
  canvas.drawCircle(dial, 9, Paint()..color = const Color(0xFF23303F));
  canvas.drawCircle(dial, 6.5, Paint()..color = const Color(0xFFC9A24B));
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4;
    canvas.drawLine(
      Offset(dial.dx + math.cos(a) * 4.4, dial.dy + math.sin(a) * 4.4),
      Offset(dial.dx + math.cos(a) * 6.4, dial.dy + math.sin(a) * 6.4),
      Paint()
        ..color = const Color(0xFF5B431E)
        ..strokeWidth = 1.1,
    );
  }
  canvas.drawCircle(dial, 2.2, Paint()..color = const Color(0xFF2A2622));
  // Spoked brass wheel.
  const wheelC = Offset(1000, 98);
  final spoke = Paint()
    ..color = const Color(0xFFC9A24B)
    ..strokeWidth = 5.5
    ..strokeCap = StrokeCap.round;
  for (var i = 0; i < 4; i++) {
    final a = i * math.pi / 4;
    canvas.drawLine(
      Offset(wheelC.dx + math.cos(a) * 6, wheelC.dy + math.sin(a) * 6),
      Offset(wheelC.dx + math.cos(a) * 21, wheelC.dy + math.sin(a) * 21),
      spoke,
    );
  }
  canvas.drawCircle(
    wheelC,
    21,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5
      ..color = const Color(0xFFC9A24B),
  );
  canvas.drawCircle(
    wheelC,
    21,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xFF7A5A1E),
  );
  canvas.drawCircle(wheelC, 7, Paint()..color = const Color(0xFFE3C26B));
  canvas.drawCircle(wheelC, 3, Paint()..color = const Color(0xFF7A5A1E));
  // Hinges on the right.
  for (final hy in [68.0, 104.0]) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(1050, hy), width: 10, height: 20),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF2B3544),
    );
  }
  // Small brass plaque below the dial.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(1000, 128), width: 34, height: 12),
      const Radius.circular(2),
    ),
    Paint()..color = const Color(0xFFC9A24B),
  );
  canvas.drawRect(
    Rect.fromCenter(center: const Offset(1000, 128), width: 26, height: 1.4),
    Paint()..color = const Color(0xFF7A5A1E),
  );
}

// --- Mall: overhead hanging pennant banners ---------------------------------

void _topHeroMall(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const xs = [660.0, 800.0, 940.0];
  const colors = [
    Color(0xFFE78FB3),
    Color(0xFF9B7EDE),
    Color(0xFFFFD166),
  ];
  for (var i = 0; i < xs.length; i++) {
    final x = xs[i];
    const y = 470.0;
    final c = colors[i];
    final banner = Path()
      ..moveTo(x - 25, y - 46)
      ..lineTo(x + 25, y - 46)
      ..lineTo(x + 25, y + 16)
      ..lineTo(x, y + 50)
      ..lineTo(x - 25, y + 16)
      ..close();
    // Soft overhead shadow cast on the floor below.
    canvas.save();
    canvas.translate(10, 16);
    canvas.drawPath(banner, Paint()..color = const Color(0x1E000000));
    canvas.drawPath(
      banner.shift(const Offset(4, 5)),
      Paint()..color = const Color(0x14000000),
    );
    canvas.restore();
    // Hanging cords + ceiling ring.
    final cord = Paint()
      ..color = const Color(0xFF4A4038).withValues(alpha: 0.45)
      ..strokeWidth = 1.4;
    canvas.drawLine(Offset(x, 398), Offset(x, y - 46), cord);
    canvas.drawLine(Offset(x - 14, 408), Offset(x - 14, y - 46), cord);
    canvas.drawCircle(
      Offset(x, 396),
      4,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = const Color(0xFFC9A24B),
    );
    // Banner body + trim.
    canvas.drawPath(banner, Paint()..color = c);
    canvas.drawPath(
      banner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = _mixColor(c, const Color(0xFF3A2B4A), 0.5),
    );
    canvas.drawPath(
      banner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFFFFE7B0).withValues(alpha: 0.75),
    );
    // Star emblem + banner stripe.
    final star = _topStarPath(Offset(x, y - 12), 14, 6);
    canvas.drawPath(star, Paint()..color = const Color(0xFFFFF3D0));
    canvas.drawPath(
      star,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = _mixColor(c, const Color(0xFF3A2B4A), 0.45),
    );
    canvas.drawRect(
      Rect.fromCenter(center: Offset(x, y + 14), width: 34, height: 5),
      Paint()..color = const Color(0xFFFFF3D0).withValues(alpha: 0.68),
    );
    // Cloth highlight.
    canvas.drawPath(
      Path()
        ..moveTo(x - 20, y - 40)
        ..lineTo(x - 8, y - 40)
        ..lineTo(x - 20, y - 2)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.18),
    );
  }
}

// --- Repair shop: engine on a hoist stand -----------------------------------

void _topHeroRepair(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const c = Offset(380, 858);
  _topHeroGlow(canvas, c, 78, theme.accent, 0.14);
  // Oil stain under the engine.
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(380, 902), width: 96, height: 26),
    Paint()..color = const Color(0x44241E18),
  );
  // Hoist A-frame legs.
  final leg = Paint()
    ..color = const Color(0xFF4B5560)
    ..strokeWidth = 8
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(const Offset(326, 932), const Offset(380, 828), leg);
  canvas.drawLine(const Offset(434, 932), const Offset(380, 828), leg);
  canvas.drawLine(
    const Offset(338, 900),
    const Offset(422, 900),
    Paint()
      ..color = const Color(0xFF3A434C)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawLine(
    const Offset(326, 932),
    const Offset(342, 934),
    Paint()
      ..color = const Color(0xFF2E343B)
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawLine(
    const Offset(434, 932),
    const Offset(418, 934),
    Paint()
      ..color = const Color(0xFF2E343B)
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round,
  );
  // Pulley + chain.
  canvas.drawCircle(
    const Offset(380, 832),
    10,
    Paint()..color = const Color(0xFF2E343B),
  );
  canvas.drawCircle(
    const Offset(380, 832),
    5,
    Paint()..color = const Color(0xFF98A4B0),
  );
  final chain = Paint()
    ..color = const Color(0xFF5C6670)
    ..strokeWidth = 3;
  for (var y = 838.0; y < 850.0; y += 6.0) {
    canvas.drawLine(Offset(380, y), Offset(380, y + 3), chain);
  }
  // Engine block.
  final block = RRect.fromRectAndRadius(
    const Rect.fromLTRB(344, 846, 420, 894),
    const Radius.circular(8),
  );
  _topHeroShadow(canvas, block, offset: const Offset(3, 5));
  canvas.drawRRect(block, Paint()..color = const Color(0xFF7F8B97));
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTRB(350, 850, 414, 862),
      const Radius.circular(4),
    ),
    Paint()..color = const Color(0xFFE08A2E),
  );
  for (final bx in [357.0, 373.0, 389.0, 405.0]) {
    canvas.drawCircle(
      Offset(bx, 856),
      2.2,
      Paint()..color = const Color(0xFF7A4614),
    );
  }
  // Cylinders + valve cover.
  for (var i = 0; i < 4; i++) {
    final cx = 356.0 + i * 16.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, 872), width: 12, height: 18),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF5E6974),
    );
    canvas.drawCircle(
      Offset(cx, 867),
      3.4,
      Paint()..color = const Color(0xFFC8D1DA),
    );
  }
  // Air cleaner + belt pulley.
  canvas.drawCircle(
    const Offset(353, 887),
    11,
    Paint()..color = const Color(0xFF262B30),
  );
  canvas.drawCircle(
    const Offset(353, 887),
    6.5,
    Paint()..color = const Color(0xFF3E444A),
  );
  canvas.drawCircle(
    const Offset(410, 878),
    9,
    Paint()..color = const Color(0xFF2A2624),
  );
  canvas.drawCircle(
    const Offset(410, 878),
    4,
    Paint()..color = const Color(0xFFB8C0C8),
  );
  // Exhaust pipes curling out on the left.
  final pipe = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 5
    ..strokeCap = StrokeCap.round
    ..color = const Color(0xFF6A4A34);
  canvas.drawLine(const Offset(344, 866), const Offset(326, 860), pipe);
  canvas.drawLine(const Offset(344, 880), const Offset(326, 886), pipe);
  canvas.drawCircle(
    const Offset(324, 859),
    3,
    Paint()..color = const Color(0xFF2A2624),
  );
  canvas.drawCircle(
    const Offset(324, 887),
    3,
    Paint()..color = const Color(0xFF2A2624),
  );
  // Tool tray with wrench beside the stand.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTRB(438, 878, 472, 908),
      const Radius.circular(4),
    ),
    Paint()..color = const Color(0xFF3A6A8A),
  );
  canvas.drawLine(
    const Offset(446, 890),
    const Offset(464, 896),
    Paint()
      ..color = const Color(0xFFD6DDE4)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawCircle(
    const Offset(447, 889),
    5,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0xFFD6DDE4),
  );
}

// --- Bookstore: reading nook with armchair and lamp -------------------------

void _topHeroBookstore(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const c = Offset(1458, 600);
  _topHeroGlow(canvas, c, 86, theme.lampColor, 0.16);
  // Oval rug.
  final rug = Rect.fromCenter(center: const Offset(1462, 606), width: 130, height: 106);
  canvas.drawOval(
    rug.shift(const Offset(3, 4)),
    Paint()..color = const Color(0x28000000),
  );
  canvas.drawOval(rug, Paint()..color = const Color(0xFF7A4B3A));
  canvas.drawOval(
    rug.deflate(7),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = const Color(0xFFC9A26B),
  );
  canvas.drawOval(
    rug.deflate(14),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFF9C6A52),
  );
  for (var i = 0; i < 28; i++) {
    final a = i * 2 * math.pi / 28;
    final p0 = Offset(
      rug.center.dx + math.cos(a) * (rug.width / 2),
      rug.center.dy + math.sin(a) * (rug.height / 2),
    );
    final p1 = Offset(
      rug.center.dx + math.cos(a) * (rug.width / 2 + 5),
      rug.center.dy + math.sin(a) * (rug.height / 2 + 5),
    );
    canvas.drawLine(
      p0,
      p1,
      Paint()
        ..color = const Color(0xFFD9C4A1)
        ..strokeWidth = 1.5,
    );
  }
  // Armchair with backrest against the right side.
  final chair = RRect.fromRectAndRadius(
    const Rect.fromLTRB(1428, 568, 1492, 632),
    const Radius.circular(16),
  );
  _topHeroShadow(canvas, chair, offset: const Offset(3, 5));
  canvas.drawRRect(chair, Paint()..color = const Color(0xFF5E2E24));
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTRB(1434, 574, 1478, 626),
      const Radius.circular(12),
    ),
    Paint()..color = const Color(0xFF8E4B36),
  );
  // Backrest + arms.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTRB(1478, 572, 1492, 628),
      const Radius.circular(6),
    ),
    Paint()..color = const Color(0xFF6E362A),
  );
  for (final ay in [568.0, 618.0]) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(1430, ay, 54, 14),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF743A2C),
    );
  }
  // Tufting buttons + throw pillow.
  for (final bx in [1452.0, 1464.0]) {
    for (final by in [590.0, 610.0]) {
      canvas.drawCircle(
        Offset(bx, by),
        1.6,
        Paint()..color = const Color(0xFF5A2A20),
      );
    }
  }
  canvas.save();
  canvas.translate(1452, 586);
  canvas.rotate(-0.3);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 18, height: 18),
      const Radius.circular(4),
    ),
    Paint()..color = const Color(0xFFD9B45B),
  );
  canvas.restore();
  // Side table with lamp + open book.
  const tableC = Offset(1408, 636);
  canvas.drawCircle(
    tableC + const Offset(2, 4),
    16,
    Paint()..color = const Color(0x33000000),
  );
  canvas.drawCircle(tableC, 15, Paint()..color = const Color(0xFF6B4226));
  canvas.drawCircle(tableC, 12.5, Paint()..color = const Color(0xFF8A5A34));
  canvas.drawCircle(tableC, 4, Paint()..color = const Color(0xFFE6D3AE));
  // Mini table lamp.
  canvas.drawCircle(tableC, 9, Paint()..color = const Color(0xFFF2D48A));
  canvas.drawCircle(
    tableC,
    9,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xFF8A6A2E),
  );
  canvas.drawCircle(
    tableC,
    2.6,
    Paint()..color = const Color(0xFFFFF4C8),
  );
  canvas.drawCircle(tableC, 16, Paint()..color = const Color(0xFFC9A24B).withValues(alpha: 0.0));
  // Open book on the table edge.
  canvas.drawRect(
    const Rect.fromLTWH(1400, 644, 9, 6),
    Paint()..color = const Color(0xFFF4EAD8),
  );
  canvas.drawLine(
    const Offset(1404.5, 644),
    const Offset(1404.5, 650),
    Paint()
      ..color = const Color(0xFF8A7A66)
      ..strokeWidth = 0.8,
  );
  // Stack of books beside the chair.
  const bookCols = [Color(0xFF3F6FA3), Color(0xFFB04A3F), Color(0xFF4E8C5A)];
  for (var i = 0; i < 3; i++) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(1508.0 + (i.isOdd ? 2 : 0), 638.0 - i * 6),
          width: 28 - i * 2,
          height: 6,
        ),
        const Radius.circular(1.5),
      ),
      Paint()..color = bookCols[i],
    );
  }
  // A little floor lamp arc glow from above the chair.
  _topHeroGlow(canvas, const Offset(1452, 612), 34, const Color(0xFFFFD58A), 0.16);
}

// --- Supermarket: tiered produce pyramid display ----------------------------

void _topHeroSupermarket(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  _topHeroGlow(canvas, const Offset(680, 500), 96, theme.lampColor, 0.14);
  final stand = RRect.fromRectAndRadius(
    const Rect.fromLTRB(600, 448, 760, 552),
    const Radius.circular(8),
  );
  _topHeroShadow(canvas, stand, offset: const Offset(4, 6));
  canvas.drawRRect(stand, Paint()..color = const Color(0xFF8A5A34));
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTRB(608, 456, 752, 544),
      const Radius.circular(5),
    ),
    Paint()..color = const Color(0xFF5B3A22),
  );
  const rows = [
    (470.0, Color(0xFFD9483B), Color(0xFFF27A66)),
    (492.0, Color(0xFFF0A23C), Color(0xFFFFC66B)),
    (514.0, Color(0xFF8DBF4B), Color(0xFFB5DD73)),
    (534.0, Color(0xFFB04A9C), Color(0xFFD27CC0)),
  ];
  for (var r = 0; r < rows.length; r++) {
    final (y, base, hi) = rows[r];
    final left = 620.0 + r * 5.0;
    final right = 740.0 - r * 5.0;
    canvas.drawLine(
      Offset(left - 6, y + 8),
      Offset(right + 6, y + 8),
      Paint()
        ..color = const Color(0xFF3E2A18).withValues(alpha: 0.55)
        ..strokeWidth = 2,
    );
    if (r == 3) {
      for (var gx = left + 10; gx < right - 4; gx += 24) {
        for (var k = 0; k < 5; k++) {
          final ox = gx + (k % 3) * 5.0 - 4;
          final oy = y - 2 + (k ~/ 3) * 5.0 + (k.isOdd ? 2 : 0);
          canvas.drawCircle(
            Offset(ox, oy),
            4.2,
            Paint()..color = k.isEven ? base : _topTone(base, 0.18),
          );
          canvas.drawCircle(
            Offset(ox - 1.2, oy - 1.2),
            1.3,
            Paint()..color = hi.withValues(alpha: 0.75),
          );
        }
      }
    } else {
      var i = 0;
      for (var x = left + 8; x < right - 4; x += 14) {
        final yOff = i.isOdd ? 1.5 : -1.5;
        final c = i.isEven ? base : _topTone(base, 0.08);
        canvas.drawCircle(Offset(x, y + yOff), 6.6, Paint()..color = c);
        canvas.drawCircle(
          Offset(x - 2, y + yOff - 2),
          2.1,
          Paint()..color = hi.withValues(alpha: 0.8),
        );
        if (r == 0) {
          canvas.drawLine(
            Offset(x, y + yOff - 6),
            Offset(x + 1.4, y + yOff - 9),
            Paint()
              ..color = const Color(0xFF4A2E1A)
              ..strokeWidth = 1.2,
          );
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(x + 4, y + yOff - 8),
              width: 5,
              height: 2.6,
            ),
            Paint()..color = const Color(0xFF5E9A44),
          );
        } else if (r == 1) {
          canvas.drawLine(
            Offset(x + 1, y + yOff - 5),
            Offset(x + 3, y + yOff - 8),
            Paint()
              ..color = const Color(0xFF6B7A2E)
              ..strokeWidth = 1.4,
          );
        }
        i++;
      }
    }
  }
  for (final tag in const [
    Rect.fromLTWH(614, 458, 26, 18),
    Rect.fromLTWH(722, 458, 26, 18),
    Rect.fromLTWH(668, 536, 26, 16),
  ]) {
    canvas.drawRect(
      tag.shift(const Offset(1.5, 2)),
      Paint()..color = const Color(0x33000000),
    );
    canvas.drawRect(tag, Paint()..color = const Color(0xFFFFE58A));
    canvas.drawRect(
      Rect.fromLTWH(tag.left + 3, tag.top + 4, tag.width - 6, 3),
      Paint()..color = const Color(0xFFC8403A),
    );
    canvas.drawRect(
      Rect.fromLTWH(tag.left + 4, tag.top + 10, tag.width - 12, 2.4),
      Paint()..color = const Color(0xFF5B4A32),
    );
  }
  for (final sx in [604.0, 756.0]) {
    for (double y = 462; y < 544; y += 14) {
      canvas.drawLine(
        Offset(sx, y),
        Offset(sx, y + 8),
        Paint()
          ..color = const Color(0xFFB98A52)
          ..strokeWidth = 2.4,
      );
    }
  }
}

// --- Pizza shop: brick oven against the right wall --------------------------

void _topHeroPizza(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const wall = 1576.0;
  const cy = 550.0;
  _topHeroGlow(canvas, const Offset(wall - 72, cy), 86, const Color(0xFFFF9A4A), 0.20);
  // Brick hearth base.
  final base = RRect.fromRectAndRadius(
    const Rect.fromLTRB(1476, 490, wall, 612),
    const Radius.circular(12),
  );
  _topHeroShadow(canvas, base, offset: const Offset(-4, 6));
  canvas.drawRRect(base, Paint()..color = const Color(0xFF7A4030));
  // Brick courses on the base.
  for (double y = 498; y < 612; y += 13) {
    final row = ((y - 498) / 13).round();
    canvas.drawLine(
      Offset(1478, y),
      Offset(wall - 2, y),
      Paint()
        ..color = const Color(0xFF4A251C).withValues(alpha: 0.5)
        ..strokeWidth = 1.2,
    );
    for (double x = 1486 + (row.isOdd ? 9 : 0); x < wall - 4; x += 20) {
      canvas.drawLine(
        Offset(x, y),
        Offset(x, y + 13),
        Paint()
          ..color = const Color(0xFF4A251C).withValues(alpha: 0.41)
          ..strokeWidth = 1.1,
      );
    }
  }
  // Circular brick dome.
  const domeC = Offset(1530, 550);
  canvas.drawCircle(
    domeC + const Offset(-2, 4),
    45,
    Paint()..color = const Color(0x33000000),
  );
  canvas.drawCircle(domeC, 45, Paint()..color = const Color(0xFFA85B46));
  for (var ring = 0; ring < 4; ring++) {
    final r = 14.0 + ring * 10.5;
    canvas.drawCircle(
      domeC,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFF6E382A).withValues(alpha: 0.55),
    );
    final n = 10 + ring * 4;
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n + ring * 0.28;
      final p0 = Offset(
        domeC.dx + math.cos(a) * (r - 10.5),
        domeC.dy + math.sin(a) * (r - 10.5),
      );
      final p1 = Offset(domeC.dx + math.cos(a) * r, domeC.dy + math.sin(a) * r);
      canvas.drawLine(
        p0,
        p1,
        Paint()
          ..color = const Color(0xFF6E382A).withValues(alpha: 0.45)
          ..strokeWidth = 1.1,
      );
    }
  }
  canvas.drawCircle(
    domeC,
    45,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..color = const Color(0xFF5A2A20),
  );
  // Glazed highlight on the dome.
  canvas.drawArc(
    Rect.fromCircle(center: domeC, radius: 37),
    math.pi * 1.05,
    math.pi * 0.42,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.13),
  );
  // Chimney flue.
  final flue = RRect.fromRectAndRadius(
    const Rect.fromLTRB(1532, 490, 1564, 520),
    const Radius.circular(4),
  );
  canvas.drawRRect(flue, Paint()..color = const Color(0xFF3A3330));
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTRB(1536, 494, 1560, 516),
      const Radius.circular(3),
    ),
    Paint()..color = const Color(0xFF1F1A18),
  );
  // Oven mouth facing into the room.
  final mouth = Path()
    ..moveTo(1478, 526)
    ..quadraticBezierTo(1470, 550, 1478, 574)
    ..lineTo(1490, 574)
    ..quadraticBezierTo(1484, 550, 1490, 526)
    ..close();
  canvas.save();
  canvas.clipPath(Path()..addRect(const Rect.fromLTRB(1466, 518, 1500, 582)));
  canvas.drawPath(
    mouth,
    Paint()..color = const Color(0xFF1E0D09),
  );
  _topHeroGlow(canvas, const Offset(1488, cy), 28, const Color(0xFFFF8A2E), 0.8);
  canvas.restore();
  canvas.drawPath(
    mouth,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..color = const Color(0xFF6E382A),
  );
  // Pizza peel leaning beside the oven.
  canvas.save();
  canvas.translate(1452, 596);
  canvas.rotate(0.42);
  canvas.drawLine(
    const Offset(0, 0),
    const Offset(38, 0),
    Paint()
      ..color = const Color(0xFF8A5A34)
      ..strokeWidth = 4.4
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(-4, 0), width: 22, height: 28),
    Paint()..color = const Color(0xFFB8C0C8),
  );
  canvas.drawCircle(
    const Offset(-4, 0),
    8.5,
    Paint()..color = const Color(0xFFE8B65A),
  );
  for (final p in const [Offset(-8, -3), Offset(-2, -4), Offset(-5, 3), Offset(1, 2)]) {
    canvas.drawCircle(
      p,
      1.6,
      Paint()..color = const Color(0xFFC8403A),
    );
  }
  canvas.restore();
}

// --- Hospital: vitals monitor on the back wall ------------------------------

void _topHeroHospital(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const cx = 1060.0;
  const monitor = Rect.fromLTRB(cx - 104, 38, cx + 104, 124);
  _topHeroGlow(canvas, monitor.center, 110, const Color(0xFF3FB8AF), 0.16);
  // Mounting bracket shadow.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      monitor.shift(const Offset(3, 5)),
      const Radius.circular(9),
    ),
    Paint()..color = const Color(0x40000000),
  );
  final bezel = RRect.fromRectAndRadius(monitor, const Radius.circular(9));
  canvas.drawRRect(bezel, Paint()..color = const Color(0xFF1E242A));
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      monitor.deflate(4),
      const Radius.circular(6),
    ),
    Paint()..color = const Color(0xFF47535D),
  );
  final screen = monitor.deflate(8);
  canvas.drawRRect(
    RRect.fromRectAndRadius(screen, const Radius.circular(4)),
    Paint()..color = const Color(0xFF08151B),
  );
  // Grid lines.
  final grid = Paint()
    ..color = const Color(0xFF3FB8AF).withValues(alpha: 0.15)
    ..strokeWidth = 1;
  for (double x = screen.left + 14; x < screen.right; x += 16) {
    canvas.drawLine(Offset(x, screen.top + 2), Offset(x, screen.bottom - 2), grid);
  }
  for (double y = screen.top + 14; y < screen.bottom; y += 14) {
    canvas.drawLine(Offset(screen.left + 2, y), Offset(screen.right - 2, y), grid);
  }
  // Heartbeat trace.
  final ecg = Path()
    ..moveTo(screen.left + 4, screen.top + 44)
    ..lineTo(screen.left + 42, screen.top + 44)
    ..lineTo(screen.left + 48, screen.top + 36)
    ..lineTo(screen.left + 54, screen.top + 54)
    ..lineTo(screen.left + 61, screen.top + 22)
    ..lineTo(screen.left + 68, screen.top + 62)
    ..lineTo(screen.left + 74, screen.top + 44)
    ..lineTo(screen.left + 98, screen.top + 44)
    ..lineTo(screen.left + 104, screen.top + 37)
    ..lineTo(screen.left + 110, screen.top + 48)
    ..lineTo(screen.left + 118, screen.top + 44)
    ..lineTo(screen.right - 4, screen.top + 44);
  canvas.drawPath(
    ecg,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF6BFF9E),
  );
  // Secondary pulse line.
  final o2 = Path()
    ..moveTo(screen.left + 4, screen.bottom - 14)
    ..cubicTo(
      screen.left + 40,
      screen.bottom - 26,
      screen.left + 70,
      screen.bottom - 4,
      screen.right - 4,
      screen.bottom - 16,
    );
  canvas.drawPath(
    o2,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = const Color(0xFFFF7AA2),
  );
  // Vitals readout + heart icon.
  _paintTopText(
    canvas,
    Rect.fromLTWH(screen.left + 6, screen.top + 4, 44, 18),
    '72',
    const Color(0xFF7CFFB0),
    15,
  );
  _paintTopText(
    canvas,
    Rect.fromLTWH(screen.right - 50, screen.top + 4, 42, 16),
    '98',
    const Color(0xFF7FE7FF),
    13,
  );
  // Small heart shape.
  const hc = Offset(1022, 96);
  final heartPath = Path()
    ..moveTo(hc.dx, hc.dy + 5)
    ..cubicTo(hc.dx - 8, hc.dy - 1, hc.dx - 4, hc.dy - 8, hc.dx, hc.dy - 3.5)
    ..cubicTo(hc.dx + 4, hc.dy - 8, hc.dx + 8, hc.dy - 1, hc.dx, hc.dy + 5)
    ..close();
  canvas.drawPath(heartPath, Paint()..color = const Color(0xFFFF5C7A));
  // Cables curling below the monitor.
  final cable = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.4
    ..strokeCap = StrokeCap.round;
  for (final (sx, col) in [
    (1010.0, const Color(0xFF3FB8AF)),
    (1042.0, const Color(0xFFD9DEE4)),
    (1076.0, const Color(0xFFE06666)),
  ]) {
    final p = Path()
      ..moveTo(sx, monitor.bottom)
      ..quadraticBezierTo(sx + 8, monitor.bottom + 12, sx - 4, monitor.bottom + 20);
    canvas.drawPath(p, cable..color = col);
  }
  // Mounting plate under the screen.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(1060, 132), width: 54, height: 12),
      const Radius.circular(3),
    ),
    Paint()..color = const Color(0xFF2B343B),
  );
  canvas.drawLine(
    const Offset(1040, 132),
    const Offset(1080, 132),
    Paint()
      ..color = const Color(0xFF64717C)
      ..strokeWidth = 2,
  );
}

// --- Restaurant: oak wine barrel on a timber cradle -------------------------

void _topHeroRestaurant(
  Canvas canvas,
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
  _topHeroGlow(canvas, const Offset(cx, cy), 86, theme.accent, 0.16);
  // Timber cradle beams under the barrel.
  for (final y in [434.0, 514.0]) {
    final beam = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, y), width: 104, height: 20),
      const Radius.circular(5),
    );
    _topHeroShadow(canvas, beam, offset: const Offset(3, 5));
    canvas.drawRRect(beam, Paint()..color = const Color(0xFF5A3A22));
    canvas.drawRRect(
      beam.deflate(3),
      Paint()..color = const Color(0xFF7A5232),
    );
  }
  // Barrel body seen from above.
  canvas.drawCircle(
    const Offset(cx + 4, cy + 6),
    38,
    Paint()..color = const Color(0x33000000),
  );
  canvas.drawCircle(const Offset(cx, cy), 38, Paint()..color = oakA);
  for (var i = 0; i < 12; i++) {
    final a = i * math.pi / 6;
    canvas.drawLine(
      Offset(cx + math.cos(a) * 13, cy + math.sin(a) * 13),
      Offset(cx + math.cos(a) * 37, cy + math.sin(a) * 37),
      Paint()
        ..color = Color.lerp(oakA, oakC, i.isEven ? 0.4 : 0.0)!
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
  }
  // Stave seams.
  final seam = Paint()
    ..color = const Color(0x553A2412)
    ..strokeWidth = 1.4;
  for (var i = 0; i < 12; i++) {
    final a = i * math.pi / 6 + 0.26;
    canvas.drawLine(
      Offset(cx + math.cos(a) * 14, cy + math.sin(a) * 14),
      Offset(cx + math.cos(a) * 37, cy + math.sin(a) * 37),
      seam,
    );
  }
  // Iron hoops.
  canvas.drawCircle(
    const Offset(cx, cy),
    36.5,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..color = iron,
  );
  canvas.drawCircle(
    const Offset(cx, cy),
    31,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..color = _topTone(iron, 0.25),
  );
  // Lid.
  canvas.drawCircle(const Offset(cx, cy), 25, Paint()..color = oakB);
  canvas.drawCircle(
    const Offset(cx, cy),
    25,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = const Color(0xFF6B4526),
  );
  // Brass tap on the front (south) side.
  final tap = RRect.fromRectAndRadius(
    Rect.fromCenter(center: const Offset(cx, cy + 42), width: 9, height: 16),
    const Radius.circular(3),
  );
  canvas.drawRRect(tap, Paint()..color = brass);
  canvas.drawRect(
    Rect.fromCenter(center: const Offset(cx, cy + 51), width: 16, height: 4),
    Paint()..color = const Color(0xFF7A5A1E),
  );
  // Bottle, wine glass and candle on the lid.
  canvas.drawCircle(
    const Offset(cx - 8, cy - 4),
    6.5,
    Paint()..color = const Color(0xFF2E4A2E),
  );
  canvas.drawCircle(
    const Offset(cx - 8, cy - 4),
    3.0,
    Paint()..color = const Color(0xFF3D5F3D),
  );
  canvas.drawCircle(
    const Offset(cx + 9, cy - 6),
    6.0,
    Paint()..color = const Color(0xFFDCE6EA).withValues(alpha: 0.65),
  );
  canvas.drawCircle(
    const Offset(cx + 9, cy - 6),
    4.0,
    Paint()..color = const Color(0xFF7A2E3A),
  );
  canvas.drawRect(
    Rect.fromCenter(center: const Offset(cx + 15, cy + 12), width: 5, height: 5),
    Paint()..color = const Color(0xFFF2E2C0),
  );
}

// --- Laundry: clothesline strung between two posts --------------------------

void _topHeroLaundry(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const cy = 600.0;
  const postL = 176.0;
  const postR = 1424.0;
  const wood = Color(0xFF7C6650);
  _topHeroGlow(canvas, const Offset(800, cy), 190, theme.accent, 0.07);
  // Posts with stone feet and cross-arms.
  for (final px in [postL, postR]) {
    final foot = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(px, cy), width: 24, height: 24),
      const Radius.circular(4),
    );
    _topHeroShadow(canvas, foot, offset: const Offset(3, 4));
    canvas.drawRRect(foot, Paint()..color = const Color(0xFF4A4A4C));
    canvas.drawRRect(
      foot.deflate(5),
      Paint()..color = const Color(0xFF6B6B6E),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(px, cy), width: 32, height: 6),
        const Radius.circular(3),
      ),
      Paint()..color = wood,
    );
    canvas.drawCircle(Offset(px, cy), 5, Paint()..color = _topTone(wood, 0.2));
  }
  // Rope with a gentle sag.
  final rope = Path()
    ..moveTo(postL, cy)
    ..quadraticBezierTo((postL + postR) / 2, cy + 6, postR, cy);
  canvas.drawPath(
    rope,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = const Color(0xFF4B4238),
  );
  // Hanging garments spaced along the line.
  const palette = [
    Color(0xFFC95B8A),
    Color(0xFF3E8E8A),
    Color(0xFFE0B44A),
    Color(0xFFF0E7D6),
    Color(0xFF46618C),
    Color(0xFFC0603A),
  ];
  const ts = [0.09, 0.19, 0.30, 0.41, 0.52, 0.63, 0.74, 0.85, 0.93];
  for (var i = 0; i < ts.length; i++) {
    final ax = postL + (postR - postL) * ts[i];
    final col = palette[i % palette.length];
    final w = 18.0 + (i % 3) * 4.0;
    final cloth = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(ax, cy + 22), width: w, height: 38),
      const Radius.circular(4),
    );
    canvas.drawRRect(
      cloth.shift(const Offset(2, 3)),
      Paint()..color = const Color(0x22000000),
    );
    canvas.drawRRect(cloth, Paint()..color = col);
    canvas.drawRRect(
      cloth,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = _topTone(col, -0.28),
    );
    // Fold highlight.
    canvas.drawLine(
      Offset(ax, cy + 6),
      Offset(ax, cy + 38),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..strokeWidth = 2,
    );
    // Wooden clothespins.
    for (final dx in [-w / 2 + 3, w / 2 - 3]) {
      canvas.drawRect(
        Rect.fromCenter(center: Offset(ax + dx, cy), width: 4, height: 7),
        Paint()..color = const Color(0xFFC89B62),
      );
    }
  }
  // Stray sock on the floor.
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(984, 634), width: 18, height: 10),
    Paint()..color = const Color(0xFF3E8E8A),
  );
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(989, 631), width: 9, height: 6),
    Paint()..color = const Color(0xFFF0E7D6),
  );
}

// --- Police: gold shield badge + red/blue beacons on the back wall -----------

void _topHeroPolice(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const cx = 1010.0;
  const gold = Color(0xFFE0B94F);
  const goldDark = Color(0xFFA97F24);
  const navy = Color(0xFF1F3557);
  _topHeroGlow(canvas, const Offset(cx, 82), 92, gold, 0.16);
  // Gold "POLICE" ribbon.
  final ribbon = RRect.fromRectAndRadius(
    Rect.fromCenter(center: const Offset(cx, 42), width: 104, height: 20),
    const Radius.circular(4),
  );
  _topHeroShadow(canvas, ribbon, offset: const Offset(2, 3));
  canvas.drawRRect(ribbon, Paint()..color = goldDark);
  canvas.drawRRect(ribbon.deflate(2), Paint()..color = gold);
  _paintTopText(
    canvas,
    Rect.fromLTWH(cx - 48, 34, 96, 16),
    'POLICE',
    const Color(0xFF1B2A44),
    12,
  );
  // Shield silhouette.
  Path shield(double s) => Path()
    ..moveTo(cx - 33 * s, 92 - 32 * s)
    ..lineTo(cx + 33 * s, 92 - 32 * s)
    ..lineTo(cx + 33 * s, 92 - 6 * s)
    ..lineTo(cx + 25 * s, 92 + 12 * s)
    ..lineTo(cx, 92 + 32 * s)
    ..lineTo(cx - 25 * s, 92 + 12 * s)
    ..lineTo(cx - 33 * s, 92 - 6 * s)
    ..close();
  canvas.drawPath(
    shield(1.0).shift(const Offset(2.5, 3)),
    Paint()..color = const Color(0x55000000),
  );
  canvas.drawPath(shield(1.0), Paint()..color = goldDark);
  canvas.drawPath(shield(0.94), Paint()..color = gold);
  canvas.drawPath(shield(0.8), Paint()..color = navy);
  canvas.drawPath(shield(0.72), Paint()..color = const Color(0xFF27426E));
  canvas.drawPath(
    shield(1.0),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xFF7A5A1E),
  );
  // Gold star in the centre.
  canvas.drawPath(
    _topStarPath(const Offset(cx, 88), 21, 8.8),
    Paint()..color = gold,
  );
  canvas.drawPath(
    _topStarPath(const Offset(cx, 88), 10, 4.2),
    Paint()..color = const Color(0xFFFFE59A),
  );
  _paintTopText(
    canvas,
    Rect.fromLTWH(cx - 18, 106, 36, 10),
    'CITY',
    const Color(0xFFE8C96A),
    8,
  );
  // Wall-mounted red / blue beacons either side (glow animated live).
  for (final side in [-1.0, 1.0]) {
    final bx = cx + side * 86;
    final base = side < 0
        ? const Color(0xFFE04747)
        : const Color(0xFF3F7FE8);
    canvas.drawCircle(Offset(bx, 80), 13, Paint()..color = const Color(0xFF2E343B));
    canvas.drawCircle(Offset(bx, 80), 10, Paint()..color = base);
    canvas.drawCircle(
      Offset(bx - 2.5, 77.5),
      3.2,
      Paint()..color = Colors.white.withValues(alpha: 0.6),
    );
  }
}

// --- Computer shop: RGB server rack on the east wall ------------------------

void _topHeroComputer(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const faceX = 1510.0;
  const w = 1576.0;
  const y0 = 430.0;
  const y1 = 554.0;
  _topHeroGlow(
    canvas,
    const Offset(faceX - 28, (y0 + y1) / 2),
    72,
    const Color(0xFFB388FF),
    0.18,
  );
  // Rack cabinet.
  final body = RRect.fromRectAndRadius(
    const Rect.fromLTRB(faceX, y0, w, y1),
    const Radius.circular(6),
  );
  _topHeroShadow(canvas, body, offset: const Offset(-4, 5));
  canvas.drawRRect(body, Paint()..color = const Color(0xFF232830));
  canvas.drawRRect(
    body,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xFF12161C),
  );
  // Top vents.
  for (var i = 0; i < 5; i++) {
    final x = faceX + 16 + i * 11.0;
    canvas.drawLine(
      Offset(x, y0 + 14),
      Offset(x, y1 - 14),
      Paint()
        ..color = const Color(0xFF161B21)
        ..strokeWidth = 3,
    );
  }
  // Front recess facing the room.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTRB(faceX - 4, y0 + 6, faceX + 10, y1 - 6),
      const Radius.circular(3),
    ),
    Paint()..color = const Color(0xFF12161C),
  );
  // Server blade handles along the front face.
  for (var r = 0; r < 8; r++) {
    final y = y0 + 12 + r * 14.0;
    canvas.drawRect(
      Rect.fromLTWH(faceX - 2, y, 8, 8),
      Paint()
        ..color = r.isEven
            ? const Color(0xFF39414B)
            : const Color(0xFF2B3440),
    );
  }
  // Floor cable leading away.
  final cable = Path()
    ..moveTo(faceX - 6, (y0 + y1) / 2 - 6)
    ..lineTo(faceX - 26, (y0 + y1) / 2 - 14)
    ..lineTo(faceX - 42, (y0 + y1) / 2 - 6)
    ..lineTo(faceX - 56, (y0 + y1) / 2 - 18);
  canvas.drawPath(
    cable,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF1E2228),
  );
}

// --- Amusement park: illuminated FUN ZONE marquee arch -----------------------

void _topHeroAmusement(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const cx = 800.0;
  const postY = 205.0;
  const halfSpan = 188.0;
  const red = Color(0xFFC43B36);
  const cream = Color(0xFFF6E9CF);
  const gold = Color(0xFFE6BE55);
  _topHeroGlow(canvas, const Offset(cx, postY + 12), 150, const Color(0xFFFFB95A), 0.16);
  // Striped candy posts.
  for (final side in [-1.0, 1.0]) {
    final px = cx + side * halfSpan;
    for (var b = 0; b < 4; b++) {
      canvas.drawCircle(
        Offset(px, postY),
        14 - b * 2.4,
        Paint()..color = b.isEven ? cream : red,
      );
    }
    canvas.drawCircle(Offset(px, postY), 5.5, Paint()..color = gold);
    canvas.drawCircle(
      Offset(px, postY),
      2.4,
      Paint()..color = const Color(0xFFFFF4C4),
    );
  }
  // Marquee board span with gold trim and dark letter panel.
  final board = RRect.fromRectAndRadius(
    Rect.fromCenter(
      center: const Offset(cx, postY),
      width: halfSpan * 2 + 40,
      height: 34,
    ),
    const Radius.circular(8),
  );
  _topHeroShadow(canvas, board, offset: const Offset(4, 6));
  canvas.drawRRect(board, Paint()..color = red);
  canvas.drawRRect(
    board,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = gold,
  );
  final panel = RRect.fromRectAndRadius(
    Rect.fromCenter(
      center: const Offset(cx, postY),
      width: halfSpan * 2 - 12,
      height: 22,
    ),
    const Radius.circular(4),
  );
  canvas.drawRRect(panel, Paint()..color = const Color(0xFF4A1519));
  _paintTopText(
    canvas,
    Rect.fromLTWH(cx - 140, postY - 11, 280, 22),
    'FUN ZONE',
    const Color(0xFFFFE486),
    16,
    shadow: true,
  );
  // Gold stars at both ends of the board.
  for (final side in [-1.0, 1.0]) {
    canvas.drawPath(
      _topStarPath(Offset(cx + side * 64, postY), 9, 4),
      Paint()..color = const Color(0xFFFFD86A),
    );
  }
  // Small pennant sprigs on the posts.
  for (final side in [-1.0, 1.0]) {
    final px = cx + side * halfSpan;
    final flag = Path()
      ..moveTo(px, postY - 14)
      ..lineTo(px + side * 20, postY - 20)
      ..lineTo(px + side * 18, postY - 28)
      ..lineTo(px, postY - 20)
      ..close();
    canvas.drawPath(flag, Paint()..color = side < 0 ? theme.accent2 : theme.accent);
  }
}

// --- Beach: thatched tiki bar -------------------------------------------------

void _topHeroBeach(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const cx = 530.0;
  const cy = 520.0;
  const straw = Color(0xFFC9A45C);
  const wood = Color(0xFF8A623E);
  _topHeroGlow(canvas, const Offset(cx, cy), 98, theme.accent2, 0.16);
  // Sand mat under the hut.
  canvas.drawCircle(
    const Offset(cx, cy),
    76,
    Paint()..color = const Color(0xFFE8D8A8).withValues(alpha: 0.5),
  );
  // Counter ring.
  canvas.drawCircle(
    const Offset(cx + 3, cy + 5),
    66,
    Paint()..color = const Color(0x33000000),
  );
  canvas.drawCircle(const Offset(cx, cy), 64, Paint()..color = wood);
  canvas.drawCircle(const Offset(cx, cy), 58, Paint()..color = const Color(0xFF6B4A2E));
  // Thatch roof: layered straw rings.
  canvas.drawCircle(const Offset(cx, cy), 56, Paint()..color = straw);
  for (var i = 0; i < 14; i++) {
    final a = i * math.pi / 7;
    canvas.drawLine(
      Offset(cx + math.cos(a) * 22, cy + math.sin(a) * 22),
      Offset(cx + math.cos(a) * 55, cy + math.sin(a) * 55),
      Paint()
        ..color = _topTone(straw, i.isEven ? -0.22 : 0.12)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
  }
  canvas.drawCircle(
    const Offset(cx, cy),
    55,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFF7A5E30),
  );
  // Bamboo crown.
  canvas.drawCircle(const Offset(cx, cy), 22, Paint()..color = const Color(0xFFB08A58));
  canvas.drawCircle(const Offset(cx, cy), 16, Paint()..color = const Color(0xFF8A6A3A));
  canvas.drawCircle(const Offset(cx, cy), 9, Paint()..color = const Color(0xFF5C4027));
  // Cocktails on the counter edge.
  for (final (dx, dy, col) in [
    (-44.0, 38.0, const Color(0xFFF6B26B)),
    (30.0, 48.0, const Color(0xFFFFD54F)),
  ]) {
    final p = Offset(cx + dx, cy + dy);
    canvas.drawCircle(p, 8, Paint()..color = wood);
    canvas.drawCircle(p, 5.5, Paint()..color = col);
    canvas.drawCircle(p, 2.4, Paint()..color = Colors.white.withValues(alpha: 0.65));
  }
  // Tiki torches flanking the bar.
  for (final (dx, dy) in [(-86.0, -22.0), (84.0, -16.0)]) {
    final p = Offset(cx + dx, cy + dy);
    canvas.drawCircle(p, 5.5, Paint()..color = const Color(0xFF5C4027));
    canvas.drawCircle(p, 3.4, Paint()..color = const Color(0xFFFFB74D));
  }
}

// --- Fishing dock: striped lighthouse on a rocky plinth ----------------------

void _topHeroFishing(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const cx = 140.0;
  const cy = 480.0;
  const red = Color(0xFFC7463C);
  const white = Color(0xFFF0EDE4);
  const iron = Color(0xFF2E333A);
  _topHeroGlow(canvas, const Offset(cx, cy), 96, theme.accent2, 0.14);
  // Rocky plinth + scattered boulders.
  canvas.drawCircle(
    const Offset(cx + 4, cy + 6),
    48,
    Paint()..color = const Color(0x33000000),
  );
  canvas.drawCircle(const Offset(cx, cy), 48, Paint()..color = const Color(0xFF6E6A62));
  canvas.drawCircle(const Offset(cx, cy), 43, Paint()..color = const Color(0xFF8C877D));
  for (final (dx, dy, r) in [
    (-42.0, 16.0, 9.0),
    (38.0, 28.0, 8.0),
    (22.0, -40.0, 10.0),
    (-24.0, -36.0, 7.0),
  ]) {
    final p = Offset(cx + dx, cy + dy);
    canvas.drawCircle(p, r, Paint()..color = const Color(0xFF77736B));
    canvas.drawCircle(
      p,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xFF4E4A44),
    );
  }
  // Red / white tower bands seen from above.
  const radii = [38.0, 35.0, 32.0, 29.0, 26.0, 23.0];
  for (var i = 0; i < radii.length; i++) {
    canvas.drawCircle(
      const Offset(cx, cy),
      radii[i],
      Paint()..color = i.isEven ? white : red,
    );
  }
  // Lantern room glass + iron gallery posts.
  canvas.drawCircle(const Offset(cx, cy), 18, Paint()..color = iron);
  canvas.drawCircle(const Offset(cx, cy), 14, Paint()..color = const Color(0xFFFFE08A));
  canvas.drawCircle(const Offset(cx, cy), 7, Paint()..color = const Color(0xFFFFF6C8));
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4;
    canvas.drawCircle(
      Offset(cx + math.cos(a) * 20, cy + math.sin(a) * 20),
      1.8,
      Paint()..color = iron,
    );
  }
}

// --- Hotel: brass bellhop luggage cart ---------------------------------------

void _topHeroHotel(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const cx = 1490.0;
  const cy = 576.0;
  const brass = Color(0xFFC9A24B);
  const brassLight = Color(0xFFE2C070);
  const brassDark = Color(0xFF8A6A2E);
  _topHeroGlow(canvas, const Offset(cx, cy), 84, theme.accent, 0.16);
  // Brass platform.
  final platform = RRect.fromRectAndRadius(
    const Rect.fromLTRB(cx - 62, cy - 26, cx + 62, cy + 26),
    const Radius.circular(6),
  );
  _topHeroShadow(canvas, platform, offset: const Offset(3, 6));
  canvas.drawRRect(platform, Paint()..color = brassDark);
  canvas.drawRRect(platform.deflate(3), Paint()..color = brass);
  canvas.drawRRect(platform.deflate(7), Paint()..color = const Color(0xFF6B4526));
  // Corner posts + guard rails.
  for (final dx in [-52.0, 52.0]) {
    for (final dy in [-19.0, 19.0]) {
      final p = Offset(cx + dx, cy + dy);
      canvas.drawCircle(p, 4.2, Paint()..color = brass);
      canvas.drawCircle(p, 2.4, Paint()..color = brassLight);
    }
  }
  for (final dy in [-19.0, 19.0]) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy + dy), width: 108, height: 5),
        const Radius.circular(2.5),
      ),
      Paint()..color = brass,
    );
  }
  // Stacked suitcases.
  for (final (r, col) in [
    (const Rect.fromLTWH(cx - 42, cy - 14, 40, 28), const Color(0xFF6B4526)),
    (const Rect.fromLTWH(cx - 6, cy - 16, 48, 32), const Color(0xFF3E4A5C)),
    (const Rect.fromLTWH(cx + 44, cy - 12, 20, 24), const Color(0xFFA6404E)),
  ]) {
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(4));
    canvas.drawRRect(rr, Paint()..color = col);
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = _topTone(col, -0.3),
    );
    canvas.drawLine(
      Offset(r.left + 6, r.center.dy),
      Offset(r.right - 6, r.center.dy),
      Paint()
        ..color = const Color(0xFFE2C070)
        ..strokeWidth = 1.6,
    );
  }
  // Arched push handle at the east end.
  final handle = Paint()
    ..color = brass
    ..strokeWidth = 4.4
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(const Offset(cx + 52, cy - 19), const Offset(cx + 68, cy - 19), handle);
  canvas.drawLine(const Offset(cx + 52, cy + 19), const Offset(cx + 68, cy + 19), handle);
  canvas.drawLine(
    const Offset(cx + 68, cy - 19),
    const Offset(cx + 68, cy + 19),
    handle..color = brassLight,
  );
  // Caster wheels peeking at the corners.
  for (final dx in [-46.0, 46.0]) {
    for (final dy in [-23.0, 23.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx + dx, cy + dy), width: 10, height: 7),
        Paint()..color = const Color(0xFF282522),
      );
    }
  }
}

// --- Live animated hero overlays (top view) ---------------------------------

void _paintTopHeroLive(
  Canvas canvas,
  InteriorLayout layout,
  InteriorTheme theme,
  double time,
) {
  switch (layout.id) {
    case 'home':
      // Fireplace flames flicker inside the firebox.
      const w = 1576.0;
      const cy = 606.0;
      for (var i = 0; i < 3; i++) {
        final wob = math.sin(time * (6.5 + i * 1.3) + i * 2.1) * 4;
        final fx = w - 44 + i * 12.0;
        final h = 30 + math.sin(time * (5 + i) + i) * 5;
        _topFlame(
          canvas,
          Offset(fx, cy + 16),
          18,
          h,
          const Color(0xD9FF8A3D),
          const Color(0xE6FFE08A),
          wobble: wob,
        );
      }
      _topHeroGlow(
        canvas,
        const Offset(w - 30, cy),
        46 + 6 * math.sin(time * 5),
        const Color(0xFFFF9A4A),
        0.22,
      );
      break;
    case 'workplace':
      // Steam puffs rising over the espresso machine.
      for (var i = 0; i < 3; i++) {
        final t = (time * 0.45 + i / 3) % 1.0;
        final p = Offset(806 + math.sin(t * 5 + i) * 9, 402 - t * 34);
        canvas.drawCircle(
          p,
          6 + t * 10,
          Paint()..color = const Color(0xFFF6F2EC).withValues(alpha: (1 - t) * 0.22),
        );
      }
      break;
    case 'restaurant':
      // Candle flame on the barrel + warm lantern pulse.
      final flick = 0.85 + 0.15 * math.sin(time * 9.5);
      _topHeroGlow(
        canvas,
        const Offset(1495, 486),
        34 * flick,
        const Color(0xFFFFC66A),
        0.28,
      );
      _topFlame(
        canvas,
        const Offset(1495, 490),
        7,
        13 * flick,
        const Color(0xFFFFE9A8),
        const Color(0xFFFFF6D0),
        wobble: math.sin(time * 7) * 1.5,
      );
      break;
    case 'police':
      // Red / blue beacons pulse out of phase.
      final red = 0.5 + 0.5 * math.sin(time * 4.6);
      final blue = 0.5 + 0.5 * math.sin(time * 4.6 + math.pi);
      _topHeroGlow(canvas, const Offset(924, 80), 34 + 8 * red, const Color(0xFFE04747), 0.18 + 0.3 * red);
      _topHeroGlow(canvas, const Offset(1096, 80), 34 + 8 * blue, const Color(0xFF3F7FE8), 0.18 + 0.3 * blue);
      break;
    case 'computer':
      // Blinking server LEDs and shifting RGB accent light.
      const y0 = 430.0;
      const y1 = 554.0;
      const ledColors = [
        Color(0xFF57FF9A),
        Color(0xFF54D6FF),
        Color(0xFFFFD45A),
        Color(0xFFFF5A6A),
      ];
      for (var r = 0; r < 8; r++) {
        final y = y0 + 12 + r * 14.0;
        for (var l = 0; l < 2; l++) {
          final blink = 0.25 +
              0.75 * (0.5 + 0.5 * math.sin(time * (2.4 + l * 0.9) + r * 1.7));
          canvas.drawCircle(
            Offset(1507.5, y + 4 + l * 3.0),
            1.8,
            Paint()
              ..color = ledColors[(r + l) % ledColors.length]
                  .withValues(alpha: blink.clamp(0.2, 1.0)),
          );
        }
      }
      final hue = (time * 0.14) % 1.0;
      final glowC = HSVColor.fromAHSV(1, hue * 360, 0.72, 1).toColor();
      _topHeroGlow(
        canvas,
        const Offset(1490, (y0 + y1) / 2),
        44,
        glowC,
        0.16 + 0.05 * math.sin(time * 2.4),
      );
      break;
    case 'amusement':
      // Chasing lights along the marquee board.
      const cx = 800.0;
      const postY = 205.0;
      const halfSpan = 188.0;
      for (var i = 0; i < 16; i++) {
        final wave = math.sin(time * 4.4 - i * 0.62);
        final b = math.pow(math.max(0.0, wave), 2.2).toDouble();
        if (b < 0.2) continue;
        final side = i.isEven ? -1.0 : 1.0;
        final x = cx + (i / 15 * 2 - 1) * (halfSpan - 10);
        final p = Offset(x, postY + side * 13);
        canvas.drawCircle(
          p,
          2.6,
          Paint()..color = const Color(0xFFFFF3B8).withValues(alpha: 0.4 + 0.6 * b),
        );
        _topHeroGlow(canvas, p, 12, const Color(0xFFFFD66A), 0.3 * b);
      }
      break;
    case 'beach':
      final pulse = 0.5 + 0.5 * math.sin(time * 3.0);
      _topHeroGlow(canvas, const Offset(444, 498), 24 + 6 * pulse, const Color(0xFFFFB74D), 0.2 + 0.16 * pulse);
      _topHeroGlow(canvas, const Offset(614, 504), 24 + 6 * (1 - pulse), const Color(0xFFFFB74D), 0.2 + 0.16 * (1 - pulse));
      _topHeroGlow(canvas, const Offset(530, 520), 56, theme.accent2, 0.1 + 0.05 * pulse);
      break;
    case 'fishing':
      // Sweeping lighthouse beam wedge.
      final a = time * 0.8;
      final beam = Path()
        ..moveTo(140, 480)
        ..arcTo(
          Rect.fromCircle(center: const Offset(140, 480), radius: 150),
          a,
          0.42,
          false,
        )
        ..close();
      canvas.drawPath(
        beam,
        Paint()
          ..shader = ui.Gradient.radial(
            const Offset(140, 480),
            150,
            [
              const Color(0xFFFFF4C8).withValues(alpha: 0.3),
              const Color(0xFFFFF4C8).withValues(alpha: 0.0),
            ],
          ),
      );
      _topHeroGlow(
        canvas,
        const Offset(140, 480),
        28 + 5 * math.sin(time * 2.4),
        const Color(0xFFFFE08A),
        0.3,
      );
      break;
    case 'hotel':
      final glint = 0.5 + 0.5 * math.sin(time * 2.2);
      _topHeroGlow(canvas, const Offset(1490, 576), 74, theme.accent, 0.08 + 0.06 * glint);
      break;
  }
}

// --- Ambience: table candles, rising steam, dust motes, water sparkles ------

class InteriorAmbienceBlock extends PositionComponent {
  final InteriorLayout layout;
  final InteriorTheme theme;
  double _clock = 0;

  InteriorAmbienceBlock({required this.layout, required this.theme})
    : super(
        position: Vector2.zero(),
        size: Vector2(layout.width, layout.height),
        priority: 52,
      );

  @override
  void update(double dt) {
    _clock += dt;
    super.update(dt);
  }

  @override
  void render(Canvas canvas) {
    final openAir = _topOpenAir(layout.id);
    if (!openAir) {
      if (theme.dust) _paintTopDust(canvas);
      if (theme.tableCandles) _paintTopCandles(canvas);
      if (theme.steam) _paintTopSteam(canvas);
    }
    _paintTopWaterSparkles(canvas);
  }

  String _label(InteriorProp prop) =>
      '${prop.label ?? ''} ${prop.interactLabel ?? ''}'.toUpperCase();

  void _paintTopCandles(Canvas canvas) {
    for (var i = 0; i < layout.props.length; i++) {
      final prop = layout.props[i];
      final label = _label(prop);
      if (!(label.contains('TABLE') ||
          label.contains('BOOTH') ||
          label.contains('DINING'))) {
        continue;
      }
      final cx = prop.x + prop.w / 2;
      final cy = prop.y + prop.h / 2;
      final flick =
          0.82 +
          0.18 * math.sin(_clock * 11 + i * 0.7) +
          0.10 * math.sin(_clock * 23.7 + i * 1.3);
      for (final off in const [Offset(-12, -4), Offset(14, 5)]) {
        final p = Offset(cx + off.dx, cy + off.dy);
        canvas.drawRect(
          Rect.fromCenter(center: p, width: 4, height: 4),
          Paint()..color = const Color(0xFFF4EAD6),
        );
        final flameH = 9 * flick;
        canvas.drawOval(
          Rect.fromCenter(center: Offset(p.dx, p.dy - 4), width: flameH * 0.55, height: flameH),
          Paint()..color = const Color(0xFFFFE9A8).withValues(alpha: 0.95),
        );
        _paintTopLampGlowAt(canvas, p, 26 * flick, theme.lampColor, 0.30 * flick);
      }
    }
  }

  void _paintTopSteam(Canvas canvas) {
    for (var pi = 0; pi < layout.props.length; pi++) {
      final prop = layout.props[pi];
      final label = _label(prop);
      final isSource =
          label.contains('KITCHEN') ||
          label.contains('COUNTER') ||
          label.contains('ESPRESSO') ||
          label.contains('STOVE') ||
          label.contains('OVEN') ||
          label.contains('WASHER') ||
          label.contains('DRYER');
      if (!isSource) continue;
      final cx = prop.x + prop.w / 2;
      final cy = prop.y + prop.h / 2;
      for (var i = 0; i < 4; i++) {
        final t = (_clock * 0.42 + i / 4 + pi * 0.23) % 1.0;
        final p = Offset(
          cx + math.sin(t * 5.2 + pi + i) * (8 + t * 10),
          cy + math.cos(t * 3.8 + pi * 0.7 + i * 0.8) * 6 - t * 26,
        );
        final r = 7 + t * 15;
        final alpha = ((1 - t) * 0.22 * (0.55 + 0.45 * math.sin(t * math.pi)))
            .clamp(0.0, 0.28)
            .toDouble();
        canvas.drawCircle(
          p,
          r,
          Paint()
            ..shader = ui.Gradient.radial(p, r, [
              const Color(0xFFF6F2EC).withValues(alpha: alpha),
              const Color(0xFFF6F2EC).withValues(alpha: 0.0),
            ]),
        );
      }
    }
  }

  void _paintTopDust(Canvas canvas) {
    for (var wi = 0; wi < layout.windows.length; wi++) {
      final win = layout.windows[wi];
      final ww = win.width.toDouble();
      if (ww < 20) continue;
      for (var i = 0; i < 8; i++) {
        final seed = wi * 31 + i * 7;
        final hx = _topHash(seed);
        final hy = _topHash(seed + 1);
        final x =
            win.x + ww * hx + math.sin(_clock * (0.22 + _topHash(seed + 3) * 0.2) + seed) * 8;
        final y =
            win.y + 26 + 150 * hy + math.cos(_clock * (0.18 + _topHash(seed + 4) * 0.16) + seed * 1.3) * 9;
        final twinkle = 0.35 + 0.65 * ((math.sin(_clock * 0.9 + i * 1.7 + wi) + 1) / 2);
        final alpha = (0.36 * twinkle).clamp(0.0, 0.45).toDouble();
        canvas.drawCircle(
          Offset(x, y),
          1.8,
          Paint()..color = const Color(0xFFFFF4DC).withValues(alpha: alpha),
        );
        _paintTopLampGlowAt(
          canvas,
          Offset(x, y),
          7,
          const Color(0xFFFFF4DC),
          alpha * 0.4,
        );
      }
    }
  }

  void _paintTopWaterSparkles(Canvas canvas) {
    for (var pi = 0; pi < layout.props.length; pi++) {
      final prop = layout.props[pi];
      final label = _label(prop);
      final isFountain = label.contains('FOUNTAIN');
      final isWater =
          isFountain ||
          label.contains('POND') ||
          label.contains('SHORE') ||
          label.contains('WATER');
      if (!isWater) continue;
      final cx = prop.x + prop.w / 2;
      final cy = prop.y + prop.h / 2;
      final rx = math.min(prop.w / 2, 95.0);
      final ry = math.min(prop.h / 2, 75.0);
      for (var i = 0; i < 5; i++) {
        final seed = pi * 17 + i * 5;
        final ang = _clock * (0.45 + i * 0.07) + _topHash(seed) * math.pi * 2;
        final rr = 0.3 + 0.55 * _topHash(seed + 2);
        final p = Offset(
          cx + math.cos(ang) * rx * rr,
          cy + math.sin(ang) * ry * rr,
        );
        final pulse = (math.sin(_clock * 2.1 + i * 2.3 + pi) + 1) / 2;
        _paintTopLampGlowAt(
          canvas,
          p,
          5 + pulse * 5,
          const Color(0xFFE8F8FF),
          0.28 + 0.42 * pulse,
        );
        canvas.drawCircle(
          p,
          1.4 + pulse * 0.8,
          Paint()..color = Colors.white.withValues(alpha: 0.55 + 0.4 * pulse),
        );
      }
    }
  }
}

double _topHash(int n) {
  final x = math.sin(n * 12.9898 + 78.233) * 43758.5453;
  return x - x.floorToDouble();
}

void _paintTopLampGlowAt(
  Canvas canvas,
  Offset center,
  double radius,
  Color color,
  double alpha,
) {
  if (radius <= 0.2 || alpha <= 0.004) return;
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..shader = ui.Gradient.radial(center, radius, [
        color.withValues(alpha: alpha),
        color.withValues(alpha: 0.0),
      ]),
  );
}
