import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

/// Top-down bench shared by the town map and building interiors. Always
/// drawn level with the screen (never a perspective photo), so every bench
/// reads as a clean horizontal piece of furniture.
void drawTopViewBench(Canvas canvas, Rect rect) {
  const wood = Color(0xFFB5793C);
  const woodDark = Color(0xFF8C5A2B);
  const woodLight = Color(0xFFCE9554);
  const metal = Color(0xFF2E3238);
  final r = rect.deflate(1);
  if (r.width <= 2 || r.height <= 2) return;
  // Soft drop shadow.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      r.shift(const Offset(2, 4)),
      const Radius.circular(5),
    ),
    Paint()..color = const Color(0x33000000),
  );
  final legW = (r.width * 0.05).clamp(4.0, 10.0);
  // Cast-iron end frames.
  final frame = Paint()..color = metal;
  for (final x in [r.left + legW * 0.55, r.right - legW * 1.55]) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, r.top + 2, legW, r.height - 4),
        const Radius.circular(2),
      ),
      frame,
    );
  }
  // Backrest along the top edge.
  final backH = r.height * 0.28;
  final woodRect = Rect.fromLTWH(
    r.left + legW * 1.25,
    r.top + backH * 0.12,
    r.width - legW * 2.5,
    backH,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(woodRect, const Radius.circular(3)),
    Paint()..color = woodDark,
  );
  final backSlat = Paint()
    ..color = woodLight.withValues(alpha: 0.55)
    ..strokeWidth = 1.4;
  canvas.drawLine(
    Offset(woodRect.left + 4, woodRect.center.dy),
    Offset(woodRect.right - 4, woodRect.center.dy),
    backSlat,
  );
  // Seat slats.
  final seatRect = Rect.fromLTWH(
    r.left + legW * 1.0,
    r.top + r.height * 0.38,
    r.width - legW * 2.0,
    r.height * 0.48,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(seatRect, const Radius.circular(3)),
    Paint()..color = wood,
  );
  final groove = Paint()
    ..color = woodDark.withValues(alpha: 0.7)
    ..strokeWidth = 1.4;
  for (final f in const [0.34, 0.66]) {
    final y = seatRect.top + seatRect.height * f;
    canvas.drawLine(
      Offset(seatRect.left + 4, y),
      Offset(seatRect.right - 4, y),
      groove,
    );
  }
  canvas.drawLine(
    Offset(seatRect.left + 4, seatRect.top + 2),
    Offset(seatRect.right - 4, seatRect.top + 2),
    Paint()
      ..color = const Color(0x52FFFFFF)
      ..strokeWidth = 1.4,
  );
  // Armrests on both ends.
  final arm = Paint()..color = metal;
  for (final x in [r.left + legW * 0.35, r.right - legW * 1.75]) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, r.top + r.height * 0.34, legW * 1.4, r.height * 0.14),
        const Radius.circular(2),
      ),
      arm,
    );
  }
}

/// Top-down home sofa: frame, backrest, arms, three seat cushions and two
/// throw pillows. Drawn level with the screen instead of turning the
/// perspective sofa photo, which reads as furniture tipped on its side.
///
/// The sofa is drawn portrait (long side vertical) with the backrest on the
/// right, so the seat faces left toward a TV on the left wall.
void drawTopViewSofa(Canvas canvas, Rect rect) {
  final r = rect.deflate(2);
  if (r.width <= 8 || r.height <= 8) return;
  const seam = Color(0xFF223D70);
  const piping = Color(0xFF8AA9DE);

  // Soft drop shadow.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      r.shift(const Offset(3, 5)),
      const Radius.circular(14),
    ),
    Paint()..color = const Color(0x2E000000),
  );

  // Wooden feet peeking out under the corners.
  final footPaint = Paint()..color = const Color(0xFF5A3A20);
  for (final foot in [
    Rect.fromLTWH(r.left + r.width * 0.14, r.top - 1, r.width * 0.16, 6),
    Rect.fromLTWH(r.right - r.width * 0.30, r.top - 1, r.width * 0.16, 6),
    Rect.fromLTWH(r.left + r.width * 0.14, r.bottom - 5, r.width * 0.16, 6),
    Rect.fromLTWH(r.right - r.width * 0.30, r.bottom - 5, r.width * 0.16, 6),
  ]) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(foot, const Radius.circular(2)),
      footPaint,
    );
  }

  // Frame base.
  final base = RRect.fromRectAndRadius(r, const Radius.circular(14));
  canvas.drawRRect(base, Paint()..color = const Color(0xFF27457C));

  final armH = (r.height * 0.115).clamp(18.0, 30.0);
  final backW = (r.width * 0.25).clamp(20.0, 34.0);
  final backLeft = r.right - backW;

  // Backrest along the right side (the seat faces left).
  final backRect = Rect.fromLTRB(
    backLeft,
    r.top + 5,
    r.right - 3,
    r.bottom - 5,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(backRect, const Radius.circular(10)),
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [Color(0xFF4B74BF), Color(0xFF2C4E90)],
      ).createShader(backRect),
  );
  // Piping along the backrest edge.
  canvas.drawLine(
    Offset(backLeft + 3, backRect.top + 8),
    Offset(backLeft + 3, backRect.bottom - 8),
    Paint()
      ..color = piping.withValues(alpha: 0.55)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round,
  );

  // Seat cushions filling the space in front of the backrest.
  final seatTop = r.top + armH - 2;
  final seatBottom = r.bottom - armH + 2;
  final seatLeft = r.left + 4;
  final seatRight = backLeft + 2;
  const gap = 4.0;
  const cushions = 3;
  final ch = (seatBottom - seatTop - gap * (cushions - 1)) / cushions;
  for (var i = 0; i < cushions; i++) {
    final y0 = seatTop + i * (ch + gap);
    final c = Rect.fromLTRB(seatLeft, y0, seatRight, y0 + ch);
    final rr = RRect.fromRectAndRadius(c, const Radius.circular(9));
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF5F8AD5), Color(0xFF3C63AB)],
        ).createShader(c),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = seam.withValues(alpha: 0.8),
    );
    // Soft top highlight on each cushion.
    canvas.drawLine(
      Offset(c.left + 8, c.top + 4),
      Offset(c.right - 8, c.top + 4),
      Paint()
        ..color = const Color(0x30FFFFFF)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
  }

  // Armrests across both ends.
  for (final arm in [
    Rect.fromLTRB(r.left + 2, r.top + 2, r.right - 2, r.top + armH),
    Rect.fromLTRB(r.left + 2, r.bottom - armH, r.right - 2, r.bottom - 2),
  ]) {
    final rr = RRect.fromRectAndRadius(arm, const Radius.circular(11));
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF547EC8), Color(0xFF2E5092)],
        ).createShader(arm),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = seam.withValues(alpha: 0.85),
    );
    canvas.drawLine(
      Offset(arm.left + 10, arm.center.dy),
      Offset(arm.right - 10, arm.center.dy),
      Paint()
        ..color = const Color(0x26FFFFFF)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
  }

  // Two cream throw pillows leaning on the backrest.
  final pillowW = (seatRight - seatLeft) * 0.46;
  final pillowH = (pillowW * 0.92).clamp(22.0, 44.0);
  void pillow(Offset center, double angle, {required Color tone}) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final box = Rect.fromCenter(
      center: Offset.zero,
      width: pillowW,
      height: pillowH,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        box.shift(const Offset(1.5, 2.2)),
        const Radius.circular(7),
      ),
      Paint()..color = const Color(0x33000000),
    );
    final rr = RRect.fromRectAndRadius(box, const Radius.circular(7));
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tone, Color.lerp(tone, const Color(0xFFBCA98A), 0.35)!],
        ).createShader(box),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFFC7B698),
    );
    // Stitched inner seam.
    canvas.drawRRect(
      RRect.fromRectAndRadius(box.deflate(4), const Radius.circular(4)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x66C7B698),
    );
    canvas.restore();
  }

  pillow(
    Offset(seatRight - pillowW * 0.42, seatTop + ch * 0.55),
    -0.24,
    tone: const Color(0xFFF5EDDF),
  );
  pillow(
    Offset(seatRight - pillowW * 0.46, seatTop + ch * 2.52),
    0.30,
    tone: const Color(0xFFF2E7D2),
  );
}

