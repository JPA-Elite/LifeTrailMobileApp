part of 'first_person_view.dart';

// ---------------------------------------------------------------------------
// Vehicles: procedural 3D models for every VehicleKind
// ---------------------------------------------------------------------------

Color _vehicleBody(VehicleComponent v) => switch (v.kind) {
  VehicleKind.car => v.color,
  VehicleKind.tractor => const Color(0xFF5CB82E),
  VehicleKind.bus => const Color(0xFFF5BF18),
  VehicleKind.truck => const Color(0xFFFF8A2B),
  VehicleKind.ambulance => const Color(0xFFF4F1EC),
  VehicleKind.fireTruck => const Color(0xFFD5281E),
  VehicleKind.van => const Color(0xFF7FD8C8),
  VehicleKind.bicycle => v.color,
};

void _addWheelDisc(
  List<_Item> items,
  _Frame f, {
  required _P3 center,
  required double ux,
  required double uy,
  required double radius,
  Color rimColor = const Color(0xFFB9C0C6),
  bool spokes = true,
}) {
  final depth = f.cam.depthOf(center.$1, center.$2);
  _addDisc3D(
    items,
    f,
    center: center,
    ux: ux,
    uy: uy,
    radius: radius,
    color: const Color(0xFF1B1D21),
    segments: 18,
    bias: 0.2,
    sortDepth: depth,
    strokeColor: const Color(0xFF0D0F12),
    strokeWidth: 2.2,
  );
  _addDisc3D(
    items,
    f,
    center: center,
    ux: ux,
    uy: uy,
    radius: radius * 0.56,
    color: rimColor,
    segments: 14,
    bias: 0.27,
    sortDepth: depth,
    strokeColor: _tone(rimColor, -0.36),
    strokeWidth: 1.4,
  );
  if (spokes) {
    _addDisc3D(
      items,
      f,
      center: center,
      ux: ux,
      uy: uy,
      radius: radius * 0.2,
      color: _tone(rimColor, -0.3),
      segments: 10,
      bias: 0.33,
      sortDepth: depth,
    );
  }
}

void _addVehicleWheels(
  List<_Item> items,
  _Frame f,
  _Local l, {
  required double halfWidth,
  required List<(double, double)> wheels,
  Color rimColor = const Color(0xFFB9C0C6),
  bool spokes = true,
}) {
  for (final (s, radius) in wheels) {
    for (final side in const [-1.0, 1.0]) {
      // Only draw the wheel faces on the side of the body the camera sees.
      final vis =
          (f.cam.x - l.cx) * l.rx * side + (f.cam.y - l.cy) * l.ry * side;
      if (vis <= 0) continue;
      final center = l.p(s, side * (halfWidth + 0.9), radius);
      _addWheelDisc(
        items,
        f,
        center: center,
        ux: l.fx,
        uy: l.fy,
        radius: radius,
        rimColor: rimColor,
        spokes: spokes,
      );
    }
  }
}

void _addLampGlow(
  List<_Item> items,
  _Frame f,
  _P3 p, {
  double radius = 24,
  Color? color,
}) {
  if (!f.lampsOn) return;
  _addGlow(
    items,
    f,
    p.$1,
    p.$2,
    p.$3,
    radius,
    (color ?? const Color(0xFFFFF0B8)).withValues(alpha: 0.36),
    bias: 0.8,
  );
}

// --- Car -------------------------------------------------------------------

void _addCarModel(
  List<_Item> items,
  _Frame f,
  _Local l,
  double len,
  double wid,
  VehicleComponent v,
) {
  final body = _vehicleBody(v);
  final dark = _tone(body, -0.16);
  final light = _tone(body, 0.16);
  const glass = Color(0xFF243548);
  const glassLight = Color(0xFF3D556E);
  final halfW = wid / 2;
  final wheelR = math.max(9.5, wid * 0.155);
  final chassisTop = wheelR * 2 + 0.5;
  final hoodTop = chassisTop + 5;
  final cabinTop = chassisTop + 19;

  _addVehicleWheels(
    items,
    f,
    l,
    halfWidth: halfW,
    wheels: [(-len * 0.30, wheelR), (len * 0.30, wheelR)],
  );
  // Bumpers.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -len / 2 - 2,
    s1: len / 2 + 2,
    t0: -halfW - 1,
    t1: halfW + 1,
    z0: wheelR + 1,
    z1: chassisTop,
    color: _tone(body, -0.3),
    topColor: _tone(body, -0.12),
    plinth: const Color(0xFF22262B),
    plinthH: 2.5,
  );
  // Lower body.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -len / 2,
    s1: len / 2,
    t0: -halfW,
    t1: halfW,
    z0: wheelR + 2,
    z1: chassisTop,
    color: body,
    sideColors: {
      _BoxSide.front: _tone(body, 0.08),
      _BoxSide.back: _tone(body, -0.12),
      _BoxSide.left: _tone(body, 1.0),
      _BoxSide.right: _tone(body, -0.1),
    },
    topColor: light,
    cornice: light,
    corniceH: 2.4,
    plinth: dark,
    plinthH: 4,
    drawTop: false,
  );
  // Hood (front) and trunk (rear) decks.
  _addOrientedBox(
    items,
    f,
    l,
    s0: len * 0.16,
    s1: len / 2 - 1,
    t0: -halfW + 1.5,
    t1: halfW - 1.5,
    z0: chassisTop,
    z1: hoodTop,
    color: body,
    topColor: light,
    plinth: dark,
    plinthH: 2,
    cornice: light,
    corniceH: 1.4,
    drawTop: true,
  );
  _addOrientedBox(
    items,
    f,
    l,
    s0: -len / 2 + 1,
    s1: -len * 0.16,
    t0: -halfW + 1.5,
    t1: halfW - 1.5,
    z0: chassisTop,
    z1: hoodTop + 1,
    color: body,
    topColor: light,
    plinth: dark,
    plinthH: 2,
    drawTop: true,
  );
  // Greenhouse cabin: glass box with body-coloured roof and pillars.
  final cabS0 = -len * 0.20;
  final cabS1 = len * 0.17;
  final cabT = halfW - 4;
  _addOrientedBox(
    items,
    f,
    l,
    s0: cabS0,
    s1: cabS1,
    t0: -cabT,
    t1: cabT,
    z0: chassisTop,
    z1: cabinTop,
    color: glass,
    sideColors: {
      _BoxSide.front: glassLight,
      _BoxSide.back: glass,
      _BoxSide.left: glass,
      _BoxSide.right: _tone(glass, -0.16),
    },
    topColor: light,
    cornice: body,
    corniceH: 4.2,
    plinth: body,
    plinthH: 2.2,
    panels: {
      _BoxSide.front: const [
        _Panel(
          u: 5,
          z: 0,
          w: 1,
          h: 1,
          color: Colors.transparent,
          bias: 0.04,
        ),
      ],
      _BoxSide.left: [
        _Panel(
          u: 5,
          z: 4,
          w: (cabT * 2 - 16) * 0.44,
          h: cabinTop - chassisTop - 9,
          color: glassLight,
          bias: 0.06,
        ),
        _Panel(
          u: (cabT * 2 - 10) * 0.52,
          z: 4,
          w: (cabT * 2 - 16) * 0.44,
          h: cabinTop - chassisTop - 9,
          color: _tone(glassLight, -0.1),
          bias: 0.06,
        ),
      ],
      _BoxSide.right: [
        _Panel(
          u: 5,
          z: 4,
          w: (cabT * 2 - 16) * 0.44,
          h: cabinTop - chassisTop - 9,
          color: glassLight,
          bias: 0.06,
        ),
        _Panel(
          u: (cabT * 2 - 10) * 0.52,
          z: 4,
          w: (cabT * 2 - 16) * 0.44,
          h: cabinTop - chassisTop - 9,
          color: _tone(glassLight, -0.08),
          bias: 0.06,
        ),
      ],
    },
    drawTop: true,
  );
  // Front/rear details on the body faces.
  final faces = _orientedBoxFaces(
    l,
    -len / 2,
    len / 2,
    -halfW,
    halfW,
    chassisTop,
  );
  final frontPanels = <_Panel>[
    // Grille.
    _Panel(
      u: halfW - 11,
      z: 2,
      w: 22,
      h: chassisTop - 4.5,
      color: const Color(0xFF1A1F25),
      bias: 0.1,
    ),
    _Panel(
      u: halfW - 8,
      z: 4,
      w: 16,
      h: 1.6,
      color: _tone(body, 0.24),
      bias: 0.12,
    ),
    // Headlights.
    _Panel(
      u: 4,
      z: 3.5,
      w: 10,
      h: 5.5,
      color: const Color(0xFFFFF3C4),
      bias: 0.1,
    ),
    _Panel(
      u: halfW * 2 - 14,
      z: 3.5,
      w: 10,
      h: 5.5,
      color: const Color(0xFFFFF3C4),
      bias: 0.1,
    ),
    // Licence plate.
    _Panel(
      u: halfW - 8,
      z: 0.8,
      w: 16,
      h: 3.2,
      color: const Color(0xFFE8E8E0),
      bias: 0.12,
    ),
  ];
  final rearPanels = <_Panel>[
    _Panel(
      u: 4,
      z: 4,
      w: 9,
      h: 5,
      color: v.braking ? const Color(0xFFFF5A46) : const Color(0xFFB3261D),
      bias: 0.1,
    ),
    _Panel(
      u: halfW * 2 - 13,
      z: 4,
      w: 9,
      h: 5,
      color: v.braking ? const Color(0xFFFF5A46) : const Color(0xFFB3261D),
      bias: 0.1,
    ),
    _Panel(
      u: halfW - 8,
      z: 0.8,
      w: 16,
      h: 3.2,
      color: const Color(0xFFE8E8E0),
      bias: 0.12,
    ),
  ];
  _addWall3(
    items,
    f,
    faces.front,
    wheelR + 2,
    chassisTop,
    _tone(body, 0.08),
    panels: frontPanels,
    wall: false,
    chunk: 999,
  );
  _addWall3(
    items,
    f,
    faces.back,
    wheelR + 2,
    chassisTop,
    _tone(body, -0.12),
    panels: rearPanels,
    wall: false,
    chunk: 999,
  );
  // Headlight glows at night and brake-light glow.
  if (f.lampsOn) {
    for (final side in const [-1.0, 1.0]) {
      final p = l.p(len / 2 + 1, side * (halfW - 9), wheelR + 6);
      _addLampGlow(items, f, p, radius: 22);
      _addSphere(
        items,
        f,
        p.$1,
        p.$2,
        p.$3,
        2.6,
        const Color(0xFFFFF3C4),
        bias: 0.5,
        highlight: 1.0,
      );
    }
  }
  if (v.braking) {
    for (final side in const [-1.0, 1.0]) {
      final p = l.p(-len / 2 - 1, side * (halfW - 9), wheelR + 6);
      _addGlow(
        items,
        f,
        p.$1,
        p.$2,
        p.$3,
        18,
        const Color(0xFFFF4A36).withValues(alpha: 0.45),
        bias: 0.7,
      );
    }
  }
  // Side mirrors.
  for (final side in const [-1.0, 1.0]) {
    final p = l.p(cabS1 - 3, side * (halfW + 2.6), chassisTop + 10);
    _addSphere(
      items,
      f,
      p.$1,
      p.$2,
      p.$3,
      3.2,
      body,
      bias: 0.34,
      highlight: 0.6,
    );
  }
}

