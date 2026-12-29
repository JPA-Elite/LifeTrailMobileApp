part of 'first_person_view.dart';

// ---------------------------------------------------------------------------
// Vehicles: procedural 3D models for every VehicleKind
// ---------------------------------------------------------------------------

Color _vehicleBody(VehicleComponent v) => switch (v.kind) {
  VehicleKind.car => v.color,
  VehicleKind.tractor => const Color(0xFF5CB82E),
  VehicleKind.bus => const Color(0xFFF5BF18),
  VehicleKind.publicBus => const Color(0xFF3D7EDB),
  VehicleKind.minibus => const Color(0xFFE06666),
  VehicleKind.truck => const Color(0xFFFF8A2B),
  VehicleKind.ambulance => const Color(0xFFF4F1EC),
  VehicleKind.fireTruck => const Color(0xFFD5281E),
  VehicleKind.van => const Color(0xFF7FD8C8),
  VehicleKind.bicycle => v.color,
  VehicleKind.ebike => v.color,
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
  double? sortDepth,
  double bias = 0.2,
  double spin = 0,
}) {
  final depth =
      sortDepth ?? f.objectDepth ?? f.cam.depthOf(center.$1, center.$2);
  final dist = f.objectDistance ?? 0;
  final lite = dist > 380;
  final veryFar = dist > 850;
  final segs = dist < 420 ? 20 : (dist < 900 ? 14 : 10);
  // Rubber tyre with a dark tread edge.
  _addDisc3D(
    items,
    f,
    center: center,
    ux: ux,
    uy: uy,
    radius: radius,
    color: const Color(0xFF17191C),
    segments: segs,
    bias: bias,
    sortDepth: depth,
    strokeColor: const Color(0xFF08090B),
    strokeWidth: 2.2,
  );
  if (!veryFar) {
    // Rounded shoulder ring: the rubber bulges before it meets the rim.
    _addDisc3D(
      items,
      f,
      center: center,
      ux: ux,
      uy: uy,
      radius: radius * 0.82,
      color: const Color(0x00000000),
      segments: segs,
      bias: bias + 0.03,
      sortDepth: depth,
      strokeColor: const Color(0xFF30343A),
      strokeWidth: 2.4,
    );
  }
  // Alloy rim with an inner dish and hub cap.
  _addDisc3D(
    items,
    f,
    center: center,
    ux: ux,
    uy: uy,
    radius: radius * 0.56,
    color: rimColor,
    segments: dist < 420 ? 16 : 10,
    bias: bias + 0.06,
    sortDepth: depth,
    strokeColor: _tone(rimColor, -0.42),
    strokeWidth: 1.6,
  );
  if (!lite) {
    _addDisc3D(
      items,
      f,
      center: center,
      ux: ux,
      uy: uy,
      radius: radius * 0.42,
      color: _tone(rimColor, -0.24),
      segments: 14,
      bias: bias + 0.09,
      sortDepth: depth,
    );
    _addDisc3D(
      items,
      f,
      center: center,
      ux: ux,
      uy: uy,
      radius: radius * 0.16,
      color: _tone(rimColor, -0.5),
      segments: 10,
      bias: bias + 0.14,
      sortDepth: depth,
    );
  }
  if (spokes && !lite) {
    // Alloy spokes: they turn with the wheel, so the rim reads as rolling
    // while the vehicle drives and freezes when it stops.
    for (var i = 0; i < 5; i++) {
      final a = i * 2 * math.pi / 5 + 0.35 - spin;
      final ca = math.cos(a), sa = math.sin(a);
      final inner = (
        center.$1 + ux * ca * radius * 0.16,
        center.$2 + uy * ca * radius * 0.16,
        center.$3 + sa * radius * 0.16,
      );
      final outer = (
        center.$1 + ux * ca * radius * 0.53,
        center.$2 + uy * ca * radius * 0.53,
        center.$3 + sa * radius * 0.53,
      );
      _addPolyline3D(
        items,
        f,
        [inner, outer],
        color: _tone(rimColor, -0.36),
        widthWorld: radius * 0.09,
        minPx: 0.8,
        maxPx: 2.8,
        sortDepth: depth,
        bias: bias + 0.12,
      );
    }
    // Wheel nuts around the hub, turning with the spokes.
    for (var i = 0; i < 5; i++) {
      final a = i * 2 * math.pi / 5 + 0.35 - spin;
      final nut = (
        center.$1 + ux * math.cos(a) * radius * 0.30,
        center.$2 + uy * math.cos(a) * radius * 0.30,
        center.$3 + math.sin(a) * radius * 0.30,
      );
      _addDisc3D(
        items,
        f,
        center: nut,
        ux: ux,
        uy: uy,
        radius: radius * 0.075,
        color: _tone(rimColor, -0.55),
        segments: 8,
        bias: bias + 0.16,
        sortDepth: depth,
      );
    }
    // Small glossy highlight on the upper rim.
    final glint = (
      center.$1 - ux * radius * 0.26,
      center.$2 - uy * radius * 0.26,
      center.$3 + radius * 0.32,
    );
    _addDisc3D(
      items,
      f,
      center: glint,
      ux: ux,
      uy: uy,
      radius: radius * 0.10,
      color: Colors.white.withValues(alpha: 0.38),
      segments: 8,
      bias: bias + 0.18,
      sortDepth: depth,
    );
  }
}

/// The tread band of a tyre: short quads joining the outer and inner
/// sidewall rims around the circumference. Only the arc that faces the
/// camera is drawn, which gives the tyre its rounded thickness when seen
/// from the front, rear or a three-quarter angle.
void _addWheelTread(
  List<_Item> items,
  _Frame f,
  _Local l, {
  required double s,
  required double radius,
  required double tOuter,
  required double tInner,
  required double sortDepth,
  required double bias,
}) {
  final dist = f.objectDistance ?? sortDepth;
  final segs = dist < 420 ? 14 : (dist < 900 ? 10 : 7);
  // Three tread shade tones keep the tyre's rounded look while letting all
  // quads merge into three paths instead of eighteen separate draw items.
  final tone0 = Color.lerp(
    const Color(0xFF0E1012),
    const Color(0xFF3A3F46),
    0.12,
  )!;
  final tone1 = Color.lerp(
    const Color(0xFF0E1012),
    const Color(0xFF3A3F46),
    0.42,
  )!;
  final tone2 = Color.lerp(
    const Color(0xFF0E1012),
    const Color(0xFF3A3F46),
    0.72,
  )!;
  final polys = <(List<_P3>, Color)>[];
  for (var i = 0; i < segs; i++) {
    final a0 = i * 2 * math.pi / segs;
    final a1 = (i + 1) * 2 * math.pi / segs;
    final am = (a0 + a1) / 2;
    final c0 = math.cos(a0), s0 = math.sin(a0);
    final c1 = math.cos(a1), s1 = math.sin(a1);
    final light = 0.5 + 0.5 * math.sin(am);
    final col = light < 0.34 ? tone0 : (light < 0.67 ? tone1 : tone2);
    polys.add((
      [
        l.p(s + c0 * radius, tOuter, radius + s0 * radius),
        l.p(s + c1 * radius, tOuter, radius + s1 * radius),
        l.p(s + c1 * radius, tInner, radius + s1 * radius),
        l.p(s + c0 * radius, tInner, radius + s0 * radius),
      ],
      col,
    ));
  }
  _addPolyBatch(items, f, polys, sortDepth: sortDepth, bias: bias);
}

