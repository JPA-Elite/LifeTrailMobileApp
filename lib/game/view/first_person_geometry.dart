part of 'first_person_view.dart';

// ---------------------------------------------------------------------------
// 3D geometry, oriented boxes, wall finishes and ground decals
// ---------------------------------------------------------------------------

/// A world-space point: (x, y, z) where x/y are map coordinates and z is
/// height above the ground.
typedef _P3 = (double, double, double);

/// A local orthonormal frame on the map plane. [s] runs along the forward
/// axis (fx, fy); [t] runs to the right of that axis; [z] is height.
class _Local {
  _Local(this.cx, this.cy, this.fx, this.fy);
  final double cx;
  final double cy;
  final double fx;
  final double fy;
  late final double rx = -fy;
  late final double ry = fx;

  (double, double) xy(double s, double t) =>
      (cx + fx * s + rx * t, cy + fy * s + ry * t);

  _P3 p(double s, double t, double z) {
    final q = xy(s, t);
    return (q.$1, q.$2, z);
  }

  /// Frame at the same origin rotated 90 degrees (for the cross axis).
  _Local swapped() => _Local(cx, cy, rx, ry);
}

enum _WallFinish {
  plain,
  brick,
  siding,
  stone,
  panels,
  tile,
  corrugated,
  concrete,
  wood,
  glass,
  wallpaperStripes,
  wallpaperDots,
  wallpaperDiamond,
}

/// Builds a screen-space path for world-space 3D line segments, clipping
/// them against the camera near plane.
class _StrokeBuilder {
  _StrokeBuilder(this.cam);
  final _Cam cam;
  final Path path = Path();
  int count = 0;

  void line(double x1, double y1, double z1, double x2, double y2, double z2) {
    var a = cam.toCam(x1, y1, z1);
    var b = cam.toCam(x2, y2, z2);
    final aIn = a.dep >= _Cam.near;
    final bIn = b.dep >= _Cam.near;
    if (!aIn && !bIn) return;
    if (aIn != bIn) {
      final t = (_Cam.near - a.dep) / (b.dep - a.dep);
      final clipped = _V(
        a.lat + (b.lat - a.lat) * t,
        _Cam.near,
        a.dz + (b.dz - a.dz) * t,
        a.hdep + (b.hdep - a.hdep) * t,
      );
      if (aIn) {
        b = clipped;
      } else {
        a = clipped;
      }
    }
    final pa = cam.project(a);
    final pb = cam.project(b);
    if (!pa.dx.isFinite ||
        !pa.dy.isFinite ||
        !pb.dx.isFinite ||
        !pb.dy.isFinite) {
      return;
    }
    path.moveTo(pa.dx, pa.dy);
    path.lineTo(pb.dx, pb.dy);
    count++;
  }

  void segment(Offset a, Offset b) {
    path.moveTo(a.dx, a.dy);
    path.lineTo(b.dx, b.dy);
    count++;
  }
}

Color _withAlpha(Color c, double alpha) =>
    c.withValues(alpha: alpha.clamp(0.0, 1.0).toDouble());

Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;

/// Darkens/lightens a colour without changing its alpha.
Color _tone(Color c, double amount) {
  final a = c.a;
  final Color rgb;
  if (amount >= 0) {
    rgb = Color.lerp(
      c.withValues(alpha: 1),
      Colors.white,
      amount.clamp(0.0, 1.0),
    )!;
  } else {
    rgb = Color.lerp(
      c.withValues(alpha: 1),
      const Color(0xFF0D1118),
      (-amount).clamp(0.0, 1.0),
    )!;
  }
  return rgb.withValues(alpha: a);
}

/// Applies distance haze to a colour while keeping its original alpha.
Color _fogPreserveAlpha(_Frame f, Color color, double depth) {
  final t = (f.fogAmount(depth) * 0.85).clamp(0.0, 0.85);
  if (t <= 0.001) return color;
  final opaque = color.withValues(alpha: 1.0);
  final rgb = Color.lerp(opaque, f.haze, t)!;
  return rgb.withValues(alpha: color.a);
}

/// Adds a flat-coloured world polygon to [items]. Used for roofs, awnings,
/// sloped panels and other arbitrary 3D surfaces.
_PolyItem? _addWorldPoly(
  List<_Item> items,
  _Frame f,
  List<_P3> worldPts,
  Color color, {
  double bias = 0,
  double? sortDepth,
  List<_StrokeSpec> strokes = const [],
  bool fog = true,
}) {
  if (worldPts.length < 3) return null;
  final cam = f.cam;
  final vs = [for (final p in worldPts) cam.toCam(p.$1, p.$2, p.$3)];
  final projected = _projectPoly(cam, vs, near: f.near);
  if (projected == null || !_onScreen(projected, f.screen)) return null;
  final depth = sortDepth ?? f.objectDepth ?? _polyDepth(vs);
  if (!depth.isFinite) return null;
  final fogT = fog ? f.fogAmount(depth) : 0.0;
  final shaded = fog ? f.fogged(color, depth) : color;
  final faded = fogT <= 0.001
      ? strokes
      : [
          for (final s in strokes)
            _StrokeSpec(
              s.path,
              _withAlpha(s.color, s.color.a * (1 - fogT * 0.85)),
              s.strokeWidth,
            ),
        ];
  final item = _PolyItem(projected, shaded, depth - bias, strokes: faded);
  items.add(item);
  return item;
}

