import 'dart:math' as math;
import 'package:flutter/painting.dart';

/// Kinds of weather that can roll over the town.
enum TownWeather { sunny, cloudy, rain, snow, windy, spring }

extension TownWeatherInfo on TownWeather {
  String get label => switch (this) {
    TownWeather.sunny => 'Sunny',
    TownWeather.cloudy => 'Cloudy',
    TownWeather.rain => 'Rainy',
    TownWeather.snow => 'Snowy',
    TownWeather.windy => 'Windy',
    TownWeather.spring => 'Spring',
  };

  String get sentence => switch (this) {
    TownWeather.sunny => 'Warm sunlight floods the town.',
    TownWeather.cloudy => 'Grey clouds roll across the sky.',
    TownWeather.rain => 'Rain starts to fall.',
    TownWeather.snow => 'Soft snow drifts down.',
    TownWeather.windy => 'A strong wind sweeps through town.',
    TownWeather.spring => 'Spring petals drift through the air.',
  };
}

/// Random weather with sunny as the normal weather and a soft fade.
///
/// Sunny is the default. Each weather roll gives every other weather a 10%
/// chance to show (sunny keeps the remaining 50%). A special weather lasts
/// one in-game hour (60 game minutes), then the sky fades back to sunny.
///
/// [paint] draws the whole effect (colour wash, light and particles) over
/// the game canvas, so it works in both the first-person view and the
/// top-down map. Everything scales with [fade], so weather eases in and out.
class WeatherSystem {
  WeatherSystem({math.Random? random, this.onChanged})
    : _rng = random ?? math.Random() {
    kind = TownWeather.sunny;
    fade = 0;
    _hold = _nextHold();
  }

  final math.Random _rng;
  final void Function(TownWeather kind)? onChanged;

  /// The normal weather that shows most of the time and returns after a
  /// special weather ends.
  static const TownWeather normalKind = TownWeather.sunny;

  /// Chance (0..1) for each non-normal weather to start on a weather roll.
  static const double specialChance = 0.10;

  /// How long a special weather lasts on the in-game clock before the weather
  /// fades back to [normalKind].
  static const int specialDurationMinutes = 60;

  /// Real seconds a normal spell waits before the next weather roll.
  static const double minHold = 32;
  static const double maxHold = 68;

  /// Seconds for the old weather to fade out and the new one to fade in.
  static const double fadeSeconds = 2.4;

  /// The other weathers that can appear at random. [normalKind] is not in
  /// this list.
  static const List<TownWeather> specialKinds = [
    TownWeather.cloudy,
    TownWeather.rain,
    TownWeather.snow,
    TownWeather.windy,
    TownWeather.spring,
  ];

  TownWeather kind = TownWeather.sunny;

  /// 0 = absent, 1 = full strength. All visuals scale by this.
  double fade = 0;

  double _hold = 0;
  bool _fadingOut = false;
  TownWeather _nextKind = TownWeather.sunny;
  int _clockMinutes = 0;
  int? _specialStartClock;

  double _nextHold() => minHold + _rng.nextDouble() * (maxHold - minHold);

  TownWeather _rollNext() {
    final roll = _rng.nextDouble();
    final index = (roll / specialChance).floor();
    if (index < specialKinds.length) return specialKinds[index];
    return normalKind;
  }

  /// Feeds the current in-game clock (total minutes since Day 1 00:00) so a
  /// special weather can return to normal after one in-game hour.
  void setClockMinutes(int totalMinutes) {
    _clockMinutes = totalMinutes;
    final start = _specialStartClock;
    if (start != null && totalMinutes < start) {
      // New game or loaded save: count the hour from the current moment.
      _specialStartClock = totalMinutes;
    }
  }

  /// Jumps straight to [kind] at full strength (tests and screenshots).
  void setWeather(TownWeather value) {
    kind = value;
    fade = 1;
    _fadingOut = false;
    _nextKind = value;
    _hold = _nextHold();
    _specialStartClock = value == normalKind ? null : _clockMinutes;
  }

