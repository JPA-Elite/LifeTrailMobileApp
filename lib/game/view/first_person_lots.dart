part of 'first_person_view.dart';

// ---------------------------------------------------------------------------
// Open-air lots: park, plaza, beach, fishing area, amusement park
// ---------------------------------------------------------------------------

/// Faceted 3D cylinder (pools, fountain basins, kiosks, carousel decks).
void _addCylinder(
  List<_Item> items,
  _Frame f, {
  required double cx,
  required double cy,
  required double radius,
  required double z0,
  required double z1,
  required Color color,
  Color? topColor,
  double radiusTop = -1,
  int segments = 16,
  double bias = 0,
  bool drawTop = true,
}) {
  if (z1 <= z0 || radius <= 0.01) return;
  final rt = radiusTop < 0 ? radius : radiusTop;
  final cam = f.cam;
  final dist = math.sqrt(
    (cx - cam.x) * (cx - cam.x) + (cy - cam.y) * (cy - cam.y),
  );
  final segs = dist < 500
      ? segments
      : (dist < 1200
            ? math.max(8, segments * 2 ~/ 3)
            : math.max(6, segments ~/ 2));
  const shadeLevels = [0.68, 0.79, 0.89, 0.97];
  final polys = <(List<_P3>, Color)>[];
  for (var i = 0; i < segs; i++) {
    final a0 = i * 2 * math.pi / segs;
    final a1 = (i + 1) * 2 * math.pi / segs;
    final am = (a0 + a1) / 2;
    final nx = math.cos(am);
    final ny = math.sin(am);
    // Backface cull: only draw sides facing the camera.
    if ((cam.x - cx) * nx + (cam.y - cy) * ny <= 0) continue;
    final p0 = (cx + math.cos(a0) * radius, cy + math.sin(a0) * radius);
    final p1 = (cx + math.cos(a1) * radius, cy + math.sin(a1) * radius);
    final q0 = (cx + math.cos(a0) * rt, cy + math.sin(a0) * rt);
    final q1 = (cx + math.cos(a1) * rt, cy + math.sin(a1) * rt);
    final shade = (0.76 + 0.16 * ny + 0.08 * nx).clamp(0.62, 1.0);
    final bin = (((shade - 0.62) / 0.38) * 3).round().clamp(0, 3);
    final c = _shaded(color, shadeLevels[bin]);
    polys.add((
      [
        (p0.$1, p0.$2, z0),
        (p1.$1, p1.$2, z0),
        (q1.$1, q1.$2, z1),
        (q0.$1, q0.$2, z1),
      ],
      c,
    ));
  }
  if (polys.isNotEmpty) {
    _addPolyBatch(items, f, polys, sortDepth: cam.depthOf(cx, cy), bias: bias);
  }
  if (drawTop && cam.eyeZ > z1 + 0.5) {
    final top =
        topColor ?? Color.lerp(_shaded(color, 1.0), Colors.white, 0.16)!;
    final pts = [
      for (var i = 0; i < segments; i++)
        (
          cx + math.cos(i * 2 * math.pi / segments) * rt,
          cy + math.sin(i * 2 * math.pi / segments) * rt,
          z1,
        ),
    ];
    _addWorldPoly(
      items,
      f,
      pts,
      _shaded(top, 1.0),
      sortDepth: cam.depthOf(cx, cy),
      bias: bias + 0.02,
    );
  }
}

/// Horizontal flat ring/ellipse (water surface, fountain bowl, rugs on ground).
void _addGroundDisc(
  List<_Item> items,
  _Frame f, {
  required double cx,
  required double cy,
  required double radius,
  required double z,
  required Color color,
  int segments = 24,
  double bias = 0.1,
  double squashY = 1.0,
}) {
  if (f.cam.eyeZ <= z + 0.2) return;
  _addWorldPoly(
    items,
    f,
    [
      for (var i = 0; i < segments; i++)
        (
          cx + math.cos(i * 2 * math.pi / segments) * radius,
          cy + math.sin(i * 2 * math.pi / segments) * radius * squashY,
          z,
        ),
    ],
    color,
    sortDepth: f.cam.depthOf(cx, cy),
    bias: bias,
  );
}

void _addLotLamp(
  List<_Item> items,
  _Frame f,
  double x,
  double y, {
  double height = 138,
}) {
  const post = Color(0xFF2B3138);
  const postLight = Color(0xFF48525C);
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(x, y), width: 10, height: 10),
    0,
    16,
    postLight,
    topColor: _tone(postLight, 0.18),
    plinth: _tone(post, -0.2),
    plinthH: 4,
  );
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(x, y), width: 5, height: 5),
    16,
    height,
    post,
    topColor: postLight,
    drawTop: false,
  );
  final lit = f.lampsOn;
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(x, y), width: 14, height: 14),
    height,
    height + 5,
    post,
    topColor: postLight,
    cornice: postLight,
    corniceH: 2,
  );
  final glass = lit ? const Color(0xFFFFE7A4) : const Color(0xFFF2F4F0);
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(x, y), width: 11, height: 11),
    height + 5,
    height + 19,
    glass,
    topColor: const Color(0xFFFFF5D6),
    drawTop: false,
  );
  _addSphere(
    items,
    f,
    x,
    y,
    height + 24,
    7,
    lit ? const Color(0xFFFFE08A) : const Color(0xFFF7F8F4),
    bias: 0.4,
    highlight: 0.8,
  );
  if (lit) {
    _addGlow(
      items,
      f,
      x,
      y,
      height + 12,
      74,
      const Color(0xFFFFD98A).withValues(alpha: 0.42),
      bias: 0.8,
    );
  }
}

/// A standalone park bench facing (fx, fy) (direction a sitter looks).
void _addLotBench(
  List<_Item> items,
  _Frame f,
  double x,
  double y,
  double fx,
  double fy, {
  double width = 84,
}) {
  final l = _Local(x, y, fx, fy);
  // Local frame: s = facing direction, t = right, so bench length is along t.
  final wood = const Color(0xFF9B6B3E);
  final woodLight = const Color(0xFFB8824F);
  final metal = const Color(0xFF2E3238);
  const depth = 26.0;
  const zSeat = 22.0;
  void slab(
    double s0,
    double s1,
    double t0,
    double t1,
    double z0,
    double z1,
    Color c, {
    Color? top,
    bool drawTop = true,
  }) {
    _addOrientedBox(
      items,
      f,
      l,
      s0: s0,
      s1: s1,
      t0: t0,
      t1: t1,
      z0: z0,
      z1: z1,
      color: c,
      topColor: top ?? _tone(c, 0.18),
      plinth: _tone(c, -0.28),
      plinthH: 1.6,
      drawTop: drawTop,
    );
  }

  for (var i = 0; i < 3; i++) {
    final s = depth * 0.36 - i * (depth / 3.4);
    slab(
      s - depth / 8,
      s + depth / 8,
      -width / 2,
      width / 2,
      zSeat - 3,
      zSeat,
      i == 1 ? woodLight : wood,
    );
  }
  for (var i = 0; i < 3; i++) {
    final z = zSeat + 9 + i * 9.0;
    final s = -depth * 0.46 - i * 2.0;
    slab(s - 3.0, s + 3.0, -width / 2, width / 2, z, z + 6.5, wood);
  }
  for (final sx in const [-1.0, 1.0]) {
    final t = sx * (width / 2 - 9);
    slab(-depth * 0.42 + 2, depth * 0.44 - 2, t - 3, t + 3, 0, 3.5, metal);
    slab(
      depth * 0.34,
      depth * 0.34 + 4,
      t - 2.4,
      t + 2.4,
      0,
      zSeat,
      metal,
      drawTop: false,
    );
    slab(
      -depth * 0.44 - 3,
      -depth * 0.44 + 3,
      t - 2.4,
      t + 2.4,
      0,
      zSeat + 36,
      metal,
    );
    slab(
      -depth * 0.44 - 2,
      depth * 0.36,
      t - 3.4,
      t + 3.4,
      zSeat + 14,
      zSeat + 18,
      metal,
    );
  }
}

void _addFlowerPatch(
  List<_Item> items,
  _Frame f,
  double x,
  double y,
  double radius,
  int seed,
) {
  final rnd = math.Random(seed);
  const petals = [
    Color(0xFFE85D75),
    Color(0xFFF2C94C),
    Color(0xFFF7F1E8),
    Color(0xFFB57EDC),
    Color(0xFFF08A4B),
    Color(0xFFE85D75),
  ];
  final cam = f.cam;
  final dist = math.sqrt((x - cam.x) * (x - cam.x) + (y - cam.y) * (y - cam.y));
  // Low leafy mound.
  _addCylinder(
    items,
    f,
    cx: x,
    cy: y,
    radius: radius * 0.85,
    z0: 0,
    z1: 7,
    color: const Color(0xFF4F7F45),
    topColor: const Color(0xFF5E8F50),
    segments: dist < 600 ? 10 : 7,
  );
  final petalsCount = dist < 500 ? 10 : (dist < 900 ? 5 : 0);
  for (var i = 0; i < petalsCount; i++) {
    final a = rnd.nextDouble() * math.pi * 2;
    final rr = math.sqrt(rnd.nextDouble()) * radius * 0.8;
    final fx = x + math.cos(a) * rr;
    final fy = y + math.sin(a) * rr;
    final fz = 9 + rnd.nextDouble() * 8;
    final c = petals[rnd.nextInt(petals.length)];
    _addSphere(
      items,
      f,
      fx,
      fy,
      fz,
      radius * 0.11,
      c,
      bias: 0.2 + i * 0.003,
      highlight: 0.6,
      rim: _tone(c, -0.24),
    );
  }
  // A couple of taller blossom clumps.
  if (dist < 650) {
    for (var i = 0; i < 2; i++) {
      final a = rnd.nextDouble() * math.pi * 2;
      final fx = x + math.cos(a) * radius * 0.45;
      final fy = y + math.sin(a) * radius * 0.45;
      _addSphere(
        items,
        f,
        fx,
        fy,
        14,
        radius * 0.2,
        const Color(0xFF4C8C44),
        bias: 0.14,
        highlight: 0.4,
      );
    }
  }
}

void _addPalmTree(
  List<_Item> items,
  _Frame f,
  double x,
  double y,
  double size,
  int seed,
) {
  final k = (size / 128.0).clamp(0.75, 1.2);
  final height = 128.0 * k;
  final rnd = math.Random(seed);
  final cam = f.cam;
  final dist = math.sqrt((x - cam.x) * (x - cam.x) + (y - cam.y) * (y - cam.y));
  // Curved trunk built from stacked tapered segments.
  final segs = dist < 600 ? 7 : 5;
  final treeDepth = cam.depthOf(x, y);
  final trunkPolys = <(List<_P3>, Color)>[];
  var tx = x;
  var ty = y;
  final lean = (rnd.nextDouble() - 0.5) * 34 * k;
  for (var i = 0; i < segs; i++) {
    final t0 = i / segs;
    final t1 = (i + 1) / segs;
    final nx = x + lean * t1 * t1;
    final ny = y + lean * 0.3 * t1 * t1;
    final z0 = height * t0;
    final z1 = height * t1;
    final w0 = (13 - i * 1.1) * k;
    final w1 = (13 - (i + 1) * 1.1) * k;
    final c = Color.lerp(const Color(0xFF8A6542), const Color(0xFF6B4A2C), t0)!;
    // Draw as a short segment between offsets.
    final mx = (tx + nx) / 2;
    final my = (ty + ny) / 2;
    final segLen = math.sqrt(
      (nx - tx) * (nx - tx) + (ny - ty) * (ny - ty) + (z1 - z0) * (z1 - z0),
    );
    if (segLen < 0.01) continue;
    final ux = (nx - tx) / segLen;
    final uy = (ny - ty) / segLen;
    final uz = (z1 - z0) / segLen;
    // Two perpendicular quads through the segment axis (a cross of leaves).
    for (final axis in const [(1.0, 0.0), (0.0, 1.0)]) {
      final ax = axis.$1;
      final ay = axis.$2;
      // Side vector perpendicular to the trunk axis approximately.
      final sx = ax * w0;
      final sy = ay * w0;
      final pts = [
        (tx - sx, ty - sy, z0),
        (
          nx - sx * (w1 / math.max(w0, 0.01)),
          ny - sy * (w1 / math.max(w0, 0.01)),
          z1,
        ),
        (
          nx + sx * (w1 / math.max(w0, 0.01)),
          ny + sy * (w1 / math.max(w0, 0.01)),
          z1,
        ),
        (tx + sx, ty + sy, z0),
      ];
      trunkPolys.add((pts, i.isEven ? c : _tone(c, -0.12)));
      assert(mx.isFinite && my.isFinite);
    }
    assert(ux.isFinite && uy.isFinite && uz.isFinite);
    tx = nx;
    ty = ny;
  }
  _addPolyBatch(items, f, trunkPolys, sortDepth: treeDepth, bias: 0.1);
  // Ring of notches at the trunk top.
  _addSphere(
    items,
    f,
    tx,
    ty,
    height,
    9 * k,
    const Color(0xFF7A5A34),
    bias: 0.2,
    highlight: 0.4,
  );
  // Fronds arching out and drooping down. Leaflets are batched into one
  // item so a palm costs a few draw calls instead of a hundred.
  final fronds = dist < 650 ? 9 : 7;
  final showLeaflets = dist < 1300;
  final leafPolys = <(List<_P3>, Color)>[];
  for (var i = 0; i < fronds; i++) {
    final a = i * 2 * math.pi / fronds + rnd.nextDouble() * 0.3;
    final reach = (58 + rnd.nextDouble() * 16) * k;
    final rise = (26 + rnd.nextDouble() * 12) * k;
    final dx = math.cos(a);
    final dy = math.sin(a);
    final droop = 44 * k + rnd.nextDouble() * 12;
    final pts = <_P3>[];
    final steps = dist < 650 ? 6 : 4;
    for (var s = 0; s <= steps; s++) {
      final t = s / steps;
      final r = reach * t;
      final z = height + rise * math.sin(t * math.pi * 0.72) - droop * t * t;
      pts.add((tx + dx * r, ty + dy * r, z));
    }
    final baseColor = _foliageTone(seed + i * 2, 0.06 + (i % 3) * 0.04);
    _addPolyline3D(
      items,
      f,
      pts,
      color: baseColor,
      widthWorld: 12 * k,
      minPx: 1.8,
      maxPx: 18,
      sortDepth: treeDepth,
      bias: 0.24,
    );
    if (!showLeaflets) continue;
    // Leaflets along the frond.
    for (var s = 1; s <= steps; s++) {
      final p = pts[s];
      final prev = pts[s - 1];
      final dirx = p.$1 - prev.$1;
      final diry = p.$2 - prev.$2;
      final dl = math.sqrt(dirx * dirx + diry * diry);
      if (dl < 0.001) continue;
      final px = -diry / dl;
      final py = dirx / dl;
      final leaf = 13 * k * (1 - s / (steps + 2.2));
      final tipL = (p.$1 + px * leaf, p.$2 + py * leaf, p.$3 - 8 * k);
      final tipR = (p.$1 - px * leaf, p.$2 - py * leaf, p.$3 - 8 * k);
      leafPolys.add(([prev, tipL, p], _tone(baseColor, 0.08)));
      leafPolys.add(([prev, p, tipR], _tone(baseColor, -0.12)));
    }
  }
  if (leafPolys.isNotEmpty) {
    _addPolyBatch(items, f, leafPolys, sortDepth: treeDepth, bias: 0.26);
  }
  // Coconuts under the crown.
  for (var i = 0; i < 3; i++) {
    final a = i * 2.1 + seed * 0.17;
    _addSphere(
      items,
      f,
      tx + math.cos(a) * 9 * k,
      ty + math.sin(a) * 9 * k,
      height - 9 * k,
      6 * k,
      const Color(0xFF6A4B2A),
      bias: 0.32,
      highlight: 0.4,
    );
  }
}

// ---------------------------------------------------------------------------
// Ground covers
// ---------------------------------------------------------------------------