/// Generates the screen-space stroke pattern for a wall finish on [face]
/// between [u0]..[u1] and heights [z0]..[z1].
List<_StrokeSpec> _wallFinishStrokes(
  _Frame f,
  _Face face,
  double u0,
  double u1,
  double z0,
  double z1,
  _WallFinish finish,
  double depth,
) {
  if (finish == _WallFinish.plain ||
      finish == _WallFinish.glass ||
      u1 - u0 < 0.5 ||
      z1 - z0 < 0.5) {
    return const [];
  }
  final cam = f.cam;
  final len = face.length;
  if (len <= 0.001) return const [];
  final ux = (face.bx - face.ax) / len;
  final uy = (face.by - face.ay) / len;
  final sb = _StrokeBuilder(cam);
  double wx(double u) => face.ax + ux * u;
  double wy(double u) => face.ay + uy * u;
  void hLine(double z, double a, double b) =>
      sb.line(wx(a), wy(a), z, wx(b), wy(b), z);
  void vLine(double u, double a, double b) =>
      sb.line(wx(u), wy(u), a, wx(u), wy(u), b);

  var darkAlpha = 0.14;
  var lightAlpha = 0.0;
  final far = depth > 1150;

  // Wallpaper patterns: soft translucent overlays drawn directly over the
  // painted wall so the base wall colour still reads through.
  if (finish == _WallFinish.wallpaperStripes) {
    final pxPerUnit = cam.focal / math.max(depth, _Cam.near);
    const pitch = 30.0;
    final bands = _StrokeBuilder(cam);
    final pinstripes = _StrokeBuilder(cam);
    var k = 0;
    for (
      var u = (u0 / pitch).floor() * pitch;
      u < u1 + pitch;
      u += pitch, k++
    ) {
      final cu = u + pitch * 0.25;
      if (cu > u0 + 1 && cu < u1 - 1) {
        bands.line(wx(cu), wy(cu), z0, wx(cu), wy(cu), z1);
      }
      final pu = u + pitch * 0.72;
      if (pu > u0 + 1 && pu < u1 - 1) {
        pinstripes.line(wx(pu), wy(pu), z0, wx(pu), wy(pu), z1);
      }
    }
    final out = <_StrokeSpec>[];
    if (bands.count > 0) {
      out.add(
        _StrokeSpec(
          bands.path,
          Colors.white.withValues(alpha: 0.15),
          (pitch * 0.42 * pxPerUnit).clamp(0.8, 60.0).toDouble(),
        ),
      );
    }
    if (pinstripes.count > 0) {
      out.add(
        _StrokeSpec(
          pinstripes.path,
          const Color(0xFF6B4E3A).withValues(alpha: 0.10),
          (1.6 * pxPerUnit).clamp(0.6, 3.0).toDouble(),
        ),
      );
    }
    return out;
  }
  if (finish == _WallFinish.wallpaperDots) {
    final pxPerUnit = cam.focal / math.max(depth, _Cam.near);
    const stepU = 34.0;
    const stepZ = 30.0;
    final dots = _StrokeBuilder(cam);
    var row = 0;
    for (var z = (z0 / stepZ).ceil() * stepZ; z < z1 - 2; z += stepZ, row++) {
      final off = row.isEven ? stepU * 0.5 : 0.0;
      for (var u = (u0 / stepU).ceil() * stepU - off; u < u1; u += stepU) {
        if (u < u0 + 3 || u > u1 - 3) continue;
        dots.line(wx(u), wy(u), z, wx(u + 0.02), wy(u), z);
      }
    }
    if (dots.count == 0) return const [];
    return [
      _StrokeSpec(
        dots.path,
        Colors.white.withValues(alpha: 0.20),
        (3.6 * pxPerUnit).clamp(0.7, 16.0).toDouble(),
      ),
    ];
  }
  if (finish == _WallFinish.wallpaperDiamond) {
    final pxPerUnit = cam.focal / math.max(depth, _Cam.near);
    const step = 40.0;
    final lattice = _StrokeBuilder(cam);
    // Lines u = c + z and u = c - z clipped to the wall band.
    for (
      var k = ((u0 - z1) / step).floor();
      k <= ((u1 - z0) / step).ceil();
      k++
    ) {
      final c = k * step;
      final za = math.max(z0, u0 - c);
      final zb = math.min(z1, u1 - c);
      if (zb - za > 2) {
        lattice.line(wx(c + za), wy(c + za), za, wx(c + zb), wy(c + zb), zb);
      }
    }
    for (
      var k = ((u0 + z0) / step).floor();
      k <= ((u1 + z1) / step).ceil();
      k++
    ) {
      final c = k * step;
      final za = math.max(z0, c - u1);
      final zb = math.min(z1, c - u0);
      if (zb - za > 2) {
        lattice.line(wx(c - za), wy(c - za), za, wx(c - zb), wy(c - zb), zb);
      }
    }
    if (lattice.count == 0) return const [];
    return [
      _StrokeSpec(
        lattice.path,
        Colors.white.withValues(alpha: 0.17),
        (1.8 * pxPerUnit).clamp(0.6, 3.0).toDouble(),
      ),
    ];
  }
  switch (finish) {
    case _WallFinish.brick:
      const course = 14.0;
      const brickW = 32.0;
      final zStart = (z0 / course).ceil() * course;
      for (var z = zStart; z < z1 - 0.5; z += course) {
        hLine(z, u0, u1);
      }
      if (!far) {
        var row = (z0 / course).floor();
        for (
          var za = (z0 / course).floor() * course;
          za < z1;
          za += course, row++
        ) {
          final zb = math.min(z1, za + course);
          final top = math.max(z0, za);
          if (zb - top < 2) continue;
          final offset = row.isEven ? 0.0 : brickW / 2;
          var u = (u0 / brickW).ceil() * brickW + offset;
          if (u > u0 + 4) u -= brickW;
          for (; u < u1; u += brickW) {
            if (u <= u0 + 1 || u >= u1 - 1) continue;
            vLine(u, top, zb);
          }
        }
      }
      darkAlpha = 0.15;
    case _WallFinish.siding:
      const step = 11.0;
      final zStart = (z0 / step).ceil() * step;
      for (var z = zStart; z < z1 - 0.5; z += step) {
        hLine(z, u0, u1);
      }
      darkAlpha = 0.10;
      lightAlpha = 0.055;
    case _WallFinish.stone:
      const course = 26.0;
      const blockW = 48.0;
      final zStart = (z0 / course).ceil() * course;
      for (var z = zStart; z < z1 - 0.5; z += course) {
        hLine(z, u0, u1);
      }
      if (!far) {
        var row = (z0 / course).floor();
        for (
          var za = (z0 / course).floor() * course;
          za < z1;
          za += course, row++
        ) {
          final zb = math.min(z1, za + course);
          final top = math.max(z0, za);
          if (zb - top < 2) continue;
          final offset = row.isEven ? 0.0 : blockW / 2;
          var u = (u0 / blockW).ceil() * blockW + offset;
          if (u > u0 + 6) u -= blockW;
          for (; u < u1; u += blockW) {
            if (u <= u0 + 2 || u >= u1 - 2) continue;
            vLine(u, top, zb);
          }
        }
      }
      darkAlpha = 0.16;
      lightAlpha = 0.05;
    case _WallFinish.panels:
      const vStep = 64.0;
      const hStep = 40.0;
      for (var z = (z0 / hStep).ceil() * hStep; z < z1 - 0.5; z += hStep) {
        hLine(z, u0, u1);
      }
      for (var u = (u0 / vStep).ceil() * vStep; u < u1 - 0.5; u += vStep) {
        vLine(u, z0, z1);
      }
      darkAlpha = 0.13;
    case _WallFinish.tile:
      const step = 24.0;
      for (var z = (z0 / step).ceil() * step; z < z1 - 0.5; z += step) {
        hLine(z, u0, u1);
      }
      if (!far) {
        for (var u = (u0 / step).ceil() * step; u < u1 - 0.5; u += step) {
          vLine(u, z0, z1);
        }
      }
      darkAlpha = 0.11;
      lightAlpha = 0.045;
    case _WallFinish.corrugated:
      const step = 12.0;
      for (var u = (u0 / step).ceil() * step; u < u1 - 0.5; u += step) {
        vLine(u, z0, z1);
      }
      darkAlpha = 0.15;
      lightAlpha = 0.055;
    case _WallFinish.concrete:
      const hStep = 62.0;
      const vStep = 130.0;
      for (var z = (z0 / hStep).ceil() * hStep; z < z1 - 0.5; z += hStep) {
        hLine(z, u0, u1);
      }
      for (var u = (u0 / vStep).ceil() * vStep; u < u1 - 0.5; u += vStep) {
        vLine(u, z0, z1);
      }
      darkAlpha = 0.11;
    case _WallFinish.wood:
      const step = 15.0;
      for (var z = (z0 / step).ceil() * step; z < z1 - 0.5; z += step) {
        hLine(z, u0, u1);
      }
      if (!far) {
        var row = (z0 / step).floor();
        for (var za = (z0 / step).floor() * step; za < z1; za += step, row++) {
          final zb = math.min(z1, za + step);
          final top = math.max(z0, za);
          final u =
              (u0 / 90).floorToDouble() * 90 + (row.isEven ? 45.0 : 0.0) + 45;
          if (u > u0 && u < u1) vLine(u, top, zb);
        }
      }
      darkAlpha = 0.12;
    case _WallFinish.plain:
    case _WallFinish.glass:
    case _WallFinish.wallpaperStripes:
    case _WallFinish.wallpaperDots:
    case _WallFinish.wallpaperDiamond:
      return const [];
  }
  if (sb.count == 0) return const [];
  final pxPerUnit = cam.focal / math.max(depth, _Cam.near);
  final width = (1.25 * pxPerUnit).clamp(0.55, 2.0).toDouble();
  final out = <_StrokeSpec>[
    _StrokeSpec(
      sb.path,
      const Color(0xFF10151E).withValues(alpha: darkAlpha),
      width,
    ),
  ];
  if (lightAlpha > 0) {
    // A second, slightly offset light pass gives trim boards/stone edges a
    // subtle bevel highlight.
    final camLight = _StrokeBuilder(cam);
    final path = sb.path;
    // Reuse the same geometry by shifting the canvas path slightly down.
    camLight.path.addPath(path, const Offset(0, 1.0));
    out.add(
      _StrokeSpec(
        camLight.path,
        Colors.white.withValues(alpha: lightAlpha),
        width * 0.75,
      ),
    );
  }
  return out;
}

