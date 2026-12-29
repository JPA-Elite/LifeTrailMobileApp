part of 'first_person_view.dart';

// ---------------------------------------------------------------------------
// Interior atmosphere overlays: window light shafts, curtain sway, table
// candles, steam, water sparkles, floating dust, colour grade and vignette.
// ---------------------------------------------------------------------------

final Map<int, ui.Shader> _softDotShaderCache = {};

void _paintSoftDot(Canvas canvas, Offset center, double radiusPx, Color color) {
  if (radiusPx <= 0.2 || color.a <= 0.004) return;
  final key = color.toARGB32();
  var shader = _softDotShaderCache[key];
  if (shader == null) {
    shader = RadialGradient(
      colors: [color, color.withValues(alpha: 0)],
    ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1.0));
    if (_softDotShaderCache.length > 160) _softDotShaderCache.clear();
    _softDotShaderCache[key] = shader;
  }
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(radiusPx, radiusPx);
  canvas.drawCircle(Offset.zero, 1.0, _fillPaint..shader = shader);
  canvas.restore();
}

void _paintScreenPoly(Canvas canvas, _Frame f, List<_P3> pts, Color color) {
  if (color.a <= 0.004) return;
  final cam = f.cam;
  final vs = [for (final p in pts) cam.toCam(p.$1, p.$2, p.$3)];
  final projected = _projectPoly(cam, vs);
  if (projected == null || projected.length < 3) return;
  if (!_onScreen(projected, f.screen)) return;
  canvas.drawPath(
    Path()..addPolygon(projected, true),
    _fillPaint
      ..shader = null
      ..color = color,
  );
  _fillPaint.shader = null;
}

void _paintInteriorOverlay(
  Canvas canvas,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme, {
  required bool openAir,
}) {
  if (!openAir) {
    _paintWindowShafts(canvas, f, layout, theme);
    _paintCurtainSway(canvas, f, layout, theme);
    if (theme.dust) _paintDustMotes(canvas, f, layout, theme);
    if (theme.tableCandles) _paintTableCandles(canvas, f, layout, theme);
    if (theme.steam) _paintSteam(canvas, f, layout, theme);
    _paintWaterSparkles(canvas, f, layout);
    if (theme.skylight) _paintSkylightShaft(canvas, f, layout, theme);
  } else {
    _paintWaterSparkles(canvas, f, layout);
  }
  _paintInteriorGrade(canvas, f, theme, openAir);
}

Color _interiorSunColor(DayPeriod period) => switch (period) {
  DayPeriod.morning => const Color(0xFFFFE2A8),
  DayPeriod.afternoon => const Color(0xFFFFF0CF),
  DayPeriod.evening => const Color(0xFFFF9E58),
  DayPeriod.night => const Color(0xFF8FA6E8),
};

double _interiorSunStrength(DayPeriod period) => switch (period) {
  DayPeriod.morning => 0.11,
  DayPeriod.afternoon => 0.09,
  DayPeriod.evening => 0.075,
  DayPeriod.night => 0.04,
};

void _paintWindowShafts(
  Canvas canvas,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  if (layout.windows.isEmpty) return;
  final sunColor = _interiorSunColor(f.period);
  final strength =
      _interiorSunStrength(f.period) *
      (f.weather == TownWeather.sunny || f.weather == TownWeather.windy
          ? 1.0
          : 0.55);
  final spans = _backWindowSpans(layout);
  const wallY = 24.0;
  const topZ = 124.0;
  const botZ = 62.0;
  const driftX = 34.0;
  const len = 175.0;
  for (var i = 0; i < spans.length; i++) {
    final (x0, x1) = spans[i];
    final ww = x1 - x0;
    if (ww < 20) continue;
    // Wide soft beam from the full opening.
    _paintScreenPoly(canvas, f, [
      (x0, wallY, topZ),
      (x1, wallY, topZ),
      (x1 + driftX + 12, wallY + len, 0.5),
      (x0 + driftX - 12, wallY + len, 0.5),
    ], _withAlpha(sunColor, strength * (theme.stainedGlass ? 0.75 : 1.0)));
    // Brighter core.
    _paintScreenPoly(canvas, f, [
      (x0 + ww * 0.16, wallY, topZ),
      (x1 - ww * 0.16, wallY, topZ),
      (x1 - ww * 0.16 + driftX, wallY + len * 0.88, 0.5),
      (x0 + ww * 0.16 + driftX, wallY + len * 0.88, 0.5),
    ], _withAlpha(sunColor, strength * 0.75));
    // Lower beam from the sill edge.
    _paintScreenPoly(canvas, f, [
      (x0, wallY, botZ),
      (x1, wallY, botZ),
      (x1 + driftX * 0.6, wallY + len * 0.55, 0.5),
      (x0 + driftX * 0.6, wallY + len * 0.55, 0.5),
    ], _withAlpha(sunColor, strength * 0.35));
    // Coloured shafts through a stained glass window.
    if (theme.stainedGlass) {
      const jewels = [
        Color(0xFFE06C8E),
        Color(0xFFF2C94C),
        Color(0xFF6C8CE0),
        Color(0xFF63C4A6),
      ];
      for (var k = 0; k < 4; k++) {
        final sx0 = x0 + ww * (0.1 + k * 0.21);
        final sx1 = sx0 + ww * 0.16;
        _paintScreenPoly(canvas, f, [
          (sx0, wallY, topZ),
          (sx1, wallY, topZ),
          (sx1 + driftX + 6, wallY + len * 0.9, 0.5),
          (sx0 + driftX - 4, wallY + len * 0.9, 0.5),
        ], _withAlpha(jewels[k], strength * 0.85));
      }
    }
  }
}

