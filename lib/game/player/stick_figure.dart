import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/outfit.dart';

/// Key-art jacket color worn by the player and the seated / mirror figures.
const Color kPlayerJacketColor = Color(0xFF2E5EA8);

/// The player's skin, hair and trouser tones. Both camera views read these
/// constants so the first-person arms always match the top-view character.
const Color kPlayerSkinColor = Color(0xFFF7CDAE);
const Color kPlayerHairColor = Color(0xFF3A2A23);
const Color kPlayerJeansColor = Color(0xFF3B5B80);
const Color kPlayerInkColor = Color(0xFF33241F);

/// Draws a chibi anime character into the local box
/// `[0,0] - [width,height]`, with the feet on the bottom edge.
///
/// The look follows the game's key art: a big head with layered dark hair,
/// large brown eyes, a blue jacket over a hoodie, jeans and (optionally) a
/// backpack. Limb positions are driven by [phase] (the walk cycle) so legs
/// and arms swing in opposite phases with bent knees and elbows, the body
/// bobs on each step and the torso leans into the direction of travel.
/// [stride] fades the pose between standing still (0) and a full stride (1).
///
/// [variant] changes the NPC look: 0 = messy spiky hair and open jacket,
/// 1 = neat side-part with glasses and a zip hoodie, 2 = bob hair with a
/// clip and a tee, 3 = bun hair with a long cardigan, 4 = long hair with
/// an open jacket.
void drawStickFigure(
  Canvas canvas, {
  required double width,
  required double height,
  required double phase,
  required double stride,
  required double facing,
  double idle = 0,
  bool running = false,

  /// Public-life gestures (0..1): waving a hand, shaking hands, holding a
  /// phone to the ear, or stretching both arms overhead.
  double wave = 0,
  double handshake = 0,
  double phone = 0,
  double stretch = 0,

  /// Holding an umbrella (0..1): the front arm bends up to hold the handle
  /// at chest height. The canopy itself is drawn by `paintUmbrella`.
  double umbrella = 0,

  /// Hailing a passing vehicle (0..1): the front arm lifts high overhead
  /// with a small wave.
  double hail = 0,

  /// Holding a flashlight forward (0..1): the front arm reaches ahead to
  /// shine the light. The beam and torch itself are drawn by
  /// `paintHandFlashlight`.
  double flashlight = 0,

  /// Back view: draw hair only with no face or eyes, used when the NPC walks
  /// away from the camera so the face always points where they are going.
  bool backView = false,

  /// Seated pose: thighs angle out to the knees and the shins drop to the
  /// floor, with both hands resting on the lap. Used for sofas, benches and
  /// the bicycle rider.
  bool sitting = false,

  /// Seated reach (0..1): the front arm extends forward toward the player,
  /// for a helper offering water or food or patting a shoulder. Works only
  /// while [sitting]; 0 leaves the hands on the lap.
  double reach = 0,

  /// Fainting / collapsed pose (0..1): arms go limp and the eyes close as
  /// the character sinks toward the ground.
  double collapsed = 0,
  Color shirt = const Color(0xFFE06666),
  Color? shirtAccent,
  OutfitPattern shirtPattern = OutfitPattern.solid,
  Color? shorts,
  Color? shortsAccent,
  OutfitPattern shortsPattern = OutfitPattern.solid,
  Color skin = kPlayerSkinColor,
  Color ink = kPlayerInkColor,
  Color hair = kPlayerHairColor,
  Color? jacket,
  Color? hoodie,
  Color? eyeColor,
  bool backpack = false,
  bool shadow = true,
  int variant = 0,
}) {
  // Everything below is authored against a 96px tall, ~44px wide figure.
  final s = height / 96;
  final cx = width / 2;
  final dir = facing >= 0 ? 1.0 : -1.0;
  final style = variant % 5;
  final smileStyle = variant % 3;

  // Palette derived from the garment colors so the character keeps the
  // key-art look (blue jacket, light hoodie, jeans) while still showing
  // the player's chosen outfit colors.
  final jacketBase = jacket ?? shirt;
  final jacketDark = Color.lerp(jacketBase, ink, 0.36)!;
  final jacketLight = Color.lerp(jacketBase, Colors.white, 0.28)!;
  final hoodieBase =
      hoodie ??
      (shirtPattern == OutfitPattern.solid
          ? (shirtAccent ?? const Color(0xFFF4EFE6))
          : Color.lerp(shirt, Colors.white, 0.7)!);
  final hoodieShade = Color.lerp(hoodieBase, ink, 0.18)!;
  final hoodieLight = Color.lerp(hoodieBase, Colors.white, 0.4)!;
  final accent = shirtAccent ?? Color.lerp(hoodieBase, ink, 0.32)!;
  final pants = shorts ?? const Color(0xFF3B5B80);
  final pantsDark = Color.lerp(pants, ink, 0.34)!;
  final pantsLight = Color.lerp(pants, Colors.white, 0.22)!;
  final pantsAccent = shortsAccent ?? Color.lerp(pants, Colors.white, 0.45)!;
  final skinBase = skin;
  final skinShade = Color.lerp(skin, const Color(0xFFB5644A), 0.26)!;
  final skinDeep = Color.lerp(skin, const Color(0xFF7A3E2E), 0.42)!;
  final skinLight = Color.lerp(skin, Colors.white, 0.24)!;
  final hairBase = hair;
  final hairDark = Color.lerp(hair, Colors.black, 0.38)!;
  final hairLight = Color.lerp(hair, const Color(0xFFFFD9A8), 0.36)!;
  final inkSoft = Color.lerp(ink, hairBase, 0.25)!;
  const irisPalette = [
    Color(0xFF5C3722),
    Color(0xFF4A5A3A),
    Color(0xFF3F2B22),
    Color(0xFF6B4A2E),
    Color(0xFF4E3B31),
  ];
  final irisBase = eyeColor ?? irisPalette[style];
  final irisLight = Color.lerp(irisBase, const Color(0xFFD99A5B), 0.5)!;
  final irisDark = Color.lerp(irisBase, Colors.black, 0.5)!;
  final blush = Color.lerp(skin, const Color(0xFFFF6B6B), 0.4)!;

  if (shadow) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, height - 2.2 * s),
        width: 30 * s,
        height: 6.5 * s,
      ),
      Paint()..color = const Color(0x33000000),
    );
  }

  canvas.save();
  // Mirror the whole figure so it faces left or right naturally.
  canvas.translate(cx, 0);
  canvas.scale(dir, 1);
  canvas.translate(-cx, 0);
  // Anchor coordinates now use cx as the centre and +x as "forward".

  final breath = math.sin(idle) * 0.5 * (1 - stride);
  final bob =
      (-math.sin(phase * 2) * 1.5 * stride * (running ? 1.35 : 1.0) + breath) *
      s;
  final lean = 1.5 * stride * (running ? 1.5 : 1.0) * s;
  final lcx = cx + lean * 0.55;
  final hipY = 66.5 * s + bob;
  final shoulderY = 46.0 * s + bob;
  final torsoTop = shoulderY + 0.5 * s;
  final torsoBottom = 65.5 * s + bob;
  final headCy = 25.0 * s + bob + math.sin(phase * 2 - 0.6) * 0.45 * s * stride;
  final headCx = lcx + lean * 0.35;
  final faceShift = 1.0 * s;

  // ---- Legs and sneakers (back leg first) --------------------------------
  for (final side in const [-1.0, 1.0]) {
    final hip = Offset(lcx + side * 4.7 * s, hipY);
    late final Offset knee;
    late final Offset ankle;
    late final double shinAngle;
    if (sitting) {
      knee = Offset(lcx + side * 8.6 * s, hipY + 5.4 * s);
      ankle = Offset(lcx + side * 7.2 * s, 88.0 * s + bob * 0.3);
      shinAngle = side * 0.04;
    } else {
      final t = phase + (side < 0 ? 0.0 : math.pi);
      final swing = math.sin(t) * stride;
      final thighAngle = swing * (running ? 0.72 : 0.52);
      final lift = math.max(0.0, math.cos(t));
      final bend =
          ((0.06 +
                      (running ? 1.05 : 0.85) * lift +
                      0.16 * math.max(0.0, -swing)) *
                  stride)
              .clamp(0.0, 1.35);
      shinAngle = thighAngle - bend;
      final l1 = 11.5 * s;
      final l2 = 12.5 * s;
      knee = Offset(
        hip.dx + math.sin(thighAngle) * l1,
        hip.dy + math.cos(thighAngle) * l1,
      );
      ankle = Offset(
        knee.dx + math.sin(shinAngle) * l2,
        knee.dy + math.cos(shinAngle) * l2,
      );
    }

    // Trouser leg: dark outline then fill.
    final legPath = Path()
      ..moveTo(hip.dx, hip.dy)
      ..lineTo(knee.dx, knee.dy)
      ..lineTo(ankle.dx, ankle.dy);
    canvas.drawPath(
      legPath,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9.6 * s
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      legPath,
      Paint()
        ..color = pants
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.8 * s
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    // Inner leg shade.
    canvas.drawLine(
      Offset(knee.dx - 1.5 * s, knee.dy),
      Offset(ankle.dx - 1.5 * s, ankle.dy - 1.8 * s),
      Paint()
        ..color = pantsDark.withAlpha(190)
        ..strokeWidth = 2.0 * s
        ..strokeCap = StrokeCap.round,
    );
    // Knee crease and rolled cuff.
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(knee.dx + 0.4 * s, knee.dy + 0.6 * s),
        width: 4.2 * s,
        height: 2.4 * s,
      ),
      math.pi * 0.1,
      math.pi * 0.8,
      false,
      Paint()
        ..color = pantsDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9 * s
        ..strokeCap = StrokeCap.round,
    );
    final cuffDir = Offset(math.sin(shinAngle), math.cos(shinAngle));
    final cuffCenter = Offset(
      ankle.dx - cuffDir.dx * 1.8 * s,
      ankle.dy - cuffDir.dy * 1.8 * s,
    );
    canvas.drawLine(
      Offset(cuffCenter.dx - 3.2 * s, cuffCenter.dy),
      Offset(cuffCenter.dx + 3.2 * s, cuffCenter.dy),
      Paint()
        ..color = pantsLight
        ..strokeWidth = 1.4 * s
        ..strokeCap = StrokeCap.round,
    );

    _drawPantsDetail(
      canvas,
      Offset.lerp(hip, knee, 0.55)!,
      shortsPattern,
      pantsAccent,
      s,
      side: side,
    );

    // Sneaker rotated with the shin so the foot rolls naturally.
    canvas.save();
    canvas.translate(ankle.dx, ankle.dy);
    if (sitting && side < 0) canvas.scale(-1, 1);
    canvas.rotate(sitting ? 0.1 : shinAngle * 0.55 + (running ? 0.12 : 0.0));
    _drawSneaker(canvas, s, accent, ink);
    canvas.restore();
  }

  // ---- Backpack (behind the torso on the rear side) ----------------------
  if (backpack) {
    final bounce = math.sin(phase * 2) * 0.35 * s * stride;
    final bagCenter = Offset(lcx - 9.0 * s, 56.5 * s + bob + bounce);
    // Top handle loop.
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(bagCenter.dx + 1.0 * s, bagCenter.dy - 12.0 * s),
        width: 6.0 * s,
        height: 5.0 * s,
      ),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = const Color(0xFF17130F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 * s
        ..strokeCap = StrokeCap.round,
    );
    final bagRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: bagCenter, width: 14.5 * s, height: 23.5 * s),
      Radius.circular(5.0 * s),
    );
    canvas.drawRRect(bagRect, Paint()..color = const Color(0xFF2C2826));
    canvas.drawRRect(
      bagRect,
      Paint()
        ..color = const Color(0xFF15110F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4 * s,
    );
    // Side highlight and front pocket.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(bagCenter.dx - 1.8 * s, bagCenter.dy - 2.0 * s),
          width: 5.4 * s,
          height: 11.0 * s,
        ),
        Radius.circular(2.6 * s),
      ),
      Paint()..color = const Color(0xFF48413C),
    );
    final pocket = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(bagCenter.dx - 0.4 * s, bagCenter.dy + 5.2 * s),
        width: 9.2 * s,
        height: 7.6 * s,
      ),
      Radius.circular(2.2 * s),
    );
    canvas.drawRRect(pocket, Paint()..color = const Color(0xFF3A3430));
    canvas.drawRRect(
      pocket,
      Paint()
        ..color = const Color(0xFF15110F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0 * s,
    );
    canvas.drawLine(
      Offset(bagCenter.dx - 4.2 * s, bagCenter.dy + 3.4 * s),
      Offset(bagCenter.dx + 3.4 * s, bagCenter.dy + 3.4 * s),
      Paint()
        ..color = const Color(0xFF8C837A)
        ..strokeWidth = 0.8 * s
        ..strokeCap = StrokeCap.round,
    );
    // Side mesh pocket.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(bagCenter.dx - 6.2 * s, bagCenter.dy + 5.0 * s),
          width: 2.8 * s,
          height: 6.4 * s,
        ),
        Radius.circular(1.2 * s),
      ),
      Paint()..color = const Color(0xFF211D1A),
    );
  }

  // ---- Long hair back panel (style 4) ------------------------------------
  if (style == 4) {
    final hx = headCx;
    final hy = headCy;
    final longHair = Path()
      ..moveTo(hx - 19.0 * s, hy - 4.0 * s)
      ..quadraticBezierTo(
        hx - 23.0 * s,
        hy + 10.0 * s,
        hx - 20.0 * s,
        hy + 27.0 * s,
      )
      ..quadraticBezierTo(
        hx - 16.0 * s,
        hy + 34.0 * s,
        hx - 11.0 * s,
        hy + 30.0 * s,
      )
      ..quadraticBezierTo(
        hx - 8.0 * s,
        hy + 35.0 * s,
        hx - 3.0 * s,
        hy + 31.0 * s,
      )
      ..quadraticBezierTo(
        hx + 3.0 * s,
        hy + 35.0 * s,
        hx + 8.0 * s,
        hy + 30.0 * s,
      )
      ..quadraticBezierTo(
        hx + 14.0 * s,
        hy + 34.0 * s,
        hx + 19.0 * s,
        hy + 26.0 * s,
      )
      ..quadraticBezierTo(
        hx + 23.0 * s,
        hy + 10.0 * s,
        hx + 19.0 * s,
        hy - 4.0 * s,
      )
      ..close();
    canvas.drawPath(longHair, Paint()..color = hairDark);
    canvas.drawPath(
      longHair,
      Paint()
        ..color = inkSoft
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3 * s
        ..strokeJoin = StrokeJoin.round,
    );
    // Wavy strand lines.
    for (final offset in const [-12.0, -4.0, 5.0, 12.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(hx + offset * s, hy + 8.0 * s)
          ..quadraticBezierTo(
            hx + (offset + 2.0) * s,
            hy + 18.0 * s,
            hx + (offset - 1.0) * s,
            hy + 28.0 * s,
          ),
        Paint()
          ..color = hairLight.withAlpha(90)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0 * s
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  // ---- Back arm (behind the torso) ---------------------------------------
  void paintArm(double side, {required bool front}) {
    final t = phase + (side < 0 ? 0.0 : math.pi);
    final armSwing = -math.sin(t) * stride;
    final armAngle = armSwing * (running ? 0.68 : 0.48);
    final shoulder = Offset(lcx + side * 9.6 * s, shoulderY + 3.0 * s);
    final l1 = 9.2 * s;
    final l2 = 9.0 * s;
    var elbow = Offset(
      shoulder.dx + math.sin(armAngle) * l1 + side * 1.0 * s,
      shoulder.dy + math.cos(armAngle) * l1,
    );
    final foreAngle =
        armAngle +
        0.30 +
        0.22 * math.max(0.0, armAngle) +
        (running ? 0.35 : 0.0);
    var hand = Offset(
      elbow.dx + math.sin(foreAngle) * l2,
      elbow.dy + math.cos(foreAngle) * l2,
    );
    if (sitting) {
      // Hands rest on the lap while seated.
      elbow = Offset(lcx + side * 11.2 * s, shoulderY + 8.4 * s);
      hand = Offset(lcx + side * 6.0 * s, hipY - 1.6 * s);
    }
    if (sitting && side > 0 && reach > 0) {
      // Seated helper reaches the front arm out toward the fallen player.
      final r = reach.clamp(0.0, 1.0);
      final reachElbow = Offset(shoulder.dx + 8.0 * s, shoulder.dy + 8.5 * s);
      final reachHand = Offset(
        shoulder.dx + 22.0 * s,
        shoulder.dy + 9.0 * s + math.sin(idle * 2.4) * 1.1 * s,
      );
      elbow = Offset.lerp(elbow, reachElbow, r)!;
      hand = Offset.lerp(hand, reachHand, r)!;
    } else if (sitting && side > 0 && wave > 0) {
      // Seated helper lifts a hand in a gentle encouraging gesture.
      final wv = wave.clamp(0.0, 1.0);
      final swing = math.sin(idle * 4.2) * 2.2 * s;
      final raiseElbow = Offset(shoulder.dx + 6.5 * s, shoulder.dy + 3.0 * s);
      final raiseHand = Offset(
        shoulder.dx + 12.5 * s,
        shoulder.dy - 7.5 * s + swing,
      );
      elbow = Offset.lerp(elbow, raiseElbow, wv)!;
      hand = Offset.lerp(hand, raiseHand, wv)!;
    }
    if (!sitting && stretch > 0) {
      final sway = math.sin(idle * 3.0) * 1.2 * s;
      elbow = Offset(shoulder.dx + side * 3.6 * s, shoulder.dy - 8.2 * s);
      hand = Offset(
        shoulder.dx + side * 5.4 * s + sway,
        shoulder.dy - 16.5 * s,
      );
    } else if (!sitting && side > 0 && wave > 0) {
      final swing = math.sin(idle * 7.0);
      elbow = Offset(shoulder.dx + 4.2 * s, shoulder.dy - 6.6 * s);
      hand = Offset(
        shoulder.dx + 8.4 * s + swing * 4.2 * s,
        shoulder.dy - 15.5 * s,
      );
    } else if (!sitting && side > 0 && handshake > 0) {
      final shake = math.sin(idle * 9.0) * 1.8 * s;
      elbow = Offset(shoulder.dx + 7.4 * s, shoulder.dy + 2.0 * s);
      hand = Offset(shoulder.dx + 13.4 * s, shoulder.dy + 2.4 * s + shake);
    } else if (!sitting && side > 0 && phone > 0) {
      elbow = Offset(shoulder.dx + 2.8 * s, shoulder.dy + 4.8 * s);
      hand = Offset(headCx + 9.2 * s, headCy + 8.0 * s);
      // Small handset held at the ear.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: hand, width: 3.2 * s, height: 7.4 * s),
          Radius.circular(1.0 * s),
        ),
        Paint()..color = const Color(0xFF1F2430),
      );
    }
    if (!sitting && side > 0 && hail > 0) {
      // Raised arm signaling an approaching passenger vehicle, with a small
      // hand wave so the gesture reads as a hail instead of a stretch.
      final raise = hail.clamp(0.0, 1.0);
      final swing = math.sin(idle * 6.0) * 1.6 * s;
      final hailElbow = Offset(shoulder.dx + 4.4 * s, shoulder.dy - 8.0 * s);
      final hailHand = Offset(
        shoulder.dx + 7.2 * s + swing,
        shoulder.dy - 17.4 * s,
      );
      elbow = Offset.lerp(elbow, hailElbow, raise)!;
      hand = Offset.lerp(hand, hailHand, raise)!;
    }
    if (!sitting && side > 0 && flashlight > 0 && umbrella <= 0.02) {
      // Front arm reaches forward, holding the flashlight out in front.
      final hold = flashlight.clamp(0.0, 1.0);
      final flElbow = Offset(shoulder.dx + 4.2 * s, shoulder.dy + 3.4 * s);
      final flHand = Offset(shoulder.dx + 8.4 * s, shoulder.dy + 5.6 * s);
      elbow = Offset.lerp(elbow, flElbow, hold)!;
      hand = Offset.lerp(hand, flHand, hold)!;
    }
    if (!sitting && side > 0 && umbrella > 0) {
      // Front arm bent up to grip the umbrella handle beside the chest.
      final hold = umbrella.clamp(0.0, 1.0);
      final holdElbow = Offset(lcx + 6.6 * s, shoulderY + 6.4 * s);
      final holdHand = Offset(lcx + 4.8 * s, shoulderY + 6.0 * s);
      elbow = Offset.lerp(elbow, holdElbow, hold)!;
      hand = Offset.lerp(hand, holdHand, hold)!;
    }
    var holdingStrap = 0.0;
    if (backpack && side > 0 && !sitting) {
      holdingStrap = (1.0 - stride / 0.35).clamp(0.0, 1.0);
      if (holdingStrap > 0) {
        final holdElbow = Offset(lcx + 11.8 * s, torsoTop + 10.5 * s);
        final holdHand = Offset(lcx + 4.4 * s, torsoTop + 11.8 * s);
        elbow = Offset.lerp(elbow, holdElbow, holdingStrap)!;
        hand = Offset.lerp(hand, holdHand, holdingStrap)!;
      }
    }
    if (collapsed > 0) {
      // Limp arms hang toward the ground as the character faints.
      final limp = collapsed.clamp(0.0, 1.0);
      final limpElbow = Offset(
        shoulder.dx + side * 4.6 * s,
        shoulder.dy + 7.4 * s,
      );
      final limpHand = Offset(
        lcx + side * 9.8 * s,
        hipY + 4.6 * s + side * 1.2 * s,
      );
      elbow = Offset.lerp(elbow, limpElbow, limp)!;
      hand = Offset.lerp(hand, limpHand, limp)!;
    }

    final sleeve = Path()
      ..moveTo(shoulder.dx, shoulder.dy)
      ..quadraticBezierTo(elbow.dx, elbow.dy, hand.dx, hand.dy);
    final sleeveColor = front ? jacketBase : jacketDark;
    canvas.drawPath(
      sleeve,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.4 * s
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      sleeve,
      Paint()
        ..color = sleeveColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.6 * s
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    // Elbow fold.
    final fold = Offset.lerp(shoulder, elbow, 0.82)!;
    canvas.drawLine(
      Offset(fold.dx - 1.8 * s, fold.dy + 0.6 * s),
      Offset(fold.dx + 1.8 * s, fold.dy - 0.4 * s),
      Paint()
        ..color = jacketDark.withAlpha(200)
        ..strokeWidth = 0.9 * s
        ..strokeCap = StrokeCap.round,
    );
    // Cuff near the wrist.
    final cuff = Offset.lerp(elbow, hand, 0.78)!;
    final cuffDir = hand - elbow;
    final cuffLen = cuffDir.distance;
    if (cuffLen > 0.001) {
      final unit = cuffDir / cuffLen;
      final normal = Offset(-unit.dy, unit.dx);
      canvas.drawLine(
        cuff - normal * 2.6 * s,
        cuff + normal * 2.6 * s,
        Paint()
          ..color = jacketDark
          ..strokeWidth = 1.8 * s
          ..strokeCap = StrokeCap.round,
      );
    }
    // Hand with a small thumb.
    canvas.drawCircle(hand, 2.9 * s, Paint()..color = skinBase);
    canvas.drawCircle(
      hand,
      2.9 * s,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1 * s,
    );
    canvas.drawCircle(
      Offset(hand.dx - 1.1 * s, hand.dy + 0.9 * s),
      1.1 * s,
      Paint()..color = skinShade,
    );
    if (holdingStrap > 0.5) {
      // Fingers curled around the backpack strap.
      for (var i = 0; i < 2; i++) {
        canvas.drawLine(
          Offset(hand.dx - 1.4 * s, hand.dy - 0.8 * s + i * 1.4 * s),
          Offset(hand.dx + 1.2 * s, hand.dy - 0.8 * s + i * 1.4 * s),
          Paint()
            ..color = inkSoft.withAlpha(160)
            ..strokeWidth = 0.7 * s
            ..strokeCap = StrokeCap.round,
        );
      }
    }
  }

  paintArm(-1, front: false);

  // ---- Hood behind the neck (hoodie styles) ------------------------------
  final hasHood = style != 2;
  if (hasHood) {
    final hoodPath = Path()
      ..moveTo(lcx - 9.2 * s, shoulderY + 1.5 * s)
      ..quadraticBezierTo(
        lcx - 5.5 * s,
        shoulderY - 6.0 * s,
        lcx + 3.0 * s,
        shoulderY - 5.0 * s,
      )
      ..quadraticBezierTo(
        lcx + 9.2 * s,
        shoulderY - 4.0 * s,
        lcx + 10.2 * s,
        shoulderY + 2.0 * s,
      )
      ..quadraticBezierTo(
        lcx + 2.0 * s,
        shoulderY + 5.0 * s,
        lcx - 9.2 * s,
        shoulderY + 1.5 * s,
      )
      ..close();
    canvas.drawPath(hoodPath, Paint()..color = hoodieShade);
    canvas.drawPath(
      hoodPath,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * s
        ..strokeJoin = StrokeJoin.round,
    );
    // Inner hood highlight.
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(lcx + 0.5 * s, shoulderY - 1.0 * s),
        width: 12.0 * s,
        height: 5.0 * s,
      ),
      math.pi * 1.1,
      math.pi * 0.8,
      false,
      Paint()
        ..color = hoodieLight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0 * s
        ..strokeCap = StrokeCap.round,
    );
  }

  // ---- Neck --------------------------------------------------------------
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(lcx + faceShift * 0.4, 42.5 * s + bob),
        width: 6.4 * s,
        height: 8.5 * s,
      ),
      Radius.circular(2.8 * s),
    ),
    Paint()..color = skinShade,
  );
  canvas.drawRect(
    Rect.fromLTWH(
      lcx + faceShift * 0.4 - 2.6 * s,
      43.0 * s + bob,
      5.2 * s,
      1.8 * s,
    ),
    Paint()..color = skinDeep.withAlpha(90),
  );

  // ---- Torso: jacket / hoodie / tee / cardigan ---------------------------
  final openX = lcx + 0.9 * s;
  final panelTop = torsoTop + 0.8 * s;
  final panelBottom = torsoBottom - 1.6 * s;
  final coatBottom = 75.0 * s + bob;

  if (style == 1) {
    // Zip-up hoodie/jacket.
    final bodyPath = Path()
      ..moveTo(lcx - 10.2 * s, torsoTop)
      ..quadraticBezierTo(lcx, torsoTop - 2.0 * s, lcx + 10.2 * s, torsoTop)
      ..lineTo(lcx + 11.4 * s, torsoTop + 9.0 * s)
      ..quadraticBezierTo(
        lcx + 10.8 * s,
        torsoTop + 16.0 * s,
        lcx + 10.0 * s,
        torsoBottom - 1.0 * s,
      )
      ..quadraticBezierTo(
        lcx,
        torsoBottom + 1.8 * s,
        lcx - 10.0 * s,
        torsoBottom - 1.0 * s,
      )
      ..quadraticBezierTo(
        lcx - 10.8 * s,
        torsoTop + 16.0 * s,
        lcx - 11.4 * s,
        torsoTop + 9.0 * s,
      )
      ..close();
    canvas.drawPath(bodyPath, Paint()..color = jacketBase);
    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * s
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.save();
    canvas.clipPath(bodyPath);
    canvas.drawRect(
      Rect.fromLTWH(
        lcx - 12.0 * s,
        torsoTop,
        5.0 * s,
        torsoBottom - torsoTop + 3.0 * s,
      ),
      Paint()..color = jacketDark.withAlpha(80),
    );
    canvas.drawRect(
      Rect.fromLTRB(
        lcx + 6.0 * s,
        torsoTop,
        lcx + 12.0 * s,
        torsoBottom + 2.0 * s,
      ),
      Paint()..color = jacketLight.withAlpha(65),
    );
    // Ribbed hem.
    canvas.drawRect(
      Rect.fromLTWH(lcx - 12.0 * s, torsoBottom - 3.4 * s, 24.0 * s, 5.0 * s),
      Paint()..color = jacketDark.withAlpha(110),
    );
    canvas.restore();
    // Hood lining at the neck.
    final lining = Path()
      ..moveTo(openX - 4.2 * s, torsoTop + 0.4 * s)
      ..quadraticBezierTo(
        openX,
        torsoTop + 4.0 * s,
        openX + 4.2 * s,
        torsoTop + 0.4 * s,
      )
      ..quadraticBezierTo(
        openX,
        torsoTop + 1.8 * s,
        openX - 4.2 * s,
        torsoTop + 0.4 * s,
      )
      ..close();
    canvas.drawPath(lining, Paint()..color = hoodieBase);
    // Center zipper.
    canvas.drawLine(
      Offset(openX, torsoTop + 2.0 * s),
      Offset(openX, torsoBottom - 1.0 * s),
      Paint()
        ..color = jacketDark
        ..strokeWidth = 1.1 * s
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(openX - 0.5 * s, torsoTop + 2.0 * s),
      Offset(openX - 0.5 * s, torsoBottom - 1.0 * s),
      Paint()
        ..color = jacketLight.withAlpha(190)
        ..strokeWidth = 0.6 * s,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(openX, torsoTop + 6.0 * s),
          width: 1.6 * s,
          height: 2.8 * s,
        ),
        Radius.circular(0.6 * s),
      ),
      Paint()..color = const Color(0xFFD8D2C6),
    );
    // Kangaroo pocket.
    final pocket = Path()
      ..moveTo(openX - 5.0 * s, torsoBottom - 8.0 * s)
      ..lineTo(openX - 3.6 * s, torsoBottom - 3.6 * s)
      ..lineTo(openX + 3.6 * s, torsoBottom - 3.6 * s)
      ..lineTo(openX + 5.0 * s, torsoBottom - 8.0 * s);
    canvas.drawPath(
      pocket,
      Paint()
        ..color = jacketDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0 * s
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    // Drawstrings.
    for (final side in const [-1.0, 1.0]) {
      final x = openX + side * 1.9 * s;
      canvas.drawLine(
        Offset(x, torsoTop + 4.0 * s),
        Offset(x + side * 0.5 * s, torsoTop + 10.5 * s),
        Paint()
          ..color = const Color(0xFFFFFBF3)
          ..strokeWidth = 1.0 * s
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        Offset(x + side * 0.5 * s, torsoTop + 10.9 * s),
        0.7 * s,
        Paint()..color = const Color(0xFFD8D2C6),
      );
    }
    _drawShirtPattern(
      canvas,
      Offset(openX, torsoTop + 12.0 * s),
      shirtPattern,
      accent,
      s,
    );
  } else {
    // Open jacket (styles 0, 2, 4) or long cardigan (style 3).
    final isCoat = style == 3;
    final hemY = isCoat ? coatBottom : torsoBottom;
    final jacketPath = Path()
      ..moveTo(lcx - 10.2 * s, torsoTop)
      ..quadraticBezierTo(lcx, torsoTop - 2.0 * s, lcx + 10.2 * s, torsoTop)
      ..lineTo(lcx + 11.4 * s, torsoTop + 9.0 * s)
      ..quadraticBezierTo(
        lcx + 10.8 * s,
        torsoTop + 16.0 * s,
        lcx + (isCoat ? 12.0 : 10.0) * s,
        hemY - 1.0 * s,
      )
      ..quadraticBezierTo(
        lcx,
        hemY + 1.8 * s,
        lcx - (isCoat ? 12.0 : 10.0) * s,
        hemY - 1.0 * s,
      )
      ..quadraticBezierTo(
        lcx - 10.8 * s,
        torsoTop + 16.0 * s,
        lcx - 11.4 * s,
        torsoTop + 9.0 * s,
      )
      ..close();
    canvas.drawPath(jacketPath, Paint()..color = jacketBase);
    canvas.drawPath(
      jacketPath,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * s
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.save();
    canvas.clipPath(jacketPath);
    canvas.drawRect(
      Rect.fromLTWH(
        lcx - 12.5 * s,
        torsoTop,
        5.0 * s,
        hemY - torsoTop + 3.0 * s,
      ),
      Paint()..color = jacketDark.withAlpha(80),
    );
    canvas.drawRect(
      Rect.fromLTRB(lcx + 6.0 * s, torsoTop, lcx + 12.5 * s, hemY + 2.0 * s),
      Paint()..color = jacketLight.withAlpha(65),
    );
    // Hem band.
    canvas.drawRect(
      Rect.fromLTWH(lcx - 13.0 * s, hemY - 3.2 * s, 26.0 * s, 4.8 * s),
      Paint()..color = jacketDark.withAlpha(100),
    );
    // Side pocket seam.
    canvas.drawLine(
      Offset(lcx + 6.4 * s, torsoTop + 15.0 * s),
      Offset(lcx + 8.0 * s, torsoTop + 19.0 * s),
      Paint()
        ..color = jacketDark
        ..strokeWidth = 0.9 * s
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();

    // Inner hoodie or tee panel.
    final innerBottom = isCoat ? coatBottom - 2.0 * s : panelBottom;
    final panel = Path()
      ..moveTo(openX - 3.6 * s, panelTop)
      ..quadraticBezierTo(openX, panelTop + 3.0 * s, openX + 3.6 * s, panelTop)
      ..lineTo(openX + 4.7 * s, innerBottom)
      ..quadraticBezierTo(
        openX,
        innerBottom + 1.6 * s,
        openX - 4.7 * s,
        innerBottom,
      )
      ..close();
    canvas.drawPath(panel, Paint()..color = hoodieBase);
    canvas.drawPath(
      panel,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1 * s
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.save();
    canvas.clipPath(panel);
    // Shadow under the chin.
    canvas.drawRect(
      Rect.fromLTWH(openX - 6.0 * s, panelTop, 12.0 * s, 4.0 * s),
      Paint()..color = hoodieShade.withAlpha(120),
    );
    // Lower shade.
    canvas.drawRect(
      Rect.fromLTWH(
        openX - 7.0 * s,
        innerBottom - 10.0 * s,
        14.0 * s,
        12.0 * s,
      ),
      Paint()..color = hoodieShade.withAlpha(85),
    );
    if (hasHood) {
      // Kangaroo pocket line.
      canvas.drawLine(
        Offset(openX - 3.2 * s, innerBottom - 6.0 * s),
        Offset(openX + 3.2 * s, innerBottom - 6.0 * s),
        Paint()
          ..color = hoodieShade
          ..strokeWidth = 1.1 * s
          ..strokeCap = StrokeCap.round,
      );
    } else {
      // Tee hem.
      canvas.drawLine(
        Offset(openX - 5.0 * s, innerBottom - 2.0 * s),
        Offset(openX + 5.0 * s, innerBottom - 2.0 * s),
        Paint()
          ..color = hoodieShade
          ..strokeWidth = 1.0 * s,
      );
    }
    canvas.restore();

    // Collar / lapels.
    for (final side in const [-1.0, 1.0]) {
      final lapel = Path()
        ..moveTo(openX + side * 4.2 * s, panelTop + 0.2 * s)
        ..lineTo(openX + side * 7.8 * s, panelTop + 5.2 * s)
        ..lineTo(openX + side * 5.4 * s, panelTop + 9.2 * s)
        ..lineTo(openX + side * 4.6 * s, panelTop + 2.8 * s)
        ..close();
      canvas.drawPath(lapel, Paint()..color = jacketLight);
      canvas.drawPath(
        lapel,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0 * s
          ..strokeJoin = StrokeJoin.round,
      );
    }
    // Zipper teeth along the opening.
    for (var i = 0; i < 5; i++) {
      final y = panelTop + (5.0 + i * 2.6) * s;
      if (y > innerBottom - 2.0 * s) break;
      for (final side in const [-1.0, 1.0]) {
        canvas.drawLine(
          Offset(openX + side * 4.8 * s, y),
          Offset(openX + side * 5.6 * s, y),
          Paint()
            ..color = jacketLight.withAlpha(210)
            ..strokeWidth = 0.7 * s
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    if (hasHood) {
      // Hoodie drawstrings with aglets.
      for (final side in const [-1.0, 1.0]) {
        final x = openX + side * 1.9 * s;
        canvas.drawLine(
          Offset(x, panelTop + 3.6 * s),
          Offset(x + side * 0.5 * s, panelTop + 10.0 * s),
          Paint()
            ..color = const Color(0xFFFFFBF3)
            ..strokeWidth = 1.0 * s
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(
          Offset(x + side * 0.5 * s, panelTop + 10.4 * s),
          0.7 * s,
          Paint()..color = const Color(0xFFD8D2C6),
        );
      }
    } else {
      // Crew neckline on the tee.
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(openX, panelTop + 0.6 * s),
          width: 6.4 * s,
          height: 3.0 * s,
        ),
        Paint()..color = skinBase,
      );
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(openX, panelTop + 0.8 * s),
          width: 7.2 * s,
          height: 3.6 * s,
        ),
        0.1 * math.pi,
        0.8 * math.pi,
        false,
        Paint()
          ..color = hoodieShade
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1 * s
          ..strokeCap = StrokeCap.round,
      );
    }

    _drawShirtPattern(
      canvas,
      Offset(openX, panelTop + 11.5 * s),
      shirtPattern,
      accent,
      s,
    );

    if (isCoat) {
      // Cardigan buttons down the front edge.
      for (var i = 0; i < 4; i++) {
        final y = panelTop + (7.0 + i * 5.2) * s;
        canvas.drawCircle(
          Offset(openX - 5.8 * s, y),
          1.0 * s,
          Paint()..color = jacketLight,
        );
        canvas.drawCircle(
          Offset(openX - 5.8 * s, y),
          1.0 * s,
          Paint()
            ..color = inkSoft.withAlpha(170)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.6 * s,
        );
      }
    }
  }

  // Backpack strap over the front shoulder.
  if (backpack) {
    final strap = Path()
      ..moveTo(lcx - 5.4 * s, torsoTop - 1.0 * s)
      ..quadraticBezierTo(
        lcx - 9.4 * s,
        torsoTop + 8.0 * s,
        lcx - 7.6 * s,
        torsoBottom - 18.0 * s,
      );
    canvas.drawPath(
      strap,
      Paint()
        ..color = const Color(0xFF1E1916)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.7 * s
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      strap,
      Paint()
        ..color = const Color(0xFF4B423D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0 * s
        ..strokeCap = StrokeCap.round,
    );
    // Padded shoulder pad on the strap.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(lcx - 6.8 * s, torsoTop + 4.0 * s),
          width: 3.4 * s,
          height: 5.0 * s,
        ),
        Radius.circular(1.4 * s),
      ),
      Paint()..color = const Color(0xFF3B3430),
    );
  }

  // Necklace pendant for the long-hair variant.
  if (style == 4) {
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(openX, panelTop + 1.0 * s),
        radius: 4.2 * s,
      ),
      0.15 * math.pi,
      0.7 * math.pi,
      false,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8 * s
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      Offset(openX, panelTop + 5.2 * s),
      1.1 * s,
      Paint()..color = accent,
    );
  }

  // ---- Front arm (over the torso) ----------------------------------------
  paintArm(1, front: true);

  // ---- Head --------------------------------------------------------------
  final hx = headCx;
  final hy = headCy;

  // Back hair silhouette behind the face.
  Path backHair;
  switch (style) {
    case 1:
      // Neat short cap.
      backHair = Path()
        ..moveTo(hx - 18.5 * s, hy + 6.0 * s)
        ..quadraticBezierTo(
          hx - 20.5 * s,
          hy - 8.0 * s,
          hx - 10.0 * s,
          hy - 17.0 * s,
        )
        ..quadraticBezierTo(hx, hy - 21.0 * s, hx + 10.0 * s, hy - 17.0 * s)
        ..quadraticBezierTo(
          hx + 20.5 * s,
          hy - 8.0 * s,
          hx + 18.5 * s,
          hy + 6.0 * s,
        )
        ..quadraticBezierTo(hx + 12.0 * s, hy + 2.0 * s, hx, hy + 3.0 * s)
        ..quadraticBezierTo(
          hx - 12.0 * s,
          hy + 2.0 * s,
          hx - 18.5 * s,
          hy + 6.0 * s,
        )
        ..close();
      break;
    case 2:
      // Rounded bob down to the jaw.
      backHair = Path()
        ..moveTo(hx - 20.0 * s, hy + 12.0 * s)
        ..quadraticBezierTo(
          hx - 23.0 * s,
          hy - 6.0 * s,
          hx - 10.0 * s,
          hy - 18.0 * s,
        )
        ..quadraticBezierTo(hx, hy - 22.0 * s, hx + 10.0 * s, hy - 18.0 * s)
        ..quadraticBezierTo(
          hx + 23.0 * s,
          hy - 6.0 * s,
          hx + 20.0 * s,
          hy + 12.0 * s,
        )
        ..quadraticBezierTo(
          hx + 14.0 * s,
          hy + 16.0 * s,
          hx + 8.0 * s,
          hy + 13.0 * s,
        )
        ..quadraticBezierTo(hx, hy + 16.0 * s, hx - 8.0 * s, hy + 13.0 * s)
        ..quadraticBezierTo(
          hx - 14.0 * s,
          hy + 16.0 * s,
          hx - 20.0 * s,
          hy + 12.0 * s,
        )
        ..close();
      break;
    case 3:
      // Pulled-back hair with a bun on top.
      backHair = Path()
        ..moveTo(hx - 18.5 * s, hy + 5.0 * s)
        ..quadraticBezierTo(
          hx - 20.5 * s,
          hy - 8.0 * s,
          hx - 10.0 * s,
          hy - 17.0 * s,
        )
        ..quadraticBezierTo(hx, hy - 21.0 * s, hx + 10.0 * s, hy - 17.0 * s)
        ..quadraticBezierTo(
          hx + 20.5 * s,
          hy - 8.0 * s,
          hx + 18.5 * s,
          hy + 5.0 * s,
        )
        ..quadraticBezierTo(hx + 12.0 * s, hy + 2.0 * s, hx, hy + 3.0 * s)
        ..quadraticBezierTo(
          hx - 12.0 * s,
          hy + 2.0 * s,
          hx - 18.5 * s,
          hy + 5.0 * s,
        )
        ..close();
      break;
    case 4:
      // Long hair: top cap behind the face (long panel drawn earlier).
      backHair = Path()
        ..moveTo(hx - 19.0 * s, hy + 8.0 * s)
        ..quadraticBezierTo(
          hx - 21.5 * s,
          hy - 8.0 * s,
          hx - 10.0 * s,
          hy - 18.0 * s,
        )
        ..quadraticBezierTo(hx, hy - 22.0 * s, hx + 10.0 * s, hy - 18.0 * s)
        ..quadraticBezierTo(
          hx + 21.5 * s,
          hy - 8.0 * s,
          hx + 19.0 * s,
          hy + 8.0 * s,
        )
        ..quadraticBezierTo(hx + 12.0 * s, hy + 3.0 * s, hx, hy + 4.0 * s)
        ..quadraticBezierTo(
          hx - 12.0 * s,
          hy + 3.0 * s,
          hx - 19.0 * s,
          hy + 8.0 * s,
        )
        ..close();
      break;
    default:
      // Messy spiky silhouette with soft side tufts.
      backHair = Path()
        ..moveTo(hx - 19.0 * s, hy + 8.0 * s)
        ..quadraticBezierTo(
          hx - 20.0 * s,
          hy + 1.0 * s,
          hx - 18.5 * s,
          hy - 3.0 * s,
        )
        ..quadraticBezierTo(
          hx - 20.5 * s,
          hy - 6.0 * s,
          hx - 18.0 * s,
          hy - 9.0 * s,
        )
        ..quadraticBezierTo(
          hx - 17.0 * s,
          hy - 14.0 * s,
          hx - 13.0 * s,
          hy - 18.0 * s,
        )
        ..quadraticBezierTo(
          hx - 9.0 * s,
          hy - 19.5 * s,
          hx - 5.5 * s,
          hy - 21.5 * s,
        )
        ..quadraticBezierTo(
          hx - 2.0 * s,
          hy - 19.5 * s,
          hx + 1.5 * s,
          hy - 22.5 * s,
        )
        ..quadraticBezierTo(
          hx + 5.0 * s,
          hy - 19.5 * s,
          hx + 9.0 * s,
          hy - 20.0 * s,
        )
        ..quadraticBezierTo(
          hx + 13.0 * s,
          hy - 18.0 * s,
          hx + 15.0 * s,
          hy - 14.0 * s,
        )
        ..quadraticBezierTo(
          hx + 17.0 * s,
          hy - 12.0 * s,
          hx + 15.5 * s,
          hy - 10.0 * s,
        )
        ..quadraticBezierTo(
          hx + 20.5 * s,
          hy - 6.5 * s,
          hx + 18.0 * s,
          hy - 2.5 * s,
        )
        ..quadraticBezierTo(
          hx + 20.0 * s,
          hy + 2.0 * s,
          hx + 19.0 * s,
          hy + 8.0 * s,
        )
        ..quadraticBezierTo(hx + 12.0 * s, hy + 4.0 * s, hx, hy + 5.0 * s)
        ..quadraticBezierTo(
          hx - 12.0 * s,
          hy + 4.0 * s,
          hx - 19.0 * s,
          hy + 8.0 * s,
        )
        ..close();
  }
  canvas.drawPath(backHair, Paint()..color = hairDark);
  canvas.drawPath(
    backHair,
    Paint()
      ..color = inkSoft
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4 * s
      ..strokeJoin = StrokeJoin.round,
  );
  if (style == 3) {
    // Bun on top of the head.
    final bun = Offset(hx - 1.0 * s, hy - 20.5 * s);
    canvas.drawCircle(bun, 6.2 * s, Paint()..color = hairBase);
    canvas.drawCircle(
      bun,
      6.2 * s,
      Paint()
        ..color = inkSoft
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3 * s,
    );
    canvas.drawArc(
      Rect.fromCircle(center: bun, radius: 4.0 * s),
      math.pi * 1.1,
      math.pi * 0.7,
      false,
      Paint()
        ..color = hairLight.withAlpha(180)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3 * s
        ..strokeCap = StrokeCap.round,
    );
    // Hair tie.
    canvas.drawArc(
      Rect.fromCircle(center: bun, radius: 5.6 * s),
      0.1 * math.pi,
      0.8 * math.pi,
      false,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4 * s
        ..strokeCap = StrokeCap.round,
    );
  }

  if (backView) {
    // Back of the head: hair only, no face or eyes.
    canvas.drawPath(backHair, Paint()..color = hairBase);
    canvas.drawPath(
      backHair,
      Paint()
        ..color = inkSoft
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4 * s
        ..strokeJoin = StrokeJoin.round,
    );
    // Soft shine and a centre strand line so it reads as the back of hair.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(hx, hy - 2.0 * s),
        width: 22.0 * s,
        height: 8.0 * s,
      ),
      Paint()..color = hairLight.withAlpha(110),
    );
    canvas.drawPath(
      Path()
        ..moveTo(hx, hy - 15.0 * s)
        ..quadraticBezierTo(hx - 2.0 * s, hy, hx, hy + 15.0 * s),
      Paint()
        ..color = hairDark.withAlpha(160)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0 * s
        ..strokeCap = StrokeCap.round,
    );
  } else {
    // Ears.
    for (final side in const [-1.0, 1.0]) {
      final ear = Offset(hx + side * 16.8 * s, hy + 2.8 * s);
      canvas.drawCircle(ear, 3.8 * s, Paint()..color = skinBase);
      canvas.drawCircle(
        ear,
        3.8 * s,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2 * s,
      );
      canvas.drawArc(
        Rect.fromCircle(center: ear, radius: 2.0 * s),
        side < 0 ? -0.6 : math.pi - 0.9,
        1.3,
        false,
        Paint()
          ..color = skinShade
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1 * s
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        Offset(ear.dx + side * 0.6 * s, ear.dy + 0.6 * s),
        0.9 * s,
        Paint()..color = skinDeep.withAlpha(110),
      );
    }

    // Face shape.
    final fx = hx + faceShift * 0.5;
    final fy = hy + 0.5 * s;
    final facePath = Path()
      ..moveTo(fx - 16.5 * s, fy - 2.0 * s)
      ..cubicTo(
        fx - 17.2 * s,
        fy - 13.0 * s,
        fx - 9.0 * s,
        fy - 18.5 * s,
        fx,
        fy - 18.5 * s,
      )
      ..cubicTo(
        fx + 9.0 * s,
        fy - 18.5 * s,
        fx + 17.2 * s,
        fy - 13.0 * s,
        fx + 16.5 * s,
        fy - 2.0 * s,
      )
      ..cubicTo(
        fx + 17.2 * s,
        fy + 7.5 * s,
        fx + 13.5 * s,
        fy + 15.0 * s,
        fx + 6.0 * s,
        fy + 18.0 * s,
      )
      ..quadraticBezierTo(fx, fy + 20.0 * s, fx - 6.0 * s, fy + 18.0 * s)
      ..cubicTo(
        fx - 13.5 * s,
        fy + 15.0 * s,
        fx - 17.2 * s,
        fy + 7.5 * s,
        fx - 16.5 * s,
        fy - 2.0 * s,
      )
      ..close();
    canvas.drawPath(facePath, Paint()..color = skinBase);
    canvas.save();
    canvas.clipPath(facePath);
    // Forehead shadow under the fringe.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(fx, fy - 11.0 * s),
        width: 33.0 * s,
        height: 12.0 * s,
      ),
      Paint()..color = skinShade.withAlpha(55),
    );
    // Soft side shading.
    for (final side in const [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(fx + side * 14.0 * s, fy + 6.0 * s),
          width: 6.0 * s,
          height: 13.0 * s,
        ),
        Paint()..color = skinShade.withAlpha(45),
      );
    }
    // Chin/neck shadow.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(fx, fy + 18.0 * s),
        width: 20.0 * s,
        height: 6.0 * s,
      ),
      Paint()..color = skinDeep.withAlpha(45),
    );
    // Blush.
    for (final side in const [-1.0, 1.0]) {
      final blushCenter = Offset(fx + side * 10.8 * s, fy + 8.2 * s);
      canvas.drawOval(
        Rect.fromCenter(center: blushCenter, width: 7.0 * s, height: 4.0 * s),
        Paint()..color = blush.withAlpha(55),
      );
      canvas.drawOval(
        Rect.fromCenter(center: blushCenter, width: 4.0 * s, height: 2.2 * s),
        Paint()..color = blush.withAlpha(70),
      );
    }
    // Freckles for the bob-hair look; a small beauty mark for long hair.
    if (style == 2) {
      final frecklePaint = Paint()..color = skinDeep.withAlpha(135);
      for (final side in const [-1.0, 1.0]) {
        for (final dot in const [
          [8.4, 7.2],
          [10.2, 7.0],
          [11.8, 7.8],
        ]) {
          canvas.drawCircle(
            Offset(fx + side * dot[0] * s, fy + dot[1] * s),
            0.48 * s,
            frecklePaint,
          );
        }
      }
    }
    if (style == 4) {
      canvas.drawCircle(
        Offset(fx + 10.6 * s, fy + 8.8 * s),
        0.6 * s,
        Paint()..color = skinDeep.withAlpha(160),
      );
    }
    // Nose bridge highlight.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(fx + 1.5 * s, fy + 4.0 * s),
        width: 1.6 * s,
        height: 3.2 * s,
      ),
      Paint()..color = skinLight.withAlpha(90),
    );
    canvas.restore();
    canvas.drawPath(
      facePath,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3 * s
        ..strokeJoin = StrokeJoin.round,
    );

    // Eyes.
    final eyeY = hy + 3.2 * s;
    final blink = math.sin(idle * 0.9) > 0.985 && stride < 0.2;
    for (final side in const [-1.0, 1.0]) {
      final ex = hx + faceShift + side * 7.1 * s;
      final eyeRect = Rect.fromCenter(
        center: Offset(ex + 0.5 * s, eyeY),
        width: 7.4 * s,
        height: 9.0 * s,
      );
      if (collapsed > 0.45 || blink) {
        final closed = collapsed > 0.45;
        canvas.drawPath(
          Path()
            ..moveTo(eyeRect.left, eyeY + 0.4 * s)
            ..quadraticBezierTo(
              ex,
              eyeY + (closed ? 2.5 : 2.0) * s,
              eyeRect.right,
              eyeY + 0.4 * s,
            ),
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = (closed ? 1.7 : 1.5) * s
            ..strokeCap = StrokeCap.round,
        );
      } else {
        canvas.drawOval(eyeRect, Paint()..color = const Color(0xFFFFFCF8));
        canvas.save();
        canvas.clipPath(Path()..addOval(eyeRect));
        // Top shadow inside the eye white.
        canvas.drawRect(
          Rect.fromLTWH(eyeRect.left, eyeRect.top, eyeRect.width, 2.2 * s),
          Paint()..color = const Color(0xFFD9D2CC).withAlpha(90),
        );
        // Iris: dark rim, warm body, amber lower crescent.
        final irisRect = Rect.fromCenter(
          center: Offset(ex + 0.9 * s, eyeY + 0.5 * s),
          width: 5.8 * s,
          height: 7.8 * s,
        );
        canvas.drawOval(irisRect, Paint()..color = irisDark);
        canvas.drawOval(irisRect.deflate(0.55 * s), Paint()..color = irisBase);
        canvas.drawArc(
          irisRect.deflate(0.9 * s),
          0.15 * math.pi,
          0.7 * math.pi,
          false,
          Paint()
            ..color = irisLight
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4 * s
            ..strokeCap = StrokeCap.round,
        );
        // Pupil.
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(ex + 0.9 * s, eyeY + 0.8 * s),
            width: 2.6 * s,
            height: 3.8 * s,
          ),
          Paint()..color = const Color(0xFF1B110C),
        );
        // Highlights.
        canvas.drawCircle(
          Offset(ex - 0.6 * s, eyeY - 1.8 * s),
          1.8 * s,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(
          Offset(ex + 2.2 * s, eyeY + 2.2 * s),
          0.85 * s,
          Paint()..color = Colors.white.withAlpha(220),
        );
        canvas.restore();
        // Eye outline.
        canvas.drawOval(
          eyeRect,
          Paint()
            ..color = inkSoft
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1 * s,
        );
        // Upper lash line.
        canvas.drawPath(
          Path()
            ..moveTo(eyeRect.left - 0.4 * s, eyeY - 1.0 * s)
            ..quadraticBezierTo(
              ex,
              eyeRect.top - 1.0 * s,
              eyeRect.right + 0.4 * s,
              eyeY - 1.6 * s,
            ),
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.7 * s
            ..strokeCap = StrokeCap.round,
        );
        // Outer lash flick.
        final outerX = side < 0 ? eyeRect.left : eyeRect.right;
        canvas.drawLine(
          Offset(outerX, eyeY - 1.4 * s),
          Offset(outerX + side * 1.2 * s, eyeY - 2.6 * s),
          Paint()
            ..color = ink
            ..strokeWidth = 1.1 * s
            ..strokeCap = StrokeCap.round,
        );
        // Lower lash.
        canvas.drawArc(
          eyeRect.inflate(0.2 * s),
          0.15 * math.pi,
          0.7 * math.pi,
          false,
          Paint()
            ..color = inkSoft.withAlpha(150)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.7 * s
            ..strokeCap = StrokeCap.round,
        );
        // Eyelid crease.
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(ex + 0.4 * s, eyeY - 2.4 * s),
            width: 7.8 * s,
            height: 4.2 * s,
          ),
          math.pi * 1.12,
          math.pi * 0.76,
          false,
          Paint()
            ..color = skinDeep.withAlpha(120)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8 * s
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    // Nose.
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(hx + faceShift + 1.0 * s, hy + 8.2 * s),
        width: 2.4 * s,
        height: 2.0 * s,
      ),
      math.pi * 0.2,
      math.pi * 0.65,
      false,
      Paint()
        ..color = skinDeep.withAlpha(170)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9 * s
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      Offset(hx + faceShift + 0.4 * s, hy + 8.0 * s),
      0.5 * s,
      Paint()..color = skinLight.withAlpha(180),
    );

    // Mouth.
    final mouthCx = hx + faceShift + 0.8 * s;
    final mouthCy = hy + 12.8 * s;
    if (smileStyle == 1) {
      // Gentle closed smile.
      canvas.drawPath(
        Path()
          ..moveTo(mouthCx - 2.8 * s, mouthCy - 0.2 * s)
          ..quadraticBezierTo(
            mouthCx,
            mouthCy + 2.2 * s,
            mouthCx + 2.8 * s,
            mouthCy - 0.2 * s,
          ),
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2 * s
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(mouthCx, mouthCy + 1.8 * s),
          width: 3.6 * s,
          height: 1.8 * s,
        ),
        0.15 * math.pi,
        0.7 * math.pi,
        false,
        Paint()
          ..color = skinDeep.withAlpha(130)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8 * s
          ..strokeCap = StrokeCap.round,
      );
    } else {
      final mouthW = smileStyle == 2 ? 5.2 * s : 6.8 * s;
      final mouthH = smileStyle == 2 ? 3.3 * s : 4.6 * s;
      final mouthRect = Rect.fromCenter(
        center: Offset(mouthCx, mouthCy),
        width: mouthW,
        height: mouthH,
      );
      final mouthPath = Path()
        ..moveTo(mouthRect.left, mouthRect.top + 0.5 * s)
        ..quadraticBezierTo(
          mouthCx,
          mouthRect.top - 0.4 * s,
          mouthRect.right,
          mouthRect.top + 0.5 * s,
        )
        ..quadraticBezierTo(
          mouthCx + mouthW * 0.44,
          mouthRect.bottom,
          mouthCx,
          mouthRect.bottom,
        )
        ..quadraticBezierTo(
          mouthCx - mouthW * 0.44,
          mouthRect.bottom,
          mouthRect.left,
          mouthRect.top + 0.5 * s,
        )
        ..close();
      canvas.drawPath(mouthPath, Paint()..color = const Color(0xFF6E2A27));
      canvas.save();
      canvas.clipPath(mouthPath);
      // Tongue.
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(mouthCx + 0.2 * s, mouthRect.bottom - 0.4 * s),
          width: mouthW * 0.68,
          height: mouthH * 0.62,
        ),
        Paint()..color = const Color(0xFFF08F8F),
      );
      // Upper teeth strip.
      canvas.drawRect(
        Rect.fromLTRB(
          mouthRect.left,
          mouthRect.top,
          mouthRect.right,
          mouthRect.top + 1.1 * s,
        ),
        Paint()..color = const Color(0xFFFFFBF4),
      );
      canvas.restore();
      canvas.drawPath(
        mouthPath,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0 * s
          ..strokeJoin = StrokeJoin.round,
      );
      // Lower lip highlight.
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(mouthCx, mouthRect.bottom + 0.2 * s),
          width: mouthW * 0.55,
          height: 1.6 * s,
        ),
        0.15 * math.pi,
        0.7 * math.pi,
        false,
        Paint()
          ..color = skinLight.withAlpha(150)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7 * s
          ..strokeCap = StrokeCap.round,
      );
    }

    // ---- Front hair --------------------------------------------------------
    void fillHair(Path path, {Color? color}) {
      canvas.drawPath(path, Paint()..color = color ?? hairBase);
      canvas.drawPath(
        path,
        Paint()
          ..color = inkSoft
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2 * s
          ..strokeJoin = StrokeJoin.round,
      );
    }

    void hairHighlight(
      Offset from,
      Offset control,
      Offset to, {
      double width = 1.3,
    }) {
      canvas.drawPath(
        Path()
          ..moveTo(from.dx, from.dy)
          ..quadraticBezierTo(control.dx, control.dy, to.dx, to.dy),
        Paint()
          ..color = hairLight.withAlpha(175)
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * s
          ..strokeCap = StrokeCap.round,
      );
    }

    switch (style) {
      case 1:
        // Neat side-part: smooth crown and a swept fringe.
        final crown = Path()
          ..moveTo(hx - 18.0 * s, hy - 1.0 * s)
          ..cubicTo(
            hx - 20.5 * s,
            hy - 12.0 * s,
            hx - 10.0 * s,
            hy - 20.5 * s,
            hx,
            hy - 20.0 * s,
          )
          ..cubicTo(
            hx + 11.0 * s,
            hy - 21.0 * s,
            hx + 21.0 * s,
            hy - 12.0 * s,
            hx + 18.0 * s,
            hy - 1.5 * s,
          )
          ..lineTo(hx + 15.5 * s, hy + 2.0 * s)
          ..lineTo(hx + 14.5 * s, hy + 6.5 * s)
          ..lineTo(hx + 12.0 * s, hy + 1.5 * s)
          ..quadraticBezierTo(
            hx + 10.0 * s,
            hy - 4.0 * s,
            hx + 4.0 * s,
            hy - 5.5 * s,
          )
          ..quadraticBezierTo(
            hx - 2.0 * s,
            hy - 7.0 * s,
            hx - 8.0 * s,
            hy - 2.0 * s,
          )
          ..quadraticBezierTo(
            hx - 12.0 * s,
            hy + 1.0 * s,
            hx - 15.0 * s,
            hy + 5.5 * s,
          )
          ..lineTo(hx - 16.0 * s, hy + 1.0 * s)
          ..close();
        fillHair(crown);
        hairHighlight(
          Offset(hx - 8.0 * s, hy - 14.0 * s),
          Offset(hx + 2.0 * s, hy - 17.0 * s),
          Offset(hx + 12.0 * s, hy - 10.0 * s),
          width: 1.6,
        );
        hairHighlight(
          Offset(hx - 4.0 * s, hy - 9.0 * s),
          Offset(hx + 4.0 * s, hy - 10.0 * s),
          Offset(hx + 10.0 * s, hy - 5.0 * s),
          width: 1.1,
        );
        break;
      case 2:
        // Bob: straight-ish bangs and side locks to the jaw.
        final crown = Path()
          ..moveTo(hx - 18.5 * s, hy - 1.0 * s)
          ..cubicTo(
            hx - 21.0 * s,
            hy - 12.0 * s,
            hx - 10.0 * s,
            hy - 21.0 * s,
            hx,
            hy - 20.5 * s,
          )
          ..cubicTo(
            hx + 11.0 * s,
            hy - 21.0 * s,
            hx + 21.0 * s,
            hy - 12.0 * s,
            hx + 18.5 * s,
            hy - 1.0 * s,
          )
          ..lineTo(hx + 17.0 * s, hy + 12.0 * s)
          ..quadraticBezierTo(
            hx + 14.0 * s,
            hy + 14.0 * s,
            hx + 12.5 * s,
            hy + 10.0 * s,
          )
          ..lineTo(hx + 12.0 * s, hy + 1.0 * s)
          ..quadraticBezierTo(
            hx + 10.0 * s,
            hy - 3.0 * s,
            hx + 7.0 * s,
            hy - 1.0 * s,
          )
          ..quadraticBezierTo(
            hx + 6.0 * s,
            hy - 4.0 * s,
            hx + 3.0 * s,
            hy - 1.5 * s,
          )
          ..quadraticBezierTo(
            hx + 1.0 * s,
            hy - 4.0 * s,
            hx - 2.0 * s,
            hy - 1.0 * s,
          )
          ..quadraticBezierTo(
            hx - 4.0 * s,
            hy - 4.0 * s,
            hx - 7.0 * s,
            hy - 1.0 * s,
          )
          ..quadraticBezierTo(
            hx - 9.0 * s,
            hy - 3.0 * s,
            hx - 12.0 * s,
            hy + 1.0 * s,
          )
          ..lineTo(hx - 12.5 * s, hy + 10.0 * s)
          ..quadraticBezierTo(
            hx - 14.0 * s,
            hy + 14.0 * s,
            hx - 17.0 * s,
            hy + 12.0 * s,
          )
          ..close();
        fillHair(crown);
        hairHighlight(
          Offset(hx - 10.0 * s, hy - 13.0 * s),
          Offset(hx, hy - 17.0 * s),
          Offset(hx + 10.0 * s, hy - 12.0 * s),
          width: 1.6,
        );
        // Hair clip.
        canvas.save();
        canvas.translate(hx + 12.5 * s, hy - 4.0 * s);
        canvas.rotate(-0.35);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: 4.2 * s,
              height: 1.8 * s,
            ),
            Radius.circular(0.9 * s),
          ),
          Paint()..color = accent,
        );
        canvas.restore();
        break;
      case 3:
        // Bun: center-parted bangs and side strands.
        final crown = Path()
          ..moveTo(hx - 18.0 * s, hy - 1.0 * s)
          ..cubicTo(
            hx - 20.5 * s,
            hy - 12.0 * s,
            hx - 10.0 * s,
            hy - 20.5 * s,
            hx,
            hy - 20.0 * s,
          )
          ..cubicTo(
            hx + 11.0 * s,
            hy - 21.0 * s,
            hx + 21.0 * s,
            hy - 12.0 * s,
            hx + 18.0 * s,
            hy - 1.5 * s,
          )
          ..lineTo(hx + 15.5 * s, hy + 2.0 * s)
          ..lineTo(hx + 14.5 * s, hy + 7.0 * s)
          ..lineTo(hx + 12.0 * s, hy + 1.5 * s)
          ..quadraticBezierTo(
            hx + 8.0 * s,
            hy - 5.0 * s,
            hx + 1.0 * s,
            hy - 7.0 * s,
          )
          ..quadraticBezierTo(
            hx + 3.0 * s,
            hy - 3.0 * s,
            hx + 1.5 * s,
            hy + 0.5 * s,
          )
          ..quadraticBezierTo(
            hx - 2.0 * s,
            hy - 4.0 * s,
            hx - 1.0 * s,
            hy - 7.0 * s,
          )
          ..quadraticBezierTo(
            hx - 8.0 * s,
            hy - 5.0 * s,
            hx - 12.0 * s,
            hy + 1.5 * s,
          )
          ..lineTo(hx - 14.5 * s, hy + 7.0 * s)
          ..lineTo(hx - 15.5 * s, hy + 2.0 * s)
          ..close();
        fillHair(crown);
        hairHighlight(
          Offset(hx - 9.0 * s, hy - 14.0 * s),
          Offset(hx - 2.0 * s, hy - 17.0 * s),
          Offset(hx + 6.0 * s, hy - 14.0 * s),
          width: 1.5,
        );
        // Small earrings.
        for (final side in const [-1.0, 1.0]) {
          canvas.drawCircle(
            Offset(hx + side * 17.0 * s, hy + 7.2 * s),
            1.1 * s,
            Paint()..color = accent,
          );
        }
        break;
      case 4:
        // Long hair: center-parted fringe and long side locks.
        final crown = Path()
          ..moveTo(hx - 18.5 * s, hy - 1.0 * s)
          ..cubicTo(
            hx - 21.0 * s,
            hy - 12.0 * s,
            hx - 10.0 * s,
            hy - 21.0 * s,
            hx,
            hy - 20.5 * s,
          )
          ..cubicTo(
            hx + 11.0 * s,
            hy - 21.0 * s,
            hx + 21.0 * s,
            hy - 12.0 * s,
            hx + 18.5 * s,
            hy - 1.0 * s,
          )
          ..lineTo(hx + 17.0 * s, hy + 16.0 * s)
          ..quadraticBezierTo(
            hx + 14.0 * s,
            hy + 19.0 * s,
            hx + 12.5 * s,
            hy + 14.0 * s,
          )
          ..lineTo(hx + 12.0 * s, hy + 1.0 * s)
          ..quadraticBezierTo(
            hx + 8.0 * s,
            hy - 5.0 * s,
            hx + 1.0 * s,
            hy - 7.0 * s,
          )
          ..quadraticBezierTo(
            hx + 3.0 * s,
            hy - 3.0 * s,
            hx + 1.5 * s,
            hy + 0.5 * s,
          )
          ..quadraticBezierTo(
            hx - 2.0 * s,
            hy - 4.0 * s,
            hx - 1.0 * s,
            hy - 7.0 * s,
          )
          ..quadraticBezierTo(
            hx - 8.0 * s,
            hy - 5.0 * s,
            hx - 12.0 * s,
            hy + 1.0 * s,
          )
          ..lineTo(hx - 12.5 * s, hy + 14.0 * s)
          ..quadraticBezierTo(
            hx - 14.0 * s,
            hy + 19.0 * s,
            hx - 17.0 * s,
            hy + 16.0 * s,
          )
          ..close();
        fillHair(crown);
        hairHighlight(
          Offset(hx - 10.0 * s, hy - 13.0 * s),
          Offset(hx, hy - 17.0 * s),
          Offset(hx + 10.0 * s, hy - 12.0 * s),
          width: 1.6,
        );
        hairHighlight(
          Offset(hx - 15.0 * s, hy + 2.0 * s),
          Offset(hx - 15.5 * s, hy + 9.0 * s),
          Offset(hx - 14.0 * s, hy + 15.0 * s),
          width: 1.0,
        );
        hairHighlight(
          Offset(hx + 15.0 * s, hy + 2.0 * s),
          Offset(hx + 15.5 * s, hy + 9.0 * s),
          Offset(hx + 14.0 * s, hy + 15.0 * s),
          width: 1.0,
        );
        break;
      default:
        // Messy spiky hair: layered crown, feathered bangs and stray tufts.
        final crown = Path()
          ..moveTo(hx - 18.0 * s, hy - 2.0 * s)
          ..cubicTo(
            hx - 20.5 * s,
            hy - 13.0 * s,
            hx - 9.0 * s,
            hy - 21.5 * s,
            hx + 1.0 * s,
            hy - 20.0 * s,
          )
          ..cubicTo(
            hx + 12.0 * s,
            hy - 21.5 * s,
            hx + 20.5 * s,
            hy - 13.0 * s,
            hx + 18.0 * s,
            hy - 2.5 * s,
          )
          ..quadraticBezierTo(
            hx + 12.0 * s,
            hy - 8.0 * s,
            hx + 6.0 * s,
            hy - 7.0 * s,
          )
          ..quadraticBezierTo(hx, hy - 6.5 * s, hx - 6.0 * s, hy - 7.5 * s)
          ..quadraticBezierTo(
            hx - 12.0 * s,
            hy - 8.0 * s,
            hx - 18.0 * s,
            hy - 2.0 * s,
          )
          ..close();
        fillHair(crown);

        // Feathered fringe locks with small gaps that show the forehead.
        final lockA = Path()
          ..moveTo(hx + 11.0 * s, hy - 9.0 * s)
          ..quadraticBezierTo(
            hx + 14.5 * s,
            hy - 3.0 * s,
            hx + 13.0 * s,
            hy + 1.0 * s,
          )
          ..quadraticBezierTo(
            hx + 9.5 * s,
            hy - 4.0 * s,
            hx + 6.0 * s,
            hy - 7.0 * s,
          )
          ..close();
        fillHair(lockA);
        final lockB = Path()
          ..moveTo(hx + 5.5 * s, hy - 10.0 * s)
          ..quadraticBezierTo(
            hx + 8.0 * s,
            hy - 4.0 * s,
            hx + 6.5 * s,
            hy + 2.5 * s,
          )
          ..quadraticBezierTo(
            hx + 3.0 * s,
            hy - 4.0 * s,
            hx + 1.0 * s,
            hy - 7.5 * s,
          )
          ..close();
        fillHair(lockB);
        final lockC = Path()
          ..moveTo(hx + 0.5 * s, hy - 10.5 * s)
          ..quadraticBezierTo(
            hx + 2.5 * s,
            hy - 4.0 * s,
            hx + 1.0 * s,
            hy + 3.0 * s,
          )
          ..quadraticBezierTo(
            hx - 2.5 * s,
            hy - 4.0 * s,
            hx - 4.5 * s,
            hy - 7.5 * s,
          )
          ..close();
        fillHair(lockC);
        final lockD = Path()
          ..moveTo(hx - 5.0 * s, hy - 10.0 * s)
          ..quadraticBezierTo(
            hx - 4.0 * s,
            hy - 4.0 * s,
            hx - 5.5 * s,
            hy + 1.0 * s,
          )
          ..quadraticBezierTo(
            hx - 8.0 * s,
            hy - 4.0 * s,
            hx - 9.5 * s,
            hy - 6.5 * s,
          )
          ..close();
        fillHair(lockD);
        final lockE = Path()
          ..moveTo(hx - 10.0 * s, hy - 9.0 * s)
          ..quadraticBezierTo(
            hx - 12.0 * s,
            hy - 3.0 * s,
            hx - 13.5 * s,
            hy + 2.0 * s,
          )
          ..quadraticBezierTo(
            hx - 14.5 * s,
            hy - 4.0 * s,
            hx - 14.5 * s,
            hy - 6.0 * s,
          )
          ..close();
        fillHair(lockE);

        // Sideburn locks in front of the ears.
        for (final side in const [-1.0, 1.0]) {
          final sideburn = Path()
            ..moveTo(hx + side * 17.0 * s, hy - 2.0 * s)
            ..quadraticBezierTo(
              hx + side * 17.5 * s,
              hy + 4.0 * s,
              hx + side * 15.5 * s,
              hy + 8.5 * s,
            )
            ..quadraticBezierTo(
              hx + side * 14.5 * s,
              hy + 3.0 * s,
              hx + side * 14.0 * s,
              hy - 1.0 * s,
            )
            ..close();
          fillHair(sideburn);
        }

        // Small stray tufts on the crown.
        final tufts = Path()
          ..moveTo(hx - 8.0 * s, hy - 18.0 * s)
          ..quadraticBezierTo(
            hx - 10.5 * s,
            hy - 21.0 * s,
            hx - 11.0 * s,
            hy - 22.5 * s,
          )
          ..quadraticBezierTo(
            hx - 7.0 * s,
            hy - 20.0 * s,
            hx - 3.5 * s,
            hy - 19.5 * s,
          )
          ..close()
          ..moveTo(hx + 1.0 * s, hy - 19.5 * s)
          ..quadraticBezierTo(
            hx + 3.0 * s,
            hy - 22.0 * s,
            hx + 5.5 * s,
            hy - 23.5 * s,
          )
          ..quadraticBezierTo(
            hx + 5.5 * s,
            hy - 20.0 * s,
            hx + 8.0 * s,
            hy - 18.5 * s,
          )
          ..close()
          ..moveTo(hx + 9.5 * s, hy - 17.0 * s)
          ..quadraticBezierTo(
            hx + 12.5 * s,
            hy - 19.0 * s,
            hx + 14.5 * s,
            hy - 19.0 * s,
          )
          ..quadraticBezierTo(
            hx + 13.0 * s,
            hy - 16.0 * s,
            hx + 13.5 * s,
            hy - 13.5 * s,
          )
          ..close();
        fillHair(tufts);

        // Glossy highlights that follow the hair flow.
        hairHighlight(
          Offset(hx - 9.0 * s, hy - 14.0 * s),
          Offset(hx - 1.0 * s, hy - 18.0 * s),
          Offset(hx + 9.0 * s, hy - 14.0 * s),
          width: 1.5,
        );
        hairHighlight(
          Offset(hx + 3.0 * s, hy - 9.0 * s),
          Offset(hx + 4.5 * s, hy - 6.0 * s),
          Offset(hx + 4.0 * s, hy - 2.0 * s),
          width: 0.9,
        );
        hairHighlight(
          Offset(hx + 10.0 * s, hy - 8.0 * s),
          Offset(hx + 11.5 * s, hy - 4.0 * s),
          Offset(hx + 11.0 * s, hy - 1.0 * s),
          width: 0.9,
        );
        canvas.drawPath(
          Path()
            ..moveTo(hx - 12.0 * s, hy - 8.0 * s)
            ..quadraticBezierTo(
              hx - 8.0 * s,
              hy - 11.0 * s,
              hx - 4.0 * s,
              hy - 11.0 * s,
            ),
          Paint()
            ..color = hairDark.withAlpha(150)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0 * s
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawPath(
          Path()
            ..moveTo(hx + 7.0 * s, hy - 10.0 * s)
            ..quadraticBezierTo(
              hx + 9.5 * s,
              hy - 6.0 * s,
              hx + 9.5 * s,
              hy - 2.0 * s,
            ),
          Paint()
            ..color = hairDark.withAlpha(150)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0 * s
            ..strokeCap = StrokeCap.round,
        );
        break;
    }

    // Eyebrows sit softly over the fringe so the expression reads clearly.
    final browY = eyeY - 5.4 * s;
    for (final side in const [-1.0, 1.0]) {
      final ex = hx + faceShift + side * 7.1 * s;
      final browPaint = Paint()
        ..color = hairDark.withAlpha(225)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (style == 2 || style == 4 ? 1.05 : 1.25) * s
        ..strokeCap = StrokeCap.round;
      // Gentle upward arch, shorter toward the outer corners.
      canvas.drawPath(
        Path()
          ..moveTo(ex - 3.0 * s, browY + 0.7 * s)
          ..quadraticBezierTo(ex, browY - 1.2 * s, ex + 3.0 * s, browY),
        browPaint,
      );
    }

    // Glasses for the neat side-part variant.
    if (style == 1) {
      final lensPaint = Paint()..color = const Color(0xFFBFE3F2).withAlpha(35);
      final framePaint = Paint()
        ..color = inkSoft
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0 * s;
      for (final side in const [-1.0, 1.0]) {
        final lens = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(hx + faceShift + side * 7.1 * s, eyeY),
            width: 9.0 * s,
            height: 8.6 * s,
          ),
          Radius.circular(2.6 * s),
        );
        canvas.drawRRect(lens, lensPaint);
        canvas.drawRRect(lens, framePaint);
        // Temple arm to the ear.
        canvas.drawLine(
          Offset(hx + faceShift + side * 11.6 * s, eyeY - 0.8 * s),
          Offset(hx + side * 17.0 * s, eyeY - 0.2 * s),
          framePaint,
        );
      }
      canvas.drawLine(
        Offset(hx + faceShift - 2.6 * s, eyeY - 0.4 * s),
        Offset(hx + faceShift + 2.6 * s, eyeY - 0.4 * s),
        framePaint,
      );
    }
  }

  canvas.restore();
}