/// Adds a vertical wall face from height [z0] to [z1] with optional finish
/// pattern, cornice/plinth bands and layered panels. Returns the chunk depth
/// spans so signs and labels can share the wall's sorting order.
List<(double, double, double)> _addWall3(
  List<_Item> items,
  _Frame f,
  _Face face,
  double z0,
  double z1,
  Color color, {
  Color? cornice,
  double corniceH = 8,
  Color? plinth,
  double plinthH = 10,
  List<_Panel> panels = const [],
  _WallFinish finish = _WallFinish.plain,
  double? uStart,
  double? uEnd,
  double chunk = 24,
  double depthBias = 0,
  double? shadeOverride,
  bool wall = true,
}) {
  final len = face.length;
  if (len <= 0.001 || z1 <= z0) return const [];
  final a = (uStart ?? 0.0).clamp(0.0, len).toDouble();
  final b = (uEnd ?? len).clamp(0.0, len).toDouble();
  final span = b - a;
  if (span <= 0.01) return const [];
  final cam = f.cam;
  final ux = (face.bx - face.ax) / len;
  final uy = (face.by - face.ay) / len;
  final shade = shadeOverride ?? _faceShade(face);
  final wallColor = _shaded(color, shade);
  // One fog depth for the whole face keeps haze continuous across the
  // sorting chunks (no visible seams on big walls).
  final faceMid = _faceBase(face, len / 2);
  final fogDepth = f.objectDepth ?? cam.depthOf(faceMid.$1, faceMid.$2);
  final pxPerUnit = cam.focal / math.max(fogDepth, _Cam.near);
  final showFinish = fogDepth < 700;
  final showCornice =
      cornice != null && corniceH > 0 && corniceH * pxPerUnit >= 1.2;
  final showPlinth =
      plinth != null && plinthH > 0 && plinthH * pxPerUnit >= 1.2;
  final chunks = math.max(1, (span / chunk).ceil());
  final spans = <(double, double, double)>[];
  double wx(double u) => face.ax + ux * u;
  double wy(double u) => face.ay + uy * u;
  // Trim bands are batched per face (3 draw items instead of 3 per chunk).
  final corniceQuads = <(List<_P3>, Color)>[];
  final lipQuads = <(List<_P3>, Color)>[];
  final plinthQuads = <(List<_P3>, Color)>[];
  List<_P3> band(double c0, double c1, double za, double zb) => [
    (wx(c0), wy(c0), za),
    (wx(c1), wy(c1), za),
    (wx(c1), wy(c1), zb),
    (wx(c0), wy(c0), zb),
  ];

  for (var i = 0; i < chunks; i++) {
    final c0 = a + span * i / chunks;
    final c1 = a + span * (i + 1) / chunks;
    final e0 = math.max(a, c0 - (i == 0 ? 0.0 : 1.1));
    final e1 = math.min(b, c1 + (i == chunks - 1 ? 0.0 : 1.1));
    final vs = [
      cam.toCam(wx(e0), wy(e0), z0),
      cam.toCam(wx(e1), wy(e1), z0),
      cam.toCam(wx(e1), wy(e1), z1),
      cam.toCam(wx(e0), wy(e0), z1),
    ];
    final chunkDepth = f.objectDepth ?? _polyDepth(vs);
    if (!chunkDepth.isFinite) continue;
    spans.add((c0, c1, chunkDepth));
    if (wall) {
      final strokes = showFinish
          ? _wallFinishStrokes(f, face, e0, e1, z0, z1, finish, fogDepth)
          : const <_StrokeSpec>[];
      final pts = _projectPoly(cam, vs, near: f.near);
      if (pts != null && _onScreen(pts, f.screen)) {
        items.add(
          _PolyItem(
            pts,
            f.fogged(wallColor, fogDepth),
            chunkDepth - depthBias,
            strokes: strokes,
          ),
        );
      }
    }
    if (showCornice) {
      corniceQuads.add((
        band(c0, c1, z1 - corniceH, z1),
        _shaded(cornice, shade),
      ));
      // A thin bright lip under the cornice reads as a beveled overhang.
      if (fogDepth < 1100) {
        lipQuads.add((
          band(
            c0,
            c1,
            z1 - corniceH,
            z1 - corniceH + math.min(2.2, corniceH * 0.35),
          ),
          _tone(_shaded(cornice, shade), 0.25),
        ));
      }
    }
    if (showPlinth) {
      plinthQuads.add((
        band(c0, c1, z0, math.min(z1, z0 + plinthH)),
        _shaded(plinth, shade),
      ));
    }
  }
  if (corniceQuads.isNotEmpty || lipQuads.isNotEmpty || plinthQuads.isNotEmpty) {
    // Use the farthest chunk depth so the face trim still sits behind every
    // object standing in front of the wall.
    var trimDepth = fogDepth;
    for (final s in spans) {
      if (s.$3 > trimDepth) trimDepth = s.$3;
    }
    if (corniceQuads.isNotEmpty) {
      _addPolyBatch(
        items,
        f,
        corniceQuads,
        sortDepth: trimDepth,
        bias: 0.04 + depthBias,
      );
    }
    if (lipQuads.isNotEmpty) {
      _addPolyBatch(
        items,
        f,
        lipQuads,
        sortDepth: trimDepth,
        bias: 0.05 + depthBias,
      );
    }
    if (plinthQuads.isNotEmpty) {
      _addPolyBatch(
        items,
        f,
        plinthQuads,
        sortDepth: trimDepth,
        bias: 0.04 + depthBias,
      );
    }
  }

  if (panels.isNotEmpty) {
    final shade = f.fogged;
    for (final (c0, c1, chunkDepth) in spans) {
      // Collect every panel slice on this wall chunk, then draw them as one
      // layered batch item in ascending bias order. This keeps windows,
      // doors and trim pixel-identical while cutting hundreds of sort items
      // per building down to one.
      final pieces = <(double, Path, Color)>[];
      for (var pi = 0; pi < panels.length; pi++) {
        final p = panels[pi];
        if (p.z + p.h < z0 - 0.5 || p.z > z1 + 0.5) continue;
        // Tiny panels (window mullions, glints, trim lines) vanish at
        // distance; skip them instead of projecting sub-pixel quads.
        if (p.h * pxPerUnit < 1.4 || p.w * pxPerUnit < 1.4) continue;
        final o0 = math.max(p.u, c0);
        final o1 = math.min(p.u + p.w, c1);
        if (o1 <= o0) continue;
        final pz0 = math.max(z0, p.z);
        final pz1 = math.min(z1, p.z + p.h);
        if (pz1 <= pz0) continue;
        final vs = [
          cam.toCam(wx(o0), wy(o0), pz0),
          cam.toCam(wx(o1), wy(o1), pz0),
          cam.toCam(wx(o1), wy(o1), pz1),
          cam.toCam(wx(o0), wy(o0), pz1),
        ];
        final pts = _projectPoly(cam, vs, near: f.near);
        if (pts == null || !_onScreen(pts, f.screen)) continue;
        pieces.add((
          p.bias + depthBias,
          Path()..addPolygon(pts, true),
          shade(p.color, fogDepth),
        ));
      }
      if (pieces.isEmpty) continue;
      // Stable sort by bias so lower layers paint first and trim/mullions
      // stay on top of glass, matching the old per-panel depth ordering.
      final order = List<int>.generate(pieces.length, (i) => i)
        ..sort((a, b) {
          final c = pieces[a].$1.compareTo(pieces[b].$1);
          return c != 0 ? c : a.compareTo(b);
        });
      final maxBias = pieces[order.last].$1;
      final maxDepth = chunkDepth - maxBias;
      if (!maxDepth.isFinite) continue;
      items.add(
        _PathBatchItem(
          [for (final i in order) pieces[i].$2],
          [for (final i in order) pieces[i].$3],
          maxDepth,
        ),
      );
    }
  }
  return spans;
}