  void update(double dt) {
    if (dt <= 0) return;
    if (_fadingOut) {
      fade -= dt / fadeSeconds;
      if (fade > 0) return;
      fade = 0;
      _fadingOut = false;
      kind = _nextKind;
      _specialStartClock = kind == normalKind ? null : _clockMinutes;
      _hold = _nextHold();
      onChanged?.call(kind);
      return;
    }
    if (fade < 1) fade = math.min(1.0, fade + dt / fadeSeconds);
    if (kind == normalKind) {
      _hold -= dt;
      if (_hold > 0) return;
      _hold = _nextHold();
      final next = _rollNext();
      if (next == normalKind) return;
      _nextKind = next;
      _fadingOut = true;
      return;
    }
    final start = _specialStartClock;
    if (start != null && _clockMinutes - start >= specialDurationMinutes) {
      _nextKind = normalKind;
      _fadingOut = true;
    }
  }

  void paint(Canvas canvas, Size size, double time) {
    if (fade <= 0.001 || size.width <= 0 || size.height <= 0) return;
    final f = fade.clamp(0.0, 1.0);
    canvas.save();
    switch (kind) {
      case TownWeather.sunny:
        // Normal weather: no overlay, so the plain scene stays clean.
        break;
      case TownWeather.cloudy:
        _paintCloudy(canvas, size, time, f);
      case TownWeather.rain:
        _paintRain(canvas, size, time, f);
      case TownWeather.snow:
        _paintSnow(canvas, size, time, f);
      case TownWeather.windy:
        _paintWindy(canvas, size, time, f);
      case TownWeather.spring:
        _paintSpring(canvas, size, time, f);
    }
    canvas.restore();
  }
}

// ---------------------------------------------------------------------------
// Particle data (fixed seeds, so the look is stable between frames)
// ---------------------------------------------------------------------------

class _RainDrop {
  const _RainDrop(this.x, this.y, this.speed, this.length, this.alpha);
  final double x, y, speed, length, alpha;
}

class _SnowFlake {
  const _SnowFlake(
    this.x,
    this.y,
    this.radius,
    this.speed,
    this.sway,
    this.phase,
    this.alpha,
  );
  final double x, y, radius, speed, sway, phase, alpha;
}

class _Gust {
  const _Gust(
    this.y,
    this.seed,
    this.speed,
    this.length,
    this.amp,
    this.alpha,
    this.phase,
  );
  final double y, seed, speed, length, amp, alpha, phase;
}

class _Leaf {
  const _Leaf(
    this.x,
    this.y,
    this.size,
    this.speed,
    this.spin,
    this.flutter,
    this.phase,
    this.colorIndex,
  );
  final double x, y, size, speed, spin, flutter, phase;
  final int colorIndex;
}

class _Petal {
  const _Petal(
    this.x,
    this.y,
    this.size,
    this.speed,
    this.sway,
    this.spin,
    this.phase,
    this.colorIndex,
  );
  final double x, y, size, speed, sway, spin, phase;
  final int colorIndex;
}

class _Mote {
  const _Mote(
    this.x,
    this.y,
    this.size,
    this.speed,
    this.drift,
    this.phase,
    this.alpha,
  );
  final double x, y, size, speed, drift, phase, alpha;
}

class _CloudShadow {
  const _CloudShadow(this.x, this.y, this.scale, this.speed, this.alpha);
  final double x, y, scale, speed, alpha;
}

final List<_RainDrop> _rainDrops = () {
  final r = math.Random(101);
  return List.generate(
    150,
    (_) => _RainDrop(
      r.nextDouble(),
      r.nextDouble(),
      0.9 + r.nextDouble() * 0.65,
      0.75 + r.nextDouble() * 0.6,
      0.26 + r.nextDouble() * 0.44,
    ),
  );
}();

final List<_SnowFlake> _snowFlakes = () {
  final r = math.Random(211);
  return List.generate(
    115,
    (_) => _SnowFlake(
      r.nextDouble(),
      r.nextDouble(),
      0.7 + r.nextDouble() * 1.6,
      0.055 + r.nextDouble() * 0.095,
      0.7 + r.nextDouble() * 1.2,
      r.nextDouble() * math.pi * 2,
      0.5 + r.nextDouble() * 0.45,
    ),
  );
}();

