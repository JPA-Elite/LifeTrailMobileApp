part of 'first_person_view.dart';

// ---------------------------------------------------------------------------
// Seated passenger cabin overlay (riding a bus, van or minibus)
// ---------------------------------------------------------------------------

/// Projects local cabin points (forward along the vehicle, right of travel,
/// up from the passenger's eyes) into the live first-person camera. Because
/// the camera includes the passenger's head turn, every window, pillar and
/// seat turns naturally around the seat when the player looks around.
class _RideCabinView {
  _RideCabinView(this.cam, this.heading);

  final _Cam cam;
  final double heading;
  late final double fx = math.sin(heading);
  late final double fy = -math.cos(heading);
  late final double rx = math.cos(heading);
  late final double ry = math.sin(heading);

  _V v(double fwd, double right, double up) {
    final wx = cam.x + fx * fwd + rx * right;
    final wy = cam.y + fy * fwd + ry * right;
    return cam.toCam(wx, wy, cam.eyeZ + up);
  }

  /// Screen point for a local cabin point (null when behind the near plane).
  Offset? point(
    double fwd,
    double right,
    double up, {
    double near = _Cam.near,
  }) {
    final c = v(fwd, right, up);
    if (c.dep < near) return null;
    return cam.project(c);
  }

  /// Clipped, projected polygon for a flat cabin panel.
  List<Offset>? poly(List<(double, double, double)> pts) {
    final vs = [for (final p in pts) v(p.$1, p.$2, p.$3)];
    return _projectPoly(cam, vs);
  }

  /// Clipped screen segment between two local points.
  (Offset, Offset)? segment(
    (double, double, double) a,
    (double, double, double) b,
  ) {
    var va = v(a.$1, a.$2, a.$3);
    var vb = v(b.$1, b.$2, b.$3);
    if (va.dep < _Cam.near && vb.dep < _Cam.near) return null;
    if (va.dep < _Cam.near) {
      final t = (_Cam.near - va.dep) / (vb.dep - va.dep);
      va = _V(
        va.lat + (vb.lat - va.lat) * t,
        _Cam.near,
        va.dz + (vb.dz - va.dz) * t,
        va.hdep + (vb.hdep - va.hdep) * t,
      );
    } else if (vb.dep < _Cam.near) {
      final t = (_Cam.near - vb.dep) / (va.dep - vb.dep);
      vb = _V(
        vb.lat + (va.lat - vb.lat) * t,
        _Cam.near,
        vb.dz + (va.dz - vb.dz) * t,
        vb.hdep + (va.hdep - vb.hdep) * t,
      );
    }
    return (cam.project(va), cam.project(vb));
  }
}

Path? _cabinPolyPath(_RideCabinView view, List<(double, double, double)> pts) {
  final projected = view.poly(pts);
  if (projected == null || projected.length < 3) return null;
  return Path()..addPolygon(projected, true);
}

/// Splits the side wall into window panes, front to rear, with pillars.
List<(double, double)> _cabinSidePanes(double front, double back) {
  const pane = 27.0;
  const pillar = 6.0;
  final out = <(double, double)>[];
  var f = front;
  while (f - pane > back) {
    out.add((f, f - pane));
    f -= pane + pillar;
  }
  if (f - back > 10) out.add((f, back));
  return out;
}

