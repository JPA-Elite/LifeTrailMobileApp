import 'dart:ui';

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