final List<_SnowFlake> _bigFlakes = () {
  final r = math.Random(223);
  return List.generate(
    8,
    (_) => _SnowFlake(
      r.nextDouble(),
      r.nextDouble(),
      3.2 + r.nextDouble() * 2.0,
      0.12 + r.nextDouble() * 0.08,
      0.5 + r.nextDouble() * 0.8,
      r.nextDouble() * math.pi * 2,
      0.30 + r.nextDouble() * 0.18,
    ),
  );
}();

final List<_Gust> _gusts = () {
  final r = math.Random(307);
  return List.generate(
    16,
    (_) => _Gust(
      0.04 + r.nextDouble() * 0.88,
      r.nextDouble(),
      0.55 + r.nextDouble() * 0.55,
      0.18 + r.nextDouble() * 0.32,
      7 + r.nextDouble() * 16,
      0.14 + r.nextDouble() * 0.18,
      r.nextDouble() * math.pi * 2,
    ),
  );
}();

const List<Color> _leafColors = [
  Color(0xFF7FA653),
  Color(0xFFD9A441),
  Color(0xFFC96F3B),
  Color(0xFF9C5B36),
  Color(0xFFA8C256),
];

final List<_Leaf> _leaves = () {
  final r = math.Random(331);
  return List.generate(
    26,
    (_) => _Leaf(
      r.nextDouble(),
      r.nextDouble(),
      4.0 + r.nextDouble() * 5.0,
      0.18 + r.nextDouble() * 0.24,
      1.5 + r.nextDouble() * 2.7,
      1.2 + r.nextDouble() * 1.4,
      r.nextDouble() * math.pi * 2,
      r.nextInt(_leafColors.length),
    ),
  );
}();

const List<Color> _petalColors = [
  Color(0xFFFFC2DA),
  Color(0xFFFFA8CB),
  Color(0xFFFFE3EF),
  Color(0xFFFF8FBF),
  Color(0xFFF7D7E8),
];

final List<_Petal> _petals = () {
  final r = math.Random(401);
  return List.generate(
    52,
    (_) => _Petal(
      r.nextDouble(),
      r.nextDouble(),
      3.6 + r.nextDouble() * 4.6,
      0.03 + r.nextDouble() * 0.035,
      0.7 + r.nextDouble() * 1.0,
      1.2 + r.nextDouble() * 2.2,
      r.nextDouble() * math.pi * 2,
      r.nextInt(_petalColors.length),
    ),
  );
}();

final List<_Mote> _motes = () {
  final r = math.Random(503);
  return List.generate(
    34,
    (_) => _Mote(
      r.nextDouble(),
      r.nextDouble(),
      0.9 + r.nextDouble() * 1.9,
      0.008 + r.nextDouble() * 0.012,
      -0.008 + r.nextDouble() * 0.016,
      r.nextDouble() * math.pi * 2,
      0.35 + r.nextDouble() * 0.5,
    ),
  );
}();

final List<_CloudShadow> _cloudShadows = () {
  final r = math.Random(607);
  return List.generate(
    6,
    (_) => _CloudShadow(
      r.nextDouble(),
      0.08 + r.nextDouble() * 0.70,
      0.55 + r.nextDouble() * 0.6,
      0.015 + r.nextDouble() * 0.025,
      0.05 + r.nextDouble() * 0.05,
    ),
  );
}();

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

double _wrap(double value, double span) => ((value % span) + span) % span;

double _h(int i, int salt) {
  final v = math.sin(i * 12.9898 + salt * 78.233) * 43758.5453;
  return v - v.floorToDouble();
}

double _scaleOf(Size size) => (size.shortestSide / 360).clamp(0.6, 2.0);

