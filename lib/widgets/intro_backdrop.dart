import 'dart:ui';

import 'package:flutter/material.dart';

/// Full-screen environment backdrop for the intro screen.
///
/// It paints a morning street from the LifeTrail town using the same palette
/// as the game (morning sky, grass, asphalt, sidewalks, and the building
/// colours from the town map), adds real [tree.png] foreground trees, a soft
/// depth-of-field blur, and dark green readability overlays so the header,
/// Continue button, and legal links always stay easy to read.
class IntroBackdrop extends StatelessWidget {
  const IntroBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 1.8, sigmaY: 1.8),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const CustomPaint(painter: _TownStreetPainter()),
                Positioned(
                  left: -36,
                  bottom: -46,
                  width: 220,
                  child: Opacity(
                    opacity: 0.92,
                    child: Image.asset(
                      'assets/images/tree.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                Positioned(
                  right: -28,
                  bottom: -38,
                  width: 190,
                  child: Opacity(
                    opacity: 0.86,
                    child: Image.asset(
                      'assets/images/tree.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Top and bottom darkening: keeps the header card, Continue button,
        // and legal links above a calm, readable background.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x8C102A20),
                Color(0x4D1A3B2D),
                Color(0x4D143025),
                Color(0xBF0B1F17),
              ],
              stops: [0.0, 0.34, 0.58, 1.0],
            ),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.05),
              radius: 0.95,
              colors: [Colors.transparent, Color(0x66000000)],
            ),
          ),
        ),
      ],
    );
  }
}