void _paintOpenLotGround(Canvas canvas, _Frame f, LocationModel loc) {
  final r = Rect.fromLTWH(loc.x, loc.y, loc.w, loc.h);
  final inset = r.deflate(2);
  final cx = r.center.dx;
  final cy = r.center.dy;
  switch (loc.id) {
    case 'park':
      // Mown lawn.
      _paintGroundRect(canvas, f, inset, const Color(0xFF6FA856));
      _paintGroundEllipse(
        canvas,
        f,
        cx,
        cy - 12,
        r.width * 0.30,
        r.height * 0.30,
        const Color(0xFF79B45E),
      );
      // Gravel paths: entrance to the central ring and a crossing walk.
      final path = const Color(0xFFD8C39B);
      _paintGroundPoly(canvas, f, [
        (cx - 30, r.bottom - 2),
        (cx + 30, r.bottom - 2),
        (cx + 24, cy + 10),
        (cx - 24, cy + 10),
      ], path);
      _paintGroundPoly(
        canvas,
        f,
        [
          (r.left + 34, cy - 22),
          (r.left + 34, cy + 18),
          (r.right - 34, cy + 18),
          (r.right - 34, cy - 22),
        ],
        _tone(path, -0.04),
        z: 0.36,
      );
      _paintGroundEllipse(canvas, f, cx, cy - 18, 98, 78, path, z: 0.38);
      _paintGroundEllipse(
        canvas,
        f,
        cx,
        cy - 18,
        80,
        62,
        const Color(0xFFCDB58B),
        z: 0.39,
      );
      // Flower beds near the path.
      for (final (fx, fy) in [
        (cx - 148, r.bottom - 62),
        (cx + 148, r.bottom - 62),
        (cx - 132, cy - 58),
        (cx + 132, cy - 58),
      ]) {
        _paintGroundEllipse(
          canvas,
          f,
          fx,
          fy,
          26,
          18,
          const Color(0xFF7A5A3C),
          z: 0.4,
        );
        _paintGroundEllipse(
          canvas,
          f,
          fx,
          fy,
          21,
          14,
          const Color(0xFF5C9146),
          z: 0.41,
        );
      }
      // Pond in the north-west corner.
      _paintGroundEllipse(
        canvas,
        f,
        r.left + 112,
        r.top + 74,
        66,
        44,
        const Color(0xFFB9A77F),
        z: 0.42,
      );
      _paintGroundEllipse(
        canvas,
        f,
        r.left + 112,
        r.top + 74,
        60,
        39,
        const Color(0xFF4E97C4),
        z: 0.43,
      );
      _paintGroundEllipse(
        canvas,
        f,
        r.left + 104,
        r.top + 69,
        42,
        25,
        const Color(0xFF67AFD8),
        z: 0.44,
      );
    case 'plaza':
      // Warm stone pavers with a radial pattern around the fountain.
      _paintGroundRect(canvas, f, inset, const Color(0xFFD9CCB2));
      final tile = const Color(0xFFC5B596);
      for (var x = inset.left + 24; x < inset.right; x += 34) {
        _paintGroundLine(
          canvas,
          f,
          x,
          inset.top,
          x,
          inset.bottom,
          tile,
          widthWorld: 1.4,
        );
      }
      for (var y = inset.top + 24; y < inset.bottom; y += 34) {
        _paintGroundLine(
          canvas,
          f,
          inset.left,
          y,
          inset.right,
          y,
          tile,
          widthWorld: 1.4,
        );
      }
      _paintGroundEllipse(
        canvas,
        f,
        cx,
        cy + 18,
        122,
        98,
        const Color(0xFFB9A583),
        z: 0.41,
      );
      _paintGroundEllipse(
        canvas,
        f,
        cx,
        cy + 18,
        108,
        86,
        const Color(0xFFE4D8C0),
        z: 0.42,
      );
      // Flower beds at the four corners and two near the entrance.
      for (final (fx, fy) in [
        (r.left + 158, r.top + 74),
        (r.right - 158, r.top + 74),
        (r.left + 160, r.bottom - 66),
        (r.right - 160, r.bottom - 66),
        (cx - 88, r.top + 46),
        (cx + 88, r.top + 46),
      ]) {
        _paintGroundEllipse(
          canvas,
          f,
          fx,
          fy,
          30,
          20,
          const Color(0xFF8B6C49),
          z: 0.4,
        );
        _paintGroundEllipse(
          canvas,
          f,
          fx,
          fy,
          25,
          16,
          const Color(0xFF5F994C),
          z: 0.41,
        );
      }
    case 'beach':
      // Sand.
      _paintGroundRect(canvas, f, inset, const Color(0xFFEED9A2));
      final sandLight = const Color(0xFFF6E7BD);
      for (var i = 0; i < 7; i++) {
        final yy = inset.top + 70 + i * 30.0;
        _paintGroundEllipse(
          canvas,
          f,
          inset.left + 60 + (i % 3) * 150,
          yy,
          110,
          8,
          sandLight,
          z: 0.37,
        );
      }
      // Boardwalk along the entrance edge.
      const boardH = 56.0;
      final board = Rect.fromLTWH(inset.left, r.top, inset.width, boardH);
      _paintGroundRect(canvas, f, board, const Color(0xFFB58A5A), z: 0.42);
      for (var x = board.left + 12; x < board.right; x += 18) {
        _paintGroundLine(
          canvas,
          f,
          x,
          board.top,
          x,
          board.bottom,
          const Color(0xFF8F6A42),
          widthWorld: 1.3,
          z: 0.43,
        );
      }
      _paintGroundLine(
        canvas,
        f,
        board.left,
        board.bottom,
        board.right,
        board.bottom,
        const Color(0xFF7B5A37),
        widthWorld: 3,
        z: 0.44,
      );
      // Sea across the far (south) third, with a wavy shoreline.
      final shoreY = r.top + 190.0;
      _paintGroundPoly(
        canvas,
        f,
        [
          for (var i = 0; i <= 12; i++)
            (r.left + r.width * i / 12, shoreY + math.sin(i * 1.4) * 7),
          (r.right, r.bottom),
          (r.left, r.bottom),
        ],
        const Color(0xFF4FA9D6),
        z: 0.45,
      );
      _paintGroundPoly(
        canvas,
        f,
        [
          for (var i = 0; i <= 12; i++)
            (
              r.left + r.width * i / 12,
              shoreY + 26 + math.sin(i * 1.2 + 1) * 8,
            ),
          (r.right, r.bottom),
          (r.left, r.bottom),
        ],
        const Color(0xFF3E90C2),
        z: 0.46,
      );
      // Foam along the waterline.
      for (var i = 0; i < 11; i++) {
        final x0 = r.left + 14 + i * (r.width - 28) / 11;
        _paintGroundLine(
          canvas,
          f,
          x0,
          shoreY + 3 + math.sin(i * 1.4) * 7,
          x0 + (r.width - 28) / 11 - 6,
          shoreY + 3 + math.sin((i + 1) * 1.4) * 7,
          const Color(0xFFF4FAFB),
          widthWorld: 4,
          z: 0.47,
        );
      }
      // A sandcastle near the boardwalk.
      _paintGroundEllipse(
        canvas,
        f,
        r.right - 78,
        r.top + 104,
        24,
        16,
        const Color(0xFFD9BF88),
        z: 0.47,
      );
    case 'fishing':
      // Pond water.
      _paintGroundRect(canvas, f, inset, const Color(0xFF4E8FBF));
      _paintGroundEllipse(
        canvas,
        f,
        cx,
        cy + 30,
        r.width * 0.36,
        r.height * 0.30,
        const Color(0xFF5CA1D0),
        z: 0.38,
      );
      // Ripples.
      for (var i = 0; i < 6; i++) {
        final yy = r.top + 120 + i * 26.0;
        _paintGroundEllipse(
          canvas,
          f,
          inset.left + 80 + (i % 2) * 220,
          yy,
          44,
          5,
          const Color(0xFF7DB8DE),
          z: 0.39,
        );
      }
      // Grassy banks along the top corners and sides.
      final bank = const Color(0xFF639C52);
      _paintGroundPoly(
        canvas,
        f,
        [
          (inset.left, inset.top),
          (cx - 46, inset.top),
          (cx - 86, r.top + 74),
          (inset.left + 40, r.top + 96),
          (inset.left, r.top + 120),
        ],
        bank,
        z: 0.4,
      );
      _paintGroundPoly(
        canvas,
        f,
        [
          (inset.right, inset.top),
          (cx + 46, inset.top),
          (cx + 86, r.top + 74),
          (inset.right - 44, r.top + 96),
          (inset.right, r.top + 120),
        ],
        bank,
        z: 0.4,
      );
      // Wooden deck along the top edge and the pier reaching into the pond.
      final deck = const Color(0xFFB58A5A);
      final deckDark = const Color(0xFF8F6A42);
      _paintGroundRect(
        canvas,
        f,
        Rect.fromLTWH(inset.left, inset.top, inset.width, 50),
        deck,
        z: 0.42,
      );
      _paintGroundRect(
        canvas,
        f,
        Rect.fromLTWH(cx - 32, r.top + 50, 64, 230),
        deck,
        z: 0.42,
      );
      _paintGroundRect(
        canvas,
        f,
        Rect.fromLTWH(cx - 82, r.top + 248, 164, 58),
        deck,
        z: 0.42,
      );
      for (var y = inset.top + 8; y < inset.top + 50; y += 14) {
        _paintGroundLine(
          canvas,
          f,
          inset.left,
          y,
          inset.right,
          y,
          deckDark,
          widthWorld: 1.2,
          z: 0.43,
        );
      }
      for (var y = r.top + 54; y < r.top + 306; y += 13) {
        final wide = y >= r.top + 248;
        _paintGroundLine(
          canvas,
          f,
          wide ? cx - 82 : cx - 32,
          y,
          wide ? cx + 82 : cx + 32,
          y,
          deckDark,
          widthWorld: 1.2,
          z: 0.43,
        );
      }
      for (var i = 0; i < 4; i++) {
        _paintGroundLine(
          canvas,
          f,
          cx - 82,
          r.top + 252 + i * 18.0,
          cx + 82,
          r.top + 252 + i * 18.0,
          deckDark,
          widthWorld: 1.2,
          z: 0.43,
        );
      }
    case 'amusement':
      // Paved fairground.
      _paintGroundRect(canvas, f, inset, const Color(0xFFE7D3AA));
      final stripe = const Color(0xFFD9BF8E);
      _paintGroundEllipse(canvas, f, cx, cy + 20, 130, 104, stripe, z: 0.37);
      _paintGroundEllipse(
        canvas,
        f,
        cx,
        cy + 20,
        112,
        90,
        const Color(0xFFF0E2C2),
        z: 0.38,
      );
      // Rainbow path from the entrance.
      const ribbon = [
        Color(0xFFE45858),
        Color(0xFFF29E4C),
        Color(0xFFF7D154),
        Color(0xFF6BBF59),
        Color(0xFF4D96D8),
      ];
      for (var i = 0; i < ribbon.length; i++) {
        final x0 = cx - 54 + i * 22.0;
        _paintGroundPoly(
          canvas,
          f,
          [
            (x0, r.top + 2),
            (x0 + 21, r.top + 2),
            (cx + (i - 2) * 30 + 21, cy - 14),
            (cx + (i - 2) * 30, cy - 14),
          ],
          ribbon[i],
          z: 0.4,
        );
      }
      // Round pads under the big rides.
      _paintGroundEllipse(
        canvas,
        f,
        r.left + 410,
        cy - 6,
        96,
        74,
        const Color(0xFFCDB98F),
        z: 0.39,
      );
      _paintGroundEllipse(
        canvas,
        f,
        r.left + 190,
        cy + 24,
        84,
        64,
        const Color(0xFFCDB98F),
        z: 0.39,
      );
      // Candy-striped tent pads.
      for (final (tx, ty) in [
        (r.left + 286, r.top + 82),
        (r.left + 490, r.bottom - 58),
      ]) {
        _paintGroundEllipse(
          canvas,
          f,
          tx,
          ty,
          44,
          32,
          const Color(0xFFD8B88A),
          z: 0.4,
        );
      }
  }
}

// ---------------------------------------------------------------------------
// Ground shadows under everything solid in the town
// ---------------------------------------------------------------------------

void _paintTownShadows(Canvas canvas, _Frame f, TownWorld town) {
  for (final b in town.buildings) {
    final loc = b.location;
    final rect = Rect.fromLTWH(loc.x, loc.y, loc.w, loc.h);
    if (_isOpenLot(loc.id)) {
      continue;
    }
    final shadowRadius = math.sqrt(loc.w * loc.w + loc.h * loc.h) * 0.5 + 50;
    if (!_inView(
      f,
      rect.center.dx,
      rect.center.dy,
      shadowRadius,
      maxDistance: 2400,
    )) {
      continue;
    }
    // Cast shadow toward the north-west, plus a tight contact shadow at
    // the base of the walls.
    _paintRectShadow(canvas, f, rect.inflate(5), dx: -30, dy: -24, alpha: 0.26);
    _paintRectShadow(canvas, f, rect.deflate(3), dx: 0, dy: 0, alpha: 0.22);
  }
  // Trees and hedges: soft canopy ellipses.
  for (final prop in town.streetProps) {
    final d = prop.decoration;
    if (!_inView(
      f,
      d.x,
      d.y,
      math.max(36.0, d.size * 0.5),
      maxDistance: 2300,
    )) {
      continue;
    }
    switch (d.kind) {
      case 'tree':
        final r = d.size * 0.36;
        _paintGroundEllipseShadow(
          canvas,
          f,
          d.x,
          d.y,
          r,
          r * 0.82,
          dx: -16,
          dy: -12,
          alpha: 0.24,
        );
      case 'bench':
        _paintRectShadow(
          canvas,
          f,
          Rect.fromCenter(center: Offset(d.x, d.y), width: d.size, height: 26),
          dx: -5,
          dy: -4,
          alpha: 0.2,
        );
      case 'lamp':
        _paintRectShadow(
          canvas,
          f,
          Rect.fromCenter(center: Offset(d.x, d.y), width: 14, height: 14),
          dx: -3,
          dy: -3,
          alpha: 0.2,
        );
      case 'hydrant':
        _paintGroundEllipseShadow(
          canvas,
          f,
          d.x,
          d.y,
          13,
          9,
          dx: -4,
          dy: -3,
          alpha: 0.22,
        );
      case 'bush':
        final r = d.size * 0.34;
        _paintGroundEllipseShadow(
          canvas,
          f,
          d.x,
          d.y,
          r,
          r * 0.7,
          dx: -10,
          dy: -8,
          alpha: 0.2,
        );
      case 'flowers':
        _paintGroundEllipseShadow(
          canvas,
          f,
          d.x,
          d.y,
          d.size * 0.32,
          d.size * 0.24,
          dx: -4,
          dy: -3,
          alpha: 0.14,
        );
    }
  }
  for (final bin in town.trashBins) {
    final d = bin.decoration;
    if (!_inView(f, d.x, d.y, 30, maxDistance: 1500)) continue;
    _paintRectShadow(
      canvas,
      f,
      Rect.fromCenter(center: Offset(d.x, d.y), width: 36, height: 28),
      dx: -6,
      dy: -5,
      alpha: 0.2,
    );
  }
  for (final atm in town.children.whereType<AtmProp>()) {
    final r = atm.toRect();
    if (!_inView(
      f,
      r.center.dx,
      r.center.dy,
      math.max(r.width, r.height) * 0.5 + 20,
      maxDistance: 1600,
    )) {
      continue;
    }
    _paintRectShadow(canvas, f, r.inflate(4), dx: -14, dy: -10, alpha: 0.24);
  }
  for (final g in town.gates) {
    if (!_inView(f, g.doorX, g.gateY, 130, maxDistance: 1500)) continue;
    final offset = EntranceGate.openHalf + EntranceGate.pillarW / 2 + 1;
    for (final side in const [-1.0, 1.0]) {
      _paintGroundEllipseShadow(
        canvas,
        f,
        g.doorOnLeft ? g.doorX : g.doorX + side * offset,
        g.doorOnLeft ? g.gateY + side * offset : g.gateY,
        12,
        9,
        dx: -5,
        dy: -4,
        alpha: 0.2,
      );
    }
    _paintRectShadow(canvas, f, g.gateRect, dx: -5, dy: -4, alpha: 0.12);
  }
  for (final s in town.signals) {
    if (!_inView(f, s.position.x, s.position.y, 24, maxDistance: 1500)) {
      continue;
    }
    _paintGroundEllipseShadow(
      canvas,
      f,
      s.position.x,
      s.position.y,
      10,
      8,
      dx: -4,
      dy: -3,
      alpha: 0.2,
    );
  }
  // Vehicles: low rectangles under the bodies, pushed away from the sun.
  void vehicleShadow(VehicleComponent v) {
    final r = v.toRect();
    if (!_inView(
      f,
      r.center.dx,
      r.center.dy,
      math.sqrt(r.width * r.width + r.height * r.height) * 0.5 + 30,
      maxDistance: 2100,
    )) {
      return;
    }
    final length = math.max(r.width, r.height);
    final width = math.min(r.width, r.height);
    if (length > r.width) {
      _paintRectShadow(canvas, f, r, dx: -7, dy: -6, alpha: 0.22);
      _paintGroundEllipseShadow(
        canvas,
        f,
        r.center.dx,
        r.center.dy,
        width * 0.62,
        length * 0.52,
        dx: -6,
        dy: -5,
        alpha: 0.12,
      );
    } else {
      _paintRectShadow(canvas, f, r, dx: -7, dy: -6, alpha: 0.22);
    }
  }

  for (final v in town.vehicles) {
    vehicleShadow(v);
  }
  for (final v in town.crossVehicles) {
    vehicleShadow(v);
  }
  // Pedestrians and NPCs: small soft blobs beneath their feet.
  for (final ped in town.pedestrians) {
    if (ped.isHit || ped.isHidden) continue;
    if (!_inView(f, ped.position.x, ped.position.y, 30, maxDistance: 1400)) {
      continue;
    }
    _paintGroundEllipseShadow(
      canvas,
      f,
      ped.position.x,
      ped.position.y,
      16,
      10,
      dx: -4,
      dy: -3,
      alpha: 0.2,
    );
  }
  for (final marker in town.children.whereType<NpcMarker>()) {
    if (!_inView(
      f,
      marker.position.x,
      marker.position.y,
      30,
      maxDistance: 1500,
    )) {
      continue;
    }
    _paintGroundEllipseShadow(
      canvas,
      f,
      marker.position.x,
      marker.position.y,
      16,
      10,
      dx: -4,
      dy: -3,
      alpha: 0.2,
    );
  }
  // Centre fountain: soft shadow of the billboard screen and its post.
  if (_inView(
    f,
    kFountainX,
    kFountainY,
    kFountainPlazaRadius + 120,
    maxDistance: 2400,
  )) {
    _paintGroundEllipseShadow(
      canvas,
      f,
      kFountainX,
      kFountainY,
      kFountainBillboardWidth * 0.62,
      14,
      dx: -24,
      dy: -12,
      alpha: 0.18,
    );
  }
}