void _drawSparkle(Canvas canvas, Offset c, double r, Color color) {
  final thick = Paint()
    ..color = color
    ..strokeCap = StrokeCap.round
    ..strokeWidth = math.max(1.0, r * 0.22);
  canvas.drawLine(c + Offset(-r, 0), c + Offset(r, 0), thick);
  canvas.drawLine(c + Offset(0, -r), c + Offset(0, r), thick);
  final thin = Paint()
    ..color = color
    ..strokeCap = StrokeCap.round
    ..strokeWidth = math.max(0.8, r * 0.14);
  canvas.drawLine(
    c + Offset(-r * 0.5, -r * 0.5),
    c + Offset(r * 0.5, r * 0.5),
    thin,
  );
  canvas.drawLine(
    c + Offset(r * 0.5, -r * 0.5),
    c + Offset(-r * 0.5, r * 0.5),
    thin,
  );
}

void _paintMotes(
  Canvas canvas,
  Size size,
  double time,
  double f,
  Color color,
  double strength, {
  bool driftUp = false,
}) {
  final w = size.width;
  final h = size.height;
  final scale = _scaleOf(size);
  for (final m in _motes) {
    final speed = h * m.speed;
    final y = driftUp
        ? _wrap(m.y * h - time * speed, h + 40) - 20
        : _wrap(m.y * h + time * speed, h + 40) - 20;
    final x =
        _wrap(
          m.x * w +
              math.sin(time * 0.5 + m.phase) * w * 0.03 +
              time * m.drift * w,
          w + 40,
        ) -
        20;
    final twinkle =
        0.45 + 0.55 * math.sin(time * (1.1 + m.phase % 1.3) + m.phase);
    final alpha = (0.25 + 0.5 * twinkle) * m.alpha * f * strength;
    if (alpha <= 0.01) continue;
    final r = m.size * scale;
    canvas.drawCircle(
      Offset(x, y),
      r * 2.6,
      Paint()..color = color.withValues(alpha: alpha * 0.22),
    );
    canvas.drawCircle(
      Offset(x, y),
      r,
      Paint()..color = color.withValues(alpha: alpha),
    );
  }
}

// ---------------------------------------------------------------------------
// Per-weather painters
// ---------------------------------------------------------------------------

void _paintCloudy(Canvas canvas, Size size, double time, double f) {
  final w = size.width;
  final h = size.height;
  canvas.drawRect(
    Offset.zero & size,
    Paint()..color = const Color(0xFF9AA8B8).withValues(alpha: 0.17 * f),
  );
  final topRect = Rect.fromLTWH(0, 0, w, h * 0.62);
  canvas.drawRect(
    topRect,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF687482).withValues(alpha: 0.26 * f),
          const Color(0xFF687482).withValues(alpha: 0.0),
        ],
      ).createShader(topRect),
  );

  // Drifting cloud shadows across the scene (soft-blurred so they read as
  // shade passing over the town, not as hard shapes).
  final scale = _scaleOf(size);
  final paint = Paint();
  for (final c in _cloudShadows) {
    final span = w + 700;
    final x = _wrap(c.x * span + time * w * c.speed, span) - 350;
    final y = c.y * h;
    final cw = w * 0.62 * c.scale;
    final ch = cw * 0.34;
    paint
      ..color = const Color(0xFF2F3B48).withValues(alpha: c.alpha * f)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 26 * scale);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(x, y), width: cw, height: ch),
      paint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(x - cw * 0.22, y - ch * 0.35),
        width: cw * 0.55,
        height: ch * 0.9,
      ),
      paint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(x + cw * 0.24, y - ch * 0.28),
        width: cw * 0.5,
        height: ch * 0.8,
      ),
      paint,
    );
  }

  // Pale overcast puffs high in the sky for a little brightness contrast.
  for (var i = 0; i < 4; i++) {
    final span = w + 600;
    final x =
        _wrap(_h(i, 11) * span + time * w * (0.012 + 0.008 * i), span) - 300;
    final y = h * (0.06 + 0.06 * i);
    final cw = w * (0.42 + 0.08 * i);
    final ch = cw * 0.24;
    paint
      ..color = const Color(0xFFE8EEF4).withValues(alpha: 0.085 * f)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 20 * scale);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(x, y), width: cw, height: ch),
      paint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(x + cw * 0.2, y - ch * 0.3),
        width: cw * 0.5,
        height: ch * 0.95,
      ),
      paint,
    );
  }
}

