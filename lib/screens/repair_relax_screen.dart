import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/player/stick_figure.dart';
import '../game/world/interactable.dart' show RelaxSpot;
import 'relax_scene_screen.dart';

/// The repair-shop flavour of [RelaxSceneScreen]: the player takes a break on
/// the workbench or the waiting chair while the workshop hums around them.
/// It uses the same display as the home sofa scene, with the repair shop as
/// the environment.
class RepairShopRelaxScreen extends StatelessWidget {
  const RepairShopRelaxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return RelaxSceneScreen(
      spot: RelaxSpot.repair,
      painterBuilder: (ambient, breath, celebrating) => _RepairShopPainter(
        ambient: ambient,
        breath: breath,
        celebrating: celebrating,
      ),
    );
  }
}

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

class _RepairShopPainter extends CustomPainter {
  _RepairShopPainter({
    required this.ambient,
    required this.breath,
    required this.celebrating,
  });

  /// 0..1, looping slowly: drifts dust and the lamp shimmer.
  final double ambient;

  /// 0..1, looping back and forth: breathing and small sways.
  final double breath;

  final bool celebrating;

  static const double _designW = 1000;
  static const double _designH = 600;

  static final List<_Mote> _motes = () {
    final r = math.Random(23);
    return List.generate(26, (_) {
      return _Mote(
        x: r.nextDouble() * 1000,
        phase: r.nextDouble(),
        speed: 0.3 + r.nextDouble() * 0.7,
        size: 2.0 + r.nextDouble() * 3.2,
        warm: r.nextDouble() < 0.4,
      );
    });
  }();

  @override
  void paint(Canvas canvas, Size size) {
    _paintBackdrop(canvas, size);

    final scale = math.min(size.width / _designW, size.height / _designH);
    final dy = (size.height - _designH * scale) / 2;

    canvas.save();
    canvas.translate(0, dy);
    canvas.scale(scale);

    _paintWall(canvas);
    _paintWindow(canvas);
    _paintPegboard(canvas);
    _paintShelves(canvas);
    _paintBike(canvas);
    _paintTires(canvas);
    _paintCat(canvas);
    _paintLamps(canvas);
    _paintSeat(canvas);
    _paintWorkbench(canvas);
    _paintFigure(canvas);
    _paintGlows(canvas);
    _paintMotes(canvas);
    _paintVignette(canvas);

    canvas.restore();
  }