// --- Bus (school bus) ------------------------------------------------------

void _addBusModel(
  List<_Item> items,
  _Frame f,
  _Local l,
  double len,
  double wid,
) {
  const body = Color(0xFFF5BF18);
  const dark = Color(0xFFB98A10);
  const light = Color(0xFFFFD85A);
  const glass = Color(0xFF243548);
  final halfW = wid / 2;
  final wheelR = 13.0;
  final baseZ = 15.0;
  final topZ = 76.0;
  final noseLen = 26.0;
  _addVehicleWheels(
    items,
    f,
    l,
    halfWidth: halfW,
    wheels: [(-len * 0.30, wheelR), (len * 0.32, wheelR)],
    rimColor: const Color(0xFFE8E2D0),
  );
  // Main body.
  final bodyS1 = len / 2 - noseLen;
  final sideWindows = <_Panel>[];
  const winCount = 6;
  final usable = (bodyS1 - (-len / 2)) - 22;
  final each = usable / winCount;
  for (var i = 0; i < winCount; i++) {
    final u = 11 + i * each + 2;
    sideWindows.add(
      _Panel(
        u: u,
        z: 41,
        w: each - 5,
        h: 22,
        color: _tone(glass, i.isEven ? 0.0 : 0.08),
        bias: 0.08,
      ),
    );
  }
  _addOrientedBox(
    items,
    f,
    l,
    s0: -len / 2,
    s1: bodyS1,
    t0: -halfW,
    t1: halfW,
    z0: baseZ,
    z1: topZ,
    color: body,
    sideColors: {
      _BoxSide.front: light,
      _BoxSide.back: _tone(body, -0.12),
      _BoxSide.left: body,
      _BoxSide.right: _tone(body, -0.1),
    },
    topColor: light,
    cornice: light,
    corniceH: 4,
    plinth: dark,
    plinthH: 5,
    panels: {
      _BoxSide.left: sideWindows,
      _BoxSide.right: [
        for (final p in sideWindows)
          _Panel(u: p.u, z: p.z, w: p.w, h: p.h, color: p.color, bias: p.bias),
      ],
      _BoxSide.back: [
        _Panel(
          u: halfW - 15,
          z: 44,
          w: 30,
          h: 18,
          color: glass,
          bias: 0.08,
        ),
        _Panel(
          u: 5,
          z: 24,
          w: 8,
          h: 9,
          color: const Color(0xFFD5281E),
          bias: 0.08,
        ),
        _Panel(
          u: halfW * 2 - 13,
          z: 24,
          w: 8,
          h: 9,
          color: const Color(0xFFD5281E),
          bias: 0.08,
        ),
      ],
    },
    drawTop: true,
  );
  // Black rub rails along the sides.
  for (final z in const [27.0, 33.0]) {
    for (final side in const [-1.0, 1.0]) {
      final vis = (f.cam.x - l.cx) * l.rx * side + (f.cam.y - l.cy) * l.ry * side;
      if (vis <= 0) continue;
      final p0 = l.p(-len / 2 + 3, side * (halfW + 0.4), z);
      final p1 = l.p(bodyS1 - 3, side * (halfW + 0.4), z);
      _addPolyline3D(
        items,
        f,
        [p0, p1],
        color: const Color(0xFF1D1F22),
        widthWorld: 3.4,
        minPx: 1.2,
        maxPx: 7,
        bias: 0.34,
      );
    }
  }
  // Hood / engine nose.
  _addOrientedBox(
    items,
    f,
    l,
    s0: bodyS1,
    s1: len / 2,
    t0: -halfW + 5,
    t1: halfW - 5,
    z0: baseZ - 1,
    z1: 54,
    color: body,
    sideColors: {
      _BoxSide.front: light,
      _BoxSide.left: body,
      _BoxSide.right: _tone(body, -0.1),
      _BoxSide.back: dark,
    },
    topColor: light,
    cornice: light,
    corniceH: 3,
    plinth: dark,
    plinthH: 5,
    drawTop: true,
  );
  // Windshield and grille on the nose front.
  final noseFront = _orientedBoxFaces(
    l,
    bodyS1,
    len / 2,
    -halfW + 5,
    halfW - 5,
    54,
  ).front;
  _addWall3(
    items,
    f,
    noseFront,
    baseZ - 1,
    54,
    body,
    wall: false,
    chunk: 999,
    panels: [
      _Panel(
        u: 6,
        z: 19,
        w: halfW * 2 - 22,
        h: 18,
        color: glass,
        bias: 0.1,
      ),
      _Panel(
        u: 8,
        z: 21,
        w: (halfW * 2 - 26) * 0.42,
        h: 13,
        color: _tone(glass, 0.16),
        bias: 0.13,
      ),
      _Panel(
        u: halfW - 15,
        z: 6,
        w: 30,
        h: 10,
        color: const Color(0xFF1A1D21),
        bias: 0.1,
      ),
      _Panel(
        u: 4,
        z: 12,
        w: 9,
        h: 6,
        color: const Color(0xFFFFF3C4),
        bias: 0.1,
      ),
      _Panel(
        u: halfW * 2 - 18,
        z: 12,
        w: 9,
        h: 6,
        color: const Color(0xFFFFF3C4),
        bias: 0.1,
      ),
    ],
  );
  // Front bumper.
  _addOrientedBox(
    items,
    f,
    l,
    s0: len / 2 - 2,
    s1: len / 2 + 4,
    t0: -halfW + 1,
    t1: halfW - 1,
    z0: 11,
    z1: 19,
    color: const Color(0xFF2E3237),
    topColor: const Color(0xFF4A5058),
  );
  // Roof hatches.
  for (final s in [-len * 0.24, len * 0.05]) {
    _addOrientedBox(
      items,
      f,
      l,
      s0: s - 10,
      s1: s + 10,
      t0: -11,
      t1: 11,
      z0: topZ,
      z1: topZ + 3.5,
      color: light,
      topColor: Colors.white,
      drawTop: true,
    );
  }
  // "SCHOOL BUS" style side board.
  final sideFace = _orientedBoxFaces(
    l,
    -len / 2,
    bodyS1,
    -halfW,
    halfW,
    topZ,
  ).left;
  final sp = _facePoint(sideFace, bodyS1 * 0.5 + len * 0.25, topZ - 6, 0.8);
  final d = f.cam.depthOf(sp.$1, sp.$2);
  _addSignText(
    items,
    f,
    wx: sp.$1,
    wy: sp.$2,
    wz: sp.$3,
    wallDepth: d,
    text: 'SCHOOL BUS',
    width: 92,
    height: 9,
    color: const Color(0xFF1E2124),
  );
}