void _paintRain(Canvas canvas, Size size, double time, double f) {
  final w = size.width;
  final h = size.height;
  final scale = _scaleOf(size);
  // Cool wet wash, heavier near the top (the rain-filled sky).
  canvas.drawRect(
    Offset.zero & size,
    Paint()..color = const Color(0xFF2E3F57).withValues(alpha: 0.20 * f),
  );
  final hazeRect = Rect.fromLTWH(0, 0, w, h * 0.55);
  canvas.drawRect(
    hazeRect,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF1F2D42).withValues(alpha: 0.24 * f),
          const Color(0xFF1F2D42).withValues(alpha: 0.0),
        ],
      ).createShader(hazeRect),
  );

  // Slanted rain streaks.
  const slant = 0.26;
  final spanX = w + 300;
  final spanY = h + 120;
  final streak = Paint()..strokeCap = StrokeCap.round;
  for (final d in _rainDrops) {
    final speed = h * 1.75 * d.speed;
    final y = _wrap(d.y * spanY + time * speed, spanY) - 60;
    final x = _wrap(d.x * spanX - time * speed * slant, spanX) - 150;
    final len = (16 + 16 * d.length) * scale;
    final dx = len * slant;
    streak
      ..color = const Color(0xFFD7E7F7).withValues(alpha: d.alpha * f)
      ..strokeWidth = (1.0 + 0.5 * d.length) * scale;
    canvas.drawLine(Offset(x + dx, y - len), Offset(x, y), streak);
  }

  // Expanding splash ripples near the ground.
  final ring = Paint()..style = PaintingStyle.stroke;
  for (var i = 0; i < 26; i++) {
    final cycle = 0.55 + (i % 5) * 0.12;
    final phase = ((time + i * 0.317) / cycle) % 1.0;
    if (phase > 0.6) continue;
    final p = phase / 0.6;
    final sx = _wrap(_h(i, 3) * w + time * 8, w);
    final sy = h * (0.60 + 0.38 * _h(i, 7));
    final r = (3 + p * 16) * scale;
    final center = Offset(sx, sy);
    ring
      ..color = const Color(0xFFDCEBFA).withValues(alpha: (1 - p) * 0.45 * f)
      ..strokeWidth = 1.1 * scale;
    canvas.drawOval(
      Rect.fromCenter(center: center, width: r * 2.3, height: r * 0.8),
      ring,
    );
    if (p > 0.15 && p < 0.55) {
      ring
        ..color = const Color(0xFFDCEBFA).withValues(alpha: (1 - p) * 0.22 * f)
        ..strokeWidth = 0.9 * scale;
      canvas.drawOval(
        Rect.fromCenter(center: center, width: r * 1.3, height: r * 0.45),
        ring,
      );
    }
  }
}