/// Which side of an oriented box a panel list / colour applies to.
enum _BoxSide { front, back, left, right }

class _BoxFaces {
  _BoxFaces({
    required this.front,
    required this.back,
    required this.left,
    required this.right,
    required this.top,
  });
  final _Face front;
  final _Face back;
  final _Face left;
  final _Face right;
  final List<_P3> top;

  _Face operator [](_BoxSide side) => switch (side) {
    _BoxSide.front => front,
    _BoxSide.back => back,
    _BoxSide.left => left,
    _BoxSide.right => right,
  };
}

_BoxFaces _orientedBoxFaces(
  _Local l,
  double s0,
  double s1,
  double t0,
  double t1,
  double z1,
) {
  (double, double) xy(double s, double t) => l.xy(s, t);
  final fl = xy(s1, t0);
  final fr = xy(s1, t1);
  final bl = xy(s0, t0);
  final br = xy(s0, t1);
  return _BoxFaces(
    front: _Face(fl.$1, fl.$2, fr.$1, fr.$2, l.fx, l.fy),
    back: _Face(br.$1, br.$2, bl.$1, bl.$2, -l.fx, -l.fy),
    left: _Face(bl.$1, bl.$2, fl.$1, fl.$2, -l.rx, -l.ry),
    right: _Face(fr.$1, fr.$2, br.$1, br.$2, l.rx, l.ry),
    top: [l.p(s0, t0, z1), l.p(s1, t0, z1), l.p(s1, t1, z1), l.p(s0, t1, z1)],
  );
}