  void _paintBackdrop(Canvas canvas, Size size) {
    final wall = Rect.fromLTWH(0, 0, size.width, size.height * 0.72);
    canvas.drawRect(
      wall,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF182226), Color(0xFF2E4247), Color(0xFF4A5F63)],
          stops: [0, 0.6, 1],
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
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF4C565B), Color(0xFF1B2023)],
        ).createShader(floor),
    );
  }

  void _paintWall(Canvas canvas) {
    // Corrugated metal panels.
    final panel = Paint()
      ..color = const Color(0x0FFFFFFF)
      ..strokeWidth = 2;
    for (var x = 0.0; x < _designW; x += 46) {
      canvas.drawLine(Offset(x, 0), Offset(x, 430), panel);
    }

    // Teal wainscot along the lower wall.
    canvas.drawRect(
      const Rect.fromLTWH(0, 322, _designW, 106),
      Paint()..color = const Color(0xFF2C4A50),
    );
    canvas.drawRect(
      const Rect.fromLTWH(0, 318, _designW, 6),
      Paint()..color = const Color(0xFF7FA8A0),
    );

    // Hazard tape at the wall base.
    for (var i = 0; i < 28; i++) {
      canvas.drawRect(
        Rect.fromLTWH(i * 40.0, 414, 20, 10),
        Paint()
          ..color = i.isEven
              ? const Color(0xFFD8A53A)
              : const Color(0xFF2A2E30),
      );
    }

    // Concrete floor with tile seams.
    final floor = Rect.fromLTWH(0, 424, _designW, 176);
    canvas.drawRect(
      floor,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF586268), Color(0xFF232A2E)],
        ).createShader(floor),
    );
    final seam = Paint()
      ..color = const Color(0x22000000)
      ..strokeWidth = 2;
    for (var i = 0; i <= 10; i++) {
      final t = i / 10;
      canvas.drawLine(
        Offset(500 + (t - 0.5) * 620, 424),
        Offset(500 + (t - 0.5) * 1400, 600),
        seam,
      );
    }
    for (final y in const [458.0, 502.0, 558.0]) {
      canvas.drawLine(Offset(0, y), Offset(_designW, y), seam);
    }

    // Oil stains on the floor.
    for (final spot in const [
      Offset(660, 552),
      Offset(760, 580),
      Offset(170, 566),
    ]) {
      canvas.drawOval(
        Rect.fromCenter(center: spot, width: 92, height: 24),
        Paint()..color = const Color(0x382A1A10),
      );
    }
  }

  void _paintWindow(Canvas canvas) {
    final casing = RRect.fromRectAndRadius(
      const Rect.fromLTWH(52, 62, 226, 214),
      const Radius.circular(12),
    );
    canvas.drawRRect(casing, Paint()..color = const Color(0xFF3A2E28));
    canvas.drawRRect(
      casing.deflate(6),
      Paint()..color = const Color(0xFF23201C),
    );
    final glass = RRect.fromRectAndRadius(
      const Rect.fromLTWH(62, 72, 206, 194),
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
          stops: [0, 0.55, 1],
        ).createShader(glassRect),
    );
    // Sun over the street.
    final sun = Offset(212, 186);
    canvas.drawCircle(
      sun,
      46,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFE3A3).withAlpha(140),
            const Color(0xFFFFE3A3).withAlpha(0),
          ],
        ).createShader(Rect.fromCircle(center: sun, radius: 46)),
    );
    canvas.drawCircle(sun, 17, Paint()..color = const Color(0xFFFFF0C2));
    // Rooftops across the street.
    canvas.drawPath(
      Path()
        ..moveTo(58, 246)
        ..lineTo(104, 222)
        ..lineTo(132, 242)
        ..lineTo(178, 214)
        ..lineTo(232, 240)
        ..lineTo(272, 224)
        ..lineTo(272, 270)
        ..lineTo(58, 270)
        ..close(),
      Paint()..color = const Color(0xFF4C5E70),
    );
    canvas.restore();
    final bar = Paint()..color = const Color(0xFF3A2E28);
    canvas.drawRect(const Rect.fromLTWH(162, 72, 6, 194), bar);
    canvas.drawRect(const Rect.fromLTWH(62, 164, 206, 6), bar);
    canvas.drawRRect(
      glass,
      Paint()
        ..color = Colors.white.withAlpha(40)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  void _paintPegboard(Canvas canvas) {
    final board = RRect.fromRectAndRadius(
      const Rect.fromLTWH(330, 96, 286, 196),
      const Radius.circular(8),
    );
    canvas.drawRRect(board, Paint()..color = const Color(0xFF6B5A44));
    canvas.drawRRect(
      board,
      Paint()
        ..color = const Color(0xFF3E3326)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    final hole = Paint()..color = const Color(0x33332A1E);
    for (var y = 116.0; y < 284; y += 24) {
      for (var x = 350.0; x < 604; x += 24) {
        canvas.drawCircle(Offset(x, y), 2.2, hole);
      }
    }
    // Wrenches, screwdrivers and a hammer.
    final steel = Paint()..color = const Color(0xFFB9BEC2);
    for (final x in const [382.0, 428.0]) {
      canvas.drawRect(Rect.fromLTWH(x - 3, 128, 6, 78), steel);
      canvas.drawCircle(Offset(x, 122), 12, steel);
      canvas.drawCircle(
        Offset(x, 122),
        5,
        Paint()..color = const Color(0xFF6B5A44),
      );
    }
    for (final x in const [474.0, 502.0]) {
      canvas.drawRect(
        Rect.fromLTWH(x - 4, 132, 8, 34),
        Paint()..color = const Color(0xFFD9534F),
      );
      canvas.drawRect(Rect.fromLTWH(x - 2, 166, 4, 42), steel);
    }
    // Hammer.
    canvas.drawRect(
      const Rect.fromLTWH(556, 130, 8, 82),
      Paint()..color = const Color(0xFF8A6A4B),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(534, 122, 52, 20),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF7D8489),
    );
    // Saw blade.
    canvas.drawPath(
      Path()
        ..moveTo(372, 218)
        ..lineTo(556, 218)
        ..lineTo(542, 250)
        ..lineTo(384, 250)
        ..close(),
      Paint()..color = const Color(0xFFA9B0B5),
    );
    canvas.drawRect(
      const Rect.fromLTWH(548, 210, 44, 22),
      Paint()..color = const Color(0xFFB45F3A),
    );
  }

  void _paintShelves(Canvas canvas) {
    // Steel parts shelf against the back wall.
    final frame = Paint()..color = const Color(0xFF3A4448);
    canvas.drawRect(const Rect.fromLTWH(770, 84, 204, 26), frame);
    canvas.drawRect(const Rect.fromLTWH(770, 84, 14, 268), frame);
    canvas.drawRect(const Rect.fromLTWH(960, 84, 14, 268), frame);
    const bins = [
      Color(0xFFD9534F),
      Color(0xFFE0B45C),
      Color(0xFF5B7FA6),
      Color(0xFF7EBB6E),
      Color(0xFFB96A9A),
      Color(0xFFD9D2C3),
    ];
    for (var shelf = 0; shelf < 3; shelf++) {
      final y = 168.0 + shelf * 82;
      canvas.drawRect(Rect.fromLTWH(770, y, 204, 12), frame);
      for (var i = 0; i < 4; i++) {
        final x = 786.0 + i * 46;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y - 44, 38, 44),
            const Radius.circular(4),
          ),
          Paint()..color = bins[(shelf * 2 + i) % bins.length],
        );
        canvas.drawRect(
          Rect.fromLTWH(x + 5, y - 36, 28, 6),
          Paint()..color = Colors.black.withAlpha(40),
        );
      }
    }
  }

  void _paintBike(Canvas canvas) {
    // Bike on a repair stand, wheels slowly turning.
    const bx = 596.0;
    const by = 470.0;
    final rim = Paint()
      ..color = const Color(0xFF262A2C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10;
    canvas.drawCircle(const Offset(bx - 68, by), 46, rim);
    canvas.drawCircle(const Offset(bx + 68, by), 46, rim);
    final spoke = Paint()
      ..color = const Color(0x66555B60)
      ..strokeWidth = 2;
    for (var i = 0; i < 8; i++) {
      final a = i / 8 * math.pi * 2 + ambient * 0.6;
      canvas.drawLine(
        Offset(bx - 68, by),
        Offset(bx - 68 + math.cos(a) * 42, by + math.sin(a) * 42),
        spoke,
      );
      canvas.drawLine(
        Offset(bx + 68, by),
        Offset(bx + 68 + math.cos(a) * 42, by + math.sin(a) * 42),
        spoke,
      );
    }
    final frame = Paint()
      ..color = const Color(0xFFE06666)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(bx - 68, by)
        ..lineTo(bx - 10, by - 42)
        ..lineTo(bx + 38, by - 42)
        ..lineTo(bx + 68, by)
        ..lineTo(bx + 4, by)
        ..lineTo(bx - 10, by - 42),
      frame,
    );
    canvas.drawLine(
      const Offset(bx + 38, by - 42),
      const Offset(bx + 30, by - 68),
      Paint()
        ..color = const Color(0xFF3A3A3A)
        ..strokeWidth = 5,
    );
    canvas.drawLine(
      const Offset(bx + 30, by - 68),
      const Offset(bx + 58, by - 68),
      Paint()
        ..color = const Color(0xFF3A3A3A)
        ..strokeWidth = 5,
    );
    // Repair stand.
    final stand = Paint()
      ..color = const Color(0xFF555B60)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      const Offset(bx + 4, by),
      const Offset(bx + 4, by + 88),
      stand,
    );
    canvas.drawLine(
      const Offset(bx - 30, by + 88),
      const Offset(bx + 38, by + 88),
      stand,
    );
  }

  void _paintTires(Canvas canvas) {
    for (var i = 0; i < 3; i++) {
      final y = 548.0 + i * 16;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(760, y), width: 112, height: 42),
        Paint()..color = const Color(0xFF1E2224),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(760, y), width: 54, height: 17),
        Paint()..color = const Color(0xFF3A3F42),
      );
    }
  }

  void _paintCat(Canvas canvas) {
    // The shop cat asleep on top of the tire stack.
    final sway = math.sin(breath * math.pi * 2) * 3;
    canvas.drawPath(
      Path()
        ..moveTo(774, 522)
        ..quadraticBezierTo(806, 512 + sway, 820, 528 + sway),
      Paint()
        ..color = const Color(0xFF6E7478)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(750, 522), width: 62, height: 28),
      Paint()..color = const Color(0xFF7D8387),
    );
    final head = const Offset(726, 514);
    canvas.drawCircle(head, 14, Paint()..color = const Color(0xFF7D8387));
    for (final dx in const [-7.0, 7.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(head.dx + dx - 5, head.dy - 8)
          ..lineTo(head.dx + dx, head.dy - 20)
          ..lineTo(head.dx + dx + 5, head.dy - 8)
          ..close(),
        Paint()..color = const Color(0xFF7D8387),
      );
    }
    final face = Paint()
      ..color = const Color(0xFFE8C7A0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: Offset(head.dx - 4, head.dy + 1), radius: 3),
      0.2,
      2.4,
      false,
      face,
    );
    canvas.drawArc(
      Rect.fromCircle(center: Offset(head.dx + 5, head.dy + 1), radius: 3),
      0.2,
      2.4,
      false,
      face,
    );
  }

  void _paintLamps(Canvas canvas) {
    void lamp(double x, double drop) {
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
        Paint()
          ..color = const Color(0xFFFFE9B0).withAlpha((220 * glow).round()),
      );
    }

    lamp(390, 48);
    lamp(596, 40);
  }

  void _paintSeat(Canvas canvas) {
    // The waiting bench the player sits on.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(390, 580), width: 300, height: 40),
      Paint()..color = const Color(0x55000000),
    );
    final steel = Paint()
      ..color = const Color(0xFF3E4A4E)
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    // Legs and brace.
    canvas.drawLine(const Offset(302, 548), const Offset(290, 588), steel);
    canvas.drawLine(const Offset(478, 548), const Offset(490, 588), steel);
    canvas.drawLine(const Offset(306, 566), const Offset(474, 566), steel);
    // Backrest supports.
    canvas.drawLine(const Offset(310, 412), const Offset(310, 532), steel);
    canvas.drawLine(const Offset(470, 412), const Offset(470, 532), steel);

    const plastic = Color(0xFF4A7C8C);
    const plasticDark = Color(0xFF315863);
    const plasticLight = Color(0xFF6FA3B3);
    for (final y in const [416.0, 450.0, 484.0]) {
      final back = RRect.fromRectAndRadius(
        Rect.fromLTWH(288, y, 204, 24),
        const Radius.circular(9),
      );
      canvas.drawRRect(back, Paint()..color = plastic);
      canvas.drawRRect(
        back,
        Paint()
          ..color = plasticDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      canvas.drawRect(
        Rect.fromLTWH(296, y + 4, 188, 4),
        Paint()..color = plasticLight.withAlpha(120),
      );
    }
    final seat = RRect.fromRectAndRadius(
      const Rect.fromLTWH(268, 520, 244, 28),
      const Radius.circular(10),
    );
    canvas.drawRRect(seat, Paint()..color = plastic);
    canvas.drawRRect(
      seat,
      Paint()
        ..color = plasticDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    canvas.drawRect(
      const Rect.fromLTWH(280, 526, 220, 4),
      Paint()..color = plasticLight.withAlpha(130),
    );
  }

  void _paintWorkbench(Canvas canvas) {
    // Rolling tool chest by the left wall.
    final chest = RRect.fromRectAndRadius(
      const Rect.fromLTWH(40, 516, 190, 72),
      const Radius.circular(6),
    );
    canvas.drawRRect(chest, Paint()..color = const Color(0xFFB4432F));
    canvas.drawRRect(
      chest,
      Paint()
        ..color = const Color(0xFF6E261A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    final drawer = Paint()
      ..color = const Color(0xFF7A2E20)
      ..strokeWidth = 2;
    for (final y in const [542.0, 566.0]) {
      canvas.drawLine(Offset(50, y), Offset(220, y), drawer);
    }
    final handle = Paint()
      ..color = const Color(0xFFD9D2C3)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (final y in const [529.0, 553.0, 577.0]) {
      canvas.drawLine(Offset(96, y), Offset(174, y), handle);
    }
    // Wheels.
    for (final x in const [58.0, 212.0]) {
      canvas.drawCircle(
        Offset(x, 592),
        8,
        Paint()..color = const Color(0xFF1C2022),
      );
    }
    // Toolbox on top.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(150, 484, 64, 32),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFFD8A53A),
    );
    canvas.drawLine(
      const Offset(170, 484),
      const Offset(194, 484),
      Paint()
        ..color = const Color(0xFF3A3A3A)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
  }

  void _paintFigure(Canvas canvas) {
    // Warm halo so the chibi character reads against the dark shop.
    canvas.drawCircle(
      const Offset(390, 420),
      128,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                const Color(0xFFFFE3B0).withAlpha(30),
                const Color(0xFFFFE3B0).withAlpha(0),
              ],
            ).createShader(
              Rect.fromCircle(center: const Offset(390, 420), radius: 128),
            ),
    );

    // The same chibi character as the town player, seated on the seat.
    const figureW = 150.0;
    const figureH = 240.0;
    canvas.save();
    canvas.translate(390 - figureW / 2, 568 - figureH);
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

  void _paintGlows(Canvas canvas) {
    final pulse = 0.8 + 0.2 * math.sin(breath * math.pi);
    _radial(
      canvas,
      const Offset(390, 104),
      200,
      const Color(0xFFFFD98A),
      (26 * pulse).round(),
    );
    _radial(
      canvas,
      const Offset(596, 96),
      185,
      const Color(0xFFFFD98A),
      (22 * pulse).round(),
    );
    _radial(canvas, const Offset(160, 160), 170, const Color(0xFF9DC6E0), 16);
    if (celebrating) {
      _radial(canvas, const Offset(390, 420), 330, const Color(0xFFFFD27A), 46);
    }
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

  void _paintMotes(Canvas canvas) {
    for (final mote in _motes) {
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

  @override
  bool shouldRepaint(_RepairShopPainter old) =>
      old.ambient != ambient ||
      old.breath != breath ||
      old.celebrating != celebrating;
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
