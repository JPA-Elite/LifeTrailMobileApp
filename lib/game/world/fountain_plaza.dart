import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'map_data.dart';

// ---------------------------------------------------------------------------
// LIFETRAIL billboard artwork
// ---------------------------------------------------------------------------

/// Design space of the billboard face. The artwork is painted in these units
/// once and then shown through the top-view homography and the first-person
/// texture quad, so both views carry the same modern look.
const int kBillboardArtWidth = 512;
const int kBillboardArtHeight = 256;

/// Paints the modern LIFETRAIL billboard face into the 512 x 256 design box.
void paintLifeTrailBillboard(Canvas canvas) {
  const w = 512.0;
  const h = 256.0;
  const full = Rect.fromLTWH(0, 0, w, h);
  final screen = RRect.fromRectAndRadius(full, const Radius.circular(26));
  canvas.save();
  canvas.clipRRect(screen);

  // Deep midnight glass backdrop.
  canvas.drawRect(
    full,
    Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        const Offset(w, h),
        const [Color(0xFF050B18), Color(0xFF0D2546), Color(0xFF071427)],
        const [0.0, 0.55, 1.0],
      ),
  );
  // Soft cyan and blue aurora glows behind the wordmark.
  canvas.drawCircle(
    const Offset(392, 66),
    124,
    Paint()
      ..shader = ui.Gradient.radial(
        const Offset(392, 66),
        124,
        const [Color(0x6627D6F5), Color(0x0027D6F5)],
        const [0.0, 1.0],
      ),
  );
  canvas.drawCircle(
    const Offset(70, 214),
    144,
    Paint()
      ..shader = ui.Gradient.radial(
        const Offset(70, 214),
        144,
        const [Color(0x552F8BFF), Color(0x002F8BFF)],
        const [0.0, 1.0],
      ),
  );

  // Flowing cyan ribbons (top and bottom), each with a wide soft pass so it
  // reads as neon without a blur mask.
  Path wave(double y, double amp, double len, double phase) {
    final p = Path();
    for (var x = -12.0; x <= w + 12; x += 6) {
      final yy = y + math.sin((x / len) * math.pi * 2 + phase) * amp;
      if (x == -12.0) {
        p.moveTo(x, yy);
      } else {
        p.lineTo(x, yy);
      }
    }
    return p;
  }

  void ribbon(
    double y,
    double amp,
    double len,
    double phase,
    Color color,
    double width,
  ) {
    final path = wave(y, amp, len, phase);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width * 3.4
        ..color = color.withValues(alpha: 0.13),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width * 1.8
        ..color = color.withValues(alpha: 0.38),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width
        ..color = color,
    );
  }

  ribbon(34, 16, 460, 0.4, const Color(0xFF23C8F0), 4.0);
  ribbon(52, 11, 360, 1.9, const Color(0xFF6FE2FF), 2.2);
  ribbon(226, 13, 420, 2.2, const Color(0xFF1AA7E0), 4.0);
  ribbon(242, 9, 320, 0.7, const Color(0xFF3CD2FF), 2.2);

  // Warm gold swoosh sweeping under the wordmark.
  final swoosh = Path()
    ..moveTo(-24, 210)
    ..cubicTo(120, 176, 330, 236, 536, 176);
  canvas.drawPath(
    swoosh,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 28
      ..color = const Color(0xFFFF9F1C).withValues(alpha: 0.16),
  );
  canvas.drawPath(
    swoosh,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 11
      ..shader = ui.Gradient.linear(
        const Offset(0, 180),
        const Offset(512, 200),
        const [Color(0xFFFFD34D), Color(0xFFFFA21C), Color(0xFFFF6B2C)],
        const [0.0, 0.55, 1.0],
      ),
  );
  canvas.drawPath(
    swoosh,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3
      ..color = const Color(0xFFFFF0B8).withValues(alpha: 0.85),
  );

  // Wordmark: wide heavy caps with a cyan neon glow.
  TextPainter word(double fontSize, Color color, {double blur = 0}) {
    final tp = TextPainter(
      text: TextSpan(
        text: 'LIFETRAIL',
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: 5,
          height: 1.0,
          shadows: blur > 0
              ? [
                  Shadow(
                    color: const Color(0xFF2FD6FF).withValues(alpha: 0.9),
                    blurRadius: blur,
                  ),
                  Shadow(
                    color: const Color(0xFF0FA8DD).withValues(alpha: 0.55),
                    blurRadius: blur * 0.45,
                  ),
                ]
              : null,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    return tp;
  }

  var size = 88.0;
  var glow = word(size, const Color(0xFF39D8FF), blur: 24);
  if (glow.width > 438) {
    size = size * 438 / glow.width;
    glow = word(size, const Color(0xFF39D8FF), blur: 24);
  }
  final main = word(size, const Color(0xFFFFFFFF));
  const centerY = 128.0;
  glow.paint(canvas, Offset((w - glow.width) / 2, centerY - glow.height / 2));
  main.paint(canvas, Offset((w - main.width) / 2, centerY - main.height / 2));

  // A few trail sparks that echo the moving lines.
  const sparks = [
    (64.0, 96.0, 3.4, 0xFF5CE0FF),
    (96.0, 158.0, 2.4, 0xFFFFD34D),
    (444.0, 122.0, 3.0, 0xFFFFB03A),
    (416.0, 176.0, 2.2, 0xFF5CE0FF),
  ];
  for (final (x, y, r, c) in sparks) {
    canvas.drawCircle(
      Offset(x, y),
      r * 2.6,
      Paint()..color = Color(c).withValues(alpha: 0.22),
    );
    canvas.drawCircle(Offset(x, y), r, Paint()..color = Color(c));
  }

  // Glass sheen across the top-left corner.
  final sheen = Path()
    ..moveTo(0, 0)
    ..lineTo(236, 0)
    ..lineTo(86, h)
    ..lineTo(0, h)
    ..close();
  canvas.drawPath(sheen, Paint()..color = const Color(0x0EFFFFFF));

  // Thin inner neon edge.
  canvas.drawRRect(
    screen.deflate(6),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFF49D8FF).withValues(alpha: 0.55),
  );
  canvas.restore();
}