/// Top-down home TV on its media console: a wooden sideboard along the wall
/// with cabinet bays, a dark flat screen facing right and a soundbar.
/// Drawn portrait, so the wall is on the left and the room on the right.
void drawTopViewTv(Canvas canvas, Rect rect) {
  final r = rect.deflate(2);
  if (r.width <= 8 || r.height <= 8) return;
  const woodDark = Color(0xFF6F4B26);
  const woodMid = Color(0xFFA4703F);
  const woodLight = Color(0xFFC8935C);

  // Soft drop shadow.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      r.shift(const Offset(3, 5)),
      const Radius.circular(10),
    ),
    Paint()..color = const Color(0x2E000000),
  );

  // Wooden media console top.
  final console = RRect.fromRectAndRadius(r, const Radius.circular(9));
  canvas.drawRRect(
    console,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [woodLight, woodMid],
      ).createShader(r),
  );
  canvas.drawRRect(
    console,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = woodDark,
  );
  // Top inlay highlight.
  canvas.drawRRect(
    RRect.fromRectAndRadius(r.deflate(5), const Radius.circular(6)),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0x66F4D5AF),
  );

  // Cabinet bays and handles.
  final bays = r.height > 150 ? 3 : 2;
  final seam = Paint()
    ..color = woodDark.withValues(alpha: 0.65)
    ..strokeWidth = 1.4;
  for (var i = 1; i < bays; i++) {
    final y = r.top + r.height * i / bays;
    canvas.drawLine(Offset(r.left + 6, y), Offset(r.right - 6, y), seam);
  }
  final handle = Paint()..color = const Color(0xFF4C331C);
  for (var i = 0; i < bays; i++) {
    final cy = r.top + r.height * (i + 0.5) / bays;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(r.right - 7, cy),
          width: 3.2,
          height: (r.height / bays * 0.24).clamp(9.0, 24.0),
        ),
        const Radius.circular(1.6),
      ),
      handle,
    );
  }

  // Soundbar resting near the wall side of the console.
  final barY0 = r.top + r.height * 0.26;
  final barY1 = r.top + r.height * 0.74;
  final bar = RRect.fromRectAndRadius(
    Rect.fromLTRB(r.left + 7, barY0, r.left + 14, barY1),
    const Radius.circular(3),
  );
  canvas.drawRRect(bar, Paint()..color = const Color(0xFF2C323D));
  canvas.drawLine(
    Offset(r.left + 10.5, barY0 + 5),
    Offset(r.left + 10.5, barY1 - 5),
    Paint()
      ..color = const Color(0x88798CA6)
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round,
  );

  // Flat-screen TV standing on the console, glass facing right into the room.
  final tv = Rect.fromLTRB(
    r.left + r.width * 0.26,
    r.top + r.height * 0.12,
    r.right - r.width * 0.24,
    r.bottom - r.height * 0.12,
  );
  // Shadow cast on the console under the set.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      tv.shift(const Offset(-3, 4)),
      const Radius.circular(7),
    ),
    Paint()..color = const Color(0x40000000),
  );
  final tvRR = RRect.fromRectAndRadius(tv, const Radius.circular(7));
  canvas.drawRRect(
    tvRR,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [Color(0xFF0B1018), Color(0xFF283447), Color(0xFF121A26)],
      ).createShader(tv),
  );
  canvas.drawRRect(
    tvRR,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xFF06090F),
  );
  // Glossy glass panel on the room-facing side of the set.
  final glass = Rect.fromLTRB(
    tv.left + tv.width * 0.30,
    tv.top + 10,
    tv.right - 4,
    tv.bottom - 10,
  );
  final glassRR = RRect.fromRectAndRadius(glass, const Radius.circular(3.5));
  canvas.drawRRect(
    glassRR,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF9BC7F3),
          Color(0xFF4D7BB8),
          Color(0xFF2B4E80),
          Color(0xFF4D7BB8),
          Color(0xFF9BC7F3),
        ],
        stops: [0.0, 0.22, 0.5, 0.78, 1.0],
      ).createShader(glass),
  );
  // Soft diagonal glint on the glass.
  canvas.save();
  canvas.clipRRect(glassRR);
  canvas.drawLine(
    Offset(glass.left + 4, glass.top + 18),
    Offset(glass.left + 4, glass.top + 58),
    Paint()
      ..color = const Color(0x40FFFFFF)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round,
  );
  canvas.restore();
  // Tiny power LED on the bezel below the glass.
  canvas.drawCircle(
    Offset(tv.right - 8, tv.bottom - 6),
    1.7,
    Paint()..color = const Color(0xFF7AFFB0),
  );
}

/// Top-down town sofa used inside the other buildings (school, church,
/// workplace, bank, supermarket, restaurant, laundry, police, computer,
/// hotel): the same level top-down shape as the home sofa, recoloured to
/// match the light-blue town sofa art with its yellow pillows.
void drawTopViewTownSofa(Canvas canvas, Rect rect) {
  final r = rect.deflate(2);
  if (r.width <= 8 || r.height <= 8) return;
  const seam = Color(0xFF3E5E9A);
  const piping = Color(0xFFC3D6F4);

  // Soft drop shadow.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      r.shift(const Offset(3, 5)),
      const Radius.circular(12),
    ),
    Paint()..color = const Color(0x2E000000),
  );

  // Wooden feet under the corners.
  final footPaint = Paint()..color = const Color(0xFF5A3A20);
  final footW = (r.width * 0.07).clamp(8.0, 14.0);
  for (final foot in [
    Rect.fromLTWH(r.left + r.width * 0.10, r.top - 1, footW, 6),
    Rect.fromLTWH(r.right - r.width * 0.10 - footW, r.top - 1, footW, 6),
    Rect.fromLTWH(r.left + r.width * 0.10, r.bottom - 5, footW, 6),
    Rect.fromLTWH(r.right - r.width * 0.10 - footW, r.bottom - 5, footW, 6),
  ]) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(foot, const Radius.circular(2)),
      footPaint,
    );
  }

  // Frame base.
  canvas.drawRRect(
    RRect.fromRectAndRadius(r, const Radius.circular(12)),
    Paint()..color = const Color(0xFF567CBE),
  );

  final armW = (r.width * 0.10).clamp(14.0, 22.0);
  final backH = (r.height * 0.27).clamp(20.0, 32.0);
  final seatLeft = r.left + armW - 2;
  final seatRight = r.right - armW + 2;
  final seatTop = r.top + backH - 2;
  final seatBottom = r.bottom - 4;

  // Backrest along the top edge.
  final backRect = Rect.fromLTRB(
    seatLeft,
    r.top + 3,
    seatRight,
    r.top + backH + 3,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(backRect, const Radius.circular(10)),
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF9CBFEC), Color(0xFF7098D6)],
      ).createShader(backRect),
  );
  canvas.drawLine(
    Offset(backRect.left + 8, backRect.bottom - 4),
    Offset(backRect.right - 8, backRect.bottom - 4),
    Paint()
      ..color = piping.withValues(alpha: 0.55)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round,
  );

  // Three seat cushions.
  const gap = 4.0;
  const cushions = 3;
  final cw = (seatRight - seatLeft - gap * (cushions - 1)) / cushions;
  for (var i = 0; i < cushions; i++) {
    final x0 = seatLeft + i * (cw + gap);
    final c = Rect.fromLTRB(x0, seatTop, x0 + cw, seatBottom);
    final rr = RRect.fromRectAndRadius(c, const Radius.circular(9));
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFA9C9F2), Color(0xFF7DA3DA)],
        ).createShader(c),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = seam.withValues(alpha: 0.8),
    );
    canvas.drawLine(
      Offset(c.left + 6, c.top + 5),
      Offset(c.right - 6, c.top + 5),
      Paint()
        ..color = const Color(0x38FFFFFF)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
  }

  // Armrests across both ends.
  for (final arm in [
    Rect.fromLTRB(r.left + 2, r.top + 2, r.left + armW, r.bottom - 2),
    Rect.fromLTRB(r.right - armW, r.top + 2, r.right - 2, r.bottom - 2),
  ]) {
    final rr = RRect.fromRectAndRadius(arm, const Radius.circular(10));
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF88AFE6), Color(0xFF5B83C8)],
        ).createShader(arm),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = seam.withValues(alpha: 0.85),
    );
    canvas.drawLine(
      Offset(arm.center.dx, arm.top + 8),
      Offset(arm.center.dx, arm.bottom - 8),
      Paint()
        ..color = const Color(0x30FFFFFF)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
  }

  // Two yellow throw pillows leaning on the backrest.
  final pillowW = cw * 0.66;
  final pillowH = (pillowW * 0.76).clamp(18.0, 40.0);
  void pillow(Offset center, double angle, {required Color tone}) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final box = Rect.fromCenter(
      center: Offset.zero,
      width: pillowW,
      height: pillowH,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        box.shift(const Offset(1.5, 2.2)),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0x33000000),
    );
    final rr = RRect.fromRectAndRadius(box, const Radius.circular(6));
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tone, Color.lerp(tone, const Color(0xFFB07A18), 0.35)!],
        ).createShader(box),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFFC28F22),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(box.deflate(3.5), const Radius.circular(3.5)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x66C28F22),
    );
    canvas.restore();
  }

  pillow(
    Offset(seatLeft + cw * 0.52, seatTop + pillowH * 0.55),
    -0.18,
    tone: const Color(0xFFF5CE4E),
  );
  pillow(
    Offset(seatRight - cw * 0.52, seatTop + pillowH * 0.55),
    0.18,
    tone: const Color(0xFFF2C63A),
  );
}