void _paintSnow(Canvas canvas, Size size, double time, double f) {
  final w = size.width;
  final h = size.height;
  final scale = _scaleOf(size);
  canvas.drawRect(
    Offset.zero & size,
    Paint()..color = const Color(0xFFBDD3EA).withValues(alpha: 0.15 * f),
  );
  final topRect = Rect.fromLTWH(0, 0, w, h * 0.55);
  canvas.drawRect(
    topRect,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFFE7F1FC).withValues(alpha: 0.18 * f),
          const Color(0xFFE7F1FC).withValues(alpha: 0.0),
        ],
      ).createShader(topRect),
  );

  final spanX = w + 90;
  final spanY = h + 50;
  final flake = Paint();
  for (final s in _snowFlakes) {
    final speed = h * s.speed;
    final y = _wrap(s.y * spanY + time * speed, spanY) - 25;
    final x =
        _wrap(
          s.x * spanX +
              time * speed * 0.35 +
              math.sin(time * s.sway + s.phase) * (6 + 9 * s.radius) * scale,
          spanX,
        ) -
        45;
    final r = s.radius * scale;
    final a = s.alpha * f;
    if (r > 1.7 * scale) {
      canvas.drawCircle(
        Offset(x, y),
        r * 2.4,
        Paint()..color = const Color(0xFFF2F8FF).withValues(alpha: a * 0.16),
      );
    }
    flake.color = const Color(0xFFFFFFFF).withValues(alpha: a);
    canvas.drawCircle(Offset(x, y), r, flake);
  }

  // A few big close flakes with a soft glow.
  for (final s in _bigFlakes) {
    final speed = h * s.speed;
    final y = _wrap(s.y * spanY + time * speed, spanY) - 25;
    final x =
        _wrap(
          s.x * spanX +
              time * speed * 0.4 +
              math.sin(time * s.sway + s.phase) * 20 * scale,
          spanX,
        ) -
        45;
    final r = s.radius * scale;
    final center = Offset(x, y);
    final a = s.alpha * f;
    canvas.drawCircle(
      center,
      r * 2.6,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFFFFF).withValues(alpha: a),
            const Color(0xFFFFFFFF).withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: r * 2.6)),
    );
    canvas.drawCircle(
      center,
      r,
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: a),
    );
  }

  // Cold frosted edges.
  final rect = Offset.zero & size;
  canvas.drawRect(
    rect,
    Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.95,
        colors: [
          const Color(0xFFEAF4FF).withValues(alpha: 0.0),
          const Color(0xFFEAF4FF).withValues(alpha: 0.0),
          const Color(0xFFEAF4FF).withValues(alpha: 0.22 * f),
        ],
        stops: const [0.0, 0.62, 1.0],
      ).createShader(rect),
  );
}

void _paintWindy(Canvas canvas, Size size, double time, double f) {
  final w = size.width;
  final h = size.height;
  final scale = _scaleOf(size);
  canvas.drawRect(
    Offset.zero & size,
    Paint()..color = const Color(0xFFDDEBD8).withValues(alpha: 0.055 * f),
  );

  // Fast curved gust lines streaking across.
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final span = w * 2.2;
  for (final g in _gusts) {
    final len = w * g.length;
    final speed = w * g.speed;
    final x = _wrap(g.seed * span + time * speed, span) - len;
    final y = h * g.y + math.sin(time * 1.1 + g.phase) * 10 * scale;
    final path = Path()
      ..moveTo(x, y)
      ..quadraticBezierTo(x + len * 0.5, y - g.amp * scale, x + len, y);
    stroke
      ..color = const Color(0xFFFFFFFF).withValues(alpha: g.alpha * f)
      ..strokeWidth = (1.2 + 0.9 * (g.amp / 22)) * scale;
    canvas.drawPath(path, stroke);
    // Second parallel wisp for a fuller gust.
    final path2 = Path()
      ..moveTo(x + len * 0.12, y + 7 * scale)
      ..quadraticBezierTo(
        x + len * 0.5,
        y - g.amp * 0.5 * scale + 7 * scale,
        x + len * 0.86,
        y - 4 * scale,
      );
    stroke
      ..color = const Color(0xFFFFFFFF).withValues(alpha: g.alpha * 0.5 * f)
      ..strokeWidth = 1.1 * scale;
    canvas.drawPath(path2, stroke);
  }

  // Dust specks racing with the wind.
  final dust = Paint();
  for (var i = 0; i < 34; i++) {
    final x =
        _wrap(
          _h(i, 21) * (w + 100) + time * w * (0.28 + 0.3 * _h(i, 23)),
          w + 100,
        ) -
        50;
    final y =
        _wrap(_h(i, 27) * h + math.sin(time * 2.2 + i) * 9 * scale, h + 20) -
        10;
    final r = (0.9 + 1.3 * _h(i, 29)) * scale;
    dust.color = const Color(
      0xFFFFF6DC,
    ).withValues(alpha: (0.18 + 0.28 * _h(i, 31)) * f);
    canvas.drawCircle(Offset(x, y), r, dust);
  }

  // Tumbling leaves carried by the wind.
  for (final l in _leaves) {
    final spanLeaf = w + 220;
    final x = _wrap(l.x * spanLeaf + time * w * l.speed, spanLeaf) - 110;
    final bob =
        math.sin(time * l.flutter + l.phase) * h * 0.07 +
        math.sin(time * l.flutter * 2.1 + l.phase) * 7 * scale;
    final y = _wrap(l.y * h + bob, h + 40) - 20;
    final s = l.size * scale;
    final color = _leafColors[l.colorIndex % _leafColors.length];
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(time * l.spin + l.phase);
    final flat = 0.32 + 0.68 * math.cos(time * l.flutter * 1.6 + l.phase).abs();
    canvas.scale(1, flat);
    final path = Path()
      ..moveTo(-s * 1.7, 0)
      ..quadraticBezierTo(0, -s * 1.0, s * 1.7, 0)
      ..quadraticBezierTo(0, s * 1.0, -s * 1.7, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.9 * f));
    canvas.drawLine(
      Offset(-s * 1.9, 0),
      Offset(s * 1.4, 0),
      Paint()
        ..color = const Color(0xFF000000).withValues(alpha: 0.2 * f)
        ..strokeWidth = math.max(0.8, s * 0.14),
    );
    canvas.restore();
  }
}