ui.Picture? _billboardPicture;

/// Cached drawing of the billboard face in design units.
ui.Picture lifeTrailBillboardPicture() {
  final cached = _billboardPicture;
  if (cached != null) return cached;
  final recorder = ui.PictureRecorder();
  paintLifeTrailBillboard(Canvas(recorder));
  return _billboardPicture = recorder.endRecording();
}

/// 4 x 4 column-major matrix that maps the unit square (0,0)-(1,1) onto the
/// quadrilateral [quad] (top-left, top-right, bottom-right, bottom-left).
Float64List homographyToQuad(List<Offset> quad) {
  final x0 = quad[0].dx, y0 = quad[0].dy;
  final x1 = quad[1].dx, y1 = quad[1].dy;
  final x2 = quad[2].dx, y2 = quad[2].dy;
  final x3 = quad[3].dx, y3 = quad[3].dy;
  final dx1 = x1 - x2;
  final dx2 = x3 - x2;
  final dy1 = y1 - y2;
  final dy2 = y3 - y2;
  final sx = x0 - x1 + x2 - x3;
  final sy = y0 - y1 + y2 - y3;
  var g = 0.0;
  var h = 0.0;
  if (sx.abs() > 1e-6 || sy.abs() > 1e-6) {
    final den = dx1 * dy2 - dx2 * dy1;
    if (den.abs() > 1e-9) {
      g = (sx * dy2 - dx2 * sy) / den;
      h = (dx1 * sy - sx * dy1) / den;
    }
  }
  final a = x1 - x0 + g * x1;
  final b = x3 - x0 + h * x3;
  final d = y1 - y0 + g * y1;
  final e = y3 - y0 + h * y3;
  final m = Float64List(16);
  m[0] = a;
  m[4] = b;
  m[12] = x0;
  m[1] = d;
  m[5] = e;
  m[13] = y0;
  m[3] = g;
  m[7] = h;
  m[15] = 1;
  m[10] = 1;
  return m;
}