// ---------------------------------------------------------------------------
// Open lot centrepieces and object layout
// ---------------------------------------------------------------------------

void _addPostSign(
  List<_Item> items,
  _Frame f, {
  required double x,
  required double y,
  required double fx,
  required double fy,
  required String text,
  required Color board,
  required Color ink,
  double width = 112,
  double z0 = 66,
  double z1 = 98,
  Color? post,
}) {
  final l = _Local(x, y, fx, fy);
  final wood = post ?? const Color(0xFF6B4A2E);
  for (final t in [-width * 0.36, width * 0.36]) {
    _addOrientedBox(
      items,
      f,
      l,
      s0: -5,
      s1: 5,
      t0: t - 5,
      t1: t + 5,
      z0: 0,
      z1: z1 + 6,
      color: wood,
      topColor: _tone(wood, 0.18),
      plinth: _tone(wood, -0.24),
      plinthH: 8,
      drawTop: true,
      finish: _WallFinish.wood,
    );
  }
  _addOrientedBox(
    items,
    f,
    l,
    s0: -4,
    s1: 4,
    t0: -width / 2 - 5,
    t1: width / 2 + 5,
    z0: z0 - 5,
    z1: z1 + 5,
    color: _tone(board, -0.3),
    topColor: _tone(board, 0.1),
  );
  _addOrientedBox(
    items,
    f,
    l,
    s0: -5.4,
    s1: -3.8,
    t0: -width / 2,
    t1: width / 2,
    z0: z0,
    z1: z1,
    color: board,
    topColor: _tone(board, 0.16),
  );
  final p = l.p(3, 0, (z0 + z1) / 2);
  final face = _orientedBoxFaces(l, -4, 4, -width / 2, width / 2, z1).front;
  final textP = _facePoint(face, width / 2, (z0 + z1) / 2, 0.5);
  final d = f.cam.depthOf(textP.$1, textP.$2);
  _addSignText(
    items,
    f,
    wx: textP.$1,
    wy: textP.$2,
    wz: textP.$3,
    wallDepth: d,
    text: text,
    width: width,
    height: z1 - z0,
    color: ink,
  );
  assert(p.$3 > 0);
}

/// Open-sided park gazebo with a faceted slate roof.
void _addGazebo(
  List<_Item> items,
  _Frame f,
  double cx,
  double cy, {
  double radius = 68,
}) {
  final cam = f.cam;
  final dist = math.sqrt(
    (cx - cam.x) * (cx - cam.x) + (cy - cam.y) * (cy - cam.y),
  );
  final near = dist < 750;
  const stone = Color(0xFFD7CDB8);
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: radius + 12,
    z0: 0,
    z1: 12,
    color: stone,
    topColor: const Color(0xFFE7DFCC),
    segments: 12,
  );
  const postColor = Color(0xFFF3EDDD);
  final postR = radius - 6;
  const posts = 8;
  for (var i = 0; i < posts; i++) {
    final a = i * 2 * math.pi / posts + math.pi / posts;
    final px = cx + math.cos(a) * postR;
    final py = cy + math.sin(a) * postR;
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(center: Offset(px, py), width: 9, height: 9),
      12,
      108,
      postColor,
      topColor: _tone(postColor, 0.1),
      plinth: near ? _tone(postColor, -0.22) : null,
      plinthH: 8,
      cornice: near ? _tone(postColor, -0.1) : null,
      corniceH: 4,
      drawTop: false,
    );
  }
  // Low railing between posts, leaving the south bay (entrance) open.
  const railC = Color(0xFFE1D6BF);
  for (var i = 0; i < posts; i++) {
    final a0 = i * 2 * math.pi / posts + math.pi / posts;
    final a1 = (i + 1) * 2 * math.pi / posts + math.pi / posts;
    final am = (a0 + a1) / 2;
    // Opening faces south (+y).
    if (math.sin(am) > 0.72) continue;
    final x0 = cx + math.cos(a0) * postR;
    final y0 = cy + math.sin(a0) * postR;
    final x1 = cx + math.cos(a1) * postR;
    final y1 = cy + math.sin(a1) * postR;
    final mx = (x0 + x1) / 2;
    final my = (y0 + y1) / 2;
    final len = math.sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0));
    final fx = (x1 - x0) / len;
    final fy = (y1 - y0) / len;
    final l = _Local(mx, my, fx, fy);
    _addOrientedBox(
      items,
      f,
      l,
      s0: -len / 2,
      s1: len / 2,
      t0: -2,
      t1: 2,
      z0: 40,
      z1: 45,
      color: railC,
      topColor: _tone(railC, 0.14),
    );
    if (dist < 650) {
      for (var k = 1; k < 5; k++) {
        final bx = x0 + (x1 - x0) * k / 5;
        final by = y0 + (y1 - y0) * k / 5;
        _addRectBlock(
          items,
          f,
          Rect.fromCenter(center: Offset(bx, by), width: 2.6, height: 2.6),
          12,
          40,
          _tone(railC, -0.08),
          drawTop: false,
        );
      }
    }
  }
  // Faceted roof: 8 triangular slopes alternating tones.
  const roofA = Color(0xFF3F5D6B);
  const roofB = Color(0xFF33505D);
  final eaveR = radius + 22;
  final eaveZ = 110.0;
  final peakZ = 168.0;
  for (var i = 0; i < posts; i++) {
    final a0 = i * 2 * math.pi / posts + math.pi / posts;
    final a1 = (i + 1) * 2 * math.pi / posts + math.pi / posts;
    final p0 = (cx + math.cos(a0) * eaveR, cy + math.sin(a0) * eaveR, eaveZ);
    final p1 = (cx + math.cos(a1) * eaveR, cy + math.sin(a1) * eaveR, eaveZ);
    final apex = (cx, cy, peakZ);
    _addWorldPoly(
      items,
      f,
      [p0, p1, apex],
      i.isEven ? roofA : roofB,
      bias: 0.06,
    );
    // Eave fascia edge.
    if (dist < 950) {
      _addPolyline3D(
        items,
        f,
        [p0, p1],
        color: _tone(roofA, -0.3),
        widthWorld: 3.4,
        bias: 0.2,
      );
    }
  }
  _addSphere(
    items,
    f,
    cx,
    cy,
    peakZ + 5,
    7,
    const Color(0xFFD9B85C),
    bias: 0.6,
    rim: const Color(0xFF8A6A1E),
  );
}

void _addFountain(List<_Item> items, _Frame f, double cx, double cy) {
  const stone = Color(0xFFCFC5B2);
  const stoneLight = Color(0xFFE4DCCB);
  const water = Color(0xFF5BA8D4);
  // Outer basin wall with a broad rim.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 88,
    z0: 0,
    z1: 20,
    color: stone,
    topColor: stoneLight,
    segments: 20,
  );
  // Water surface inside the rim.
  _addGroundDisc(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 74,
    z: 20.6,
    color: water,
    segments: 20,
    bias: 0.24,
  );
  _addGroundDisc(
    items,
    f,
    cx: cx - 8,
    cy: cy - 8,
    radius: 50,
    z: 20.8,
    color: const Color(0xFF75BCE0),
    segments: 18,
    bias: 0.26,
  );
  _addGroundDisc(
    items,
    f,
    cx: cx + 16,
    cy: cy + 14,
    radius: 22,
    z: 21.0,
    color: const Color(0xFFA7D8F0).withValues(alpha: 0.65),
    segments: 14,
    bias: 0.28,
  );
  // Central pedestal and two tiers.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 19,
    z0: 20,
    z1: 42,
    color: stone,
    topColor: stoneLight,
    segments: 14,
    bias: 0.1,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 42,
    radiusTop: 48,
    z0: 44,
    z1: 53,
    color: _tone(stone, 0.04),
    topColor: stoneLight,
    segments: 18,
    bias: 0.12,
  );
  _addGroundDisc(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 39,
    z: 53.6,
    color: water,
    segments: 18,
    bias: 0.24,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 10,
    z0: 53,
    z1: 86,
    color: stone,
    topColor: stoneLight,
    segments: 12,
    bias: 0.16,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 21,
    radiusTop: 25,
    z0: 86,
    z1: 93,
    color: _tone(stone, 0.06),
    topColor: stoneLight,
    segments: 14,
    bias: 0.18,
  );
  _addGroundDisc(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 19,
    z: 93.4,
    color: water,
    segments: 14,
    bias: 0.26,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 7,
    z0: 93,
    z1: 110,
    color: stoneLight,
    topColor: Colors.white,
    segments: 10,
    bias: 0.2,
  );
  _addSphere(
    items,
    f,
    cx,
    cy,
    117,
    10,
    const Color(0xFFD9B85C),
    bias: 0.5,
    rim: const Color(0xFF8A6A1E),
  );
  // Water jets arcing down from the top bowl.
  final droplets = f.time;
  for (var i = 0; i < 6; i++) {
    final a = i * math.pi / 3 + 0.3;
    final dx = math.cos(a);
    final dy = math.sin(a);
    final pts = <_P3>[];
    for (var s = 0; s <= 5; s++) {
      final t = s / 5;
      final r = 8 + 44 * t;
      final z = 112 + 12 * math.sin(t * math.pi * 0.8) - 8 * t * t;
      pts.add((cx + dx * r, cy + dy * r, z));
    }
    _addPolyline3D(
      items,
      f,
      pts,
      color: const Color(0xFFBFE6F7).withValues(alpha: 0.78),
      widthWorld: 2.6,
      minPx: 1,
      maxPx: 4,
      bias: 0.4,
    );
    // Sparkling droplets around the bowl.
    for (var k = 0; k < 3; k++) {
      final ph = (droplets * 0.9 + i * 0.37 + k * 0.31) % 1.0;
      final r = 26 + ph * 34;
      final z = 107 + math.sin(ph * math.pi) * 8 - ph * 8;
      _addSphere(
        items,
        f,
        cx + dx * r,
        cy + dy * r,
        z,
        1.8,
        const Color(0xFFD8F0FA),
        bias: 0.42,
        highlight: 0.9,
        minRadiusPx: 0.4,
      );
    }
  }
  // Mist haze at the base of the top bowl.
  _addGlow(
    items,
    f,
    cx,
    cy,
    96,
    32,
    const Color(0xFFDFF3FC).withValues(alpha: 0.18),
  );
}

// --- Beach -----------------------------------------------------------------

void _addBeachUmbrella(
  List<_Item> items,
  _Frame f,
  double x,
  double y, {
  Color a = const Color(0xFFE45858),
  Color b = const Color(0xFFFBF4E4),
  double tilt = 0,
}) {
  // Pole.
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: Offset(x, y), width: 4.5, height: 4.5),
    0,
    70,
    const Color(0xFFE8E2D2),
    topColor: Colors.white,
    plinth: const Color(0xFFB9B2A0),
    plinthH: 5,
    drawTop: false,
  );
  final apex = (x + tilt * 8, y - tilt * 4, 92.0);
  final rimZ = 68.0;
  final cam = f.cam;
  final dist = math.sqrt((x - cam.x) * (x - cam.x) + (y - cam.y) * (y - cam.y));
  final segs = dist < 700 ? 10 : 7;
  final rimR = 76.0;
  final canopyDepth = cam.depthOf(x, y);
  // Canopy cone batched into one draw item (two fabric tones).
  final canopyPolys = <(List<_P3>, Color)>[];
  final edgeA = <(_P3, _P3)>[];
  final edgeB = <(_P3, _P3)>[];
  for (var i = 0; i < segs; i++) {
    final a0 = i * 2 * math.pi / segs;
    final a1 = (i + 1) * 2 * math.pi / segs;
    final p0 = (x + math.cos(a0) * rimR, y + math.sin(a0) * rimR, rimZ);
    final p1 = (x + math.cos(a1) * rimR, y + math.sin(a1) * rimR, rimZ);
    final c = i.isEven ? a : b;
    // Slight sag scallop on the eave edge.
    final midX = (p0.$1 + p1.$1) / 2;
    final midY = (p0.$2 + p1.$2) / 2;
    final edge = (midX, midY, rimZ - 4);
    canopyPolys.add(([p0, edge, apex], _shaded(c, 0.9)));
    canopyPolys.add(([edge, p1, apex], _shaded(c, 0.96)));
    if (dist < 900) {
      final segsList = i.isEven ? edgeA : edgeB;
      segsList.add((p0, edge));
      segsList.add((edge, p1));
    }
  }
  _addPolyBatch(items, f, canopyPolys, sortDepth: canopyDepth, bias: 0.1);
  if (edgeA.isNotEmpty) {
    _addLineBatch3D(
      items,
      f,
      edgeA,
      color: _tone(a, -0.22),
      widthWorld: 1.8,
      minPx: 0.8,
      maxPx: 3,
      sortDepth: canopyDepth,
      bias: 0.22,
    );
  }
  if (edgeB.isNotEmpty) {
    _addLineBatch3D(
      items,
      f,
      edgeB,
      color: _tone(b, -0.22),
      widthWorld: 1.8,
      minPx: 0.8,
      maxPx: 3,
      sortDepth: canopyDepth,
      bias: 0.22,
    );
  }
  _addSphere(
    items,
    f,
    apex.$1,
    apex.$2,
    apex.$3 + 3,
    3.6,
    const Color(0xFFE8C25A),
    bias: 0.4,
  );
}