/// Body-coloured wheel arch that tucks the top of the tyre under the
/// fender, so the wheel sits in the car instead of on top of it.
void _addWheelArch(
  List<_Item> items,
  _Frame f,
  _Local l, {
  required double s,
  required double t,
  required double radius,
  required Color color,
  required double sortDepth,
}) {
  // A curved fender band around the OUTSIDE of the tyre. Keeping the inner
  // edge at the tyre rim means the arch frames the wheel instead of covering
  // the top of the rubber, so no part of the tyre looks cut away.
  final innerR = radius * 1.04;
  final outerR = radius * 1.20;
  final dist = f.objectDistance ?? sortDepth;
  final steps = dist < 420 ? 14 : (dist < 900 ? 10 : 7);
  final inner = <_P3>[];
  final outer = <_P3>[];
  for (var i = 0; i <= steps; i++) {
    final a = 0.06 + (math.pi - 0.12) * i / steps;
    final ca = math.cos(a), sa = math.sin(a);
    inner.add(l.p(s + ca * innerR, t, radius + sa * innerR));
    outer.add(l.p(s + ca * outerR, t, radius + sa * outerR));
  }
  final polys = <(List<_P3>, Color)>[
    for (var i = 0; i < steps; i++)
      ([inner[i], inner[i + 1], outer[i + 1], outer[i]], color),
  ];
  _addPolyBatch(items, f, polys, sortDepth: sortDepth, bias: 0.30);
  // Dark arch lip along the outer edge of the fender.
  if (dist < 900) {
    _addPolyline3D(
      items,
      f,
      outer,
      color: _tone(color, -0.42),
      widthWorld: 2.4,
      minPx: 1.0,
      maxPx: 3.0,
      sortDepth: sortDepth,
      bias: 0.34,
    );
  }
}

void _addWheel3D(
  List<_Item> items,
  _Frame f,
  _Local l, {
  required double s,
  required double side,
  required double radius,
  required double tFace,
  required double tireWidth,
  double spin = 0,
  Color rimColor = const Color(0xFFB9C0C6),
  bool spokes = true,
  Color? fenderColor,
}) {
  final tOuter = tFace;
  final tInner = tFace - side * tireWidth;
  final center = l.p(s, tOuter, radius);
  final depth = f.objectDepth ?? f.cam.depthOf(center.$1, center.$2);
  final mid = l.xy(s, (tOuter + tInner) / 2);
  final lateral = (f.cam.x - mid.$1) * l.rx + (f.cam.y - mid.$2) * l.ry;
  final nearSide = lateral * side > 0;
  if (nearSide) {
    _addWheelTread(
      items,
      f,
      l,
      s: s,
      radius: radius,
      tOuter: tOuter,
      tInner: tInner,
      sortDepth: depth,
      bias: 0.12,
    );
    _addWheelDisc(
      items,
      f,
      center: center,
      ux: l.fx,
      uy: l.fy,
      radius: radius,
      spin: spin,
      rimColor: rimColor,
      spokes: spokes,
      sortDepth: depth,
      bias: 0.2,
    );
    if (fenderColor != null) {
      _addWheelArch(
        items,
        f,
        l,
        s: s,
        t: tOuter + side * 0.25,
        radius: radius,
        color: fenderColor,
        sortDepth: depth,
      );
    }
  } else {
    // Far-side wheel: draw the under-body tyre tread and close its inner
    // face with a disc so it still reads as a solid 3D wheel from the front
    // or rear, never an open ring. Every layer stays behind the body biases
    // (tread at -0.34, rim layers up to -0.12) so no rim or sidewall can
    // paint over the body and look like a hole in it.
    _addWheelTread(
      items,
      f,
      l,
      s: s,
      radius: radius,
      tOuter: tOuter,
      tInner: tInner,
      sortDepth: depth,
      bias: -0.34,
    );
    _addWheelDisc(
      items,
      f,
      center: l.p(s, tInner, radius),
      ux: l.fx,
      uy: l.fy,
      radius: radius,
      spin: spin,
      rimColor: _tone(rimColor, -0.28),
      spokes: false,
      sortDepth: depth,
      bias: -0.26,
    );
  }
}

