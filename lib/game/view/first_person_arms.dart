part of 'first_person_view.dart';

/// First-person hailing arm.
///
/// Normal first-person play shows no body parts at all: the view stays
/// clear. Only the vehicle-hail gesture raises the player's right arm into
/// view. It starts fully below the bottom-right edge, rises smoothly toward
/// the upper-right, and returns below the screen when the hail ends (the
/// caller stops drawing it once [hail] reaches zero).
///
/// The arm is painted in screen space, slightly right of centre, so it does
/// not cover the middle of the view and keeps the same size and position
/// regardless of camera yaw, pitch, walking, running or jumping. Colours and
/// build match the top-view figure ([kPlayerSkinColor], [kPlayerJacketColor]).
void _paintFirstPersonHailArm(
  Canvas canvas,
  Size screen, {
  required double time,
  required double hail,
}) {
  if (hail <= 0.001) return;
  if (screen.width <= 0 || screen.height <= 0) return;
  final w = screen.width;
  final h = screen.height;
  final s = h / 700.0;
  final raise = Curves.easeInOutCubic.transform(hail.clamp(0.0, 1.0));

  // Right shoulder sits just below the bottom edge, right of centre. The arm
  // rests completely below the frame (fingertips included) and rises to the
  // upper-right with a small live wave at the hand.
  final shoulder = Offset(w * 0.80, h + 46 * s);
  final rest = Offset(w * 0.845, h + 130 * s);
  final raised = Offset(
    w * 0.815 + math.sin(time * 5.2) * 2.2 * s,
    h * 0.43 + math.sin(time * 2.6) * 1.8 * s,
  );
  final wrist = Offset.lerp(rest, raised, raise)!;
  final handTilt =
      -0.05 * raise + math.sin(time * 5.2) * 0.075 * raise;
  _paintFirstPersonArm(
    canvas,
    s,
    shoulder: shoulder,
    wrist: wrist,
    handTilt: handTilt,
    open: 0.15 + 0.85 * raise,
  );
}

