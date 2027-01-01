import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../game/systems/transport_system.dart';
import '../game/world/mini_map_scene.dart';

/// Small map of wherever the player currently is: the town with every
/// building, or the room of the building they walked into.
///
/// Listens to the game's position notifier, so the "you are here" dot stays
/// in sync with the character without rebuilding the rest of the HUD.
class MiniMap extends StatelessWidget {
  final ValueListenable<Vector2> position;
  final ValueListenable<MiniMapScene> scene;

  /// Facing direction: 0 = north/up, +pi/2 = east/right. When set, the map
  /// draws a view cone and arrow showing where the player faces.
  final ValueListenable<double>? heading;

  /// Active ride route line to the destination, if the player is riding.
  final ValueListenable<RideMapGuide?>? rideGuide;
  final double width;

  /// Cap for the painted map height. The default matches the town's own
  /// shape at the default width, so the map fills the panel instead of
  /// sitting in a letterbox. The HUD passes a smaller cap on short screens.
  final double mapHeightMax;

  /// When true, building names use their full text instead of initials.
  /// The full-screen map turns this on so every name is readable.
  final bool fullLabels;

  const MiniMap({
    super.key,
    required this.position,
    required this.scene,
    this.heading,
    this.rideGuide,
    this.width = 168,
    this.mapHeightMax = 178,
    this.fullLabels = false,
  });