/// Top-down church pew: carved wooden end panels and frame, a backrest along
/// the top edge and two red seat pads.
void drawTopViewPew(Canvas canvas, Rect rect) {
  final r = rect.deflate(1.5);
  if (r.width <= 8 || r.height <= 8) return;
  const woodMid = Color(0xFF9A5A30);
  const woodDark = Color(0xFF6A3A1C);
  const woodLight = Color(0xFFBF7A45);
  const seam = Color(0xFF7C1F1B);

  canvas.drawRRect(
    RRect.fromRectAndRadius(
      r.shift(const Offset(2, 4)),
      const Radius.circular(5),
    ),
    Paint()..color = const Color(0x33000000),
  );
  // Wooden frame.
  canvas.drawRRect(
    RRect.fromRectAndRadius(r, const Radius.circular(5)),
    Paint()..color = woodMid,
  );

  final endW = (r.width * 0.07).clamp(7.0, 12.0);
  final backH = (r.height * 0.25).clamp(12.0, 21.0);

  // Backrest along the top edge.
  final back = Rect.fromLTRB(
    r.left + endW - 1,
    r.top + 2,
    r.right - endW + 1,
    r.top + backH,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(back, const Radius.circular(4)),
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [woodLight, woodMid],
      ).createShader(back),
  );
  canvas.drawLine(
    Offset(back.left + 5, back.top + back.height * 0.45),
    Offset(back.right - 5, back.top + back.height * 0.45),
    Paint()
      ..color = const Color(0x40FFF2DC)
      ..strokeWidth = 1.3,
  );

  // Two red seat pads.
  final padTop = r.top + backH + 1;
  final padBottom = r.bottom - 5;
  final padLeft = r.left + endW;
  final padRight = r.right - endW;
  const gap = 3.0;
  final pw = (padRight - padLeft - gap) / 2;
  for (var i = 0; i < 2; i++) {
    final x0 = padLeft + i * (pw + gap);
    final p = Rect.fromLTRB(x0, padTop, x0 + pw, padBottom);
    final rr = RRect.fromRectAndRadius(p, const Radius.circular(5));
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE3564B), Color(0xFFB8302A)],
        ).createShader(p),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = seam.withValues(alpha: 0.85),
    );
    canvas.drawLine(
      Offset(p.left + 5, p.top + 4),
      Offset(p.right - 5, p.top + 4),
      Paint()
        ..color = const Color(0x40FFFFFF)
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );
  }

  // Front rail along the bottom.
  final rail = Rect.fromLTRB(padLeft, r.bottom - 6, padRight, r.bottom - 1);
  canvas.drawRRect(
    RRect.fromRectAndRadius(rail, const Radius.circular(2)),
    Paint()..color = woodDark.withValues(alpha: 0.75),
  );

  // Carved wooden end panels.
  for (final x in [r.left + 1, r.right - endW - 1]) {
    final end = Rect.fromLTRB(x, r.top + 1, x + endW, r.bottom - 1);
    final rr = RRect.fromRectAndRadius(end, const Radius.circular(4));
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [woodDark, woodMid],
        ).createShader(end),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFF4E2A12),
    );
  }
}

/// Top-down café pedestal table: round wooden top, a coffee cup on a saucer
/// and a small flower vase.
void drawTopViewCafeTable(Canvas canvas, Rect rect) {
  final r = rect.deflate(2);
  if (r.width <= 8 || r.height <= 8) return;
  final radius = math.min(r.width, r.height) * 0.46;
  final c = r.center;

  // Drop shadow.
  canvas.drawOval(
    Rect.fromCircle(center: c + const Offset(2.5, 4.5), radius: radius + 1.5),
    Paint()..color = const Color(0x33000000),
  );
  // Round wooden top.
  final top = Rect.fromCircle(center: c, radius: radius);
  canvas.drawOval(
    top,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.35, -0.4),
        radius: 1.05,
        colors: [Color(0xFFD08A52), Color(0xFFAE6A32), Color(0xFF8A4D22)],
        stops: [0.0, 0.58, 1.0],
      ).createShader(top),
  );
  canvas.drawOval(
    top,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFF6E3B18),
  );
  canvas.drawOval(
    Rect.fromCircle(center: c, radius: radius * 0.74),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0x33FFFFFF),
  );

  // Coffee cup on a saucer (front-left of the top).
  final cupC = c + Offset(-radius * 0.30, radius * 0.20);
  canvas.drawCircle(
    cupC + const Offset(1.2, 2.2),
    radius * 0.32,
    Paint()..color = const Color(0x2A000000),
  );
  canvas.drawCircle(
    cupC,
    radius * 0.32,
    Paint()..color = const Color(0xFFF2EEE4),
  );
  canvas.drawCircle(
    cupC,
    radius * 0.32,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFFC9C0AE),
  );
  canvas.drawCircle(
    cupC,
    radius * 0.20,
    Paint()..color = const Color(0xFFFFFFFF),
  );
  canvas.drawCircle(
    cupC,
    radius * 0.20,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = const Color(0xFFB9AEA0),
  );
  canvas.drawCircle(
    cupC,
    radius * 0.135,
    Paint()..color = const Color(0xFF7A4A2A),
  );
  // Cup handle.
  canvas.drawCircle(
    cupC + Offset(radius * 0.24, 0),
    radius * 0.075,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xFFFFFFFF),
  );

  // Glass vase with pink blossoms (back-right of the top).
  final vaseC = c + Offset(radius * 0.34, -radius * 0.30);
  canvas.drawCircle(
    vaseC + const Offset(1, 1.6),
    radius * 0.14,
    Paint()..color = const Color(0x26000000),
  );
  canvas.drawOval(
    Rect.fromCenter(
      center: vaseC + Offset(radius * 0.10, radius * 0.12),
      width: radius * 0.30,
      height: radius * 0.16,
    ),
    Paint()..color = const Color(0xFF5E9E4E),
  );
  canvas.drawCircle(
    vaseC,
    radius * 0.14,
    Paint()..color = const Color(0xFFCDE8EC),
  );
  canvas.drawCircle(
    vaseC,
    radius * 0.14,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = const Color(0xFF8DB9C2),
  );
  void blossom(Offset o, double rr, Color color) {
    canvas.drawCircle(o, rr, Paint()..color = color);
    canvas.drawCircle(o, rr * 0.42, Paint()..color = const Color(0xFFFFE07A));
  }

  blossom(
    vaseC + Offset(0, -radius * 0.12),
    radius * 0.10,
    const Color(0xFFF29BB4),
  );
  blossom(
    vaseC + Offset(-radius * 0.11, radius * 0.02),
    radius * 0.085,
    const Color(0xFFE86A8A),
  );
  blossom(
    vaseC + Offset(radius * 0.11, -radius * 0.04),
    radius * 0.085,
    const Color(0xFFF4B2C6),
  );
}

