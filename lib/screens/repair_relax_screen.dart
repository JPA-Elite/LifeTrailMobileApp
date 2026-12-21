import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/player/stick_figure.dart';
import '../game/world/interactable.dart' show RelaxSpot;
import 'relax_scene_screen.dart';

/// The repair-shop flavours of [RelaxSceneScreen].
///
/// [RelaxSpot.workbench] shows the back workshop where the workbench stands:
/// pegboard, tool chest, chalkboard, compressor and oil drum. [RelaxSpot
/// .waitingChair] shows the service hall where the waiting chairs stand:
/// shop window, job board, counter and bell. Both use the same display as the
/// home sofa scene.
class RepairShopRelaxScreen extends StatelessWidget {
  const RepairShopRelaxScreen({super.key, required this.spot});

  /// Either [RelaxSpot.workbench] or [RelaxSpot.waitingChair].
  final RelaxSpot spot;

  @override
  Widget build(BuildContext context) {
    return RelaxSceneScreen(
      spot: spot,
      painterBuilder: (ambient, breath, celebrating) =>
          spot == RelaxSpot.waitingChair
          ? _WaitingHallPainter(
              ambient: ambient,
              breath: breath,
              celebrating: celebrating,
            )
          : _WorkshopPainter(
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
      size: 2.0 + r.nextDouble() * 3.2,
      warm: r.nextDouble() < 0.45,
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

void _paintConcreteFloor(
  Canvas canvas, {
  required List<Color> colors,
  required List<Offset> stains,
}) {
  final floor = Rect.fromLTWH(0, 430, _designW, 170);
  canvas.drawRect(
    floor,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
      ).createShader(floor),
  );
  final seam = Paint()
    ..color = const Color(0x33000000)
    ..strokeWidth = 2;
  for (var i = 0; i <= 10; i++) {
    final t = i / 10;
    canvas.drawLine(
      Offset(500 + (t - 0.5) * 620, 430),
      Offset(500 + (t - 0.5) * 1400, 600),
      seam,
    );
  }
  for (final y in const [458.0, 502.0, 558.0]) {
    canvas.drawLine(Offset(0, y), Offset(_designW, y), seam);
  }
  for (final spot in stains) {
    canvas.drawOval(
      Rect.fromCenter(center: spot, width: 92, height: 24),
      Paint()..color = const Color(0x332A1A10),
    );
  }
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
        _sparkPath(center, mote.size * 1.8),
        Paint()..color = const Color(0xFFFFC46B).withAlpha(alpha),
      );
    } else {
      canvas.drawCircle(
        center,
        mote.size * 0.6,
        Paint()..color = const Color(0xFFD9F1EC).withAlpha(alpha),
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
        center: Alignment(-0.15, -0.05),
        radius: 1.05,
        colors: [Colors.transparent, Color(0xB30B1113)],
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

void _paintShopLamp(Canvas canvas, double x, double drop, double breath) {
  canvas.drawLine(
    Offset(x, 0),
    Offset(x, drop),
    Paint()
      ..color = const Color(0xFF23282A)
      ..strokeWidth = 3,
  );
  final shade = Path()
    ..moveTo(x - 16, drop)
    ..lineTo(x + 16, drop)
    ..lineTo(x + 44, drop + 34)
    ..lineTo(x - 44, drop + 34)
    ..close();
  canvas.drawPath(shade, Paint()..color = const Color(0xFF3E5B60));
  canvas.drawPath(
    shade,
    Paint()
      ..color = const Color(0xFF8FA8A4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2,
  );
  final glow = 0.75 + 0.25 * math.sin(breath * math.pi);
  canvas.drawCircle(
    Offset(x, drop + 38),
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
// Workshop: the room around the workbench.
// ---------------------------------------------------------------------------

class _WorkshopPainter extends CustomPainter {
  _WorkshopPainter({
    required this.ambient,
    required this.breath,
    required this.celebrating,
  });

  final double ambient;
  final double breath;
  final bool celebrating;

  static final List<_Mote> _motes = _buildMotes(23, 26);

  @override
  void paint(Canvas canvas, Size size) {
    _paintBackdrop(
      canvas,
      size,
      const [Color(0xFF1B272A), Color(0xFF3A4D50), Color(0xFF5D7174)],
      const [Color(0xFF5C6669), Color(0xFF222A2D)],
    );

    final scale = math.min(size.width / _designW, size.height / _designH);
    final dy = (size.height - _designH * scale) / 2;

    canvas.save();
    canvas.translate(0, dy);
    canvas.scale(scale);

    _paintWall(canvas);
    _paintWindow(canvas);
    _paintPegboard(canvas);
    _paintFloor(canvas);
    _paintCompressor(canvas);
    _paintWorkbench(canvas);
    _paintChalkboard(canvas);
    _paintOilDrum(canvas);
    _paintStool(canvas);
    _paintFigure(canvas);
    _paintLamp(canvas);
    _paintGlows(canvas);
    _paintMotes(canvas, _motes, ambient, celebrating);
    _paintVignette(canvas);

    canvas.restore();
  }

  void _paintWall(Canvas canvas) {
    // Sheet-metal wall panels in the shop's grey-teal paint.
    final panel = Paint()
      ..color = const Color(0x0FFFFFFF)
      ..strokeWidth = 2;
    for (var x = 0.0; x < _designW; x += 46) {
      canvas.drawLine(Offset(x, 0), Offset(x, 330), panel);
    }

    // Darker wainscot along the lower wall.
    canvas.drawRect(
      const Rect.fromLTWH(0, 330, _designW, 100),
      Paint()..color = const Color(0xFF4B6062),
    );
    canvas.drawRect(
      const Rect.fromLTWH(0, 326, _designW, 6),
      Paint()..color = const Color(0xFFA9BDBC),
    );
    canvas.drawRect(
      const Rect.fromLTWH(0, 422, _designW, 8),
      Paint()..color = const Color(0xFF2C383A),
    );
  }

  void _paintWindow(Canvas canvas) {
    // The high clerestory window on the back wall.
    final casing = RRect.fromRectAndRadius(
      const Rect.fromLTWH(530, 36, 330, 98),
      const Radius.circular(8),
    );
    canvas.drawRRect(casing, Paint()..color = const Color(0xFF3A4547));
    canvas.drawRRect(
      casing.deflate(5),
      Paint()..color = const Color(0xFF1E2628),
    );
    final glass = RRect.fromRectAndRadius(
      const Rect.fromLTWH(539, 45, 312, 80),
      const Radius.circular(4),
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
          stops: [0, 0.55, 1],
        ).createShader(glassRect),
    );
    final sun = Offset(800, 104);
    canvas.drawCircle(
      sun,
      34,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFE3A3).withAlpha(140),
            const Color(0xFFFFE3A3).withAlpha(0),
          ],
        ).createShader(Rect.fromCircle(center: sun, radius: 34)),
    );
    canvas.drawCircle(sun, 12, Paint()..color = const Color(0xFFFFF0C2));
    canvas.drawPath(
      Path()
        ..moveTo(536, 126)
        ..lineTo(590, 104)
        ..lineTo(640, 122)
        ..lineTo(704, 98)
        ..lineTo(772, 120)
        ..lineTo(852, 100)
        ..lineTo(852, 132)
        ..lineTo(536, 132)
        ..close(),
      Paint()..color = const Color(0xFF4C5E70),
    );
    canvas.restore();
    final bar = Paint()..color = const Color(0xFF3A4547);
    canvas.drawRect(const Rect.fromLTWH(695, 45, 4, 80), bar);
    canvas.drawRRect(
      glass,
      Paint()
        ..color = Colors.white.withAlpha(40)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Daylight spilling out of the window.
    canvas.drawPath(
      Path()
        ..moveTo(545, 130)
        ..lineTo(850, 130)
        ..lineTo(930, 430)
        ..lineTo(600, 430)
        ..close(),
      Paint()..color = const Color(0x10FFE9B8),
    );
  }

  void _paintPegboard(Canvas canvas) {
    // Tool board above the workbench.
    final board = RRect.fromRectAndRadius(
      const Rect.fromLTWH(140, 84, 470, 168),
      const Radius.circular(8),
    );
    canvas.drawRRect(board, Paint()..color = const Color(0xFF5E6E70));
    canvas.drawRRect(
      board,
      Paint()
        ..color = const Color(0xFF334245)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    final hole = Paint()..color = const Color(0x33334042);
    for (var y = 104.0; y < 244; y += 22) {
      for (var x = 160.0; x < 600; x += 22) {
        canvas.drawCircle(Offset(x, y), 2.0, hole);
      }
    }
    final steel = Paint()..color = const Color(0xFFC3C9CC);
    // Two wrenches.
    for (final x in const [192.0, 240.0]) {
      canvas.drawRect(Rect.fromLTWH(x - 4, 112, 8, 72), steel);
      canvas.drawCircle(Offset(x, 106), 11, steel);
      canvas.drawCircle(
        Offset(x, 106),
        4.5,
        Paint()..color = const Color(0xFF5E6E70),
      );
    }
    // Screwdrivers.
    for (final x in const [302.0, 332.0]) {
      canvas.drawRect(
        Rect.fromLTWH(x - 5, 112, 10, 36),
        Paint()
          ..color = x == 302
              ? const Color(0xFFD9534F)
              : const Color(0xFF4F81B5),
      );
      canvas.drawRect(Rect.fromLTWH(x - 2, 148, 4, 46), steel);
    }
    // Hammer.
    canvas.drawRect(
      const Rect.fromLTWH(382, 112, 8, 84),
      Paint()..color = const Color(0xFF8A6A4B),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(360, 104, 52, 20),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF8B9397),
    );
    // Saw.
    canvas.drawPath(
      Path()
        ..moveTo(440, 150)
        ..lineTo(560, 150)
        ..lineTo(548, 202)
        ..lineTo(452, 202)
        ..close(),
      Paint()..color = const Color(0xFFA9B0B5),
    );
    canvas.drawRect(
      const Rect.fromLTWH(550, 142, 42, 22),
      Paint()..color = const Color(0xFFB45F3A),
    );
  }

  void _paintFloor(Canvas canvas) {
    _paintConcreteFloor(
      canvas,
      colors: const [Color(0xFFB9C1C2), Color(0xFF667073)],
      stains: const [Offset(620, 566), Offset(210, 586)],
    );
    // Painted workshop bay outline around the bench.
    canvas.drawRect(
      const Rect.fromLTWH(46, 456, 620, 122),
      Paint()
        ..color = const Color(0xAAE0B93A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
  }

  void _paintCompressor(Canvas canvas) {
    // Red air compressor on wheels, left of the workbench.
    const outline = Color(0xFF2C3234);
    // Handle.
    canvas.drawLine(
      const Offset(50, 248),
      const Offset(106, 248),
      Paint()
        ..color = const Color(0xFFC4473A)
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round,
    );
    // Motor housing.
    final motor = RRect.fromRectAndRadius(
      const Rect.fromLTWH(34, 252, 68, 58),
      const Radius.circular(8),
    );
    canvas.drawRRect(motor, Paint()..color = const Color(0xFF8B9497));
    canvas.drawRRect(
      motor,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    final vent = Paint()
      ..color = const Color(0xFF4B5457)
      ..strokeWidth = 3;
    for (var y = 264.0; y < 302; y += 10) {
      canvas.drawLine(const Offset(46, 0) + Offset(0, y), Offset(90, y), vent);
    }
    // Air tank.
    final tank = RRect.fromRectAndRadius(
      const Rect.fromLTWH(16, 302, 104, 88),
      const Radius.circular(28),
    );
    canvas.drawRRect(tank, Paint()..color = const Color(0xFFC4473A));
    canvas.drawRRect(
      tank,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );
    canvas.drawRect(
      const Rect.fromLTWH(26, 314, 10, 54),
      Paint()..color = const Color(0x33FFFFFF),
    );
    // Pressure gauge.
    canvas.drawCircle(
      const Offset(96, 312),
      13,
      Paint()..color = const Color(0xFFEDEAE0),
    );
    canvas.drawCircle(
      const Offset(96, 312),
      13,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    canvas.drawLine(
      const Offset(96, 312),
      const Offset(102, 304),
      Paint()
        ..color = const Color(0xFFC4473A)
        ..strokeWidth = 2,
    );
    // Coiled hose.
    canvas.drawCircle(
      const Offset(104, 352),
      26,
      Paint()
        ..color = const Color(0xFF2E3436)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7,
    );
    canvas.drawCircle(
      const Offset(104, 352),
      16,
      Paint()
        ..color = const Color(0xFF3F4749)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    // Wheels.
    for (final x in const [38.0, 102.0]) {
      canvas.drawCircle(
        Offset(x, 398),
        20,
        Paint()..color = const Color(0xFF23282A),
      );
      canvas.drawCircle(
        Offset(x, 398),
        7,
        Paint()..color = const Color(0xFF8B9497),
      );
    }
  }

  void _paintWorkbench(Canvas canvas) {
    const outline = Color(0xFF3A2414);
    const wood = Color(0xFFA9703C);
    const woodDark = Color(0xFF8A5A2E);
    const woodTop = Color(0xFFD8A15A);

    // Shadow under the bench.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(400, 566), width: 550, height: 34),
      Paint()..color = const Color(0x55000000),
    );

    // Legs.
    for (final x in const [172.0, 622.0]) {
      canvas.drawRect(Rect.fromLTWH(x, 500, 28, 52), Paint()..color = woodDark);
      canvas.drawRect(
        Rect.fromLTWH(x, 500, 28, 52),
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }

    // Bench top.
    canvas.drawPath(
      Path()
        ..moveTo(148, 336)
        ..lineTo(652, 336)
        ..lineTo(640, 366)
        ..lineTo(160, 366)
        ..close(),
      Paint()..color = woodTop,
    );
    canvas.drawPath(
      Path()
        ..moveTo(148, 336)
        ..lineTo(652, 336)
        ..lineTo(640, 366)
        ..lineTo(160, 366)
        ..close(),
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );

    // Front apron with red drawers.
    final front = RRect.fromRectAndRadius(
      const Rect.fromLTWH(160, 366, 480, 140),
      const Radius.circular(6),
    );
    canvas.drawRRect(front, Paint()..color = wood);
    canvas.drawRRect(
      front,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    for (final rect in const [
      Rect.fromLTWH(184, 380, 148, 48),
      Rect.fromLTWH(184, 436, 148, 54),
      Rect.fromLTWH(456, 380, 166, 48),
      Rect.fromLTWH(456, 436, 166, 54),
    ]) {
      final drawer = RRect.fromRectAndRadius(rect, const Radius.circular(5));
      canvas.drawRRect(drawer, Paint()..color = const Color(0xFFC4473A));
      canvas.drawRRect(
        drawer,
        Paint()
          ..color = const Color(0xFF5E1E16)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      canvas.drawLine(
        Offset(rect.left + 28, rect.center.dy),
        Offset(rect.right - 28, rect.center.dy),
        Paint()
          ..color = const Color(0xFFE3E0D8)
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      );
    }

    // Red tool chest on the left end of the bench.
    final chest = RRect.fromRectAndRadius(
      const Rect.fromLTWH(160, 234, 172, 102),
      const Radius.circular(8),
    );
    canvas.drawRRect(chest, Paint()..color = const Color(0xFFD04A3A));
    canvas.drawRRect(
      chest,
      Paint()
        ..color = const Color(0xFF5E1E16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    // Lid.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(168, 230, 156, 20),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFE06A58),
    );
    final chestLine = Paint()
      ..color = const Color(0xFF8A2E22)
      ..strokeWidth = 2.5;
    final chestHandle = Paint()
      ..color = const Color(0xFFE3E0D8)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 4; i++) {
      final y = 266.0 + i * 17;
      canvas.drawLine(Offset(170, y), Offset(322, y), chestLine);
      canvas.drawLine(Offset(208, y + 8), Offset(284, y + 8), chestHandle);
    }

    // Wrenches laid in a neat row on the right side of the bench top.
    for (var i = 0; i < 3; i++) {
      final y = 344.0 + i * 7;
      final left = 498.0 + i * 10;
      final right = 632.0 - i * 6;
      final steel = Paint()
        ..color = const Color(0xFFD9DEE0)
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(left, y), Offset(right, y), steel);
      canvas.drawCircle(
        Offset(left, y),
        8,
        Paint()..color = const Color(0xFFD9DEE0),
      );
      canvas.drawCircle(Offset(left, y), 3.5, Paint()..color = woodTop);
      canvas.drawCircle(
        Offset(right, y),
        8,
        Paint()..color = const Color(0xFFD9DEE0),
      );
      canvas.drawCircle(Offset(right, y), 3.5, Paint()..color = woodTop);
    }

    // Yellow oil can on the right corner.
    final can = RRect.fromRectAndRadius(
      const Rect.fromLTWH(552, 296, 66, 42),
      const Radius.circular(10),
    );
    canvas.drawRRect(can, Paint()..color = const Color(0xFFE0A93A));
    canvas.drawRRect(
      can,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawLine(
      const Offset(552, 304),
      const Offset(528, 288),
      Paint()
        ..color = const Color(0xFFE0A93A)
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      const Offset(592, 300),
      6,
      Paint()
        ..color = const Color(0xFF8A5A2E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawRect(
      const Rect.fromLTWH(564, 312, 38, 12),
      Paint()..color = const Color(0xFFF4E6B0),
    );

    // Metal bucket hanging at the right end.
    final bucket = Path()
      ..moveTo(640, 392)
      ..lineTo(670, 392)
      ..lineTo(664, 448)
      ..lineTo(646, 448)
      ..close();
    canvas.drawPath(bucket, Paint()..color = const Color(0xFFB9C1C4));
    canvas.drawPath(
      bucket,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawLine(
      const Offset(640, 392),
      const Offset(670, 392),
      Paint()
        ..color = const Color(0xFF8B9397)
        ..strokeWidth = 5,
    );
  }

  void _paintChalkboard(Canvas canvas) {
    const outline = Color(0xFF3A2414);
    const wood = Color(0xFF9C6A38);
    const woodLight = Color(0xFFC48A4C);

    // A-frame easel legs.
    final leg = Paint()
      ..color = const Color(0xFF8A5A2E)
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(722, 430), const Offset(704, 452), leg);
    canvas.drawLine(const Offset(874, 430), const Offset(892, 452), leg);
    canvas.drawLine(const Offset(798, 380), const Offset(798, 452), leg);

    // Wooden board frame.
    final frame = RRect.fromRectAndRadius(
      const Rect.fromLTWH(686, 150, 224, 216),
      const Radius.circular(8),
    );
    canvas.drawRRect(frame, Paint()..color = wood);
    canvas.drawRRect(
      frame,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawRect(
      const Rect.fromLTWH(694, 158, 208, 8),
      Paint()..color = woodLight,
    );

    // Green slate.
    canvas.drawRect(
      const Rect.fromLTWH(704, 168, 188, 174),
      Paint()..color = const Color(0xFF3E6B4A),
    );
    const chalk = Color(0xFFE8EFE6);
    final line = Paint()
      ..color = chalk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    // Chalk bike.
    canvas.drawCircle(const Offset(754, 290), 30, line);
    canvas.drawCircle(const Offset(840, 290), 30, line);
    canvas.drawPath(
      Path()
        ..moveTo(754, 290)
        ..lineTo(790, 258)
        ..lineTo(820, 258)
        ..lineTo(840, 290)
        ..lineTo(796, 290)
        ..lineTo(790, 258),
      line,
    );
    canvas.drawLine(const Offset(820, 258), const Offset(814, 240), line);
    canvas.drawLine(const Offset(814, 240), const Offset(834, 238), line);
    canvas.drawLine(const Offset(786, 254), const Offset(794, 254), line);

    // Chalk tray and sticks.
    canvas.drawRect(
      const Rect.fromLTWH(698, 356, 200, 18),
      Paint()..color = woodLight,
    );
    canvas.drawRect(
      const Rect.fromLTWH(698, 356, 200, 18),
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(728, 346, 36, 12),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFE8EFE6),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(824, 344, 44, 14),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFD9DEE0),
    );
  }

  void _paintOilDrum(Canvas canvas) {
    // Blue steel drum with an orange funnel, front-left.
    const outline = Color(0xFF16232E);
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(38, 392, 86, 140),
      const Radius.circular(12),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFF3E77B8));
    canvas.drawRRect(
      body,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    // Top rim.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(81, 392), width: 86, height: 24),
      Paint()..color = const Color(0xFF5E9AD6),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(81, 392), width: 86, height: 24),
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    // Ribs and highlight.
    final rib = Paint()
      ..color = const Color(0xFF2A5A8E)
      ..strokeWidth = 4;
    for (final y in const [440.0, 486.0, 518.0]) {
      canvas.drawArc(
        Rect.fromLTWH(42, y - 10, 78, 22),
        0.15,
        math.pi - 0.3,
        false,
        rib,
      );
    }
    canvas.drawRect(
      const Rect.fromLTWH(50, 404, 12, 112),
      Paint()..color = const Color(0x33FFFFFF),
    );
    // Orange funnel sticking out of the top.
    final funnel = Path()
      ..moveTo(96, 382)
      ..lineTo(124, 342)
      ..lineTo(148, 354)
      ..lineTo(116, 394)
      ..close();
    canvas.drawPath(funnel, Paint()..color = const Color(0xFFE0A93A));
    canvas.drawPath(
      funnel,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(136, 350), width: 32, height: 16),
      Paint()..color = const Color(0xFFF4C25C),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(136, 350), width: 32, height: 16),
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  void _paintStool(Canvas canvas) {
    const steel = Color(0xFF3E4A4E);
    // Mechanic's stool under the player.
    canvas.drawLine(
      const Offset(420, 520),
      const Offset(420, 566),
      Paint()
        ..color = steel
        ..strokeWidth = 10,
    );
    final foot = Paint()
      ..color = steel
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(420, 560), const Offset(370, 584), foot);
    canvas.drawLine(const Offset(420, 560), const Offset(470, 584), foot);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(420, 520), width: 120, height: 28),
      Paint()..color = const Color(0x55000000),
    );
    final seat = RRect.fromRectAndRadius(
      const Rect.fromLTWH(350, 504, 140, 20),
      const Radius.circular(9),
    );
    canvas.drawRRect(seat, Paint()..color = const Color(0xFF3E5B60));
    canvas.drawRRect(
      seat,
      Paint()
        ..color = const Color(0xFF223336)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    canvas.drawRect(
      const Rect.fromLTWH(364, 509, 112, 4),
      Paint()..color = const Color(0x338FD0D8),
    );
  }

  void _paintFigure(Canvas canvas) {
    _paintSeatedPlayer(
      canvas,
      centerX: 420,
      bottomY: 568,
      breath: breath,
      haloCenter: const Offset(420, 410),
    );
  }

  void _paintLamp(Canvas canvas) {
    _paintShopLamp(canvas, 400, 26, breath);
  }

  void _paintGlows(Canvas canvas) {
    final pulse = 0.8 + 0.2 * math.sin(breath * math.pi);
    _radial(
      canvas,
      const Offset(400, 74),
      240,
      const Color(0xFFFFD98A),
      (32 * pulse).round(),
    );
    _radial(canvas, const Offset(695, 86), 190, const Color(0xFF9DC6E0), 18);
    if (celebrating) {
      _radial(canvas, const Offset(420, 410), 330, const Color(0xFFFFD27A), 46);
    }
  }

  @override
  bool shouldRepaint(_WorkshopPainter old) =>
      old.ambient != ambient ||
      old.breath != breath ||
      old.celebrating != celebrating;
}

// ---------------------------------------------------------------------------
// Service hall: the room around the waiting chairs.
// ---------------------------------------------------------------------------

class _WaitingHallPainter extends CustomPainter {
  _WaitingHallPainter({
    required this.ambient,
    required this.breath,
    required this.celebrating,
  });

  final double ambient;
  final double breath;
  final bool celebrating;

  static final List<_Mote> _motes = _buildMotes(41, 24);

  @override
  void paint(Canvas canvas, Size size) {
    _paintBackdrop(
      canvas,
      size,
      const [Color(0xFF203236), Color(0xFF4E676A), Color(0xFF7E9698)],
      const [Color(0xFF6A7476), Color(0xFF242C2F)],
    );

    final scale = math.min(size.width / _designW, size.height / _designH);
    final dy = (size.height - _designH * scale) / 2;

    canvas.save();
    canvas.translate(0, dy);
    canvas.scale(scale);

    _paintWall(canvas);
    _paintShopfront(canvas);
    _paintJobBoard(canvas);
    _paintFloor(canvas);
    _paintWaitingChairs(canvas);
    _paintCounter(canvas);
    _paintFigure(canvas);
    _paintLamps(canvas);
    _paintGlows(canvas);
    _paintMotes(canvas, _motes, ambient, celebrating);
    _paintVignette(canvas);

    canvas.restore();
  }

  void _paintWall(Canvas canvas) {
    // Lighter service-hall wall with the same grey-teal paint.
    final panel = Paint()
      ..color = const Color(0x12FFFFFF)
      ..strokeWidth = 2;
    for (var x = 0.0; x < _designW; x += 52) {
      canvas.drawLine(Offset(x, 0), Offset(x, 330), panel);
    }
    canvas.drawRect(
      const Rect.fromLTWH(0, 330, _designW, 100),
      Paint()..color = const Color(0xFF5E7476),
    );
    canvas.drawRect(
      const Rect.fromLTWH(0, 326, _designW, 6),
      Paint()..color = const Color(0xFFB8CACA),
    );
    canvas.drawRect(
      const Rect.fromLTWH(0, 422, _designW, 8),
      Paint()..color = const Color(0xFF334042),
    );
  }

  void _paintShopfront(Canvas canvas) {
    // Big shop window on the left wall, looking out onto the street.
    final casing = RRect.fromRectAndRadius(
      const Rect.fromLTWH(38, 58, 268, 290),
      const Radius.circular(10),
    );
    canvas.drawRRect(casing, Paint()..color = const Color(0xFF3A484A));
    canvas.drawRRect(
      casing.deflate(7),
      Paint()..color = const Color(0xFF1E282A),
    );
    final glass = RRect.fromRectAndRadius(
      const Rect.fromLTWH(52, 72, 240, 262),
      const Radius.circular(6),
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
    final sun = Offset(236, 168);
    canvas.drawCircle(
      sun,
      42,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFE3A3).withAlpha(140),
            const Color(0xFFFFE3A3).withAlpha(0),
          ],
        ).createShader(Rect.fromCircle(center: sun, radius: 42)),
    );
    canvas.drawCircle(sun, 16, Paint()..color = const Color(0xFFFFF0C2));
    // Rooftops and street.
    canvas.drawPath(
      Path()
        ..moveTo(52, 262)
        ..lineTo(106, 236)
        ..lineTo(140, 256)
        ..lineTo(196, 228)
        ..lineTo(242, 254)
        ..lineTo(292, 238)
        ..lineTo(292, 296)
        ..lineTo(52, 296)
        ..close(),
      Paint()..color = const Color(0xFF4C5E70),
    );
    canvas.drawRect(
      const Rect.fromLTWH(52, 296, 240, 38),
      Paint()..color = const Color(0xFF7C8A91),
    );
    // A parked bike outside the window.
    final bike = Paint()
      ..color = const Color(0xFF2E3A40)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawCircle(const Offset(136, 310), 16, bike);
    canvas.drawCircle(const Offset(196, 310), 16, bike);
    canvas.drawLine(const Offset(136, 310), const Offset(166, 284), bike);
    canvas.drawLine(const Offset(166, 284), const Offset(196, 310), bike);
    canvas.drawLine(const Offset(166, 284), const Offset(182, 284), bike);
    canvas.restore();
    final bar = Paint()..color = const Color(0xFF3A484A);
    canvas.drawRect(const Rect.fromLTWH(168, 72, 6, 262), bar);
    canvas.drawRect(const Rect.fromLTWH(52, 196, 240, 6), bar);
    canvas.drawRRect(
      glass,
      Paint()
        ..color = Colors.white.withAlpha(40)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    // Sill.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(30, 346, 284, 16),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF8A6A4B),
    );

    // Daylight spilling across the hall floor.
    canvas.drawPath(
      Path()
        ..moveTo(52, 360)
        ..lineTo(300, 360)
        ..lineTo(540, 600)
        ..lineTo(120, 600)
        ..close(),
      Paint()..color = const Color(0x16FFE9B8),
    );
  }

  void _paintJobBoard(Canvas canvas) {
    // Wooden job board on the wall behind the waiting chairs.
    const outline = Color(0xFF3A2414);
    final frame = RRect.fromRectAndRadius(
      const Rect.fromLTWH(424, 92, 196, 164),
      const Radius.circular(6),
    );
    canvas.drawRRect(frame, Paint()..color = const Color(0xFF9C6A38));
    canvas.drawRRect(
      frame,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawRect(
      const Rect.fromLTWH(438, 106, 168, 136),
      Paint()..color = const Color(0xFFB9824A),
    );
    // Rope and pinned notes.
    canvas.drawPath(
      Path()
        ..moveTo(522, 78)
        ..quadraticBezierTo(536, 90, 522, 104),
      Paint()
        ..color = const Color(0xFF5E422A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    for (final note in const [
      Rect.fromLTWH(450, 124, 38, 54),
      Rect.fromLTWH(502, 120, 38, 58),
      Rect.fromLTWH(556, 126, 38, 52),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(note, const Radius.circular(3)),
        Paint()..color = const Color(0xFFF4EBD0),
      );
      final ink = Paint()
        ..color = const Color(0xFF8A7A61)
        ..strokeWidth = 2;
      for (var y = note.top + 14; y < note.bottom - 8; y += 9) {
        canvas.drawLine(
          Offset(note.left + 6, y),
          Offset(note.right - 6, y),
          ink,
        );
      }
      canvas.drawCircle(
        Offset(note.center.dx, note.top + 5),
        4,
        Paint()..color = const Color(0xFFC4473A),
      );
    }
    // Small note on the side.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(548, 204, 40, 28),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFF4EBD0),
    );
  }

  void _paintFloor(Canvas canvas) {
    _paintConcreteFloor(
      canvas,
      colors: const [Color(0xFFC4CBCC), Color(0xFF737D7F)],
      stains: const [Offset(470, 576)],
    );
    // Painted customer line in front of the counter.
    final line = Paint()
      ..color = const Color(0xAAE0B93A)
      ..strokeWidth = 6;
    canvas.drawLine(const Offset(704, 548), const Offset(962, 548), line);
    for (final x in const [720.0, 800.0, 880.0, 948.0]) {
      canvas.drawLine(Offset(x, 540), Offset(x, 556), line);
    }
    // Hazard stripe at the service-hall doorway edge.
    for (var i = 0; i < 8; i++) {
      canvas.drawRect(
        Rect.fromLTWH(596 + i * 24.0, 588, 12, 8),
        Paint()
          ..color = i.isEven
              ? const Color(0xFFD8A53A)
              : const Color(0xFF2A2E30),
      );
    }
  }

  void _paintWaitingChairs(Canvas canvas) {
    // Three teal plastic waiting chairs on a metal frame, like the sprite.
    const outline = Color(0xFF1E4A54);
    const metal = Color(0xFF9AA4A6);
    const metalDark = Color(0xFF5E6769);

    // Floor shadow.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(325, 512), width: 520, height: 34),
      Paint()..color = const Color(0x55000000),
    );

    // Curved metal legs at the ends of the row.
    final leg = Paint()
      ..color = metal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round;
    for (final flip in const [1.0, -1.0]) {
      final x = flip > 0 ? 70.0 : 580.0;
      final dir = flip;
      final path = Path()
        ..moveTo(x, 456)
        ..quadraticBezierTo(x + dir * 26, 472, x + dir * 30, 514);
      canvas.drawPath(path, leg);
      canvas.drawPath(
        path,
        Paint()
          ..color = metalDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
    // Support beam under the seats.
    canvas.drawRect(
      const Rect.fromLTWH(78, 458, 494, 12),
      Paint()..color = metalDark,
    );
    canvas.drawRect(
      const Rect.fromLTWH(78, 458, 494, 5),
      Paint()..color = metal,
    );

    const centers = [164.0, 326.0, 488.0];
    for (var i = 0; i < centers.length; i++) {
      final cx = centers[i];
      final base = i == 2 ? const Color(0xFF4A8FB5) : const Color(0xFF3E9AA8);
      final light = i == 2 ? const Color(0xFF9CCBE0) : const Color(0xFF8AD6DE);
      // Metal posts from the backrest to the seat.
      canvas.drawRect(
        Rect.fromLTWH(cx - 44, 386, 10, 44),
        Paint()..color = metal,
      );
      canvas.drawRect(
        Rect.fromLTWH(cx + 34, 386, 10, 44),
        Paint()..color = metal,
      );
      // Backrest.
      final back = RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 68, 290, 136, 106),
        const Radius.circular(22),
      );
      canvas.drawRRect(back, Paint()..color = base);
      canvas.drawRRect(
        back,
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
      canvas.drawRRect(
        back.deflate(8),
        Paint()
          ..color = light.withAlpha(110)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      // Seat.
      final seat = RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 72, 420, 144, 42),
        const Radius.circular(14),
      );
      canvas.drawRRect(seat, Paint()..color = base);
      canvas.drawRRect(
        seat,
        Paint()
          ..color = outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 58, 427, 86, 6),
          const Radius.circular(3),
        ),
        Paint()..color = light.withAlpha(130),
      );
    }
  }

  void _paintCounter(Canvas canvas) {
    // Wooden service counter on the right, with clipboard, bell and monitor.
    const outline = Color(0xFF3A2414);
    const wood = Color(0xFF9C6A38);
    const woodDark = Color(0xFF7A4E26);

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(840, 540), width: 320, height: 36),
      Paint()..color = const Color(0x55000000),
    );
    // Front panels.
    final front = RRect.fromRectAndRadius(
      const Rect.fromLTWH(700, 386, 270, 136),
      const Radius.circular(4),
    );
    canvas.drawRRect(front, Paint()..color = wood);
    canvas.drawRRect(
      front,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    // Plinth.
    canvas.drawRect(
      const Rect.fromLTWH(692, 518, 286, 18),
      Paint()..color = woodDark,
    );
    // Panel insets.
    for (final rect in const [
      Rect.fromLTWH(722, 408, 104, 84),
      Rect.fromLTWH(844, 408, 104, 84),
    ]) {
      canvas.drawRect(
        rect,
        Paint()
          ..color = const Color(0xFF8A5A2E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    }
    // Grey counter top.
    final top = RRect.fromRectAndRadius(
      const Rect.fromLTWH(686, 360, 300, 32),
      const Radius.circular(6),
    );
    canvas.drawRRect(top, Paint()..color = const Color(0xFFB4BABD));
    canvas.drawRRect(
      top,
      Paint()
        ..color = const Color(0xFF6E7679)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawRect(
      const Rect.fromLTWH(692, 368, 288, 10),
      Paint()..color = const Color(0xFF8E979A),
    );

    // Pencil cup.
    final cup = RRect.fromRectAndRadius(
      const Rect.fromLTWH(704, 326, 26, 38),
      const Radius.circular(4),
    );
    canvas.drawRRect(cup, Paint()..color = const Color(0xFFEDE2C8));
    canvas.drawRRect(
      cup,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    for (final c in const [
      [0xFFD9534F, 710.0, 310.0],
      [0xFF4F81B5, 718.0, 306.0],
      [0xFF6FA35B, 726.0, 312.0],
    ]) {
      canvas.drawLine(
        Offset(c[1] as double, c[2] as double),
        Offset(c[1] as double, 332),
        Paint()
          ..color = Color(c[0] as int)
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }

    // Clipboard lying on the counter.
    canvas.save();
    canvas.translate(762, 356);
    canvas.rotate(-0.12);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-42, -12, 84, 28),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF7A4E26),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-34, -7, 68, 22),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFF4EBD0),
    );
    final ink = Paint()
      ..color = const Color(0xFF9A8C74)
      ..strokeWidth = 2;
    for (var y = 0.0; y < 12; y += 5) {
      canvas.drawLine(Offset(-26, y), Offset(24, y), ink);
    }
    canvas.restore();

    // Service bell.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(836, 374), width: 40, height: 12),
      Paint()..color = const Color(0xFF3A3F41),
    );
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(836, 372), width: 34, height: 38),
      math.pi,
      math.pi,
      true,
      Paint()..color = const Color(0xFFE0A93A),
    );
    canvas.drawCircle(
      const Offset(836, 354),
      5,
      Paint()..color = const Color(0xFFF4C25C),
    );

    // Tip jar.
    final jar = RRect.fromRectAndRadius(
      const Rect.fromLTWH(796, 342, 20, 30),
      const Radius.circular(4),
    );
    canvas.drawRRect(jar, Paint()..color = const Color(0x66BFE4E0));
    canvas.drawRRect(
      jar,
      Paint()
        ..color = const Color(0xFF4A6A68)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(802.0 + i * 5, 366),
        3.5,
        Paint()..color = const Color(0xFFE0C05C),
      );
    }

    // Monitor on a wooden stand.
    final screenFrame = RRect.fromRectAndRadius(
      const Rect.fromLTWH(874, 256, 88, 82),
      const Radius.circular(6),
    );
    canvas.drawRRect(screenFrame, Paint()..color = const Color(0xFF8A5A2E));
    canvas.drawRRect(
      screenFrame,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawRect(
      const Rect.fromLTWH(884, 266, 68, 58),
      Paint()..color = const Color(0xFFF4EFE0),
    );
    canvas.drawRect(
      const Rect.fromLTWH(896, 334, 44, 14),
      Paint()..color = const Color(0xFF7A4E26),
    );
    canvas.drawRect(
      const Rect.fromLTWH(884, 344, 68, 14),
      Paint()..color = const Color(0xFF8A5A2E),
    );

    // Wall shelf with the radio, far right.
    canvas.drawRect(
      const Rect.fromLTWH(882, 214, 104, 10),
      Paint()..color = const Color(0xFF7A4E26),
    );
    final radio = RRect.fromRectAndRadius(
      const Rect.fromLTWH(902, 160, 64, 54),
      const Radius.circular(8),
    );
    canvas.drawRRect(radio, Paint()..color = const Color(0xFF7A4E26));
    canvas.drawRRect(
      radio,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawCircle(
      const Offset(934, 188),
      16,
      Paint()..color = const Color(0xFFF4C25C),
    );
    canvas.drawCircle(
      const Offset(934, 188),
      16,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    canvas.drawLine(
      const Offset(934, 188),
      const Offset(942, 178),
      Paint()
        ..color = const Color(0xFF8A5A2E)
        ..strokeWidth = 2.5,
    );
  }

  void _paintFigure(Canvas canvas) {
    _paintSeatedPlayer(
      canvas,
      centerX: 326,
      bottomY: 468,
      breath: breath,
      haloCenter: const Offset(326, 360),
    );
  }

  void _paintLamps(Canvas canvas) {
    _paintShopLamp(canvas, 300, 30, breath);
    _paintShopLamp(canvas, 770, 38, breath);
  }

  void _paintGlows(Canvas canvas) {
    final pulse = 0.8 + 0.2 * math.sin(breath * math.pi);
    _radial(
      canvas,
      const Offset(300, 76),
      210,
      const Color(0xFFFFD98A),
      (26 * pulse).round(),
    );
    _radial(
      canvas,
      const Offset(770, 86),
      190,
      const Color(0xFFFFD98A),
      (22 * pulse).round(),
    );
    _radial(canvas, const Offset(170, 200), 200, const Color(0xFF9DC6E0), 20);
    if (celebrating) {
      _radial(canvas, const Offset(326, 380), 330, const Color(0xFFFFD27A), 46);
    }
  }

  @override
  bool shouldRepaint(_WaitingHallPainter old) =>
      old.ambient != ambient ||
      old.breath != breath ||
      old.celebrating != celebrating;
}
