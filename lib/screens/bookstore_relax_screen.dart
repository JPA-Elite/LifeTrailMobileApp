import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/player/stick_figure.dart';
import '../game/world/interactable.dart' show RelaxSpot;
import 'relax_scene_screen.dart';

/// The book-store flavour of [RelaxSceneScreen]: the reading chair in the
/// manga room. The backdrop shows the room around the chair: the tall shop
/// window, the manga shelf, the magazine rack, the woven rug and the brass
/// reading lamp on the side table.
class BookstoreRelaxScreen extends StatelessWidget {
  const BookstoreRelaxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return RelaxSceneScreen(
      spot: RelaxSpot.readingChair,
      painterBuilder: (ambient, breath, celebrating) => _ReadingNookPainter(
        ambient: ambient,
        breath: breath,
        celebrating: celebrating,
      ),
    );
  }
}

const double _designW = 1000;
const double _designH = 600;

class _Mote {
  const _Mote({
    required this.x,
    required this.phase,
    required this.speed,
    required this.size,
    required this.warm,
  });

  final double x;
  final double phase;
  final double speed;
  final double size;
  final bool warm;
}

List<_Mote> _buildMotes(int seed, int count) {
  final r = math.Random(seed);
  return List.generate(
    count,
    (_) => _Mote(
      x: r.nextDouble() * _designW,
      phase: r.nextDouble(),
      speed: 0.3 + r.nextDouble() * 0.7,
      size: 2.0 + r.nextDouble() * 3.0,
      warm: r.nextDouble() < 0.6,
    ),
  );
}

void _paintBackdrop(
  Canvas canvas,
  Size size,
  List<Color> wallColors,
  List<Color> floorColors,
) {
  final wall = Rect.fromLTWH(0, 0, size.width, size.height * 0.72);
  canvas.drawRect(
    wall,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: wallColors,
      ).createShader(wall),
  );
  final floor = Rect.fromLTWH(
    0,
    size.height * 0.72,
    size.width,
    size.height * 0.28,
  );
  canvas.drawRect(
    floor,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: floorColors,
      ).createShader(floor),
  );
}

void _paintMotes(
  Canvas canvas,
  List<_Mote> motes,
  double ambient,
  bool celebrating,
) {
  for (final mote in motes) {
    final t = (mote.phase + ambient * mote.speed) % 1.0;
    final y = 560 - t * 500;
    final sway = math.sin((ambient * 2 + mote.phase) * math.pi * 2) * 14;
    final alpha = (math.sin(t * math.pi) * (celebrating ? 170 : 85))
        .clamp(0, 255)
        .round();
    if (alpha <= 2) continue;
    final center = Offset(mote.x + sway, y);
    if (mote.warm) {
      canvas.drawPath(
        _sparkPath(center, mote.size * 1.7),
        Paint()..color = const Color(0xFFFFD27A).withAlpha(alpha),
      );
    } else {
      canvas.drawCircle(
        center,
        mote.size * 0.6,
        Paint()..color = const Color(0xFFF4E3C0).withAlpha(alpha),
      );
    }
  }
}

void _paintVignette(Canvas canvas) {
  final rect = Rect.fromLTWH(0, 0, _designW, _designH);
  canvas.drawRect(
    rect,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.1, -0.05),
        radius: 1.05,
        colors: [Colors.transparent, Color(0xB30B0704)],
        stops: [0.55, 1],
      ).createShader(rect),
  );
}

void _radial(
  Canvas canvas,
  Offset center,
  double radius,
  Color color,
  int alpha,
) {
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..shader = RadialGradient(
        colors: [color.withAlpha(alpha), color.withAlpha(0)],
      ).createShader(Rect.fromCircle(center: center, radius: radius)),
  );
}

Path _sparkPath(Offset center, double s) {
  return Path()
    ..moveTo(center.dx, center.dy - s)
    ..quadraticBezierTo(
      center.dx + s * 0.2,
      center.dy - s * 0.2,
      center.dx + s,
      center.dy,
    )
    ..quadraticBezierTo(
      center.dx + s * 0.2,
      center.dy + s * 0.2,
      center.dx,
      center.dy + s,
    )
    ..quadraticBezierTo(
      center.dx - s * 0.2,
      center.dy + s * 0.2,
      center.dx - s,
      center.dy,
    )
    ..quadraticBezierTo(
      center.dx - s * 0.2,
      center.dy - s * 0.2,
      center.dx,
      center.dy - s,
    )
    ..close();
}