void _paintSkylightShaft(
  Canvas canvas,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final r = _skylightRect(layout);
  final night = f.period == DayPeriod.night;
  final col = night ? const Color(0xFF7A8CD0) : const Color(0xFFFFF4DC);
  final alpha = night ? 0.05 : 0.075;
  _paintScreenPoly(canvas, f, [
    (r.left, r.top, 149.0),
    (r.right, r.top, 149.0),
    (r.right + 34, r.bottom + 80, 0.4),
    (r.left - 24, r.bottom + 80, 0.4),
  ], _withAlpha(col, alpha));
  _paintScreenPoly(canvas, f, [
    (r.left + r.width * 0.25, r.top + 8, 149.0),
    (r.right - r.width * 0.25, r.top + 8, 149.0),
    (r.right - r.width * 0.18 + 22, r.bottom + 60, 0.4),
    (r.left + r.width * 0.18 - 12, r.bottom + 60, 0.4),
  ], _withAlpha(col, alpha * 0.9));
}

void _paintCurtainSway(
  Canvas canvas,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  const wallY = 23.2;
  for (var i = 0; i < layout.windows.length; i++) {
    final win = layout.windows[i];
    if (!win.curtains) continue;
    final wMax = layout.width - 20.0;
    final x0 = win.x.clamp(20.0, wMax - 40).toDouble();
    final x1 = (win.x + win.width).clamp(x0 + 60.0, wMax).toDouble();
    final cw = 20.0;
    final lx = math.max(4.0, x0 - 28);
    final rx = math.min(layout.width - 4 - cw, x1 + 8);
    for (var side = 0; side < 2; side++) {
      final cx = side == 0 ? lx : rx;
      final phase = f.time * 1.35 + i * 1.7 + side * 1.1;
      final sway = math.sin(phase) * 3.2 + math.sin(phase * 2.3) * 1.0;
      final swayMid = math.sin(phase + 0.7) * 1.6;
      // Soft fold shadow that sways at the hem.
      _paintScreenPoly(canvas, f, [
        (cx + 8, wallY, 132.0),
        (cx + 14, wallY, 132.0),
        (cx + 14 + swayMid, wallY, 92.0),
        (cx + 15 + sway, wallY, 49.0),
        (cx + 9 + sway, wallY, 49.0),
        (cx + 8 + swayMid, wallY, 92.0),
      ], const Color(0x1A1A120C));
      // Highlight catching the moving fabric.
      _paintScreenPoly(canvas, f, [
        (cx + 3, wallY, 128.0),
        (cx + 6, wallY, 128.0),
        (cx + 6 + swayMid * 0.7, wallY, 92.0),
        (cx + 7 + sway * 0.7, wallY, 52.0),
        (cx + 4 + sway * 0.7, wallY, 52.0),
        (cx + 3 + swayMid * 0.7, wallY, 92.0),
      ], const Color(0x14FFFFFF));
    }
  }
}