// --- Truck (box truck) -----------------------------------------------------

void _addTruckModel(
  List<_Item> items,
  _Frame f,
  _Local l,
  double len,
  double wid,
) {
  const body = Color(0xFFFF8A2B);
  const dark = Color(0xFFC86516);
  const light = Color(0xFFFFA95A);
  const glass = Color(0xFF243548);
  final halfW = wid / 2;
  const wheelR = 13.5;
  const baseZ = 16.0;
  final cabLen = 54.0;
  final cargoS1 = len / 2 - cabLen - 4;
  _addVehicleWheels(
    items,
    f,
    l,
    halfWidth: halfW,
    wheels: [(-len * 0.30, wheelR), (len * 0.28, wheelR)],
  );
  // Cargo box.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -len / 2,
    s1: cargoS1,
    t0: -halfW,
    t1: halfW,
    z0: baseZ,
    z1: 86,
    color: body,
    sideColors: {
      _BoxSide.front: light,
      _BoxSide.back: _tone(body, -0.12),
      _BoxSide.left: body,
      _BoxSide.right: _tone(body, -0.12),
    },
    topColor: light,
    cornice: const Color(0xFFF4EFE4),
    corniceH: 5,
    plinth: dark,
    plinthH: 6,
    panels: {
      _BoxSide.left: [
        _Panel(
          u: 10,
          z: baseZ + 8,
          w: (cargoS1 + len / 2) - 20,
          h: 22,
          color: const Color(0xFFF7F2E8),
          bias: 0.07,
        ),
        _Panel(
          u: 14,
          z: baseZ + 13,
          w: 52,
          h: 12,
          color: body,
          bias: 0.09,
        ),
      ],
      _BoxSide.right: [
        _Panel(
          u: 10,
          z: baseZ + 8,
          w: (cargoS1 + len / 2) - 20,
          h: 22,
          color: const Color(0xFFEDE7DC),
          bias: 0.07,
        ),
        _Panel(
          u: 14,
          z: baseZ + 13,
          w: 52,
          h: 12,
          color: _tone(body, -0.06),
          bias: 0.09,
        ),
      ],
      _BoxSide.back: [
        _Panel(
          u: 5,
          z: baseZ + 4,
          w: halfW * 2 - 10,
          h: 62,
          color: const Color(0xFFCFC8BA),
          bias: 0.08,
        ),
        for (var i = 1; i < 7; i++)
          _Panel(
            u: 5,
            z: baseZ + 4 + i * 8.8,
            w: halfW * 2 - 10,
            h: 1.8,
            color: const Color(0xFF918A7E),
            bias: 0.1,
          ),
        _Panel(
          u: halfW - 9,
          z: baseZ + 3,
          w: 18,
          h: 3.4,
          color: const Color(0xFF3D4148),
          bias: 0.12,
        ),
        _Panel(
          u: 5,
          z: baseZ + 2,
          w: 8,
          h: 7,
          color: const Color(0xFFD5281E),
          bias: 0.11,
        ),
        _Panel(
          u: halfW * 2 - 13,
          z: baseZ + 2,
          w: 8,
          h: 7,
          color: const Color(0xFFD5281E),
          bias: 0.11,
        ),
      ],
    },
    drawTop: true,
  );
  // Cab.
  final cabS0 = len / 2 - cabLen;
  _addOrientedBox(
    items,
    f,
    l,
    s0: cabS0,
    s1: len / 2,
    t0: -halfW + 2,
    t1: halfW - 2,
    z0: baseZ - 2,
    z1: 68,
    color: body,
    sideColors: {
      _BoxSide.front: light,
      _BoxSide.back: dark,
      _BoxSide.left: body,
      _BoxSide.right: _tone(body, -0.1),
    },
    topColor: light,
    cornice: light,
    corniceH: 4,
    plinth: dark,
    plinthH: 5,
    panels: {
      _BoxSide.front: const [
        _Panel(u: 6, z: 30, w: 45, h: 24, color: glass, bias: 0.08),
        _Panel(u: 8, z: 44, w: 41, h: 8, color: Color(0xFF3D556E), bias: 0.1),
        _Panel(u: 6, z: 10, w: 45, h: 12, color: Color(0xFF23272C), bias: 0.08),
        _Panel(u: 3, z: 14, w: 8, h: 6, color: Color(0xFFFFF3C4), bias: 0.1),
        _Panel(u: 46, z: 14, w: 8, h: 6, color: Color(0xFFFFF3C4), bias: 0.1),
        _Panel(u: 12, z: 4, w: 33, h: 4, color: Color(0xFFE8E8E0), bias: 0.1),
      ],
      _BoxSide.left: const [
        _Panel(u: 8, z: 30, w: 30, h: 24, color: glass, bias: 0.08),
      ],
      _BoxSide.right: const [
        _Panel(u: 8, z: 30, w: 30, h: 24, color: glass, bias: 0.08),
      ],
    },
    drawTop: true,
  );
  // Front bumper.
  _addOrientedBox(
    items,
    f,
    l,
    s0: len / 2 - 1,
    s1: len / 2 + 3,
    t0: -halfW + 2,
    t1: halfW - 2,
    z0: 11,
    z1: 18,
    color: const Color(0xFF2E3237),
    topColor: const Color(0xFF4A5058),
  );
  // Exhaust stack behind the cab.
  _addPolyline3D(
    items,
    f,
    [
      l.p(cargoS1 + 1, halfW - 4, 20),
      l.p(cargoS1 + 1, halfW - 4, 92),
    ],
    color: const Color(0xFF8A9199),
    widthWorld: 4,
    minPx: 1.4,
    maxPx: 6,
    bias: 0.3,
  );
  if (f.lampsOn) {
    for (final side in const [-1.0, 1.0]) {
      final p = l.p(len / 2 + 2, side * (halfW - 9), 30);
      _addLampGlow(items, f, p, radius: 24);
      _addSphere(
        items,
        f,
        p.$1,
        p.$2,
        p.$3,
        2.8,
        const Color(0xFFFFF3C4),
        bias: 0.5,
        highlight: 1.0,
      );
    }
  }
}