void _addLounger(
  List<_Item> items,
  _Frame f,
  double x,
  double y,
  double fx,
  double fy, {
  required Color cushion,
}) {
  final l = _Local(x, y, fx, fy);
  const wood = Color(0xFFC49A63);
  final cam = f.cam;
  final dist = math.sqrt((x - cam.x) * (x - cam.x) + (y - cam.y) * (y - cam.y));
  if (dist > 1300) return;
  // Legs.
  if (dist < 750) {
    for (final s in const [-18.0, 20.0]) {
      for (final t in const [-13.0, 13.0]) {
        _addOrientedBox(
          items,
          f,
          l,
          s0: s - 2,
          s1: s + 2,
          t0: t - 2,
          t1: t + 2,
          z0: 0,
          z1: 12,
          color: _tone(wood, -0.25),
          drawTop: false,
        );
      }
    }
  }
  // Frame.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -28,
    s1: 32,
    t0: -17,
    t1: 17,
    z0: 12,
    z1: 15,
    color: wood,
    topColor: _tone(wood, 0.16),
  );
  // Cushion.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -25,
    s1: 27,
    t0: -15,
    t1: 15,
    z0: 15,
    z1: 18.5,
    color: cushion,
    topColor: _tone(cushion, 0.16),
    plinth: _tone(cushion, -0.24),
    plinthH: 1.6,
    cornice: _tone(cushion, 0.1),
    corniceH: 1.2,
  );
  // Angled backrest.
  final back = _Local(x - fx * 0 - 0, y, fx, fy);
  final hinge = l.p(-26, 0, 15);
  final tiltBack = _Local(hinge.$1, hinge.$2, -fx * 0.72, -fy * 0.72);
  assert(back.cx.isFinite);
  _addOrientedBox(
    items,
    f,
    tiltBack,
    s0: -24,
    s1: 0,
    t0: -15,
    t1: 15,
    z0: 16,
    z1: 20,
    color: cushion,
    topColor: _tone(cushion, 0.18),
    plinth: _tone(cushion, -0.26),
    plinthH: 1.6,
  );
}

void _addBeachBall(
  List<_Item> items,
  _Frame f,
  double x,
  double y,
  double z,
  double radius,
) {
  _addSphere(
    items,
    f,
    x,
    y,
    z,
    radius,
    const Color(0xFFE45858),
    bias: 0.32,
    highlight: 0.9,
  );
  _addSphere(
    items,
    f,
    x - radius * 0.2,
    y - radius * 0.1,
    z + radius * 0.25,
    radius * 0.62,
    const Color(0xFFF7D154),
    bias: 0.36,
    highlight: 0.8,
  );
  _addSphere(
    items,
    f,
    x + radius * 0.35,
    y,
    z - radius * 0.1,
    radius * 0.48,
    const Color(0xFF4D96D8),
    bias: 0.34,
    highlight: 0.7,
  );
}

void _addBeachHut(List<_Item> items, _Frame f, double x, double y) {
  final l = _Local(x, y, 0, 1);
  const white = Color(0xFFF4EFE2);
  const red = Color(0xFFD4403A);
  // Stilts.
  for (final sx in const [-30.0, 30.0]) {
    for (final ty in const [-20.0, 20.0]) {
      _addOrientedBox(
        items,
        f,
        l,
        s0: sx - 4,
        s1: sx + 4,
        t0: ty - 4,
        t1: ty + 4,
        z0: 0,
        z1: 28,
        color: const Color(0xFFB58A5A),
        finish: _WallFinish.wood,
        drawTop: false,
      );
    }
  }
  // Deck.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -38,
    s1: 38,
    t0: -30,
    t1: 30,
    z0: 28,
    z1: 33,
    color: const Color(0xFFC49A63),
    finish: _WallFinish.wood,
    topColor: const Color(0xFFD8B27C),
  );
  // Cabin.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -27,
    s1: 27,
    t0: -22,
    t1: 22,
    z0: 33,
    z1: 82,
    color: white,
    topColor: _tone(white, 0.1),
    sideColors: {
      _BoxSide.front: white,
      _BoxSide.back: _tone(white, -0.1),
      _BoxSide.left: _tone(white, -0.04),
      _BoxSide.right: _tone(white, -0.14),
    },
    cornice: red,
    corniceH: 6,
    plinth: red,
    plinthH: 8,
    panels: {
      _BoxSide.front: const [
        _Panel(u: 0, z: 40, w: 54, h: 9, color: Color(0xFFD4403A), bias: 0.07),
        _Panel(
          u: 10,
          z: 53,
          w: 34,
          h: 20,
          color: Color(0xFF2E4A5C),
          bias: 0.08,
        ),
        _Panel(
          u: 12.5,
          z: 55.5,
          w: 13,
          h: 15,
          color: Color(0xFF8FC8E0),
          bias: 0.1,
        ),
        _Panel(
          u: 28.5,
          z: 55.5,
          w: 13,
          h: 15,
          color: Color(0xFF8FC8E0),
          bias: 0.1,
        ),
      ],
      _BoxSide.back: const [
        _Panel(u: 0, z: 40, w: 54, h: 9, color: Color(0xFFD4403A), bias: 0.07),
        _Panel(
          u: 16,
          z: 52,
          w: 22,
          h: 22,
          color: Color(0xFF2E4A5C),
          bias: 0.08,
        ),
      ],
    },
  );
  // Roof pyramid.
  final eave = 36.0;
  final roofZ0 = 82.0;
  final roofZ1 = 108.0;
  final c1 = l.p(-34, -34, roofZ0);
  final c2 = l.p(34, -34, roofZ0);
  final c3 = l.p(34, 34, roofZ0);
  final c4 = l.p(-34, 34, roofZ0);
  final apex = l.p(0, 0, roofZ1);
  _addRoofSlope(items, f, [c1, c2, apex], red, cull: false);
  _addRoofSlope(items, f, [c2, c3, apex], _tone(red, -0.14), cull: false);
  _addRoofSlope(items, f, [c3, c4, apex], _tone(red, 0.08), cull: false);
  _addRoofSlope(items, f, [c4, c1, apex], _tone(red, 0.14), cull: false);
  assert(eave > 0);
  // Sign on the front.
  final front = _orientedBoxFaces(l, -27, 27, -22, 22, 82).front;
  final sp = _facePoint(front, 27, 73, 0.7);
  final d = f.cam.depthOf(sp.$1, sp.$2);
  _addSignText(
    items,
    f,
    wx: sp.$1,
    wy: sp.$2,
    wz: sp.$3,
    wallDepth: d,
    text: 'LIFEGUARD',
    width: 54,
    height: 8,
    color: red,
  );
}

// --- Fishing ---------------------------------------------------------------

void _addRowboat(
  List<_Item> items,
  _Frame f,
  double x,
  double y,
  double angle,
) {
  final fx = math.cos(angle);
  final fy = math.sin(angle);
  final l = _Local(x, y, fx, fy);
  const hull = Color(0xFF8A5634);
  const hullDark = Color(0xFF5E3A22);
  const inside = Color(0xFFB07C4E);
  // Floor.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -34,
    s1: 34,
    t0: -12,
    t1: 12,
    z0: 2,
    z1: 8,
    color: hullDark,
    topColor: inside,
  );
  // Flared sides as sloped quads from floor edge to gunwale.
  for (final side in const [-1.0, 1.0]) {
    final a0 = l.p(-38, side * 16, 20);
    final a1 = l.p(38, side * 16, 20);
    final b0 = l.p(-32, side * 11, 6);
    final b1 = l.p(32, side * 11, 6);
    _addWorldPoly(
      items,
      f,
      [b0, b1, a1, a0],
      side < 0 ? _tone(hull, 0.08) : _tone(hull, -0.06),
      bias: 0.14,
    );
    _addPolyline3D(
      items,
      f,
      [a0, a1],
      color: const Color(0xFFD2A36C),
      widthWorld: 3.4,
      bias: 0.28,
    );
  }
  // Bow and stern triangular caps.
  final bowL = l.p(38, -16, 20);
  final bowR = l.p(38, 16, 20);
  final bowTip = l.p(48, 0, 22);
  _addWorldPoly(items, f, [bowL, bowTip, bowR], _tone(hull, -0.1), bias: 0.16);
  final sternL = l.p(-38, -16, 20);
  final sternR = l.p(-38, 16, 20);
  _addWorldPoly(
    items,
    f,
    [sternR, l.p(-44, 0, 21), sternL],
    _tone(hull, -0.16),
    bias: 0.16,
  );
  // Thwart seats.
  for (final s in const [-16.0, 8.0]) {
    _addOrientedBox(
      items,
      f,
      l,
      s0: s - 4,
      s1: s + 4,
      t0: -13,
      t1: 13,
      z0: 15,
      z1: 18.5,
      color: const Color(0xFFC49A63),
      topColor: const Color(0xFFDDBA86),
    );
  }
  // Oars resting inside.
  for (final side in const [-1.0, 1.0]) {
    _addPolyline3D(
      items,
      f,
      [l.p(-28, side * 9, 21), l.p(30, side * 7, 22)],
      color: const Color(0xFFD9B27A),
      widthWorld: 2.8,
      maxPx: 4.4,
      bias: 0.36,
    );
    _addPolyline3D(
      items,
      f,
      [l.p(30, side * 7, 22), l.p(39, side * 6.4, 22)],
      color: const Color(0xFFC49A63),
      widthWorld: 5.2,
      maxPx: 7,
      bias: 0.36,
    );
  }
}

void _addReeds(
  List<_Item> items,
  _Frame f,
  double x,
  double y,
  int seed, {
  int count = 5,
  double height = 42,
}) {
  final rnd = math.Random(seed);
  final cam = f.cam;
  final dist = math.sqrt((x - cam.x) * (x - cam.x) + (y - cam.y) * (y - cam.y));
  final n = dist < 700 ? count : math.max(2, count ~/ 2);
  for (var i = 0; i < n; i++) {
    final bx = x + (rnd.nextDouble() - 0.5) * 26;
    final by = y + (rnd.nextDouble() - 0.5) * 16;
    final h = height * (0.72 + rnd.nextDouble() * 0.45);
    final leanX = (rnd.nextDouble() - 0.5) * 14;
    final leanY = (rnd.nextDouble() - 0.5) * 10;
    final pts = <_P3>[
      (bx, by, 0),
      (bx + leanX * 0.4, by + leanY * 0.4, h * 0.55),
      (bx + leanX, by + leanY, h),
    ];
    final green = Color.lerp(
      const Color(0xFF4E7C3D),
      const Color(0xFF6E9C4C),
      rnd.nextDouble(),
    )!;
    _addPolyline3D(
      items,
      f,
      pts,
      color: green,
      widthWorld: 2.8,
      minPx: 1,
      maxPx: 4,
      bias: 0.2,
    );
    if (i.isEven) {
      // Cattail head.
      _addSphere(
        items,
        f,
        bx + leanX,
        by + leanY,
        h,
        3.2,
        const Color(0xFF5A3B22),
        bias: 0.3,
        highlight: 0.4,
      );
    }
  }
}

// --- Amusement park --------------------------------------------------------

void _addFerrisWheel(
  List<_Item> items,
  _Frame f,
  double cx,
  double cy, {
  double radius = 104,
  double hubZ = 178,
}) {
  const steel = Color(0xFF3E4A58);
  const steelLight = Color(0xFF5C6C7D);
  final cam = f.cam;
  final dist = math.sqrt(
    (cx - cam.x) * (cx - cam.x) + (cy - cam.y) * (cy - cam.y),
  );
  final near = dist < 750;
  // A-frame supports front and back, batched into one stroked item.
  final supportSegs = <(_P3, _P3)>[];
  final tieSegs = <(_P3, _P3)>[];
  for (final off in const [-9.0, 9.0]) {
    for (final side in const [-1.0, 1.0]) {
      final baseX = cx + side * 56;
      supportSegs.add(((baseX, cy + off, 0), (cx, cy + off, hubZ)));
    }
    tieSegs.add((
      (cx - 30, cy + off, hubZ * 0.46),
      (cx + 30, cy + off, hubZ * 0.46),
    ));
  }
  _addLineBatch3D(
    items,
    f,
    supportSegs,
    color: steel,
    widthWorld: 7,
    minPx: 1.8,
    maxPx: 12,
    sortDepth: cam.depthOf(cx, cy) - 1.5,
    bias: 0.5,
  );
  _addLineBatch3D(
    items,
    f,
    tieSegs,
    color: _tone(steel, -0.08),
    widthWorld: 4.6,
    minPx: 1.4,
    maxPx: 8,
    sortDepth: cam.depthOf(cx, cy) - 1.5,
    bias: 0.5,
  );
  // Concrete footings.
  for (final side in const [-1.0, 1.0]) {
    _addRectBlock(
      items,
      f,
      Rect.fromCenter(
        center: Offset(cx + side * 56, cy),
        width: 22,
        height: 30,
      ),
      0,
      10,
      const Color(0xFF9AA0A4),
      topColor: const Color(0xFFB0B6B9),
    );
  }
  final wheelDepth = cam.depthOf(cx, cy);
  final rot = f.time * 0.32;
  final frontY = cy - 7;
  final backY = cy + 7;
  _P3 rimPoint(double a, double y, double r) =>
      (cx + math.cos(a) * r, y, hubZ + math.sin(a) * r);
  const segs = 32;
  // Rims: back first, then front.
  final backRim = [
    for (var i = 0; i < segs; i++)
      rimPoint(i * 2 * math.pi / segs + rot, backY, radius),
  ];
  _addPolyline3D(
    items,
    f,
    backRim,
    color: _tone(steel, -0.14),
    widthWorld: 4.4,
    maxPx: 7,
    sortDepth: wheelDepth - 2.0,
    bias: 0.42,
    closed: true,
  );
  // Spokes: one batched stroke path.
  final spokeSegs = <(_P3, _P3)>[
    for (var i = 0; i < 12; i++)
      (
        (cx, frontY, hubZ),
        rimPoint(i * 2 * math.pi / 12 + rot, frontY, radius),
      ),
  ];
  _addLineBatch3D(
    items,
    f,
    spokeSegs,
    color: _tone(steelLight, 0.04),
    widthWorld: 2.4,
    minPx: 1,
    maxPx: 4,
    sortDepth: wheelDepth - 2.6,
    bias: 0.46,
  );
  final frontRim = [
    for (var i = 0; i < segs; i++)
      rimPoint(i * 2 * math.pi / segs + rot, frontY, radius),
  ];
  _addPolyline3D(
    items,
    f,
    frontRim,
    color: steelLight,
    widthWorld: 5.2,
    maxPx: 8,
    sortDepth: wheelDepth - 2.8,
    bias: 0.48,
    closed: true,
  );
  // Inner decorative ring.
  final innerRim = [
    for (var i = 0; i < 24; i++)
      rimPoint(i * 2 * math.pi / 24 + rot, frontY, radius * 0.42),
  ];
  _addPolyline3D(
    items,
    f,
    innerRim,
    color: _tone(steelLight, 0.16),
    widthWorld: 2.6,
    maxPx: 5,
    sortDepth: wheelDepth - 2.7,
    bias: 0.46,
    closed: true,
  );
  // Coloured bulbs around the front rim.
  const bulbColors = [
    Color(0xFFFFE08A),
    Color(0xFFFF8D7A),
    Color(0xFF8AD5FF),
    Color(0xFFB7F08A),
  ];
  final bulbCount = dist < 600 ? 16 : (dist < 1200 ? 10 : 6);
  for (var i = 0; i < bulbCount; i++) {
    final a = i * 2 * math.pi / bulbCount + rot;
    final p = rimPoint(a, frontY - 0.5, radius);
    _addSphere(
      items,
      f,
      p.$1,
      p.$2,
      p.$3,
      3.4,
      f.lampsOn ? bulbColors[i % 4] : _tone(bulbColors[i % 4], 0.16),
      bias: 0.7,
      highlight: f.lampsOn ? 1.0 : 0.5,
      sortDepth: wheelDepth - 3.0,
    );
    if (f.lampsOn && dist < 1200) {
      _addGlow(
        items,
        f,
        p.$1,
        p.$2,
        p.$3,
        16,
        bulbColors[i % 4].withValues(alpha: 0.34),
        bias: 1.0,
      );
    }
  }
  // Hub and axle.
  _addSphere(
    items,
    f,
    cx,
    frontY - 1,
    hubZ,
    11,
    const Color(0xFFD9B85C),
    bias: 0.8,
    rim: const Color(0xFF8A6A1E),
    sortDepth: wheelDepth - 3.0,
  );
  _addSphere(
    items,
    f,
    cx,
    frontY - 3,
    hubZ,
    5,
    const Color(0xFFF4E3A8),
    bias: 0.9,
    sortDepth: wheelDepth - 3.1,
  );
  // Gondolas hanging from the rim.
  const gondolaColors = [
    Color(0xFFE45858),
    Color(0xFFF29E4C),
    Color(0xFFF7D154),
    Color(0xFF6BBF59),
    Color(0xFF4D96D8),
    Color(0xFF9B6BD6),
    Color(0xFFE45858),
    Color(0xFF4DB6AC),
    Color(0xFFF29E4C),
    Color(0xFF4D96D8),
  ];
  final gondolas = 10;
  final hangerSegs = <(_P3, _P3)>[];
  for (var i = 0; i < gondolas; i++) {
    final a = i * 2 * math.pi / gondolas + rot;
    final p = rimPoint(a, frontY, radius);
    final col = gondolaColors[i % gondolaColors.length];
    hangerSegs.add(((p.$1, p.$2, p.$3), (p.$1, p.$2, p.$3 - 12)));
    // Tub body.
    final l = _Local(p.$1, p.$2, 1, 0);
    _addOrientedBox(
      items,
      f,
      l,
      s0: -10,
      s1: 10,
      t0: -9,
      t1: 9,
      z0: p.$3 - 28,
      z1: p.$3 - 12,
      color: col,
      topColor: _tone(col, 0.2),
      sideColors: {
        _BoxSide.front: _tone(col, 0.06),
        _BoxSide.back: _tone(col, -0.1),
        _BoxSide.left: _tone(col, 1),
        _BoxSide.right: _tone(col, -0.16),
      },
      plinth: near ? _tone(col, -0.3) : null,
      plinthH: 3,
      cornice: near ? const Color(0xFFF7EFE0) : null,
      corniceH: 3,
      drawTop: near,
    );
    if (near) {
      // Canopy roof.
      _addOrientedBox(
        items,
        f,
        l,
        s0: -12,
        s1: 12,
        t0: -10,
        t1: 10,
        z0: p.$3 - 12,
        z1: p.$3 - 9,
        color: const Color(0xFFF7EFE0),
        topColor: Colors.white,
        drawTop: false,
      );
      // Little passenger silhouette.
      _addSphere(
        items,
        f,
        p.$1,
        p.$2 - 1,
        p.$3 - 24,
        4.4,
        const Color(0xFFF2C9A4),
        bias: 0.3,
        highlight: 0.4,
        sortDepth: wheelDepth - 2.4,
      );
    }
  }
  _addLineBatch3D(
    items,
    f,
    hangerSegs,
    color: steel,
    widthWorld: 2,
    maxPx: 4,
    sortDepth: wheelDepth - 2.2,
    bias: 0.35,
  );
}