/// Top-down restaurant table: white tablecloth, four plates, a candle in the
/// middle and four wooden chairs pulled up around it.
void drawTopViewRestaurantTable(Canvas canvas, Rect rect) {
  final r = rect.deflate(2);
  if (r.width <= 8 || r.height <= 8) return;
  final c = r.center;
  final radius = math.min(r.width, r.height) * 0.30;

  // Four chairs at the diagonals, each facing the table.
  for (final corner in const [
    (-1.0, -1.0),
    (1.0, -1.0),
    (-1.0, 1.0),
    (1.0, 1.0),
  ]) {
    final angle = math.atan2(corner.$2, corner.$1);
    final pos = c + Offset(corner.$1, corner.$2) * (radius + 11.5);
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(angle);
    // Seat pad.
    final seat = Rect.fromLTWH(-8.5, -7.5, 13.5, 15);
    final seatRR = RRect.fromRectAndRadius(seat, const Radius.circular(3.5));
    canvas.drawRRect(
      seatRR,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFC2654A), Color(0xFF9A4330)],
        ).createShader(seat),
    );
    canvas.drawRRect(
      seatRR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFF6E2C1E),
    );
    // Backrest bar on the outer side.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(5.5, -8.5, 4.2, 17),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF6E3420),
    );
    canvas.restore();
  }

  // Drop shadow under the table.
  canvas.drawOval(
    Rect.fromCircle(center: c + const Offset(2.5, 4), radius: radius + 1.5),
    Paint()..color = const Color(0x30000000),
  );
  // White tablecloth.
  final cloth = Rect.fromCircle(center: c, radius: radius);
  canvas.drawOval(
    cloth,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.35),
        radius: 1.05,
        colors: [Color(0xFFFFFDF8), Color(0xFFEFE9DC), Color(0xFFD9D0BE)],
        stops: [0.0, 0.68, 1.0],
      ).createShader(cloth),
  );
  canvas.drawOval(
    cloth,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFFBDB29C),
  );
  canvas.drawOval(
    Rect.fromCircle(center: c, radius: radius * 0.80),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x1F8A7A5E),
  );

  // Four plates around the cloth.
  const food = [
    Color(0xFFE0A040),
    Color(0xFF7BAA4A),
    Color(0xFFD0603C),
    Color(0xFFE8C36A),
  ];
  for (var i = 0; i < 4; i++) {
    final a = math.pi / 2 * i;
    final p = c + Offset(math.cos(a), math.sin(a)) * (radius * 0.56);
    canvas.drawCircle(
      p,
      radius * 0.16,
      Paint()..color = const Color(0x24000000),
    );
    canvas.drawCircle(
      p,
      radius * 0.19,
      Paint()..color = const Color(0xFFFBF8F0),
    );
    canvas.drawCircle(
      p,
      radius * 0.19,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFFC4BBA8),
    );
    canvas.drawCircle(p, radius * 0.105, Paint()..color = food[i]);
  }

  // Small candle in the middle with a warm halo.
  final glow = Rect.fromCircle(center: c, radius: radius * 0.52);
  canvas.drawOval(
    glow,
    Paint()
      ..shader = const RadialGradient(
        colors: [Color(0x66FFD98A), Color(0x00FFD98A)],
      ).createShader(glow),
  );
  canvas.drawCircle(
    c,
    radius * 0.10,
    Paint()..color = const Color(0xFFF3E3B8),
  );
  canvas.drawCircle(c, radius * 0.045, Paint()..color = const Color(0xFFFFB347));
}

/// Top-down classroom desk: wooden lid with an open book and a pencil, and
/// the chair tucked in at the side.
void drawTopViewSchoolDesk(Canvas canvas, Rect rect) {
  final r = rect.deflate(1.5);
  if (r.width <= 8 || r.height <= 8) return;
  // Soft shadow.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      r.shift(const Offset(2, 3)),
      const Radius.circular(5),
    ),
    Paint()..color = const Color(0x2E000000),
  );

  // Chair seat tucked beside the desk.
  final chairW = r.width * 0.22;
  final chair = Rect.fromLTWH(
    r.right - chairW - 1,
    r.top + r.height * 0.20,
    chairW,
    r.height * 0.60,
  );
  final chairRR = RRect.fromRectAndRadius(chair, const Radius.circular(4));
  canvas.drawRRect(
    chairRR,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFCF9553), Color(0xFFAA6C34)],
      ).createShader(chair),
  );
  canvas.drawRRect(
    chairRR,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFF7A4A20),
  );
  // Chair backrest bar on the outer edge.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(r.right - 5, chair.top - 2, 4, chair.height + 4),
      const Radius.circular(2),
    ),
    Paint()..color = const Color(0xFF4A4F57),
  );

  // Wooden desk lid.
  final desk = Rect.fromLTRB(
    r.left + 1,
    r.top + 1,
    r.right - chairW - 2,
    r.bottom - 1,
  );
  final rr = RRect.fromRectAndRadius(desk, const Radius.circular(4));
  canvas.drawRRect(
    rr,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFD9A163), Color(0xFFBA7C40)],
      ).createShader(desk),
  );
  canvas.drawRRect(
    rr,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xFF7E4E22),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(desk.deflate(3.5), const Radius.circular(2)),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x40FFF2DC),
  );

  // Open book in the middle of the lid.
  final bookW = desk.width * 0.62;
  final bookH = desk.height * 0.52;
  final bookC = desk.center + const Offset(0, 1);
  final book = Rect.fromCenter(center: bookC, width: bookW, height: bookH);
  final pageL = Rect.fromLTRB(
    book.left,
    book.top,
    book.center.dx - 0.8,
    book.bottom,
  );
  final pageR = Rect.fromLTRB(
    book.center.dx + 0.8,
    book.top,
    book.right,
    book.bottom,
  );
  for (final page in [pageL, pageR]) {
    final prr = RRect.fromRectAndRadius(page, const Radius.circular(2));
    canvas.drawRRect(prr, Paint()..color = const Color(0xFFF8F4E8));
    canvas.drawRRect(
      prr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFFB8AC92),
    );
    for (var i = 0; i < 2; i++) {
      final y = page.top + page.height * (0.34 + i * 0.28);
      canvas.drawLine(
        Offset(page.left + 3, y),
        Offset(page.right - 3, y),
        Paint()
          ..color = const Color(0x668A7E66)
          ..strokeWidth = 1,
      );
    }
  }
  canvas.drawLine(
    Offset(book.center.dx, book.top),
    Offset(book.center.dx, book.bottom),
    Paint()
      ..color = const Color(0xFF8A7C62)
      ..strokeWidth = 1.2,
  );

  // Pencil resting near the bottom edge of the lid.
  canvas.drawLine(
    Offset(desk.left + desk.width * 0.20, desk.bottom - 4),
    Offset(desk.left + desk.width * 0.52, desk.bottom - 6),
    Paint()
      ..color = const Color(0xFFE8B93A)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round,
  );
}

/// Top-down pizza booth: red vinyl back and arms, a seat pad, and a wooden
/// table with a whole pizza and a drink cup.
void drawTopViewBooth(Canvas canvas, Rect rect) {
  final r = rect.deflate(2);
  if (r.width <= 8 || r.height <= 8) return;
  const seam = Color(0xFF5E1A14);

  canvas.drawRRect(
    RRect.fromRectAndRadius(
      r.shift(const Offset(3, 5)),
      const Radius.circular(10),
    ),
    Paint()..color = const Color(0x2E000000),
  );
  // Wooden base.
  canvas.drawRRect(
    RRect.fromRectAndRadius(r, const Radius.circular(9)),
    Paint()..color = const Color(0xFF7A4526),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(r.deflate(2.5), const Radius.circular(7)),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0x66D9A471),
  );

  final armW = (r.width * 0.085).clamp(9.0, 15.0);
  final backH = (r.height * 0.17).clamp(10.0, 17.0);

  // Backrest along the top edge.
  final back = Rect.fromLTRB(
    r.left + 4,
    r.top + 4,
    r.right - 4,
    r.top + 4 + backH,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(back, const Radius.circular(6)),
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFD24A36), Color(0xFFA22E22)],
      ).createShader(back),
  );
  // Seat pad in front of the backrest.
  final seat = Rect.fromLTRB(
    r.left + armW - 1,
    r.top + 4 + backH - 2,
    r.right - armW + 1,
    r.top + 4 + backH + r.height * 0.22,
  );
  final seatRR = RRect.fromRectAndRadius(seat, const Radius.circular(7));
  canvas.drawRRect(
    seatRR,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFE25A44), Color(0xFFB93A2B)],
      ).createShader(seat),
  );
  canvas.drawRRect(
    seatRR,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = seam.withValues(alpha: 0.8),
  );
  // Cushion seams.
  for (final f in const [0.33, 0.66]) {
    final x = seat.left + seat.width * f;
    canvas.drawLine(
      Offset(x, seat.top + 3),
      Offset(x, seat.bottom - 3),
      Paint()
        ..color = seam.withValues(alpha: 0.5)
        ..strokeWidth = 1.2,
    );
  }
  canvas.drawLine(
    Offset(seat.left + 6, seat.top + 4),
    Offset(seat.right - 6, seat.top + 4),
    Paint()
      ..color = const Color(0x38FFFFFF)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round,
  );

  // Padded arms down both sides.
  for (final arm in [
    Rect.fromLTRB(
      r.left + 4,
      r.top + 4 + backH - 4,
      r.left + 4 + armW,
      r.bottom - 4,
    ),
    Rect.fromLTRB(
      r.right - 4 - armW,
      r.top + 4 + backH - 4,
      r.right - 4,
      r.bottom - 4,
    ),
  ]) {
    final rr = RRect.fromRectAndRadius(arm, const Radius.circular(6));
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFC74432), Color(0xFF982A1F)],
        ).createShader(arm),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = seam.withValues(alpha: 0.85),
    );
  }

  // Table in the open end of the booth.
  final table = Rect.fromLTRB(
    r.left + armW + 6,
    seat.bottom + 2,
    r.right - armW - 6,
    r.bottom - 5,
  );
  final trr = RRect.fromRectAndRadius(table, const Radius.circular(5));
  canvas.drawRRect(
    trr,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFD69A5C), Color(0xFFB2733B)],
      ).createShader(table),
  );
  canvas.drawRRect(
    trr,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xFF6E4420),
  );
  // Whole pizza on the table.
  final pizzaC = Offset(
    table.center.dx - table.width * 0.10,
    table.center.dy,
  );
  final pizzaR = table.height * 0.38;
  canvas.drawCircle(
    pizzaC + const Offset(1, 1.6),
    pizzaR + 1.5,
    Paint()..color = const Color(0x2E000000),
  );
  canvas.drawCircle(
    pizzaC,
    pizzaR + 1.8,
    Paint()..color = const Color(0xFFD99A45),
  );
  canvas.drawCircle(pizzaC, pizzaR, Paint()..color = const Color(0xFFF2C258));
  canvas.drawCircle(
    pizzaC,
    pizzaR,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFFB5732A),
  );
  final pep = Paint()..color = const Color(0xFFC8402E);
  for (final d in const [
    Offset(-0.35, -0.30),
    Offset(0.30, -0.35),
    Offset(0.38, 0.28),
    Offset(-0.30, 0.32),
    Offset(0.00, 0.00),
  ]) {
    canvas.drawCircle(pizzaC + d * pizzaR, pizzaR * 0.20, pep);
  }
  // Drink cup.
  final cupC = Offset(table.right - table.width * 0.13, table.center.dy);
  final cupR = table.height * 0.17;
  canvas.drawCircle(cupC, cupR, Paint()..color = const Color(0xFFF5F1E8));
  canvas.drawCircle(
    cupC,
    cupR,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFFB9AEA0),
  );
  canvas.drawCircle(cupC, cupR * 0.42, Paint()..color = const Color(0xFFC8402E));
}