/// Paints the town street in a fixed 800x360 design space, scaled to cover the
/// screen so every aspect ratio shows a full scene without stretching.
class _TownStreetPainter extends CustomPainter {
  const _TownStreetPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const designW = 800.0;
    const designH = 360.0;
    final scale = (size.width / designW) > (size.height / designH)
        ? size.width / designW
        : size.height / designH;
    final dx = (size.width - designW * scale) / 2;
    final dy = (size.height - designH * scale) / 2;
    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale);

    _paintSky(canvas);
    _paintHills(canvas);
    _paintGround(canvas);
    _paintRoad(canvas);
    _paintBuildings(canvas);
    _paintLamps(canvas);
    _paintVehicles(canvas);

    canvas.restore();
  }

  void _paintSky(Canvas canvas) {
    const horizon = 200.0;
    final sky = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF5F9BE0), Color(0xFF9CC9F0), Color(0xFFFFE6C6)],
        stops: [0.0, 0.55, 1.0],
      ).createShader(const Rect.fromLTWH(0, 0, 800, horizon));
    canvas.drawRect(const Rect.fromLTWH(0, 0, 800, horizon), sky);

    // Warm morning sun with a soft halo.
    final sunCenter = const Offset(676, 58);
    final halo = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0x99FFF1C9), Color(0x00FFF1C9)],
      ).createShader(Rect.fromCircle(center: sunCenter, radius: 110));
    canvas.drawCircle(sunCenter, 110, halo);
    canvas.drawCircle(sunCenter, 24, Paint()..color = const Color(0xFFFFF6DA));

    // Soft clouds.
    final cloud = Paint()..color = Colors.white.withValues(alpha: 0.72);
    void puff(double x, double y, double w) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: w, height: w * 0.28),
        cloud,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x - w * 0.18, y - w * 0.08),
          width: w * 0.5,
          height: w * 0.24,
        ),
        cloud,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x + w * 0.2, y - w * 0.05),
          width: w * 0.42,
          height: w * 0.22,
        ),
        cloud,
      );
    }

    puff(120, 58, 130);
    puff(360, 36, 100);
    puff(560, 82, 90);
    puff(240, 110, 70);
  }

  void _paintHills(Canvas canvas) {
    final farHill = Paint()..color = const Color(0xFF93BC93);
    final hillPath = Path()
      ..moveTo(0, 200)
      ..quadraticBezierTo(90, 168, 190, 196)
      ..quadraticBezierTo(300, 158, 420, 194)
      ..quadraticBezierTo(540, 164, 660, 196)
      ..quadraticBezierTo(730, 176, 800, 192)
      ..lineTo(800, 214)
      ..lineTo(0, 214)
      ..close();
    canvas.drawPath(hillPath, farHill);

    // Distant tree crowns along the horizon.
    final dark = Paint()..color = const Color(0xFF6A9C6B);
    for (var i = 0; i < 26; i++) {
      final x = 12.0 + i * 31.5;
      final r = 11.0 + (i % 3) * 3.0;
      canvas.drawCircle(Offset(x, 198 - (i % 2) * 3), r, dark);
    }
  }

  void _paintGround(Canvas canvas) {
    final ground = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFCFE0B5), Color(0xFFA9C58B), Color(0xFF7D9D62)],
      ).createShader(const Rect.fromLTWH(0, 200, 800, 160));
    canvas.drawRect(const Rect.fromLTWH(0, 200, 800, 160), ground);
  }

  void _paintRoad(Canvas canvas) {
    // Sidewalk behind the road (far curb).
    canvas.drawRect(
      const Rect.fromLTWH(0, 212, 800, 14),
      Paint()..color = const Color(0xFFC9C4B8),
    );
    canvas.drawRect(
      const Rect.fromLTWH(0, 226, 800, 80),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF525252), Color(0xFF3F3F3F)],
        ).createShader(const Rect.fromLTWH(0, 226, 800, 80)),
    );
    // Near curb + sidewalk + a strip of grass at the bottom.
    canvas.drawRect(
      const Rect.fromLTWH(0, 306, 800, 12),
      Paint()..color = const Color(0xFFC9C4B8),
    );
    canvas.drawRect(
      const Rect.fromLTWH(0, 306, 800, 2),
      Paint()..color = const Color(0xFFA8A296),
    );

    // Lane markings.
    final dash = Paint()..color = const Color(0xFFF0E4AE);
    for (var x = 14.0; x < 800; x += 58) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 264.5, 32, 3.5),
          const Radius.circular(2),
        ),
        dash,
      );
    }
    canvas.drawRect(
      const Rect.fromLTWH(0, 231, 800, 1.6),
      Paint()..color = const Color(0x55FFFFFF),
    );
    canvas.drawRect(
      const Rect.fromLTWH(0, 299, 800, 1.6),
      Paint()..color = const Color(0x55FFFFFF),
    );
  }

  void _paintBuildings(Canvas canvas) {
    const baseY = 212.0;
    final buildings = <_Building>[
      const _Building(18, 132, 92, Color(0xFFE6B8AF), Color(0xFFB45F06),
          roof: _Roof.gable, sign: Color(0xFF8B3A3A)),
      const _Building(158, 124, 104, Color(0xFFFFD966), Color(0xFFC68A18),
          roof: _Roof.flat, awningA: Color(0xFFB45F06), awningB: Color(0xFFF3E4B5)),
      const _Building(290, 142, 112, Color(0xFF6FA8DC), Color(0xFF2E5E99),
          roof: _Roof.flat, awningA: Color(0xFF2E5E99), awningB: Color(0xFFEAF3FC)),
      const _Building(440, 104, 96, Color(0xFFD9D2E9), Color(0xFF7C6AA6),
          roof: _Roof.steeple),
      const _Building(552, 120, 90, Color(0xFF6AA84F), Color(0xFF3B6B2C),
          roof: _Roof.flat, awningA: Color(0xFF33691E), awningB: Color(0xFFE8F5E9)),
      const _Building(680, 104, 98, Color(0xFFB7C9E2), Color(0xFF4E6A8F),
          roof: _Roof.gable, sign: Color(0xFF3A567C)),
    ];
    for (final b in buildings) {
      _paintBuilding(canvas, b, baseY);
    }
  }

  void _paintBuilding(Canvas canvas, _Building b, double baseY) {
    final left = b.x;
    final right = b.x + b.w;
    final top = baseY - b.h;

    // Wall with gentle vertical shading.
    final wallRect = Rect.fromLTWH(left, top, b.w, b.h);
    canvas.drawRect(
      wallRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(b.wall, Colors.white, 0.12)!,
            b.wall,
            Color.lerp(b.wall, Colors.black, 0.12)!,
          ],
        ).createShader(wallRect),
    );
    // Trim.
    canvas.drawRect(
      Rect.fromLTWH(left, top, b.w, 4),
      Paint()..color = b.trim.withValues(alpha: 0.85),
    );
    canvas.drawRect(
      Rect.fromLTWH(left, baseY - 4, b.w, 4),
      Paint()..color = b.trim.withValues(alpha: 0.6),
    );

    // Roof.
    if (b.roof == _Roof.gable) {
      final roof = Path()
        ..moveTo(left - 6, top)
        ..lineTo(left + b.w * 0.5, top - 24)
        ..lineTo(right + 6, top)
        ..close();
      canvas.drawPath(roof, Paint()..color = b.trim);
    } else if (b.roof == _Roof.steeple) {
      canvas.drawRect(
        Rect.fromLTWH(left + b.w * 0.38, top - 42, 28, 42),
        Paint()..color = Color.lerp(b.wall, Colors.white, 0.25)!,
      );
      final spire = Path()
        ..moveTo(left + b.w * 0.38 - 4, top - 42)
        ..lineTo(left + b.w * 0.38 + 14, top - 72)
        ..lineTo(left + b.w * 0.38 + 32, top - 42)
        ..close();
      canvas.drawPath(spire, Paint()..color = b.trim);
      canvas.drawCircle(
        Offset(left + b.w * 0.38 + 14, top - 22),
        4,
        Paint()..color = const Color(0xFFFFF1C9),
      );
    } else {
      // Flat roof with a parapet band.
      canvas.drawRect(
        Rect.fromLTWH(left - 3, top - 6, b.w + 6, 8),
        Paint()..color = b.trim,
      );
    }

    // Windows.
    final windowPaint = Paint()..color = const Color(0xFFD8ECF8);
    final framePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final cols = b.w > 120 ? 3 : 2;
    final winW = 17.0;
    final gap = (b.w - cols * winW) / (cols + 1);
    final rows = b.h > 100 ? 2 : 1;
    for (var r = 0; r < rows; r++) {
      final wy = top + 18 + r * 28;
      for (var c = 0; c < cols; c++) {
        final wx = left + gap + c * (winW + gap);
        final rect = Rect.fromLTWH(wx, wy, winW, 19);
        canvas.drawRect(rect, windowPaint);
        canvas.drawRect(rect, framePaint);
        canvas.drawLine(
          Offset(wx + winW / 2, wy),
          Offset(wx + winW / 2, wy + 19),
          framePaint..strokeWidth = 1.0,
        );
      }
    }

    // Awning for shops.
    if (b.awningA != null) {
      const stripes = 8;
      final sw = b.w / stripes;
      for (var i = 0; i < stripes; i++) {
        canvas.drawRect(
          Rect.fromLTWH(
            left + i * sw,
            baseY - 26,
            sw,
            12,
          ),
          Paint()..color = i.isEven ? b.awningA! : b.awningB!,
        );
      }
      canvas.drawRect(
        Rect.fromLTWH(left, baseY - 14, b.w, 2),
        Paint()..color = Colors.black.withValues(alpha: 0.16),
      );
    }

    // Door.
    final doorRect = Rect.fromLTWH(left + b.w * 0.5 - 11, baseY - 34, 22, 34);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        doorRect,
        topLeft: const Radius.circular(8),
        topRight: const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF5B3A25),
    );
    canvas.drawCircle(
      Offset(doorRect.right - 5, doorRect.center.dy + 2),
      1.7,
      Paint()..color = const Color(0xFFFFD966),
    );

    // Hanging sign for labelled shops.
    if (b.sign != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left + b.w * 0.5 - 22, top + 8, 44, 11),
          const Radius.circular(3),
        ),
        Paint()..color = b.sign!,
      );
    }
  }

  void _paintLamps(Canvas canvas) {
    void lamp(double x) {
      final pole = Paint()
        ..color = const Color(0xFF3A3F3B)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(x, 212), Offset(x, 96), pole);
      canvas.drawLine(Offset(x, 96), Offset(x + 14, 92), pole..strokeWidth = 2.4);
      final glow = Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xAAFFE7A8), Color(0x00FFE7A8)],
        ).createShader(Rect.fromCircle(center: Offset(x + 16, 94), radius: 26));
      canvas.drawCircle(Offset(x + 16, 94), 26, glow);
      canvas.drawCircle(
        Offset(x + 16, 94),
        5.5,
        Paint()..color = const Color(0xFFFFF1C4),
      );
    }

    lamp(54);
    lamp(744);
  }

  void _paintVehicles(Canvas canvas) {
    void car(
      double x,
      double y,
      Color body,
      double length,
      double height, {
      bool taxi = false,
    }) {
      final rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, length, height),
        const Radius.circular(9),
      );
      canvas.drawRRect(rrect, Paint()..color = body);
      // Cabin.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x + length * 0.2, y - height * 0.42, length * 0.56, height * 0.55),
          const Radius.circular(7),
        ),
        Paint()..color = Color.lerp(body, Colors.black, 0.12)!,
      );
      // Windows.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x + length * 0.24, y - height * 0.34, length * 0.20, height * 0.32),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFFBFE2F5),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x + length * 0.49, y - height * 0.34, length * 0.22, height * 0.32),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFFBFE2F5),
      );
      if (taxi) {
        canvas.drawRect(
          Rect.fromLTWH(x + length * 0.42, y - height * 0.62, length * 0.14, 6),
          Paint()..color = const Color(0xFFFFF1C4),
        );
      }
      // Wheels.
      final wheel = Paint()..color = const Color(0xFF1F2326);
      final hub = Paint()..color = const Color(0xFFB8BEC2);
      for (final wx in [x + length * 0.22, x + length * 0.78]) {
        canvas.drawCircle(Offset(wx, y + height), height * 0.34, wheel);
        canvas.drawCircle(Offset(wx, y + height), height * 0.15, hub);
      }
    }

    car(70, 254, const Color(0xFFC0392B), 104, 20);
    car(612, 258, const Color(0xFFF2C230), 112, 22, taxi: true);
    car(400, 248, const Color(0xFF4A7FB5), 96, 19);
  }

  @override
  bool shouldRepaint(covariant _TownStreetPainter oldDelegate) => false;
}

enum _Roof { flat, gable, steeple }

class _Building {
  final double x;
  final double w;
  final double h;
  final Color wall;
  final Color trim;
  final _Roof roof;
  final Color? awningA;
  final Color? awningB;
  final Color? sign;

  const _Building(
    this.x,
    this.w,
    this.h,
    this.wall,
    this.trim, {
    this.roof = _Roof.flat,
    this.awningA,
    this.awningB,
    this.sign,
  });
}