void _paintSpring(Canvas canvas, Size size, double time, double f) {
  final w = size.width;
  final h = size.height;
  final scale = _scaleOf(size);
  canvas.drawRect(
    Offset.zero & size,
    Paint()..color = const Color(0xFFFFD5E4).withValues(alpha: 0.085 * f),
  );

  // Soft sunbeams from the upper left.
  final beam = Paint();
  for (var i = 0; i < 4; i++) {
    final shimmer = 0.65 + 0.35 * math.sin(time * 0.45 + i * 1.4);
    final x = w * (-0.05 + i * 0.16);
    final bw = w * (0.08 + 0.02 * (i % 2));
    beam.color = const Color(0xFFFFF4E2).withValues(alpha: 0.055 * f * shimmer);
    final path = Path()
      ..moveTo(x, -10)
      ..lineTo(x + bw, -10)
      ..lineTo(x + bw + w * 0.42, h + 10)
      ..lineTo(x + w * 0.32, h + 10)
      ..close();
    canvas.drawPath(path, beam);
  }

  // Drifting blossom petals.
  final span = w + 140;
  for (final p in _petals) {
    final speed = h * p.speed;
    final y = _wrap(p.y * (h + 60) + time * speed, h + 60) - 30;
    final x =
        _wrap(
          p.x * span +
              time * w * 0.045 +
              math.sin(time * p.sway + p.phase) * w * 0.03,
          span,
        ) -
        70;
    final s = p.size * scale;
    final color = _petalColors[p.colorIndex % _petalColors.length];
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(time * p.spin + p.phase);
    final flat = 0.45 + 0.55 * math.cos(time * 2.1 + p.phase).abs();
    canvas.scale(1, flat);
    // Blossom petal: rounded body with the classic small notch at the tip.
    final path = Path()
      ..moveTo(0, s)
      ..cubicTo(s * 0.92, s * 0.50, s * 0.98, -s * 0.42, s * 0.22, -s)
      ..lineTo(0, -s * 0.62)
      ..lineTo(-s * 0.22, -s)
      ..cubicTo(-s * 0.98, -s * 0.42, -s * 0.92, s * 0.50, 0, s)
      ..close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.90 * f));
    canvas.drawLine(
      Offset(0, s * 0.72),
      Offset(0, -s * 0.5),
      Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.28 * f)
        ..strokeWidth = math.max(0.7, s * 0.10),
    );
    canvas.restore();
  }

  // Warm floating pollen.
  _paintMotes(
    canvas,
    size,
    time,
    f,
    const Color(0xFFFFF6DA),
    0.85,
    driftUp: true,
  );

  // Twinkling sparkles high in the air.
  for (var i = 0; i < 6; i++) {
    final tw = 0.5 + 0.5 * math.sin(time * (1.2 + i * 0.3) + i * 2.1);
    if (tw < 0.25) continue;
    final p = Offset(_wrap(_h(i, 41) * w + time * 12, w), _h(i, 43) * h * 0.72);
    _drawSparkle(
      canvas,
      p,
      (3.0 + 3.5 * tw) * scale,
      const Color(0xFFFFFFFF).withValues(alpha: 0.65 * f * tw),
    );
  }
}