/// Top-down hotel lounge: two purple armchairs facing each other across a
/// small round side table with a coffee cup.
void drawTopViewLounge(Canvas canvas, Rect rect) {
  final r = rect.deflate(2);
  if (r.width <= 8 || r.height <= 8) return;
  final chairW = r.width * 0.34;
  final chairH = r.height * 0.72;
  final top = r.center.dy - chairH / 2;

  void armchair(double x, {required bool backOnLeft}) {
    final w = chairW;
    final h = chairH;
    canvas.save();
    if (backOnLeft) {
      canvas.translate(x, top);
    } else {
      canvas.translate(x + w, top);
      canvas.scale(-1, 1);
    }
    // Drop shadow.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(2, 3, w, h),
        const Radius.circular(11),
      ),
      Paint()..color = const Color(0x2E000000),
    );
    // Frame base.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, w, h),
        const Radius.circular(11),
      ),
      Paint()..color = const Color(0xFF6B4582),
    );
    // Backrest along the outer (left) side.
    final back = Rect.fromLTWH(3, 5, w * 0.26, h - 10);
    final backRR = RRect.fromRectAndRadius(back, const Radius.circular(8));
    canvas.drawRRect(
      backRR,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFFA273B8), Color(0xFF7C5194)],
        ).createShader(back),
    );
    canvas.drawRRect(
      backRR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = const Color(0xFF4F2F63),
    );
    // Seat cushion.
    final seat = Rect.fromLTWH(w * 0.28, h * 0.15, w * 0.66, h * 0.70);
    final seatRR = RRect.fromRectAndRadius(seat, const Radius.circular(8));
    canvas.drawRRect(
      seatRR,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFAD80C4), Color(0xFF8A5EA6)],
        ).createShader(seat),
    );
    canvas.drawRRect(
      seatRR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = const Color(0xFF4F2F63),
    );
    // Armrests across the top and bottom edges.
    for (final arm in [
      Rect.fromLTWH(w * 0.16, 1.5, w * 0.80, h * 0.18),
      Rect.fromLTWH(w * 0.16, h - 1.5 - h * 0.18, w * 0.80, h * 0.18),
    ]) {
      final armRR = RRect.fromRectAndRadius(arm, const Radius.circular(8));
      canvas.drawRRect(
        armRR,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF9A6BB1), Color(0xFF724A8A)],
          ).createShader(arm),
      );
      canvas.drawRRect(
        armRR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0xFF4F2F63),
      );
    }
    canvas.drawLine(
      Offset(seat.left + 7, seat.top + 6),
      Offset(seat.right - 7, seat.top + 6),
      Paint()
        ..color = const Color(0x30FFFFFF)
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  armchair(r.left + 2, backOnLeft: true);
  armchair(r.right - chairW - 2, backOnLeft: false);

  // Round side table between the chairs.
  final c = r.center;
  final tableR = math.min(
    r.height * 0.17,
    (r.width - chairW * 2 - 6) / 2,
  );
  if (tableR > 4) {
    canvas.drawCircle(
      c + const Offset(1.5, 2.5),
      tableR + 1,
      Paint()..color = const Color(0x30000000),
    );
    final tableTop = Rect.fromCircle(center: c, radius: tableR);
    canvas.drawOval(
      tableTop,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.35),
          colors: [Color(0xFFBE7C42), Color(0xFF8E5626)],
        ).createShader(tableTop),
    );
    canvas.drawOval(
      tableTop,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xFF5E3517),
    );
    // Saucer and coffee cup.
    canvas.drawCircle(
      c,
      tableR * 0.66,
      Paint()..color = const Color(0xFFF4F0E6),
    );
    canvas.drawCircle(
      c,
      tableR * 0.66,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFFC9C0AE),
    );
    canvas.drawCircle(
      c,
      tableR * 0.42,
      Paint()..color = const Color(0xFFFFFFFF),
    );
    canvas.drawCircle(
      c,
      tableR * 0.42,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFFB9AEA0),
    );
    canvas.drawCircle(
      c,
      tableR * 0.28,
      Paint()..color = const Color(0xFF7B4A2A),
    );
  }
}

/// Top-down row of three linked waiting-room chairs, tinted to match the
/// building (teal in the repair shop, mint in the hospital).
void drawTopViewWaitingChairs(
  Canvas canvas,
  Rect rect, {
  required Color seat,
  required Color seatLight,
  required Color seatDark,
}) {
  final r = rect.deflate(2);
  if (r.width <= 8 || r.height <= 8) return;
  const frame = Color(0xFF474D55);

  canvas.drawRRect(
    RRect.fromRectAndRadius(
      r.shift(const Offset(2, 4)),
      const Radius.circular(8),
    ),
    Paint()..color = const Color(0x2A000000),
  );
  const gap = 5.0;
  final cw = (r.width - gap * 2) / 3;
  final backTop = r.top + 2;
  final backBottom = r.top + r.height * 0.40;
  final seatTop = backBottom + 3;
  final seatBottom = r.bottom - 5;
  // Connector rail behind the seats.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTRB(r.left + 4, seatTop - 1, r.right - 4, seatTop + 3),
      const Radius.circular(2),
    ),
    Paint()..color = frame,
  );
  for (var i = 0; i < 3; i++) {
    final x0 = r.left + i * (cw + gap);
    // Backrest.
    final back = Rect.fromLTRB(x0, backTop, x0 + cw, backBottom);
    final backRR = RRect.fromRectAndRadius(back, const Radius.circular(7));
    canvas.drawRRect(
      backRR,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [seatLight, seat],
        ).createShader(back),
    );
    canvas.drawRRect(
      backRR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = seatDark,
    );
    // Seat pad.
    final s = Rect.fromLTRB(x0, seatTop, x0 + cw, seatBottom);
    final seatRR = RRect.fromRectAndRadius(s, const Radius.circular(7));
    canvas.drawRRect(
      seatRR,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [seat, seatDark],
        ).createShader(s),
    );
    canvas.drawRRect(
      seatRR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = seatDark,
    );
    canvas.drawLine(
      Offset(s.left + 6, s.top + 4),
      Offset(s.right - 6, s.top + 4),
      Paint()
        ..color = const Color(0x40FFFFFF)
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(back.left + 6, back.top + 4),
      Offset(back.right - 6, back.top + 4),
      Paint()
        ..color = const Color(0x40FFFFFF)
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );
  }
  // Metal armrests between the chairs.
  for (var i = 1; i < 3; i++) {
    final x = r.left + i * (cw + gap) - gap / 2 - 1.6;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(x, seatTop - 2, x + 3.2, seatBottom - 6),
        const Radius.circular(1.6),
      ),
      Paint()..color = frame,
    );
  }
}