// --- Van -------------------------------------------------------------------

void _addVanModel(
  List<_Item> items,
  _Frame f,
  _Local l,
  double len,
  double wid,
) {
  const body = Color(0xFF7FD8C8);
  const dark = Color(0xFF4FA79A);
  const light = Color(0xFFA6E8DC);
  const glass = Color(0xFF243548);
  final halfW = wid / 2;
  const wheelR = 12.0;
  const baseZ = 13.0;
  const topZ = 66.0;
  _addVehicleWheels(
    items,
    f,
    l,
    halfWidth: halfW,
    wheels: [(-len * 0.31, wheelR), (len * 0.31, wheelR)],
    rimColor: const Color(0xFFD9DDE0),
  );
  _addOrientedBox(
    items,
    f,
    l,
    s0: -len / 2,
    s1: len / 2 - 10,
    t0: -halfW,
    t1: halfW,
    z0: baseZ,
    z1: topZ,
    color: body,
    sideColors: {
      _BoxSide.front: light,
      _BoxSide.back: _tone(body, -0.12),
      _BoxSide.left: body,
      _BoxSide.right: _tone(body, -0.1),
    },
    topColor: light,
    cornice: light,
    corniceH: 4,
    plinth: dark,
    plinthH: 5,
    panels: {
      _BoxSide.left: const [
        _Panel(u: 12, z: 34, w: 28, h: 20, color: glass, bias: 0.08),
        _Panel(u: 44, z: 34, w: 28, h: 20, color: glass, bias: 0.08),
        _Panel(u: 76, z: 34, w: 18, h: 20, color: glass, bias: 0.08),
        _Panel(u: 6, z: 20, w: 104, h: 5, color: light, bias: 0.07),
      ],
      _BoxSide.right: const [
        _Panel(u: 12, z: 34, w: 28, h: 20, color: glass, bias: 0.08),
        _Panel(u: 44, z: 34, w: 28, h: 20, color: glass, bias: 0.08),
        _Panel(u: 76, z: 34, w: 18, h: 20, color: glass, bias: 0.08),
        _Panel(u: 6, z: 20, w: 104, h: 5, color: light, bias: 0.07),
      ],
    },
    drawTop: true,
  );
  // Sloped hood/nose.
  _addOrientedBox(
    items,
    f,
    l,
    s0: len / 2 - 12,
    s1: len / 2 + 1,
    t0: -halfW + 1.5,
    t1: halfW - 1.5,
    z0: baseZ,
    z1: 44,
    color: body,
    sideColors: {
      _BoxSide.front: light,
      _BoxSide.left: body,
      _BoxSide.right: _tone(body, -0.1),
      _BoxSide.back: dark,
    },
    topColor: light,
    cornice: light,
    corniceH: 3,
    plinth: dark,
    plinthH: 5,
    drawTop: true,
  );
  final frontFace = _orientedBoxFaces(
    l,
    -len / 2,
    len / 2 - 10,
    -halfW,
    halfW,
    topZ,
  ).front;
  // Windshield spans the cab front.
  _addWall3(
    items,
    f,
    frontFace,
    44,
    topZ - 4,
    light,
    wall: false,
    chunk: 999,
    panels: [
      _Panel(
        u: 7,
        z: 46,
        w: halfW * 2 - 14,
        h: 16,
        color: glass,
        bias: 0.1,
      ),
      _Panel(
        u: 9,
        z: 51,
        w: halfW * 2 - 18,
        h: 6,
        color: _tone(glass, 0.16),
        bias: 0.13,
      ),
    ],
  );
  final noseFace = _orientedBoxFaces(
    l,
    len / 2 - 12,
    len / 2 + 1,
    -halfW + 1.5,
    halfW - 1.5,
    44,
  ).front;
  _addWall3(
    items,
    f,
    noseFace,
    baseZ,
    44,
    light,
    wall: false,
    chunk: 999,
    panels: const [
      _Panel(u: 10, z: 4, w: 42, h: 8, color: Color(0xFF23272C), bias: 0.1),
      _Panel(u: 3, z: 8, w: 7, h: 5, color: Color(0xFFFFF3C4), bias: 0.1),
      _Panel(u: 52, z: 8, w: 7, h: 5, color: Color(0xFFFFF3C4), bias: 0.1),
      _Panel(u: 20, z: 1.5, w: 22, h: 3, color: Color(0xFFE8E8E0), bias: 0.1),
    ],
  );
  // Rear doors details.
  final backFace = _orientedBoxFaces(
    l,
    -len / 2,
    len / 2 - 10,
    -halfW,
    halfW,
    topZ,
  ).back;
  _addWall3(
    items,
    f,
    backFace,
    34,
    topZ - 4,
    _tone(body, -0.12),
    wall: false,
    chunk: 999,
    panels: [
      _Panel(
        u: 7,
        z: 38,
        w: halfW * 2 - 14,
        h: 18,
        color: glass,
        bias: 0.09,
      ),
      _Panel(
        u: 6,
        z: 22,
        w: 7,
        h: 8,
        color: const Color(0xFFD5281E),
        bias: 0.09,
      ),
      _Panel(
        u: halfW * 2 - 13,
        z: 22,
        w: 7,
        h: 8,
        color: const Color(0xFFD5281E),
        bias: 0.09,
      ),
      _Panel(
        u: halfW - 8,
        z: 18,
        w: 16,
        h: 3.2,
        color: const Color(0xFFE8E8E0),
        bias: 0.1,
      ),
    ],
  );
  if (f.lampsOn) {
    for (final side in const [-1.0, 1.0]) {
      final p = l.p(len / 2 + 2, side * (halfW - 8), 24);
      _addLampGlow(items, f, p, radius: 22);
    }
  }
}

// --- Ambulance -------------------------------------------------------------