void _drawSneaker(Canvas canvas, double s, Color accent, Color ink) {
  // Origin is the ankle; the shoe points forward (+x).
  final sole = RRect.fromRectAndRadius(
    Rect.fromLTWH(-4.0 * s, 2.8 * s, 11.2 * s, 2.2 * s),
    Radius.circular(1.1 * s),
  );
  canvas.drawRRect(sole, Paint()..color = const Color(0xFFF7F3EA));
  canvas.drawRRect(
    sole,
    Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0 * s,
  );
  // Tread lines.
  for (var i = 0; i < 3; i++) {
    final x = (-1.6 + i * 2.8) * s;
    canvas.drawLine(
      Offset(x, 3.6 * s),
      Offset(x + 1.2 * s, 3.6 * s),
      Paint()
        ..color = ink.withAlpha(90)
        ..strokeWidth = 0.6 * s,
    );
  }
  final upper = RRect.fromRectAndRadius(
    Rect.fromLTWH(-3.6 * s, -1.2 * s, 10.2 * s, 4.4 * s),
    Radius.circular(2.2 * s),
  );
  canvas.drawRRect(upper, Paint()..color = const Color(0xFFF2EEE6));
  canvas.drawRRect(
    upper,
    Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1 * s,
  );
  // Toe cap.
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(4.4 * s, 1.2 * s),
      width: 4.6 * s,
      height: 3.4 * s,
    ),
    Paint()..color = const Color(0xFFD8DCE2),
  );
  // Heel tab.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(-3.8 * s, -1.6 * s, 2.0 * s, 3.0 * s),
      Radius.circular(0.8 * s),
    ),
    Paint()..color = accent.withAlpha(220),
  );
  // Side stripe.
  canvas.drawLine(
    Offset(-1.8 * s, 1.4 * s),
    Offset(2.6 * s, 0.8 * s),
    Paint()
      ..color = accent
      ..strokeWidth = 1.1 * s
      ..strokeCap = StrokeCap.round,
  );
  // Laces.
  for (var i = 0; i < 2; i++) {
    final x = (0.2 + i * 1.6) * s;
    canvas.drawLine(
      Offset(x, -0.8 * s),
      Offset(x + 1.2 * s, 0.4 * s),
      Paint()
        ..color = inkSoftColor(ink)
        ..strokeWidth = 0.7 * s
        ..strokeCap = StrokeCap.round,
    );
  }
}