void _addCarousel(
  List<_Item> items,
  _Frame f,
  double cx,
  double cy, {
  double radius = 64,
}) {
  const base = Color(0xFFE9DFCC);
  const gold = Color(0xFFD9B85C);
  const red = Color(0xFFD4403A);
  const cream = Color(0xFFF7EFE0);
  final cam = f.cam;
  final dist = math.sqrt(
    (cx - cam.x) * (cx - cam.x) + (cy - cam.y) * (cy - cam.y),
  );
  final carouselDepth = cam.depthOf(cx, cy);
  final near = dist < 750;
  // Stepped round base.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: radius + 12,
    z0: 0,
    z1: 7,
    color: base,
    topColor: _tone(base, 0.12),
    segments: 20,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: radius + 4,
    z0: 7,
    z1: 15,
    color: const Color(0xFFB8503F),
    topColor: const Color(0xFFC96350),
    segments: 20,
  );
  // Ceiling canopy disc.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: radius + 10,
    z0: 108,
    z1: 118,
    color: cream,
    topColor: _tone(cream, 0.1),
    segments: 20,
  );
  // Striped scalloped valance around the canopy edge.
  final segs = dist < 750 ? 16 : 10;
  final valancePolys = <(List<_P3>, Color)>[];
  for (var i = 0; i < segs; i++) {
    final a0 = i * 2 * math.pi / segs;
    final a1 = (i + 1) * 2 * math.pi / segs;
    final c = i.isEven ? red : cream;
    final r = radius + 11;
    final p0 = (cx + math.cos(a0) * r, cy + math.sin(a0) * r, 108.0);
    final p1 = (cx + math.cos(a1) * r, cy + math.sin(a1) * r, 108.0);
    final q0 = (cx + math.cos(a0) * r, cy + math.sin(a0) * r, 97.0);
    final q1 = (cx + math.cos(a1) * r, cy + math.sin(a1) * r, 97.0);
    valancePolys.add(([p0, p1, q1, q0], c));
  }
  _addPolyBatch(items, f, valancePolys, sortDepth: carouselDepth, bias: 0.08);
  // Tent roof: alternating wedge triangles meeting at a peak.
  final apex = (cx, cy, 168.0);
  final roofPolys = <(List<_P3>, Color)>[];
  for (var i = 0; i < segs; i++) {
    final a0 = i * 2 * math.pi / segs;
    final a1 = (i + 1) * 2 * math.pi / segs;
    final r = radius + 12;
    final p0 = (cx + math.cos(a0) * r, cy + math.sin(a0) * r, 118.0);
    final p1 = (cx + math.cos(a1) * r, cy + math.sin(a1) * r, 118.0);
    final c = i.isEven ? red : cream;
    final shade = 0.84 + 0.12 * math.sin((a0 + a1) / 2);
    roofPolys.add(([p0, p1, apex], _shaded(c, shade > 0.88 ? 0.94 : 0.82)));
  }
  _addPolyBatch(items, f, roofPolys, sortDepth: carouselDepth, bias: 0.05);
  _addPolyline3D(
    items,
    f,
    [(cx, cy, 168), (cx, cy, 184)],
    color: gold,
    widthWorld: 3.4,
    maxPx: 6,
    bias: 0.4,
  );
  _addSphere(
    items,
    f,
    cx,
    cy,
    186,
    6,
    gold,
    bias: 0.5,
    rim: const Color(0xFF8A6A1E),
  );
  // Centre column with gold bands.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 9,
    z0: 15,
    z1: 108,
    color: red,
    topColor: _tone(red, 0.1),
    segments: 12,
    bias: 0.12,
  );
  for (final z in const [34.0, 62.0, 92.0]) {
    _addCylinder(
      items,
      f,
      cx: cx,
      cy: cy,
      radius: 10.5,
      z0: z,
      z1: z + 5,
      color: gold,
      topColor: _tone(gold, 0.2),
      segments: 12,
      bias: 0.16,
    );
  }
  // Carousel horses circling the column.
  const horseColors = [
    Color(0xFFF7F2E6),
    Color(0xFFB98A5A),
    Color(0xFFF4E2C2),
    Color(0xFF6E4E3A),
    Color(0xFFF7F2E6),
    Color(0xFFC98B52),
  ];
  final spin = f.time * 0.6;
  const horses = 6;
  if (dist < 1100) {
    for (var i = 0; i < horses; i++) {
      final a = i * 2 * math.pi / horses + spin;
      final hx = cx + math.cos(a) * (radius * 0.66);
      final hy = cy + math.sin(a) * (radius * 0.66);
      final stride = math.sin(spin * 2 + i * 1.3);
      final hz = 44 + stride * 4;
      // Brass pole.
      _addPolyline3D(
        items,
        f,
        [(hx, hy, 15), (hx, hy, 108)],
        color: gold,
        widthWorld: 3,
        maxPx: 5.5,
        bias: 0.24,
      );
      // Barrel body facing tangent to the circle.
      final fx = -math.sin(a);
      final fy = math.cos(a);
      final l = _Local(hx, hy, fx, fy);
      final c = horseColors[i % horseColors.length];
      _addOrientedBox(
        items,
        f,
        l,
        s0: -18,
        s1: 18,
        t0: -6.5,
        t1: 6.5,
        z0: hz - 7,
        z1: hz + 7,
        color: c,
        topColor: _tone(c, 0.18),
        plinth: near ? _tone(c, -0.24) : null,
        plinthH: 3,
      );
      // Neck and head.
      _addOrientedBox(
        items,
        f,
        l,
        s0: 14,
        s1: 24,
        t0: -4,
        t1: 4,
        z0: hz + 4,
        z1: hz + 20,
        color: c,
        topColor: _tone(c, 0.16),
        drawTop: near,
      );
      if (!near) continue;
      _addSphere(
        items,
        f,
        hx + fx * 10,
        hy + fy * 10,
        hz + 21,
        5.2,
        _tone(c, 0.08),
        bias: 0.3,
        highlight: 0.5,
      );
      // Saddle.
      _addOrientedBox(
        items,
        f,
        l,
        s0: -8,
        s1: 6,
        t0: -7.5,
        t1: 7.5,
        z0: hz + 6,
        z1: hz + 9,
        color: red,
        topColor: _tone(red, 0.2),
        plinth: _tone(red, -0.3),
        plinthH: 1.2,
      );
      // Legs swinging with the ride.
      for (final s in const [-12.0, 12.0]) {
        final swing = stride * 5 * (s < 0 ? 1 : -1);
        _addPolyline3D(
          items,
          f,
          [
            (hx + fx * s, hy + fy * s, hz - 6),
            (hx + fx * (s + swing), hy + fy * (s + swing), hz - 24),
          ],
          color: _tone(c, -0.12),
          widthWorld: 4.2,
          minPx: 1.4,
          maxPx: 6,
          bias: 0.22,
        );
      }
      // Ride head silhouette.
      _addSphere(
        items,
        f,
        hx - fx * 1.6,
        hy - fy * 1.6,
        hz + 14,
        4.2,
        const Color(0xFFF2C9A4),
        bias: 0.32,
        highlight: 0.4,
      );
    }
  }
  if (f.lampsOn) {
    final glowCount = dist < 700 ? 12 : 6;
    for (var i = 0; i < glowCount; i++) {
      final a = i * 2 * math.pi / glowCount;
      final r = radius + 13;
      final lx = cx + math.cos(a) * r;
      final ly = cy + math.sin(a) * r;
      _addGlow(
        items,
        f,
        lx,
        ly,
        94,
        22,
        const Color(0xFFFFD98A).withValues(alpha: 0.42),
      );
      _addSphere(
        items,
        f,
        lx,
        ly,
        98,
        2.6,
        const Color(0xFFFFE7A4),
        bias: 0.3,
        highlight: 1.0,
      );
    }
  }
}

void _addTicketBooth(List<_Item> items, _Frame f, double x, double y) {
  final l = _Local(x, y, 0, 1);
  final cam = f.cam;
  final dist = math.sqrt((x - cam.x) * (x - cam.x) + (y - cam.y) * (y - cam.y));
  const teal = Color(0xFF2F7F86);
  const cream = Color(0xFFF7EFE0);
  const red = Color(0xFFD4403A);
  // Base.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -30,
    s1: 30,
    t0: -22,
    t1: 22,
    z0: 0,
    z1: 8,
    color: const Color(0xFFB9AC94),
    topColor: const Color(0xFFCFC3AB),
  );
  // Walls: teal with cream trim.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -26,
    s1: 26,
    t0: -18,
    t1: 18,
    z0: 8,
    z1: 74,
    color: teal,
    topColor: _tone(teal, 0.14),
    sideColors: {
      _BoxSide.front: _tone(teal, 0.06),
      _BoxSide.back: _tone(teal, -0.14),
      _BoxSide.left: _tone(teal, -0.04),
      _BoxSide.right: _tone(teal, -0.16),
    },
    cornice: cream,
    corniceH: 6,
    plinth: cream,
    plinthH: 8,
    panels: {
      _BoxSide.front: const [
        _Panel(u: 7, z: 8, w: 38, h: 46, color: Color(0xFF1E4A56), bias: 0.06),
        _Panel(u: 9, z: 26, w: 34, h: 26, color: Color(0xFFF4E8C8), bias: 0.08),
        _Panel(u: 11, z: 28, w: 30, h: 22, color: Color(0xFF2D4A58), bias: 0.1),
        _Panel(u: 9, z: 10, w: 34, h: 14, color: Color(0xFF2B7380), bias: 0.08),
        _Panel(u: 7, z: 54, w: 38, h: 13, color: Color(0xFFF7EFE0), bias: 0.08),
      ],
      _BoxSide.left: const [
        _Panel(
          u: 10,
          z: 30,
          w: 16,
          h: 22,
          color: Color(0xFF1E4A56),
          bias: 0.06,
        ),
      ],
    },
  );
  // Ticket window glass glint.
  _addSphere(
    items,
    f,
    l.p(-24, 0, 80).$1,
    l.p(-24, 0, 80).$2,
    80,
    1,
    const Color(0xFFFFE08A).withValues(alpha: 0.0),
    bias: 0.1,
  );
  // Striped awning / roof canopy.
  final apex = l.p(0, 0, 104);
  final c1 = l.p(-32, -24, 78);
  final c2 = l.p(32, -24, 78);
  final c3 = l.p(32, 24, 78);
  final c4 = l.p(-32, 24, 78);
  _addRoofSlope(items, f, [c1, c2, apex], red, cull: false);
  _addRoofSlope(items, f, [c2, c3, apex], cream, cull: false);
  _addRoofSlope(items, f, [c3, c4, apex], red, cull: false);
  _addRoofSlope(items, f, [c4, c1, apex], cream, cull: false);
  // Scalloped valance.
  if (dist < 850) {
    const stripe = 8;
    for (var i = 0; i < stripe; i++) {
      final t0 = -26 + i * 52 / stripe;
      final t1 = t0 + 52 / stripe;
      final c = i.isEven ? red : cream;
      _addOrientedBox(
        items,
        f,
        l,
        s0: 30,
        s1: 31.5,
        t0: t0,
        t1: t1,
        z0: 70,
        z1: 79,
        color: c,
        drawTop: false,
      );
    }
  }
  // Sign.
  final front = _orientedBoxFaces(l, -26, 26, -18, 18, 74).front;
  final sp = _facePoint(front, 26, 60.5, 0.7);
  final d = f.cam.depthOf(sp.$1, sp.$2);
  _addSignText(
    items,
    f,
    wx: sp.$1,
    wy: sp.$2,
    wz: sp.$3,
    wallDepth: d,
    text: 'TICKETS',
    width: 38,
    height: 10,
    color: teal,
  );
  _addSphere(
    items,
    f,
    apex.$1,
    apex.$2,
    apex.$3 + 4,
    5,
    const Color(0xFFE8C25A),
    bias: 0.4,
    rim: const Color(0xFF8A6A1E),
  );
}

void _addBalloonCart(List<_Item> items, _Frame f, double x, double y) {
  const cartColor = Color(0xFF4D96D8);
  final l = _Local(x, y, 1, 0);
  _addOrientedBox(
    items,
    f,
    l,
    s0: -24,
    s1: 24,
    t0: -14,
    t1: 14,
    z0: 14,
    z1: 38,
    color: cartColor,
    topColor: _tone(cartColor, 0.2),
    cornice: const Color(0xFFF7EFE0),
    corniceH: 4,
    plinth: _tone(cartColor, -0.28),
    plinthH: 4,
    panels: {
      _BoxSide.front: const [
        _Panel(u: 8, z: 20, w: 32, h: 10, color: Color(0xFFF7EFE0), bias: 0.08),
        _Panel(u: 12, z: 22, w: 24, h: 6, color: Color(0xFFF7D154), bias: 0.1),
      ],
      _BoxSide.back: const [
        _Panel(u: 8, z: 20, w: 32, h: 10, color: Color(0xFFF7EFE0), bias: 0.08),
      ],
    },
  );
  // Wheels (discs facing ±y).
  for (final sx in const [-15.0, 15.0]) {
    final center = l.p(sx, 15, 10);
    _addDisc3D(
      items,
      f,
      center: center,
      ux: l.fx,
      uy: l.fy,
      radius: 9,
      color: const Color(0xFF23272D),
      segments: 14,
      bias: 0.18,
      strokeColor: const Color(0xFF8A939C),
      strokeWidth: 1.8,
    );
    _addDisc3D(
      items,
      f,
      center: l.p(sx, -15, 10),
      ux: l.fx,
      uy: l.fy,
      radius: 9,
      color: const Color(0xFF23272D),
      segments: 14,
      bias: 0.18,
    );
  }
  // Handle.
  _addPolyline3D(
    items,
    f,
    [l.p(24, 0, 34), l.p(36, 0, 44)],
    color: const Color(0xFFD9B85C),
    widthWorld: 3,
    bias: 0.3,
  );
  // Balloon cluster bobbing gently in the breeze.
  const colors = [
    Color(0xFFE45858),
    Color(0xFFF29E4C),
    Color(0xFFF7D154),
    Color(0xFF6BBF59),
    Color(0xFF4D96D8),
    Color(0xFF9B6BD6),
    Color(0xFFE85D9A),
  ];
  final sway = math.sin(f.time * 0.9) * 3;
  for (var i = 0; i < colors.length; i++) {
    final a = i * 2 * math.pi / colors.length;
    final r = 16 + (i % 3) * 5.0;
    final bx = x + math.cos(a) * r + sway;
    final by = y + math.sin(a) * r * 0.7;
    final bz = 88 + (i % 4) * 12.0 + math.sin(f.time * 1.3 + i) * 2;
    _addPolyline3D(
      items,
      f,
      [(x, y, 38), (bx, by, bz - 9)],
      color: const Color(0xFFF7EFE0).withValues(alpha: 0.7),
      widthWorld: 0.9,
      minPx: 0.5,
      maxPx: 1.6,
      bias: 0.16,
    );
    _addSphere(
      items,
      f,
      bx,
      by,
      bz,
      10.5,
      colors[i],
      bias: 0.26,
      highlight: 0.95,
    );
  }
}