// ---------------------------------------------------------------------------
// Top-down landmark painting
// ---------------------------------------------------------------------------

/// Paints the whole circular fountain plaza in the top-down view, centred on
/// [center]. [time] animates the water jets, ripples and billboard glow.
void paintCenterFountainTop(
  Canvas canvas,
  Offset center,
  double time, {
  bool night = false,
}) {
  final rnd = math.Random(1907);
  canvas.save();
  canvas.translate(center.dx, center.dy);

  const plazaR = kFountainPlazaRadius;
  const basinR = kFountainBasinRadius;
  const waterR = kFountainWaterRadius;

  // Soft contact shadow of the whole plaza on the grass.
  canvas.drawCircle(
    const Offset(4, 7),
    plazaR + 3,
    Paint()..color = const Color(0x1F14210F),
  );

  // Outer paving disc and the flat stone rings.
  canvas.drawCircle(
    Offset.zero,
    plazaR,
    Paint()
      ..shader = ui.Gradient.radial(
        const Offset(-40, -50),
        plazaR * 1.7,
        const [Color(0xFFEDE3CC), Color(0xFFD6C8AA), Color(0xFFC7B795)],
        const [0.0, 0.65, 1.0],
      ),
  );
  canvas.drawCircle(
    Offset.zero,
    plazaR,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0xFFA89779),
  );
  final joint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4
    ..color = const Color(0xFFC2B08D).withValues(alpha: 0.85);
  canvas.drawCircle(Offset.zero, 150, joint);
  canvas.drawCircle(Offset.zero, 124, joint);
  canvas.drawCircle(Offset.zero, 114, joint);
  // Radial paving joints.
  for (var i = 0; i < 24; i++) {
    final a = i * 2 * math.pi / 24 + 0.07;
    final dx = math.cos(a);
    final dy = math.sin(a);
    canvas.drawLine(
      Offset(dx * 116, dy * 116),
      Offset(dx * 158, dy * 158),
      joint,
    );
  }

  // Four light stone paths from the ring to the basin at the compass points.
  for (var i = 0; i < 4; i++) {
    final a = i * math.pi / 2;
    final dx = math.cos(a);
    final dy = math.sin(a);
    final px = -dy;
    final py = dx;
    final path = Path()
      ..moveTo(dx * 110 + px * 16, dy * 110 + py * 16)
      ..lineTo(dx * plazaR + px * 19, dy * plazaR + py * 19)
      ..lineTo(dx * plazaR - px * 19, dy * plazaR - py * 19)
      ..lineTo(dx * 110 - px * 16, dy * 110 - py * 16)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFEFE6D2));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFFC9B895),
    );
  }

  // Four curved flower beds on the diagonals: soil, lawn and blossoms.
  const bedMidR = 134.0;
  const bedSweep = 0.66;
  const petals = [
    Color(0xFFF06A8A),
    Color(0xFFFFD34D),
    Color(0xFFFFF6E8),
    Color(0xFFC79EF0),
    Color(0xFFFF9D4D),
  ];
  for (var i = 0; i < 4; i++) {
    final mid = math.pi / 4 + i * math.pi / 2;
    final start = mid - bedSweep / 2;
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: bedMidR + 6),
      start,
      bedSweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..color = const Color(0xFF8B6C49),
    );
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: bedMidR),
      start,
      bedSweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 17
        ..color = const Color(0xFF4F8B45),
    );
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: bedMidR - 1),
      start + 0.06,
      bedSweep - 0.12,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..color = const Color(0xFF63A65A).withValues(alpha: 0.8),
    );
    for (var k = 0; k < 13; k++) {
      final a = start + bedSweep * (k + 0.5) / 13;
      final r = bedMidR + (rnd.nextDouble() - 0.5) * 11;
      canvas.drawCircle(
        Offset(math.cos(a) * r, math.sin(a) * r),
        2.6,
        Paint()..color = petals[(k + i * 2) % petals.length],
      );
    }
  }

  // Benches on the outer ring at the diagonals, facing the fountain.
  for (var i = 0; i < 4; i++) {
    final a = math.pi / 4 + i * math.pi / 2;
    final bx = math.cos(a) * 151;
    final by = math.sin(a) * 151;
    canvas.save();
    canvas.translate(bx, by);
    canvas.rotate(a - math.pi / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-34, -9, 68, 22).shift(const Offset(2, 3)),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0x33000000),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-32, -9, 64, 13),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFB5793C),
    );
    canvas.drawLine(
      const Offset(-28, -5),
      const Offset(28, -5),
      Paint()
        ..strokeWidth = 1.4
        ..color = const Color(0xFFE0B075),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-32, 3, 64, 7),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF8C5A2B),
    );
    for (final sx in const [-30.0, 24.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(sx, -9, 6, 19),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0xFF2E3238),
      );
    }
    canvas.restore();
  }

  // Plaza lamps between the paths and beds (a pinwheel, so the cardinal
  // approaches to the fountain stay clear). Their glow appears at night.
  for (var i = 0; i < 4; i++) {
    final a = i * math.pi / 2 + 1.2566;
    final lx = math.cos(a) * 152;
    final ly = math.sin(a) * 152;
    canvas.drawCircle(
      Offset(lx, ly),
      night ? 13 : 8,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(lx, ly),
          night ? 13 : 8,
          night
              ? const [Color(0xCCFFE08A), Color(0x00FFE08A)]
              : const [Color(0x55FFF3C9), Color(0x00FFF3C9)],
          const [0.0, 1.0],
        ),
    );
    canvas.drawCircle(
      Offset(lx, ly),
      4.4,
      Paint()..color = const Color(0xFF2B3138),
    );
    canvas.drawCircle(
      Offset(lx, ly),
      night ? 2.6 : 2.2,
      Paint()
        ..color = night ? const Color(0xFFFFE9A0) : const Color(0xFFF7F8F4),
    );
  }

  // Basin wall: soft drop shadow, broad stone rim, then the water.
  canvas.drawCircle(
    const Offset(3, 5),
    basinR + 3,
    Paint()..color = const Color(0x33131C28),
  );
  canvas.drawCircle(
    Offset.zero,
    basinR,
    Paint()
      ..shader = ui.Gradient.radial(
        const Offset(-34, -40),
        basinR * 1.7,
        const [Color(0xFFF5EDDD), Color(0xFFD8CCB3), Color(0xFFB4A586)],
        const [0.0, 0.62, 1.0],
      ),
  );
  canvas.drawCircle(
    Offset.zero,
    basinR,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = const Color(0xFF8E806A),
  );
  canvas.drawCircle(
    Offset.zero,
    waterR + 3,
    Paint()..color = const Color(0xFF9C8E76),
  );
  canvas.drawCircle(
    Offset.zero,
    waterR,
    Paint()
      ..shader = ui.Gradient.radial(
        const Offset(-18, -24),
        122,
        const [
          Color(0xFFB7E4F5),
          Color(0xFF5FB4DD),
          Color(0xFF2E7EB1),
          Color(0xFF1F5F8C),
        ],
        const [0.0, 0.35, 0.78, 1.0],
      ),
  );

  // Animated water surface: ripples and glints clipped to the pool.
  canvas.save();
  canvas.clipPath(
    Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: waterR)),
  );
  for (var k = 0; k < 3; k++) {
    final ph = (time * 0.22 + k / 3) % 1.0;
    canvas.drawCircle(
      Offset.zero,
      34 + ph * 60,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.22 * (1 - ph)),
    );
  }
  for (var i = 0; i < 26; i++) {
    final a = rnd.nextDouble() * 2 * math.pi;
    final rr = 24 + rnd.nextDouble() * 68;
    final twinkle = 0.5 + 0.5 * math.sin(time * 2.4 + i * 1.7);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(math.cos(a) * rr, math.sin(a) * rr),
        width: 4.4,
        height: 1.8,
      ),
      Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.30 * twinkle),
    );
  }
  canvas.restore();

  // Ring of water jets: an outer circle and an inner circle of small
  // pulsing sprays, matching the fountain in the first-person view.
  void jetRing(int count, double radius, double spray, double size) {
    for (var i = 0; i < count; i++) {
      final a = i * 2 * math.pi / count + 0.11;
      final dx = math.cos(a);
      final dy = math.sin(a);
      final pulse = 0.75 + 0.25 * math.sin(time * 3.1 + i * 0.9);
      final bx = dx * radius;
      final by = dy * radius;
      canvas.drawLine(
        Offset(bx, by),
        Offset(bx - dx * spray, by - dy * spray),
        Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = size * 1.3
          ..color = const Color(0xFFE6F7FF).withValues(alpha: 0.34 * pulse),
      );
      canvas.drawCircle(
        Offset(bx, by),
        size * 1.9 * pulse,
        Paint()..color = const Color(0xFFBFE9FA).withValues(alpha: 0.30),
      );
      canvas.drawCircle(
        Offset(bx, by),
        size * pulse,
        Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.95),
      );
    }
  }

  jetRing(28, 84, 15, 2.3);
  jetRing(14, 58, 10, 1.8);

  // Mist glow over the pool centre, behind the billboard.
  canvas.drawCircle(
    Offset.zero,
    44,
    Paint()
      ..shader = ui.Gradient.radial(
        Offset.zero,
        44,
        const [Color(0x55DFF4FF), Color(0x00DFF4FF)],
        const [0.0, 1.0],
      ),
  );

  // Stone plinth and metal pedestal base in the water.
  canvas.drawCircle(
    const Offset(2, 3),
    31,
    Paint()..color = const Color(0x33202A36),
  );
  canvas.drawCircle(
    Offset.zero,
    30,
    Paint()
      ..shader = ui.Gradient.linear(
        const Offset(-22, -24),
        const Offset(24, 26),
        const [Color(0xFFF1E9D8), Color(0xFFD3C6AA), Color(0xFFB7A98C)],
        const [0.0, 0.55, 1.0],
      ),
  );
  canvas.drawCircle(Offset.zero, 23, Paint()..color = const Color(0xFF5F7285));
  canvas.drawCircle(Offset.zero, 19, Paint()..color = const Color(0xFF8A9BAA));
  canvas.drawCircle(
    const Offset(-5, -7),
    6.5,
    Paint()..color = const Color(0xB3DDE6EE),
  );

  // Soft reflections of the glowing screen on the water.
  canvas.drawOval(
    const Rect.fromLTWH(-74, 12, 148, 42),
    Paint()..color = const Color(0x332AB9E8),
  );
  canvas.drawOval(
    const Rect.fromLTWH(-52, 18, 104, 26),
    Paint()..color = const Color(0x26FFC24D),
  );

  // Single-post stand (short visible stub under the screen).
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(-7, 8, 14, 26),
      const Radius.circular(3),
    ),
    Paint()
      ..shader = ui.Gradient.linear(
        const Offset(-7, 0),
        const Offset(7, 0),
        const [
          Color(0xFFE6EDF3),
          Color(0xFF8C99A6),
          Color(0xFF5E6B78),
          Color(0xFFCBD4DC),
        ],
        const [0.0, 0.35, 0.72, 1.0],
      ),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      const Rect.fromLTWH(-10, 30, 20, 7),
      const Radius.circular(3),
    ),
    Paint()..color = const Color(0xFF6B7885),
  );

  // Billboard screen quad seen in a slight 3D angle above the pool, like the
  // landmark in the reference. Left edge is nearer/taller, right edge
  // recedes a little.
  const screenQuad = [
    Offset(-76, -76), // top-left
    Offset(72, -58), // top-right
    Offset(72, 24), // bottom-right
    Offset(-76, 14), // bottom-left
  ];
  const quadPivot = Offset(-2, -26);
  Offset expand(Offset p, double factor) =>
      quadPivot + (p - quadPivot) * factor;
  final frameQuad = [for (final p in screenQuad) expand(p, 1.075)];
  final framePath = Path()..addPolygon(frameQuad, true);
  final screenPath = Path()..addPolygon(screenQuad, true);

  // Cast shadow of the billboard onto the water.
  canvas.save();
  canvas.translate(5, 9);
  canvas.drawPath(framePath, Paint()..color = const Color(0x4D071B2E));
  canvas.restore();

  // Soft halo around the screen (brighter at night).
  canvas.save();
  canvas.translate(quadPivot.dx, quadPivot.dy);
  canvas.scale(1.22, 1.26);
  canvas.translate(-quadPivot.dx, -quadPivot.dy);
  canvas.drawPath(
    framePath,
    Paint()
      ..color = const Color(0xFF39D8FF).withValues(alpha: night ? 0.30 : 0.12),
  );
  canvas.restore();

  // Brushed metal frame.
  canvas.drawPath(
    framePath,
    Paint()
      ..shader = ui.Gradient.linear(
        const Offset(-96, -88),
        const Offset(92, 34),
        const [
          Color(0xFFF2F6FA),
          Color(0xFFA6B3BF),
          Color(0xFF5C6875),
          Color(0xFFC9D3DB),
        ],
        const [0.0, 0.34, 0.68, 1.0],
      ),
  );
  canvas.drawPath(
    framePath,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xFF26313D),
  );

  // Screen artwork mapped through the homography; it reads right from every
  // side because the top view is never mirrored.
  canvas.save();
  canvas.transform(homographyToQuad(screenQuad));
  canvas.scale(1 / kBillboardArtWidth, 1 / kBillboardArtHeight);
  canvas.drawPicture(lifeTrailBillboardPicture());
  canvas.restore();

  // Thin neon edge around the glass and a specular line on the frame top.
  canvas.drawPath(
    screenPath,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xFF6FE2FF).withValues(alpha: 0.85),
  );
  canvas.drawLine(
    frameQuad[0] + const Offset(5, 2.4),
    frameQuad[1] + const Offset(-5, 5.4),
    Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6
      ..color = const Color(0x99FFFFFF),
  );

  canvas.restore();
}