Color inkSoftColor(Color ink) => Color.lerp(ink, Colors.white, 0.35)!;

void _drawShirtPattern(
  Canvas canvas,
  Offset center,
  OutfitPattern pattern,
  Color accent,
  double s,
) {
  final stroke = Paint()
    ..color = accent
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5 * s
    ..strokeCap = StrokeCap.round;

  switch (pattern) {
    case OutfitPattern.solid:
      break;
    case OutfitPattern.stripe:
      canvas.drawLine(
        Offset(center.dx - 3.4 * s, center.dy),
        Offset(center.dx + 3.4 * s, center.dy),
        stroke,
      );
      canvas.drawLine(
        Offset(center.dx - 2.8 * s, center.dy + 2.2 * s),
        Offset(center.dx + 2.8 * s, center.dy + 2.2 * s),
        stroke..strokeWidth = 1.0 * s,
      );
      break;
    case OutfitPattern.pocket:
      final pocket = RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: 4.4 * s, height: 3.8 * s),
        Radius.circular(1.0 * s),
      );
      canvas.drawRRect(pocket, stroke);
      break;
    case OutfitPattern.star:
      _drawStar(canvas, center, 3.2 * s, accent);
      break;
    case OutfitPattern.heart:
      _drawHeart(canvas, center, 3.2 * s, accent);
      break;
    case OutfitPattern.trim:
      canvas.drawLine(
        Offset(center.dx - 4.0 * s, center.dy - 3.0 * s),
        Offset(center.dx - 4.0 * s, center.dy + 7.5 * s),
        stroke,
      );
      canvas.drawLine(
        Offset(center.dx + 4.0 * s, center.dy - 3.0 * s),
        Offset(center.dx + 4.0 * s, center.dy + 7.5 * s),
        stroke,
      );
      break;
  }
}