  @override
  Widget build(BuildContext context) {
    final headingListenable = heading;
    final guideListenable = rideGuide;
    final listenables = <Listenable>[
      position,
      ?headingListenable,
      ?guideListenable,
    ];
    final Listenable positionAndHeading = listenables.length == 1
        ? listenables.first
        : Listenable.merge(listenables);
    return ValueListenableBuilder<MiniMapScene>(
      valueListenable: scene,
      builder: (context, sceneValue, _) {
        // Size the painted map from the panel's inner width, so the map
        // fills the panel edge to edge and leaves no empty sides.
        final innerWidth = width - 14;
        final mapHeight = (innerWidth * sceneValue.height / sceneValue.width)
            .clamp(64.0, mapHeightMax);
        return ListenableBuilder(
          listenable: positionAndHeading,
          builder: (context, _) => Container(
            width: width,
            padding: const EdgeInsets.fromLTRB(7, 6, 7, 7),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xCC38364F), Color(0xCC1D1C2C)],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0x40FFFFFF)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.my_location,
                      size: 12,
                      color: Color(0xFFFFD966),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        sceneValue.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Icon(
                      Icons.zoom_out_map,
                      size: 12,
                      color: Colors.white54,
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                SizedBox(
                  height: mapHeight,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: CustomPaint(
                      painter: MiniMapPainter(
                        scene: sceneValue,
                        position: position.value,
                        heading: headingListenable?.value,
                        rideGuide: guideListenable?.value,
                        fullLabels: fullLabels,
                      ),
                      size: Size(width - 14, mapHeight),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class MiniMapPainter extends CustomPainter {
  final MiniMapScene scene;
  final Vector2 position;
  final double? heading;
  final RideMapGuide? rideGuide;
  final bool fullLabels;

  MiniMapPainter({
    required this.scene,
    required this.position,
    this.heading,
    this.rideGuide,
    this.fullLabels = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(
      size.width / scene.width,
      size.height / scene.height,
    );
    final dx = (size.width - scene.width * scale) / 2;
    final dy = (size.height - scene.height * scale) / 2;

    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale);

    canvas.drawRect(
      Rect.fromLTWH(0, 0, scene.width, scene.height),
      Paint()..color = scene.background,
    );

    for (final block in scene.blocks) {
      if (block.circleRadius != null) {
        final paint = Paint()..color = block.color;
        if (block.ringWidth != null) {
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = block.ringWidth!;
        }
        canvas.drawCircle(block.rect.center, block.circleRadius!, paint);
        continue;
      }
      canvas.drawRect(
        block.isMarker
            ? Rect.fromCenter(
                center: block.rect.center,
                width: block.rect.width / 2,
                height: block.rect.height / 2,
              )
            : block.rect,
        Paint()..color = block.color,
      );
    }

    // Small building labels, each shrunk to fit inside its own
    // building rect (never spilling onto neighbours). Layouts cached:
    // the painter reruns on every player step.
    for (final block in scene.blocks) {
      final label = block.label;
      if (label == null || label.isEmpty) continue;
      if (scene.isInterior) {
        final painter = _interiorLabelPainter(
          label,
          block,
          scale,
          size,
          fullLabels: fullLabels,
        );
        if (painter != null) {
          // Keep the label inside the map so a wide name never clips.
          final left = (block.rect.center.dx - painter.width / 2)
              .clamp(0.0, math.max(0.0, scene.width - painter.width))
              .toDouble();
          final top = (block.rect.center.dy - painter.height / 2)
              .clamp(0.0, math.max(0.0, scene.height - painter.height))
              .toDouble();
          painter.paint(canvas, Offset(left, top));
        }
        continue;
      }
      final text = fullLabels
          ? label
          : shortMapLabel(block.shortLabel ?? label);
      final cap = 8.5 / scale;
      final probe = _labelPainter(text, cap);
      final fit = [
        1.0,
        (block.rect.width * 0.92) / probe.width,
        (block.rect.height * 0.9) / probe.height,
      ].reduce((a, b) => a < b ? a : b);
      final painter = fit < 1.0 ? _labelPainter(text, cap * fit) : probe;
      painter.paint(
        canvas,
        Offset(
          block.rect.center.dx - painter.width / 2,
          block.rect.center.dy - painter.height / 2,
        ),
      );
    }

    // Ride route line: a bright line from the vehicle to the destination
    // stop, with a destination ring, drawn under the player marker.
    final guide = rideGuide;
    if (guide != null && !guide.isEmpty) {
      final pts = guide.points;
      // Find the path segment the vehicle is on (nearest segment, not just
      // nearest point), so the remaining line keeps every corner ahead.
      var segIndex = 0;
      var bestSegDist = double.infinity;
      for (var i = 0; i + 1 < pts.length; i++) {
        final ax = pts[i].x;
        final ay = pts[i].y;
        final abx = pts[i + 1].x - ax;
        final aby = pts[i + 1].y - ay;
        final len2 = abx * abx + aby * aby;
        var t = len2 <= 1e-9
            ? 0.0
            : ((position.x - ax) * abx + (position.y - ay) * aby) / len2;
        t = t.clamp(0.0, 1.0);
        final px = ax + abx * t;
        final py = ay + aby * t;
        final dx = position.x - px;
        final dy = position.y - py;
        final d = dx * dx + dy * dy;
        if (d < bestSegDist) {
          bestSegDist = d;
          segIndex = i;
        }
      }
      final line = Path()..moveTo(position.x, position.y);
      line.lineTo(pts[segIndex + 1].x, pts[segIndex + 1].y);
      for (var i = segIndex + 2; i < pts.length; i++) {
        line.lineTo(pts[i].x, pts[i].y);
      }
      final casing = Paint()
        ..color = const Color(0xCC1F1A17)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.6 / scale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final stroke = Paint()
        ..color = const Color(0xFFFFC61A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2 / scale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(line, casing);
      canvas.drawPath(line, stroke);
      final dest = Offset(pts.last.x, pts.last.y);
      final destR = 7.5 / scale;
      canvas.drawCircle(dest, destR, Paint()..color = const Color(0xFFFFC61A));
      canvas.drawCircle(
        dest,
        destR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4 / scale
          ..color = const Color(0xCC1F1A17),
      );
      canvas.drawCircle(
        dest,
        3.0 / scale,
        Paint()..color = const Color(0xFF1F1A17),
      );
    }

    // The player: a soft ring, a view cone in the facing direction and an
    // arrow marking which way the player looks. Drawn at a constant
    // on-screen size so it never covers nearby buildings or doors.
    final center = Offset(position.x, position.y);
    final dir = heading;
    if (dir != null) {
      final canvasAngle = dir - math.pi / 2;
      final coneRadius = 46 / scale;
      final coneRect = Rect.fromCircle(center: center, radius: coneRadius);
      final cone = Path()
        ..moveTo(center.dx, center.dy)
        ..arcTo(coneRect, canvasAngle - 0.52, 1.04, false)
        ..close();
      canvas.drawPath(cone, Paint()..color = const Color(0x4DFFD966));
    }
    canvas.drawCircle(
      center,
      12 / scale,
      Paint()..color = const Color(0x66FFFFFF),
    );
    canvas.drawCircle(
      center,
      6 / scale,
      Paint()..color = const Color(0xFFFF3B30),
    );
    canvas.drawCircle(
      center,
      6 / scale,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 / scale
        ..color = Colors.white,
    );
    if (dir != null) {
      canvas.save();
      canvas.translate(position.x, position.y);
      canvas.rotate(dir);
      final arrow = Path()
        ..moveTo(0, -15 / scale)
        ..lineTo(6 / scale, 5 / scale)
        ..lineTo(0, 2 / scale)
        ..lineTo(-6 / scale, 5 / scale)
        ..close();
      canvas.drawPath(arrow, Paint()..color = const Color(0xFFFF3B30));
      canvas.drawPath(
        arrow,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4 / scale
          ..strokeJoin = StrokeJoin.round
          ..color = Colors.white,
      );
      canvas.restore();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(MiniMapPainter oldDelegate) =>
      oldDelegate.position != position ||
      oldDelegate.scene != scene ||
      oldDelegate.heading != heading ||
      oldDelegate.rideGuide != rideGuide ||
      oldDelegate.fullLabels != fullLabels;
}

/// Label painter for a room map inside a building. The text uses the same
/// small size as the town map and fits inside its own block. A long name
/// that would become too small is replaced by its initials ("Living Room"
/// -> "LR"), exactly like town names outside. Furniture labels that still
/// do not fit are left out.
TextPainter? _interiorLabelPainter(
  String label,
  MiniMapBlock block,
  double scale,
  Size size, {
  bool fullLabels = false,
}) {
  const basePx = 8.5;
  const minPx = 6.0;
  final isOverlay = block.color.a == 0;
  // Room names and EXIT may use their room width, but at least half the
  // map so short room blocks still show a readable name. All sizes are in
  // world units here (the painter draws in scaled world coordinates).
  final mapWorldWidth = size.width / scale;
  final allowed = isOverlay
      ? math.max(block.rect.width, mapWorldWidth * 0.45)
      : block.rect.width * 0.94;

  TextPainter? fit(String text, {required bool allowOmit}) {
    final probe = _labelPainter(text, basePx / scale);
    if (probe.width <= allowed) return probe;
    final px = basePx * allowed / probe.width;
    if (px >= minPx) return _labelPainter(text, px / scale);
    if (!allowOmit) return _labelPainter(text, minPx / scale);
    final minPainter = _labelPainter(text, minPx / scale);
    if (minPainter.width <= allowed * 1.15) return minPainter;
    return null;
  }

  final full = fit(label, allowOmit: !isOverlay);
  if (full != null) return full;
  if (isOverlay || fullLabels) return null;
  final short = shortMapLabel(label);
  if (short == label) return null;
  return fit(short, allowOmit: true);
}

/// Cached label painters (see interior drawCenteredLabel rationale).
final Map<String, TextPainter> _miniLabelCache = {};

TextPainter _labelPainter(String text, double fontSize) {
  final key = '$text|$fontSize';
  return _miniLabelCache.putIfAbsent(key, () {
    return TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          shadows: const [Shadow(color: Colors.black87, blurRadius: 3)],
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();
  });
}