// ---------------------------------------------------------------------------
// Circular highway ring and park footpaths (top-down view)
// ---------------------------------------------------------------------------

Path _ringAnnulus(Offset center, double outer, double inner) => Path()
  ..fillType = PathFillType.evenOdd
  ..addOval(Rect.fromCircle(center: center, radius: outer))
  ..addOval(Rect.fromCircle(center: center, radius: inner));

/// Paints the circular highway, both ring sidewalks, the lane markings and
/// the park footpaths for the top-down map. The fountain plaza and billboard
/// are painted on top by [paintCenterFountainTop].
void paintTownRingTop(Canvas canvas) {
  const c = Offset(kFountainX, kFountainY);

  // Soft mown-grass rings in the central park.
  for (final r in const [215.0, 330.0]) {
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 60
        ..color = const Color(0x0F5F8A45),
    );
  }

  // Paved footpaths in the park: two circular promenades and eight radial
  // paths running from the fountain plaza to the inner ring sidewalk.
  const pathColor = Color(0xFFDCD2BB);
  const pathEdge = Color(0xFFB7AA8E);
  for (final (r, w) in [
    (kParkWalkInnerRadius, 44.0),
    (kParkWalkOuterRadius, 48.0),
  ]) {
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..color = pathColor,
    );
    for (final d in [-w / 2, w / 2]) {
      canvas.drawCircle(
        c,
        r + d,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = pathEdge,
      );
    }
  }
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4;
    final ux = math.cos(a);
    final uy = math.sin(a);
    final nx = -uy;
    final ny = ux;
    const hw = kParkPathHalfWidth;
    const r0 = kFountainPlazaRadius + 8.0;
    const r1 = kParkRadius;
    final quad = Path()
      ..moveTo(kFountainX + ux * r0 + nx * hw, kFountainY + uy * r0 + ny * hw)
      ..lineTo(kFountainX + ux * r1 + nx * hw, kFountainY + uy * r1 + ny * hw)
      ..lineTo(kFountainX + ux * r1 - nx * hw, kFountainY + uy * r1 - ny * hw)
      ..lineTo(kFountainX + ux * r0 - nx * hw, kFountainY + uy * r0 - ny * hw)
      ..close();
    canvas.drawPath(quad, Paint()..color = pathColor);
    final edge = Paint()
      ..color = pathEdge
      ..strokeWidth = 2.4;
    for (final s in [-hw, hw]) {
      canvas.drawLine(
        Offset(kFountainX + ux * r0 + nx * s, kFountainY + uy * r0 + ny * s),
        Offset(kFountainX + ux * r1 + nx * s, kFountainY + uy * r1 + ny * s),
        edge,
      );
    }
  }

  // Ring sidewalks.
  canvas.drawPath(
    _ringAnnulus(c, kRingOuterSidewalkRadius, kParkRadius),
    Paint()..color = const Color(0xFFC9C4B8),
  );
  // Ring asphalt.
  canvas.drawPath(
    _ringAnnulus(c, kRingOuterRadius, kRingInnerRadius),
    Paint()..color = const Color(0xFF4A4A4A),
  );
  // Kerb lines and solid road shoulders.
  for (final (r, color, w) in [
    (kParkRadius, const Color(0xFF9C978C), 3.0),
    (kRingInnerRadius, const Color(0xFFEDEDED), 5.0),
    (kRingOuterRadius, const Color(0xFFEDEDED), 5.0),
    (kRingOuterSidewalkRadius, const Color(0xFF9C978C), 3.0),
  ]) {
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..color = color,
    );
  }
  // Dashed centre line between the two ring lanes. Each dash has the same
  // length and gap as the town highways, so the ring reads as one of them.
  final dashPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 8
    ..strokeCap = StrokeCap.butt
    ..color = const Color(0xFFF2F2F2);
  const dashLength = 90.0;
  const dashGap = 70.0;
  final dashCount = (kRingCircumference / (dashLength + dashGap)).floor();
  final period = 2 * math.pi / dashCount;
  final dashSweep = dashLength / kRingCenterRadius;
  final dashRect = Rect.fromCircle(center: c, radius: kRingCenterRadius);
  for (var i = 0; i < dashCount; i++) {
    canvas.drawArc(dashRect, i * period, dashSweep, false, dashPaint);
  }
}

/// Paints the straight roads that join the ring highway to the town grid:
/// their footpaths, asphalt and dashed centre lines. Painted after
/// [paintTownRingTop], so each road opens the ring's kerb at its junction.
void paintRingConnectorsTop(Canvas canvas) {
  const asphalt = Color(0xFF4A4A4A);
  for (final s in buildRingConnectorSidewalks()) {
    canvas.drawRect(
      Rect.fromLTWH(s.x, s.y, s.w, s.h),
      Paint()..color = Color(s.color),
    );
  }
  for (final r in buildRingConnectorRoads()) {
    canvas.drawRect(r, Paint()..color = asphalt);
  }

  // Dashed centre lines, the same marks the vertical streets carry. A dash
  // never reaches the ring, so the ring's own lane marks stay clean.
  final dashes = Paint()..color = const Color(0xFFF2F2F2);
  const dashLength = 90.0;
  const gap = 70.0;
  for (final r in buildRingConnectorRoads()) {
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
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(r.center.dx - 4, y, 8, dashLength),
            const Radius.circular(4),
          ),
          dashes,
        );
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
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, r.center.dy - 4, dashLength, 8),
            const Radius.circular(4),
          ),
          dashes,
        );
      }
    }
  }
}