void _drawPantsDetail(
  Canvas canvas,
  Offset center,
  OutfitPattern pattern,
  Color accent,
  double s, {
  required double side,
}) {
  final stroke = Paint()
    ..color = accent
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2 * s
    ..strokeCap = StrokeCap.round;
  final spot = Offset(center.dx + side * 1.6 * s, center.dy);

  switch (pattern) {
    case OutfitPattern.solid:
      break;
    case OutfitPattern.trim:
      canvas.drawLine(
        Offset(spot.dx + side * 2.2 * s, spot.dy - 4.2 * s),
        Offset(spot.dx + side * 2.2 * s, spot.dy + 4.2 * s),
        stroke,
      );
      break;
    case OutfitPattern.stripe:
      canvas.drawLine(
        Offset(spot.dx - 2.2 * s, spot.dy),
        Offset(spot.dx + 2.2 * s, spot.dy - 0.4 * s),
        stroke,
      );
      break;
    case OutfitPattern.pocket:
      canvas.drawCircle(spot, 1.2 * s, Paint()..color = accent);
      break;
    case OutfitPattern.star:
      _drawStar(canvas, spot, 2.1 * s, accent);
      break;
    case OutfitPattern.heart:
      _drawHeart(canvas, spot, 2.1 * s, accent);
      break;
  }
}