/// One right arm from the off-screen shoulder to the hand. A two-link solve
/// keeps the upper arm and forearm at fixed lengths, so the limb bends like
/// a real arm instead of stretching while the hand moves.
void _paintFirstPersonArm(
  Canvas canvas,
  double s, {
  required Offset shoulder,
  required Offset wrist,
  required double handTilt,
  required double open,
}) {
  const ink = kPlayerInkColor;
  const skin = kPlayerSkinColor;
  const jacket = kPlayerJacketColor;
  final skinShade = Color.lerp(skin, const Color(0xFFB5644A), 0.26)!;
  final jacketDark = Color.lerp(jacket, ink, 0.36)!;
  final jacketLight = Color.lerp(jacket, Colors.white, 0.28)!;

  // Adult proportions: the upper arm is a little longer than the forearm,
  // and both scale with the screen so the arm keeps the same build in every
  // orientation.
  const l1 = 250.0;
  const l2 = 215.0;
  final toW = wrist - shoulder;
  final dist = toW.distance;
  final reach = (l1 + l2) * 0.985 * s;
  final minReach = (l1 - l2).abs() * s + 1;
  final d = dist.clamp(minReach, reach).toDouble();
  final ux = dist > 0.001 ? toW.dx / dist : 0.0;
  final uy = dist > 0.001 ? toW.dy / dist : -1.0;
  final wristEff = shoulder + Offset(ux, uy) * d;
  final a = (l1 * s * l1 * s - l2 * s * l2 * s + d * d) / (2 * d);
  final hh = math.sqrt(math.max(0.0, l1 * s * l1 * s - a * a));
  final base = shoulder + Offset(ux * a, uy * a);
  final elbowA = base + Offset(-uy, ux) * hh;
  final elbowB = base - Offset(-uy, ux) * hh;
  // Elbow points out to the right, so the arm emerges from the bottom-right
  // corner and keeps a natural bend as it rises instead of swinging across
  // the middle of the view.
  final elbow = elbowA.dx >= elbowB.dx ? elbowA : elbowB;

  final upper = elbow - shoulder;
  final upperLen = upper.distance;
  final uDir = upperLen > 0.001
      ? Offset(upper.dx / upperLen, upper.dy / upperLen)
      : const Offset(0, -1);
  final uNor = Offset(-uDir.dy, uDir.dx);
  final fore = wristEff - elbow;
  final foreLen = fore.distance;
  final fDir = foreLen > 0.001
      ? Offset(fore.dx / foreLen, fore.dy / foreLen)
      : const Offset(0, -1);
  final fNor = Offset(-fDir.dy, fDir.dx);

  // Sleeve shading across the limb gives a rounded, cylindrical arm.
  Paint sleevePaint(Offset mid, Offset nor, double halfWidth) {
    return Paint()
      ..shader = ui.Gradient.linear(
        mid - nor * halfWidth,
        mid + nor * halfWidth,
        [jacketDark, jacket, jacketLight, jacket, jacketDark],
        const [0.0, 0.28, 0.5, 0.72, 1.0],
      );
  }

  Path limbPath(
    Offset a,
    Offset b,
    double wa,
    double wb,
    Offset nor,
  ) {
    final bulge = 2.5 * s;
    final mid = Offset.lerp(a, b, 0.5)!;
    return Path()
      ..moveTo(a.dx + nor.dx * wa, a.dy + nor.dy * wa)
      ..quadraticBezierTo(
        mid.dx + nor.dx * (wa + wb) * 0.5 + nor.dx * bulge,
        mid.dy + nor.dy * (wa + wb) * 0.5 + nor.dy * bulge,
        b.dx + nor.dx * wb,
        b.dy + nor.dy * wb,
      )
      ..lineTo(b.dx - nor.dx * wb, b.dy - nor.dy * wb)
      ..quadraticBezierTo(
        mid.dx - nor.dx * (wa + wb) * 0.5 - nor.dx * bulge,
        mid.dy - nor.dy * (wa + wb) * 0.5 - nor.dy * bulge,
        a.dx - nor.dx * wa,
        a.dy - nor.dy * wa,
      )
      ..close();
  }

  // Elbow joint first so the sleeve sections join without a gap.
  canvas.drawCircle(elbow, 27 * s, Paint()..color = jacket);
  canvas.drawPath(
    limbPath(shoulder, elbow, 32 * s, 27 * s, uNor),
    sleevePaint(Offset.lerp(shoulder, elbow, 0.5)!, uNor, 32 * s),
  );
  canvas.drawPath(
    limbPath(elbow, wristEff, 27 * s, 21 * s, fNor),
    sleevePaint(Offset.lerp(elbow, wristEff, 0.5)!, fNor, 27 * s),
  );
  // End cap where the hand meets the sleeve, hidden under the cuff.
  canvas.drawCircle(wristEff, 20 * s, Paint()..color = jacketDark);

  // Soft elbow fold and a highlight along the forearm.
  final foldMid = Offset.lerp(
    Offset.lerp(shoulder, elbow, 0.5)!,
    elbow,
    0.82,
  )!;
  canvas.drawLine(
    foldMid - fNor * 14 * s,
    foldMid + fNor * 10 * s,
    Paint()
      ..color = jacketDark.withValues(alpha: 0.55)
      ..strokeWidth = 2.2 * s
      ..strokeCap = StrokeCap.round,
  );
  final hiA = elbow + fDir * 44 * s - fNor * 8 * s;
  final hiB = wristEff - fDir * 32 * s - fNor * 7 * s;
  canvas.drawLine(
    hiA,
    hiB,
    Paint()
      ..color = jacketLight.withValues(alpha: 0.38)
      ..strokeWidth = 5.5 * s
      ..strokeCap = StrokeCap.round,
  );

  // The hand, then the ribbed jacket cuff over the wrist seam.
  _paintFirstPersonHand(
    canvas,
    s,
    wrist: wristEff,
    tilt: handTilt,
    open: open,
  );
  final cuffA = wristEff - fDir * 16 * s;
  final cuffB = wristEff + fDir * 4 * s;
  canvas.drawPath(
    limbPath(cuffA, cuffB, 21.5 * s, 20.5 * s, fNor),
    Paint()..color = jacketDark,
  );
  canvas.drawLine(
    cuffA + fNor * 19 * s,
    cuffA - fNor * 19 * s,
    Paint()
      ..color = jacket
      ..strokeWidth = 3.0 * s
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawLine(
    Offset.lerp(cuffA, cuffB, 0.55)! + fNor * 18 * s,
    Offset.lerp(cuffA, cuffB, 0.55)! - fNor * 18 * s,
    Paint()
      ..color = jacketLight.withValues(alpha: 0.35)
      ..strokeWidth = 1.4 * s
      ..strokeCap = StrokeCap.round,
  );
  // A sliver of wrist keeps skin and cuff from reading as two separate parts.
  canvas.drawLine(
    wristEff - fDir * 2 * s - fNor * 15.5 * s,
    wristEff - fDir * 2 * s + fNor * 15.5 * s,
    Paint()
      ..color = skinShade.withValues(alpha: 0.5)
      ..strokeWidth = 3 * s
      ..strokeCap = StrokeCap.round,
  );
}

/// Draws the right hand in its local space: wrist at the origin, fingers up
/// (-y), thumb on the left side (toward the centre of the view). [open]
/// blends from a relaxed half-curled hand (0) to an open spread hand (1).
void _paintFirstPersonHand(
  Canvas canvas,
  double s, {
  required Offset wrist,
  required double tilt,
  required double open,
}) {
  const skin = kPlayerSkinColor;
  final skinShade = Color.lerp(skin, const Color(0xFFB5644A), 0.26)!;
  final skinLight = Color.lerp(skin, Colors.white, 0.24)!;
  final skinDeep = Color.lerp(skin, const Color(0xFF7A3E2E), 0.42)!;
  final o = open.clamp(0.0, 1.0);

  canvas.save();
  canvas.translate(wrist.dx, wrist.dy);
  canvas.rotate(tilt);

  void capsule(Offset a, Offset b, double width, Color color) {
    canvas.drawLine(
      a,
      b,
      Paint()
        ..color = color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  void drawDigit(
    Offset base,
    Offset tip,
    double width, {
    bool nail = true,
    bool joint = true,
  }) {
    final dir = tip - base;
    final len = dir.distance;
    if (len < 0.01) return;
    final u = dir / len;
    final n = Offset(-u.dy, u.dx);
    final lightSide = n.dx.abs() > 0.001
        ? (n.dx < 0 ? -n : n)
        : const Offset(-1, 0);
    capsule(base, tip, width + 2.2 * s, skinShade.withValues(alpha: 0.8));
    capsule(base, tip, width, skin);
    canvas.drawLine(
      base + lightSide * width * 0.2 - u * 2 * s,
      tip + lightSide * width * 0.2 - u * 7 * s,
      Paint()
        ..color = skinLight.withValues(alpha: 0.55)
        ..strokeWidth = width * 0.34
        ..strokeCap = StrokeCap.round,
    );
    if (joint) {
      final j = base + u * (len * 0.46);
      canvas.drawLine(
        j - n * width * 0.3,
        j + n * width * 0.3,
        Paint()
          ..color = skinDeep.withValues(alpha: 0.24)
          ..strokeWidth = 1.1 * s
          ..strokeCap = StrokeCap.round,
      );
    }
    if (nail) {
      canvas.drawLine(
        tip - u * 12 * s,
        tip - u * 4.5 * s,
        Paint()
          ..color = skinLight.withValues(alpha: 0.6)
          ..strokeWidth = width * 0.44
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  // Thumb: angled out from the side of the palm, spreading more when open.
  final thumbBase = Offset(-17 * s, -19 * s);
  final thumbTip = Offset.lerp(
    Offset(-36 * s, -42 * s),
    Offset(-50 * s, -50 * s),
    o,
  )!;
  drawDigit(thumbBase, thumbTip, 15.5 * s, nail: true, joint: true);

  // Four fingers with natural lengths, widths and spread.
  const bases = [-17.0, -5.8, 5.6, 16.6];
  const lengths = [39.0, 44.0, 40.0, 31.0];
  const widths = [11.4, 11.8, 11.2, 9.8];
  for (var i = 0; i < 4; i++) {
    final base = Offset(bases[i] * s, -47 * s);
    final fan = -(1.5 - i) * (0.022 + 0.095 * o);
    final curl = 0.9 + 0.1 * o;
    final len = lengths[i] * curl * s;
    final tip = Offset(
      base.dx + math.sin(fan) * len,
      base.dy - math.cos(fan) * len,
    );
    drawDigit(base, tip, widths[i] * s);
  }

  // Palm: smooth, rounded shape with a soft gradient from light to shade.
  final palm = Path()
    ..moveTo(-14.5 * s, 5 * s)
    ..cubicTo(-24 * s, -4 * s, -26 * s, -20 * s, -24.5 * s, -34 * s)
    ..cubicTo(-23.5 * s, -46 * s, -22 * s, -52 * s, -18 * s, -55 * s)
    ..quadraticBezierTo(-2 * s, -61 * s, 18.5 * s, -55 * s)
    ..cubicTo(22.5 * s, -48 * s, 23 * s, -30 * s, 20 * s, -14 * s)
    ..cubicTo(18 * s, -4 * s, 16 * s, 2 * s, 14.5 * s, 5 * s)
    ..close();
  canvas.drawPath(
    palm,
    Paint()
      ..shader = ui.Gradient.linear(
        Offset(-26 * s, -44 * s),
        Offset(24 * s, 6 * s),
        [skinLight, skin, skinShade],
        const [0.0, 0.52, 1.0],
      ),
  );
  // Thenar pad highlight beside the thumb.
  canvas.drawCircle(
    Offset(-14 * s, -24 * s),
    11 * s,
    Paint()
      ..shader = ui.Gradient.radial(
        Offset(-14 * s, -24 * s),
        11 * s,
        [skinLight.withValues(alpha: 0.45), skinLight.withValues(alpha: 0.0)],
      ),
  );
  // Soft knuckle shadows where the fingers meet the palm.
  for (var i = 0; i < 4; i++) {
    final kx = bases[i] * s;
    canvas.drawLine(
      Offset(kx - 3.2 * s, -52 * s),
      Offset(kx + 3.2 * s, -52.5 * s),
      Paint()
        ..color = skinShade.withValues(alpha: 0.4)
        ..strokeWidth = 1.6 * s
        ..strokeCap = StrokeCap.round,
    );
  }
  // Subtle contour shade along the outer edge of the palm.
  canvas.drawPath(
    Path()
      ..moveTo(18.5 * s, -55 * s)
      ..cubicTo(22.5 * s, -48 * s, 23 * s, -30 * s, 20 * s, -14 * s)
      ..cubicTo(18 * s, -4 * s, 16 * s, 2 * s, 14.5 * s, 5 * s),
    Paint()
      ..color = skinShade.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * s
      ..strokeCap = StrokeCap.round,
  );
  canvas.restore();
}
