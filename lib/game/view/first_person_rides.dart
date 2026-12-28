part of 'first_person_view.dart';

// ---------------------------------------------------------------------------
// Seated passenger cabin overlay (riding a bus or van)
// ---------------------------------------------------------------------------

/// Paints the passenger compartment on top of the live town view.
///
/// The town is rendered first from the passenger seat camera (see
/// `FirstPersonView.render`), so the road, buildings, traffic, people and
/// weather are the same world seen on foot, at the correct scale and
/// alignment. This overlay is a shell with real openings (windshield and
/// side windows): everything outside the openings is vehicle interior, so
/// the view never shows gaps or missing geometry.
void _paintRideCabin(Canvas canvas, _Frame f, RideViewData ride) {
  final w = f.screen.width;
  final h = f.screen.height;
  if (w <= 0 || h <= 0) return;
  final isBus = passengerCabinIsBus(ride.kind);
  final body = switch (ride.kind) {
    VehicleKind.bus => const Color(0xFFF5BF18),
    VehicleKind.publicBus => const Color(0xFF3D7EDB),
    VehicleKind.minibus => const Color(0xFFE06666),
    VehicleKind.van => const Color(0xFF7FD8C8),
    _ => isBus ? const Color(0xFFF5BF18) : const Color(0xFF7FD8C8),
  };
  final bodyDark = Color.lerp(body, const Color(0xFF1F1A17), 0.48)!;
  final bodyLight = Color.lerp(body, Colors.white, 0.32)!;
  const ink = Color(0xFF261F1B);
  const cream = Color(0xFFEFE8D6);
  const seatMain = Color(0xFF5C4632);
  const seatDark = Color(0xFF3E2E20);
  final speedRatio = (ride.speed / 150.0).clamp(0.0, 1.3).toDouble();
  final moving = speedRatio > 0.02;

  // Window openings: the live world behind stays visible through these. The
  // windshield reaches low enough to show the road ahead, like a real bus.
  final ws = RRect.fromRectAndRadius(
    Rect.fromLTRB(w * 0.095, h * 0.075, w * 0.905, h * 0.665),
    Radius.circular(h * 0.05),
  );
  final wsRect = ws.outerRect;
  final sideLeft = RRect.fromRectAndRadius(
    Rect.fromLTRB(-w * 0.05, h * 0.12, w * 0.070, h * 0.60),
    Radius.circular(h * 0.04),
  );
  final sideRight = RRect.fromRectAndRadius(
    Rect.fromLTRB(w * 0.930, h * 0.12, w * 1.05, h * 0.60),
    Radius.circular(h * 0.04),
  );

  // Interior shell: covers everything except the window holes (even-odd).
  final shell = Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Rect.fromLTWH(0, 0, w, h))
    ..addRRect(ws)
    ..addRRect(sideLeft)
    ..addRRect(sideRight);
  canvas.drawPath(
    shell,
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
      ).createShader(Rect.fromLTWH(0, 0, w, h)),
  );

  // Faint glass sheen across the windshield.
  canvas.save();
  canvas.clipRRect(ws);
  canvas.drawPath(
    Path()
      ..moveTo(wsRect.left + wsRect.width * 0.10, wsRect.top)
      ..lineTo(wsRect.left + wsRect.width * 0.28, wsRect.top)
      ..lineTo(wsRect.left + wsRect.width * 0.10, wsRect.bottom)
      ..lineTo(wsRect.left - wsRect.width * 0.06, wsRect.bottom)
      ..close(),
    Paint()..color = const Color(0x0DFFFFFF),
  );
  canvas.restore();

  // ---- Rear-view mirror ---------------------------------------------------
  final mirrorSwing = math.sin(f.time * 2.4) * speedRatio * 2.4;
  final mirrorCenter = Offset(w * 0.5 + mirrorSwing, wsRect.top + h * 0.060);
  canvas.drawLine(
    Offset(w * 0.5, wsRect.top - h * 0.02),
    Offset(mirrorCenter.dx, mirrorCenter.dy - h * 0.032),
    Paint()
      ..color = const Color(0xFF26282B)
      ..strokeWidth = math.max(2.0, h * 0.008),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: mirrorCenter, width: w * 0.16, height: h * 0.058),
      Radius.circular(h * 0.012),
    ),
    Paint()..color = const Color(0xFF24272B),
  );
  final mirrorGlass = Rect.fromCenter(
    center: mirrorCenter,
    width: w * 0.142,
    height: h * 0.042,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(mirrorGlass, Radius.circular(h * 0.008)),
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(f.skyTop, cream, 0.45)!,
          Color.lerp(f.skyHorizon, cream, 0.55)!,
        ],
      ).createShader(mirrorGlass),
  );

  // ---- Destination sign above the windshield ----------------------------
  final signRect = Rect.fromCenter(
    center: Offset(w * 0.5, h * 0.037),
    width: w * 0.30,
    height: h * 0.042,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(signRect, Radius.circular(h * 0.01)),
    Paint()..color = const Color(0xFF1A1B1D),
  );
  final signText = ride.booking
      ? 'SELECT DESTINATION'
      : 'TO ${ride.destinationName.toUpperCase()}';
  final signPainter = TextPainter(
    text: TextSpan(
      text: signText,
      style: TextStyle(
        color: const Color(0xFFFFD23F),
        fontSize: math.max(9.0, h * 0.026),
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: signRect.width - 12);
  signPainter.paint(
    canvas,
    Offset(
      signRect.center.dx - signPainter.width / 2,
      signRect.center.dy - signPainter.height / 2,
    ),
  );

  // ---- Driver and steering wheel, seen through the windshield -----------
  canvas.save();
  canvas.clipRRect(ws);
  final driverX = wsRect.left + wsRect.width * 0.19;
  final driverBaseY = wsRect.bottom - 1;
  // Shoulders in a yellow-green uniform jacket.
  canvas.drawPath(
    Path()
      ..moveTo(driverX - w * 0.070, driverBaseY + 8)
      ..quadraticBezierTo(
        driverX - w * 0.058,
        driverBaseY - h * 0.090,
        driverX,
        driverBaseY - h * 0.102,
      )
      ..quadraticBezierTo(
        driverX + w * 0.058,
        driverBaseY - h * 0.090,
        driverX + w * 0.070,
        driverBaseY + 8,
      )
      ..close(),
    Paint()..color = isBus ? const Color(0xFF3C5A4A) : const Color(0xFF3F5468),
  );
  // Neck, head and cap.
  final headC = Offset(driverX, driverBaseY - h * 0.132);
  canvas.drawRect(
    Rect.fromCenter(
      center: Offset(driverX, driverBaseY - h * 0.092),
      width: w * 0.022,
      height: h * 0.03,
    ),
    Paint()..color = const Color(0xFFC58F68),
  );
  canvas.drawCircle(headC, h * 0.036, Paint()..color = const Color(0xFFD29B72));
  canvas.drawArc(
    Rect.fromCircle(center: headC, radius: h * 0.036),
    math.pi,
    math.pi,
    true,
    Paint()..color = isBus ? const Color(0xFF1F2A3D) : const Color(0xFF33475C),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(headC.dx + h * 0.01, headC.dy - h * 0.028),
        width: h * 0.078,
        height: h * 0.018,
      ),
      Radius.circular(h * 0.008),
    ),
    Paint()..color = isBus ? const Color(0xFF1F2A3D) : const Color(0xFF33475C),
  );
  // Steering wheel rim and spokes.
  final wheelC = Offset(driverX, wsRect.bottom - h * 0.010);
  final wheelR = math.min(w * 0.065, h * 0.100);
  canvas.drawCircle(
    wheelC,
    wheelR,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(4.0, wheelR * 0.16)
      ..color = const Color(0xFF22252A),
  );
  canvas.drawLine(
    wheelC + Offset(-wheelR, 0),
    wheelC + Offset(wheelR, 0),
    Paint()
      ..strokeWidth = math.max(2.5, wheelR * 0.10)
      ..color = const Color(0xFF2D3137),
  );
  canvas.drawCircle(
    wheelC,
    wheelR * 0.24,
    Paint()..color = const Color(0xFF2D3137),
  );
  canvas.restore();

  // ---- Dashboard / body below the windshield ----------------------------
  final dashTop = wsRect.bottom + h * 0.012;
  final dash = Path()
    ..moveTo(0, h)
    ..lineTo(0, dashTop + h * 0.03)
    ..quadraticBezierTo(w * 0.5, dashTop - h * 0.02, w, dashTop + h * 0.03)
    ..lineTo(w, h)
    ..close();
  canvas.drawPath(
    dash,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color.lerp(bodyDark, ink, 0.35)!, const Color(0xFF232528)],
      ).createShader(Rect.fromLTRB(0, dashTop, w, h)),
  );
  // Upper dash shelf: body-coloured padded edge catching light.
  final shelf = Path()
    ..moveTo(0, dashTop + h * 0.035)
    ..quadraticBezierTo(w * 0.5, dashTop - h * 0.012, w, dashTop + h * 0.035)
    ..lineTo(w, dashTop + h * 0.065)
    ..quadraticBezierTo(w * 0.5, dashTop + h * 0.02, 0, dashTop + h * 0.065)
    ..close();
  canvas.drawPath(
    shelf,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [bodyLight, body, bodyDark],
      ).createShader(Rect.fromLTRB(0, dashTop, w, dashTop + h * 0.08)),
  );
  canvas.drawLine(
    Offset(0, dashTop + h * 0.065),
    Offset(w, dashTop + h * 0.065),
    Paint()
      ..color = ink.withValues(alpha: 0.55)
      ..strokeWidth = 2,
  );
  // Air vents and glove box seam on the passenger side.
  for (var i = 0; i < 3; i++) {
    final vx = w * (0.46 + i * 0.055);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(vx, dashTop + h * 0.10),
          width: w * 0.042,
          height: h * 0.032,
        ),
        Radius.circular(h * 0.01),
      ),
      Paint()..color = const Color(0xFF17191C),
    );
    for (var k = 0; k < 3; k++) {
      canvas.drawLine(
        Offset(vx - w * 0.014, dashTop + h * 0.093 + k * h * 0.007),
        Offset(vx + w * 0.014, dashTop + h * 0.093 + k * h * 0.007),
        Paint()
          ..color = const Color(0x556B7178)
          ..strokeWidth = 1.4,
      );
    }
  }
  // A bus stop bell (yellow button) on the dash.
  canvas.drawCircle(
    Offset(w * 0.40, dashTop + h * 0.095),
    h * 0.019,
    Paint()..color = const Color(0xFF22252A),
  );
  canvas.drawCircle(
    Offset(w * 0.40, dashTop + h * 0.095),
    h * 0.011,
    Paint()..color = const Color(0xFFFFD23F),
  );

  // ---- Handrail pole and seat backs -------------------------------------
  final poleX = w * 0.912;
  canvas.drawLine(
    Offset(poleX, h * 0.04),
    Offset(poleX, h * 0.98),
    Paint()
      ..color = const Color(0xFFB3B8BD)
      ..strokeWidth = math.max(5.0, w * 0.007)
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawLine(
    Offset(poleX - 1.6, h * 0.04),
    Offset(poleX - 1.6, h * 0.98),
    Paint()
      ..color = const Color(0xDDF3F5F7)
      ..strokeWidth = math.max(1.6, w * 0.002)
      ..strokeCap = StrokeCap.round,
  );

  // Two seat backs ahead on the right, with brown vinyl and stitched seam.
  void seatBack(double x, double width, double top) {
    final r = RRect.fromRectAndRadius(
      Rect.fromLTRB(x, top, x + width, h + 10),
      Radius.circular(width * 0.22),
    );
    canvas.drawRRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [seatMain, seatDark],
        ).createShader(Rect.fromLTRB(x, top, x + width, h)),
    );
    canvas.drawRRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.5, width * 0.04)
        ..color = ink.withValues(alpha: 0.6),
    );
    // Stitch seam and grab handle on top.
    canvas.drawLine(
      Offset(x + width * 0.5, top + width * 0.22),
      Offset(x + width * 0.5, h),
      Paint()
        ..color = seatDark.withValues(alpha: 0.9)
        ..strokeWidth = math.max(1.4, width * 0.025),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x + width * 0.5, top - h * 0.008),
          width: width * 0.36,
          height: h * 0.018,
        ),
        Radius.circular(h * 0.008),
      ),
      Paint()..color = bodyDark,
    );
  }

  seatBack(w * 0.665, w * 0.15, h * 0.70);
  seatBack(w * 0.845, w * 0.145, h * 0.75);

  // ---- Window seals and pillars -----------------------------------------
  canvas.drawRRect(
    ws,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(7.0, h * 0.022)
      ..color = const Color(0xFF2A2C30),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      ws.outerRect.inflate(h * 0.014),
      Radius.circular(h * 0.07),
    ),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(3.0, h * 0.008)
      ..color = bodyDark,
  );
  for (final side in [sideLeft, sideRight]) {
    canvas.drawRRect(
      side,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(5.0, h * 0.015)
        ..color = const Color(0xFF2A2C30),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        side.outerRect.inflate(h * 0.010),
        Radius.circular(h * 0.055),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.5, h * 0.007)
        ..color = bodyDark,
    );
  }

  // Subtle travel streaks along the side glass, matching the moving world.
  if (moving) {
    for (final side in const [0, 1]) {
      final clip = side == 0 ? sideLeft : sideRight;
      final strip = clip.outerRect;
      canvas.save();
      canvas.clipRRect(clip);
      for (var i = 0; i < 3; i++) {
        final t = ((i / 3.0) + f.time * speedRatio * 0.8) % 1.0;
        canvas.drawLine(
          Offset(strip.left + 2, strip.top + strip.height * (0.2 + t * 0.7)),
          Offset(
            strip.left + strip.width * 0.8,
            strip.top + strip.height * (0.2 + t * 0.7) + (side == 0 ? 6 : -6),
          ),
          Paint()
            ..color = const Color(0x33FFFFFF)
            ..strokeWidth = 3.0
            ..strokeCap = StrokeCap.round,
        );
      }
      canvas.restore();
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
    text.paint(canvas, Offset(w * 0.60, dashTop + h * 0.04 - text.height / 2));
  }
}