/// Draws a general oriented 3D box (vehicles, furniture, steps, signs...).
/// Faces are shaded by orientation, chunks sort on the flat map plane, and
/// optional per-side panels carry windows, doors, lights and other details.
void _addOrientedBox(
  List<_Item> items,
  _Frame f,
  _Local l, {
  required double s0,
  required double s1,
  required double t0,
  required double t1,
  required double z0,
  required double z1,
  required Color color,
  Color? topColor,
  Map<_BoxSide, Color> sideColors = const {},
  Map<_BoxSide, List<_Panel>> panels = const {},
  Color? cornice,
  double corniceH = 4,
  Color? plinth,
  double plinthH = 6,
  _WallFinish finish = _WallFinish.plain,
  double depthBias = 0,
  bool drawTop = true,
  double chunk = 999,
  bool drawSides = true,
}) {
  if (z1 <= z0 || s1 <= s0 || t1 <= t0) return;
  if (drawSides) {
    final faces = _orientedBoxFaces(l, s0, s1, t0, t1, z1);
    for (final side in _BoxSide.values) {
      final face = faces[side];
      if (!face.faces(f.cam)) continue;
      _addWall3(
        items,
        f,
        face,
        z0,
        z1,
        sideColors[side] ?? color,
        cornice: cornice,
        corniceH: corniceH,
        plinth: plinth,
        plinthH: plinthH,
        panels: panels[side] ?? const [],
        finish: finish,
        chunk: chunk,
        depthBias: depthBias,
      );
    }
  }
  if (drawTop && f.cam.eyeZ > z1 + 0.5) {
    final faces = _orientedBoxFaces(l, s0, s1, t0, t1, z1);
    final top =
        topColor ?? Color.lerp(_shaded(color, 1.0), Colors.white, 0.18)!;
    _addWorldPoly(items, f, faces.top, top, bias: 0.02 + depthBias);
  }
  // Underside of a box that hangs above the eye (gate arch beams, gable
  // blocks, awnings). Without it the side faces fail the camera side test
  // while passing beneath and the whole structure vanishes overhead.
  if (drawSides && f.cam.eyeZ < z0 - 0.5) {
    final bottom = Color.lerp(_shaded(color, 1.0), Colors.black, 0.22)!;
    _addWorldPoly(
      items,
      f,
      [l.p(s0, t0, z0), l.p(s0, t1, z0), l.p(s1, t1, z0), l.p(s1, t0, z0)],
      bottom,
      bias: 0.02 + depthBias,
    );
  }
}

/// Convenience wrapper for axis-aligned rectangular blocks (steps, crates,
/// benches, counters...). [rect] is the footprint on the ground plane.
void _addRectBlock(
  List<_Item> items,
  _Frame f,
  Rect rect,
  double z0,
  double z1,
  Color color, {
  Color? topColor,
  Map<_BoxSide, List<_Panel>> panels = const {},
  Color? cornice,
  double corniceH = 4,
  Color? plinth,
  double plinthH = 6,
  _WallFinish finish = _WallFinish.plain,
  double depthBias = 0,
  bool drawTop = true,
}) {
  final l = _Local(rect.center.dx, rect.center.dy, 1, 0);
  _addOrientedBox(
    items,
    f,
    l,
    s0: -rect.width / 2,
    s1: rect.width / 2,
    t0: -rect.height / 2,
    t1: rect.height / 2,
    z0: z0,
    z1: z1,
    color: color,
    topColor: topColor,
    panels: panels,
    cornice: cornice,
    corniceH: corniceH,
    plinth: plinth,
    plinthH: plinthH,
    finish: finish,
    depthBias: depthBias,
    drawTop: drawTop,
  );
}

/// Adds a 3D disc in a vertical plane. [ux], [uy] is the horizontal unit
/// axis through the disc (vehicle forward for wheels, vehicle right for
/// headlights); the second axis is vertical.
void _addDisc3D(
  List<_Item> items,
  _Frame f, {
  required _P3 center,
  required double ux,
  required double uy,
  required double radius,
  required Color color,
  double vScale = 1.0,
  int segments = 14,
  double bias = 0.2,
  double? sortDepth,
  bool fog = true,
  Color? strokeColor,
  double strokeWidth = 0,
}) {
  if (radius <= 0.01) return;
  final cam = f.cam;
  final pts = <_P3>[];
  for (var i = 0; i < segments; i++) {
    final a = i * 2 * math.pi / segments;
    final h = math.cos(a) * radius;
    final v = math.sin(a) * radius * vScale;
    pts.add((center.$1 + ux * h, center.$2 + uy * h, center.$3 + v));
  }
  final vs = [for (final p in pts) cam.toCam(p.$1, p.$2, p.$3)];
  final projected = _projectPoly(cam, vs, near: f.near);
  if (projected == null || !_onScreen(projected, f.screen)) return;
  final depth = sortDepth ?? f.objectDepth ?? _polyDepth(vs);
  if (!depth.isFinite) return;
  final path = Path()..addPolygon(projected, true);
  final itemDepth = depth - bias;
  final _Item item;
  if (strokeColor != null && strokeWidth > 0) {
    item = _StrokeDiscItem(
      path,
      fog ? f.fogged(color, depth) : color,
      itemDepth,
      fog ? f.fogged(strokeColor, depth) : strokeColor,
      strokeWidth,
    );
  } else {
    item = _PolyItem(
      projected,
      fog ? f.fogged(color, depth) : color,
      itemDepth,
    );
  }
  items.add(item);
}

class _StrokeDiscItem implements _Item {
  _StrokeDiscItem(this._path, this.color, this.depth, this.stroke, this.width);
  final Path _path;
  final Color color;
  @override
  final double depth;
  final Color stroke;
  final double width;

  @override
  void paint(Canvas canvas) {
    canvas.drawPath(
      _path,
      _fillPaint
        ..shader = null
        ..color = color,
    );
    canvas.drawPath(
      _path,
      _strokePaint
        ..strokeWidth = width
        ..color = stroke,
    );
  }
}

/// Several filled polygons painted together as one draw item. Used to fold
/// wheels, arch bands, foliage and other repeated small faces into a few
/// canvas draw calls instead of one item per triangle or quad.
class _PathBatchItem implements _Item {
  _PathBatchItem(this.paths, this.colors, this.depth);
  final List<Path> paths;
  final List<Color> colors;
  @override
  final double depth;

  @override
  void paint(Canvas canvas) {
    for (var i = 0; i < paths.length; i++) {
      canvas.drawPath(
        paths[i],
        _fillPaint
          ..shader = null
          ..color = colors[i],
      );
    }
  }
}