/// Paints the passenger compartment on top of the live town view.
///
/// The town is rendered first from the passenger seat camera (see
/// `FirstPersonView.render`), so the road, buildings, traffic, people and
/// weather are the same world seen on foot, at the correct scale and
/// alignment. This overlay builds the cabin around the seat as real openings
/// (windshield, side windows, rear window): everything outside the openings
/// is vehicle interior. Looking around inside the vehicle turns the whole
/// cabin with the view, like sitting in a real seat.
void _paintRideCabin(Canvas canvas, _Frame f, RideViewData ride) {
  final w = f.screen.width;
  final h = f.screen.height;
  if (w <= 0 || h <= 0) return;
  final isBus = passengerCabinIsBus(ride.kind);
  final isAmbulance = ride.kind == VehicleKind.ambulance;
  final body = switch (ride.kind) {
    VehicleKind.bus => const Color(0xFFF5BF18),
    VehicleKind.publicBus => const Color(0xFF3D7EDB),
    VehicleKind.minibus => const Color(0xFFE06666),
    VehicleKind.van => const Color(0xFF7FD8C8),
    VehicleKind.ambulance => const Color(0xFFF2F4F7),
    _ => isBus ? const Color(0xFFF5BF18) : const Color(0xFF7FD8C8),
  };
  final bodyDark = Color.lerp(
    body,
    const Color(0xFF1F1A17),
    isAmbulance ? 0.34 : 0.48,
  )!;
  final bodyLight = Color.lerp(body, Colors.white, 0.38)!;
  const ink = Color(0xFF261F1B);
  final cream = isAmbulance ? const Color(0xFFE4EEF3) : const Color(0xFFEFE8D6);
  const seatMain = Color(0xFF5C4632);
  const seatDark = Color(0xFF3E2E20);
  final speedRatio = (ride.speed / 150.0).clamp(0.0, 1.3).toDouble();
  final moving = speedRatio > 0.02;

  final cam = f.cam;
  final view = _RideCabinView(cam, ride.headingYaw);

  // Real cabin box around the passenger's eyes. The eye sits toward the
  // front-right of the vehicle, so the walls are not symmetric around it.
  final size = vehicleLaneSize(ride.kind);
  final halfLen = size.x / 2;
  final halfWid = size.y / 2;
  final seat = passengerSeatFor(ride.kind);
  final frontDist = math.max(26.0, halfLen - seat.ahead);
  final rearDist = halfLen + seat.ahead;
  final rightDist = math.max(19.0, halfWid - seat.side);
  final leftDist = halfWid + seat.side;
  final centerRight = -seat.side;
  final roofUp = isBus ? 19.0 : 17.0;
  final floorDown = isBus ? 42.0 : 36.0;
  final dashUp = isBus ? -12.0 : -11.0;
  final windTop = roofUp - 7.0;
  final sideBottom = dashUp + 1.0;
  final sideTop = roofUp - 9.0;

  // ---- Window openings ---------------------------------------------------
  final windows = <(Path path, bool side)>[];
  Path? windshieldPath;

  final windLeft = -(leftDist - 6);
  final windRight = rightDist - 3;
  final windshield = _cabinPolyPath(view, [
    (frontDist, windLeft, dashUp),
    (frontDist, windRight, dashUp),
    (frontDist, windRight, windTop),
    (frontDist, windLeft, windTop),
  ]);
  if (windshield != null) {
    windows.add((windshield, false));
    windshieldPath = windshield;
  }

  final rearLeft = math.max(-leftDist + 3, centerRight - 20);
  final rearRight = math.min(rightDist - 3, centerRight + 20);
  final rearTop = math.min(roofUp - 4, 10.0);
  final rear = _cabinPolyPath(view, [
    (-rearDist, rearLeft, -8.0),
    (-rearDist, rearRight, -8.0),
    (-rearDist, rearRight, rearTop),
    (-rearDist, rearLeft, rearTop),
  ]);
  if (rear != null) windows.add((rear, false));

  final sideFront = frontDist - 4;
  final sideBack = -(rearDist - 12);
  for (final pane in _cabinSidePanes(sideFront, sideBack)) {
    final a = pane.$1;
    final b = pane.$2;
    final leftPane = _cabinPolyPath(view, [
      (a, -leftDist, sideBottom),
      (b, -leftDist, sideBottom),
      (b, -leftDist, sideTop),
      (a, -leftDist, sideTop),
    ]);
    if (leftPane != null) windows.add((leftPane, true));
    final rightPane = _cabinPolyPath(view, [
      (a, rightDist, sideBottom),
      (b, rightDist, sideBottom),
      (b, rightDist, sideTop),
      (a, rightDist, sideTop),
    ]);
    if (rightPane != null) windows.add((rightPane, true));
  }

  // ---- Compartment layer: interior shell, clear windows, then details ----
  // A separate layer lets the window areas be cleared to transparency, so
  // the live town drawn behind the overlay shows through every opening.
  canvas.saveLayer(Rect.fromLTWH(0, 0, w, h), Paint());
  final full = Rect.fromLTWH(0, 0, w, h);
  canvas.drawRect(
    full,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(cream, ink, 0.34)!,
          Color.lerp(cream, ink, 0.14)!,
          cream,
          Color.lerp(cream, ink, 0.10)!,
        ],
        stops: const [0.0, 0.18, 0.52, 1.0],
      ).createShader(full),
  );
  final clearPaint = Paint()..blendMode = BlendMode.clear;
  for (final win in windows) {
    canvas.drawPath(win.$1, clearPaint);
  }

  // ---- Ceiling and floor -------------------------------------------------
  final ceiling = _cabinPolyPath(view, [
    (frontDist, -leftDist, roofUp),
    (frontDist, rightDist, roofUp),
    (-rearDist, rightDist, roofUp),
    (-rearDist, -leftDist, roofUp),
  ]);
  if (ceiling != null) {
    canvas.drawPath(ceiling, Paint()..color = Color.lerp(cream, ink, 0.30)!);
    final ribPaint = Paint()
      ..color = ink.withValues(alpha: 0.22)
      ..strokeWidth = math.max(1.5, h * 0.004);
    for (var fr = frontDist - 16; fr > -rearDist; fr -= 24) {
      final rib = view.segment(
        (fr, -leftDist, roofUp),
        (fr, rightDist, roofUp),
      );
      if (rib != null) canvas.drawLine(rib.$1, rib.$2, ribPaint);
    }
    // Two slim ceiling light strips along the cabin.
    final lightPaint = Paint()
      ..color = const Color(0x55FFF6D8)
      ..strokeWidth = math.max(2.5, h * 0.008)
      ..strokeCap = StrokeCap.round;
    for (final off in const [-0.22, 0.22]) {
      final strip = view.segment(
        (frontDist - 16, centerRight + halfWid * off, roofUp),
        (-rearDist + 16, centerRight + halfWid * off, roofUp),
      );
      if (strip != null) canvas.drawLine(strip.$1, strip.$2, lightPaint);
    }
  }
  final floor = _cabinPolyPath(view, [
    (frontDist, -leftDist, -floorDown),
    (frontDist, rightDist, -floorDown),
    (-rearDist, rightDist, -floorDown),
    (-rearDist, -leftDist, -floorDown),
  ]);
  if (floor != null) {
    canvas.drawPath(floor, Paint()..color = const Color(0xFF3B332C));
    final aisle = _cabinPolyPath(view, [
      (frontDist, centerRight - 5, -floorDown),
      (frontDist, centerRight + 5, -floorDown),
      (-rearDist, centerRight + 5, -floorDown),
      (-rearDist, centerRight - 5, -floorDown),
    ]);
    if (aisle != null) {
      canvas.drawPath(aisle, Paint()..color = const Color(0xFF4A4037));
    }
  }

  // ---- Seat rows behind the passenger -----------------------------------
  final seatW = halfWid * 0.72;
  final seatH = floorDown - 4.0;
  final seatColumnOffset = halfWid * 0.48;
  void drawSeatBack(double fwd, double right) {
    final base = view.v(fwd, right, -floorDown);
    if (base.dep < _Cam.near + 1) return;
    final p = cam.project(base);
    final scale = cam.focal / base.dep;
    final halfPx = seatW * scale / 2 + 8;
    if (p.dx + halfPx < 0 || p.dx - halfPx > w) return;
    if (p.dy < -40 || p.dy - seatH * scale > h + 40) return;
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.scale(scale, scale);
    final rect = Rect.fromLTRB(-seatW / 2, -seatH, seatW / 2, 4);
    final rr = RRect.fromRectAndRadius(rect, Radius.circular(seatW * 0.22));
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [seatMain, seatDark],
        ).createShader(rect),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, seatW * 0.04)
        ..color = ink.withValues(alpha: 0.6),
    );
    // Stitch seam and a small dark grab handle on top.
    canvas.drawLine(
      Offset(0, -seatH + seatW * 0.22),
      Offset(0, 4),
      Paint()
        ..color = seatDark.withValues(alpha: 0.9)
        ..strokeWidth = math.max(0.5, seatW * 0.025),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, -seatH + 0.5),
          width: seatW * 0.24,
          height: 1.2,
        ),
        const Radius.circular(0.6),
      ),
      Paint()..color = Color.lerp(seatDark, ink, 0.3)!,
    );
    canvas.restore();
  }

  final rows = <double>[];
  for (double fr = -20.0; fr > -(rearDist - 10.0); fr -= 24.0) {
    rows.add(fr);
  }
  for (final fr in rows.reversed) {
    drawSeatBack(fr, centerRight - seatColumnOffset);
    drawSeatBack(fr, centerRight + seatColumnOffset);
  }

  // ---- Dashboard / body below the windshield ----------------------------
  // Dark footwell under the dash, then the body-coloured dash face lip.
  final footwell = _cabinPolyPath(view, [
    (frontDist, -leftDist + 1, -floorDown),
    (frontDist, rightDist - 1, -floorDown),
    (frontDist, rightDist - 1, dashUp - 5),
    (frontDist, -leftDist + 1, dashUp - 5),
  ]);
  if (footwell != null) {
    canvas.drawPath(footwell, Paint()..color = const Color(0xFF26282B));
  }
  final dashFront = _cabinPolyPath(view, [
    (frontDist, -leftDist + 1, dashUp - 5),
    (frontDist, rightDist - 1, dashUp - 5),
    (frontDist, rightDist - 1, dashUp),
    (frontDist, -leftDist + 1, dashUp),
  ]);
  if (dashFront != null) {
    canvas.drawPath(
      dashFront,
      Paint()..color = Color.lerp(bodyDark, ink, 0.30)!,
    );
  }
  final dashTop = _cabinPolyPath(view, [
    (frontDist, -leftDist + 1, dashUp),
    (frontDist, rightDist - 1, dashUp),
    (frontDist - 13, rightDist - 1, dashUp),
    (frontDist - 13, -leftDist + 1, dashUp),
  ]);
  if (dashTop != null) {
    canvas.drawPath(
      dashTop,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [bodyLight, body, bodyDark],
        ).createShader(dashTop.getBounds()),
    );
    final shelfEdge = view.segment(
      (frontDist - 13, -leftDist + 1, dashUp),
      (frontDist - 13, rightDist - 1, dashUp),
    );
    if (shelfEdge != null) {
      canvas.drawLine(
        shelfEdge.$1,
        shelfEdge.$2,
        Paint()
          ..color = ink.withValues(alpha: 0.55)
          ..strokeWidth = 2,
      );
    }
  }
  // Air vents on the passenger side of the dash top.
  for (final ventRight in [centerRight + 15.0, centerRight + 20.0]) {
    final vent = _cabinPolyPath(view, [
      (frontDist - 4.5, ventRight - 1.6, dashUp + 0.02),
      (frontDist - 4.5, ventRight + 1.6, dashUp + 0.02),
      (frontDist - 7.5, ventRight + 1.6, dashUp + 0.02),
      (frontDist - 7.5, ventRight - 1.6, dashUp + 0.02),
    ]);
    if (vent != null) {
      canvas.drawPath(vent, Paint()..color = const Color(0xFF17191C));
    }
  }

  // ---- Driver and steering wheel, seen through the windshield -----------
  final driverRight = centerRight - halfWid * 0.16;
  final driverHeadUp = dashUp + 17.5;
  final wheelR = math.min(halfWid * 0.14, 4.2);
  final wheelFwd = frontDist - 4.0;
  final wheelUp = dashUp + 4.0;

  void drawDriverAndWheel() {
    final hv = view.v(frontDist - 5.0, driverRight, driverHeadUp);
    if (hv.dep > _Cam.near + 2) {
      final p = cam.project(hv);
      final scale = cam.focal / hv.dep;
      if (p.dx > -120 && p.dx < w + 120) {
        canvas.save();
        canvas.translate(p.dx, p.dy);
        canvas.scale(scale, scale);
        final jacket = isAmbulance
            ? const Color(0xFFEAF3F7)
            : (isBus ? const Color(0xFF3C5A4A) : const Color(0xFF3F5468));
        final capColor = isAmbulance
            ? const Color(0xFF2D5B86)
            : (isBus ? const Color(0xFF1F2A3D) : const Color(0xFF33475C));
        // Shoulders and torso in the uniform jacket.
        canvas.drawPath(
          Path()
            ..moveTo(-6.2, 16)
            ..quadraticBezierTo(-5.4, 4.8, 0, 3.6)
            ..quadraticBezierTo(5.4, 4.8, 6.2, 16)
            ..close(),
          Paint()..color = jacket,
        );
        // Neck, head and cap.
        canvas.drawRect(
          Rect.fromCenter(
            center: const Offset(0, 3.2),
            width: 2.4,
            height: 3.6,
          ),
          Paint()..color = const Color(0xFFC58F68),
        );
        canvas.drawCircle(
          Offset.zero,
          2.2,
          Paint()..color = const Color(0xFFD29B72),
        );
        canvas.drawArc(
          Rect.fromCircle(center: Offset.zero, radius: 2.2),
          math.pi,
          math.pi,
          true,
          Paint()..color = capColor,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: const Offset(0.5, -1.9),
              width: 6.0,
              height: 1.3,
            ),
            const Radius.circular(0.65),
          ),
          Paint()..color = capColor,
        );
        canvas.restore();
      }
    }
    // Steering wheel rim and spokes.
    final wheelPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(3.0, h * 0.009)
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF22252A);
    const steps = 24;
    Offset? prev;
    for (var i = 0; i <= steps; i++) {
      final a = i / steps * math.pi * 2;
      final pt = view.point(
        wheelFwd,
        driverRight + math.cos(a) * wheelR,
        wheelUp + math.sin(a) * wheelR,
      );
      if (pt != null && prev != null) canvas.drawLine(prev, pt, wheelPaint);
      prev = pt;
    }
    final hub = view.point(wheelFwd, driverRight, wheelUp);
    if (hub != null) {
      for (final a in [0.0, math.pi * 0.5, math.pi]) {
        final end = view.point(
          wheelFwd,
          driverRight + math.cos(a) * wheelR,
          wheelUp + math.sin(a) * wheelR,
        );
        if (end != null) {
          canvas.drawLine(
            hub,
            end,
            Paint()
              ..strokeWidth = math.max(2.0, h * 0.006)
              ..strokeCap = StrokeCap.round
              ..color = const Color(0xFF2D3137),
          );
        }
      }
      canvas.drawCircle(
        hub,
        math.max(2.5, h * 0.008),
        Paint()..color = const Color(0xFF2D3137),
      );
    }
  }

  if (windshieldPath != null) {
    canvas.save();
    canvas.clipPath(windshieldPath);
    drawDriverAndWheel();
    canvas.restore();
  }

  // ---- Handrail pole near the passenger door ----------------------------
  final pole = view.segment(
    (10.0, rightDist - 3.0, -floorDown),
    (10.0, rightDist - 3.0, roofUp),
  );
  if (pole != null) {
    canvas.drawLine(
      pole.$1,
      pole.$2,
      Paint()
        ..color = const Color(0xFFB3B8BD)
        ..strokeWidth = math.max(4.0, w * 0.006)
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      pole.$1 + const Offset(-1.6, 0),
      pole.$2 + const Offset(-1.6, 0),
      Paint()
        ..color = const Color(0xDDF3F5F7)
        ..strokeWidth = math.max(1.5, w * 0.002)
        ..strokeCap = StrokeCap.round,
    );
  }

  // ---- Rear-view mirror, hanging at the top of the windshield -----------
  final mirrorSwing = math.sin(f.time * 2.4) * speedRatio * 0.25;
  final mirrorStem = view.segment(
    (frontDist - 0.8, centerRight + mirrorSwing, windTop + 0.4),
    (frontDist - 2.0, centerRight + mirrorSwing, windTop - 0.5),
  );
  if (mirrorStem != null) {
    canvas.drawLine(
      mirrorStem.$1,
      mirrorStem.$2,
      Paint()
        ..color = const Color(0xFF26282B)
        ..strokeWidth = math.max(2.0, h * 0.007),
    );
  }
  final mirrorCenter = view.v(
    frontDist - 2.0,
    centerRight + mirrorSwing,
    windTop - 1.4,
  );
  if (mirrorCenter.dep > _Cam.near + 2) {
    final p = cam.project(mirrorCenter);
    final scale = cam.focal / mirrorCenter.dep;
    const mw = 12.5;
    const mh = 3.3;
    final outer = Rect.fromCenter(center: Offset.zero, width: mw, height: mh);
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.scale(scale, scale);
    canvas.drawRRect(
      RRect.fromRectAndRadius(outer, const Radius.circular(0.8)),
      Paint()..color = const Color(0xFF24272B),
    );
    final glass = Rect.fromCenter(
      center: Offset.zero,
      width: mw * 0.86,
      height: mh * 0.68,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(glass, const Radius.circular(0.5)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(f.skyTop, cream, 0.45)!,
            Color.lerp(f.skyHorizon, cream, 0.55)!,
          ],
        ).createShader(glass),
    );
    canvas.restore();
  }

  // ---- Destination sign above the windshield ----------------------------
  void drawDestinationSign() {
    const halfW = 13.0;
    final fwd = frontDist - 0.6;
    final top = windTop + 1.4;
    final bottom = math.min(roofUp - 1.0, top + 4.4);
    final corners = [
      view.v(fwd, centerRight - halfW, top),
      view.v(fwd, centerRight + halfW, top),
      view.v(fwd, centerRight + halfW, bottom),
      view.v(fwd, centerRight - halfW, bottom),
    ];
    if (corners.any((c) => c.dep < _Cam.near + 1)) return;
    final pts = [for (final c in corners) cam.project(c)];
    final quad = Path()..addPolygon(pts, true);
    canvas.drawPath(quad, Paint()..color = const Color(0xFF1A1B1D));
    canvas.drawPath(
      quad,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, h * 0.005)
        ..color = const Color(0xFF3B3E44),
    );
    final tl = pts[0];
    final tr = pts[1];
    final bl = pts[3];
    final ux = tr - tl;
    final uy = bl - tl;
    final width = ux.distance;
    final height = uy.distance;
    if (width < 12 || height < 6) return;
    final center = Offset(
      (pts[0].dx + pts[1].dx + pts[2].dx + pts[3].dx) / 4,
      (pts[0].dy + pts[1].dy + pts[2].dy + pts[3].dy) / 4,
    );
    final angle = math.atan2(ux.dy, ux.dx);
    final label = ride.booking
        ? 'SELECT DESTINATION'
        : 'TO ${ride.destinationName.toUpperCase()}';
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          color: Color(0xFFFFD23F),
          fontSize: 14,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout();
    final fit = math.min(width * 0.86 / tp.width, height * 0.66 / tp.height);
    if (!fit.isFinite || fit <= 0) return;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.scale(fit);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  drawDestinationSign();

  // ---- Window seals and pillars -----------------------------------------
  final framePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = math.max(4.0, h * 0.013)
    ..color = const Color(0xFF2A2C30);
  final trimPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = math.max(7.0, h * 0.022)
    ..color = bodyDark;
  for (final win in windows) {
    canvas.drawPath(win.$1, trimPaint);
    canvas.drawPath(win.$1, framePaint);
  }

  // Faint glass sheen and travel streaks inside every window opening.
  for (final win in windows) {
    final path = win.$1;
    final b = path.getBounds();
    if (b.isEmpty) continue;
    canvas.save();
    canvas.clipPath(path);
    final sheen = Path()
      ..moveTo(b.left + b.width * 0.10, b.top)
      ..lineTo(b.left + b.width * 0.28, b.top)
      ..lineTo(b.left + b.width * 0.10, b.bottom)
      ..lineTo(b.left - b.width * 0.08, b.bottom)
      ..close();
    canvas.drawPath(sheen, Paint()..color = const Color(0x0FFFFFFF));
    if (win.$2 && moving) {
      for (var i = 0; i < 3; i++) {
        final t = ((i / 3.0) + f.time * speedRatio * 0.8) % 1.0;
        final y = b.top + b.height * (0.2 + t * 0.7);
        canvas.drawLine(
          Offset(b.left + 2, y),
          Offset(b.left + b.width * 0.8, y + 6),
          Paint()
            ..color = const Color(0x22FFFFFF)
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round,
        );
      }
    }
    canvas.restore();
  }

  canvas.restore();

  // ---- Ambulance emergency lighting and medical badge --------------------
  if (isAmbulance) {
    final pulse = (math.sin(f.time * 9.0) + 1) * 0.5;
    final tint = pulse > 0.5
        ? const Color(0xFFFF3D3D)
        : const Color(0xFF3D7BFF);
    canvas.drawRect(
      full,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.85),
          radius: 1.05,
          colors: [
            tint.withValues(alpha: 0.16 + 0.12 * pulse),
            Colors.transparent,
          ],
        ).createShader(full),
    );
    final badge = view.point(frontDist - 8.0, centerRight + 13.0, dashUp + 1.5);
    if (badge != null) {
      final r = math.max(10.0, h * 0.028);
      final red = Paint()..color = const Color(0xFFD83A3A);
      canvas.drawCircle(badge, r, Paint()..color = const Color(0xF2FFFFFF));
      canvas.drawCircle(
        badge,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.4, r * 0.14)
          ..color = const Color(0xFFD83A3A),
      );
      final arm = r * 0.62;
      final thick = r * 0.34;
      canvas.drawRect(
        Rect.fromCenter(center: badge, width: arm * 2, height: thick),
        red,
      );
      canvas.drawRect(
        Rect.fromCenter(center: badge, width: thick, height: arm * 2),
        red,
      );
    }
  }

  // ---- Door warning while the passenger door is open --------------------
  if (ride.doorOpen > 0.05) {
    final pulse = 0.55 + 0.45 * math.sin(f.time * 6.0).abs();
    final text = TextPainter(
      text: TextSpan(
        text: 'DOOR OPEN',
        style: TextStyle(
          color: const Color(0xFFFFC83D).withValues(alpha: pulse),
          fontSize: math.max(8.0, h * 0.022),
          fontWeight: FontWeight.w800,
          letterSpacing: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, Offset(w * 0.5 - text.width / 2, h * 0.16));
  }
}