void _addFairTent(
  List<_Item> items,
  _Frame f,
  double x,
  double y, {
  Color a = const Color(0xFFE45858),
  Color b = const Color(0xFFF7EFE0),
}) {
  final l = _Local(x, y, 0, 1);
  final cam = f.cam;
  final dist = math.sqrt((x - cam.x) * (x - cam.x) + (y - cam.y) * (y - cam.y));
  // Counter base.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -32,
    s1: 32,
    t0: -22,
    t1: 22,
    z0: 0,
    z1: 34,
    color: const Color(0xFFC49A63),
    finish: _WallFinish.wood,
    topColor: const Color(0xFFDDBA86),
    cornice: const Color(0xFFF7EFE0),
    corniceH: 4,
  );
  // Awning counter top.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -36,
    s1: 36,
    t0: -26,
    t1: 26,
    z0: 34,
    z1: 39,
    color: a,
    topColor: _tone(a, 0.18),
  );
  // Corner posts.
  if (dist < 900) {
    for (final sx in const [-30.0, 30.0]) {
      for (final ty in const [-20.0, 20.0]) {
        _addOrientedBox(
          items,
          f,
          l,
          s0: sx - 2.4,
          s1: sx + 2.4,
          t0: ty - 2.4,
          t1: ty + 2.4,
          z0: 39,
          z1: 88,
          color: const Color(0xFFE8DCC8),
          drawTop: false,
        );
      }
    }
  }
  // Striped cone canopy, batched into one draw item.
  final apex = l.p(0, 0, 126);
  const segs = 8;
  final rx = 42.0;
  final ry = 32.0;
  final canopyPolys = <(List<_P3>, Color)>[];
  for (var i = 0; i < segs; i++) {
    final a0 = i * 2 * math.pi / segs;
    final a1 = (i + 1) * 2 * math.pi / segs;
    final p0 = l.p(math.cos(a0) * rx, math.sin(a0) * ry, 88);
    final p1 = l.p(math.cos(a1) * rx, math.sin(a1) * ry, 88);
    final c = i.isEven ? a : b;
    canopyPolys.add(([p0, p1, apex], _shaded(c, 0.9)));
  }
  _addPolyBatch(
    items,
    f,
    canopyPolys,
    sortDepth: f.cam.depthOf(x, y),
    bias: 0.06,
  );
  _addSphere(
    items,
    f,
    apex.$1,
    apex.$2,
    apex.$3 + 3,
    4,
    const Color(0xFFE8C25A),
    bias: 0.4,
  );
  // Goods on the counter.
  if (dist < 800) {
    const goods = [
      Color(0xFFF7D154),
      Color(0xFFE45858),
      Color(0xFF6BBF59),
      Color(0xFF4D96D8),
    ];
    for (var i = 0; i < 4; i++) {
      final p = l.p(-21 + i * 14, 0, 43);
      _addSphere(
        items,
        f,
        p.$1,
        p.$2,
        p.$3,
        5.5,
        goods[i],
        bias: 0.32,
        highlight: 0.8,
      );
    }
  }
}

// ---------------------------------------------------------------------------
// Open lot assembly
// ---------------------------------------------------------------------------

void _addOpenLotObjects(List<_Item> items, _Frame f, LocationModel loc) {
  final r = Rect.fromLTWH(loc.x, loc.y, loc.w, loc.h);
  final cx = r.center.dx;
  final cy = r.center.dy;
  final lotRadius = math.sqrt(loc.w * loc.w + loc.h * loc.h) * 0.5 + 90;
  if (!_inView(f, cx, cy, lotRadius, maxDistance: 2300)) return;
  switch (loc.id) {
    case 'park':
      // Entrance sign on the path edge.
      _addPostSign(
        items,
        f,
        x: cx + 62,
        y: r.bottom - 26,
        fx: 0,
        fy: 1,
        text: 'PARK',
        board: const Color(0xFF3F6B43),
        ink: const Color(0xFFFFF3D6),
        width: 92,
        z0: 58,
        z1: 84,
      );
      // Gazebo in the middle of the circular lawn.
      _addGazebo(items, f, cx, cy - 18);
      // Trees around the lawn.
      final treeSpots = <(double, double, double)>[
        (r.left + 34, r.top + 190, 124),
        (r.right - 34, r.top + 190, 118),
        (r.left + 40, r.bottom - 38, 108),
        (r.right - 40, r.bottom - 36, 112),
        (r.left + 160, r.top + 44, 104),
        (r.right - 160, r.top + 44, 102),
      ];
      for (var i = 0; i < treeSpots.length; i++) {
        final t = treeSpots[i];
        _addTree(items, f, t.$1, t.$2, t.$3, 41 + i * 13);
      }
      // Flower beds.
      for (final (fx, fy) in [
        (cx - 148, r.bottom - 62),
        (cx + 148, r.bottom - 62),
        (cx - 132, cy - 58),
        (cx + 132, cy - 58),
      ]) {
        _addFlowerPatch(items, f, fx, fy, 25, (fx + fy).round());
      }
      // Benches facing the gazebo.
      _addLotBench(items, f, cx - 104, cy + 12, 1, 0);
      _addLotBench(items, f, cx + 104, cy + 12, -1, 0);
      _addLotBench(items, f, cx, cy + 84, 0, -1);
      // Lamps along the walk.
      _addLotLamp(items, f, cx - 46, r.bottom - 82, height: 128);
      _addLotLamp(items, f, cx + 46, r.bottom - 82, height: 128);
      _addLotLamp(items, f, r.left + 106, cy - 86, height: 124);
      // Small dock + ducks on the pond.
      final pondX = r.left + 112;
      final pondY = r.top + 74;
      _addSphere(
        items,
        f,
        pondX - 16,
        pondY + 4,
        4,
        5.5,
        const Color(0xFFF7F1E2),
        bias: 0.26,
        highlight: 0.6,
      );
      _addSphere(
        items,
        f,
        pondX + 18,
        pondY + 10,
        4,
        4.6,
        const Color(0xFFEDE4D0),
        bias: 0.26,
        highlight: 0.6,
      );
      _addReeds(items, f, pondX - 52, pondY + 24, 77, count: 5, height: 38);
      _addReeds(items, f, pondX + 54, pondY - 12, 91, count: 4, height: 34);

    case 'plaza':
      _addFountain(items, f, cx, cy + 18);
      // Corner trees.
      for (var i = 0; i < 4; i++) {
        final tx = i % 2 == 0 ? r.left + 44 : r.right - 44;
        final ty = i < 2 ? r.top + 82 : r.bottom - 62;
        _addTree(items, f, tx, ty, 104 + (i % 2) * 8, 21 + i * 9);
      }
      // Flower patches matching the ground beds.
      for (final (fx, fy) in [
        (r.left + 158, r.top + 74),
        (r.right - 158, r.top + 74),
        (r.left + 160, r.bottom - 66),
        (r.right - 160, r.bottom - 66),
        (cx - 88, r.top + 46),
        (cx + 88, r.top + 46),
      ]) {
        _addFlowerPatch(items, f, fx, fy, 26, (fx * 3 + fy).round());
      }
      // Benches facing the fountain.
      final fY = cy + 18;
      _addLotBench(items, f, cx - 128, fY, 1, 0);
      _addLotBench(items, f, cx + 128, fY, -1, 0);
      _addLotBench(items, f, cx, fY - 104, 0, 1);
      _addLotBench(items, f, cx, fY + 108, 0, -1);
      // Lamps at the corners of the central circle and near the entrance.
      _addLotLamp(items, f, cx - 96, fY - 76, height: 132);
      _addLotLamp(items, f, cx + 96, fY - 76, height: 132);
      _addLotLamp(items, f, cx - 96, fY + 84, height: 132);
      _addLotLamp(items, f, cx + 96, fY + 84, height: 132);
      _addLotLamp(items, f, cx - 120, r.top + 34, height: 122);
      _addLotLamp(items, f, cx + 120, r.top + 34, height: 122);
      // Stone bollards along the entrance walk.
      for (final sx in const [-64.0, 64.0]) {
        _addRectBlock(
          items,
          f,
          Rect.fromCenter(
            center: Offset(cx + sx, r.top + 96),
            width: 12,
            height: 12,
          ),
          0,
          26,
          const Color(0xFFC9BFA9),
          topColor: const Color(0xFFE2D9C6),
          plinth: const Color(0xFFA79C85),
          plinthH: 4,
        );
        _addSphere(
          items,
          f,
          cx + sx,
          r.top + 96,
          29,
          6,
          const Color(0xFFE8C25A),
          bias: 0.3,
          rim: const Color(0xFF8A6A1E),
        );
      }

    case 'beach':
      // Palms on the sand.
      final palmSpots = <(double, double, double)>[
        (r.left + 48, r.top + 144, 126),
        (r.right - 52, r.top + 140, 120),
        (r.left + 222, r.top + 114, 108),
        (r.left + 344, r.top + 112, 112),
      ];
      for (var i = 0; i < palmSpots.length; i++) {
        final p = palmSpots[i];
        _addPalmTree(items, f, p.$1, p.$2, p.$3, 13 + i * 7);
      }
      // Umbrellas with loungers and towels.
      final umbrellas = <(double, double, Color, Color)>[
        (
          r.left + 132,
          r.top + 138,
          const Color(0xFFE45858),
          const Color(0xFFFBF4E4),
        ),
        (
          r.right - 132,
          r.top + 138,
          const Color(0xFF2F8F9A),
          const Color(0xFFFBF4E4),
        ),
        (
          cx - 16,
          r.top + 150,
          const Color(0xFFF29E4C),
          const Color(0xFFFBF4E4),
        ),
      ];
      for (var i = 0; i < umbrellas.length; i++) {
        final u = umbrellas[i];
        _addBeachUmbrella(
          items,
          f,
          u.$1,
          u.$2,
          a: u.$3,
          b: u.$4,
          tilt: (i - 1) * 0.4,
        );
        _addLounger(
          items,
          f,
          u.$1 - 34,
          u.$2 + 18,
          0,
          -1,
          cushion: i == 1 ? const Color(0xFF4D96D8) : const Color(0xFFE9F2F4),
        );
        _addLounger(
          items,
          f,
          u.$1 + 34,
          u.$2 + 18,
          0,
          -1,
          cushion: i == 0 ? const Color(0xFFF7D154) : const Color(0xFF6BBF59),
        );
        // Towel.
        _addRectBlock(
          items,
          f,
          Rect.fromCenter(
            center: Offset(u.$1, u.$2 + 48),
            width: 28,
            height: 46,
          ),
          0,
          2,
          i == 0
              ? const Color(0xFF4D96D8)
              : (i == 1 ? const Color(0xFFE45858) : const Color(0xFF9B6BD6)),
          topColor: i == 0
              ? const Color(0xFF7FB4E8)
              : (i == 1 ? const Color(0xFFF08A84) : const Color(0xFFC4A6EC)),
          plinth: const Color(0xFF3C4A5C),
          plinthH: 1,
        );
      }
      // Beach balls and a sandcastle bucket near the boardwalk.
      _addBeachBall(items, f, cx + 66, r.top + 126, 14, 13);
      _addBeachBall(items, f, cx - 138, r.top + 164, 11, 10);
      // Sandcastle towers.
      for (final (sx, sy, sz) in [
        (r.right - 78, r.top + 104, 18.0),
        (r.right - 96, r.top + 108, 12.0),
        (r.right - 62, r.top + 110, 11.0),
      ]) {
        _addCylinder(
          items,
          f,
          cx: sx,
          cy: sy,
          radius: sz * 0.55,
          radiusTop: sz * 0.42,
          z0: 0,
          z1: sz,
          color: const Color(0xFFD9BF88),
          topColor: const Color(0xFFEAD5A6),
          segments: 10,
        );
      }
      // Lifeguard hut at the waterline.
      _addBeachHut(items, f, r.right - 118, r.top + 236);
      // Floating buoy.
      _addSphere(
        items,
        f,
        cx - 110,
        r.top + 232,
        8,
        9,
        const Color(0xFFE45858),
        bias: 0.3,
        rim: const Color(0xFFF7EFE0),
      );
      _addSphere(
        items,
        f,
        cx - 110,
        r.top + 232,
        14,
        4.5,
        const Color(0xFFF7EFE0),
        bias: 0.36,
      );
      // Surfboards stuck in the sand near the hut.
      for (final (bx, by, c) in [
        (r.right - 168, r.top + 194, const Color(0xFF4D96D8)),
        (r.right - 150, r.top + 202, const Color(0xFFF7D154)),
      ]) {
        final l = _Local(bx, by, 0, -1);
        _addOrientedBox(
          items,
          f,
          l,
          s0: -5,
          s1: 5,
          t0: -5,
          t1: 5,
          z0: 0,
          z1: 56,
          color: c,
          topColor: _tone(c, 0.2),
          cornice: const Color(0xFFF7EFE0),
          corniceH: 3,
        );
      }

    case 'fishing':
      // Sign on the bank near the deck.
      _addPostSign(
        items,
        f,
        x: cx + 116,
        y: r.top + 34,
        fx: 0,
        fy: 1,
        text: 'FISHING',
        board: const Color(0xFF3F5E78),
        ink: const Color(0xFFFFF3D6),
        width: 108,
        z0: 54,
        z1: 80,
      );
      // Trees on the banks.
      _addTree(items, f, r.left + 34, r.top + 36, 112, 31);
      _addTree(items, f, r.right - 36, r.top + 38, 108, 47);
      // Pier structure: raised deck, posts and rails.
      const deckTop = 7.0;
      _addRectBlock(
        items,
        f,
        Rect.fromLTWH(cx - 32, r.top + 46, 64, 202),
        deckTop - 6,
        deckTop,
        const Color(0xFFB58A5A),
        topColor: const Color(0xFFD0A674),
        plinth: const Color(0xFF7B5A37),
        plinthH: 2,
        finish: _WallFinish.wood,
      );
      _addRectBlock(
        items,
        f,
        Rect.fromLTWH(cx - 82, r.top + 244, 164, 62),
        deckTop - 6,
        deckTop,
        const Color(0xFFB58A5A),
        topColor: const Color(0xFFD0A674),
        plinth: const Color(0xFF7B5A37),
        plinthH: 2,
        finish: _WallFinish.wood,
      );
      _addRectBlock(
        items,
        f,
        Rect.fromLTWH(r.left + 8, r.top + 2, r.width - 16, 40),
        deckTop - 6,
        deckTop,
        const Color(0xFFB58A5A),
        topColor: const Color(0xFFD0A674),
        plinth: const Color(0xFF7B5A37),
        plinthH: 2,
        finish: _WallFinish.wood,
      );
      // Posts along the pier.
      for (final dx in const [-32.0, 32.0]) {
        for (final yy in [
          r.top + 52.0,
          r.top + 114.0,
          r.top + 176.0,
          r.top + 236.0,
          r.top + 296.0,
        ]) {
          _addRectBlock(
            items,
            f,
            Rect.fromCenter(center: Offset(cx + dx, yy), width: 8, height: 8),
            0,
            42,
            const Color(0xFF6B4A2E),
            topColor: const Color(0xFF8A6542),
            plinth: const Color(0xFF4A321E),
            plinthH: 6,
            finish: _WallFinish.wood,
            drawTop: true,
          );
        }
      }
      // Corner posts on the T platform.
      for (final dx in const [-82.0, 82.0]) {
        for (final yy in [r.top + 248, r.top + 304]) {
          _addRectBlock(
            items,
            f,
            Rect.fromCenter(center: Offset(cx + dx, yy), width: 9, height: 9),
            0,
            46,
            const Color(0xFF6B4A2E),
            topColor: const Color(0xFF8A6542),
            plinth: const Color(0xFF4A321E),
            plinthH: 6,
            finish: _WallFinish.wood,
          );
        }
      }
      // Rope rails along the pier sides (and a gap mid-way for fishing).
      for (final dx in const [-32.0, 32.0]) {
        _addPolyline3D(
          items,
          f,
          [
            (cx + dx, r.top + 56, 38),
            (cx + dx, r.top + 114, 34),
            (cx + dx, r.top + 176, 34),
            (cx + dx, r.top + 236, 38),
          ],
          color: const Color(0xFFD9C49A),
          widthWorld: 2.4,
          maxPx: 4,
          bias: 0.26,
        );
      }
      // Rowboat moored beside the T platform.
      _addRowboat(items, f, cx + 122, r.top + 282, 0.42);
      // Reeds and lily pads.
      _addReeds(items, f, r.left + 48, r.top + 150, 5, count: 6, height: 46);
      _addReeds(items, f, r.left + 70, r.top + 226, 11, count: 5, height: 40);
      _addReeds(items, f, r.right - 44, r.top + 168, 23, count: 6, height: 46);
      _addReeds(items, f, r.right - 58, r.top + 240, 29, count: 5, height: 42);
      _addReeds(items, f, r.left + 146, r.top + 64, 37, count: 4, height: 36);
      for (final (lx, ly, lr) in [
        (r.left + 104, r.top + 268, 13.0),
        (r.left + 132, r.top + 282, 10.0),
        (r.right - 100, r.top + 222, 12.0),
        (r.right - 78, r.top + 252, 9.0),
        (r.left + 150, r.top + 186, 11.0),
      ]) {
        _addGroundDisc(
          items,
          f,
          cx: lx,
          cy: ly,
          radius: lr,
          z: 0.6,
          color: const Color(0xFF4F8F4A),
          segments: 12,
          bias: 0.14,
        );
        // Tiny lotus flower.
        _addSphere(
          items,
          f,
          lx + lr * 0.2,
          ly,
          3.4,
          3.0,
          const Color(0xFFF3B7C6),
          bias: 0.26,
          highlight: 0.6,
        );
      }
      // Lamps on the deck and pier end.
      _addLotLamp(items, f, cx - 102, r.top + 24, height: 124);
      _addLotLamp(items, f, cx + 104, r.top + 24, height: 124);
      _addLotLamp(items, f, cx + 66, r.top + 262, height: 116);
      // Bench on the bank edge facing the water.
      _addLotBench(items, f, r.left + 62, r.top + 58, 0, 1);
      // Fish jumping ripple rings.
      for (var i = 0; i < 3; i++) {
        final ph = (f.time * 0.35 + i * 0.33) % 1.0;
        final fx = r.left + 176 + i * 84.0;
        final fy = r.top + 190 + (i % 2) * 40.0;
        _addGroundDisc(
          items,
          f,
          cx: fx,
          cy: fy,
          radius: 10 + ph * 22,
          z: 0.7,
          color: const Color(0xFFD6ECF9).withValues(alpha: (1 - ph) * 0.55),
          segments: 16,
          bias: 0.1,
        );
      }

    case 'amusement':
      // Entrance arches and bunting poles.
      _addPostSign(
        items,
        f,
        x: cx + 92,
        y: r.top + 36,
        fx: 0,
        fy: 1,
        text: 'FUN PARK',
        board: const Color(0xFFD4403A),
        ink: const Color(0xFFFFF3D6),
        width: 118,
        z0: 70,
        z1: 98,
        post: const Color(0xFF2F6E75),
      );
      // Big wheel in the east half.
      _addFerrisWheel(items, f, r.left + 414, cy - 8, radius: 98, hubZ: 170);
      // Carousel in the west half.
      _addCarousel(items, f, r.left + 180, cy + 26, radius: 62);
      // Ticket booth by the entrance path.
      _addTicketBooth(items, f, r.left + 74, r.top + 78);
      // Balloon cart and striped stalls.
      _addBalloonCart(items, f, r.left + 336, r.top + 78);
      _addFairTent(
        items,
        f,
        r.left + 272,
        r.top + 44,
        a: const Color(0xFFE45858),
      );
      _addFairTent(
        items,
        f,
        r.left + 476,
        r.bottom - 48,
        a: const Color(0xFF4D96D8),
      );
      // Lamp posts along the rainbow path.
      _addLotLamp(items, f, cx - 56, r.top + 78, height: 126);
      _addLotLamp(items, f, cx + 56, r.top + 78, height: 126);
      _addLotLamp(items, f, cx - 66, cy - 10, height: 126);
      _addLotLamp(items, f, cx + 66, cy - 10, height: 126);
      // Benches.
      _addLotBench(items, f, cx - 116, r.top + 96, 1, 0);
      _addLotBench(items, f, cx + 118, r.top + 98, -1, 0);
      _addLotBench(items, f, r.left + 308, cy - 6, 0, -1);
      // Trees at the corners.
      _addTree(items, f, r.left + 28, r.top + 146, 108, 53);
      _addTree(items, f, r.right - 30, r.top + 36, 104, 67);
      _addTree(items, f, r.right - 32, r.bottom - 34, 110, 73);
      // Pennant strings across the path.
      for (var row = 0; row < 2; row++) {
        final y0 = r.top + 120.0 + row * 84;
        final a = (cx - 110, y0, 148.0);
        final b = (cx + 110, y0, 148.0);
        _addPolyline3D(
          items,
          f,
          [a, (cx, y0, 132), b],
          color: const Color(0xFF3A3F48),
          widthWorld: 1.4,
          minPx: 0.6,
          maxPx: 2,
          bias: 0.2,
        );
        const flags = [
          Color(0xFFE45858),
          Color(0xFFF7D154),
          Color(0xFF4D96D8),
          Color(0xFF6BBF59),
          Color(0xFF9B6BD6),
        ];
        for (var i = 0; i < 9; i++) {
          final t = (i + 0.5) / 9;
          final fx = cx - 110 + 220 * t;
          final sag =
              132 + (148 - 132) * math.pow((2 * t - 1).abs(), 1.4).toDouble();
          final c = flags[i % flags.length];
          _addWorldPoly(
            items,
            f,
            [(fx - 5, y0, sag), (fx + 5, y0, sag), (fx, y0, sag - 12)],
            c,
            sortDepth: f.cam.depthOf(fx, y0) - 0.2,
            bias: 0.24,
          );
        }
      }
  }
}