/// Projects a list of world polygons and adds the visible ones as a single
/// batched draw item, grouping polygons that share a colour into one path.
void _addPolyBatch(
  List<_Item> items,
  _Frame f,
  List<(List<_P3>, Color)> polys, {
  required double sortDepth,
  double bias = 0,
  bool fog = true,
}) {
  if (polys.isEmpty) return;
  final cam = f.cam;
  final depth = sortDepth - bias;
  if (!depth.isFinite) return;
  final paths = <int, Path>{};
  final colors = <int, Color>{};
  for (final (pts, col) in polys) {
    if (pts.length < 3) continue;
    final vs = [for (final p in pts) cam.toCam(p.$1, p.$2, p.$3)];
    final projected = _projectPoly(cam, vs, near: f.near);
    if (projected == null || !_onScreen(projected, f.screen)) continue;
    final shaded = fog ? f.fogged(col, sortDepth) : col;
    final key = shaded.toARGB32();
    (paths[key] ??= Path()).addPolygon(projected, true);
    colors[key] = shaded;
  }
  if (paths.isEmpty) return;
  final keys = paths.keys.toList(growable: false);
  items.add(
    _PathBatchItem(
      [for (final k in keys) paths[k]!],
      [for (final k in keys) colors[k]!],
      depth,
    ),
  );
}

/// Batches many 3D line segments into one stroked path item.
void _addLineBatch3D(
  List<_Item> items,
  _Frame f,
  List<(_P3, _P3)> segs, {
  required Color color,
  required double widthWorld,
  double minPx = 1.2,
  double maxPx = 9.0,
  required double sortDepth,
  double bias = 0.25,
}) {
  if (segs.isEmpty) return;
  final cam = f.cam;
  final near = f.near;
  final path = Path();
  var count = 0;
  var nearest = double.infinity;
  for (final (p1, p2) in segs) {
    var a = cam.toCam(p1.$1, p1.$2, p1.$3);
    var b = cam.toCam(p2.$1, p2.$2, p2.$3);
    final aIn = a.dep >= near;
    final bIn = b.dep >= near;
    if (!aIn && !bIn) continue;
    if (aIn != bIn) {
      final t = (near - a.dep) / (b.dep - a.dep);
      final c = _V(
        a.lat + (b.lat - a.lat) * t,
        near,
        a.dz + (b.dz - a.dz) * t,
        a.hdep + (b.hdep - a.hdep) * t,
      );
      if (aIn) {
        b = c;
      } else {
        a = c;
      }
    }
    final pa = cam.project(a);
    final pb = cam.project(b);
    if (!pa.dx.isFinite || !pa.dy.isFinite) continue;
    path.moveTo(pa.dx, pa.dy);
    path.lineTo(pb.dx, pb.dy);
    count++;
    if (a.dep < nearest) nearest = a.dep;
    if (b.dep < nearest) nearest = b.dep;
  }
  if (count == 0 || !nearest.isFinite) return;
  final w = (widthWorld * cam.focal / math.max(nearest, near))
      .clamp(minPx, maxPx)
      .toDouble();
  items.add(
    _Line3DItem(
      path,
      _fogPreserveAlpha(f, color, sortDepth),
      w,
      sortDepth - bias,
    ),
  );
}

// ---------------------------------------------------------------------------
// Ground decals and soft shadows
// ---------------------------------------------------------------------------

/// Paints a flat ground polygon directly (before sorted 3D items). Used for
/// lot ground covers, floor patterns and soft shadows.
void _paintGroundPoly(
  Canvas canvas,
  _Frame f,
  List<(double, double)> worldPts,
  Color color, {
  double z = 0.35,
  bool fog = true,
}) {
  if (worldPts.length < 3) return;
  final cam = f.cam;
  final vs = [for (final p in worldPts) cam.toCam(p.$1, p.$2, z)];
  final pts = _projectPoly(cam, vs, near: f.near);
  if (pts == null || !_onScreen(pts, f.screen)) return;
  final depth = _polyDepth(vs);
  if (!depth.isFinite) return;
  canvas.drawPath(
    Path()..addPolygon(pts, true),
    _fillPaint
      ..shader = null
      ..color = fog ? _fogPreserveAlpha(f, color, depth) : color,
  );
}

List<(double, double)> _rectCorners(Rect r) => [
  (r.left, r.top),
  (r.right, r.top),
  (r.right, r.bottom),
  (r.left, r.bottom),
];

void _paintGroundRect(
  Canvas canvas,
  _Frame f,
  Rect r,
  Color color, {
  double z = 0.35,
  bool fog = true,
}) {
  _paintGroundPoly(canvas, f, _rectCorners(r), color, z: z, fog: fog);
}

List<(double, double)> _ellipsePoints(
  double cx,
  double cy,
  double rx,
  double ry, {
  int segments = 28,
}) => [
  for (var i = 0; i < segments; i++)
    (
      cx + rx * math.cos(i * 2 * math.pi / segments),
      cy + ry * math.sin(i * 2 * math.pi / segments),
    ),
];

void _paintGroundEllipse(
  Canvas canvas,
  _Frame f,
  double cx,
  double cy,
  double rx,
  double ry,
  Color color, {
  double z = 0.35,
  int segments = 28,
  bool fog = true,
}) {
  _paintGroundPoly(
    canvas,
    f,
    _ellipsePoints(cx, cy, rx, ry, segments: segments),
    color,
    z: z,
    fog: fog,
  );
}

/// Paints a world-space line lying on the ground/floor plane, clipped at
/// the near plane.
void _paintGroundLine(
  Canvas canvas,
  _Frame f,
  double x1,
  double y1,
  double x2,
  double y2,
  Color color, {
  double widthWorld = 1.2,
  double z = 0.38,
}) {
  final cam = f.cam;
  var a = cam.toCam(x1, y1, z);
  var b = cam.toCam(x2, y2, z);
  final aIn = a.dep >= _Cam.near;
  final bIn = b.dep >= _Cam.near;
  if (!aIn && !bIn) return;
  if (aIn != bIn) {
    final t = (_Cam.near - a.dep) / (b.dep - a.dep);
    final c = _V(
      a.lat + (b.lat - a.lat) * t,
      _Cam.near,
      a.dz + (b.dz - a.dz) * t,
      a.hdep + (b.hdep - a.hdep) * t,
    );
    if (aIn) {
      b = c;
    } else {
      a = c;
    }
  }
  final pa = cam.project(a);
  final pb = cam.project(b);
  if (!pa.dx.isFinite || !pb.dx.isFinite) return;
  final mid = (a.dep + b.dep) * 0.5;
  final w = (widthWorld * cam.focal / math.max(mid, _Cam.near)).clamp(0.5, 3.0);
  canvas.drawLine(
    pa,
    pb,
    _strokePaint
      ..color = _fogPreserveAlpha(f, color, mid)
      ..strokeWidth = w,
  );
}