void _paintDustMotes(
  Canvas canvas,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final spans = _backWindowSpans(layout);
  if (spans.isEmpty) return;
  final sunColor = _mix(_interiorSunColor(f.period), Colors.white, 0.45);
  final cam = f.cam;
  for (var wi = 0; wi < spans.length; wi++) {
    final (x0, x1) = spans[wi];
    final ww = x1 - x0;
    for (var i = 0; i < 10; i++) {
      final seed = wi * 31 + i * 7;
      final bx = x0 + ww * _hash01(seed) + 30;
      final by = 24 + 14 + _hash01(seed + 1) * 150;
      final bz = 14 + _hash01(seed + 2) * 88;
      final x =
          bx + math.sin(f.time * (0.22 + _hash01(seed + 3) * 0.2) + seed) * 8;
      final y =
          by +
          math.cos(f.time * (0.18 + _hash01(seed + 4) * 0.16) + seed * 1.3) * 9;
      final z =
          bz +
          math.sin(f.time * (0.28 + _hash01(seed + 5) * 0.2) + seed * 0.7) * 7;
      final v = cam.toCam(x, y, z);
      if (v.dep < _Cam.near + 8 || v.dep > 950) continue;
      final p = cam.project(v);
      if (p.dx < -8 ||
          p.dx > f.screen.width + 8 ||
          p.dy < -8 ||
          p.dy > f.screen.height + 8) {
        continue;
      }
      final scale = cam.focal / v.dep;
      final twinkle =
          0.35 + 0.65 * ((math.sin(f.time * 0.9 + i * 1.7 + wi) + 1) / 2);
      final radius = (1.15 * scale).clamp(0.55, 2.4).toDouble();
      final alpha = (0.38 * twinkle * (1 - v.dep / 1200))
          .clamp(0.0, 0.5)
          .toDouble();
      if (alpha < 0.02) continue;
      canvas.drawCircle(
        p,
        radius,
        _fillPaint
          ..shader = null
          ..color = _withAlpha(sunColor, alpha),
      );
      _paintSoftDot(
        canvas,
        p,
        radius * 3.2,
        _withAlpha(sunColor, alpha * 0.45),
      );
    }
  }
}

void _paintTableCandles(
  Canvas canvas,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final cam = f.cam;
  for (final prop in layout.props) {
    final label = '${prop.label ?? ''} ${prop.interactLabel ?? ''}'
        .toUpperCase();
    if (!(label.contains('TABLE') ||
        label.contains('BOOTH') ||
        label.contains('DINING'))) {
      continue;
    }
    final rect = _propVisualRect(prop);
    final cx = rect.center.dx;
    final cy = rect.center.dy;
    final seed = _propSeed(prop);
    final baseZ = _propHeight(prop) + 1.0;
    final flicker =
        0.82 +
        0.18 * math.sin(f.time * 11 + seed * 0.3) +
        0.10 * math.sin(f.time * 23.7 + seed);
    for (final off in [const Offset(-12, -4), const Offset(14, 5)]) {
      final wx = cx + off.dx;
      final wy = cy + off.dy;
      final wz = baseZ + 5.2;
      final v = cam.toCam(wx, wy, wz);
      if (v.dep < _Cam.near * 2 || v.dep > 1200) continue;
      final p = cam.project(v);
      if (p.dx < -40 ||
          p.dx > f.screen.width + 40 ||
          p.dy < -40 ||
          p.dy > f.screen.height + 40) {
        continue;
      }
      final scale = cam.focal / v.dep;
      // Candle stick.
      final bodyTop = cam.project(cam.toCam(wx, wy, baseZ + 3.4));
      final hpx = (bodyTop.dy - p.dy).abs().clamp(1.5, 60.0).toDouble();
      final wpx = (2.2 * scale).clamp(1.0, 6.0).toDouble();
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(p.dx, p.dy + hpx / 2),
          width: wpx,
          height: hpx,
        ),
        _fillPaint
          ..shader = null
          ..color = const Color(0xFFF4EAD6),
      );
      // Flame + halo.
      final flameColor = _mix(theme.lampColor, const Color(0xFFFFC34A), 0.5);
      final flameH = (3.0 * scale * (0.85 + 0.15 * flicker))
          .clamp(1.4, 14.0)
          .toDouble();
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(p.dx, p.dy - flameH * 0.45),
          width: flameH * 0.62,
          height: flameH * 1.25,
        ),
        _fillPaint
          ..shader = null
          ..color = _withAlpha(const Color(0xFFFFE9A8), 0.95),
      );
      _paintSoftDot(
        canvas,
        Offset(p.dx, p.dy - flameH * 0.3),
        (26 * scale * flicker).clamp(4.0, 64.0).toDouble(),
        _withAlpha(flameColor, 0.32 * flicker),
      );
    }
  }
}