// ---------------------------------------------------------------------------
// Amusement park interior: the same big rides the outdoor lot shows, placed
// inside the walkable park so the Ferris wheel and carousel are really there
// when the player goes in.
// ---------------------------------------------------------------------------

void _addAmusementParkInterior(
  List<_Item> items,
  _Frame f,
  InteriorLayout layout,
) {
  final w = layout.width;
  final h = layout.height;
  final cx = w / 2;
  // Big wheel in the east half, facing the entrance.
  _addFerrisWheel(items, f, w - 350, h * 0.46, radius: 94, hubZ: 166);
  // Carousel with horses in the west half.
  _addCarousel(items, f, 342, h * 0.47, radius: 58);
  // Candy-striped tents in the quiet corners.
  _addFairTent(items, f, 292, h * 0.20, a: const Color(0xFFE45858));
  _addFairTent(items, f, w - 300, h * 0.17, a: const Color(0xFF4D96D8));
  // Balloon cart near the right side of the midway.
  _addBalloonCart(items, f, w - 500, h * 0.80);
  // Corner trees.
  _addTree(items, f, 104, h * 0.14, 102, 51);
  _addTree(items, f, w - 92, h * 0.44, 104, 63);
  _addTree(items, f, 110, h * 0.82, 106, 57);
  // Lamp posts along the centre path.
  _addLotLamp(items, f, cx - 60, h * 0.56, height: 126);
  _addLotLamp(items, f, cx + 60, h * 0.56, height: 126);
  _addLotLamp(items, f, cx - 60, h * 0.76, height: 126);
  _addLotLamp(items, f, cx + 60, h * 0.76, height: 126);
  // Pennant strings across the midway path.
  const flags = [
    Color(0xFFE45858),
    Color(0xFFF7D154),
    Color(0xFF4D96D8),
    Color(0xFF6BBF59),
    Color(0xFF9B6BD6),
  ];
  for (final rowY in [h * 0.52, h * 0.72]) {
    final a = (cx - 140.0, rowY, 150.0);
    final b = (cx + 140.0, rowY, 150.0);
    _addPolyline3D(
      items,
      f,
      [a, (cx, rowY, 133), b],
      color: const Color(0xFF3A3F48),
      widthWorld: 1.4,
      minPx: 0.6,
      maxPx: 2,
      bias: 0.2,
    );
    for (var i = 0; i < 11; i++) {
      final t = (i + 0.5) / 11;
      final fx = cx - 140 + 280 * t;
      final sag =
          133 + (150 - 133) * math.pow((2 * t - 1).abs(), 1.4).toDouble();
      final c = flags[i % flags.length];
      _addWorldPoly(
        items,
        f,
        [(fx - 5, rowY, sag), (fx + 5, rowY, sag), (fx, rowY, sag - 12)],
        c,
        sortDepth: f.cam.depthOf(fx, rowY) - 0.2,
        bias: 0.24,
      );
    }
  }
}

// ---------------------------------------------------------------------------
// Centre fountain plaza with the LIFETRAIL billboard
// ---------------------------------------------------------------------------

/// Painted ground of the landmark centre fountain: circular paving rings,
/// radial joints, four compass paths and four curved flower beds.
void _paintCenterFountainGround(Canvas canvas, _Frame f) {
  const cx = kFountainX;
  const cy = kFountainY;
  _paintGroundEllipse(
    canvas,
    f,
    cx,
    cy,
    kFountainPlazaRadius,
    kFountainPlazaRadius,
    const Color(0xFFD6C9AE),
    z: 0.355,
    segments: 40,
  );
  _paintGroundEllipse(
    canvas,
    f,
    cx,
    cy,
    150,
    150,
    const Color(0xFFE3D8C0),
    z: 0.36,
    segments: 40,
  );
  _paintGroundEllipse(
    canvas,
    f,
    cx,
    cy,
    124,
    124,
    const Color(0xFFD6C9AE),
    z: 0.365,
    segments: 40,
  );
  _paintGroundEllipse(
    canvas,
    f,
    cx,
    cy,
    115,
    115,
    const Color(0xFFECE3CF),
    z: 0.37,
    segments: 40,
  );
  // Cardinal stone paths from the outer ring to the basin.
  for (var i = 0; i < 4; i++) {
    final a = i * math.pi / 2;
    final dx = math.cos(a);
    final dy = math.sin(a);
    final px = -dy;
    final py = dx;
    _paintGroundPoly(
      canvas,
      f,
      [
        (cx + dx * 110 + px * 16, cy + dy * 110 + py * 16),
        (
          cx + dx * kFountainPlazaRadius + px * 19,
          cy + dy * kFountainPlazaRadius + py * 19,
        ),
        (
          cx + dx * kFountainPlazaRadius - px * 19,
          cy + dy * kFountainPlazaRadius - py * 19,
        ),
        (cx + dx * 110 - px * 16, cy + dy * 110 - py * 16),
      ],
      const Color(0xFFEFE6D2),
      z: 0.375,
    );
  }
  // Radial paving joints around the walkway.
  for (var i = 0; i < 24; i++) {
    final a = i * 2 * math.pi / 24 + 0.07;
    final dx = math.cos(a);
    final dy = math.sin(a);
    _paintGroundLine(
      canvas,
      f,
      cx + dx * 117,
      cy + dy * 117,
      cx + dx * 158,
      cy + dy * 158,
      const Color(0xFFC2B08D),
      widthWorld: 1.2,
      z: 0.372,
    );
  }
  // Four curved flower beds on the diagonals: soil rim, lawn, then blossoms.
  for (var i = 0; i < 4; i++) {
    final mid = math.pi / 4 + i * math.pi / 2;
    const sweep = 0.66;
    final start = mid - sweep / 2;
    List<(double, double)> arc(double r) => [
      for (var k = 0; k <= 10; k++)
        (
          cx + math.cos(start + sweep * k / 10) * r,
          cy + math.sin(start + sweep * k / 10) * r,
        ),
    ];
    _paintGroundPoly(
      canvas,
      f,
      [...arc(144), ...arc(124).reversed],
      const Color(0xFF8B6C49),
      z: 0.38,
    );
    _paintGroundPoly(
      canvas,
      f,
      [...arc(141), ...arc(127).reversed],
      const Color(0xFF4F8B45),
      z: 0.385,
    );
    _paintGroundPoly(
      canvas,
      f,
      [...arc(138), ...arc(131).reversed],
      const Color(0xFF63A65A),
      z: 0.39,
    );
  }
}