void _paintRectShadow(
  Canvas canvas,
  _Frame f,
  Rect r, {
  double dx = 0,
  double dy = 0,
  double alpha = 0.22,
}) {
  _paintGroundRect(
    canvas,
    f,
    r.shift(Offset(dx, dy)),
    const Color(0xFF0B111C).withValues(alpha: alpha * 0.55),
  );
  _paintGroundRect(
    canvas,
    f,
    r.shift(Offset(dx * 0.35, dy * 0.35)),
    const Color(0xFF0B111C).withValues(alpha: alpha * 0.35),
  );
  _paintGroundRect(
    canvas,
    f,
    r,
    const Color(0xFF0B111C).withValues(alpha: alpha),
  );
}

void _paintGroundEllipseShadow(
  Canvas canvas,
  _Frame f,
  double cx,
  double cy,
  double rx,
  double ry, {
  double dx = 0,
  double dy = 0,
  double alpha = 0.22,
}) {
  _paintGroundEllipse(
    canvas,
    f,
    cx + dx,
    cy + dy,
    rx,
    ry,
    const Color(0xFF0B111C).withValues(alpha: alpha * 0.65),
  );
  _paintGroundEllipse(
    canvas,
    f,
    cx,
    cy,
    rx * 0.9,
    ry * 0.9,
    const Color(0xFF0B111C).withValues(alpha: alpha),
  );
}

// ---------------------------------------------------------------------------
// Additional 3D primitives: polylines, shaded spheres, sloped planes
// ---------------------------------------------------------------------------

/// World point at distance [u] along [face]'s ground line.
(double, double) _faceBase(_Face face, double u) {
  final len = face.length;
  if (len <= 0.001) return (face.ax, face.ay);
  final t = u / len;
  return (face.ax + (face.bx - face.ax) * t, face.ay + (face.by - face.ay) * t);
}

/// True when the camera eye is on the positive-normal side of the plane
/// through [pts] (Newell's method). Used to skip roof slopes seen from
/// underneath.
bool _planeVisible(_Cam cam, List<_P3> pts) {
  if (pts.length < 3) return true;
  var nx = 0.0, ny = 0.0, nz = 0.0;
  var cx = 0.0, cy = 0.0, cz = 0.0;
  for (var i = 0; i < pts.length; i++) {
    final a = pts[i];
    final b = pts[(i + 1) % pts.length];
    nx += (a.$2 - b.$2) * (a.$3 + b.$3);
    ny += (a.$3 - b.$3) * (a.$1 + b.$1);
    nz += (a.$1 - b.$1) * (a.$2 + b.$2);
    cx += a.$1;
    cy += a.$2;
    cz += a.$3;
  }
  final n = pts.length;
  cx /= n;
  cy /= n;
  cz /= n;
  return nx * (cam.x - cx) + ny * (cam.y - cy) + nz * (cam.eyeZ - cz) > 0;
}

/// Adds a sloped quad/roof plane. [pts] must be wound so their right-hand
/// normal points out of the roof. Returns the painted item (or null).
_PolyItem? _addRoofSlope(
  List<_Item> items,
  _Frame f,
  List<_P3> pts,
  Color color, {
  double bias = 0,
  Color? edge,
  double edgeWidth = 2.4,
  double? sortDepth,
  bool cull = true,
}) {
  if (pts.length < 3) return null;
  if (cull && !_planeVisible(f.cam, pts)) return null;
  final cam = f.cam;
  final vs = [for (final p in pts) cam.toCam(p.$1, p.$2, p.$3)];
  final projected = _projectPoly(cam, vs);
  if (projected == null || !_onScreen(projected, f.screen)) return null;
  final depth = sortDepth ?? f.objectDepth ?? _polyDepth(vs);
  if (!depth.isFinite) return null;
  final strokes = <_StrokeSpec>[];
  if (edge != null) {
    for (var i = 0; i < pts.length; i++) {
      final a = pts[i];
      final b = pts[(i + 1) % pts.length];
      final sb = _StrokeBuilder(cam);
      sb.line(a.$1, a.$2, a.$3, b.$1, b.$2, b.$3);
      if (sb.count > 0) strokes.add(_StrokeSpec(sb.path, edge, edgeWidth));
    }
  }
  final item = _PolyItem(
    projected,
    f.fogged(color, depth),
    depth - bias,
    strokes: strokes,
  );
  items.add(item);
  return item;
}

/// A stroked 3D polyline (bike frames, ferris wheel rims, ladder rails,
/// palm trunks...). One item per segment group so sorting stays sensible.
class _Line3DItem implements _Item {
  _Line3DItem(this.path, this.color, this.width, this.depth);
  final Path path;
  final Color color;
  final double width;
  @override
  final double depth;

  @override
  void paint(Canvas canvas) {
    canvas.drawPath(
      path,
      _strokePaint
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = width
        ..color = color,
    );
  }
}

void _addPolyline3D(
  List<_Item> items,
  _Frame f,
  List<_P3> pts, {
  required Color color,
  double widthWorld = 2.0,
  double minPx = 1.2,
  double maxPx = 9.0,
  double bias = 0.25,
  double? sortDepth,
  bool closed = false,
}) {
  if (pts.length < 2) return;
  final cam = f.cam;
  final near = f.near;
  final path = Path();
  var count = 0;
  var depthSum = 0.0;
  var depthN = 0;
  void seg(_P3 p1, _P3 p2) {
    var a = cam.toCam(p1.$1, p1.$2, p1.$3);
    var b = cam.toCam(p2.$1, p2.$2, p2.$3);
    final aIn = a.dep >= near;
    final bIn = b.dep >= near;
    if (!aIn && !bIn) return;
    if (aIn != bIn) {
      final t = (near - a.dep) / (b.dep - a.dep);
      final c = _V(
        a.lat + (b.lat - a.lat) * t,
        near,
        a.dz + (b.dz - a.dz) * t,
        a.hdep + (b.hdep - a.hdep) * t,
      );
      if (aIn) {
        b = c;
      } else {
        a = c;
      }
    }
    final pa = cam.project(a);
    final pb = cam.project(b);
    if (!pa.dx.isFinite || !pb.dx.isFinite) return;
    path.moveTo(pa.dx, pa.dy);
    path.lineTo(pb.dx, pb.dy);
    depthSum += a.hdep + b.hdep;
    depthN += 2;
    count++;
  }

  for (var i = 0; i < pts.length - 1; i++) {
    seg(pts[i], pts[i + 1]);
  }
  if (closed) seg(pts.last, pts.first);
  if (count == 0 || depthN == 0) return;
  final depth = sortDepth ?? f.objectDepth ?? (depthSum / depthN);
  if (!depth.isFinite) return;
  final mid = pts[pts.length ~/ 2];
  final mc = cam.toCam(mid.$1, mid.$2, mid.$3);
  final w = depthN > 0 && mc.dep > near
      ? (widthWorld * cam.focal / mc.dep).clamp(minPx, maxPx).toDouble()
      : widthWorld;
  items.add(
    _Line3DItem(path, _fogPreserveAlpha(f, color, depth), w, depth - bias),
  );
}

