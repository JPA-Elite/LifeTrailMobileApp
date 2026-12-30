part of 'first_person_view.dart';

// ---------------------------------------------------------------------------
// Theme-driven interior dressing: floor finishes, light pools, window
// patches and ceiling light fixtures.
// ---------------------------------------------------------------------------

// --- Floor finishes --------------------------------------------------------

final Map<String, ui.Picture> _floorPatternCache = {};

/// Records the room's floor finish into a picture in world coordinates. The
/// picture is drawn once through a ground-plane homography, so planks, tiles
/// and pavers sit in the world instead of sliding with the camera.
ui.Picture _floorPatternFor(InteriorLayout layout) {
  final key =
      '${layout.id}|${layout.floorStyle.index}|${layout.floorColor}|'
      '${layout.floorAccent ?? 0}|${layout.width}x${layout.height}';
  final cached = _floorPatternCache[key];
  if (cached != null) return cached;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final w = layout.width.toDouble();
  final h = layout.height.toDouble();
  final base = Color(layout.floorColor);
  final accent = layout.floorAccent == null
      ? _tone(base, -0.14)
      : Color(layout.floorAccent!);
  final top = -260.0;
  final left = -260.0;
  final right = w + 260.0;
  final bottom = h + 260.0;
  final bounds = Rect.fromLTRB(left, top, right, bottom);
  canvas.drawRect(bounds, Paint()..color = base);
  final rnd = math.Random((layout.id.hashCode & 0x7fffffff) ^ 0x5f3a);
  void line(double x1, double y1, double x2, double y2, Color c, double width) {
    canvas.drawLine(
      Offset(x1, y1),
      Offset(x2, y2),
      Paint()
        ..color = c
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  switch (layout.floorStyle) {
    case FloorStyle.plain:
      break;
    case FloorStyle.wood:
      const plank = 72.0;
      var row = 0;
      for (var y = top; y < bottom; y += plank, row++) {
        final pick = (row * 37 + 11) % 7;
        final shade = switch (pick) {
          0 => -0.10,
          1 => 0.07,
          2 => -0.04,
          3 => 0.11,
          4 => -0.07,
          5 => 0.03,
          _ => -0.01,
        };
        final plankColor = _mix(
          base,
          accent,
          (row * 13 % 5) / 10 * 0.55 + (shade < 0 ? 0.18 : 0),
        );
        canvas.drawRect(
          Rect.fromLTWH(left, y, right - left, plank),
          Paint()..color = _tone(plankColor, shade),
        );
        // Grain streaks.
        for (var g = 0; g < 3; g++) {
          final gy = y + 12 + rnd.nextDouble() * (plank - 24);
          final gx = left + rnd.nextDouble() * (right - left);
          final gl = 40 + rnd.nextDouble() * 140;
          line(
            gx,
            gy,
            gx + gl,
            gy,
            _tone(plankColor, shade > 0 ? -0.12 : 0.10).withValues(alpha: 0.5),
            1.4,
          );
        }
        // Seam between rows.
        line(left, y, right, y, _tone(base, -0.35).withValues(alpha: 0.55), 2);
        // Staggered board ends.
        final off = row.isEven ? 0.0 : 110.0;
        for (var x = left - off; x < right; x += 220) {
          line(
            x,
            y,
            x,
            y + plank,
            _tone(base, -0.35).withValues(alpha: 0.42),
            1.8,
          );
        }
      }
      break;
    case FloorStyle.checker:
      const tile = 76.0;
      final alt = _mix(base, accent, 0.75);
      for (var i = (left / tile).floor(); i * tile < right; i++) {
        for (var j = (top / tile).floor(); j * tile < bottom; j++) {
          if ((i + j).isOdd) continue;
          canvas.drawRect(
            Rect.fromLTWH(i * tile, j * tile, tile, tile),
            Paint()..color = alt,
          );
        }
      }
      for (var i = (left / tile).floor(); i * tile < right; i++) {
        line(
          i * tile,
          top,
          i * tile,
          bottom,
          Colors.black.withValues(alpha: 0.10),
          2,
        );
      }
      for (var j = (top / tile).floor(); j * tile < bottom; j++) {
        line(
          left,
          j * tile,
          right,
          j * tile,
          Colors.black.withValues(alpha: 0.10),
          2,
        );
      }
      break;
    case FloorStyle.tile:
      const tile = 84.0;
      for (var i = (left / tile).floor(); i * tile < right; i++) {
        for (var j = (top / tile).floor(); j * tile < bottom; j++) {
          final tint = ((i * 7 + j * 13) % 5) / 5 * 0.08;
          canvas.drawRect(
            Rect.fromLTWH(i * tile, j * tile, tile, tile),
            Paint()
              ..color = (i + j).isEven
                  ? Colors.white.withValues(alpha: tint)
                  : accent.withValues(alpha: tint),
          );
        }
      }
      final grout = _tone(base, -0.32).withValues(alpha: 0.45);
      for (var i = (left / tile).floor(); i * tile < right; i++) {
        line(i * tile, top, i * tile, bottom, grout, 2.4);
      }
      for (var j = (top / tile).floor(); j * tile < bottom; j++) {
        line(left, j * tile, right, j * tile, grout, 2.4);
      }
      break;
    case FloorStyle.marble:
      const slab = 150.0;
      for (var i = (left / slab).floor(); i * slab < right; i++) {
        for (var j = (top / slab).floor(); j * slab < bottom; j++) {
          final tint = ((i * 5 + j * 11) % 4) / 4 * 0.06;
          canvas.drawRect(
            Rect.fromLTWH(i * slab, j * slab, slab, slab),
            Paint()
              ..color = ((i + j) % 3 == 0 ? accent : Colors.white).withValues(
                alpha: tint,
              ),
          );
        }
      }
      // Veins.
      for (var k = 0; k < 46; k++) {
        final x0 = left + rnd.nextDouble() * (right - left);
        final y0 = top + rnd.nextDouble() * (bottom - top);
        final len = 70 + rnd.nextDouble() * 160;
        final ang = rnd.nextDouble() * math.pi;
        final dx = math.cos(ang) * len;
        final dy = math.sin(ang) * len;
        final mx = x0 + dx * 0.5 + (rnd.nextDouble() - 0.5) * 40;
        final my = y0 + dy * 0.5 + (rnd.nextDouble() - 0.5) * 40;
        final path = Path()
          ..moveTo(x0, y0)
          ..quadraticBezierTo(mx, my, x0 + dx, y0 + dy);
        final veinColor = k.isEven
            ? Colors.white.withValues(alpha: 0.20)
            : accent.withValues(alpha: 0.26);
        canvas.drawPath(
          path,
          Paint()
            ..color = veinColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2 + rnd.nextDouble() * 2.4,
        );
      }
      final seam = _tone(base, -0.28).withValues(alpha: 0.28);
      for (var i = (left / slab).floor(); i * slab < right; i++) {
        line(i * slab, top, i * slab, bottom, seam, 2);
      }
      for (var j = (top / slab).floor(); j * slab < bottom; j++) {
        line(left, j * slab, right, j * slab, seam, 2);
      }
      break;
    case FloorStyle.concrete:
      for (var k = 0; k < 180; k++) {
        final x = left + rnd.nextDouble() * (right - left);
        final y = top + rnd.nextDouble() * (bottom - top);
        final r = 3 + rnd.nextDouble() * 16;
        canvas.drawCircle(
          Offset(x, y),
          r,
          Paint()
            ..color = (k.isEven ? Colors.black : Colors.white).withValues(
              alpha: 0.035,
            ),
        );
      }
      const joint = 220.0;
      final jointColor = _tone(base, -0.38).withValues(alpha: 0.5);
      for (var i = (left / joint).floor(); i * joint < right; i++) {
        line(i * joint, top, i * joint, bottom, jointColor, 2.6);
      }
      for (var j = (top / joint).floor(); j * joint < bottom; j++) {
        line(left, j * joint, right, j * joint, jointColor, 2.6);
      }
      // Cracks.
      for (var k = 0; k < 9; k++) {
        var x = left + rnd.nextDouble() * (right - left);
        var y = top + rnd.nextDouble() * (bottom - top);
        final path = Path()..moveTo(x, y);
        for (var s = 0; s < 5; s++) {
          x += (rnd.nextDouble() - 0.5) * 60;
          y += 20 + rnd.nextDouble() * 50;
          path.lineTo(x, y);
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = Colors.black.withValues(alpha: 0.18)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }
      break;
    case FloorStyle.grass:
      for (var k = 0; k < 260; k++) {
        final x = left + rnd.nextDouble() * (right - left);
        final y = top + rnd.nextDouble() * (bottom - top);
        final rx = 30 + rnd.nextDouble() * 80;
        final even = k.isEven;
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: rx),
          Paint()
            ..color = (even ? _tone(base, -0.14) : _tone(accent, 0.08))
                .withValues(alpha: 0.12),
        );
      }
      for (var k = 0; k < 1500; k++) {
        final x = left + rnd.nextDouble() * (right - left);
        final y = top + rnd.nextDouble() * (bottom - top);
        final len = 5 + rnd.nextDouble() * 8;
        final lean = (rnd.nextDouble() - 0.5) * 6;
        final c = k.isEven
            ? _tone(base, -0.24).withValues(alpha: 0.5)
            : _tone(base, 0.22).withValues(alpha: 0.45);
        line(x, y, x + lean, y - len, c, 1.6);
      }
      break;
    case FloorStyle.sand:
      for (var k = 0; k < 60; k++) {
        final y0 = top + (k / 60) * (bottom - top);
        final path = Path()..moveTo(left, y0);
        for (var x = left; x <= right; x += 40) {
          final yy = y0 + math.sin(x * 0.018 + k * 1.3) * 9;
          path.lineTo(x, yy);
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = (k.isEven ? Colors.white : _tone(base, -0.25)).withValues(
              alpha: k.isEven ? 0.12 : 0.10,
            )
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5,
        );
      }
      for (var k = 0; k < 700; k++) {
        final x = left + rnd.nextDouble() * (right - left);
        final y = top + rnd.nextDouble() * (bottom - top);
        canvas.drawCircle(
          Offset(x, y),
          1.4 + rnd.nextDouble() * 1.8,
          Paint()
            ..color = (k.isEven ? Colors.white : _tone(base, -0.35)).withValues(
              alpha: 0.28,
            ),
        );
      }
      break;
    case FloorStyle.pavers:
      const pw = 88.0;
      const ph = 44.0;
      var row = 0;
      for (var y = top; y < bottom; y += ph, row++) {
        final off = row.isEven ? 0.0 : pw / 2;
        for (var x = left - off; x < right; x += pw) {
          final pick = ((x / pw).round() * 7 + row * 13) & 7;
          final tint = _mix(base, accent, pick / 14);
          canvas.drawRect(
            Rect.fromLTWH(x + 2, y + 2, pw - 4, ph - 4),
            Paint()..color = _tone(tint, (pick - 4) * 0.018),
          );
        }
        line(left, y, right, y, _tone(base, -0.36).withValues(alpha: 0.5), 2.6);
      }
      break;
  }
  final picture = recorder.endRecording();
  if (_floorPatternCache.length > 24) _floorPatternCache.clear();
  _floorPatternCache[key] = picture;
  return picture;
}

/// Draws the finished floor plane through a perspective homography. The
/// visible ground trapezoid sits fully in front of the camera, so the matrix
/// stays stable at any look angle.
void _paintInteriorFloorPattern(
  Canvas canvas,
  _Frame f,
  InteriorLayout layout,
) {
  if (layout.floorStyle == FloorStyle.plain) return;
  final w = f.screen.width;
  final h = f.screen.height;
  final groundTop = f.horizonY.clamp(0.0, h);
  if (groundTop >= h) return;
  final cam = f.cam;
  final cosP = math.cos(cam.pitch);
  final sinP = math.sin(cam.pitch);
  if (cosP < 0.22) return;
  final eyeZ = cam.eyeZ;
  final dep0 = math.max(15.0, eyeZ * sinP + 1.0);
  const dep1 = 2600.0;
  double hdepOf(double dep) => (dep - eyeZ * sinP) / math.max(cosP, 0.2);
  double lateralFor(double dep) => (w * 0.5 + 160) * dep / cam.focal;
  double wx(double d, double l) => cam.x + cam.fx * d + cam.rx * l;
  double wy(double d, double l) => cam.y + cam.fy * d + cam.ry * l;
  final h0 = hdepOf(dep0);
  final h1 = hdepOf(dep1);
  final l0 = lateralFor(dep0);
  final l1 = lateralFor(dep1);
  final world = [
    Offset(wx(h0, -l0), wy(h0, -l0)),
    Offset(wx(h0, l0), wy(h0, l0)),
    Offset(wx(h1, l1), wy(h1, l1)),
    Offset(wx(h1, -l1), wy(h1, -l1)),
  ];
  final screenPts = <Offset>[];
  for (final p in world) {
    final v = cam.toCam(p.dx, p.dy, 0);
    if (v.dep < _Cam.near) return;
    final s = cam.project(v);
    if (!s.dx.isFinite || !s.dy.isFinite) return;
    screenPts.add(s);
  }
  final hw = _squareToQuad(world);
  final hs = _squareToQuad(screenPts);
  final hws = _mul3(hs, _invert3(hw));
  if (hws.any((v) => !v.isFinite)) return;
  final m = Float64List(16);
  m[0] = hws[0];
  m[4] = hws[1];
  m[12] = hws[2];
  m[1] = hws[3];
  m[5] = hws[4];
  m[13] = hws[5];
  m[3] = hws[6];
  m[7] = hws[7];
  m[15] = hws[8];
  m[10] = 1;
  canvas.save();
  canvas.clipRect(Rect.fromLTWH(0, groundTop, w, h - groundTop));
  canvas.transform(m);
  canvas.drawPicture(_floorPatternFor(layout));
  canvas.restore();
}

// --- Woven rug pattern ------------------------------------------------------

/// Paints the woven rug pattern (dark border, cream inner trim and diamond
/// weave) on the floor in perspective, matching the top view rugs.
void _paintInteriorRugPattern(
  Canvas canvas,
  _Frame f,
  InteriorLayout layout,
) {
  for (final m in layout.floorMarks) {
    if (m.kind != FloorMarkKind.rug) continue;
    final r = Rect.fromLTWH(m.x, m.y, m.w, m.h);
    if (r.width < 40 || r.height < 40) continue;
    if (!_inView(
      f,
      r.center.dx,
      r.center.dy,
      math.sqrt(r.width * r.width + r.height * r.height) * 0.5 + 20,
      maxDistance: 2400,
    )) {
      continue;
    }
    final base = Color(m.color);
    final border = _mix(base, Colors.black, 0.28);
    final trim = _mix(base, const Color(0xFFF4E3C0), 0.55);
    final weave = _mix(base, const Color(0xFFF4E3C0), 0.45);
    final borderCol = border.withValues(alpha: 0.95);
    const bw = 5.0;
    _paintGroundRect(
      canvas,
      f,
      Rect.fromLTWH(r.left, r.top, r.width, bw),
      borderCol,
      z: 0.36,
    );
    _paintGroundRect(
      canvas,
      f,
      Rect.fromLTWH(r.left, r.bottom - bw, r.width, bw),
      borderCol,
      z: 0.36,
    );
    _paintGroundRect(
      canvas,
      f,
      Rect.fromLTWH(r.left, r.top + bw, bw, r.height - bw * 2),
      borderCol,
      z: 0.36,
    );
    _paintGroundRect(
      canvas,
      f,
      Rect.fromLTWH(r.right - bw, r.top + bw, bw, r.height - bw * 2),
      borderCol,
      z: 0.36,
    );
    // Cream inner trim line.
    const t = 13.0;
    const tw = 3.0;
    final trimCol = trim.withValues(alpha: 0.9);
    _paintGroundRect(
      canvas,
      f,
      Rect.fromLTWH(r.left + t, r.top + t, r.width - t * 2, tw),
      trimCol,
      z: 0.37,
    );
    _paintGroundRect(
      canvas,
      f,
      Rect.fromLTWH(r.left + t, r.bottom - t - tw, r.width - t * 2, tw),
      trimCol,
      z: 0.37,
    );
    _paintGroundRect(
      canvas,
      f,
      Rect.fromLTWH(
        r.left + t,
        r.top + t + tw,
        tw,
        r.height - t * 2 - tw * 2,
      ),
      trimCol,
      z: 0.37,
    );
    _paintGroundRect(
      canvas,
      f,
      Rect.fromLTWH(
        r.right - t - tw,
        r.top + t + tw,
        tw,
        r.height - t * 2 - tw * 2,
      ),
      trimCol,
      z: 0.37,
    );
    // Diamond weave lines inside the trim.
    final inner = r.deflate(18);
    if (inner.width <= 4 || inner.height <= 4) continue;
    const step = 34.0;
    final weaveCol = weave.withValues(alpha: 0.45);
    for (
      double x0 = inner.left - inner.height;
      x0 <= inner.right;
      x0 += step
    ) {
      final u0 = math.max(inner.left - x0, 0.0);
      final u1 = math.min(inner.right - x0, inner.height);
      if (u1 <= u0) continue;
      _paintGroundLine(
        canvas,
        f,
        x0 + u0,
        inner.top + u0,
        x0 + u1,
        inner.top + u1,
        weaveCol,
        widthWorld: 1.5,
        z: 0.38,
      );
      _paintGroundLine(
        canvas,
        f,
        x0 + u0,
        inner.bottom - u0,
        x0 + u1,
        inner.bottom - u1,
        weaveCol,
        widthWorld: 1.5,
        z: 0.38,
      );
    }
  }
}

// --- Lamp anchors and light pools ------------------------------------------

class _LampAnchor {
  const _LampAnchor(this.x, this.y, this.poolRadius, this.index);
  final double x;
  final double y;
  final double poolRadius;
  final int index;
}

List<_LampAnchor> _lampAnchors(InteriorLayout layout) {
  final out = <_LampAnchor>[];
  var i = 0;
  final w = layout.width.toDouble();
  final h = layout.height.toDouble();
  for (final m in layout.floorMarks) {
    if (m.kind != FloorMarkKind.lamp) continue;
    final cx = (m.x + m.w / 2).clamp(60.0, w - 60.0).toDouble();
    final cy = (m.y + m.h / 2).clamp(60.0, h - 60.0).toDouble();
    final r = math.max(m.w, m.h) * 0.62;
    out.add(_LampAnchor(cx, cy, r.clamp(95.0, 190.0).toDouble(), i++));
  }
  if (out.isEmpty && !_isOpenLot(layout.id)) {
    // Rooms without authored lamp marks get a simple ceiling run.
    const cols = 3;
    for (var c = 0; c < cols; c++) {
      out.add(_LampAnchor(w * (c + 0.5) / cols, h * 0.44, 135, i++));
    }
  }
  return out;
}

/// Warm pools of lamp light on the floor, plus daylight patches cast by the
/// back-wall windows and the mall skylight.
void _paintInteriorGroundLighting(
  Canvas canvas,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  final openAir = _isOpenLot(layout.id);
  final lit = f.lampsOn;
  // Lamp pools: concentric ground ellipses fake a soft radial gradient in
  // perspective while keeping the floor plane exact.
  for (final a in _lampAnchors(layout)) {
    final flicker =
        0.93 +
        0.05 * math.sin(f.time * (5.5 + a.index * 0.7) + a.index * 1.9) +
        0.02 * math.sin(f.time * 15 + a.index);
    final baseAlpha = (lit ? 0.24 : 0.085) * flicker;
    const rings = 6;
    for (var i = 0; i < rings; i++) {
      final t = i / (rings - 1); // 0 outer .. 1 inner
      final radius = a.poolRadius * (1.0 - t * 0.78);
      final alpha = baseAlpha * (0.16 + 0.84 * t * t);
      if (alpha < 0.004) continue;
      _paintGroundEllipse(
        canvas,
        f,
        a.x,
        a.y,
        radius,
        radius * 0.72,
        _withAlpha(theme.lampColor, alpha),
        z: 0.32,
        segments: 26,
        fog: false,
      );
    }
    // Hot core.
    if (lit) {
      _paintGroundEllipse(
        canvas,
        f,
        a.x,
        a.y,
        a.poolRadius * 0.16,
        a.poolRadius * 0.11,
        _withAlpha(_mix(theme.lampColor, Colors.white, 0.35), 0.22 * flicker),
        z: 0.33,
        segments: 18,
        fog: false,
      );
    }
  }
  // Stained glass colour wash (church): coloured panes paint coloured pools.
  if (theme.stainedGlass && !openAir) {
    const palette = [
      Color(0xFFDA6B8A),
      Color(0xFFF0C24B),
      Color(0xFF7C8FE0),
      Color(0xFF6EC6A8),
    ];
    for (final win in layout.windows) {
      final x0 = win.x.clamp(20.0, layout.width - 60).toDouble();
      final x1 = (win.x + win.width)
          .clamp(x0 + 60.0, layout.width - 20.0)
          .toDouble();
      final ww = x1 - x0;
      for (var i = 0; i < 4; i++) {
        final fx0 = x0 + ww * (0.08 + i * 0.22);
        final fx1 = fx0 + ww * 0.17;
        _paintGroundPoly(
          canvas,
          f,
          [(fx0, 240), (fx1, 240), (fx1 + 26, 360), (fx0 + 26, 360)],
          _withAlpha(palette[i % palette.length], lit ? 0.10 : 0.16),
          z: 0.34,
          fog: false,
        );
      }
    }
  } else if (theme.windowShafts && !openAir) {
    final sunColor = switch (f.period) {
      DayPeriod.morning => const Color(0xFFFFE4AE),
      DayPeriod.afternoon => const Color(0xFFFFF1D2),
      DayPeriod.evening => const Color(0xFFFFA45E),
      DayPeriod.night => const Color(0xFF8FA6E8),
    };
    final strength = switch (f.period) {
      DayPeriod.morning => 0.15,
      DayPeriod.afternoon => 0.13,
      DayPeriod.evening => 0.11,
      DayPeriod.night => 0.06,
    };
    for (final win in layout.windows) {
      final x0 = win.x.clamp(20.0, layout.width - 60).toDouble();
      final x1 = (win.x + win.width)
          .clamp(x0 + 60.0, layout.width - 20.0)
          .toDouble();
      final ww = x1 - x0;
      const y0 = 24.0 + 10.0;
      const len = 170.0;
      final slant = 34.0;
      for (var layer = 0; layer < 2; layer++) {
        final k = layer == 0 ? 1.0 : 0.62;
        final cx = (x0 + x1) / 2;
        final hw = ww * 0.5 * k;
        _paintGroundPoly(
          canvas,
          f,
          [
            (cx - hw, y0),
            (cx + hw, y0),
            (cx + hw * 0.82 + slant, y0 + len),
            (cx - hw * 0.82 + slant, y0 + len),
          ],
          _withAlpha(sunColor, strength * (layer == 0 ? 1.0 : 0.85)),
          z: 0.33,
          fog: false,
        );
      }
    }
  }
  // Skylight patch on the floor.
  if (theme.skylight && !openAir) {
    final r = _skylightRect(layout);
    const wash = Color(0xFFFFF6E0);
    for (var layer = 0; layer < 2; layer++) {
      final k = layer == 0 ? 1.0 : 0.55;
      final cx = r.center.dx;
      final cy = r.center.dy + 40;
      _paintGroundPoly(
        canvas,
        f,
        [
          (cx - r.width * 0.5 * k, cy - r.height * 0.5 * k),
          (cx + r.width * 0.5 * k, cy - r.height * 0.5 * k),
          (cx + r.width * 0.5 * k, cy + r.height * 0.5 * k),
          (cx - r.width * 0.5 * k, cy + r.height * 0.5 * k),
        ],
        _withAlpha(wash, f.lampsOn ? 0.07 : 0.14),
        z: 0.33,
        fog: false,
      );
    }
  }
}

Rect _skylightRect(InteriorLayout layout) {
  final w = layout.width.toDouble();
  final h = layout.height.toDouble();
  return Rect.fromCenter(
    center: Offset(w * 0.5, h * 0.36),
    width: 250,
    height: 140,
  );
}

// --- Ceiling light fixtures -------------------------------------------------

/// Adds a hanging light fixture at [ax], [ay] matching the venue's lamp
/// style, with a soft additive halo that flickers gently at night.
void _addCeilingFixture(
  List<_Item> items,
  _Frame f,
  double ax,
  double ay,
  InteriorTheme theme,
  int index,
) {
  final lit = f.lampsOn;
  final seed = index * 1.37 + ax * 0.01 + ay * 0.013;
  final flicker =
      (0.93 +
              (lit ? 0.06 : 0.015) *
                  math.sin(f.time * (5.2 + index * 0.6) + seed) +
              0.025 * math.sin(f.time * 14.3 + seed * 2.1))
          .clamp(0.78, 1.05)
          .toDouble();
  final lampColor = theme.lampColor;
  final warm = _mix(lampColor, Colors.white, 0.55);
  final glowAlpha = (lit ? 0.52 : 0.16) * flicker;
  final shadowDepth = f.cam.depthOf(ax, ay);
  final metal = const Color(0xFF3C342E);
  final metalLight = const Color(0xFF6A5D50);
  void glow(double x, double y, double z, double radius, [double a = 1.0]) {
    _addGlow(
      items,
      f,
      x,
      y,
      z,
      radius,
      _withAlpha(lampColor, (glowAlpha * a).clamp(0.0, 0.85)),
      bias: 0.55,
      sortDepth: shadowDepth,
    );
  }

  switch (theme.lamp) {
    case InteriorLampKind.pendant:
      _addLineBatch3D(
        items,
        f,
        [((ax, ay, 150.0), (ax, ay, 125.0))],
        color: metal,
        widthWorld: 1.6,
        minPx: 1.0,
        maxPx: 4.0,
        sortDepth: shadowDepth,
        bias: 0.04,
      );
      final shade = _mix(theme.accent, metal, 0.35);
      _addCylinder(
        items,
        f,
        cx: ax,
        cy: ay,
        radius: 15,
        radiusTop: 4.5,
        z0: 115,
        z1: 125,
        color: shade,
        topColor: metal,
        segments: 12,
        bias: 0.05,
      );
      // Bright rim on the cone edge.
      _addCylinder(
        items,
        f,
        cx: ax,
        cy: ay,
        radius: 15.4,
        radiusTop: 15.0,
        z0: 114.4,
        z1: 116.2,
        color: lit ? _mix(shade, lampColor, 0.45) : _tone(shade, 0.1),
        segments: 12,
        bias: 0.06,
        drawTop: false,
      );
      _addSphere(
        items,
        f,
        ax,
        ay,
        112.5,
        4.8,
        lit ? _mix(warm, Colors.white, 0.55) : _tone(warm, 0.25),
        bias: 0.07,
        sortDepth: shadowDepth,
        highlight: 0.9,
        fog: false,
      );
      glow(ax, ay, 113, 48);
      break;
    case InteriorLampKind.dome:
      _addCylinder(
        items,
        f,
        cx: ax,
        cy: ay,
        radius: 22,
        radiusTop: 20,
        z0: 147,
        z1: 150,
        color: metal,
        topColor: metal,
        segments: 14,
        bias: 0.04,
      );
      final bowl = lit ? _mix(warm, lampColor, 0.5) : const Color(0xFFE2DACB);
      _addCylinder(
        items,
        f,
        cx: ax,
        cy: ay,
        radius: 18,
        radiusTop: 9,
        z0: 135,
        z1: 147,
        color: bowl,
        topColor: metal,
        segments: 16,
        bias: 0.05,
      );
      _addSphere(
        items,
        f,
        ax,
        ay,
        137,
        4.2,
        lit ? Colors.white : const Color(0xFFCFC8BA),
        bias: 0.06,
        sortDepth: shadowDepth,
        fog: false,
      );
      glow(ax, ay, 136, 52);
      break;
    case InteriorLampKind.chandelier:
      _addLineBatch3D(
        items,
        f,
        [((ax, ay, 150.0), (ax, ay, 134.0))],
        color: metal,
        widthWorld: 2.0,
        minPx: 1.2,
        maxPx: 5.0,
        sortDepth: shadowDepth,
        bias: 0.04,
      );
      final gold = _mix(theme.accent2, const Color(0xFFD9B45B), 0.55);
      _addSphere(
        items,
        f,
        ax,
        ay,
        132,
        5.0,
        gold,
        bias: 0.06,
        sortDepth: shadowDepth,
      );
      // Two tiers of candle arms.
      for (var tier = 0; tier < 2; tier++) {
        final ringR = tier == 0 ? 20.0 : 12.0;
        final ringZ = tier == 0 ? 127.0 : 132.0;
        final candles = tier == 0 ? 6 : 4;
        for (var i = 0; i < candles; i++) {
          final a = i * 2 * math.pi / candles + tier * 0.5;
          final cx = ax + math.cos(a) * ringR;
          final cy = ay + math.sin(a) * ringR;
          _addLineBatch3D(
            items,
            f,
            [((ax, ay, 131.0), (cx, cy, ringZ))],
            color: gold,
            widthWorld: 1.4,
            minPx: 0.8,
            maxPx: 3.5,
            sortDepth: f.cam.depthOf(cx, cy),
            bias: 0.05,
          );
          _addCylinder(
            items,
            f,
            cx: cx,
            cy: cy,
            radius: 3.2,
            z0: ringZ,
            z1: ringZ + 8,
            color: const Color(0xFFF4EAD4),
            topColor: const Color(0xFFFFF6E4),
            segments: 8,
            bias: 0.05,
          );
          if (lit) {
            _addSphere(
              items,
              f,
              cx,
              cy,
              ringZ + 10.5,
              2.4,
              _mix(lampColor, Colors.white, 0.5),
              bias: 0.07,
              sortDepth: f.cam.depthOf(cx, cy),
              fog: false,
              highlight: 0.9,
            );
            _addGlow(
              items,
              f,
              cx,
              cy,
              ringZ + 10.5,
              13,
              _withAlpha(lampColor, 0.45 * flicker),
              bias: 0.56,
              sortDepth: f.cam.depthOf(cx, cy),
            );
          }
        }
      }
      // Crystal drops.
      for (var i = 0; i < 8; i++) {
        final a = i * math.pi / 4 + 0.3;
        final cx = ax + math.cos(a) * 14;
        final cy = ay + math.sin(a) * 14;
        _addSphere(
          items,
          f,
          cx,
          cy,
          122,
          2.2,
          lit ? warm : const Color(0xFFB9C4D6),
          bias: 0.06,
          sortDepth: f.cam.depthOf(cx, cy),
          highlight: 0.95,
        );
      }
      glow(ax, ay, 129, 62);
      break;
    case InteriorLampKind.strip:
      final casing = const Color(0xFFB8BDC4);
      _addRectBlock(
        items,
        f,
        Rect.fromCenter(center: Offset(ax, ay), width: 132, height: 15),
        144,
        150,
        casing,
        topColor: _tone(casing, 0.12),
        plinth: _tone(casing, -0.3),
        plinthH: 3,
        drawTop: false,
      );
      final tube = lit
          ? _mix(warm, Colors.white, 0.65)
          : const Color(0xFFD8DDE3);
      _addWorldPoly(
        items,
        f,
        [
          (ax - 60, ay - 4.5, 143.4),
          (ax - 60, ay + 4.5, 143.4),
          (ax + 60, ay + 4.5, 143.4),
          (ax + 60, ay - 4.5, 143.4),
        ],
        tube,
        bias: 0.05,
        fog: false,
      );
      for (var s = -1; s <= 1; s += 2) {
        _addSphere(
          items,
          f,
          ax + s * 40,
          ay,
          142.8,
          3.2,
          lit ? Colors.white : tube,
          bias: 0.07,
          fog: false,
        );
      }
      glow(ax, ay, 141, 44);
      break;
    case InteriorLampKind.lantern:
      _addLineBatch3D(
        items,
        f,
        [((ax, ay, 150.0), (ax, ay, 137.0))],
        color: metal,
        widthWorld: 1.6,
        minPx: 1.0,
        maxPx: 4.0,
        sortDepth: shadowDepth,
        bias: 0.04,
      );
      _addCylinder(
        items,
        f,
        cx: ax,
        cy: ay,
        radius: 11,
        radiusTop: 1.5,
        z0: 132,
        z1: 139,
        color: metal,
        topColor: metalLight,
        segments: 10,
        bias: 0.05,
      );
      final glass = lit
          ? _mix(lampColor, Colors.white, 0.35)
          : const Color(0xFFEADFC6);
      _addRectBlock(
        items,
        f,
        Rect.fromCenter(center: Offset(ax, ay), width: 15, height: 15),
        117,
        132,
        glass,
        topColor: glass,
        plinth: metal,
        plinthH: 3,
        cornice: metal,
        corniceH: 3,
        drawTop: false,
      );
      // Frame ribs.
      for (var sx = -1; sx <= 1; sx += 2) {
        for (var sy = -1; sy <= 1; sy += 2) {
          _addLineBatch3D(
            items,
            f,
            [
              (
                (ax + sx * 7.5, ay + sy * 7.5, 117.0),
                (ax + sx * 7.5, ay + sy * 7.5, 132.0),
              ),
            ],
            color: metal,
            widthWorld: 1.4,
            minPx: 0.8,
            maxPx: 3.5,
            sortDepth: shadowDepth,
            bias: 0.06,
          );
        }
      }
      _addSphere(
        items,
        f,
        ax,
        ay,
        123,
        3.6,
        lit ? Colors.white : const Color(0xFFD7D0C0),
        bias: 0.07,
        sortDepth: shadowDepth,
        fog: false,
      );
      glow(ax, ay, 124, 46);
      break;
    case InteriorLampKind.globe:
      _addLineBatch3D(
        items,
        f,
        [((ax, ay, 150.0), (ax, ay, 129.0))],
        color: metal,
        widthWorld: 1.5,
        minPx: 1.0,
        maxPx: 4.0,
        sortDepth: shadowDepth,
        bias: 0.04,
      );
      _addCylinder(
        items,
        f,
        cx: ax,
        cy: ay,
        radius: 6.5,
        radiusTop: 4,
        z0: 127,
        z1: 131,
        color: metalLight,
        topColor: metalLight,
        segments: 10,
        bias: 0.05,
      );
      final globe = lit
          ? _mix(warm, Colors.white, 0.6)
          : const Color(0xFFE7E2D6);
      _addSphere(
        items,
        f,
        ax,
        ay,
        117,
        11.5,
        globe,
        bias: 0.06,
        sortDepth: shadowDepth,
        highlight: 0.95,
        fog: false,
      );
      glow(ax, ay, 117, 50);
      break;
  }
}

void _addCeilingFixtures(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
  InteriorTheme theme,
) {
  if (_isOpenLot(layout.id)) return;
  for (final a in _lampAnchors(layout)) {
    if (_rectDistancePoint(f.cam, a.x, a.y) > 1750) continue;
    _addCeilingFixture(items, f, a.x, a.y, theme, a.index);
  }
}

double _rectDistancePoint(_Cam cam, double x, double y) {
  final dx = x - cam.x;
  final dy = y - cam.y;
  return math.sqrt(dx * dx + dy * dy);
}