void _paintSteam(
  Canvas canvas,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final cam = f.cam;
  for (var pi = 0; pi < layout.props.length; pi++) {
    final prop = layout.props[pi];
    final label = '${prop.label ?? ''} ${prop.interactLabel ?? ''}'
        .toUpperCase();
    final isSource =
        label.contains('KITCHEN') ||
        label.contains('COUNTER') ||
        label.contains('ESPRESSO') ||
        label.contains('STOVE') ||
        label.contains('OVEN') ||
        label.contains('WASHER') ||
        label.contains('DRYER');
    if (!isSource) continue;
    final rect = _propVisualRect(prop);
    final cx = rect.center.dx;
    final cy = rect.center.dy;
    final top = _propHeight(prop).toDouble();
    final seed = pi * 1.7 + prop.x * 0.01;
    for (var i = 0; i < 4; i++) {
      final t = (f.time * 0.42 + i / 4 + _hash01(pi * 13 + i)) % 1.0;
      final wx = cx + math.sin(t * 5.2 + seed + i) * (8 + t * 10);
      final wy = cy + math.cos(t * 3.8 + seed * 0.7 + i * 0.8) * 6 - t * 4;
      final wz = top + 8 + t * 46;
      final v = cam.toCam(wx, wy, wz);
      if (v.dep < _Cam.near * 2 || v.dep > 1300) continue;
      final p = cam.project(v);
      if (p.dx < -50 ||
          p.dx > f.screen.width + 50 ||
          p.dy < -50 ||
          p.dy > f.screen.height + 50) {
        continue;
      }
      final scale = cam.focal / v.dep;
      final radius = ((8 + t * 16) * scale).clamp(1.2, 90.0).toDouble();
      final alpha = ((1 - t) * 0.24 * (0.55 + 0.45 * math.sin(t * math.pi)))
          .clamp(0.0, 0.3)
          .toDouble();
      _paintSoftDot(
        canvas,
        p,
        radius,
        _withAlpha(const Color(0xFFF6F2EC), alpha),
      );
    }
  }
}

void _paintWaterSparkles(Canvas canvas, _Frame f, InteriorLayout layout) {
  final cam = f.cam;
  for (var pi = 0; pi < layout.props.length; pi++) {
    final prop = layout.props[pi];
    final label = '${prop.label ?? ''} ${prop.interactLabel ?? ''}'
        .toUpperCase();
    final isFountain = label.contains('FOUNTAIN');
    final isWater =
        isFountain ||
        label.contains('POND') ||
        label.contains('SHORE') ||
        label.contains('WATER');
    if (!isWater) continue;
    final rect = _propVisualRect(prop);
    final cx = rect.center.dx;
    final cy = rect.center.dy;
    final rx = math.min(rect.width / 2, 95.0);
    final ry = math.min(rect.height / 2, 75.0);
    final z = isFountain ? 16.5 : 10.6;
    for (var i = 0; i < 5; i++) {
      final seed = pi * 17 + i * 5;
      final ang = f.time * (0.45 + i * 0.07) + _hash01(seed) * math.pi * 2;
      final rr = 0.3 + 0.55 * _hash01(seed + 2);
      final wx = cx + math.cos(ang) * rx * rr;
      final wy = cy + math.sin(ang) * ry * rr;
      final wz =
          z + math.sin(f.time * 1.6 + i) * 0.6 + (isFountain ? i * 0.6 : 0);
      final v = cam.toCam(wx, wy, wz);
      if (v.dep < _Cam.near * 2 || v.dep > 1100) continue;
      final p = cam.project(v);
      if (p.dx < -10 ||
          p.dx > f.screen.width + 10 ||
          p.dy < -10 ||
          p.dy > f.screen.height + 10) {
        continue;
      }
      final pulse = (math.sin(f.time * 2.1 + i * 2.3 + pi) + 1) / 2;
      final scale = cam.focal / v.dep;
      _paintSoftDot(
        canvas,
        p,
        (5 + pulse * 5) * scale.clamp(0.25, 3.0),
        _withAlpha(const Color(0xFFE8F8FF), 0.28 + 0.42 * pulse),
      );
      canvas.drawCircle(
        p,
        (0.9 + pulse * 0.7) * scale.clamp(0.5, 2.2),
        _fillPaint
          ..shader = null
          ..color = Colors.white.withValues(alpha: 0.55 + 0.4 * pulse),
      );
    }
  }
}

void _paintInteriorGrade(
  Canvas canvas,
  _Frame f,
  InteriorTheme theme,
  bool openAir,
) {
  final w = f.screen.width;
  final h = f.screen.height;
  if (w <= 0 || h <= 0) return;
  final rect = Rect.fromLTWH(0, 0, w, h);
  final periodScale = switch (f.period) {
    DayPeriod.morning => 1.0,
    DayPeriod.afternoon => 0.9,
    DayPeriod.evening => 1.15,
    DayPeriod.night => 0.85,
  };
  final gradeAlpha = theme.gradeAlpha * periodScale * (openAir ? 0.55 : 1.0);
  if (gradeAlpha > 0.004) {
    canvas.drawRect(rect, Paint()..color = _withAlpha(theme.grade, gradeAlpha));
  }
  final vig = theme.vignette.clamp(0.0, 0.6) * (openAir ? 0.8 : 1.0);
  if (vig > 0.004) {
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 0.82,
          colors: [
            Colors.transparent,
            Colors.black.withValues(alpha: vig),
          ],
          stops: const [0.52, 1.0],
        ).createShader(rect),
    );
  }
  // Night interiors get a soft warm lamp wash from the top of the view.
  if (!openAir && f.lampsOn) {
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_withAlpha(theme.lampColor, 0.07), Colors.transparent],
          stops: const [0.0, 0.55],
        ).createShader(rect),
    );
  }
}