/// A camera-facing shaded sphere centred at a world point. Spheres read as
/// real 3D volumes from every angle because their shading is a lit radial
/// gradient: bright toward the upper-left, dark underside rim.
class _SphereItem implements _Item {
  _SphereItem({
    required this.center,
    required this.radiusPx,
    required this.light,
    required this.mid,
    required this.dark,
    required this.depth,
    this.rim,
    this.highlight = 0.75,
  });

  final Offset center;
  final double radiusPx;
  final Color light;
  final Color mid;
  final Color dark;
  final Color? rim;
  final double highlight;
  @override
  final double depth;

  @override
  void paint(Canvas canvas) {
    final r = radiusPx;
    if (r <= 0.3) return;
    // Draw with a cached unit-circle gradient and a canvas scale so the
    // shader is not rebuilt for every sphere on every frame.
    final shader = _sphereShader(light, mid, dark);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(r, r);
    canvas.drawCircle(Offset.zero, 1.0, _fillPaint..shader = shader);
    canvas.restore();
    if (highlight > 0.01 && r > 2.5) {
      final hr = r * 0.26;
      final hl = _highlightShader((0.42 * highlight * 10).round() / 10);
      canvas.save();
      canvas.translate(center.dx - r * 0.3, center.dy - r * 0.34);
      canvas.scale(hr, hr);
      canvas.drawCircle(Offset.zero, 1.0, _fillPaint..shader = hl);
      canvas.restore();
    }
    final rimColor = rim;
    if (rimColor != null) {
      canvas.drawCircle(
        center,
        r,
        _strokePaint
          ..strokeWidth = (r * 0.07).clamp(0.7, 2.2).toDouble()
          ..color = rimColor,
      );
    }
  }
}

final Map<int, ui.Shader> _sphereShaderCache = {};

ui.Shader _sphereShader(Color light, Color mid, Color dark) {
  final key =
      (light.toARGB32() << 40) ^ (mid.toARGB32() << 20) ^ dark.toARGB32();
  final cached = _sphereShaderCache[key];
  if (cached != null) return cached;
  final shader = RadialGradient(
    center: const Alignment(-0.38, -0.42),
    radius: 1.12,
    colors: [light, mid, dark],
    stops: const [0.0, 0.52, 1.0],
  ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1.0));
  if (_sphereShaderCache.length > 500) _sphereShaderCache.clear();
  _sphereShaderCache[key] = shader;
  return shader;
}

final Map<int, ui.Shader> _highlightShaderCache = {};

ui.Shader _highlightShader(double alpha) {
  final key = (alpha * 100).round();
  final cached = _highlightShaderCache[key];
  if (cached != null) return cached;
  final shader = RadialGradient(
    colors: [
      Colors.white.withValues(alpha: alpha.clamp(0.0, 1.0)),
      Colors.white.withValues(alpha: 0),
    ],
  ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1.0));
  _highlightShaderCache[key] = shader;
  return shader;
}

/// Adds a shaded sphere in world space. Returns true when drawn.
bool _addSphere(
  List<_Item> items,
  _Frame f,
  double wx,
  double wy,
  double wz,
  double radius,
  Color color, {
  double bias = 0.2,
  double? sortDepth,
  Color? rim,
  double highlight = 0.75,
  double minRadiusPx = 0.6,
  bool fog = true,
}) {
  if (radius <= 0.01) return false;
  final cam = f.cam;
  final v = cam.toCam(wx, wy, wz);
  if (v.dep < f.near * 0.5) return false;
  final scale = cam.focal / math.max(v.dep, f.near * 0.5);
  final r = radius * scale;
  if (r < minRadiusPx) return false;
  final c = cam.project(v);
  if (c.dx + r < -4 ||
      c.dx - r > f.screen.width + 4 ||
      c.dy + r < -4 ||
      c.dy - r > f.screen.height + 4) {
    return false;
  }
  final depth = sortDepth ?? f.objectDepth ?? v.hdep;
  if (!depth.isFinite) return false;
  final light = _tone(color, 0.30);
  final dark = _tone(color, -0.42);
  items.add(
    _SphereItem(
      center: c,
      radiusPx: r,
      light: fog ? f.fogged(light, depth) : light,
      mid: fog ? f.fogged(color, depth) : color,
      dark: fog ? f.fogged(dark, depth) : dark,
      rim: rim == null ? null : (fog ? f.fogged(rim, depth) : rim),
      highlight: highlight,
      depth: depth - bias,
    ),
  );
  return true;
}

final Map<int, ui.Shader> _glowShaderCache = {};

/// Soft additive light halo at a world point (lamp heads, traffic lights).
class _GlowItem implements _Item {
  _GlowItem(this.center, this.radiusPx, this.color, this.depth);
  final Offset center;
  final double radiusPx;
  final Color color;
  @override
  final double depth;

  @override
  void paint(Canvas canvas) {
    final r = radiusPx;
    if (r <= 0.2) return;
    final key = color.toARGB32();
    var shader = _glowShaderCache[key];
    if (shader == null) {
      shader = RadialGradient(
        colors: [color, color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1.0));
      if (_glowShaderCache.length > 200) _glowShaderCache.clear();
      _glowShaderCache[key] = shader;
    }
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(r, r);
    canvas.drawCircle(Offset.zero, 1.0, _fillPaint..shader = shader);
    canvas.restore();
  }
}

void _addGlow(
  List<_Item> items,
  _Frame f,
  double wx,
  double wy,
  double wz,
  double radius,
  Color color, {
  double bias = 0.6,
  double? sortDepth,
}) {
  final cam = f.cam;
  final v = cam.toCam(wx, wy, wz);
  if (v.dep < f.near) return;
  final c = cam.project(v);
  final r = radius * cam.focal / v.dep;
  if (r < 0.4) return;
  if (c.dx + r < 0 ||
      c.dx - r > f.screen.width ||
      c.dy + r < 0 ||
      c.dy - r > f.screen.height) {
    return;
  }
  final depth = sortDepth ?? f.objectDepth ?? v.hdep;
  if (!depth.isFinite) return;
  items.add(_GlowItem(c, r, color, depth - bias));
}
