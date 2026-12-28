import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// Canopy pattern of a townsperson's umbrella.
enum UmbrellaStyle { solid, striped, polka, twoTone, clear }

/// One umbrella design: canopy colours, pattern and size. Made once per
/// townsperson from their random seed so the crowd has a varied but stable
/// look in both the top-down view and the first-person view.
class UmbrellaDesign {
  final UmbrellaStyle style;
  final Color color;
  final Color accent;
  final Color shaft;
  final double size;

  const UmbrellaDesign({
    required this.style,
    required this.color,
    required this.accent,
    this.shaft = const Color(0xFF3A3238),
    this.size = 1.0,
  });

  /// Colour pairs: main canopy colour then the accent colour.
  static const List<(Color, Color)> _palettes = [
    (Color(0xFFD64541), Color(0xFFF7E7CE)),
    (Color(0xFF2E4A7D), Color(0xFF9CC3E6)),
    (Color(0xFFF2B632), Color(0xFFFFFFFF)),
    (Color(0xFF2A9D8F), Color(0xFFE9F5DB)),
    (Color(0xFF7B4B94), Color(0xFFE0C3FC)),
    (Color(0xFFE76F8A), Color(0xFFFFF0F3)),
    (Color(0xFF4E8F3A), Color(0xFFE6F4D7)),
    (Color(0xFFE07A2F), Color(0xFFFFE8CC)),
    (Color(0xFF3B6EA5), Color(0xFFFFD166)),
    (Color(0xFF2B2D42), Color(0xFFB8C1EC)),
    (Color(0xFFF4F1EA), Color(0xFF8DB9D6)),
  ];

  /// How often each style shows up in the crowd, relative to the others.
  static const List<UmbrellaStyle> _styles = [
    UmbrellaStyle.solid,
    UmbrellaStyle.striped,
    UmbrellaStyle.twoTone,
    UmbrellaStyle.polka,
    UmbrellaStyle.clear,
    UmbrellaStyle.striped,
    UmbrellaStyle.solid,
  ];

  /// Deterministic variety from [seed]: different colours, patterns and
  /// slightly different canopy sizes for every townsperson.
  factory UmbrellaDesign.fromSeed(int seed) {
    final r = math.Random(seed & 0x7fffffff);
    final style = _styles[r.nextInt(_styles.length)];
    final (main, accent) = _palettes[r.nextInt(_palettes.length)];
    final size = 0.92 + r.nextDouble() * 0.26;
    Color shaft;
    switch (style) {
      case UmbrellaStyle.clear:
        // Transparent dome with a white rim and coloured ribs.
        shaft = const Color(0xFFE9EEF2);
        break;
      case UmbrellaStyle.solid:
        shaft = const Color(0xFF3A3238);
        break;
      case UmbrellaStyle.striped:
        shaft = Color.lerp(accent, const Color(0xFF232323), 0.55)!;
        break;
      default:
        shaft = Color.lerp(main, const Color(0xFF1F1A17), 0.6)!;
    }
    return UmbrellaDesign(
      style: style,
      color: main,
      accent: accent,
      shaft: shaft,
      size: size,
    );
  }

  Color get _shade => Color.lerp(color, const Color(0xFF000000), 0.22)!;

  Color get _light => Color.lerp(color, const Color(0xFFFFFFFF), 0.26)!;
}