void _addAmbulanceModel(
  List<_Item> items,
  _Frame f,
  _Local l,
  double len,
  double wid,
) {
  const body = Color(0xFFF4F1EC);
  const dark = Color(0xFFC9C4BA);
  const light = Color(0xFFFFFFFF);
  const red = Color(0xFFD5281E);
  const glass = Color(0xFF243548);
  final halfW = wid / 2;
  const wheelR = 12.0;
  const baseZ = 14.0;
  final boxS1 = len / 2 - 48;
  _addVehicleWheels(
    items,
    f,
    l,
    halfWidth: halfW,
    wheels: [(-len * 0.31, wheelR), (len * 0.27, wheelR)],
    rimColor: const Color(0xFFD9DDE0),
  );
  // Box body.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -len / 2,
    s1: boxS1,
    t0: -halfW,
    t1: halfW,
    z0: baseZ,
    z1: 76,
    color: body,
    sideColors: {
      _BoxSide.front: light,
      _BoxSide.back: _tone(body, -0.1),
      _BoxSide.left: body,
      _BoxSide.right: _tone(body, -0.06),
    },
    topColor: light,
    cornice: light,
    corniceH: 4,
    plinth: dark,
    plinthH: 6,
    drawTop: true,
    panels: {
      _BoxSide.left: [
        _Panel(
          u: 0,
          z: 38,
          w: boxS1 + len / 2,
          h: 10,
          color: red,
          bias: 0.07,
        ),
        _Panel(
          u: boxS1 * 0.5 + len * 0.18,
          z: 52,
          w: 20,
          h: 6,
          color: red,
          bias: 0.08,
        ),
        _Panel(
          u: boxS1 * 0.5 + len * 0.18 + 7,
          z: 45,
          w: 6,
          h: 20,
          color: red,
          bias: 0.08,
        ),
        _Panel(
          u: 8,
          z: 52,
          w: 20,
          h: 14,
          color: glass,
          bias: 0.08,
        ),
      ],
      _BoxSide.right: [
        _Panel(
          u: 0,
          z: 38,
          w: boxS1 + len / 2,
          h: 10,
          color: red,
          bias: 0.07,
        ),
        _Panel(
          u: boxS1 * 0.5 + len * 0.18,
          z: 52,
          w: 20,
          h: 6,
          color: red,
          bias: 0.08,
        ),
        _Panel(
          u: boxS1 * 0.5 + len * 0.18 + 7,
          z: 45,
          w: 6,
          h: 20,
          color: red,
          bias: 0.08,
        ),
        _Panel(
          u: 8,
          z: 52,
          w: 20,
          h: 14,
          color: glass,
          bias: 0.08,
        ),
      ],
      _BoxSide.back: const [
        _Panel(u: 8, z: 48, w: 30, h: 18, color: glass, bias: 0.08),
        _Panel(u: 26, z: 24, w: 26, h: 7, color: red, bias: 0.08),
        _Panel(u: 35.5, z: 14.5, w: 7, h: 26, color: red, bias: 0.08),
        _Panel(u: 4, z: 30, w: 6, h: 8, color: Color(0xFFD5281E), bias: 0.08),
        _Panel(u: 58, z: 30, w: 6, h: 8, color: Color(0xFFD5281E), bias: 0.08),
      ],
    },
  );
  // Cab.
  final cabS0 = boxS1;
  _addOrientedBox(
    items,
    f,
    l,
    s0: cabS0,
    s1: len / 2,
    t0: -halfW + 2,
    t1: halfW - 2,
    z0: baseZ,
    z1: 62,
    color: body,
    sideColors: {
      _BoxSide.front: light,
      _BoxSide.back: dark,
      _BoxSide.left: body,
      _BoxSide.right: _tone(body, -0.06),
    },
    topColor: light,
    cornice: light,
    corniceH: 3.5,
    plinth: dark,
    plinthH: 5,
    panels: {
      _BoxSide.front: const [
        _Panel(u: 6, z: 28, w: 46, h: 22, color: glass, bias: 0.08),
        _Panel(u: 8, z: 41, w: 42, h: 7, color: Color(0xFF3D556E), bias: 0.1),
        _Panel(u: 8, z: 12, w: 42, h: 8, color: Color(0xFF23272C), bias: 0.08),
        _Panel(u: 3, z: 15, w: 7, h: 5, color: Color(0xFFFFF3C4), bias: 0.1),
        _Panel(u: 48, z: 15, w: 7, h: 5, color: Color(0xFFFFF3C4), bias: 0.1),
      ],
      _BoxSide.left: const [
        _Panel(u: 7, z: 28, w: 28, h: 22, color: glass, bias: 0.08),
      ],
      _BoxSide.right: const [
        _Panel(u: 7, z: 28, w: 28, h: 22, color: glass, bias: 0.08),
      ],
    },
    drawTop: true,
  );
  // Red side stripe on the cab.
  for (final side in const [-1.0, 1.0]) {
    final vis = (f.cam.x - l.cx) * l.rx * side + (f.cam.y - l.cy) * l.ry * side;
    if (vis <= 0) continue;
    final a = l.p(cabS0 + 2, side * (halfW - 1.6), 22);
    final b = l.p(len / 2 - 2, side * (halfW - 1.6), 22);
    _addPolyline3D(
      items,
      f,
      [a, b],
      color: red,
      widthWorld: 5.5,
      minPx: 1.4,
      maxPx: 8,
      bias: 0.34,
    );
  }
  // Roof light bar.
  final lightBar = l.p(boxS1 + 20, 0, 66);
  _addOrientedBox(
    items,
    f,
    l,
    s0: boxS1 + 10,
    s1: boxS1 + 30,
    t0: -12,
    t1: 12,
    z0: 62,
    z1: 69,
    color: const Color(0xFF2C333B),
    topColor: const Color(0xFF4A525C),
    drawTop: true,
  );
  final flash = (f.time * 2.2).floor().isEven;
  final leftC = flash ? const Color(0xFFFF4A36) : const Color(0xFF3B6BFF);
  final rightC = flash ? const Color(0xFF3B6BFF) : const Color(0xFFFF4A36);
  _addOrientedBox(
    items,
    f,
    l,
    s0: boxS1 + 12,
    s1: boxS1 + 28,
    t0: -10,
    t1: -2,
    z0: 69,
    z1: 74,
    color: leftC,
    topColor: _tone(leftC, 0.3),
    drawTop: true,
  );
  _addOrientedBox(
    items,
    f,
    l,
    s0: boxS1 + 12,
    s1: boxS1 + 28,
    t0: 2,
    t1: 10,
    z0: 69,
    z1: 74,
    color: rightC,
    topColor: _tone(rightC, 0.3),
    drawTop: true,
  );
  for (final (t, c) in [(-6.0, leftC), (6.0, rightC)]) {
    final p = l.p(boxS1 + 20, t, 73);
    _addGlow(
      items,
      f,
      p.$1,
      p.$2,
      p.$3,
      26,
      c.withValues(alpha: 0.5),
      bias: 0.9,
    );
  }
  _addLampGlow(items, f, l.p(boxS1 + 9, 0, 76), radius: 20, color: const Color(0xFF6FA8FF));
  assert(lightBar.$3 > 0);
  if (f.lampsOn) {
    for (final side in const [-1.0, 1.0]) {
      final p = l.p(len / 2 + 2, side * (halfW - 9), 22);
      _addLampGlow(items, f, p, radius: 22);
    }
  }
}

// --- Fire truck ------------------------------------------------------------