/// Top-down book-store reading nook: deep red armchair with a wooden side
/// table holding a book and a reading lamp seen from above.
void drawTopViewReadingChair(Canvas canvas, Rect rect) {
  final r = rect.deflate(2);
  if (r.width <= 8 || r.height <= 8) return;
  const seam = Color(0xFF5E1A22);

  final box = Rect.fromLTRB(
    r.left + 2,
    r.top + 2,
    r.left + r.width * 0.62,
    r.bottom - 2,
  );
  // Armchair drop shadow.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      box.shift(const Offset(3, 5)),
      const Radius.circular(14),
    ),
    Paint()..color = const Color(0x30000000),
  );
  // Frame base.
  canvas.drawRRect(
    RRect.fromRectAndRadius(box, const Radius.circular(13)),
    Paint()..color = const Color(0xFF8A2A34),
  );
  // Backrest along the top edge.
  final backH = box.height * 0.26;
  final back = Rect.fromLTRB(
    box.left + 4,
    box.top + 4,
    box.right - 4,
    box.top + backH,
  );
  final backRR = RRect.fromRectAndRadius(back, const Radius.circular(9));
  canvas.drawRRect(
    backRR,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFCF5560), Color(0xFF9E303B)],
      ).createShader(back),
  );
  // Seat cushion.
  final seat = Rect.fromLTRB(
    box.left + box.width * 0.19,
    box.top + backH - 2,
    box.right - box.width * 0.19,
    box.bottom - 5,
  );
  final seatRR = RRect.fromRectAndRadius(seat, const Radius.circular(9));
  canvas.drawRRect(
    seatRR,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFD96974), Color(0xFFAC3A46)],
      ).createShader(seat),
  );
  canvas.drawRRect(
    seatRR,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = seam.withValues(alpha: 0.8),
  );
  canvas.drawLine(
    Offset(seat.left + 7, seat.top + 6),
    Offset(seat.right - 7, seat.top + 6),
    Paint()
      ..color = const Color(0x38FFFFFF)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round,
  );
  // Arms down both sides.
  for (final arm in [
    Rect.fromLTRB(
      box.left + 2,
      box.top + backH - 6,
      box.left + box.width * 0.20,
      box.bottom - 3,
    ),
    Rect.fromLTRB(
      box.right - box.width * 0.20,
      box.top + backH - 6,
      box.right - 2,
      box.bottom - 3,
    ),
  ]) {
    final armRR = RRect.fromRectAndRadius(arm, const Radius.circular(9));
    canvas.drawRRect(
      armRR,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFBE4550), Color(0xFF8A2A34)],
        ).createShader(arm),
    );
    canvas.drawRRect(
      armRR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = seam.withValues(alpha: 0.85),
    );
  }

  // Side table on the right.
  final table = Rect.fromLTRB(
    r.right - r.width * 0.36,
    r.top + r.height * 0.50,
    r.right - 2,
    r.bottom - 2,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      table.shift(const Offset(2, 3)),
      const Radius.circular(6),
    ),
    Paint()..color = const Color(0x2E000000),
  );
  final tableRR = RRect.fromRectAndRadius(table, const Radius.circular(6));
  canvas.drawRRect(
    tableRR,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFCC9257), Color(0xFFA06A34)],
      ).createShader(table),
  );
  canvas.drawRRect(
    tableRR,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xFF6E4420),
  );
  // Book lying on the table.
  final book = Rect.fromLTWH(
    table.left + table.width * 0.16,
    table.bottom - table.height * 0.30,
    table.width * 0.68,
    table.height * 0.20,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(book, const Radius.circular(2)),
    Paint()..color = const Color(0xFF5E8A55),
  );
  canvas.drawLine(
    Offset(book.left + 2, book.center.dy + 0.5),
    Offset(book.right - 2, book.center.dy + 0.5),
    Paint()
      ..color = const Color(0xFFF4EFE0)
      ..strokeWidth = 2.2,
  );
  // Reading lamp seen from above.
  final lampC = Offset(table.center.dx, table.top + table.height * 0.34);
  final lampR = math.min(table.width, table.height) * 0.21;
  final glow = Rect.fromCircle(center: lampC, radius: lampR * 2.2);
  canvas.drawOval(
    glow,
    Paint()
      ..shader = const RadialGradient(
        colors: [Color(0x66FFE08A), Color(0x00FFE08A)],
      ).createShader(glow),
  );
  canvas.drawCircle(
    lampC + const Offset(1, 1.5),
    lampR + 0.8,
    Paint()..color = const Color(0x2A000000),
  );
  final shade = Rect.fromCircle(center: lampC, radius: lampR);
  canvas.drawOval(
    shade,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.35),
        colors: [Color(0xFFF7D26A), Color(0xFFD89E30)],
      ).createShader(shade),
  );
  canvas.drawOval(
    shade,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = const Color(0xFF8A5E14),
  );
  canvas.drawCircle(
    lampC,
    lampR * 0.36,
    Paint()..color = const Color(0xFFFFF4C9),
  );
}