/// Adds the 3D centre fountain: flower blossoms, benches, lamps, the stone
/// basin with animated water and jets, the single-post stand and the
/// LIFETRAIL billboard screen on both faces.
void _addCenterFountain(List<_Item> items, _Frame f) {
  const cx = kFountainX;
  const cy = kFountainY;
  const stone = Color(0xFFCFC5B2);
  const stoneLight = Color(0xFFE9E1CF);
  const water = Color(0xFF3F97C9);
  final cam = f.cam;
  final dist = math.sqrt(
    (cx - cam.x) * (cx - cam.x) + (cy - cam.y) * (cy - cam.y),
  );

  // Blossoms along the four curved beds.
  if (dist < 1200) {
    final rnd = math.Random(1907);
    const petals = [
      Color(0xFFF06A8A),
      Color(0xFFFFD34D),
      Color(0xFFFFF6E8),
      Color(0xFFC79EF0),
      Color(0xFFFF9D4D),
    ];
    const bedR = 134.0;
    const bedSweep = 0.66;
    for (var i = 0; i < 4; i++) {
      final mid = math.pi / 4 + i * math.pi / 2;
      final start = mid - bedSweep / 2;
      final n = dist < 700 ? 16 : 10;
      for (var k = 0; k < n; k++) {
        final a = start + bedSweep * (k + 0.5) / n;
        final r = bedR + (rnd.nextDouble() - 0.5) * 12;
        final c = petals[(k + i * 2) % petals.length];
        _addSphere(
          items,
          f,
          cx + math.cos(a) * r,
          cy + math.sin(a) * r,
          8 + rnd.nextDouble() * 4,
          2.8 + rnd.nextDouble() * 1.2,
          c,
          bias: 0.2 + k * 0.002,
          highlight: 0.6,
          rim: _tone(c, -0.24),
          minRadiusPx: 1.0,
        );
      }
    }
  }

  // Benches on the outer ring at the diagonals, facing the fountain.
  for (var i = 0; i < 4; i++) {
    final a = math.pi / 4 + i * math.pi / 2;
    final bx = cx + math.cos(a) * 151;
    final by = cy + math.sin(a) * 151;
    if (_inView(f, bx, by, 50, maxDistance: 1600)) {
      _addLotBench(items, f, bx, by, -math.cos(a), -math.sin(a), width: 66);
    }
  }

  // Plaza lamps between the paths and beds (a pinwheel, so the cardinal
  // approaches to the fountain stay open).
  for (var i = 0; i < 4; i++) {
    final a = i * math.pi / 2 + 1.2566;
    final lx = cx + math.cos(a) * 152;
    final ly = cy + math.sin(a) * 152;
    if (_inView(f, lx, ly, 40, maxDistance: 1500)) {
      _addLotLamp(items, f, lx, ly, height: 128);
    }
  }

  // Stone basin wall and rim.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: kFountainBasinRadius,
    z0: 0,
    z1: 16,
    color: stone,
    topColor: stoneLight,
    segments: 28,
    bias: 0.02,
  );

  // Pool water with concentric tones and drifting ripples.
  _addGroundDisc(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: kFountainWaterRadius,
    z: 14.4,
    color: const Color(0xFF2D7FB0),
    segments: 28,
    bias: 0.16,
  );
  _addGroundDisc(
    items,
    f,
    cx: cx - 8,
    cy: cy - 8,
    radius: 78,
    z: 14.7,
    color: water,
    segments: 24,
    bias: 0.18,
  );
  _addGroundDisc(
    items,
    f,
    cx: cx - 18,
    cy: cy - 16,
    radius: 48,
    z: 15.0,
    color: const Color(0xFF63B2DB).withValues(alpha: 0.75),
    segments: 20,
    bias: 0.2,
  );
  if (dist < 1400) {
    for (var k = 0; k < 3; k++) {
      final ph = (f.time * 0.20 + k / 3) % 1.0;
      final rr = 34 + ph * 58;
      final pts = <_P3>[
        for (var i = 0; i <= 28; i++)
          (
            cx + math.cos(i * 2 * math.pi / 28) * rr,
            cy + math.sin(i * 2 * math.pi / 28) * rr,
            15.3,
          ),
      ];
      _addPolyline3D(
        items,
        f,
        pts,
        color: const Color(0xFFFFFFFF).withValues(alpha: 0.34 * (1 - ph)),
        widthWorld: 1.8,
        minPx: 1,
        maxPx: 3,
        bias: 0.22,
      );
    }
  }

  // Ring of water jets: outer circle and inner circle, plus flying droplets.
  if (dist < 1400) {
    void jetRing(int count, double r0, double r1, double height) {
      for (var i = 0; i < count; i++) {
        final a = i * 2 * math.pi / count + 0.11;
        final dx = math.cos(a);
        final dy = math.sin(a);
        final phase = 0.85 + 0.15 * math.sin(f.time * 2.6 + i * 0.7);
        final pts = <_P3>[];
        for (var s = 0; s <= 4; s++) {
          final t = s / 4;
          final r = r0 + (r1 - r0) * t;
          final z = 16 + height * math.sin(t * math.pi) * phase;
          pts.add((cx + dx * r, cy + dy * r, z));
        }
        _addPolyline3D(
          items,
          f,
          pts,
          color: const Color(0xFFD2EEFB).withValues(alpha: 0.7),
          widthWorld: 1.6,
          minPx: 1,
          maxPx: 3,
          bias: 0.34,
        );
        final ph = (f.time * 1.1 + i * 0.37) % 1.0;
        final r = r0 + (r1 - r0) * ph;
        final z = 16 + height * math.sin(ph * math.pi) + 1.5;
        _addSphere(
          items,
          f,
          cx + dx * r,
          cy + dy * r,
          z,
          1.4,
          const Color(0xFFD8F0FA),
          bias: 0.36,
          highlight: 0.9,
          minRadiusPx: 0.4,
        );
      }
    }

    final near = dist < 800;
    jetRing(near ? 24 : 12, 91, 87, 30);
    jetRing(near ? 12 : 6, 54, 50, 20);
  } else {
    // Far away the jets read as one soft white mist over the pool.
    _addGlow(
      items,
      f,
      cx,
      cy,
      28,
      84,
      const Color(0xFFDFF3FC).withValues(alpha: 0.30),
      bias: 0.3,
    );
  }
  // Mist haze over the basin.
  if (dist < 1200) {
    _addGlow(
      items,
      f,
      cx,
      cy,
      36,
      92,
      const Color(0xFFDFF3FC).withValues(alpha: 0.16),
      bias: 0.32,
    );
  }

  // Stone plinth and metal mounting base in the water.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 31,
    z0: 8,
    z1: 26,
    color: stone,
    topColor: stoneLight,
    segments: 22,
    bias: 0.05,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 22,
    z0: 26,
    z1: 32,
    color: _tone(stone, -0.08),
    topColor: stoneLight,
    segments: 18,
    bias: 0.07,
  );

  // Tall single-post stand holding the screen above the fountain.
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 15,
    radiusTop: 12,
    z0: 32,
    z1: 44,
    color: const Color(0xFF6D7A87),
    topColor: const Color(0xFF98A5B1),
    segments: 16,
    bias: 0.09,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 10.5,
    radiusTop: 9,
    z0: 44,
    z1: kFountainBillboardBottom - 8,
    color: const Color(0xFF8C99A6),
    topColor: const Color(0xFFB7C2CC),
    segments: 14,
    bias: 0.11,
  );
  _addCylinder(
    items,
    f,
    cx: cx,
    cy: cy,
    radius: 11,
    radiusTop: 17,
    z0: kFountainBillboardBottom - 8,
    z1: kFountainBillboardBottom,
    color: const Color(0xFF5F6C79),
    topColor: const Color(0xFF93A0AC),
    segments: 16,
    bias: 0.13,
  );
  // Yoke beam under the screen.
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(center: const Offset(cx, cy), width: 118, height: 10),
    kFountainBillboardBottom - 4,
    kFountainBillboardBottom + 2,
    const Color(0xFF4C5A68),
    topColor: const Color(0xFF7D8B99),
    depthBias: 0.05,
  );

  // Slim brushed-metal housing for the screen.
  _addRectBlock(
    items,
    f,
    Rect.fromCenter(
      center: const Offset(cx, cy),
      width: kFountainBillboardWidth,
      height: 10,
    ),
    kFountainBillboardBottom,
    kFountainBillboardTop,
    const Color(0xFF34424F),
    topColor: const Color(0xFF4E5E6E),
    cornice: const Color(0xFFB9C6D2),
    corniceH: 3,
    plinth: const Color(0xFF121A24),
    plinthH: 3,
    depthBias: 0.08,
  );

  // Screen faces (both sides) carrying the LIFETRAIL artwork.
  const screenW = 148.0;
  const screenH = 74.0;
  final midZ = (kFountainBillboardBottom + kFountainBillboardTop) / 2;
  final screenZ0 = midZ - screenH / 2;
  final screenZ1 = midZ + screenH / 2;
  final art = _billboardArt();
  for (final side in const [1.0, -1.0]) {
    final yFace = cy + side * 5.25;
    final leftX = side > 0 ? cx - screenW / 2 : cx + screenW / 2;
    final rightX = side > 0 ? cx + screenW / 2 : cx - screenW / 2;
    final faceDepth = cam.depthOf(cx, yFace);
    if (art != null) {
      final vs = [
        cam.toCam(leftX, yFace, screenZ1),
        cam.toCam(rightX, yFace, screenZ1),
        cam.toCam(rightX, yFace, screenZ0),
        cam.toCam(leftX, yFace, screenZ0),
      ];
      _addTexturedQuad(
        items,
        f,
        vs,
        const [Offset(0, 0), Offset(1, 0), Offset(1, 1), Offset(0, 1)],
        art,
        depthBias: 0.6,
        sortDepth: faceDepth - 0.05,
      );
    } else {
      // Fallback without a texture: dark screen panel plus the wordmark.
      _addWorldPoly(
        items,
        f,
        [
          (leftX, yFace, screenZ0),
          (rightX, yFace, screenZ0),
          (rightX, yFace, screenZ1),
          (leftX, yFace, screenZ1),
        ],
        const Color(0xFF0B2444),
        sortDepth: faceDepth - 0.05,
        bias: 0.6,
      );
      _addSignText(
        items,
        f,
        wx: cx,
        wy: yFace,
        wz: midZ,
        wallDepth: faceDepth - 0.35,
        text: 'LIFETRAIL',
        width: screenW - 16,
        height: 30,
        color: Colors.white,
        weight: FontWeight.w900,
      );
    }
  }
  // Screen glow at dusk and night.
  if (f.lampsOn) {
    _addGlow(
      items,
      f,
      cx,
      cy,
      midZ,
      112,
      const Color(0xFF44D4FF).withValues(alpha: 0.20),
      bias: 0.9,
    );
  }
}

// ---------------------------------------------------------------------------
// Circular ring highway and central park ground (first-person view)
// ---------------------------------------------------------------------------

/// Paints one circular band (annulus) on the ground as small quads, so the
/// ring highway, sidewalks and park promenades read correctly from eye level.
void _paintRingBand(
  Canvas canvas,
  _Frame f,
  double inner,
  double outer,
  Color color, {
  double z = 0.30,
  int segments = 96,
  double maxDistance = 2600,
}) {
  for (var i = 0; i < segments; i++) {
    final a0 = i * 2 * math.pi / segments;
    final a1 = (i + 1) * 2 * math.pi / segments;
    final am = (a0 + a1) * 0.5;
    final midR = (inner + outer) * 0.5;
    final mx = kFountainX + math.cos(am) * midR;
    final my = kFountainY + math.sin(am) * midR;
    final segLen = 2 * math.pi * outer / segments;
    if (!_inView(
      f,
      mx,
      my,
      segLen * 0.65 + (outer - inner) * 0.5,
      maxDistance: maxDistance,
    )) {
      continue;
    }
    final x0 = math.cos(a0);
    final y0 = math.sin(a0);
    final x1 = math.cos(a1);
    final y1 = math.sin(a1);
    _paintGroundPoly(
      canvas,
      f,
      [
        (kFountainX + x0 * inner, kFountainY + y0 * inner),
        (kFountainX + x0 * outer, kFountainY + y0 * outer),
        (kFountainX + x1 * outer, kFountainY + y1 * outer),
        (kFountainX + x1 * inner, kFountainY + y1 * inner),
      ],
      color,
      z: z,
    );
  }
}

/// Painted ground of the circular ring highway, its sidewalks and the park
/// footpaths around the centre fountain.
void _paintTownRingGround(Canvas canvas, _Frame f) {
  const mown = Color(0x1A5F8A45);

  // Soft mown-grass rings in the central park.
  for (final r in const [215.0, 330.0]) {
    _paintRingBand(canvas, f, r - 30, r + 30, mown, z: 0.285);
  }

  // Park promenades (two paved rings).
  const pathColor = Color(0xFFDCD2BB);
  const pathEdge = Color(0xFFB7AA8E);
  for (final (r, w) in [
    (kParkWalkInnerRadius, 44.0),
    (kParkWalkOuterRadius, 48.0),
  ]) {
    _paintRingBand(canvas, f, r - w / 2, r + w / 2, pathColor, z: 0.295);
    _paintRingBand(
      canvas,
      f,
      r - w / 2 - 1.4,
      r - w / 2 + 1.4,
      pathEdge,
      z: 0.296,
      segments: 80,
    );
    _paintRingBand(
      canvas,
      f,
      r + w / 2 - 1.4,
      r + w / 2 + 1.4,
      pathEdge,
      z: 0.296,
      segments: 80,
    );
  }

  // Eight radial paths from the fountain plaza to the inner ring sidewalk.
  const hw = kParkPathHalfWidth;
  const r0 = kFountainPlazaRadius + 8.0;
  const r1 = kParkRadius;
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4;
    final ux = math.cos(a);
    final uy = math.sin(a);
    final nx = -uy;
    final ny = ux;
    final midR = (r0 + r1) * 0.5;
    if (!_inView(
      f,
      kFountainX + ux * midR,
      kFountainY + uy * midR,
      (r1 - r0) * 0.5 + 30,
      maxDistance: 2600,
    )) {
      continue;
    }
    _paintGroundPoly(
      canvas,
      f,
      [
        (kFountainX + ux * r0 + nx * hw, kFountainY + uy * r0 + ny * hw),
        (kFountainX + ux * r1 + nx * hw, kFountainY + uy * r1 + ny * hw),
        (kFountainX + ux * r1 - nx * hw, kFountainY + uy * r1 - ny * hw),
        (kFountainX + ux * r0 - nx * hw, kFountainY + uy * r0 - ny * hw),
      ],
      pathColor,
      z: 0.297,
    );
  }

  // Ring sidewalks, one band inside the road and one band outside it.
  const sidewalk = Color(0xFFC9C4B8);
  _paintRingBand(canvas, f, kParkRadius, kRingInnerRadius, sidewalk, z: 0.30);
  _paintRingBand(
    canvas,
    f,
    kRingOuterRadius,
    kRingOuterSidewalkRadius,
    sidewalk,
    z: 0.30,
  );

  // Ring asphalt.
  _paintRingBand(
    canvas,
    f,
    kRingInnerRadius,
    kRingOuterRadius,
    const Color(0xFF4A4A4A),
    z: 0.305,
  );

  // Kerb lines and solid road shoulders.
  for (final (r, color, w) in [
    (kParkRadius, const Color(0xFF9C978C), 3.0),
    (kRingInnerRadius, const Color(0xFFEDEDED), 5.0),
    (kRingOuterRadius, const Color(0xFFEDEDED), 5.0),
    (kRingOuterSidewalkRadius, const Color(0xFF9C978C), 3.0),
  ]) {
    _paintRingBand(
      canvas,
      f,
      r - w / 2,
      r + w / 2,
      color,
      z: 0.31,
      segments: 80,
    );
  }

  // Dashed centre line between the two ring lanes, with the same dash
  // length and gap as the town highways.
  const dashLength = 90.0;
  const dashGap = 70.0;
  const centreR = kRingCenterRadius;
  final dashCount = (kRingCircumference / (dashLength + dashGap)).floor();
  final period = 2 * math.pi / dashCount;
  final sweep = dashLength / kRingCenterRadius;
  for (var i = 0; i < dashCount; i++) {
    final a0 = i * period;
    final a1 = a0 + sweep;
    final am = (a0 + a1) * 0.5;
    if (!_inView(
      f,
      kFountainX + math.cos(am) * centreR,
      kFountainY + math.sin(am) * centreR,
      90,
      maxDistance: 2600,
    )) {
      continue;
    }
    final x0 = math.cos(a0);
    final y0 = math.sin(a0);
    final x1 = math.cos(a1);
    final y1 = math.sin(a1);
    _paintGroundPoly(
      canvas,
      f,
      [
        (kFountainX + x0 * (centreR - 4), kFountainY + y0 * (centreR - 4)),
        (kFountainX + x0 * (centreR + 4), kFountainY + y0 * (centreR + 4)),
        (kFountainX + x1 * (centreR + 4), kFountainY + y1 * (centreR + 4)),
        (kFountainX + x1 * (centreR - 4), kFountainY + y1 * (centreR - 4)),
      ],
      const Color(0xFFF2F2F2),
      z: 0.315,
    );
  }
}

/// Straight roads that join the ring highway to the town grid. They follow
/// the top-down backdrop: footpaths, asphalt, then dashed centre lines, all
/// painted after the ring so each road opens the ring's kerb.
void _paintRingConnectorsGround(Canvas canvas, _Frame f) {
  void rect(Rect r, Color color, double z) {
    final half = math.sqrt(r.width * r.width + r.height * r.height) * 0.5 + 20;
    if (!_inView(f, r.center.dx, r.center.dy, half, maxDistance: 2600)) {
      return;
    }
    _paintGroundPoly(canvas, f, _rectCorners(r), color, z: z);
  }

  for (final s in buildRingConnectorSidewalks()) {
    rect(Rect.fromLTWH(s.x, s.y, s.w, s.h), Color(s.color), 0.32);
  }
  final roads = buildRingConnectorRoads();
  for (final r in roads) {
    rect(r, const Color(0xFF4A4A4A), 0.322);
  }

  // Dashed centre lines, matching the top-down map.
  const dash = Color(0xFFF2F2F2);
  const dashLength = 90.0;
  const gap = 70.0;
  for (final r in roads) {
    if (r.height > r.width) {
      for (
        var y = r.top + 40;
        y + dashLength <= r.bottom;
        y += dashLength + gap
      ) {
        if (centerDistance(r.center.dx, y + dashLength / 2) <
            kRingOuterSidewalkRadius) {
          continue;
        }
        rect(Rect.fromLTWH(r.center.dx - 4, y, 8, dashLength), dash, 0.325);
      }
    } else {
      for (
        var x = r.left + 40;
        x + dashLength <= r.right;
        x += dashLength + gap
      ) {
        if (centerDistance(x + dashLength / 2, r.center.dy) <
            kRingOuterSidewalkRadius) {
          continue;
        }
        rect(Rect.fromLTWH(x, r.center.dy - 4, dashLength, 8), dash, 0.325);
      }
    }
  }
}