void _addVehicleWheels(
  List<_Item> items,
  _Frame f,
  _Local l, {
  required double halfWidth,
  required List<(double, double)> wheels,
  double rollDistance = 0,
  Color rimColor = const Color(0xFFB9C0C6),
  bool spokes = true,
  Color? fenderColor,
}) {
  for (final (s, radius) in wheels) {
    final spin = rollDistance / radius;
    for (final side in const [-1.0, 1.0]) {
      _addWheel3D(
        items,
        f,
        l,
        s: s,
        side: side,
        radius: radius,
        spin: spin,
        tFace: side * (halfWidth + 1.0),
        tireWidth: radius * 0.85,
        rimColor: rimColor,
        spokes: spokes,
        fenderColor: fenderColor == null
            ? null
            : (side > 0 ? _tone(fenderColor, -0.12) : fenderColor),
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
  // Slightly taller body and cabin so cars read at a natural height beside
  // the buses, vans and people in the first-person view.
  final chassisTop = wheelR * 2 + 2.0;
  final hoodTop = chassisTop + 6.5;
  final cabinTop = chassisTop + 24.0;

  _addVehicleWheels(
    items,
    f,
    l,
    halfWidth: halfW,
    wheels: [(-len * 0.30, wheelR), (len * 0.30, wheelR)],
    rollDistance: v.rollDistance,
    fenderColor: body,
  );
  // Dark chassis pan closes the gap under the body between the wheels.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -len * 0.44,
    s1: len * 0.44,
    t0: -halfW * 0.56,
    t1: halfW * 0.56,
    z0: wheelR * 0.55,
    z1: wheelR + 3,
    color: const Color(0xFF23272C),
    topColor: const Color(0xFF343A41),
    drawTop: false,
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
      _BoxSide.left: _tone(body, 0.06),
      _BoxSide.right: _tone(body, -0.1),
    },
    topColor: light,
    cornice: light,
    corniceH: 2.4,
    plinth: dark,
    plinthH: 4,
    // Fill the full top deck so the narrow shoulder strips beside the
    // cabin and hood/trunk are closed instead of showing a hole.
    drawTop: true,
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
      _BoxSide.left: [
        _Panel(
          u: 5,
          z: chassisTop + 4,
          w: (cabT * 2 - 16) * 0.44,
          h: cabinTop - chassisTop - 9,
          color: glassLight,
          bias: 0.06,
        ),
        _Panel(
          u: (cabT * 2 - 10) * 0.52,
          z: chassisTop + 4,
          w: (cabT * 2 - 16) * 0.44,
          h: cabinTop - chassisTop - 9,
          color: _tone(glassLight, -0.1),
          bias: 0.06,
        ),
      ],
      _BoxSide.right: [
        _Panel(
          u: 5,
          z: chassisTop + 4,
          w: (cabT * 2 - 16) * 0.44,
          h: cabinTop - chassisTop - 9,
          color: glassLight,
          bias: 0.06,
        ),
        _Panel(
          u: (cabT * 2 - 10) * 0.52,
          z: chassisTop + 4,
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
  // Panels use absolute world heights (same as the box panels), measured
  // up from the lower body edge.
  final faceBase = wheelR + 2;
  final faceH = chassisTop - faceBase;
  final frontPanels = <_Panel>[
    // Grille.
    _Panel(
      u: halfW - 11,
      z: faceBase + 1.0,
      w: 22,
      h: faceH - 1.6,
      color: const Color(0xFF1A1F25),
      bias: 0.1,
    ),
    _Panel(
      u: halfW - 8,
      z: faceBase + faceH * 0.52,
      w: 16,
      h: 1.5,
      color: _tone(body, 0.24),
      bias: 0.12,
    ),
    // Headlights.
    _Panel(
      u: 4,
      z: faceBase + 1.9,
      w: 10,
      h: 4.4,
      color: const Color(0xFFFFF3C4),
      bias: 0.1,
    ),
    _Panel(
      u: halfW * 2 - 14,
      z: faceBase + 1.9,
      w: 10,
      h: 4.4,
      color: const Color(0xFFFFF3C4),
      bias: 0.1,
    ),
    // Licence plate.
    _Panel(
      u: halfW - 8,
      z: faceBase + 0.4,
      w: 16,
      h: 2.8,
      color: const Color(0xFFE8E8E0),
      bias: 0.12,
    ),
  ];
  final rearPanels = <_Panel>[
    _Panel(
      u: 4,
      z: faceBase + 2.0,
      w: 9,
      h: 4.4,
      color: v.braking ? const Color(0xFFFF5A46) : const Color(0xFFB3261D),
      bias: 0.1,
    ),
    _Panel(
      u: halfW * 2 - 13,
      z: faceBase + 2.0,
      w: 9,
      h: 4.4,
      color: v.braking ? const Color(0xFFFF5A46) : const Color(0xFFB3261D),
      bias: 0.1,
    ),
    _Panel(
      u: halfW - 8,
      z: faceBase + 0.4,
      w: 16,
      h: 2.8,
      color: const Color(0xFFE8E8E0),
      bias: 0.12,
    ),
  ];
  // Only add the details for the face that actually points at the camera,
  // so the far side never paints through the body.
  if (faces.front.faces(f.cam)) {
    _addWall3(
      items,
      f,
      faces.front,
      faceBase,
      chassisTop,
      _tone(body, 0.08),
      panels: frontPanels,
      wall: false,
      chunk: 999,
    );
  }
  if (faces.back.faces(f.cam)) {
    _addWall3(
      items,
      f,
      faces.back,
      faceBase,
      chassisTop,
      _tone(body, -0.12),
      panels: rearPanels,
      wall: false,
      chunk: 999,
    );
  }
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
  double rollDistance,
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
    rollDistance: rollDistance,
    rimColor: const Color(0xFFE8E2D0),
    fenderColor: body,
  );
  // Under-body chassis pan so the bus never looks hollow from low angles.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -len / 2 + 5,
    s1: len / 2 - 3,
    t0: -halfW * 0.58,
    t1: halfW * 0.58,
    z0: 7,
    z1: baseZ + 1,
    color: const Color(0xFF2A2E33),
    topColor: const Color(0xFF3C4249),
    drawTop: false,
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
        _Panel(u: halfW - 15, z: 44, w: 30, h: 18, color: glass, bias: 0.08),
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
      final vis =
          (f.cam.x - l.cx) * l.rx * side + (f.cam.y - l.cy) * l.ry * side;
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
  if (noseFront.faces(f.cam)) {
    final noseBase = baseZ - 1;
    _addWall3(
      items,
      f,
      noseFront,
      noseBase,
      54,
      body,
      wall: false,
      chunk: 999,
      panels: [
        _Panel(
          u: 6,
          z: noseBase + 19,
          w: halfW * 2 - 22,
          h: 18,
          color: glass,
          bias: 0.1,
        ),
        _Panel(
          u: 8,
          z: noseBase + 21,
          w: (halfW * 2 - 26) * 0.42,
          h: 13,
          color: _tone(glass, 0.16),
          bias: 0.13,
        ),
        _Panel(
          u: halfW - 15,
          z: noseBase + 6,
          w: 30,
          h: 10,
          color: const Color(0xFF1A1D21),
          bias: 0.1,
        ),
        _Panel(
          u: 4,
          z: noseBase + 12,
          w: 9,
          h: 6,
          color: const Color(0xFFFFF3C4),
          bias: 0.1,
        ),
        _Panel(
          u: halfW * 2 - 18,
          z: noseBase + 12,
          w: 9,
          h: 6,
          color: const Color(0xFFFFF3C4),
          bias: 0.1,
        ),
      ],
    );
  }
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
  // "SCHOOL BUS" style side board. Only draw it when its side faces the
  // camera, otherwise the flat label floats as a dark bar across the view.
  final sideFace = _orientedBoxFaces(
    l,
    -len / 2,
    bodyS1,
    -halfW,
    halfW,
    topZ,
  ).left;
  if (sideFace.faces(f.cam)) {
    final sp = _facePoint(sideFace, bodyS1 * 0.5 + len * 0.25, topZ - 6, 0.8);
    final d = f.objectDepth ?? f.cam.depthOf(sp.$1, sp.$2);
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
}

// --- Truck (box truck) -----------------------------------------------------

void _addTruckModel(
  List<_Item> items,
  _Frame f,
  _Local l,
  double len,
  double wid,
  double rollDistance,
) {
  const body = Color(0xFFFF8A2B);
  const dark = Color(0xFFC86516);
  const light = Color(0xFFFFA95A);
  const glass = Color(0xFF243548);
  final halfW = wid / 2;
  const wheelR = 13.5;
  const baseZ = 16.0;
  final cabLen = 54.0;
  // Slight overlap with the cab: a 4px gap used to leave an open strip
  // between the cargo box and the cab in first-person view.
  final cargoS1 = len / 2 - cabLen + 2;
  _addVehicleWheels(
    items,
    f,
    l,
    halfWidth: halfW,
    wheels: [(-len * 0.30, wheelR), (len * 0.28, wheelR)],
    rollDistance: rollDistance,
    fenderColor: body,
  );
  // Chassis rails under the cargo and cab close the open space below.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -len / 2 + 4,
    s1: len / 2,
    t0: -halfW * 0.52,
    t1: halfW * 0.52,
    z0: 8,
    z1: baseZ + 1,
    color: const Color(0xFF262A2F),
    topColor: const Color(0xFF383E45),
    drawTop: false,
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
        _Panel(u: 14, z: baseZ + 13, w: 52, h: 12, color: body, bias: 0.09),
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
    [l.p(cargoS1 + 1, halfW - 4, 20), l.p(cargoS1 + 1, halfW - 4, 92)],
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
  double rollDistance,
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
    rollDistance: rollDistance,
    rimColor: const Color(0xFFD9DDE0),
    fenderColor: body,
  );
  // Under-body pan closes the open gap beneath the van.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -len / 2 + 4,
    s1: len / 2 - 2,
    t0: -halfW * 0.58,
    t1: halfW * 0.58,
    z0: 8,
    z1: baseZ + 1,
    color: const Color(0xFF272B30),
    topColor: const Color(0xFF393F46),
    drawTop: false,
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
  // Windshield spans the cab front. Only add the face details when the
  // face points at the camera, so they cannot paint through the body.
  if (frontFace.faces(f.cam)) {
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
        _Panel(u: 7, z: 46, w: halfW * 2 - 14, h: 16, color: glass, bias: 0.1),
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
  }
  final noseFace = _orientedBoxFaces(
    l,
    len / 2 - 12,
    len / 2 + 1,
    -halfW + 1.5,
    halfW - 1.5,
    44,
  ).front;
  if (noseFace.faces(f.cam)) {
    _addWall3(
      items,
      f,
      noseFace,
      baseZ,
      44,
      light,
      wall: false,
      chunk: 999,
      panels: [
        _Panel(
          u: 10,
          z: baseZ + 2,
          w: 42,
          h: 8,
          color: const Color(0xFF23272C),
          bias: 0.1,
        ),
        _Panel(
          u: 3,
          z: baseZ + 8,
          w: 7,
          h: 5,
          color: const Color(0xFFFFF3C4),
          bias: 0.1,
        ),
        _Panel(
          u: 52,
          z: baseZ + 8,
          w: 7,
          h: 5,
          color: const Color(0xFFFFF3C4),
          bias: 0.1,
        ),
        _Panel(
          u: 20,
          z: baseZ + 1,
          w: 22,
          h: 3,
          color: const Color(0xFFE8E8E0),
          bias: 0.1,
        ),
      ],
    );
  }
  // Rear doors details.
  final backFace = _orientedBoxFaces(
    l,
    -len / 2,
    len / 2 - 10,
    -halfW,
    halfW,
    topZ,
  ).back;
  if (backFace.faces(f.cam)) {
    _addWall3(
      items,
      f,
      backFace,
      baseZ,
      topZ - 4,
      _tone(body, -0.12),
      wall: false,
      chunk: 999,
      panels: [
        _Panel(u: 7, z: 38, w: halfW * 2 - 14, h: 18, color: glass, bias: 0.09),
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
  }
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
  double rollDistance,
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
    rollDistance: rollDistance,
    rimColor: const Color(0xFFD9DDE0),
    fenderColor: body,
  );
  // Under-body pan closes the open gap beneath the ambulance.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -len / 2 + 4,
    s1: len / 2 - 2,
    t0: -halfW * 0.58,
    t1: halfW * 0.58,
    z0: 8,
    z1: baseZ + 1,
    color: const Color(0xFF2A2E33),
    topColor: const Color(0xFF3B4148),
    drawTop: false,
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
        _Panel(u: 0, z: 38, w: boxS1 + len / 2, h: 10, color: red, bias: 0.07),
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
        _Panel(u: 8, z: 52, w: 20, h: 14, color: glass, bias: 0.08),
      ],
      _BoxSide.right: [
        _Panel(u: 0, z: 38, w: boxS1 + len / 2, h: 10, color: red, bias: 0.07),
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
        _Panel(u: 8, z: 52, w: 20, h: 14, color: glass, bias: 0.08),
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
  _addLampGlow(
    items,
    f,
    l.p(boxS1 + 9, 0, 76),
    radius: 20,
    color: const Color(0xFF6FA8FF),
  );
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
  double rollDistance,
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
    rollDistance: rollDistance,
    rimColor: const Color(0xFFE0E4E6),
    fenderColor: body,
  );
  // Under-body pan closes the open gap beneath the fire truck.
  _addOrientedBox(
    items,
    f,
    l,
    s0: -len / 2 + 4,
    s1: len / 2 - 2,
    t0: -halfW * 0.58,
    t1: halfW * 0.58,
    z0: 8,
    z1: baseZ + 1,
    color: const Color(0xFF2A2C30),
    topColor: const Color(0xFF3B3E43),
    drawTop: false,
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
        _Panel(
          u: 8,
          z: 58,
          w: halfW * 2 - 16,
          h: 7,
          color: const Color(0xFF3D556E),
          bias: 0.1,
        ),
        _Panel(
          u: 7,
          z: 26,
          w: halfW * 2 - 14,
          h: 9,
          color: const Color(0xFF24282D),
          bias: 0.08,
        ),
        _Panel(
          u: 3,
          z: 29,
          w: 7,
          h: 5,
          color: const Color(0xFFFFF3C4),
          bias: 0.1,
        ),
        _Panel(
          u: halfW * 2 - 10,
          z: 29,
          w: 7,
          h: 5,
          color: const Color(0xFFFFF3C4),
          bias: 0.1,
        ),
        _Panel(
          u: 12,
          z: 15,
          w: halfW * 2 - 24,
          h: 3.4,
          color: const Color(0xFFE8E8E0),
          bias: 0.1,
        ),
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
        _Panel(
          u: 3,
          z: 30,
          w: 7,
          h: 8,
          color: const Color(0xFF8F1710),
          bias: 0.1,
        ),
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
        _Panel(
          u: 0,
          z: 40,
          w: 132,
          h: 11,
          color: Color(0xFFF4F1EC),
          bias: 0.07,
        ),
        _Panel(u: 8, z: 24, w: 24, h: 26, color: Color(0xFF8F1710), bias: 0.07),
        _Panel(
          u: 10,
          z: 26,
          w: 20,
          h: 1.6,
          color: Color(0xFFC6CDD2),
          bias: 0.09,
        ),
        _Panel(
          u: 10,
          z: 32,
          w: 20,
          h: 1.6,
          color: Color(0xFFC6CDD2),
          bias: 0.09,
        ),
        _Panel(
          u: 10,
          z: 38,
          w: 20,
          h: 1.6,
          color: Color(0xFFC6CDD2),
          bias: 0.09,
        ),
        _Panel(
          u: 38,
          z: 24,
          w: 24,
          h: 26,
          color: Color(0xFF8F1710),
          bias: 0.07,
        ),
        _Panel(
          u: 40,
          z: 26,
          w: 20,
          h: 1.6,
          color: Color(0xFFC6CDD2),
          bias: 0.09,
        ),
        _Panel(
          u: 40,
          z: 32,
          w: 20,
          h: 1.6,
          color: Color(0xFFC6CDD2),
          bias: 0.09,
        ),
        _Panel(
          u: 40,
          z: 38,
          w: 20,
          h: 1.6,
          color: Color(0xFFC6CDD2),
          bias: 0.09,
        ),
        _Panel(u: 76, z: 44, w: 28, h: 22, color: glass, bias: 0.08),
      ],
      _BoxSide.right: const [
        _Panel(
          u: 0,
          z: 40,
          w: 132,
          h: 11,
          color: Color(0xFFF4F1EC),
          bias: 0.07,
        ),
        _Panel(u: 8, z: 24, w: 24, h: 26, color: Color(0xFF8F1710), bias: 0.07),
        _Panel(
          u: 10,
          z: 26,
          w: 20,
          h: 1.6,
          color: Color(0xFFC6CDD2),
          bias: 0.09,
        ),
        _Panel(
          u: 10,
          z: 32,
          w: 20,
          h: 1.6,
          color: Color(0xFFC6CDD2),
          bias: 0.09,
        ),
        _Panel(
          u: 10,
          z: 38,
          w: 20,
          h: 1.6,
          color: Color(0xFFC6CDD2),
          bias: 0.09,
        ),
        _Panel(
          u: 38,
          z: 24,
          w: 24,
          h: 26,
          color: Color(0xFF8F1710),
          bias: 0.07,
        ),
        _Panel(
          u: 40,
          z: 26,
          w: 20,
          h: 1.6,
          color: Color(0xFFC6CDD2),
          bias: 0.09,
        ),
        _Panel(
          u: 40,
          z: 32,
          w: 20,
          h: 1.6,
          color: Color(0xFFC6CDD2),
          bias: 0.09,
        ),
        _Panel(
          u: 40,
          z: 38,
          w: 20,
          h: 1.6,
          color: Color(0xFFC6CDD2),
          bias: 0.09,
        ),
        _Panel(u: 76, z: 44, w: 28, h: 22, color: glass, bias: 0.08),
      ],
    },
  );
  // Side cab windows (both sides near the front). Skip the side that
  // faces away so it never paints over the body.
  for (final side in const [-1.0, 1.0]) {
    final vis = (f.cam.x - l.cx) * l.rx * side + (f.cam.y - l.cy) * l.ry * side;
    if (vis <= 0) continue;
    final p = l.p(len * 0.36, side * (halfW + 0.5), 55);
    final d = f.objectDepth ?? f.cam.depthOf(p.$1, p.$2);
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
      [l.p(-halfL, t, ladderZ), l.p(halfL, t, ladderZ + 16)],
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
      [l.p(s, -ladderW, z), l.p(s, ladderW, z)],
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
  double rollDistance,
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
    _addWheel3D(
      items,
      f,
      l,
      s: rearS,
      side: side,
      radius: rearR,
      spin: rollDistance / rearR,
      tFace: side * (halfW * 0.80),
      tireWidth: rearR * 0.55,
      rimColor: yellow,
    );
    _addWheel3D(
      items,
      f,
      l,
      s: frontS,
      side: side,
      radius: frontR,
      spin: rollDistance / frontR,
      tFace: side * (halfW * 0.66),
      tireWidth: frontR * 0.62,
      rimColor: yellow,
    );
  }
  // Rear fender arches hug the top of each big wheel, centred on the wheel
  // hub so they never drift out of line with the tyre.
  for (final side in const [-1.0, 1.0]) {
    final vis = (f.cam.x - l.cx) * l.rx * side + (f.cam.y - l.cy) * l.ry * side;
    if (vis <= 0) continue;
    _addWheelArch(
      items,
      f,
      l,
      s: rearS,
      t: side * (halfW * 0.80 + 0.5),
      radius: rearR,
      color: body,
      sortDepth: f.objectDepth ?? f.cam.depthOf(l.cx, l.cy),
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
    [l.p(len * 0.04, 0, deckZ + 6), l.p(len * 0.0, 0, deckZ + 34)],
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
        [l.p(s, t, deckZ + 6), l.p(s, t, canopyZ)],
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
  // Rear fender deck sits just above the big tyres, not through them.
  for (final side in const [-1.0, 1.0]) {
    _addOrientedBox(
      items,
      f,
      l,
      s0: rearS - rearR * 0.95,
      s1: rearS + rearR * 0.9,
      t0: side > 0 ? halfW * 0.50 : -halfW * 0.92,
      t1: side > 0 ? halfW * 0.92 : -halfW * 0.50,
      z0: rearR * 2.02,
      z1: rearR * 2.02 + 5,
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
  final depth = f.objectDepth ?? f.cam.depthOf(l.cx, l.cy);
  _P3 w(double s, double t, double z) => l.p(s, t, z);
  final wheelSpin = v.rollDistance / wheelR;
  final dist = f.objectDistance ?? depth;
  final near = dist < 500;
  final segs = near ? 14 : 9;
  const tireHalf = 1.8;
  const tireDark = Color(0xFF17191C);
  const tireMid = Color(0xFF2A2E33);
  final hubList = [rearHub.$1, frontHub.$1];
  for (final hubS in hubList) {
    // Tread band spanning the wheel's width gives the bicycle real 3D
    // tyres: seen from the front or rear the wheel reads as a thick rubber
    // hoop, not a flat disc.
    final tread = <(List<_P3>, Color)>[];
    for (var i = 0; i < segs; i++) {
      final a0 = i * 2 * math.pi / segs;
      final a1 = (i + 1) * 2 * math.pi / segs;
      final c0 = math.cos(a0) * wheelR, s0 = math.sin(a0) * wheelR;
      final c1 = math.cos(a1) * wheelR, s1 = math.sin(a1) * wheelR;
      final col = s0 > 0 ? tireMid : tireDark;
      tread.add((
        [
          w(hubS + c0, -tireHalf, wheelR + s0),
          w(hubS + c1, -tireHalf, wheelR + s1),
          w(hubS + c1, tireHalf, wheelR + s1),
          w(hubS + c0, tireHalf, wheelR + s0),
        ],
        col,
      ));
    }
    _addPolyBatch(items, f, tread, sortDepth: depth, bias: 0.14);
    // Both sidewalls so the tyre shows from either side of the bike.
    for (final side in [-tireHalf, tireHalf]) {
      final center = w(hubS, side, wheelR);
      _addDisc3D(
        items,
        f,
        center: center,
        ux: l.fx,
        uy: l.fy,
        radius: wheelR,
        color: tireDark,
        segments: segs,
        bias: side.isNegative ? 0.16 : 0.22,
        sortDepth: depth,
        strokeColor: const Color(0xFF0E1012),
        strokeWidth: 2.0,
      );
      if (near) {
        _addDisc3D(
          items,
          f,
          center: center,
          ux: l.fx,
          uy: l.fy,
          radius: wheelR - 3.0,
          color: const Color(0x00000000),
          segments: 12,
          bias: side.isNegative ? 0.17 : 0.24,
          sortDepth: depth,
          strokeColor: const Color(0xFFB9C0C6),
          strokeWidth: 1.5,
        );
      }
    }
    // Spokes batched into one stroked item per wheel.
    final spokeSegs = <(_P3, _P3)>[];
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3 - wheelSpin;
      final ds = math.cos(a) * (wheelR - 3);
      final dz = math.sin(a) * (wheelR - 3);
      spokeSegs.add((
        w(hubS - ds, 0, wheelR - dz),
        w(hubS + ds, 0, wheelR + dz),
      ));
    }
    _addLineBatch3D(
      items,
      f,
      spokeSegs,
      color: const Color(0xFF9AA2A8),
      widthWorld: 1.2,
      minPx: 0.5,
      maxPx: 2,
      sortDepth: depth,
      bias: 0.28,
    );
  }
  void tube(_P3 a, _P3 b, {Color? color, double width = 3.4}) {
    _addPolyline3D(
      items,
      f,
      [a, b],
      color: color ?? frameColor,
      widthWorld: width,
      minPx: 1.3,
      maxPx: 5.5,
      sortDepth: depth,
      bias: 0.34,
    );
  }

  // Main frame triangle and seat tube.
  tube(
    w(rearHub.$1, 0, wheelR),
    w(crank.$1, 0, crank.$3),
    color: _tone(frameColor, -0.1),
    width: 2.6,
  );
  tube(
    w(rearHub.$1, 0, wheelR),
    w(seat.$1, 0, seat.$3),
    color: _tone(frameColor, -0.1),
    width: 2.6,
  );
  tube(w(crank.$1, 0, crank.$3), w(seat.$1, 0, seat.$3));
  tube(w(seat.$1, 0, seat.$3), w(head.$1, 0, head.$3));
  tube(w(crank.$1, 0, crank.$3), w(head.$1, 0, head.$3));
  // Twin fork blades and rear stays give the frame real depth from every
  // angle instead of a single line down the centre plane.
  const stayT = 2.7;
  for (final t in const [-stayT, stayT]) {
    final stayCol = t < 0 ? _tone(frameColor, -0.18) : _tone(frameColor, 0.06);
    tube(
      w(head.$1, t, head.$3),
      w(frontHub.$1, t, wheelR),
      color: stayCol,
      width: 2.3,
    );
    tube(
      w(rearHub.$1, t, wheelR),
      w(crank.$1, t, crank.$3),
      color: stayCol,
      width: 2.2,
    );
    tube(
      w(rearHub.$1, t, wheelR),
      w(seat.$1, t, seat.$3),
      color: stayCol,
      width: 2.2,
    );
  }
  // Fork crown and bottom-bracket axle.
  tube(
    w(head.$1, -stayT, head.$3),
    w(head.$1, stayT, head.$3),
    color: _tone(frameColor, -0.05),
    width: 3.0,
  );
  tube(
    w(crank.$1, -stayT, crank.$3),
    w(crank.$1, stayT, crank.$3),
    color: _tone(frameColor, -0.15),
    width: 2.4,
  );
  // Handlebars with grips on both ends.
  tube(
    w(head.$1, -11, head.$3 + 9),
    w(head.$1, 11, head.$3 + 9),
    color: const Color(0xFF2B2F35),
    width: 3,
  );
  tube(
    w(head.$1, 0, head.$3),
    w(head.$1, 0, head.$3 + 9),
    color: const Color(0xFF2B2F35),
    width: 3,
  );
  tube(
    w(head.$1, -11, head.$3 + 9),
    w(head.$1, -7, head.$3 + 9),
    color: const Color(0xFF14171A),
    width: 4,
  );
  tube(
    w(head.$1, 11, head.$3 + 9),
    w(head.$1, 7, head.$3 + 9),
    color: const Color(0xFF14171A),
    width: 4,
  );
  // Saddle.
  tube(
    w(-halfBase * 0.36, -7, wheelR + 23),
    w(-halfBase * 0.36, 7, wheelR + 23),
    color: const Color(0xFF24272B),
    width: 5.5,
  );
  tube(
    w(seat.$1, 0, seat.$3),
    w(-halfBase * 0.36, 0, wheelR + 23),
    color: const Color(0xFF3A3F45),
    width: 2.6,
  );
  // Chainring on the drive side.
  _addDisc3D(
    items,
    f,
    center: w(crank.$1, 2.6, crank.$3),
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

  // --- Rider ---------------------------------------------------------------
  // A small 3D rider built from shaded spheres and tubes in the bike's own
  // frame, so he sits on the saddle, grips the handlebars, pedals with both
  // legs and turns with the bicycle instead of facing the camera as a flat
  // sticker.
  // Same palette as the player figure: blue jacket over a cream hoodie,
  // blue jeans and white sneakers.
  const shirt = Color(0xFF2E5EA8);
  const hoodie = Color(0xFFF4EFE6);
  const jeans = Color(0xFF3B5B80);
  const skin = Color(0xFFF7CDAE);
  const hair = Color(0xFF3A2A23);
  const shoe = Color(0xFFF4EFE6);
  const metal = Color(0xFF2B2F35);
  final lateral = (f.cam.x - l.cx) * l.rx + (f.cam.y - l.cy) * l.ry;
  final nearSide = lateral >= 0 ? 1.0 : -1.0;
  final hipS = -halfBase * 0.36 + 0.4;
  final hipZ = wheelR + 27.0;
  final shoulderS = hipS + 7.0;
  final shoulderZ = hipZ + 15.5;
  final gripZ = head.$3 + 9.0;
  // Pedal cadence follows the wheels: it stops with the bike and turns the
  // right way for both east- and westbound travel.
  final phase = -v.rollDistance / (wheelR * 2.2);

  void ball(_P3 q, double r, Color col, double bias, {double highlight = 0.7}) {
    _addSphere(
      items,
      f,
      q.$1,
      q.$2,
      q.$3,
      r,
      col,
      sortDepth: depth,
      bias: bias,
      highlight: highlight,
    );
  }

  void limb(
    List<_P3> pts,
    double width,
    Color col,
    double bias, {
    double minPx = 1.0,
    double maxPx = 8,
  }) {
    _addPolyline3D(
      items,
      f,
      pts,
      color: col,
      widthWorld: width,
      minPx: minPx,
      maxPx: maxPx,
      sortDepth: depth,
      bias: bias,
    );
  }

  void drawLeg(double side) {
    final far = side != nearSide;
    final a = phase + (side > 0 ? 0.0 : math.pi);
    final footS = crank.$1 + math.cos(a) * 6.5;
    final footZ = math.max(4.0, crank.$3 + math.sin(a) * 6.5);
    final footT = side * 5.2;
    final hip = w(hipS, side * 3.4, hipZ);
    final kneeS = (hipS + footS) * 0.5 + 5.2;
    final kneeZ = (hipZ + footZ) * 0.5 + 2.6;
    final knee = w(kneeS, side * 4.4, kneeZ);
    final ankle = w(footS, footT, footZ + 1.6);
    // Thigh and shin in jeans, with a sneaker on the pedal.
    limb(
      [hip, knee],
      4.2,
      far ? _tone(jeans, -0.14) : jeans,
      far ? 0.28 : 0.44,
      minPx: 1.3,
      maxPx: 9,
    );
    limb(
      [knee, ankle],
      3.1,
      far ? _tone(jeans, -0.14) : jeans,
      far ? 0.30 : 0.45,
      minPx: 1.1,
      maxPx: 7,
    );
    ball(ankle, 2.5, shoe, far ? 0.31 : 0.47, highlight: 0.45);
    // Pedal under the shoe.
    limb(
      [
        w(footS - 3.0, footT + 0.4, footZ - 0.4),
        w(footS + 3.0, footT + 0.4, footZ - 0.4),
      ],
      2.2,
      metal,
      far ? 0.27 : 0.435,
      minPx: 0.8,
      maxPx: 4,
    );
  }

  void drawArm(double side, double biasArm, double biasHand) {
    final shoulder = w(shoulderS, side * 5.2, shoulderZ);
    final hand = w(head.$1, side * 8.5, gripZ);
    final elbow = w(
      (shoulderS + head.$1) * 0.5 + 1.5,
      side * 6.6,
      (shoulderZ + gripZ) * 0.5 - 1.0,
    );
    limb([shoulder, elbow, hand], 3.1, shirt, biasArm);
    ball(hand, 2.1, skin, biasHand, highlight: 0.5);
  }

  // Far leg sits behind the frame; near leg and arms in front of it.
  drawLeg(-nearSide);
  drawArm(-nearSide, 0.36, 0.375);

  // Hips, torso and shoulders, leaning forward over the tank.
  ball(w(hipS, 0, hipZ), 4.4, jeans, 0.38, highlight: 0.45);
  // Cream hoodie showing at the collar and hem of the blue jacket.
  ball(
    w(shoulderS - 2.2, 0, shoulderZ + 0.5),
    3.3,
    hoodie,
    0.395,
    highlight: 0.3,
  );
  limb(
    [w(hipS, 0, hipZ), w(shoulderS, 0, shoulderZ)],
    8.8,
    shirt,
    0.40,
    minPx: 1.8,
    maxPx: 17,
  );
  limb(
    [w(hipS + 2.0, -4.4, hipZ + 4.2), w(hipS + 2.0, 4.4, hipZ + 4.2)],
    2.8,
    hoodie,
    0.406,
    minPx: 1.0,
    maxPx: 6,
  );
  limb(
    [w(shoulderS, -5.0, shoulderZ), w(shoulderS, 5.0, shoulderZ)],
    4.6,
    shirt,
    0.405,
    minPx: 1.4,
    maxPx: 9,
  );
  // Head: a visible skin sphere with a hair cap and a face that looks
  // forward along the bike's travel direction.
  final headS = shoulderS + 2.2;
  final headZ = shoulderZ + 8.0;
  final headC = w(headS, 0, headZ);
  final camFwd = (f.cam.x - l.cx) * l.fx + (f.cam.y - l.cy) * l.fy;
  final camLat = (f.cam.x - l.cx) * l.rx + (f.cam.y - l.cy) * l.ry;
  // Side views still show the face; only a clear rear view hides it.
  final fromFront = camFwd > -0.45 * camLat.abs();
  if (fromFront) {
    // Hair cap sits on top and behind the head, so the face stays visible.
    ball(w(headS - 1.0, 0, headZ + 2.7), 5.8, hair, 0.41, highlight: 0.3);
    ball(headC, 6.2, skin, 0.42, highlight: 0.55);
    // Eyes on the forward face as little spheres, so they also show from
    // the side as the bike rides across the view.
    for (final side in const [-1.0, 1.0]) {
      ball(
        w(headS + 4.15, side * 2.45, headZ + 1.45),
        1.15,
        const Color(0xFF2A1A14),
        0.435,
        highlight: 0.0,
      );
      ball(
        w(headS + 4.45, side * 2.30, headZ + 1.85),
        0.40,
        Colors.white,
        0.44,
        highlight: 0.0,
      );
    }
    // Small smile just below the eyes.
    limb(
      [
        w(headS + 4.35, -1.6, headZ - 2.3),
        w(headS + 5.45, 0, headZ - 3.0),
        w(headS + 4.35, 1.6, headZ - 2.3),
      ],
      0.7,
      const Color(0xFF7A3E2E),
      0.435,
      minPx: 0.8,
      maxPx: 2.0,
    );
  } else {
    // Seen from behind: the hair covers the whole head.
    ball(headC, 6.2, skin, 0.42, highlight: 0.55);
    ball(w(headS + 0.4, 0, headZ + 1.0), 6.5, hair, 0.43, highlight: 0.3);
  }

  drawLeg(nearSide);
  drawArm(nearSide, 0.50, 0.515);
}

// --- Electric unicycle (e-bike with one wheel) and its rider --------------

void _addUnicycleModel(
  List<_Item> items,
  _Frame f,
  _Local l,
  double len,
  VehicleComponent v,
) {
  final c = f.cam.toCam(l.cx, l.cy, 0);
  if (c.dep < _Cam.near || c.dep > 1100) return;
  final p = f.cam.project(c);
  if (p.dx < -100 || p.dx > f.screen.width + 100) return;
  const wheelR = 14.5;
  const tireHalf = 3.0;
  final frameColor = v.color;
  final frameDark = _tone(frameColor, -0.22);
  final frameLight = _tone(frameColor, 0.28);
  final depth = f.objectDepth ?? f.cam.depthOf(l.cx, l.cy);
  _P3 w(double s, double t, double z) => l.p(s, t, z);
  final wheelSpin = v.rollDistance / wheelR;
  final dist = f.objectDistance ?? depth;
  final near = dist < 560;
  final segs = near ? 16 : 10;
  const tireDark = Color(0xFF17191C);
  const tireMid = Color(0xFF2C3036);

  // Fat single tyre: a real tread band across the wheel's width so it reads
  // as a thick rubber hoop from every side.
  final tread = <(List<_P3>, Color)>[];
  for (var i = 0; i < segs; i++) {
    final a0 = i * 2 * math.pi / segs;
    final a1 = (i + 1) * 2 * math.pi / segs;
    final c0 = math.cos(a0) * wheelR, s0 = math.sin(a0) * wheelR;
    final c1 = math.cos(a1) * wheelR, s1 = math.sin(a1) * wheelR;
    final col = s0 > 0 ? tireMid : tireDark;
    tread.add((
      [
        w(c0, -tireHalf, wheelR + s0),
        w(c1, -tireHalf, wheelR + s1),
        w(c1, tireHalf, wheelR + s1),
        w(c0, tireHalf, wheelR + s0),
      ],
      col,
    ));
  }
  _addPolyBatch(items, f, tread, sortDepth: depth, bias: 0.14);

  // Both sidewalls, alloy rim and the hub motor.
  for (final side in [-tireHalf, tireHalf]) {
    final center = w(0, side, wheelR);
    _addDisc3D(
      items,
      f,
      center: center,
      ux: l.fx,
      uy: l.fy,
      radius: wheelR,
      color: tireDark,
      segments: segs,
      bias: side.isNegative ? 0.16 : 0.23,
      sortDepth: depth,
      strokeColor: const Color(0xFF0E1012),
      strokeWidth: 2.0,
    );
    _addDisc3D(
      items,
      f,
      center: center,
      ux: l.fx,
      uy: l.fy,
      radius: wheelR * 0.66,
      color: const Color(0xFFAFB7BE),
      segments: near ? 16 : 10,
      bias: side.isNegative ? 0.18 : 0.25,
      sortDepth: depth,
      strokeColor: const Color(0xFF5B636B),
      strokeWidth: 1.4,
    );
    _addDisc3D(
      items,
      f,
      center: center,
      ux: l.fx,
      uy: l.fy,
      radius: wheelR * 0.42,
      color: const Color(0xFF343A41),
      segments: 14,
      bias: side.isNegative ? 0.20 : 0.27,
      sortDepth: depth,
    );
    _addDisc3D(
      items,
      f,
      center: center,
      ux: l.fx,
      uy: l.fy,
      radius: wheelR * 0.16,
      color: frameLight,
      segments: 10,
      bias: side.isNegative ? 0.22 : 0.29,
      sortDepth: depth,
    );
  }
  // Spokes / rolling markers on both sides.
  final spokeSegs = <(_P3, _P3)>[];
  for (var i = 0; i < 4; i++) {
    final a = i * math.pi / 2 - wheelSpin;
    final ds = math.cos(a) * wheelR * 0.62;
    final dz = math.sin(a) * wheelR * 0.62;
    for (final side in [-tireHalf, tireHalf]) {
      spokeSegs.add((w(-ds, side, wheelR - dz), w(ds, side, wheelR + dz)));
    }
  }
  _addLineBatch3D(
    items,
    f,
    spokeSegs,
    color: const Color(0xFFD4DAE0),
    widthWorld: 1.2,
    minPx: 0.5,
    maxPx: 2.2,
    sortDepth: depth,
    bias: 0.31,
  );

  void tube(_P3 a, _P3 b, {Color? color, double width = 3.4, double bias = 0.34}) {
    _addPolyline3D(
      items,
      f,
      [a, b],
      color: color ?? frameColor,
      widthWorld: width,
      minPx: 1.2,
      maxPx: 6.0,
      sortDepth: depth,
      bias: bias,
    );
  }

  // Axle bracket and footplates on both sides of the wheel.
  final plateT = tireHalf + 4.2;
  tube(
    w(0, -plateT, wheelR),
    w(0, plateT, wheelR),
    color: const Color(0xFF2B3036),
    width: 4.0,
    bias: 0.35,
  );
  for (final side in const [-1.0, 1.0]) {
    tube(
      w(-5.0, side * plateT, wheelR),
      w(5.2, side * plateT, wheelR),
      color: const Color(0xFF3C434B),
      width: 4.4,
      bias: 0.36,
    );
    tube(
      w(-3.8, side * plateT, wheelR + 1.0),
      w(4.0, side * plateT, wheelR + 1.0),
      color: const Color(0xFF7D878F),
      width: 1.8,
      bias: 0.37,
    );
  }

  // Fender shell wrapping the top of the wheel with a white LED strip.
  final shellPts = <_P3>[];
  final stripPts = <_P3>[];
  for (var i = 0; i <= 12; i++) {
    final a = -2.72 + (2.34 * i / 12);
    final rr = wheelR + 3.4;
    shellPts.add(
      w(math.cos(a) * rr, 0, wheelR + math.sin(a) * rr),
    );
    final rs = wheelR + 4.4;
    stripPts.add(
      w(math.cos(a) * rs, tireHalf * 0.65, wheelR + math.sin(a) * rs),
    );
  }
  _addPolyline3D(
    items,
    f,
    shellPts,
    color: const Color(0xFF23272D),
    widthWorld: 7.4,
    minPx: 1.8,
    maxPx: 10,
    sortDepth: depth,
    bias: 0.33,
  );
  _addPolyline3D(
    items,
    f,
    shellPts,
    color: frameColor,
    widthWorld: 5.0,
    minPx: 1.4,
    maxPx: 8,
    sortDepth: depth,
    bias: 0.335,
  );
  _addPolyline3D(
    items,
    f,
    [shellPts[4], shellPts[5], shellPts[6], shellPts[7], shellPts[8]],
    color: frameLight,
    widthWorld: 1.6,
    minPx: 0.7,
    maxPx: 3,
    sortDepth: depth,
    bias: 0.34,
  );
  _addPolyline3D(
    items,
    f,
    [stripPts[6], stripPts[7], stripPts[8]],
    color: const Color(0xFFE8FBFF),
    widthWorld: 2.0,
    minPx: 0.8,
    maxPx: 3.5,
    sortDepth: depth,
    bias: 0.35,
  );

  // --- Standing rider ------------------------------------------------------
  const pants = Color(0xFF2E4058);
  const hoodie = Color(0xFFF4EFE6);
  const skin = Color(0xFFF7CDAE);
  const hair = Color(0xFF3A2A23);
  const helmet = Color(0xFFF1F4F8);
  const metal = Color(0xFF2B2F35);
  final lateral = (f.cam.x - l.cx) * l.rx + (f.cam.y - l.cy) * l.ry;
  final nearSide = lateral >= 0 ? 1.0 : -1.0;
  final hip = w(-1.2, 0, wheelR + 31.0);
  final shoulder = w(3.2, 0, wheelR + 46.5);

  void ball(_P3 q, double r, Color col, double bias, {double highlight = 0.7}) {
    _addSphere(
      items,
      f,
      q.$1,
      q.$2,
      q.$3,
      r,
      col,
      sortDepth: depth,
      bias: bias,
      highlight: highlight,
    );
  }

  void limb(
    List<_P3> pts,
    double width,
    Color col,
    double bias, {
    double minPx = 1.0,
    double maxPx = 8,
  }) {
    _addPolyline3D(
      items,
      f,
      pts,
      color: col,
      widthWorld: width,
      minPx: minPx,
      maxPx: maxPx,
      sortDepth: depth,
      bias: bias,
    );
  }

  void drawLeg(double side) {
    final far = side != nearSide;
    final foot = w(0.4, side * plateT, wheelR + 2.0);
    final knee = w(2.0, side * (plateT - 0.8), wheelR + 14.0);
    final hipSide = w(-1.2, side * 2.8, wheelR + 30.0);
    limb(
      [hipSide, knee],
      4.2,
      far ? _tone(pants, -0.14) : pants,
      far ? 0.29 : 0.45,
      minPx: 1.3,
      maxPx: 9,
    );
    limb(
      [knee, foot],
      3.2,
      far ? _tone(pants, -0.14) : pants,
      far ? 0.31 : 0.47,
      minPx: 1.1,
      maxPx: 7,
    );
    // Sneaker with a bright sole stripe.
    ball(
      w(1.4, side * plateT, wheelR + 2.6),
      2.7,
      const Color(0xFFF4EFE6),
      far ? 0.32 : 0.48,
      highlight: 0.5,
    );
    limb(
      [
        w(1.2, side * (plateT + 1.6), wheelR + 1.3),
        w(1.2, side * (plateT - 1.6), wheelR + 1.3),
        w(2.6, side * plateT, wheelR + 0.5),
      ],
      1.0,
      frameColor,
      far ? 0.33 : 0.49,
      minPx: 0.7,
      maxPx: 3,
    );
  }

  void drawArm(double side, double biasArm, double biasHand) {
    final far = side != nearSide;
    final sh = w(3.0, side * 5.0, wheelR + 45.0);
    final elbow = w(4.8, side * 10.5, wheelR + 41.0);
    final hand = w(7.8, side * 13.2, wheelR + 38.0);
    limb(
      [sh, elbow],
      3.4,
      far ? frameDark : frameColor,
      biasArm,
      minPx: 1.2,
      maxPx: 8,
    );
    limb(
      [elbow, hand],
      2.8,
      far ? frameDark : frameColor,
      biasArm + 0.01,
      minPx: 1.1,
      maxPx: 7,
    );
    ball(hand, 2.2, skin, biasHand, highlight: 0.5);
  }

  // Far limbs first, then torso, then near limbs.
  drawLeg(-nearSide);
  drawArm(-nearSide, 0.35, 0.365);

  // Hips, torso and shoulders with a reflective safety stripe.
  ball(hip, 4.2, pants, 0.38, highlight: 0.4);
  ball(w(1.0, 0, wheelR + 32.0), 3.3, hoodie, 0.39, highlight: 0.3);
  limb(
    [hip, shoulder],
    8.2,
    frameColor,
    0.40,
    minPx: 1.8,
    maxPx: 16,
  );
  limb(
    [
      w(1.4, -4.4, wheelR + 38.5),
      w(1.8, 4.4, wheelR + 38.5),
    ],
    2.2,
    const Color(0xFFEAF3FF),
    0.415,
    minPx: 1.0,
    maxPx: 6,
  );
  limb(
    [
      w(2.8, -4.6, wheelR + 45.0),
      w(2.8, 4.6, wheelR + 45.0),
    ],
    3.8,
    frameColor,
    0.42,
    minPx: 1.2,
    maxPx: 8,
  );
  // Small compact backpack battery on the rider's back.
  _addSphere(
    items,
    f,
    w(-4.8, 0, wheelR + 39.5).$1,
    w(-4.8, 0, wheelR + 39.5).$2,
    w(-4.8, 0, wheelR + 39.5).$3,
    4.4,
    const Color(0xFF2C2826),
    sortDepth: depth,
    bias: 0.405,
    highlight: 0.4,
  );

  // Head with a rounded white helmet, hair at the back and dark visor.
  final camFwd = (f.cam.x - l.cx) * l.fx + (f.cam.y - l.cy) * l.fy;
  final camLat = (f.cam.x - l.cx) * l.rx + (f.cam.y - l.cy) * l.ry;
  final fromFront = camFwd > -0.45 * camLat.abs();
  if (fromFront) {
    ball(w(4.6, 0, wheelR + 55.5), 5.8, helmet, 0.43, highlight: 0.65);
    ball(w(5.4, 0, wheelR + 53.0), 5.5, skin, 0.44, highlight: 0.5);
    // Hair at the back under the helmet.
    ball(w(2.4, 0, wheelR + 52.2), 4.4, hair, 0.435, highlight: 0.2);
    // Visor band across the forehead.
    limb(
      [
        w(9.4, -4.2, wheelR + 55.4),
        w(10.2, 0, wheelR + 55.8),
        w(9.4, 4.2, wheelR + 55.4),
      ],
      1.8,
      const Color(0xFF263140),
      0.46,
      minPx: 1.0,
      maxPx: 4,
    );
    for (final side in const [-1.0, 1.0]) {
      ball(
        w(10.0, side * 2.3, wheelR + 53.4),
        1.0,
        const Color(0xFF2A1A14),
        0.465,
        highlight: 0.0,
      );
    }
    // Helmet coloured stripe over the top.
    limb(
      [
        w(0.0, -5.0, wheelR + 59.0),
        w(4.8, 0, wheelR + 61.0),
        w(9.4, 5.0, wheelR + 58.6),
      ],
      1.8,
      frameColor,
      0.47,
      minPx: 1.0,
      maxPx: 4,
    );
  } else {
    ball(w(5.0, 0, wheelR + 54.6), 5.8, helmet, 0.43, highlight: 0.6);
    ball(w(3.2, 0, wheelR + 52.4), 4.8, hair, 0.44, highlight: 0.2);
  }

  drawLeg(nearSide);
  drawArm(nearSide, 0.50, 0.515);

  // Headlight at the front of the shell, glowing at night, and a red tail
  // light while braking.
  final lamp = w(wheelR + 2.4, 0, wheelR + 3.6);
  ball(lamp, 2.4, const Color(0xFFFFF7D6), 0.48, highlight: 1.0);
  if (f.lampsOn) {
    _addGlow(
      items,
      f,
      lamp.$1,
      lamp.$2,
      lamp.$3,
      30,
      const Color(0x66FFE9A8),
      bias: 0.55,
    );
  }
  if (v.braking) {
    _addGlow(
      items,
      f,
      w(-wheelR - 2.0, 0, wheelR + 4.0).$1,
      w(-wheelR - 2.0, 0, wheelR + 4.0).$2,
      w(-wheelR - 2.0, 0, wheelR + 4.0).$3,
      20,
      const Color(0xFFFF4A36).withValues(alpha: 0.5),
      bias: 0.56,
    );
  }
  assert(len > 0);
  assert(metal.a > 0);
}

// --- Dispatch --------------------------------------------------------------

void _addVehicle(List<_Item> items, _Frame f, VehicleComponent v) {
  final rect = v.toRect();
  final vRadius =
      math.sqrt(rect.width * rect.width + rect.height * rect.height) * 0.5 + 30;
  if (!_inView(f, rect.center.dx, rect.center.dy, vRadius, maxDistance: 2000)) {
    return;
  }
  final vertical = v.travelY.abs() > v.travelX.abs();
  final fx = v.travelX;
  final fy = v.travelY;
  final len = vertical ? rect.height : rect.width;
  final wid = vertical ? rect.width : rect.height;
  final l = _Local(rect.center.dx, rect.center.dy, fx, fy);
  // One shared depth for the whole vehicle: wheels, panels and body always
  // sort together as one object, so they cannot swap or vanish while it
  // drives past. Inside the model, bias still layers the parts in order.
  final prevDepth = f.objectDepth;
  final prevDist = f.objectDistance;
  f.objectDepth = f.cam.depthOf(rect.center.dx, rect.center.dy);
  final vdx = rect.center.dx - f.cam.x;
  final vdy = rect.center.dy - f.cam.y;
  f.objectDistance = math.sqrt(vdx * vdx + vdy * vdy);
  switch (v.kind) {
    case VehicleKind.car:
      _addCarModel(items, f, l, len, wid, v);
    case VehicleKind.bus:
    case VehicleKind.publicBus:
    case VehicleKind.minibus:
      _addBusModel(items, f, l, len, wid, v.rollDistance);
    case VehicleKind.truck:
      _addTruckModel(items, f, l, len, wid, v.rollDistance);
    case VehicleKind.van:
      _addVanModel(items, f, l, len, wid, v.rollDistance);
    case VehicleKind.ambulance:
      _addAmbulanceModel(items, f, l, len, wid, v.rollDistance);
    case VehicleKind.fireTruck:
      _addFireTruckModel(items, f, l, len, wid, v.rollDistance);
    case VehicleKind.tractor:
      _addTractorModel(items, f, l, len, wid, v.rollDistance);
    case VehicleKind.bicycle:
      _addBicycleModel(items, f, l, len, v);
    case VehicleKind.ebike:
      _addUnicycleModel(items, f, l, len, v);
  }
  f.objectDepth = prevDepth;
  f.objectDistance = prevDist;
}