void _addFireTruckModel(
  List<_Item> items,
  _Frame f,
  _Local l,
  double len,
  double wid,
) {
  const body = Color(0xFFD5281E);
  const dark = Color(0xFF9B1810);
  const light = Color(0xFFF04A3E);
  const silver = Color(0xFFC6CDD2);
  const glass = Color(0xFF243548);
  final halfW = wid / 2;
  const wheelR = 13.5;
  const baseZ = 15.0;
  const topZ = 82.0;
  _addVehicleWheels(
    items,
    f,
    l,
    halfWidth: halfW,
    wheels: [(-len * 0.30, wheelR), (len * 0.31, wheelR)],
    rimColor: const Color(0xFFE0E4E6),
  );
  // Main body + cab (boxy).
  _addOrientedBox(
    items,
    f,
    l,
    s0: -len / 2,
    s1: len / 2,
    t0: -halfW,
    t1: halfW,
    z0: baseZ,
    z1: topZ,
    color: body,
    sideColors: {
      _BoxSide.front: light,
      _BoxSide.back: _tone(body, -0.12),
      _BoxSide.left: body,
      _BoxSide.right: _tone(body, -0.1),
    },
    topColor: light,
    cornice: silver,
    corniceH: 5,
    plinth: dark,
    plinthH: 6,
    drawTop: true,
    panels: {
      _BoxSide.front: [
        _Panel(u: 5, z: 44, w: halfW * 2 - 10, h: 24, color: glass, bias: 0.08),
        _Panel(u: 8, z: 58, w: halfW * 2 - 16, h: 7, color: const Color(0xFF3D556E), bias: 0.1),
        _Panel(u: 7, z: 26, w: halfW * 2 - 14, h: 9, color: const Color(0xFF24282D), bias: 0.08),
        _Panel(u: 3, z: 29, w: 7, h: 5, color: const Color(0xFFFFF3C4), bias: 0.1),
        _Panel(u: halfW * 2 - 10, z: 29, w: 7, h: 5, color: const Color(0xFFFFF3C4), bias: 0.1),
        _Panel(u: 12, z: 15, w: halfW * 2 - 24, h: 3.4, color: const Color(0xFFE8E8E0), bias: 0.1),
      ],
      _BoxSide.back: [
        _Panel(u: 0, z: 42, w: 10, h: 28, color: dark, bias: 0.08),
        _Panel(
          u: 0,
          z: 24,
          w: halfW * 2,
          h: 12,
          color: const Color(0xFFF4F1EC),
          bias: 0.07,
        ),
        _Panel(u: 3, z: 30, w: 7, h: 8, color: const Color(0xFF8F1710), bias: 0.1),
        _Panel(
          u: halfW * 2 - 10,
          z: 30,
          w: 7,
          h: 8,
          color: const Color(0xFF8F1710),
          bias: 0.1,
        ),
      ],
      _BoxSide.left: const [
        _Panel(u: 0, z: 40, w: 132, h: 11, color: Color(0xFFF4F1EC), bias: 0.07),
        _Panel(u: 8, z: 24, w: 24, h: 26, color: Color(0xFF8F1710), bias: 0.07),
        _Panel(u: 10, z: 26, w: 20, h: 1.6, color: Color(0xFFC6CDD2), bias: 0.09),
        _Panel(u: 10, z: 32, w: 20, h: 1.6, color: Color(0xFFC6CDD2), bias: 0.09),
        _Panel(u: 10, z: 38, w: 20, h: 1.6, color: Color(0xFFC6CDD2), bias: 0.09),
        _Panel(u: 38, z: 24, w: 24, h: 26, color: Color(0xFF8F1710), bias: 0.07),
        _Panel(u: 40, z: 26, w: 20, h: 1.6, color: Color(0xFFC6CDD2), bias: 0.09),
        _Panel(u: 40, z: 32, w: 20, h: 1.6, color: Color(0xFFC6CDD2), bias: 0.09),
        _Panel(u: 40, z: 38, w: 20, h: 1.6, color: Color(0xFFC6CDD2), bias: 0.09),
        _Panel(u: 76, z: 44, w: 28, h: 22, color: glass, bias: 0.08),
      ],
      _BoxSide.right: const [
        _Panel(u: 0, z: 40, w: 132, h: 11, color: Color(0xFFF4F1EC), bias: 0.07),
        _Panel(u: 8, z: 24, w: 24, h: 26, color: Color(0xFF8F1710), bias: 0.07),
        _Panel(u: 10, z: 26, w: 20, h: 1.6, color: Color(0xFFC6CDD2), bias: 0.09),
        _Panel(u: 10, z: 32, w: 20, h: 1.6, color: Color(0xFFC6CDD2), bias: 0.09),
        _Panel(u: 10, z: 38, w: 20, h: 1.6, color: Color(0xFFC6CDD2), bias: 0.09),
        _Panel(u: 38, z: 24, w: 24, h: 26, color: Color(0xFF8F1710), bias: 0.07),
        _Panel(u: 40, z: 26, w: 20, h: 1.6, color: Color(0xFFC6CDD2), bias: 0.09),
        _Panel(u: 40, z: 32, w: 20, h: 1.6, color: Color(0xFFC6CDD2), bias: 0.09),
        _Panel(u: 40, z: 38, w: 20, h: 1.6, color: Color(0xFFC6CDD2), bias: 0.09),
        _Panel(u: 76, z: 44, w: 28, h: 22, color: glass, bias: 0.08),
      ],
    },
  );
  // Side cab windows (both sides near the front).
  for (final side in const [-1.0, 1.0]) {
    final p = l.p(len * 0.36, side * (halfW + 0.5), 55);
    final d = f.cam.depthOf(p.$1, p.$2);
    _addWorldPoly(
      items,
      f,
      [
        l.p(len * 0.28, side * (halfW + 0.5), 44),
        l.p(len * 0.46, side * (halfW + 0.5), 44),
        l.p(len * 0.46, side * (halfW + 0.5), 68),
        l.p(len * 0.28, side * (halfW + 0.5), 68),
      ],
      glass,
      sortDepth: d,
      bias: 0.1,
    );
  }
  // Aerial ladder on the roof.
  final ladderZ = topZ + 6;
  final halfL = len * 0.42;
  final ladderW = 16.0;
  final rungCount = 9;
  for (final t in [-ladderW, ladderW]) {
    _addPolyline3D(
      items,
      f,
      [
        l.p(-halfL, t, ladderZ),
        l.p(halfL, t, ladderZ + 16),
      ],
      color: silver,
      widthWorld: 3.4,
      minPx: 1.4,
      maxPx: 6,
      bias: 0.34,
    );
  }
  for (var i = 0; i < rungCount; i++) {
    final t0 = i / (rungCount - 1);
    final s = -halfL + 2 * halfL * t0;
    final z = ladderZ + 16 * t0;
    _addPolyline3D(
      items,
      f,
      [
        l.p(s, -ladderW, z),
        l.p(s, ladderW, z),
      ],
      color: _tone(silver, 0.1),
      widthWorld: 2.2,
      minPx: 1,
      maxPx: 4,
      bias: 0.34,
    );
  }
  // Ladder turntable base.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -12,
    s1: 12,
    t0: -14,
    t1: 14,
    z0: topZ,
    z1: topZ + 6,
    color: const Color(0xFF3C434B),
    topColor: const Color(0xFF5A626C),
    drawTop: true,
  );
  // Light bar on the cab roof.
  _addOrientedBox(
    items,
    f,
    l,
    s0: len / 2 - 32,
    s1: len / 2 - 16,
    t0: -14,
    t1: 14,
    z0: topZ,
    z1: topZ + 5,
    color: const Color(0xFF2C333B),
    topColor: const Color(0xFF4A525C),
  );
  final flash = (f.time * 2.4).floor().isEven;
  final lc = flash ? const Color(0xFFFF4A36) : const Color(0xFF3B6BFF);
  final rc = flash ? const Color(0xFF3B6BFF) : const Color(0xFFFF4A36);
  _addOrientedBox(
    items,
    f,
    l,
    s0: len / 2 - 30,
    s1: len / 2 - 18,
    t0: -12,
    t1: -2,
    z0: topZ + 5,
    z1: topZ + 10,
    color: lc,
    topColor: _tone(lc, 0.3),
  );
  _addOrientedBox(
    items,
    f,
    l,
    s0: len / 2 - 30,
    s1: len / 2 - 18,
    t0: 2,
    t1: 12,
    z0: topZ + 5,
    z1: topZ + 10,
    color: rc,
    topColor: _tone(rc, 0.3),
  );
  for (final (t, c) in [(-7.0, lc), (7.0, rc)]) {
    final p = l.p(len / 2 - 24, t, topZ + 9);
    _addGlow(
      items,
      f,
      p.$1,
      p.$2,
      p.$3,
      28,
      c.withValues(alpha: 0.5),
      bias: 0.9,
    );
  }
  // Rear bumper step.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -len / 2 - 4,
    s1: -len / 2 + 1,
    t0: -halfW + 2,
    t1: halfW - 2,
    z0: baseZ - 4,
    z1: baseZ + 3,
    color: silver,
    topColor: _tone(silver, 0.24),
  );
  if (f.lampsOn) {
    for (final side in const [-1.0, 1.0]) {
      final p = l.p(len / 2 + 2, side * (halfW - 9), 31);
      _addLampGlow(items, f, p, radius: 22);
    }
  }
}