/// Paints an umbrella held over a stick figure, in the same local space as
/// `drawStickFigure` (`[width]` x `[height]`, top-left origin, 96-unit tall
/// figure). [open] is 0 (stowed) to 1 (fully open); [tilt] leans the canopy
/// sideways (-1..1); [sway] adds a small wind bob.
///
/// The front arm of the figure is posed by `drawStickFigure(umbrella: ...)`
/// to meet the handle drawn here at the same spot.
void paintUmbrella(
  Canvas canvas, {
  required double width,
  required double height,
  required UmbrellaDesign design,
  required double open,
  double tilt = 0,
  double sway = 0,
}) {
  final o = open.clamp(0.0, 1.0).toDouble();
  if (o <= 0.02) return;
  final s = height / 96;
  final cx = width / 2 + tilt * 7.0 * s;
  final hand = Offset(width / 2 + 4.8 * s + tilt * 1.2 * s, 52.0 * s);
  final topY = 1.6 * s + sway * 1.4 * s;

  canvas.save();
  // ---- Folded umbrella while it opens or closes ---------------------------
  final unfurl = ((o - 0.22) / 0.78).clamp(0.0, 1.0).toDouble();
  final folded = 1 - unfurl;
  if (folded > 0.02) {
    final reach = 30.0 * s * (0.55 + 0.45 * folded);
    final tip = hand + Offset(tilt * 2.5 * s + sway * 1.5 * s, -reach);
    final body = Path()
      ..moveTo(hand.dx, hand.dy)
      ..lineTo(tip.dx - 2.2 * s * folded, tip.dy)
      ..quadraticBezierTo(tip.dx, tip.dy - 1.6 * s, tip.dx + 2.2 * s * folded, tip.dy)
      ..lineTo(hand.dx + 1.0 * s, hand.dy)
      ..close();
    canvas.drawPath(body, Paint()..color = design._shade);
    // Folded canopy folds.
    for (var i = 0; i < 2; i++) {
      final t = 0.36 + i * 0.28;
      final p = Offset.lerp(hand, tip, t)!;
      canvas.drawLine(
        p + Offset(-2.4 * s * folded, 0),
        p + Offset(2.4 * s * folded, 0),
        Paint()
          ..color = const Color(0x551A1418)
          ..strokeWidth = 0.7 * s
          ..strokeCap = StrokeCap.round,
      );
    }
    // Hook handle under the hand.
    canvas.drawLine(
      hand + Offset(0, -1.5 * s),
      hand + Offset(0, 4.6 * s),
      Paint()
        ..color = const Color(0xFF2D2A2E)
        ..strokeWidth = 1.5 * s
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      Rect.fromCircle(center: hand + Offset(2.0 * s, 4.8 * s), radius: 2.1 * s),
      math.pi * 0.55,
      math.pi * 1.15,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0xFF2D2A2E)
        ..strokeWidth = 1.4 * s
        ..strokeCap = StrokeCap.round,
    );
  }

  if (unfurl > 0.04) {
    // Medium canopy: about 1.4x the figure's shoulder width so it reads as
    // a real umbrella from both the top view and the first-person view.
    final rxFull = 27.0 * s * design.size;
    final rx = rxFull * (0.18 + 0.82 * unfurl);
    final ry = rx * 0.56;
    final rimY = topY + ry;
    final apex = Offset(cx, topY);
    const panels = 6;
    final rim = <Offset>[];
    for (var i = 0; i <= panels; i++) {
      final a = math.pi - i * math.pi / panels;
      final px = cx + rx * math.cos(a);
      final py = rimY + rx * 0.14 * math.sin(a);
      rim.add(Offset(px, py));
    }

    // Shaft from the hub down to the hand.
    canvas.drawLine(
      Offset(cx, topY + ry * 0.35),
      hand,
      Paint()
        ..color = design.shaft
        ..strokeWidth = 1.5 * s
        ..strokeCap = StrokeCap.round,
    );
    // Finial on top.
    canvas.drawLine(
      apex + Offset(0, -0.4 * s),
      apex + Offset(0, -3.6 * s),
      Paint()
        ..color = design.shaft
        ..strokeWidth = 1.4 * s
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(apex + Offset(0, -4.0 * s), 1.2 * s, Paint()..color = design.accent);

    // Canopy outline: dome above, scalloped edge below.
    final outline = Path()
      ..moveTo(rim.first.dx, rim.first.dy)
      ..cubicTo(
        cx - rx * 0.66,
        topY + ry * 0.16,
        cx - rx * 0.36,
        topY,
        cx,
        topY,
      )
      ..cubicTo(
        cx + rx * 0.36,
        topY,
        cx + rx * 0.66,
        topY + ry * 0.16,
        rim.last.dx,
        rim.last.dy,
      );
    for (var i = panels; i >= 1; i--) {
      final a = rim[i];
      final b = rim[i - 1];
      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2 + rx * 0.085);
      outline.quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy);
    }
    outline.close();

    final clear = design.style == UmbrellaStyle.clear;
    final baseColor = clear
        ? design.color.withValues(alpha: 0.34)
        : design.color;

    canvas.save();
    canvas.clipPath(outline);
    // Base fill, shaded from the lit top to the shadowed rim.
    canvas.drawPath(
      outline,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            clear ? design.accent.withValues(alpha: 0.45) : design._light,
            baseColor,
            design._shade,
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(Rect.fromLTWH(cx - rx, topY, rx * 2, ry + rx * 0.3)),
    );

    // Pattern panels / stripes / dots.
    if (design.style == UmbrellaStyle.striped ||
        design.style == UmbrellaStyle.twoTone ||
        clear) {
      final strong = design.style == UmbrellaStyle.striped || clear;
      for (var i = 0; i < panels; i++) {
        if (design.style == UmbrellaStyle.twoTone && i.isEven) continue;
        if (strong && i.isOdd) continue;
        final a = rim[i];
        final b = rim[i + 1];
        final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2 + rx * 0.085);
        final panel = Path()
          ..moveTo(apex.dx, apex.dy)
          ..lineTo(a.dx, a.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy)
          ..close();
        final panelColor = clear
            ? design.accent.withValues(alpha: i.isEven ? 0.4 : 0.16)
            : design.accent.withValues(alpha: 0.92);
        canvas.drawPath(panel, Paint()..color = panelColor);
      }
      if (clear) {
        // Clear plastic gleam: soft diagonal bands across the dome.
        for (var i = 0; i < 2; i++) {
          final x = cx - rx * 0.5 + i * rx * 0.62;
          canvas.drawPath(
            Path()
              ..moveTo(x, rimY + 4 * s)
              ..lineTo(x + rx * 0.32, topY - 2 * s),
            Paint()
              ..color = const Color(0x66FFFFFF)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.4 * s
              ..strokeCap = StrokeCap.round,
          );
        }
      }
    } else if (design.style == UmbrellaStyle.polka) {
      for (var i = 0; i < 9; i++) {
        final px = cx + rx * (-0.62 + 0.31 * (i % 3)) + (i ~/ 3) * rx * 0.16;
        final py = topY + ry * (0.34 + 0.26 * (i ~/ 3));
        canvas.drawCircle(
          Offset(px, py),
          rx * 0.075,
          Paint()..color = design.accent.withValues(alpha: 0.9),
        );
      }
    }

    // Dark underside near the rim and ribs from the hub to every rim point.
    final rimGrad = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        const Color(0x00000000),
        const Color(0x331A1418).withValues(alpha: clear ? 0.10 : 0.22),
      ],
    ).createShader(Rect.fromLTWH(cx - rx, topY, rx * 2, ry + rx * 0.3));
    canvas.drawRect(Rect.fromLTWH(cx - rx, topY, rx * 2, ry + rx * 0.3), Paint()..shader = rimGrad);

    final ribPaint = Paint()
      ..color = (clear ? const Color(0xFFF2F6F8) : design._shade).withValues(
        alpha: clear ? 0.8 : 0.5,
      )
      ..strokeWidth = 0.8 * s
      ..strokeCap = StrokeCap.round;
    for (var i = 1; i < panels; i++) {
      canvas.drawLine(apex, rim[i], ribPaint);
    }
    // Light from the upper left: a soft gloss on the dome shoulder.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - rx * 0.34, topY + ry * 0.42),
        width: rx * 0.62,
        height: ry * 0.42,
      ),
      Paint()..color = const Color(0x40FFFFFF),
    );
    canvas.restore();

    // Ink outline so the canopy reads clearly in both views.
    canvas.drawPath(
      outline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.9 * s, 0.6)
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xB3261F1B),
    );
    // Rim edge trim (piping) along the scalloped edge.
    final trim = Path()..moveTo(rim.last.dx, rim.last.dy);
    for (var i = panels; i >= 1; i--) {
      final a = rim[i];
      final b = rim[i - 1];
      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2 + rx * 0.085);
      trim.quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy);
    }
    canvas.drawPath(
      trim,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7 * s
        ..strokeCap = StrokeCap.round
        ..color = (clear ? design.accent : design._shade).withValues(alpha: 0.85),
    );
    // Held grip: fingers around the shaft at the hand.
    canvas.drawLine(
      hand + Offset(0, -1.4 * s),
      hand + Offset(0, 4.4 * s),
      Paint()
        ..color = const Color(0xFF2D2A2E)
        ..strokeWidth = 1.5 * s
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      Rect.fromCircle(center: hand + Offset(2.0 * s, 4.6 * s), radius: 2.1 * s),
      math.pi * 0.55,
      math.pi * 1.15,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0xFF2D2A2E)
        ..strokeWidth = 1.4 * s
        ..strokeCap = StrokeCap.round,
    );
  }
  canvas.restore();
}