void _drawStar(Canvas canvas, Offset center, double radius, Color color) {
  final path = Path();
  for (var i = 0; i < 10; i++) {
    final angle = -math.pi / 2 + i * math.pi / 5;
    final r = i.isEven ? radius : radius * 0.44;
    final point = Offset(
      center.dx + math.cos(angle) * r,
      center.dy + math.sin(angle) * r,
    );
    if (i == 0) {
      path.moveTo(point.dx, point.dy);
    } else {
      path.lineTo(point.dx, point.dy);
    }
  }
  path.close();
  canvas.drawPath(path, Paint()..color = color);
}

/// Draws a small hand torch and its soft light cone in the facing direction,
/// matching the figure drawn by [drawStickFigure] in the same box.
void paintHandFlashlight(
  Canvas canvas, {
  required double width,
  required double height,
  required double facing,
  required double amount,
  bool showBeam = true,
}) {
  final t = amount.clamp(0.0, 1.0).toDouble();
  if (t <= 0.01) return;
  final s = height / 96;
  final cx = width / 2;
  final dir = facing >= 0 ? 1.0 : -1.0;
  final hand = Offset(cx + dir * 9.0 * s, 51.5 * s);
  final reach = (width * 1.15 + 62 * s) * (0.35 + 0.65 * t);
  final spread = 26 * s * (0.55 + 0.45 * t);
  final lens = Offset(hand.dx + dir * 6.0 * s, hand.dy);
  if (showBeam) {
    // Soft cone of light spreading ahead of the torch.
    final beam = Path()
      ..moveTo(lens.dx, lens.dy - 1.6 * s)
      ..lineTo(lens.dx + dir * reach, hand.dy - spread)
      ..lineTo(lens.dx + dir * reach, hand.dy + spread)
      ..lineTo(lens.dx, lens.dy + 2.0 * s)
      ..close();
    final beamRect = Rect.fromPoints(
      Offset(lens.dx, hand.dy - spread),
      Offset(lens.dx + dir * reach, hand.dy + spread),
    );
    canvas.drawPath(
      beam,
      Paint()
        ..shader = LinearGradient(
          begin: dir >= 0 ? Alignment.centerLeft : Alignment.centerRight,
          end: dir >= 0 ? Alignment.centerRight : Alignment.centerLeft,
          colors: [
            Color.fromRGBO(255, 240, 178, 0.52 * t),
            Color.fromRGBO(255, 240, 178, 0.0),
          ],
        ).createShader(beamRect),
    );
    // Warm halo around the lens.
    canvas.drawCircle(
      lens,
      10 * s,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Color.fromRGBO(255, 246, 200, 0.50 * t),
            Color.fromRGBO(255, 246, 200, 0.0),
          ],
        ).createShader(Rect.fromCircle(center: lens, radius: 10 * s)),
    );
  }
  // Torch body and bright lens.
  final body = RRect.fromRectAndRadius(
    Rect.fromCenter(
      center: Offset(hand.dx + dir * 2.2 * s, hand.dy),
      width: 7.4 * s,
      height: 3.2 * s,
    ),
    Radius.circular(1.4 * s),
  );
  canvas.drawRRect(body, Paint()..color = const Color(0xFF262B31));
  canvas.drawCircle(lens, 1.7 * s, Paint()..color = const Color(0xFFFFF7D6));
}

void _drawHeart(Canvas canvas, Offset center, double radius, Color color) {
  final path = Path()
    ..moveTo(center.dx, center.dy + radius * 0.75)
    ..cubicTo(
      center.dx - radius * 1.4,
      center.dy - radius * 0.2,
      center.dx - radius * 0.7,
      center.dy - radius * 1.05,
      center.dx,
      center.dy - radius * 0.35,
    )
    ..cubicTo(
      center.dx + radius * 0.7,
      center.dy - radius * 1.05,
      center.dx + radius * 1.4,
      center.dy - radius * 0.2,
      center.dx,
      center.dy + radius * 0.75,
    )
    ..close();
  canvas.drawPath(path, Paint()..color = color);
}