// --- Tractor ---------------------------------------------------------------

void _addTractorModel(
  List<_Item> items,
  _Frame f,
  _Local l,
  double len,
  double wid,
) {
  const body = Color(0xFF5CB82E);
  const dark = Color(0xFF3A8218);
  const light = Color(0xFF7ED04E);
  const yellow = Color(0xFFE8C13A);
  const glass = Color(0xFF2A3D4E);
  final halfW = wid / 2;
  final rearR = wid * 0.33;
  final frontR = wid * 0.17;
  final rearS = -len * 0.16;
  final frontS = len * 0.32;
  // Big rear wheels and small front wheels.
  for (final side in const [-1.0, 1.0]) {
    final vis = (f.cam.x - l.cx) * l.rx * side + (f.cam.y - l.cy) * l.ry * side;
    if (vis <= 0) continue;
    _addWheelDisc(
      items,
      f,
      center: l.p(rearS, side * (halfW * 0.72), rearR),
      ux: l.fx,
      uy: l.fy,
      radius: rearR,
      rimColor: yellow,
    );
    _addWheelDisc(
      items,
      f,
      center: l.p(frontS, side * (halfW * 0.56), frontR),
      ux: l.fx,
      uy: l.fy,
      radius: frontR,
      rimColor: yellow,
    );
  }
  // Rear fenders.
  for (final side in const [-1.0, 1.0]) {
    final vis = (f.cam.x - l.cx) * l.rx * side + (f.cam.y - l.cy) * l.ry * side;
    if (vis <= 0) continue;
    _addDisc3D(
      items,
      f,
      center: l.p(rearS, side * (halfW * 0.74), rearR * 0.5),
      ux: l.fx,
      uy: l.fy,
      radius: rearR * 1.16,
      color: body,
      segments: 16,
      bias: 0.12,
    );
    _addDisc3D(
      items,
      f,
      center: l.p(rearS, side * (halfW * 0.76), rearR * 0.5),
      ux: l.fx,
      uy: l.fy,
      radius: rearR * 0.98,
      color: const Color(0xFF1B1D21),
      segments: 16,
      bias: 0.16,
    );
  }
  // Chassis and engine hood.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -len * 0.42,
    s1: frontS + 8,
    t0: -halfW * 0.34,
    t1: halfW * 0.34,
    z0: rearR * 0.9,
    z1: rearR * 0.9 + 16,
    color: dark,
    topColor: light,
    drawTop: true,
  );
  _addOrientedBox(
    items,
    f,
    l,
    s0: len * 0.02,
    s1: frontS + 10,
    t0: -halfW * 0.32,
    t1: halfW * 0.32,
    z0: rearR * 0.9 + 10,
    z1: rearR * 0.9 + 40,
    color: body,
    sideColors: {
      _BoxSide.front: light,
      _BoxSide.back: dark,
      _BoxSide.left: body,
      _BoxSide.right: _tone(body, -0.1),
    },
    topColor: light,
    cornice: _tone(body, 0.14),
    corniceH: 3,
    plinth: dark,
    plinthH: 4,
    panels: {
      _BoxSide.front: const [
        _Panel(u: 8, z: 8, w: 16, h: 16, color: Color(0xFF1E2226), bias: 0.08),
        _Panel(u: 3, z: 17, w: 5, h: 5, color: Color(0xFFFFF3C4), bias: 0.1),
        _Panel(u: 24, z: 17, w: 5, h: 5, color: Color(0xFFFFF3C4), bias: 0.1),
      ],
    },
    drawTop: true,
  );
  // Front grille weight block.
  _addOrientedBox(
    items,
    f,
    l,
    s0: frontS + 8,
    s1: frontS + 14,
    t0: -halfW * 0.3,
    t1: halfW * 0.3,
    z0: rearR * 0.72,
    z1: rearR * 0.72 + 12,
    color: const Color(0xFF7A2F24),
    topColor: const Color(0xFF93413A),
  );
  // Driver platform and open cab with roll bar / canopy.
  final deckZ = rearR * 0.9 + 14;
  _addOrientedBox(
    items,
    f,
    l,
    s0: -len * 0.36,
    s1: len * 0.06,
    t0: -halfW * 0.62,
    t1: halfW * 0.62,
    z0: deckZ,
    z1: deckZ + 6,
    color: yellow,
    topColor: _tone(yellow, 0.16),
    plinth: _tone(yellow, -0.3),
    plinthH: 2.4,
  );
  // Seat.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -len * 0.24,
    s1: -len * 0.12,
    t0: -11,
    t1: 11,
    z0: deckZ + 6,
    z1: deckZ + 24,
    color: const Color(0xFF2B2F35),
    topColor: const Color(0xFF444A52),
  );
  _addOrientedBox(
    items,
    f,
    l,
    s0: -len * 0.25,
    s1: -len * 0.22,
    t0: -11,
    t1: 11,
    z0: deckZ + 24,
    z1: deckZ + 48,
    color: const Color(0xFF2B2F35),
    topColor: const Color(0xFF444A52),
  );
  // Steering column and wheel.
  _addPolyline3D(
    items,
    f,
    [
      l.p(len * 0.04, 0, deckZ + 6),
      l.p(len * 0.0, 0, deckZ + 34),
    ],
    color: const Color(0xFF2A2E33),
    widthWorld: 3.2,
    minPx: 1.2,
    maxPx: 5,
    bias: 0.34,
  );
  _addDisc3D(
    items,
    f,
    center: l.p(len * 0.0, 0, deckZ + 37),
    ux: l.rx,
    uy: l.ry,
    radius: 9,
    color: const Color(0xFF1E2125),
    segments: 14,
    bias: 0.4,
    strokeColor: const Color(0xFF555D66),
    strokeWidth: 1.6,
  );
  // Canopy roof on four posts.
  final canopyZ = deckZ + 66;
  for (final s in [-len * 0.32, len * 0.02]) {
    for (final t in [-halfW * 0.55, halfW * 0.55]) {
      _addPolyline3D(
        items,
        f,
        [
          l.p(s, t, deckZ + 6),
          l.p(s, t, canopyZ),
        ],
        color: dark,
        widthWorld: 3.6,
        minPx: 1.2,
        maxPx: 5,
        bias: 0.32,
      );
    }
  }
  _addOrientedBox(
    items,
    f,
    l,
    s0: -len * 0.36,
    s1: len * 0.06,
    t0: -halfW * 0.64,
    t1: halfW * 0.64,
    z0: canopyZ,
    z1: canopyZ + 5,
    color: yellow,
    topColor: _tone(yellow, 0.2),
    plinth: _tone(yellow, -0.3),
    plinthH: 2,
    drawTop: true,
  );
  // Rear fender deck over the big wheels.
  for (final side in const [-1.0, 1.0]) {
    _addOrientedBox(
      items,
      f,
      l,
      s0: rearS - rearR,
      s1: rearS + rearR * 0.7,
      t0: side > 0 ? halfW * 0.56 : -halfW * 0.82,
      t1: side > 0 ? halfW * 0.82 : -halfW * 0.56,
      z0: rearR * 1.48,
      z1: rearR * 1.48 + 5,
      color: body,
      topColor: light,
      plinth: dark,
      plinthH: 2,
      drawTop: true,
    );
  }
  // Exhaust pipe.
  _addPolyline3D(
    items,
    f,
    [
      l.p(len * 0.14, halfW * 0.3, rearR * 0.9 + 26),
      l.p(len * 0.14, halfW * 0.3, rearR * 0.9 + 78),
    ],
    color: const Color(0xFF6E757C),
    widthWorld: 4,
    minPx: 1.4,
    maxPx: 6,
    bias: 0.32,
  );
  // Drifting exhaust puffs.
  final pipeTop = l.p(len * 0.14, halfW * 0.3, rearR * 0.9 + 78);
  for (var i = 0; i < 4; i++) {
    final phase = ((f.time * 0.5 + i * 0.25) % 1.0);
    final wx = pipeTop.$1 + phase * 14;
    final wy = pipeTop.$2 - phase * 5;
    final wz = pipeTop.$3 + phase * 46;
    final r = 4 + phase * 12;
    _addSphere(
      items,
      f,
      wx,
      wy,
      wz,
      r,
      Colors.white.withValues(alpha: (1 - phase) * (1 - phase) * 0.42),
      bias: 0.6,
      highlight: 0.2,
    );
  }
  assert(glass.a > 0);
}