void _paintPendantLamp(Canvas canvas, double x, double drop, double breath) {
  canvas.drawLine(
    Offset(x, 0),
    Offset(x, drop),
    Paint()
      ..color = const Color(0xFF2A1A0E)
      ..strokeWidth = 3,
  );
  final shade = Path()
    ..moveTo(x - 16, drop)
    ..lineTo(x + 16, drop)
    ..lineTo(x + 46, drop + 36)
    ..lineTo(x - 46, drop + 36)
    ..close();
  canvas.drawPath(shade, Paint()..color = const Color(0xFF8A5A34));
  canvas.drawPath(
    shade,
    Paint()
      ..color = const Color(0xFFC79A6B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2,
  );
  final glow = 0.75 + 0.25 * math.sin(breath * math.pi);
  canvas.drawCircle(
    Offset(x, drop + 40),
    12,
    Paint()..color = const Color(0xFFFFE9B0).withAlpha((220 * glow).round()),
  );
}

void _paintSeatedPlayer(
  Canvas canvas, {
  required double centerX,
  required double bottomY,
  required double breath,
  required Offset haloCenter,
}) {
  _radial(
    canvas,
    Offset(centerX, haloCenter.dy),
    128,
    const Color(0xFFFFE3B0),
    30,
  );
  const figureW = 150.0;
  const figureH = 240.0;
  canvas.save();
  canvas.translate(centerX - figureW / 2, bottomY - figureH);
  drawStickFigure(
    canvas,
    width: figureW,
    height: figureH,
    phase: 0,
    stride: 0,
    facing: 1,
    idle: breath * math.pi * 2,
    shirt: const Color(0xFFE07856),
    shorts: const Color(0xFF27344D),
    jacket: kPlayerJacketColor,
    hoodie: const Color(0xFFF4EFE6),
    variant: 0,
    sitting: true,
    shadow: false,
  );
  canvas.restore();
}

// ---------------------------------------------------------------------------
// Manga room: the quiet reading nook around the reading chair.
// ---------------------------------------------------------------------------

class _ReadingNookPainter extends CustomPainter {
  _ReadingNookPainter({
    required this.ambient,
    required this.breath,
    required this.celebrating,
  });

  final double ambient;
  final double breath;
  final bool celebrating;

  static final List<_Mote> _motes = _buildMotes(57, 26);

  @override
  void paint(Canvas canvas, Size size) {
    _paintBackdrop(
      canvas,
      size,
      const [Color(0xFF24150C), Color(0xFF4E2E18), Color(0xFF7A4A26)],
      const [Color(0xFF5B3A22), Color(0xFF22140B)],
    );

    final scale = math.min(size.width / _designW, size.height / _designH);
    final dy = (size.height - _designH * scale) / 2;

    canvas.save();
    canvas.translate(0, dy);
    canvas.scale(scale);

    _paintWall(canvas);
    _paintWindow(canvas);
    _paintMangaShelf(canvas);
    _paintMagazineRack(canvas);
    _paintFloor(canvas);
    _paintRug(canvas);
    _paintFloorBooks(canvas);
    _paintSideTable(canvas);
    _paintReadingChair(canvas);
    _paintFigure(canvas);
    _paintPendant(canvas);
    _paintGlows(canvas);
    _paintMotes(canvas, _motes, ambient, celebrating);
    _paintVignette(canvas);

    canvas.restore();
  }

  void _paintWall(Canvas canvas) {
    // Warm painted wall with soft vertical panels and wooden wainscot.
    final panel = Paint()
      ..color = const Color(0x12FFE3B0)
      ..strokeWidth = 2;
    for (var x = 0.0; x < _designW; x += 66) {
      canvas.drawLine(Offset(x, 0), Offset(x, 322), panel);
    }
    // Wainscot along the lower wall.
    canvas.drawRect(
      const Rect.fromLTWH(0, 330, _designW, 100),
      Paint()..color = const Color(0xFF6B4423),
    );
    final groove = Paint()
      ..color = const Color(0x33000000)
      ..strokeWidth = 2;
    for (var x = 0.0; x < _designW; x += 58) {
      canvas.drawLine(Offset(x, 332), Offset(x, 422), groove);
    }
    canvas.drawRect(
      const Rect.fromLTWH(0, 322, _designW, 8),
      Paint()..color = const Color(0xFFC79A6B),
    );
    canvas.drawRect(
      const Rect.fromLTWH(0, 422, _designW, 8),
      Paint()..color = const Color(0xFF3A2414),
    );
  }

  void _paintWindow(Canvas canvas) {
    // Tall shop window on the back wall, looking out to the street.
    final casing = RRect.fromRectAndRadius(
      const Rect.fromLTWH(140, 54, 340, 244),
      const Radius.circular(10),
    );
    canvas.drawRRect(casing, Paint()..color = const Color(0xFF4A2C14));
    canvas.drawRRect(
      casing.deflate(6),
      Paint()..color = const Color(0xFF2A180B),
    );
    final glass = RRect.fromRectAndRadius(
      const Rect.fromLTWH(154, 68, 312, 216),
      const Radius.circular(5),
    );
    canvas.save();
    canvas.clipRRect(glass);
    final glassRect = glass.outerRect;
    canvas.drawRect(
      glassRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF4E7C9C), Color(0xFF8FB8C8), Color(0xFFF2C88E)],
          stops: [0, 0.58, 1],
        ).createShader(glassRect),
    );
    final sun = Offset(404, 132);
    canvas.drawCircle(
      sun,
      40,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFE3A3).withAlpha(150),
            const Color(0xFFFFE3A3).withAlpha(0),
          ],
        ).createShader(Rect.fromCircle(center: sun, radius: 40)),
    );
    canvas.drawCircle(sun, 15, Paint()..color = const Color(0xFFFFF0C2));
    // Rooftops across the street.
    canvas.drawPath(
      Path()
        ..moveTo(154, 250)
        ..lineTo(196, 228)
        ..lineTo(232, 246)
        ..lineTo(282, 216)
        ..lineTo(330, 242)
        ..lineTo(384, 222)
        ..lineTo(466, 248)
        ..lineTo(466, 286)
        ..lineTo(154, 286)
        ..close(),
      Paint()..color = const Color(0xFF4C5E70),
    );
    // Lit shop windows and a street lamp.
    final lit = Paint()..color = const Color(0xFFFFD98A);
    for (final r in const [
      Rect.fromLTWH(210, 240, 10, 12),
      Rect.fromLTWH(300, 232, 10, 12),
      Rect.fromLTWH(402, 240, 10, 12),
    ]) {
      canvas.drawRect(r, lit);
    }
    canvas.drawRect(
      const Rect.fromLTWH(154, 276, 312, 12),
      Paint()..color = const Color(0xFF7C8A91),
    );
    // Tree on the pavement.
    canvas.drawCircle(
      const Offset(186, 262),
      24,
      Paint()..color = const Color(0xFF3F6B4A),
    );
    canvas.drawCircle(
      const Offset(204, 274),
      16,
      Paint()..color = const Color(0xFF4F8058),
    );
    canvas.restore();
    // Mullions.
    final bar = Paint()..color = const Color(0xFF4A2C14);
    canvas.drawRect(const Rect.fromLTWH(307, 68, 6, 216), bar);
    canvas.drawRect(const Rect.fromLTWH(154, 172, 312, 6), bar);
    canvas.drawRRect(
      glass,
      Paint()
        ..color = Colors.white.withAlpha(36)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    // Sill.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(130, 298, 360, 16),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF9C6A38),
    );
    // Daylight spilling across the room.
    canvas.drawPath(
      Path()
        ..moveTo(160, 314)
        ..lineTo(456, 314)
        ..lineTo(660, 560)
        ..lineTo(230, 600)
        ..close(),
      Paint()..color = const Color(0x14FFE9B8),
    );
  }

  void _paintMangaShelf(Canvas canvas) {
    // Tall manga bookcase on the right wall, spines bright and packed.
    const outline = Color(0xFF3A2414);
    final caseRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(728, 92, 214, 338),
      const Radius.circular(4),
    );
    canvas.drawRRect(
      caseRect.shift(const Offset(5, 7)),
      Paint()..color = const Color(0x44000000),
    );
    canvas.drawRRect(caseRect, Paint()..color = const Color(0xFF8A5A34));
    canvas.drawRRect(
      caseRect,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    // Cornice.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(720, 82, 230, 16),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF9C6A38),
    );
    canvas.drawRect(
      const Rect.fromLTWH(742, 108, 186, 308),
      Paint()..color = const Color(0xFF5E3A1E),
    );
    const palette = [
      Color(0xFFB45F5F),
      Color(0xFF5B7FA6),
      Color(0xFF6AA84F),
      Color(0xFFE0A44A),
      Color(0xFF8E7CC3),
      Color(0xFF4A8F8A),
      Color(0xFFD9734E),
      Color(0xFFF2D06B),
    ];
    const shelfCount = 4;
    const shelfH = 308 / shelfCount;
    for (var s = 0; s < shelfCount; s++) {
      final bottom = 108 + (s + 1) * shelfH - 7;
      // Spines in this row.
      var x = 748.0;
      var i = s * 5;
      while (x < 914) {
        final bw = 6.0 + (i * 7) % 8;
        final bh = (shelfH - 16) * (0.62 + ((i * 3) % 5) * 0.07);
        final color = palette[i % palette.length];
        canvas.drawRect(
          Rect.fromLTWH(x, bottom - bh, bw, bh),
          Paint()..color = color,
        );
        canvas.drawRect(
          Rect.fromLTWH(x, bottom - bh, bw, bh),
          Paint()
            ..color = outline.withAlpha(120)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
        // Thin title band on some spines.
        if (i % 3 == 0) {
          canvas.drawRect(
            Rect.fromLTWH(x + 1, bottom - bh * 0.72, bw - 2, 3),
            Paint()..color = const Color(0xFFF4E3C0).withAlpha(190),
          );
        }
        x += bw + 2;
        i++;
      }
      // A face-out cover leaning at the end of the second and fourth rows.
      if (s == 1 || s == 3) {
        final cover = RRect.fromRectAndRadius(
          Rect.fromLTWH(876, bottom - 54, 46, 54),
          const Radius.circular(3),
        );
        canvas.drawRRect(
          cover,
          Paint()
            ..color = s == 1
                ? const Color(0xFFF2D06B)
                : const Color(0xFFB45F5F),
        );
        canvas.drawRRect(
          cover,
          Paint()
            ..color = outline
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        canvas.drawCircle(
          Offset(cover.center.dx, cover.top + 22),
          11,
          Paint()..color = const Color(0xFF4A8F8A),
        );
        canvas.drawRect(
          Rect.fromLTWH(cover.left + 7, cover.bottom - 14, 32, 5),
          Paint()..color = const Color(0xFFF4E3C0).withAlpha(210),
        );
      }
      // Shelf plank.
      canvas.drawRect(
        Rect.fromLTWH(742, bottom, 186, 8),
        Paint()..color = const Color(0xFFA06E40),
      );
      canvas.drawLine(
        Offset(742, bottom + 8),
        Offset(928, bottom + 8),
        Paint()
          ..color = outline.withAlpha(150)
          ..strokeWidth = 2,
      );
    }
    // Small price label strip along the base.
    canvas.drawRect(
      const Rect.fromLTWH(742, 416, 186, 14),
      Paint()..color = const Color(0xFF7A4E26),
    );
  }

  void _paintMagazineRack(Canvas canvas) {
    // Wooden magazine rack on the left, covers tilted in three rows.
    const outline = Color(0xFF3A2414);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(88, 436), width: 150, height: 24),
      Paint()..color = const Color(0x44000000),
    );
    // Side rails and legs.
    final rail = Paint()
      ..color = const Color(0xFF7A4E26)
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(32, 430), const Offset(48, 268), rail);
    canvas.drawLine(const Offset(142, 430), const Offset(126, 268), rail);
    canvas.drawLine(const Offset(48, 268), const Offset(126, 268), rail);
    final back = RRect.fromRectAndRadius(
      const Rect.fromLTWH(44, 268, 86, 156),
      const Radius.circular(4),
    );
    canvas.drawRRect(back, Paint()..color = const Color(0xFF6B4423));
    canvas.drawRRect(
      back,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    const covers = [
      Color(0xFFB45F5F),
      Color(0xFF5B7FA6),
      Color(0xFFE0A44A),
      Color(0xFF6AA84F),
      Color(0xFF8E7CC3),
      Color(0xFF4A8F8A),
      Color(0xFFD9734E),
      Color(0xFFF2D06B),
      Color(0xFFB45F5F),
    ];
    var idx = 0;
    for (var row = 0; row < 3; row++) {
      final y = 286.0 + row * 48;
      canvas.drawRect(
        Rect.fromLTWH(46, y + 34, 82, 6),
        Paint()..color = const Color(0xFFA06E40),
      );
      for (var c = 0; c < 3; c++, idx++) {
        canvas.save();
        canvas.translate(52.0 + c * 25, y + 32);
        canvas.rotate(-0.14);
        final cover = RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, -36, 22, 40),
          const Radius.circular(2),
        );
        canvas.drawRRect(cover, Paint()..color = covers[idx % covers.length]);
        canvas.drawRRect(
          cover,
          Paint()
            ..color = outline
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
        canvas.drawRect(
          const Rect.fromLTWH(3, -31, 16, 5),
          Paint()..color = const Color(0xFFF4E3C0).withAlpha(200),
        );
        canvas.restore();
      }
    }
  }

  void _paintFloor(Canvas canvas) {
    // Honey-coloured wooden planks, matching the shop floor.
    final floor = Rect.fromLTWH(0, 430, _designW, 170);
    canvas.drawRect(
      floor,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF6A4426), Color(0xFF2A1A0E)],
        ).createShader(floor),
    );
    final seam = Paint()
      ..color = const Color(0x33000000)
      ..strokeWidth = 2;
    for (var i = 0; i <= 10; i++) {
      final t = i / 10;
      canvas.drawLine(
        Offset(500 + (t - 0.5) * 640, 430),
        Offset(500 + (t - 0.5) * 1420, 600),
        seam,
      );
    }
    for (final y in const [462.0, 506.0, 560.0]) {
      canvas.drawLine(Offset(0, y), Offset(_designW, y), seam);
    }
  }

  void _paintRug(Canvas canvas) {
    // Woven burgundy rug under the reading chair, same as the room floor.
    final rug = RRect.fromRectAndRadius(
      const Rect.fromLTWH(264, 388, 520, 148),
      const Radius.circular(18),
    );
    canvas.drawRRect(
      rug.shift(const Offset(4, 7)),
      Paint()..color = const Color(0x44000000),
    );
    canvas.drawRRect(rug, Paint()..color = const Color(0xFF7A3333));
    canvas.drawRRect(
      rug,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = const Color(0xFF4A1E1E),
    );
    canvas.drawRRect(
      rug.deflate(14),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFFE8C9A0).withAlpha(210),
    );
    final weave = Paint()
      ..color = const Color(0xFFE8C9A0).withAlpha(70)
      ..strokeWidth = 2;
    canvas.save();
    canvas.clipRRect(rug.deflate(20));
    for (double x = 264 - 148; x < 784 + 148; x += 36) {
      canvas.drawLine(Offset(x, 388), Offset(x + 148, 536), weave);
      canvas.drawLine(Offset(x + 148, 388), Offset(x, 536), weave);
    }
    canvas.restore();
  }

  void _paintFloorBooks(Canvas canvas) {
    // A small stack of books left by the rug, and one fallen open.
    const outline = Color(0xFF2A180B);
    for (var i = 0; i < 3; i++) {
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(212 + i * 4, 486 - i * 12, 86 - i * 6, 13),
        const Radius.circular(2),
      );
      canvas.drawRRect(
        r,
        Paint()
          ..color = const [
            Color(0xFF6E8FB0),
            Color(0xFFB96A55),
            Color(0xFF7EBB6E),
          ][i],
      );
      canvas.drawRRect(
        r,
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
      canvas.drawRect(
        Rect.fromLTWH(216 + i * 4, 489 - i * 12, 8, 7),
        Paint()..color = const Color(0xFFF4E3C0),
      );
    }
    canvas.save();
    canvas.translate(770, 486);
    canvas.rotate(-0.08);
    final pageL = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-42, -12, 42, 24),
      const Radius.circular(2),
    );
    final pageR = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, -12, 42, 24),
      const Radius.circular(2),
    );
    canvas.drawRRect(pageL, Paint()..color = const Color(0xFFF4EBD0));
    canvas.drawRRect(pageR, Paint()..color = const Color(0xFFEFE2C2));
    canvas.drawLine(
      const Offset(0, -12),
      const Offset(0, 12),
      Paint()
        ..color = outline
        ..strokeWidth = 2,
    );
    final ink = Paint()
      ..color = const Color(0xFFB5A384)
      ..strokeWidth = 1.6;
    for (var y = -7.0; y <= 8; y += 5) {
      canvas.drawLine(Offset(-35, y), Offset(-8, y), ink);
      canvas.drawLine(Offset(8, y), Offset(35, y), ink);
    }
    canvas.restore();
  }

  void _paintSideTable(Canvas canvas) {
    // Small wooden side table with the brass reading lamp and book stack.
    const outline = Color(0xFF3A2414);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(654, 470), width: 130, height: 22),
      Paint()..color = const Color(0x55000000),
    );
    // Legs.
    for (final x in const [612.0, 686.0]) {
      canvas.drawRect(
        Rect.fromLTWH(x, 376, 10, 88),
        Paint()..color = const Color(0xFF7A4E26),
      );
      canvas.drawRect(
        Rect.fromLTWH(x, 376, 10, 88),
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    // Top.
    final top = RRect.fromRectAndRadius(
      const Rect.fromLTWH(598, 360, 114, 16),
      const Radius.circular(5),
    );
    canvas.drawRRect(top, Paint()..color = const Color(0xFF9C6A38));
    canvas.drawRRect(
      top,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    // Stack of books on the left corner.
    for (var i = 0; i < 3; i++) {
      final b = RRect.fromRectAndRadius(
        Rect.fromLTWH(604 + i * 2, 348 - i * 8, 38 - i * 3, 9),
        const Radius.circular(2),
      );
      canvas.drawRRect(
        b,
        Paint()
          ..color = const [
            Color(0xFFB45F5F),
            Color(0xFFE0A44A),
            Color(0xFF5B7FA6),
          ][i],
      );
      canvas.drawRRect(
        b,
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
    // Brass reading lamp.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(666, 358), width: 48, height: 12),
      Paint()..color = const Color(0xFFB08A3A),
    );
    canvas.drawLine(
      const Offset(668, 356),
      const Offset(668, 300),
      Paint()
        ..color = const Color(0xFFB08A3A)
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    final arm = Paint()
      ..color = const Color(0xFFB08A3A)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(668, 300), const Offset(642, 274), arm);
    // Shade angled down toward the chair.
    final shade = Path()
      ..moveTo(626, 262)
      ..lineTo(648, 236)
      ..lineTo(674, 262)
      ..lineTo(662, 284)
      ..lineTo(638, 284)
      ..close();
    canvas.drawPath(shade, Paint()..color = const Color(0xFFE8C26A));
    canvas.drawPath(
      shade,
      Paint()
        ..color = const Color(0xFF7A5A1E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // Warm pool from the lamp.
    _radial(
      canvas,
      const Offset(652, 294),
      74,
      const Color(0xFFFFE3A3),
      (72 + 12 * math.sin(breath * math.pi)).round(),
    );
    canvas.drawCircle(
      const Offset(648, 280),
      9,
      Paint()..color = const Color(0xFFFFF0C2).withAlpha(230),
    );
  }

  void _paintReadingChair(Canvas canvas) {
    // Deep burgundy armchair, the seat the player is resting in.
    const outline = Color(0xFF3A1E1E);
    const leather = Color(0xFF7A3E3E);
    const leatherLight = Color(0xFF8F4A4A);
    const seat = Color(0xFF8F4A4A);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(466, 494), width: 280, height: 38),
      Paint()..color = const Color(0x66000000),
    );
    // Feet.
    for (final x in const [374.0, 550.0]) {
      canvas.drawRect(
        Rect.fromLTWH(x, 470, 16, 26),
        Paint()..color = const Color(0xFF3A2414),
      );
    }
    // Backrest.
    final back = RRect.fromRectAndRadius(
      const Rect.fromLTWH(350, 234, 232, 192),
      const Radius.circular(34),
    );
    canvas.drawRRect(back, Paint()..color = leather);
    canvas.drawRRect(
      back,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(368, 250, 196, 146),
        const Radius.circular(26),
      ),
      Paint()..color = leatherLight,
    );
    // Tufting buttons.
    final button = Paint()..color = const Color(0xFF6E3434);
    for (final p in const [
      Offset(420, 298),
      Offset(466, 292),
      Offset(512, 298),
      Offset(420, 346),
      Offset(512, 346),
    ]) {
      canvas.drawCircle(p, 4.5, button);
    }
    // Arms.
    for (final left in const [322.0, 562.0]) {
      final arm = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, 340, 48, 128),
        const Radius.circular(20),
      );
      canvas.drawRRect(arm, Paint()..color = leather);
      canvas.drawRRect(
        arm,
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left + 10, 350, 16, 76),
          const Radius.circular(8),
        ),
        Paint()..color = leatherLight.withAlpha(150),
      );
    }
    // Seat cushion and front base.
    final cushion = RRect.fromRectAndRadius(
      const Rect.fromLTWH(362, 408, 208, 62),
      const Radius.circular(16),
    );
    canvas.drawRRect(cushion, Paint()..color = seat);
    canvas.drawRRect(
      cushion,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    final base = RRect.fromRectAndRadius(
      const Rect.fromLTWH(352, 446, 228, 34),
      const Radius.circular(12),
    );
    canvas.drawRRect(base, Paint()..color = const Color(0xFF6E3434));
    canvas.drawRRect(
      base,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    // A cream throw blanket folded over the right arm.
    final throwBlanket = RRect.fromRectAndRadius(
      const Rect.fromLTWH(556, 344, 64, 44),
      const Radius.circular(14),
    );
    canvas.drawRRect(throwBlanket, Paint()..color = const Color(0xFFF4E3C0));
    canvas.drawRRect(
      throwBlanket,
      Paint()
        ..color = const Color(0xFFB89A6E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    for (final x in const [566.0, 578.0, 590.0]) {
      canvas.drawLine(
        Offset(x, 350),
        Offset(x, 382),
        Paint()
          ..color = const Color(0xFFB89A6E)
          ..strokeWidth = 2,
      );
    }
  }

  void _paintFigure(Canvas canvas) {
    _paintSeatedPlayer(
      canvas,
      centerX: 466,
      bottomY: 484,
      breath: breath,
      haloCenter: const Offset(466, 352),
    );
  }

  void _paintPendant(Canvas canvas) {
    _paintPendantLamp(canvas, 520, 24, breath);
  }

  void _paintGlows(Canvas canvas) {
    final pulse = 0.8 + 0.2 * math.sin(breath * math.pi);
    _radial(
      canvas,
      const Offset(520, 66),
      250,
      const Color(0xFFFFD98A),
      (28 * pulse).round(),
    );
    _radial(canvas, const Offset(300, 190), 220, const Color(0xFF9DC6E0), 18);
    _radial(
      canvas,
      const Offset(654, 300),
      150,
      const Color(0xFFFFE3A3),
      (26 * pulse).round(),
    );
    if (celebrating) {
      _radial(canvas, const Offset(466, 380), 330, const Color(0xFFFFD27A), 46);
    }
  }

  @override
  bool shouldRepaint(_ReadingNookPainter old) =>
      old.ambient != ambient ||
      old.breath != breath ||
      old.celebrating != celebrating;
}