/// Top-down home telescope on its walnut tripod, standing under the centre
/// window. Drawn like the other top-down furniture: a soft floor shadow,
/// tapered wooden legs with brass ferrules, a dark steel mount with a
/// slow-motion knob, and a shaded brass tube with a dew shield, glass
/// objective, focuser, rubber eyecup and finder scope aimed at the window.
void drawTopViewTelescope(Canvas canvas, Rect rect) {
  final r = rect.deflate(2);
  if (r.width <= 8 || r.height <= 8) return;
  final w = r.width;
  final h = r.height;
  final cx = r.center.dx;

  const brassDark = Color(0xFF3E2B12);
  const brassShade = Color(0xFF7A5929);
  const brass = Color(0xFFB88A46);
  const brassLight = Color(0xFFE7C47E);
  const brassHi = Color(0xFFF8E7BC);
  const woodDark = Color(0xFF3A2613);
  const woodMid = Color(0xFF7C5530);
  const woodLight = Color(0xFFC1925A);
  const rubberDark = Color(0xFF0B0C0E);
  const steelDark = Color(0xFF15181C);
  const steelMid = Color(0xFF4A515B);
  const steelHi = Color(0xFFA5AFBC);

  // Soft blurred shadow cast by the whole stand on the floor.
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(cx + 1.4, r.top + h * 0.63),
      width: w * 0.92,
      height: h * 0.62,
    ),
    Paint()
      ..color = const Color(0x33000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
  );

  final hub = Offset(cx, r.top + h * 0.55);
  final legLen = math.min(h * 0.415, w * 0.52);

  // Three walnut legs spread at 120 degrees so none hides behind the tube.
  // They taper toward black rubber feet with brass ferrules.
  void drawLeg(double degrees) {
    final a = degrees * math.pi / 180;
    final u = Offset(math.cos(a), math.sin(a));
    final p = Offset(-u.dy, u.dx);
    final side = (p.dx + p.dy) > 0 ? p : -p;
    final foot = hub + u * legLen;
    final halfHub = w * 0.043;
    final halfFoot = w * 0.025;
    double halfAt(double t) => halfHub + (halfFoot - halfHub) * t;
    Offset q(double t, double f) =>
        hub + u * (legLen * t) + side * (halfAt(t) * f);

    // Shadow on the floor.
    canvas.drawLine(
      hub + u * (legLen * 0.08) + const Offset(1.7, 2.8),
      foot + const Offset(1.7, 2.8),
      Paint()
        ..color = const Color(0x2E000000)
        ..strokeWidth = halfHub + halfFoot + 1.4
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8),
    );

    final legBody = Path()
      ..moveTo(q(0.02, -1).dx, q(0.02, -1).dy)
      ..lineTo(q(0.02, 1).dx, q(0.02, 1).dy)
      ..lineTo(q(1, 1).dx, q(1, 1).dy)
      ..lineTo(q(1, -1).dx, q(1, -1).dy)
      ..close();
    canvas.drawPath(
      legBody,
      Paint()
        ..shader = ui.Gradient.linear(
          q(0.5, -1),
          q(0.5, 1),
          const [woodDark, woodMid, woodLight, woodMid, woodDark],
          const [0.0, 0.20, 0.40, 0.72, 1.0],
        ),
    );
    canvas.drawPath(
      legBody,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = const Color(0x4A1D1208),
    );
    // Faint wood grain along the spar.
    canvas.drawLine(
      q(0.18, -0.25),
      q(0.82, -0.34),
      Paint()
        ..color = const Color(0x3A2A1808)
        ..strokeWidth = 0.8
        ..strokeCap = StrokeCap.round,
    );

    // Brass ferrule near the foot.
    final ferrule = Path()
      ..moveTo(q(0.84, -1.08).dx, q(0.84, -1.08).dy)
      ..lineTo(q(0.84, 1.08).dx, q(0.84, 1.08).dy)
      ..lineTo(q(0.93, 1.08).dx, q(0.93, 1.08).dy)
      ..lineTo(q(0.93, -1.08).dx, q(0.93, -1.08).dy)
      ..close();
    canvas.drawPath(
      ferrule,
      Paint()
        ..shader = ui.Gradient.linear(
          q(0.88, -1.08),
          q(0.88, 1.08),
          const [
            brassDark,
            brassShade,
            brass,
            brassHi,
            brassShade,
            brassDark,
          ],
          const [0.0, 0.18, 0.34, 0.48, 0.72, 1.0],
        ),
    );

    // Black rubber foot with a thin brass collar.
    final footR = w * 0.036;
    canvas.drawCircle(foot, footR, Paint()..color = rubberDark);
    canvas.drawCircle(
      foot,
      footR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = const Color(0xFF7A5B2C),
    );
    canvas.drawCircle(
      foot + const Offset(-0.6, -0.7),
      footR * 0.34,
      Paint()..color = const Color(0x40FFFFFF),
    );
  }

  for (final angle in const [100.0, 220.0, 340.0]) {
    drawLeg(angle);
  }

  // Alt-azimuth mount head: dark steel yoke under the tube, brass altitude
  // knobs at both ends and a slow-motion control rod.
  final yokeRect = Rect.fromCenter(
    center: hub,
    width: w * 0.44,
    height: h * 0.095,
  );
  final yokeRR = RRect.fromRectAndRadius(
    yokeRect,
    Radius.circular(h * 0.040),
  );
  canvas.drawRRect(
    yokeRR,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF6E7783), steelMid, Color(0xFF1B1F24), steelDark],
        stops: [0.0, 0.28, 0.72, 1.0],
      ).createShader(yokeRect),
  );
  canvas.drawRRect(
    yokeRR,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = const Color(0x990A0C0F),
  );

  void brassKnob(Offset center, double radius) {
    final circle = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.4),
          radius: 1.1,
          colors: [brassHi, brass, brassShade, brassDark],
          stops: [0.0, 0.42, 0.78, 1.0],
        ).createShader(circle),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..color = const Color(0xB3291B08),
    );
    canvas.drawCircle(
      center,
      radius * 0.28,
      Paint()..color = const Color(0xFF2A1C0D),
    );
  }

  final leftKnob = hub + Offset(-w * 0.225, 0.4);
  final rightKnob = hub + Offset(w * 0.225, 0.4);
  brassKnob(leftKnob, w * 0.044);
  brassKnob(rightKnob, w * 0.044);

  // Slow-motion control rod hanging toward the room, with its own knob.
  final rodEnd = hub + Offset(w * 0.235, h * 0.17);
  canvas.drawLine(
    rightKnob,
    rodEnd,
    Paint()
      ..color = const Color(0xFF1B1F24)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawLine(
    rightKnob + const Offset(-0.3, -0.3),
    rodEnd + const Offset(-0.3, -0.3),
    Paint()
      ..color = steelHi.withValues(alpha: 0.55)
      ..strokeWidth = 0.7
      ..strokeCap = StrokeCap.round,
  );
  final rodKnob = Rect.fromCircle(center: rodEnd, radius: w * 0.042);
  canvas.drawCircle(
    rodEnd,
    w * 0.042,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.35, -0.4),
        radius: 1.1,
        colors: [steelHi, steelMid, Color(0xFF1B1F24), steelDark],
        stops: [0.0, 0.40, 0.78, 1.0],
      ).createShader(rodKnob),
  );
  canvas.drawCircle(
    rodEnd,
    w * 0.042,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = const Color(0xB3000000),
  );

  // Brass refractor tube, aimed at the window. Everything below is in tube
  // coordinates.
  canvas.save();
  canvas.translate(hub.dx, hub.dy);
  canvas.rotate(-0.05);

  final top = -h * 0.46;
  final barrelEnd = h * 0.17;
  final focusEnd = h * 0.25;
  final eyeEnd = h * 0.33;
  final halfTop = w * 0.150;
  final halfBottom = w * 0.112;
  double halfAt(double t) => halfTop + (halfBottom - halfTop) * t;

  // Main barrel with cylindrical brass shading.
  final body = Path()
    ..moveTo(-halfTop, top)
    ..lineTo(halfTop, top)
    ..lineTo(halfBottom, barrelEnd)
    ..lineTo(-halfBottom, barrelEnd)
    ..close();
  final barrelBounds = Rect.fromLTRB(-halfTop, top, halfTop, barrelEnd);
  canvas.drawPath(
    body,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Color(0xFF2E200D),
          Color(0xFF6E4D22),
          Color(0xFFA87C3B),
          Color(0xFFF6E4B5),
          Color(0xFFC89A52),
          Color(0xFF68481F),
          Color(0xFF2A1C0A),
        ],
        stops: [0.0, 0.15, 0.31, 0.39, 0.60, 0.84, 1.0],
      ).createShader(barrelBounds),
  );
  canvas.drawPath(
    body,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = const Color(0x66241507),
  );
  // Specular streak along the lit side of the barrel.
  canvas.drawLine(
    Offset(-halfAt(0.10) * 0.28, top + h * 0.05),
    Offset(-halfAt(0.95) * 0.28, barrelEnd - h * 0.04),
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x00FFF7E2), Color(0x66FFF7E2), Color(0x00FFF7E2)],
      ).createShader(barrelBounds)
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round,
  );
  // Faint bounce light on the shaded side.
  canvas.drawLine(
    Offset(halfAt(0.10) * 0.80, top + h * 0.06),
    Offset(halfAt(0.95) * 0.80, barrelEnd - h * 0.04),
    Paint()
      ..color = const Color(0x1FFFFFFF)
      ..strokeWidth = 0.9
      ..strokeCap = StrokeCap.round,
  );

  // Raising bands round the barrel.
  void brassBand(double t0, double t1, {double extra = 0.55}) {
    final y0 = top + (barrelEnd - top) * t0;
    final y1 = top + (barrelEnd - top) * t1;
    final h0 = halfAt(t0) + extra;
    final h1 = halfAt(t1) + extra;
    final path = Path()
      ..moveTo(-h0, y0)
      ..lineTo(h0, y0)
      ..lineTo(h1, y1)
      ..lineTo(-h1, y1)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(-h0, 0),
          Offset(h0, 0),
          const [
            Color(0xFF231607),
            Color(0xFF6A4A20),
            Color(0xFFD9B26B),
            Color(0xFF8A6530),
            Color(0xFF211406),
          ],
          const [0.0, 0.20, 0.38, 0.68, 1.0],
        ),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..color = const Color(0x80241507),
    );
  }

  brassBand(0.27, 0.305);
  brassBand(0.60, 0.635);

  // Dew shield just behind the objective.
  const shieldT = 0.15;
  final shieldEnd = top + (barrelEnd - top) * shieldT;
  final shieldHalfTop = halfTop + 0.9;
  final shieldHalfEnd = halfAt(shieldT) + 0.9;
  final shield = Path()
    ..moveTo(-shieldHalfTop, top)
    ..lineTo(shieldHalfTop, top)
    ..lineTo(shieldHalfEnd, shieldEnd)
    ..lineTo(-shieldHalfEnd, shieldEnd)
    ..close();
  final shieldBounds = Rect.fromLTRB(
    -shieldHalfTop,
    top,
    shieldHalfTop,
    shieldEnd,
  );
  canvas.drawPath(
    shield,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Color(0xFF2A1D0C),
          Color(0xFF6A4A21),
          Color(0xFFAD8140),
          Color(0xFFF9E8BB),
          Color(0xFFC99B54),
          Color(0xFF64451E),
          Color(0xFF281B0A),
        ],
        stops: [0.0, 0.15, 0.31, 0.39, 0.60, 0.84, 1.0],
      ).createShader(shieldBounds),
  );
  canvas.drawPath(
    shield,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = const Color(0x66241507),
  );

  // Objective lens set in a brass rim.
  final lensOuter = Rect.fromCenter(
    center: Offset(0, top + 0.6),
    width: shieldHalfTop * 2,
    height: 6.0,
  );
  canvas.drawOval(
    lensOuter,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [brassDark, brassShade, brassLight, brassHi, brass, brassDark],
        stops: [0.0, 0.20, 0.42, 0.54, 0.76, 1.0],
      ).createShader(lensOuter),
  );
  canvas.drawOval(
    lensOuter,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = const Color(0x99241507),
  );
  final lensInner = lensOuter.deflate(1.4);
  canvas.drawOval(
    lensInner,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.35, -0.45),
        radius: 1.1,
        colors: [Color(0xFF4C80AB), Color(0xFF1A3550), Color(0xFF060C15)],
        stops: [0.0, 0.55, 1.0],
      ).createShader(lensInner),
  );
  canvas.save();
  canvas.clipPath(Path()..addOval(lensInner));
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(-shieldHalfTop * 0.30, top - 0.4),
      width: shieldHalfTop * 0.80,
      height: 1.9,
    ),
    Paint()..color = const Color(0x66E4F4FF),
  );
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(shieldHalfTop * 0.34, top + 1.6),
      width: shieldHalfTop * 0.62,
      height: 1.5,
    ),
    Paint()..color = const Color(0x3355B7F0),
  );
  canvas.restore();

  // Focuser drawtube.
  final focusHalf = halfBottom * 0.76;
  final drawtube = Path()
    ..moveTo(-halfBottom * 0.94, barrelEnd)
    ..lineTo(halfBottom * 0.94, barrelEnd)
    ..lineTo(focusHalf, focusEnd)
    ..lineTo(-focusHalf, focusEnd)
    ..close();
  canvas.drawPath(
    drawtube,
    Paint()
      ..shader = ui.Gradient.linear(
        Offset(-halfBottom, 0),
        Offset(halfBottom, 0),
        const [
          Color(0xFF060708),
          Color(0xFF1D2127),
          Color(0xFF7C8794),
          Color(0xFF2C3138),
          Color(0xFF07080A),
        ],
        const [0.0, 0.22, 0.38, 0.72, 1.0],
      ),
  );
  canvas.drawPath(
    drawtube,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = const Color(0x99000000),
  );
  // Brass collar where the focuser meets the tube.
  final collarRect = Rect.fromCenter(
    center: Offset(0, barrelEnd + 0.6),
    width: halfBottom * 2 + 1.0,
    height: 2.4,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(collarRect, const Radius.circular(1.2)),
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          brassDark,
          brassShade,
          brassLight,
          brassHi,
          brass,
          brassShade,
          brassDark,
        ],
        stops: [0.0, 0.18, 0.34, 0.44, 0.62, 0.82, 1.0],
      ).createShader(collarRect),
  );
  // Knurled focus knob on the side.
  final knobCenter = Offset(halfBottom + w * 0.035, barrelEnd + h * 0.024);
  final knobR = w * 0.045;
  final knobCircle = Rect.fromCircle(center: knobCenter, radius: knobR);
  canvas.drawCircle(
    knobCenter,
    knobR,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.35, -0.4),
        radius: 1.1,
        colors: [steelHi, steelMid, Color(0xFF1E2227), steelDark],
        stops: [0.0, 0.40, 0.78, 1.0],
      ).createShader(knobCircle),
  );
  canvas.drawCircle(
    knobCenter,
    knobR,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = const Color(0xAA07080A),
  );
  canvas.drawCircle(
    knobCenter,
    knobR * 0.40,
    Paint()..color = const Color(0xFF131519),
  );

  // Rubber eyecup with the dark eye lens toward the room.
  final eyeHalfStart = focusHalf * 1.06;
  final eyeHalfEnd = focusHalf * 1.24;
  final eyecup = Path()
    ..moveTo(-eyeHalfStart, focusEnd)
    ..lineTo(eyeHalfStart, focusEnd)
    ..lineTo(eyeHalfEnd, eyeEnd)
    ..lineTo(-eyeHalfEnd, eyeEnd)
    ..close();
  canvas.drawPath(
    eyecup,
    Paint()
      ..shader = ui.Gradient.linear(
        Offset(-eyeHalfEnd, 0),
        Offset(eyeHalfEnd, 0),
        const [
          Color(0xFF08090B),
          Color(0xFF1F2329),
          Color(0xFF5A626D),
          Color(0xFF242930),
          Color(0xFF07080A),
        ],
        const [0.0, 0.24, 0.40, 0.74, 1.0],
      ),
  );
  canvas.drawPath(
    eyecup,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = const Color(0xB3000000),
  );
  final eyeRim = Rect.fromCenter(
    center: Offset(0, eyeEnd),
    width: eyeHalfEnd * 2,
    height: 3.4,
  );
  canvas.drawOval(
    eyeRim,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF6A737F), Color(0xFF23272D), Color(0xFF07080A)],
        stops: [0.0, 0.45, 1.0],
      ).createShader(eyeRim),
  );
  final eyeGlass = eyeRim.deflate(1.1);
  canvas.drawOval(
    eyeGlass,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.4),
        colors: [Color(0xFF315E84), Color(0xFF0A141F)],
      ).createShader(eyeGlass),
  );

  // Finder scope on two brackets beside the main tube.
  final finderCx = w * 0.205;
  final finderTop = top + h * 0.16;
  final finderBottom = top + h * 0.40;
  final fHalfTop = w * 0.030;
  final fHalfBottom = w * 0.040;
  double finderHalfAt(double t) => fHalfTop + (fHalfBottom - fHalfTop) * t;
  for (final t in const [0.34, 0.54]) {
    final y = top + (barrelEnd - top) * t;
    final edgeX = halfAt(t);
    final rect = Rect.fromLTRB(
      edgeX - 1.6,
      y - 1.1,
      finderCx + fHalfTop + 0.4,
      y + 1.1,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(0.9)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8A93A0), steelMid, Color(0xFF121418)],
          stops: [0.0, 0.45, 1.0],
        ).createShader(rect),
    );
  }
  final finderBody = Path()
    ..moveTo(finderCx - fHalfTop, finderTop)
    ..lineTo(finderCx + fHalfTop, finderTop)
    ..lineTo(finderCx + fHalfBottom, finderBottom)
    ..lineTo(finderCx - fHalfBottom, finderBottom)
    ..close();
  canvas.drawPath(
    finderBody,
    Paint()
      ..shader = ui.Gradient.linear(
        Offset(finderCx - fHalfBottom, 0),
        Offset(finderCx + fHalfBottom, 0),
        const [
          Color(0xFF060709),
          Color(0xFF1D2127),
          Color(0xFF84909D),
          Color(0xFF2B3037),
          Color(0xFF050607),
        ],
        const [0.0, 0.22, 0.38, 0.72, 1.0],
      ),
  );
  canvas.drawPath(
    finderBody,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = const Color(0x8C000000),
  );
  void finderBand(double t0, double t1) {
    final y0 = finderTop + (finderBottom - finderTop) * t0;
    final y1 = finderTop + (finderBottom - finderTop) * t1;
    final h0 = finderHalfAt(t0) + 0.45;
    final h1 = finderHalfAt(t1) + 0.45;
    final path = Path()
      ..moveTo(finderCx - h0, y0)
      ..lineTo(finderCx + h0, y0)
      ..lineTo(finderCx + h1, y1)
      ..lineTo(finderCx - h1, y1)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(finderCx - h0, 0),
          Offset(finderCx + h0, 0),
          const [
            Color(0xFF2A1C0B),
            Color(0xFF6A4A20),
            Color(0xFFE3BE78),
            Color(0xFF8A6530),
            Color(0xFF281B0A),
          ],
          const [0.0, 0.20, 0.38, 0.68, 1.0],
        ),
    );
  }

  finderBand(0.10, 0.20);
  finderBand(0.80, 0.90);
  final finderLens = Rect.fromCenter(
    center: Offset(finderCx, finderTop + 0.2),
    width: (fHalfTop + 0.45) * 2,
    height: 2.0,
  );
  canvas.drawOval(finderLens, Paint()..color = brassDark);
  canvas.drawOval(
    finderLens.deflate(0.6),
    Paint()..color = const Color(0xFF17293C),
  );
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(finderCx - 0.6, finderTop + 0.05),
      width: 1.5,
      height: 0.7,
    ),
    Paint()..color = const Color(0x99E4F4FF),
  );
  final finderEye = Rect.fromCenter(
    center: Offset(finderCx, finderBottom),
    width: fHalfBottom * 2 + 0.8,
    height: 2.2,
  );
  canvas.drawOval(finderEye, Paint()..color = const Color(0xFF16181C));
  canvas.drawOval(
    finderEye.deflate(0.7),
    Paint()..color = const Color(0xFF050608),
  );

  canvas.restore();
}