// --- Bicycle with rider ----------------------------------------------------

void _addBicycleModel(
  List<_Item> items,
  _Frame f,
  _Local l,
  double len,
  VehicleComponent v,
  double facing,
) {
  final c = f.cam.toCam(l.cx, l.cy, 0);
  if (c.dep < _Cam.near || c.dep > 1100) return;
  final p = f.cam.project(c);
  if (p.dx < -90 || p.dx > f.screen.width + 90) return;
  const wheelR = 15.0;
  final halfBase = len * 0.30;
  final frameColor = v.color;
  final rearHub = (-halfBase, 0.0, wheelR);
  final frontHub = (halfBase, 0.0, wheelR);
  final crank = (-2.0, 0.0, wheelR - 2);
  final seat = (-halfBase * 0.34, 0.0, wheelR + 19);
  final head = (halfBase * 0.62, 0.0, wheelR + 20);
  final depth = f.cam.depthOf(l.cx, l.cy);
  _P3 w(double s, double t, double z) => l.p(s, t, z);
  final rw = w(rearHub.$1, 0, rearHub.$3);
  final fw = w(frontHub.$1, 0, frontHub.$3);
  for (final center in [rw, fw]) {
    _addDisc3D(
      items,
      f,
      center: center,
      ux: l.fx,
      uy: l.fy,
      radius: wheelR,
      color: const Color(0xFF1E2124),
      segments: 18,
      bias: 0.2,
      sortDepth: depth,
      strokeColor: const Color(0xFF0E1012),
      strokeWidth: 2.4,
    );
    _addDisc3D(
      items,
      f,
      center: center,
      ux: l.fx,
      uy: l.fy,
      radius: wheelR - 3.2,
      color: const Color(0x00000000),
      segments: 18,
      bias: 0.24,
      sortDepth: depth,
      strokeColor: const Color(0xFFB9C0C6),
      strokeWidth: 1.6,
    );
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3 + f.time * 4;
      final dx = math.cos(a) * (wheelR - 3);
      final dz = math.sin(a) * (wheelR - 3);
      _addPolyline3D(
        items,
        f,
        [
          (center.$1 - l.fx * dx, center.$2 - l.fy * dx, center.$3 - dz),
          (center.$1 + l.fx * dx, center.$2 + l.fy * dx, center.$3 + dz),
        ],
        color: const Color(0xFF9AA2A8),
        widthWorld: 1.2,
        minPx: 0.5,
        maxPx: 2,
        sortDepth: depth,
        bias: 0.28,
      );
    }
  }
  void tube(_P3 a, _P3 b, {Color? color, double width = 3.4}) {
    _addPolyline3D(
      items,
      f,
      [w(a.$1, a.$2, a.$3), w(b.$1, b.$2, b.$3)],
      color: color ?? frameColor,
      widthWorld: width,
      minPx: 1.3,
      maxPx: 5.5,
      sortDepth: depth,
      bias: 0.34,
    );
  }

  tube((rearHub.$1, 0, wheelR), (crank.$1, 0, crank.$3), color: _tone(frameColor, -0.1), width: 2.6);
  tube((rearHub.$1, 0, wheelR), (seat.$1, 0, seat.$3), color: _tone(frameColor, -0.1), width: 2.6);
  tube((crank.$1, 0, crank.$3), (seat.$1, 0, seat.$3));
  tube((seat.$1, 0, seat.$3), (head.$1, 0, head.$3));
  tube((crank.$1, 0, crank.$3), (head.$1, 0, head.$3));
  tube((head.$1, 0, head.$3), (frontHub.$1, 0, wheelR), width: 2.8);
  // Handlebars.
  tube((head.$1, -11, head.$3 + 9), (head.$1, 11, head.$3 + 9), color: const Color(0xFF2B2F35), width: 3);
  tube((head.$1, 0, head.$3), (head.$1, 0, head.$3 + 9), color: const Color(0xFF2B2F35), width: 3);
  // Saddle.
  tube((-halfBase * 0.36, -7, wheelR + 23), (-halfBase * 0.36, 7, wheelR + 23), color: const Color(0xFF24272B), width: 5.5);
  tube((seat.$1, 0, seat.$3), (-halfBase * 0.36, 0, wheelR + 23), color: const Color(0xFF3A3F45), width: 2.6);
  // Pedals / chainring.
  _addDisc3D(
    items,
    f,
    center: w(crank.$1, 0, crank.$3),
    ux: l.fx,
    uy: l.fy,
    radius: 5.5,
    color: const Color(0xFF515961),
    segments: 12,
    bias: 0.3,
    sortDepth: depth,
    strokeColor: const Color(0xFF23272C),
    strokeWidth: 1.4,
  );
  // Rider on the saddle: a seated stick figure drawn as a billboard anchored
  // at the saddle height.
  final saddle = l.p(-halfBase * 0.34, 0, wheelR + 24);
  final sc = f.cam.toCam(saddle.$1, saddle.$2, saddle.$3);
  if (sc.dep >= _Cam.near) {
    final sp = f.cam.project(sc);
    final scale = f.cam.focal / sc.dep;
    items.add(
      _BillboardItem(
        px: sp.dx,
        py: sp.dy,
        scale: scale,
        depth: depth - 0.42,
        paintLocal: (canvas) {
          canvas.translate(-22, -70);
          drawStickFigure(
            canvas,
            width: 44,
            height: 72,
            phase: 0,
            stride: 0,
            facing: facing,
            sitting: true,
            shirt: v.color,
            shorts: const Color(0xFF4A5568),
            shadow: false,
          );
        },
      ),
    );
  }
}

// --- Dispatch --------------------------------------------------------------

void _addVehicle(List<_Item> items, _Frame f, VehicleComponent v) {
  final rect = v.toRect();
  if (_rectDistance(f.cam, rect) > 2200) return;
  final isCross = v is CrossStreetVehicle;
  final fx = isCross ? 0.0 : v.dir.toDouble();
  final fy = isCross ? v.dir.toDouble() : 0.0;
  final len = isCross ? rect.height : rect.width;
  final wid = isCross ? rect.width : rect.height;
  final l = _Local(rect.center.dx, rect.center.dy, fx, fy);
  switch (v.kind) {
    case VehicleKind.car:
      _addCarModel(items, f, l, len, wid, v);
    case VehicleKind.bus:
      _addBusModel(items, f, l, len, wid);
    case VehicleKind.truck:
      _addTruckModel(items, f, l, len, wid);
    case VehicleKind.van:
      _addVanModel(items, f, l, len, wid);
    case VehicleKind.ambulance:
      _addAmbulanceModel(items, f, l, len, wid);
    case VehicleKind.fireTruck:
      _addFireTruckModel(items, f, l, len, wid);
    case VehicleKind.tractor:
      _addTractorModel(items, f, l, len, wid);
    case VehicleKind.bicycle:
      _addBicycleModel(items, f, l, len, v, v.dir >= 0 ? 1 : -1);
  }
}
