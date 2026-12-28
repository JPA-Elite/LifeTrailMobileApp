import 'dart:math' as math;
import 'package:flutter/painting.dart';

/// Kinds of weather that can roll over the town.
enum TownWeather { sunny, cloudy, rain, snow, windy, spring }

/// Camera data for weather drawn in the first-person view. When supplied,
/// falling particles are placed in the world and projected through the same
/// perspective camera as the scene, so they fall from the sky to the ground
/// and stay fixed in place when the player turns.
class WeatherView {
  const WeatherView({
    this.firstPerson = false,
    this.yaw = 0,
    this.pitch = 0,
    this.focal = 600,
    this.cx = 0,
    this.cy = 0,
    this.camX = 0,
    this.camY = 0,
    this.eyeZ = 62,
    this.topDown = false,
    this.topDownZoom = 1,
  });

  final bool firstPerson;
  final double yaw;
  final double pitch;
  final double focal;
  final double cx;
  final double cy;
  final double camX;
  final double camY;
  final double eyeZ;

  /// True for the top-down map: [camX] and [camY] are the map camera
  /// centre and [topDownZoom] converts world units to screen pixels, so
  /// particles stay fixed to the town when the camera moves or zooms.
  final bool topDown;
  final double topDownZoom;
}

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
  WeatherSystem({math.Random? random, this.onChanged, this.onThunder})
    : _rng = random ?? math.Random() {
    kind = TownWeather.sunny;
    fade = 0;
    _hold = _nextHold();
    _nextLightning = _nextLightningDelay();
  }

  final math.Random _rng;
  final void Function(TownWeather kind)? onChanged;

  /// Called when a lightning strike flashes during rain (used for a haptic
  /// rumble/thunder cue on the device).
  final void Function()? onThunder;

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

  /// Brightness (0..1) of the current rain lightning flash, driven by
  /// [update] so it can light the sky and trigger a thunder cue even when the
  /// scene is not being repainted for some reason.
  double lightningFlash = 0;
  double _lightningAge = -1;
  double _nextLightning = 0;
  int _lightningSeed = 0;

  double _nextLightningDelay() => 6.5 + _rng.nextDouble() * 9.5;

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
    // Lightning happens now and then once the rain is fully falling. A strike
    // has two quick flashes and fades out, like real distant thunderstorm
    // lightning, and gives a thunder cue for the haptic rumble.
    if (kind == TownWeather.rain && fade > 0.6) {
      _nextLightning -= dt;
      if (_nextLightning <= 0) {
        _nextLightning = _nextLightningDelay();
        _lightningAge = 0;
        _lightningSeed = _rng.nextInt(1 << 20);
        onThunder?.call();
      }
    } else if (kind != TownWeather.rain) {
      _lightningAge = -1;
      _nextLightning = _nextLightningDelay();
    }
    if (_lightningAge >= 0) {
      _lightningAge += dt;
      double pulse(double start, double rise, double fall) {
        final t = _lightningAge - start;
        if (t <= 0) return 0;
        if (t < rise) return t / rise;
        final u = (t - rise) / fall;
        return u >= 1 ? 0 : 1 - u;
      }

      final first = pulse(0, 0.035, 0.16);
      final second = pulse(0.15, 0.03, 0.26) * 0.85;
      lightningFlash = math.max(first, second);
      if (_lightningAge > 0.75) {
        _lightningAge = -1;
        lightningFlash = 0;
      }
    } else {
      lightningFlash = 0;
    }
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

  void paint(Canvas canvas, Size size, double time, {WeatherView? view}) {
    if (fade <= 0.001 || size.width <= 0 || size.height <= 0) return;
    final f = fade.clamp(0.0, 1.0);
    final firstPerson = view?.firstPerson ?? false;
    canvas.save();
    switch (kind) {
      case TownWeather.sunny:
        // Normal weather: no overlay, so the plain scene stays clean.
        break;
      case TownWeather.cloudy:
        if (view != null && view.topDown) {
          _paintCloudyTopView(canvas, size, time, f, view);
        } else {
          _paintCloudy(canvas, size, time, f);
        }
      case TownWeather.rain:
        if (firstPerson) {
          _paintRain3D(canvas, size, time, f, view!);
        } else if (view != null && view.topDown) {
          _paintRainTopView(canvas, size, time, f, view);
        } else {
          _paintRain(canvas, size, time, f);
        }
        if (lightningFlash > 0.01) {
          final flash = lightningFlash.clamp(0.0, 1.0);
          if (view != null && view.topDown) {
            _paintLightningTopView(
              canvas,
              size,
              f,
              flash,
              _lightningSeed,
              view,
            );
          } else {
            _paintLightning(canvas, size, f, flash, _lightningSeed);
          }
        }
      case TownWeather.snow:
        if (firstPerson) {
          _paintSnow3D(canvas, size, time, f, view!);
        } else if (view != null && view.topDown) {
          _paintSnowTopView(canvas, size, time, f, view);
        } else {
          _paintSnow(canvas, size, time, f);
        }
      case TownWeather.windy:
        if (firstPerson) {
          _paintWindy3D(canvas, size, time, f, view!);
        } else if (view != null && view.topDown) {
          _paintWindyTopView(canvas, size, time, f, view);
        } else {
          _paintWindy(canvas, size, time, f);
        }
      case TownWeather.spring:
        if (firstPerson) {
          _paintSpring3D(canvas, size, time, f, view!);
        } else if (view != null && view.topDown) {
          _paintSpringTopView(canvas, size, time, f, view);
        } else {
          _paintSpring(canvas, size, time, f);
        }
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
      2.6 + r.nextDouble() * 3.2,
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

/// Phase (0..1) and cycle number of a particle that falls to the ground once
/// per [period] seconds, offset by [seed] so particles stay out of step.
(double, int) _fallCycle(double time, double period, double seed) {
  final t = time / period + seed;
  final k = t.floor();
  return (t - k, k);
}

double _scaleOf(Size size) => (size.shortestSide / 360).clamp(0.6, 2.0);

double _topZoom(WeatherView view) =>
    view.topDownZoom <= 0 ? 1.0 : view.topDownZoom;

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

  // Wet ground sheen near the landing zone so the drops read as hitting the
  // street instead of sliding over a flat picture.
  final groundRect = Rect.fromLTWH(0, h * 0.62, w, h * 0.38);
  canvas.drawRect(
    groundRect,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF1F2D42).withValues(alpha: 0.0),
          const Color(0xFF1F2D42).withValues(alpha: 0.22 * f),
        ],
      ).createShader(groundRect),
  );

  // Each drop falls from above to its own ground spot, splashes there and
  // vanishes. A fresh drop then falls to a new spot.
  const slant = 0.26;
  final streak = Paint()..strokeCap = StrokeCap.round;
  final ring = Paint()..style = PaintingStyle.stroke;
  for (var i = 0; i < _rainDrops.length; i++) {
    final d = _rainDrops[i];
    final (phase, k) = _fallCycle(time, 0.78 / d.speed, d.x * 9.7 + d.y * 3.3);
    final kk = k & 4095;
    final gx = _h(i * 13 + kk * 53, 3) * (w + 80) - 40;
    final gy = h * (0.16 + 0.82 * _h(i * 17 + kk * 67, 7));
    final fallH = h * (0.20 + 0.14 * d.length);
    final fall = 1 - phase;
    final accel = 1 - fall * fall;
    final depth = 0.60 + 0.55 * ((gy - fallH * fall) / h).clamp(0.0, 1.0);
    if (phase < 0.86) {
      final x = gx - slant * fallH * fall;
      final y = gy - fallH * fall;
      final len = (12 + 12 * d.length) * scale * depth * (0.5 + 0.5 * accel);
      final dx = len * slant;
      streak
        ..color = const Color(
          0xFFD7E7F7,
        ).withValues(alpha: d.alpha * f * (0.35 + 0.65 * accel))
        ..strokeWidth = (1.0 + 0.5 * d.length) * scale * depth;
      canvas.drawLine(Offset(x + dx, y - len), Offset(x, y), streak);
      continue;
    }
    // Landing: a small ripple spreads on the ground where it hit.
    final tp = ((phase - 0.86) / 0.14).clamp(0.0, 1.0);
    final rx = (4 + tp * 16) * scale * (0.7 + 0.3 * depth);
    ring
      ..color = const Color(
        0xFFDCEBFA,
      ).withValues(alpha: (1 - tp) * 0.48 * f * d.alpha)
      ..strokeWidth = 1.1 * scale;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(gx, gy),
        width: rx * 2.3,
        height: rx * 0.8,
      ),
      ring,
    );
    if (tp > 0.15 && tp < 0.55) {
      ring
        ..color = const Color(
          0xFFDCEBFA,
        ).withValues(alpha: (1 - tp) * 0.26 * f * d.alpha)
        ..strokeWidth = 0.9 * scale;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(gx, gy),
          width: rx * 1.3,
          height: rx * 0.45,
        ),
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

  // Flakes fall from the sky onto the ground and flatten out when they
  // touch down. Plain small drops only: no ground blobs or glow circles.
  final flake = Paint();
  for (var i = 0; i < _snowFlakes.length; i++) {
    final s = _snowFlakes[i];
    final (phase, k) = _fallCycle(time, 1.0 / s.speed, s.x * 8.1 + s.y * 2.7);
    final kk = k & 4095;
    final gx = _h(i * 11 + kk * 59, 23) * (w + 40) - 20;
    final gy = h * (0.10 + 0.87 * _h(i * 7 + kk * 71, 29));
    final fallH = h * (0.20 + 0.06 * s.radius);
    final fall = 1 - phase;
    final a = s.alpha * f * (0.45 + 0.55 * math.min(1.0, phase * 3.2));
    final depth = 0.60 + 0.45 * (0.35 + 0.65 * phase);
    if (phase < 0.86) {
      final x =
          gx +
          math.sin(time * s.sway + s.phase) * (6 + 9 * s.radius) * scale * fall;
      final y = gy - fallH * fall;
      flake.color = const Color(0xFFFFFFFF).withValues(alpha: a);
      canvas.drawCircle(Offset(x, y), s.radius * scale * depth, flake);
      continue;
    }
    // Touching the ground: squash flat and fade away.
    final tp = ((phase - 0.86) / 0.14).clamp(0.0, 1.0);
    final r = s.radius * scale * depth * (1 - 0.2 * tp);
    canvas.save();
    canvas.translate(gx, gy);
    canvas.scale(1, 1 - 0.65 * tp);
    flake.color = const Color(
      0xFFFFFFFF,
    ).withValues(alpha: a * (1 - 0.85 * tp));
    canvas.drawCircle(Offset.zero, r, flake);
    canvas.restore();
  }

  // A few big close flakes, still plain drops that settle the same way.
  for (var i = 0; i < _bigFlakes.length; i++) {
    final s = _bigFlakes[i];
    final (phase, k) = _fallCycle(time, 1.0 / s.speed, s.x * 5.3 + s.y * 4.9);
    final kk = k & 4095;
    final gx = _h(i * 19 + kk * 61, 31) * (w + 60) - 30;
    final gy = h * (0.14 + 0.84 * _h(i * 23 + kk * 73, 37));
    final fallH = h * (0.26 + 0.08 * s.radius);
    final fall = 1 - phase;
    final a = s.alpha * f;
    if (phase < 0.88) {
      final x = gx + math.sin(time * s.sway + s.phase) * 20 * scale * fall;
      final y = gy - fallH * fall;
      flake.color = const Color(0xFFFFFFFF).withValues(alpha: a);
      canvas.drawCircle(
        Offset(x, y),
        s.radius * scale * (0.55 + 0.45 * phase),
        flake,
      );
      continue;
    }
    final tp = ((phase - 0.88) / 0.12).clamp(0.0, 1.0);
    final r = s.radius * scale * (1 - 0.2 * tp);
    canvas.save();
    canvas.translate(gx, gy);
    canvas.scale(1, 1 - 0.65 * tp);
    flake.color = const Color(
      0xFFFFFFFF,
    ).withValues(alpha: a * (1 - 0.85 * tp));
    canvas.drawCircle(Offset.zero, r, flake);
    canvas.restore();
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

  // Leaves already resting on the ground.
  for (var i = 0; i < 22; i++) {
    final gx = _h(i, 81) * w;
    final gy = h * (0.66 + 0.32 * _h(i, 82));
    final gs = (2.0 + 2.0 * _h(i, 83)) * scale;
    final color = _leafColors[i % _leafColors.length];
    canvas.save();
    canvas.translate(gx, gy);
    canvas.rotate(_h(i, 84) * math.pi);
    canvas.scale(1, 0.42);
    final path = Path()
      ..moveTo(-gs * 1.7, 0)
      ..quadraticBezierTo(0, -gs * 1.0, gs * 1.7, 0)
      ..quadraticBezierTo(0, gs * 1.0, -gs * 1.7, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.55 * f));
    canvas.restore();
  }

  // Tumbling leaves fall from the sky, land on the ground and lie flat for
  // a moment before the wind brings a new leaf down to a fresh spot.
  for (var i = 0; i < _leaves.length; i++) {
    final l = _leaves[i];
    final period = 6.0 / (0.55 + l.speed * 2.4);
    final (phase, k) = _fallCycle(time, period, l.y * 6.7 + l.phase);
    final kk = k & 4095;
    final gx = _h(i * 29 + kk * 83, 41) * (w + 120) - 60;
    final gy = h * (0.42 + 0.54 * _h(i * 31 + kk * 89, 43));
    final fallH = h * (0.34 + 0.03 * l.size);
    final fall = 1 - phase;
    final color = _leafColors[l.colorIndex % _leafColors.length];
    if (phase < 0.82) {
      final x =
          gx -
          (50 + 120 * l.speed) * fall +
          math.sin(time * l.flutter + l.phase) * 16 * scale * fall;
      final y = gy - fallH * fall;
      final depthScale = 0.58 + 0.55 * (y / h).clamp(0.0, 1.0);
      final s = l.size * scale * depthScale;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(time * l.spin + l.phase);
      final flat =
          0.32 + 0.68 * math.cos(time * l.flutter * 1.6 + l.phase).abs();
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
      continue;
    }
    // Resting flat on the ground after landing, fading as it settles.
    final tp = ((phase - 0.82) / 0.18).clamp(0.0, 1.0);
    final s = l.size * scale * (0.9 + 0.1 * (1 - tp));
    canvas.save();
    canvas.translate(gx, gy);
    canvas.rotate(l.phase + l.spin * 0.2);
    canvas.scale(1, 0.36);
    final path = Path()
      ..moveTo(-s * 1.7, 0)
      ..quadraticBezierTo(0, -s * 1.0, s * 1.7, 0)
      ..quadraticBezierTo(0, s * 1.0, -s * 1.7, 0)
      ..close();
    canvas.drawPath(
      path,
      Paint()..color = color.withValues(alpha: 0.78 * f * (1 - tp * 0.5)),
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

  // Screen-space fallback used when no map camera is supplied.
  // Blossom petals that already settled on the ground.
  for (var i = 0; i < 54; i++) {
    final gx = _h(i, 71) * w;
    final gy = h * (0.56 + 0.42 * _h(i, 72));
    final gs = (2.4 + 3.4 * _h(i, 73)) * scale;
    final color = _petalColors[i % _petalColors.length];
    final sway = 0.85 + 0.15 * math.sin(time * 0.6 + i);
    canvas.save();
    canvas.translate(gx, gy);
    canvas.rotate(_h(i, 74) * math.pi);
    canvas.scale(1, 0.5);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: gs * 1.9, height: gs),
      Paint()..color = color.withValues(alpha: 0.60 * f * sway),
    );
    canvas.restore();
  }

  // Blossom petals drift from the sky to the ground, rest flat on landing
  // for a moment, then fade as a new petal starts to fall.
  for (var i = 0; i < _petals.length; i++) {
    final p = _petals[i];
    final (phase, k) = _fallCycle(
      time,
      1.0 / (p.speed * 2.4),
      p.x * 7.7 + p.phase,
    );
    final kk = k & 4095;
    final gx = _h(i * 37 + kk * 79, 71) * (w + 80) - 40;
    final gy = h * (0.30 + 0.67 * _h(i * 41 + kk * 83, 73));
    final fallH = h * (0.30 + 0.032 * p.size);
    final fall = 1 - phase;
    final color = _petalColors[p.colorIndex % _petalColors.length];
    if (phase < 0.84) {
      final x = gx + math.sin(time * p.sway + p.phase) * w * 0.025 * fall;
      final y = gy - fallH * fall;
      final depthScale = 0.55 + 0.65 * (y / h).clamp(0.0, 1.0);
      final s = p.size * scale * depthScale;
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
      continue;
    }
    // Resting on the ground after landing.
    final tp = ((phase - 0.84) / 0.16).clamp(0.0, 1.0);
    final s = p.size * scale * 0.95;
    canvas.save();
    canvas.translate(gx, gy);
    canvas.rotate(p.phase);
    canvas.scale(1, 0.4);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: s * 1.8, height: s),
      Paint()..color = color.withValues(alpha: 0.80 * f * (1 - tp * 0.55)),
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

/// Top-down spring view: the wash and sunbeams stay as screen light, but
/// every petal lives at a fixed spot on the map. Settled petals lie on the
/// town ground. Falling petals drop onto their own world landing point,
/// rest flat for a moment, then fade. Panning or zooming the map moves the
/// petals with the town instead of dragging them along with the screen.
void _paintSpringTopView(
  Canvas canvas,
  Size size,
  double time,
  double f,
  WeatherView view,
) {
  final w = size.width;
  final h = size.height;
  final zoom = view.topDownZoom <= 0 ? 1.0 : view.topDownZoom;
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

  // World box around the map camera: one screen plus an edge margin, so
  // petals blow in from just outside the visible town.
  final spanX = math.max(440.0, w / zoom + 220.0);
  final spanY = math.max(360.0, h / zoom + 220.0);
  Offset toScreen(double wx, double wy) =>
      Offset((wx - view.camX) * zoom + w / 2, (wy - view.camY) * zoom + h / 2);

  // Blossom petals that already settled on the town ground.
  for (var i = 0; i < 110; i++) {
    final wx = _anchored(_h(i, 71), view.camX, spanX);
    final wy = _anchored(_h(i, 72), view.camY, spanY);
    final p = toScreen(wx, wy);
    if (!_onScreenP(p, size, margin: 20)) continue;
    final s = (2.4 + 3.4 * _h(i, 73)) * zoom * 1.4;
    if (s < 0.6) continue;
    final color = _petalColors[i % _petalColors.length];
    final sway = 0.85 + 0.15 * math.sin(time * 0.6 + i);
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(_h(i, 74) * math.pi);
    canvas.scale(1, 0.5);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: s * 1.9, height: s),
      Paint()..color = color.withValues(alpha: 0.60 * f * sway),
    );
    canvas.restore();
  }

  // Blossom petals that drift down to their own world spot, rest flat on
  // landing for a moment, then fade as a new petal starts to fall.
  for (var i = 0; i < 120; i++) {
    final sx = _h(i, 101);
    final sy = _h(i, 102);
    final speed = 0.045 + 0.075 * sy;
    final phase = _wrap(_h(i, 103) + time * speed, 1.0);
    final drift = _h(i, 108);
    final gx = _anchored(sx + time * (0.008 + 0.008 * drift), view.camX, spanX);
    final gy = _anchored(sy, view.camY, spanY);
    final fallH = 90.0 + 170.0 * _h(i, 109);
    final color = _petalColors[i % _petalColors.length];
    if (phase >= 0.84) {
      // Landing on the ground: the petal lies flat and fades away.
      final tp = ((phase - 0.84) / 0.16).clamp(0.0, 1.0);
      final p = toScreen(gx, gy);
      if (!_onScreenP(p, size, margin: 20)) continue;
      final s = (2.8 + 2.6 * _h(i, 106)) * zoom * 1.4 * 0.95;
      if (s < 0.6) continue;
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(_h(i, 107) * math.pi);
      canvas.scale(1, 0.42);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: s * 1.8, height: s),
        Paint()..color = color.withValues(alpha: 0.80 * f * (1 - tp * 0.55)),
      );
      canvas.restore();
      continue;
    }
    // 0 at the top of the fall, 1 when the petal touches its ground spot.
    final landing = phase / 0.84;
    final fall = 1 - landing;
    final sway =
        math.sin(time * (0.8 + sy) + _h(i, 104) * math.pi * 2) * 14.0 * fall;
    final wx = gx + sway;
    final wy = gy - fallH * fall;
    final p = toScreen(wx, wy);
    if (!_onScreenP(p, size, margin: 30)) continue;
    final depth = 0.55 + 0.45 * landing;
    final s = (2.8 + 2.6 * _h(i, 106)) * zoom * 1.4 * depth;
    if (s < 0.6) continue;
    final fadeIn = (landing / 0.12).clamp(0.0, 1.0);
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(time * (1.2 + 2.0 * sy) + _h(i, 107) * math.pi * 2);
    final flat = 0.45 + 0.55 * math.cos(time * 2.1 + _h(i, 105) * 3.0).abs();
    canvas.scale(1, flat);
    final path = Path()
      ..moveTo(0, s)
      ..cubicTo(s * 0.92, s * 0.50, s * 0.98, -s * 0.42, s * 0.22, -s)
      ..lineTo(0, -s * 0.62)
      ..lineTo(-s * 0.22, -s)
      ..cubicTo(-s * 0.98, -s * 0.42, -s * 0.92, s * 0.50, 0, s)
      ..close();
    canvas.drawPath(
      path,
      Paint()..color = color.withValues(alpha: 0.90 * f * fadeIn),
    );
    canvas.drawLine(
      Offset(0, s * 0.72),
      Offset(0, -s * 0.5),
      Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.28 * f * fadeIn)
        ..strokeWidth = math.max(0.6, s * 0.10),
    );
    canvas.restore();
  }

  // Warm floating pollen, anchored to the map.
  for (final m in _motes) {
    final wx = _anchored(
      m.x + time * m.drift * 0.04 + math.sin(time * 0.5 + m.phase) * 0.02,
      view.camX,
      spanX,
    );
    final wy = _anchored(
      m.y + math.cos(time * 0.4 + m.phase) * 0.02,
      view.camY,
      spanY,
    );
    final p = toScreen(wx, wy);
    if (!_onScreenP(p, size, margin: 20)) continue;
    final twinkle =
        0.45 + 0.55 * math.sin(time * (1.1 + m.phase % 1.3) + m.phase);
    final alpha = (0.25 + 0.5 * twinkle) * m.alpha * f * 0.85;
    if (alpha <= 0.01) continue;
    final r = m.size * 1.4 * zoom;
    const pollen = Color(0xFFFFF6DA);
    canvas.drawCircle(
      p,
      r * 2.6,
      Paint()..color = pollen.withValues(alpha: alpha * 0.22),
    );
    canvas.drawCircle(p, r, Paint()..color = pollen.withValues(alpha: alpha));
  }

  // Twinkling sparkles high in the air, also fixed to the map.
  for (var i = 0; i < 6; i++) {
    final tw = 0.5 + 0.5 * math.sin(time * (1.2 + i * 0.3) + i * 2.1);
    if (tw < 0.25) continue;
    final wx = _anchored(_h(i, 41), view.camX, spanX);
    final wy = _anchored(_h(i, 43) - time * 0.01, view.camY, spanY);
    final p = toScreen(wx, wy);
    if (!_onScreenP(p, size, margin: 20)) continue;
    _drawSparkle(
      canvas,
      p,
      (3.0 + 3.5 * tw) * math.max(0.6, zoom * 1.3),
      const Color(0xFFFFFFFF).withValues(alpha: 0.65 * f * tw),
    );
  }
}

/// Top-down cloudy view: the cool wash and top gradient stay as screen
/// light, but every cloud shadow and pale cloud patch lives at a fixed spot
/// on the map. Panning or zooming moves them with the town instead of
/// dragging them along with the screen.
void _paintCloudyTopView(
  Canvas canvas,
  Size size,
  double time,
  double f,
  WeatherView view,
) {
  final w = size.width;
  final h = size.height;
  final zoom = _topZoom(view);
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

  final spanX = math.max(960.0, w / zoom + 960.0);
  final spanY = math.max(760.0, h / zoom + 700.0);
  Offset toScreen(double wx, double wy) =>
      Offset((wx - view.camX) * zoom + w / 2, (wy - view.camY) * zoom + h / 2);

  final scale = _scaleOf(size);
  final paint = Paint()
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, 26 * scale);
  for (final c in _cloudShadows) {
    final wx = _anchored(c.x + time * c.speed, view.camX, spanX);
    final wy = _anchored((c.y - 0.08) / 0.70, view.camY, spanY);
    final p = toScreen(wx, wy);
    final cw = w * 0.62 * c.scale;
    final ch = cw * 0.34;
    if (p.dx < -cw * 1.1 ||
        p.dx > w + cw * 1.1 ||
        p.dy < -ch * 2.2 ||
        p.dy > h + ch * 2.2) {
      continue;
    }
    paint.color = const Color(0xFF2F3B48).withValues(alpha: c.alpha * f);
    canvas.drawOval(Rect.fromCenter(center: p, width: cw, height: ch), paint);
    canvas.drawOval(
      Rect.fromCenter(
        center: p + Offset(-cw * 0.22, -ch * 0.35),
        width: cw * 0.55,
        height: ch * 0.9,
      ),
      paint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: p + Offset(cw * 0.24, -ch * 0.28),
        width: cw * 0.5,
        height: ch * 0.8,
      ),
      paint,
    );
  }

  for (var i = 0; i < 4; i++) {
    final wx = _anchored(
      _h(i, 11) + time * (0.006 + 0.004 * i),
      view.camX,
      spanX,
    );
    final wy = _anchored((0.06 + 0.06 * i) / 0.30, view.camY, spanY);
    final p = toScreen(wx, wy);
    final cw = w * (0.42 + 0.08 * i);
    final ch = cw * 0.24;
    if (p.dx < -cw || p.dx > w + cw || p.dy < -ch * 2 || p.dy > h + ch * 2) {
      continue;
    }
    paint.color = const Color(0xFFE8EEF4).withValues(alpha: 0.085 * f);
    canvas.drawOval(Rect.fromCenter(center: p, width: cw, height: ch), paint);
    canvas.drawOval(
      Rect.fromCenter(
        center: p + Offset(cw * 0.2, -ch * 0.3),
        width: cw * 0.5,
        height: ch * 0.95,
      ),
      paint,
    );
  }
}

/// Top-down rain: each drop falls from the sky to its own fixed world spot,
/// splashes there and vanishes. Drops stay anchored to the town while the
/// map pans or zooms instead of sliding along with the screen.
void _paintRainTopView(
  Canvas canvas,
  Size size,
  double time,
  double f,
  WeatherView view,
) {
  final w = size.width;
  final h = size.height;
  final zoom = _topZoom(view);
  canvas.drawRect(
    Offset.zero & size,
    Paint()..color = const Color(0xFF2E3F57).withValues(alpha: 0.18 * f),
  );
  final spanX = math.max(520.0, w / zoom + 260.0);
  final spanY = math.max(420.0, h / zoom + 260.0);
  Offset toScreen(double wx, double wy) =>
      Offset((wx - view.camX) * zoom + w / 2, (wy - view.camY) * zoom + h / 2);

  const slant = 0.30;
  final streak = Paint()
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;
  final ring = Paint()..style = PaintingStyle.stroke;
  for (var i = 0; i < _rainDrops.length; i++) {
    final d = _rainDrops[i];
    final speed = 0.85 + 0.55 * _h(i, 5);
    final raw = time * speed + d.x * 9.7 + d.y * 3.3;
    final k = raw.floor() & 4095;
    final phase = raw - raw.floorToDouble();
    final gx = _anchored(_h(i * 13 + k * 53, 3), view.camX, spanX);
    final gy = _anchored(_h(i * 17 + k * 67, 7), view.camY, spanY);
    final fallH = 90.0 + 110.0 * _h(i, 6);
    if (phase < 0.86) {
      final landing = phase / 0.86;
      final fall = 1 - landing;
      final wx = gx - slant * fallH * fall;
      final wy = gy - fallH * fall;
      final head = toScreen(wx, wy);
      final len = 10.0 + 14.0 * _h(i, 9);
      final tail = toScreen(wx - slant * len, wy - len);
      if (!_onScreenP(head, size, margin: 30) &&
          !_onScreenP(tail, size, margin: 30)) {
        continue;
      }
      final width = ((0.9 + 0.5 * d.length) * zoom).clamp(0.7, 4.5);
      streak
        ..color = const Color(
          0xFFD7E7F7,
        ).withValues(alpha: d.alpha * f * (0.35 + 0.65 * landing))
        ..strokeWidth = width;
      canvas.drawLine(head, tail, streak);
      continue;
    }
    // Landing: a small ripple spreads on the ground where it hit.
    final p = toScreen(gx, gy);
    if (!_onScreenP(p, size, margin: 20)) continue;
    final tp = ((phase - 0.86) / 0.14).clamp(0.0, 1.0);
    final rx = (4.0 + tp * 16.0) * zoom * (0.65 + 0.35 * _h(i, 11));
    if (rx < 1.2) continue;
    ring
      ..color = const Color(
        0xFFDCEBFA,
      ).withValues(alpha: (1 - tp) * 0.48 * f * d.alpha)
      ..strokeWidth = (1.1 * zoom).clamp(0.6, 2.2);
    canvas.drawOval(
      Rect.fromCenter(center: p, width: rx * 2.3, height: rx * 0.8),
      ring,
    );
    if (tp > 0.15 && tp < 0.55) {
      ring
        ..color = const Color(
          0xFFDCEBFA,
        ).withValues(alpha: (1 - tp) * 0.26 * f * d.alpha)
        ..strokeWidth = (0.9 * zoom).clamp(0.5, 1.8);
      canvas.drawOval(
        Rect.fromCenter(center: p, width: rx * 1.3, height: rx * 0.45),
        ring,
      );
    }
  }
}

/// Top-down snow: flakes drop from the sky to fixed spots on the town map,
/// then squash flat and fade where they land. The spot stays fixed while
/// the camera pans, and every flake drifts down naturally instead of
/// sticking to the screen.
void _paintSnowTopView(
  Canvas canvas,
  Size size,
  double time,
  double f,
  WeatherView view,
) {
  final w = size.width;
  final h = size.height;
  final zoom = _topZoom(view);
  canvas.drawRect(
    Offset.zero & size,
    Paint()..color = const Color(0xFFBDD3EA).withValues(alpha: 0.15 * f),
  );
  final spanX = math.max(520.0, w / zoom + 260.0);
  final spanY = math.max(420.0, h / zoom + 260.0);
  Offset toScreen(double wx, double wy) =>
      Offset((wx - view.camX) * zoom + w / 2, (wy - view.camY) * zoom + h / 2);

  final flake = Paint();
  // Settled snow patches on the town ground.
  for (var i = 0; i < 80; i++) {
    final wx = _anchored(_h(i, 61), view.camX, spanX);
    final wy = _anchored(_h(i, 62), view.camY, spanY);
    final p = toScreen(wx, wy);
    if (!_onScreenP(p, size, margin: 12)) continue;
    final r = (2.0 + 3.8 * _h(i, 63)) * zoom;
    if (r < 0.35) continue;
    canvas.drawOval(
      Rect.fromCenter(center: p, width: r * 2.4, height: r * 1.1),
      Paint()..color = const Color(0xFFF2F8FF).withValues(alpha: 0.34 * f),
    );
  }

  // Falling flakes: they drift down to their own world landing spot.
  for (var i = 0; i < 150; i++) {
    final sy = _h(i, 72);
    final speed = 0.16 + 0.22 * sy;
    final raw = time * speed + _h(i, 73);
    final k = raw.floor() & 4095;
    final phase = raw - raw.floorToDouble();
    final gx = _anchored(_h(i * 13 + k * 53, 75), view.camX, spanX);
    final gy = _anchored(_h(i * 17 + k * 67, 77), view.camY, spanY);
    final fallH = 55.0 + 80.0 * _h(i, 74);
    final drift = 10.0 + 18.0 * sy;
    final baseAlpha = 0.55 + 0.45 * _h(i, 76);
    if (phase >= 0.88) {
      // Touching the ground: squash flat and fade away.
      final p = toScreen(gx, gy);
      if (!_onScreenP(p, size, margin: 20)) continue;
      final tp = ((phase - 0.88) / 0.12).clamp(0.0, 1.0);
      final r = (0.9 + 1.6 * _h(i, 75)) * zoom;
      if (r < 0.35) continue;
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.scale(1, 1 - 0.65 * tp);
      flake.color = const Color(
        0xFFFFFFFF,
      ).withValues(alpha: baseAlpha * f * (1 - 0.85 * tp));
      canvas.drawCircle(Offset.zero, r, flake);
      canvas.restore();
      continue;
    }
    final landing = phase / 0.88;
    final fall = 1 - landing;
    final sway =
        math.sin(time * (0.6 + sy) + _h(i, 78) * math.pi * 2) *
        (4.0 + 6.0 * _h(i, 79)) *
        fall;
    final wx = gx - drift * fall + sway;
    final wy = gy - fallH * fall;
    final p = toScreen(wx, wy);
    if (!_onScreenP(p, size, margin: 30)) continue;
    final r = (0.9 + 1.6 * _h(i, 75)) * zoom * (0.65 + 0.35 * landing);
    if (r < 0.35) continue;
    final a = baseAlpha * f * (0.45 + 0.55 * math.min(1.0, landing * 3.2));
    if (r > 1.8) {
      canvas.drawCircle(
        p,
        r * 2.3,
        Paint()..color = const Color(0xFFF2F8FF).withValues(alpha: a * 0.14),
      );
    }
    flake.color = const Color(0xFFFFFFFF).withValues(alpha: a);
    canvas.drawCircle(p, r, flake);
  }

  // A few large close flakes that settle the same way.
  for (var i = 0; i < 12; i++) {
    final sy = _h(i, 82);
    final speed = 0.20 + 0.14 * sy;
    final raw = time * speed + _h(i, 83);
    final k = raw.floor() & 4095;
    final phase = raw - raw.floorToDouble();
    final gx = _anchored(_h(i * 19 + k * 61, 85), view.camX, spanX);
    final gy = _anchored(_h(i * 23 + k * 73, 87), view.camY, spanY);
    final fallH = 80.0 + 60.0 * _h(i, 84);
    final drift = 18.0 + 16.0 * sy;
    final baseAlpha = 0.55 + 0.25 * _h(i, 86);
    if (phase >= 0.90) {
      final p = toScreen(gx, gy);
      if (!_onScreenP(p, size, margin: 24)) continue;
      final tp = ((phase - 0.90) / 0.10).clamp(0.0, 1.0);
      final r = (2.2 + 1.5 * _h(i, 88)) * zoom;
      if (r < 0.6) continue;
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.scale(1, 1 - 0.65 * tp);
      flake.color = const Color(
        0xFFFFFFFF,
      ).withValues(alpha: baseAlpha * f * (1 - tp));
      canvas.drawCircle(Offset.zero, r * 0.8, flake);
      canvas.restore();
      continue;
    }
    final landing = phase / 0.90;
    final fall = 1 - landing;
    final sway = math.sin(time * (0.9 + sy) + i * 1.7) * 16.0 * fall;
    final wx = gx - drift * fall + sway;
    final wy = gy - fallH * fall;
    final p = toScreen(wx, wy);
    if (!_onScreenP(p, size, margin: 30)) continue;
    final r = (2.2 + 1.5 * _h(i, 88)) * zoom * (0.6 + 0.4 * landing);
    if (r < 0.6) continue;
    final a = baseAlpha * f * (0.45 + 0.55 * math.min(1.0, landing * 2.8));
    canvas.drawCircle(
      p,
      r * 2.4,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFFFFF).withValues(alpha: 0.5 * f),
            const Color(0xFFFFFFFF).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: p, radius: r * 2.4)),
    );
    flake.color = const Color(0xFFFFFFFF).withValues(alpha: a);
    canvas.drawCircle(p, r, flake);
  }

  // Cold frosted edges (screen light, like the first-person view).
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
          const Color(0xFFEAF4FF).withValues(alpha: 0.20 * f),
        ],
        stops: const [0.0, 0.62, 1.0],
      ).createShader(rect),
  );
}

/// Top-down wind: gusts, dust and leaves all move through fixed world spots
/// on the map. Leaves fall to their own landing spot and lie flat for a
/// moment before fading. Panning the map never drags the effect along.
void _paintWindyTopView(
  Canvas canvas,
  Size size,
  double time,
  double f,
  WeatherView view,
) {
  final w = size.width;
  final h = size.height;
  final zoom = _topZoom(view);
  canvas.drawRect(
    Offset.zero & size,
    Paint()..color = const Color(0xFFDDEBD8).withValues(alpha: 0.055 * f),
  );
  final spanX = math.max(560.0, w / zoom + 260.0);
  final spanY = math.max(460.0, h / zoom + 260.0);
  Offset toScreen(double wx, double wy) =>
      Offset((wx - view.camX) * zoom + w / 2, (wy - view.camY) * zoom + h / 2);

  // Gust lines racing across the town at low height.
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  for (var i = 0; i < 14; i++) {
    final wy0 = _anchored(_h(i, 112), view.camY, spanY);
    final wx = _anchored(
      _h(i, 111) + time * (0.06 + 0.07 * _h(i, 113)),
      view.camX,
      spanX,
    );
    final wy = wy0 + math.sin(time * 1.1 + _h(i, 118) * math.pi * 2) * 10.0;
    final len = 70.0 + 80.0 * _h(i, 115);
    final amp = 8.0 + 14.0 * _h(i, 116);
    final a = toScreen(wx, wy);
    final b = toScreen(wx + len, wy);
    final mid = toScreen(wx + len * 0.5, wy - amp);
    if (!_onScreenP(a, size, margin: 90) && !_onScreenP(b, size, margin: 90)) {
      continue;
    }
    final path = Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy);
    stroke
      ..color = const Color(
        0xFFFFFFFF,
      ).withValues(alpha: (0.18 + 0.16 * _h(i, 117)) * f)
      ..strokeWidth = ((1.2 + 0.9 * (amp / 22.0)) * zoom).clamp(0.7, 3.4);
    canvas.drawPath(path, stroke);
  }

  // Leaves already lying on the town ground.
  for (var i = 0; i < 34; i++) {
    final wx = _anchored(_h(i, 141), view.camX, spanX);
    final wy = _anchored(_h(i, 142), view.camY, spanY);
    final p = toScreen(wx, wy);
    if (!_onScreenP(p, size, margin: 20)) continue;
    final s = (2.0 + 2.0 * _h(i, 143)) * zoom;
    if (s < 0.5) continue;
    final color = _leafColors[i % _leafColors.length];
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(_h(i, 144) * math.pi);
    canvas.scale(1, 0.42);
    final path = Path()
      ..moveTo(-s * 1.7, 0)
      ..quadraticBezierTo(0, -s * 1.0, s * 1.7, 0)
      ..quadraticBezierTo(0, s * 1.0, -s * 1.7, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.55 * f));
    canvas.restore();
  }

  // Tumbling leaves fall to a fixed world spot, lie flat, then fade.
  for (var i = 0; i < 54; i++) {
    final sy = _h(i, 122);
    final speed = 0.16 + 0.20 * sy;
    final raw = time * speed + _h(i, 123);
    final k = raw.floor() & 4095;
    final phase = raw - raw.floorToDouble();
    final gx = _anchored(_h(i * 29 + k * 83, 41), view.camX, spanX);
    final gy = _anchored(_h(i * 31 + k * 89, 43), view.camY, spanY);
    final fallH = 60.0 + 70.0 * _h(i, 124);
    final drift = 26.0 + 36.0 * _h(i, 125);
    final color = _leafColors[i % _leafColors.length];
    if (phase >= 0.86) {
      // Resting flat on the ground after landing.
      final p = toScreen(gx, gy);
      if (!_onScreenP(p, size, margin: 20)) continue;
      final tp = ((phase - 0.86) / 0.14).clamp(0.0, 1.0);
      final s = (2.2 + 2.0 * _h(i, 126)) * zoom;
      if (s < 0.5) continue;
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(time * 1.6 + _h(i, 127) * math.pi * 2);
      canvas.scale(1, 0.42);
      final path = Path()
        ..moveTo(-s * 1.7, 0)
        ..quadraticBezierTo(0, -s * 1.0, s * 1.7, 0)
        ..quadraticBezierTo(0, s * 1.0, -s * 1.7, 0)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = color.withValues(alpha: 0.78 * f * (1 - tp * 0.5)),
      );
      canvas.restore();
      continue;
    }
    final landing = phase / 0.86;
    final fall = 1 - landing;
    final flutter =
        math.sin(time * (1.4 + sy * 1.5) + _h(i, 128) * math.pi * 2) *
        (6.0 + 8.0 * sy) *
        fall;
    final wx = gx - drift * fall + flutter;
    final wy = gy - fallH * fall;
    final p = toScreen(wx, wy);
    if (!_onScreenP(p, size, margin: 30)) continue;
    final s = (2.2 + 2.0 * _h(i, 126)) * zoom * (0.65 + 0.35 * landing);
    if (s < 0.5) continue;
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(time * (1.6 + 2.2 * sy) + _h(i, 127) * math.pi * 2);
    final flat = 0.32 + 0.68 * math.cos(time * 2.0 + _h(i, 129) * 4.0).abs();
    canvas.scale(1, flat);
    final path = Path()
      ..moveTo(-s * 1.7, 0)
      ..quadraticBezierTo(0, -s * 1.0, s * 1.7, 0)
      ..quadraticBezierTo(0, s * 1.0, -s * 1.7, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.88 * f));
    canvas.restore();
  }

  // Dust racing along the ground with the wind.
  for (var i = 0; i < 36; i++) {
    final wx = _anchored(
      _h(i, 131) + time * (0.10 + 0.12 * _h(i, 132)),
      view.camX,
      spanX,
    );
    final wy = _anchored(_h(i, 133), view.camY, spanY);
    final p = toScreen(wx, wy);
    if (!_onScreenP(p, size, margin: 16)) continue;
    final r = (0.8 + 1.2 * _h(i, 135)) * zoom;
    if (r < 0.3) continue;
    canvas.drawCircle(
      p,
      r,
      Paint()
        ..color = const Color(
          0xFFFFF6DC,
        ).withValues(alpha: (0.18 + 0.28 * _h(i, 131)) * f),
    );
  }
}

/// Top-down lightning: the sky flash still covers the screen, but the strike
/// glow and small ground branches stay fixed to a world spot on the map.
void _paintLightningTopView(
  Canvas canvas,
  Size size,
  double f,
  double flash,
  int seed,
  WeatherView view,
) {
  final w = size.width;
  final h = size.height;
  if (w <= 0 || h <= 0 || flash <= 0.01) return;
  final zoom = _topZoom(view);
  final a = (flash * f).clamp(0.0, 1.0);
  final screenRect = Offset.zero & size;
  canvas.drawRect(
    screenRect,
    Paint()..color = const Color(0xFFDCEBFF).withValues(alpha: 0.28 * a),
  );
  final rnd = math.Random(seed & 0x7fffffff);
  final spanX = math.max(400.0, w / zoom + 140.0);
  final spanY = math.max(320.0, h / zoom + 140.0);
  final wx = _anchored(0.15 + 0.7 * rnd.nextDouble(), view.camX, spanX);
  final wy = _anchored(0.15 + 0.7 * rnd.nextDouble(), view.camY, spanY);
  final p = Offset(
    (wx - view.camX) * zoom + w / 2,
    (wy - view.camY) * zoom + h / 2,
  );
  final haloRadius = math.max(w, h) * 0.3;
  canvas.drawCircle(
    p,
    haloRadius,
    Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFFFFF).withValues(alpha: 0.5 * a),
          const Color(0xFFBBD9FF).withValues(alpha: 0.2 * a),
          const Color(0x00000000),
        ],
        stops: const [0.0, 0.34, 1.0],
      ).createShader(Rect.fromCircle(center: p, radius: haloRadius)),
  );
  final boltAlpha = ((flash - 0.28) / 0.72).clamp(0.0, 1.0) * f;
  if (boltAlpha <= 0.02) return;
  final scale = h / 420.0;
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  for (var b = 0; b < 4; b++) {
    final angle = b * math.pi / 2 + rnd.nextDouble() * 0.9 + 0.3;
    final len = (26.0 + 34.0 * rnd.nextDouble()) * zoom * 1.5;
    final path = Path()..moveTo(p.dx, p.dy);
    for (var s = 1; s <= 3; s++) {
      final t = s / 3.0;
      final jitter = (rnd.nextDouble() - 0.5) * 10.0 * zoom;
      path.lineTo(
        p.dx + math.cos(angle) * len * t + jitter,
        p.dy + math.sin(angle) * len * t + jitter * 0.6,
      );
    }
    canvas.drawPath(
      path,
      stroke
        ..color = const Color(0xFFBFDFFF).withValues(alpha: 0.35 * boltAlpha)
        ..strokeWidth = 7 * scale,
    );
    canvas.drawPath(
      path,
      stroke
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.9 * boltAlpha)
        ..strokeWidth = 2 * scale,
    );
  }
  canvas.drawCircle(
    p,
    math.max(1.4, 3.0 * zoom),
    Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.9 * boltAlpha),
  );
}

// ---------------------------------------------------------------------------
// First-person weather (world-anchored particles projected in 3D)
// ---------------------------------------------------------------------------

class _Cam3 {
  _Cam3(WeatherView v)
    : camX = v.camX,
      camY = v.camY,
      eyeZ = v.eyeZ,
      cx = v.cx,
      cy = v.cy,
      focal = v.focal,
      fx = math.sin(v.yaw),
      fy = -math.cos(v.yaw),
      rx = math.cos(v.yaw),
      ry = math.sin(v.yaw),
      cosP = math.cos(v.pitch),
      sinP = math.sin(v.pitch);

  final double camX, camY, eyeZ, cx, cy, focal;
  final double fx, fy, rx, ry, cosP, sinP;

  /// Returns (screen point, pixels per world unit) or null when the point is
  /// behind the camera or gives no stable projection.
  (Offset, double)? project(double wx, double wy, double wz) {
    final dx = wx - camX;
    final dy = wy - camY;
    final lat = dx * rx + dy * ry;
    final hdep = dx * fx + dy * fy;
    final zr = wz - eyeZ;
    final dep = hdep * cosP - zr * sinP;
    if (dep < 16) return null;
    if (dep > 2400) return null;
    final dz = hdep * sinP + zr * cosP;
    final scale = focal / dep;
    final o = Offset(cx + lat * scale, cy - dz * scale);
    if (!o.dx.isFinite || !o.dy.isFinite) return null;
    return (o, scale);
  }
}

/// World-anchored position inside a repeating box around the camera. The
/// modulo is taken in world space so a particle stays fixed to the world
/// while the player turns and only recycles far away.
double _anchored(double seed, double cam, double span) =>
    cam + _wrap(seed * span - cam, span) - span * 0.5;

bool _onScreenP(Offset p, Size size, {double margin = 60}) =>
    p.dx >= -margin &&
    p.dx <= size.width + margin &&
    p.dy >= -margin &&
    p.dy <= size.height + margin;

void _rainWash(Canvas canvas, Size size, double f) {
  final w = size.width;
  final h = size.height;
  canvas.drawRect(
    Offset.zero & size,
    Paint()..color = const Color(0xFF2E3F57).withValues(alpha: 0.18 * f),
  );
  final hazeRect = Rect.fromLTWH(0, 0, w, h * 0.55);
  canvas.drawRect(
    hazeRect,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF1F2D42).withValues(alpha: 0.22 * f),
          const Color(0xFF1F2D42).withValues(alpha: 0.0),
        ],
      ).createShader(hazeRect),
  );
}

/// Lightning flash during rain: a cool white sky flash, a soft glow around
/// the strike and a jagged bolt with a small fork dropping from the clouds.
/// Weak enough to feel like distant lightning, not a screen white-out.
void _paintLightning(
  Canvas canvas,
  Size size,
  double f,
  double flash,
  int seed,
) {
  final w = size.width;
  final h = size.height;
  if (w <= 0 || h <= 0 || flash <= 0.01) return;
  final rnd = math.Random(seed & 0x7fffffff);
  final a = (flash * f).clamp(0.0, 1.0);
  final boltX = w * (0.16 + 0.68 * rnd.nextDouble());
  final horizon = h * (0.48 + 0.10 * rnd.nextDouble());
  final screenRect = Offset.zero & size;

  // Whole-sky flash.
  canvas.drawRect(
    screenRect,
    Paint()..color = const Color(0xFFDCEBFF).withValues(alpha: 0.28 * a),
  );
  // Soft halo centered on the strike.
  final halo = Rect.fromCircle(
    center: Offset(boltX, horizon * 0.65),
    radius: math.max(w, h) * 0.72,
  );
  canvas.drawRect(
    screenRect,
    Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFFFFF).withValues(alpha: 0.46 * a),
          const Color(0xFFBBD9FF).withValues(alpha: 0.18 * a),
          const Color(0x00000000),
        ],
        stops: const [0.0, 0.32, 1.0],
      ).createShader(halo),
  );

  // The bolt itself is brightest in the first pulse of a strike.
  final boltAlpha = ((flash - 0.28) / 0.72).clamp(0.0, 1.0) * f;
  if (boltAlpha <= 0.02) return;
  final scale = h / 420.0;
  final path = Path()..moveTo(boltX, -h * 0.04);
  var x = boltX;
  const steps = 9;
  for (var i = 1; i <= steps; i++) {
    final t = i / steps;
    final y = -h * 0.04 + (horizon + h * 0.04) * t;
    final drift = (i == steps) ? 0.0 : (rnd.nextDouble() - 0.5) * w * 0.055;
    x = (boltX + drift).clamp(w * 0.04, w * 0.96);
    path.lineTo(x, y);
  }
  // A short fork partway down.
  final forkStartX = boltX + (rnd.nextDouble() - 0.5) * w * 0.02;
  final forkY = horizon * 0.38;
  final fork = Path()
    ..moveTo(forkStartX, forkY)
    ..lineTo(forkStartX + (rnd.nextDouble() - 0.5) * w * 0.08, forkY + h * 0.10)
    ..lineTo(
      forkStartX + (rnd.nextDouble() - 0.5) * w * 0.09,
      forkY + h * 0.19,
    );
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  // Wide blue glow under a thin bright core.
  canvas.drawPath(
    path,
    stroke
      ..color = const Color(0xFFBFDFFF).withValues(alpha: 0.35 * boltAlpha)
      ..strokeWidth = 9 * scale,
  );
  canvas.drawPath(
    fork,
    stroke
      ..color = const Color(0xFFBFDFFF).withValues(alpha: 0.28 * boltAlpha)
      ..strokeWidth = 5 * scale,
  );
  canvas.drawPath(
    path,
    stroke
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.92 * boltAlpha)
      ..strokeWidth = 2.4 * scale,
  );
  canvas.drawPath(
    fork,
    stroke
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.72 * boltAlpha)
      ..strokeWidth = 1.4 * scale,
  );
}

void _paintRain3D(
  Canvas canvas,
  Size size,
  double time,
  double f,
  WeatherView view,
) {
  _rainWash(canvas, size, f);
  final cam = _Cam3(view);
  const span = 640.0;
  const fallH = 320.0;
  final streak = Paint()
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;
  for (var i = 0; i < 150; i++) {
    final sx = _h(i, 1);
    final sy = _h(i, 2);
    final sp = 0.75 + 0.55 * _h(i, 3);
    final speed = fallH * (1.15 + 0.65 * sp);
    final phase = _wrap(_h(i, 4) + time * speed / fallH, 1.0);
    final z = fallH * (1 - phase);
    final wx = _anchored(sx + time * 0.012, view.camX, span);
    final wy = _anchored(sy + time * 0.004, view.camY, span);
    final bot = cam.project(wx, wy, z);
    if (bot == null) continue;
    final top = cam.project(wx, wy, z + 26 * sp);
    if (top == null) continue;
    if (!_onScreenP(bot.$1, size, margin: 80)) continue;
    final widthPx = (1.0 + 0.5 * sp) * bot.$2 * 0.7;
    streak
      ..color = const Color(0xFFD7E7F7).withValues(alpha: 0.46 * f)
      ..strokeWidth = widthPx.clamp(0.7, 5.0);
    canvas.drawLine(top.$1, bot.$1, streak);
    if (phase > 0.92) {
      final g = cam.project(wx, wy, 0);
      if (g == null || !_onScreenP(g.$1, size, margin: 40)) continue;
      final tp = ((phase - 0.92) / 0.08).clamp(0.0, 1.0);
      final r = (3.0 + tp * 12.0) * g.$2 * 0.55;
      if (r < 0.6) continue;
      canvas.drawOval(
        Rect.fromCenter(center: g.$1, width: r * 2.4, height: r * 0.9),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (1.0 * g.$2 * 0.5).clamp(0.6, 2.4)
          ..color = const Color(
            0xFFDCEBFA,
          ).withValues(alpha: (1 - tp) * 0.5 * f),
      );
    }
  }
}

void _paintSnow3D(
  Canvas canvas,
  Size size,
  double time,
  double f,
  WeatherView view,
) {
  final w = size.width;
  final h = size.height;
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
          const Color(0xFFE7F1FC).withValues(alpha: 0.16 * f),
          const Color(0xFFE7F1FC).withValues(alpha: 0.0),
        ],
      ).createShader(topRect),
  );
  final cam = _Cam3(view);
  const span = 620.0;
  const fallH = 280.0;
  final flake = Paint();
  // Settled snow patches on the ground.
  for (var i = 0; i < 46; i++) {
    final wx = _anchored(_h(i, 61), view.camX, span);
    final wy = _anchored(_h(i, 62), view.camY, span);
    final g = cam.project(wx, wy, 0);
    if (g == null || !_onScreenP(g.$1, size, margin: 30)) continue;
    final r = (5 + 9 * _h(i, 63)) * g.$2 * 0.55;
    if (r < 0.8) continue;
    canvas.drawOval(
      Rect.fromCenter(center: g.$1, width: r * 2.2, height: r * 0.8),
      Paint()..color = const Color(0xFFF2F8FF).withValues(alpha: 0.44 * f),
    );
  }
  for (var i = 0; i < 140; i++) {
    final sx = _h(i, 71);
    final sy = _h(i, 72);
    final speed = fallH * (0.42 + 0.55 * sy);
    final phase = _wrap(_h(i, 73) + time * speed / fallH, 1.0);
    final z = fallH * (1 - phase);
    final sway = math.sin(time * (0.6 + sy) + _h(i, 74) * math.pi * 2) * 9.0;
    final wx = _anchored(sx, view.camX, span) + sway;
    final wy = _anchored(sy, view.camY, span) + sway * 0.4;
    final a = 0.72 * f * (0.55 + 0.45 * _h(i, 76));
    if (phase > 0.90) {
      // Touching the ground: a small flat dot that fades out.
      final g = cam.project(wx, wy, 0);
      if (g == null || !_onScreenP(g.$1, size, margin: 30)) continue;
      final tp = ((phase - 0.90) / 0.10).clamp(0.0, 1.0);
      final r = (1.1 + 1.9 * _h(i, 75)) * g.$2 * 0.75;
      if (r < 0.6) continue;
      canvas.save();
      canvas.translate(g.$1.dx, g.$1.dy);
      canvas.scale(1, 1 - 0.6 * tp);
      flake.color = const Color(
        0xFFFFFFFF,
      ).withValues(alpha: a * (1 - 0.85 * tp));
      canvas.drawCircle(Offset.zero, r, flake);
      canvas.restore();
      continue;
    }
    final p = cam.project(wx, wy, z);
    if (p == null || !_onScreenP(p.$1, size)) continue;
    final r = (1.1 + 1.9 * _h(i, 75)) * p.$2 * 0.75;
    if (r < 0.6) continue;
    if (r > 1.8) {
      canvas.drawCircle(
        p.$1,
        r * 2.3,
        Paint()..color = const Color(0xFFF2F8FF).withValues(alpha: a * 0.14),
      );
    }
    flake.color = const Color(0xFFFFFFFF).withValues(alpha: a);
    canvas.drawCircle(p.$1, r, flake);
  }
  // A few large close flakes.
  for (var i = 0; i < 8; i++) {
    final sx = _h(i, 81);
    final sy = _h(i, 82);
    final speed = fallH * (0.5 + 0.3 * sy);
    final phase = _wrap(_h(i, 83) + time * speed / fallH, 1.0);
    final z = fallH * (1 - phase);
    final wx = _anchored(sx, view.camX, span) + math.sin(time * 0.9 + i) * 14.0;
    final wy = _anchored(sy, view.camY, span) + math.cos(time * 0.7 + i) * 8.0;
    if (phase > 0.93) {
      // Touching the ground: squash flat and fade away.
      final g = cam.project(wx, wy, 0);
      if (g == null || !_onScreenP(g.$1, size, margin: 30)) continue;
      final tp = ((phase - 0.93) / 0.07).clamp(0.0, 1.0);
      final r = (3.6 + 1.6 * _h(i, 84)) * g.$2 * 0.8;
      if (r < 0.6) continue;
      canvas.save();
      canvas.translate(g.$1.dx, g.$1.dy);
      canvas.scale(1, 1 - 0.65 * tp);
      canvas.drawCircle(
        Offset.zero,
        r * 0.8,
        Paint()
          ..color = const Color(
            0xFFFFFFFF,
          ).withValues(alpha: 0.7 * f * (1 - tp)),
      );
      canvas.restore();
      continue;
    }
    final p = cam.project(wx, wy, z);
    if (p == null || !_onScreenP(p.$1, size)) continue;
    final r = (3.6 + 1.6 * _h(i, 84)) * p.$2 * 0.8;
    canvas.drawCircle(
      p.$1,
      r * 2.4,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFFFFF).withValues(alpha: 0.5 * f),
            const Color(0xFFFFFFFF).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: p.$1, radius: r * 2.4)),
    );
    canvas.drawCircle(
      p.$1,
      r,
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.8 * f),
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
          const Color(0xFFEAF4FF).withValues(alpha: 0.20 * f),
        ],
        stops: const [0.0, 0.62, 1.0],
      ).createShader(rect),
  );
}

void _paintSpring3D(
  Canvas canvas,
  Size size,
  double time,
  double f,
  WeatherView view,
) {
  final w = size.width;
  final h = size.height;
  canvas.drawRect(
    Offset.zero & size,
    Paint()..color = const Color(0xFFFFD5E4).withValues(alpha: 0.07 * f),
  );
  // Soft sunbeams from the upper left.
  final beam = Paint();
  for (var i = 0; i < 4; i++) {
    final shimmer = 0.65 + 0.35 * math.sin(time * 0.45 + i * 1.4);
    final x = w * (-0.05 + i * 0.16);
    final bw = w * (0.08 + 0.02 * (i % 2));
    beam.color = const Color(0xFFFFF4E2).withValues(alpha: 0.05 * f * shimmer);
    final path = Path()
      ..moveTo(x, -10)
      ..lineTo(x + bw, -10)
      ..lineTo(x + bw + w * 0.42, h + 10)
      ..lineTo(x + w * 0.32, h + 10)
      ..close();
    canvas.drawPath(path, beam);
  }
  final cam = _Cam3(view);
  const span = 560.0;
  const fallH = 260.0;
  // Settled petals lying on the ground.
  for (var i = 0; i < 60; i++) {
    final wx = _anchored(_h(i, 91), view.camX, span);
    final wy = _anchored(_h(i, 92), view.camY, span);
    final g = cam.project(wx, wy, 0);
    if (g == null || !_onScreenP(g.$1, size, margin: 30)) continue;
    final s = (2.2 + 2.0 * _h(i, 93)) * g.$2 * 0.7;
    if (s < 0.6) continue;
    final color = _petalColors[i % _petalColors.length];
    canvas.save();
    canvas.translate(g.$1.dx, g.$1.dy);
    canvas.rotate(_h(i, 94) * math.pi);
    canvas.scale(1, 0.55);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: s * 1.8, height: s),
      Paint()..color = color.withValues(alpha: 0.55 * f),
    );
    canvas.restore();
  }
  for (var i = 0; i < 96; i++) {
    final sx = _h(i, 101);
    final sy = _h(i, 102);
    final speed = fallH * (0.32 + 0.34 * sy);
    final phase = _wrap(_h(i, 103) + time * speed / fallH, 1.0);
    final z = fallH * (1 - phase);
    final wx =
        _anchored(sx, view.camX, span) +
        math.sin(time * (0.7 + sy) + _h(i, 104) * math.pi * 2) * 16.0 +
        time * 6.0;
    final wy =
        _anchored(sy, view.camY, span) +
        math.cos(time * 0.6 + _h(i, 105) * math.pi * 2) * 9.0;
    final color = _petalColors[i % _petalColors.length];
    if (phase > 0.88) {
      // Landing on the ground: the petal lies flat and fades away.
      final g = cam.project(wx, wy, 0);
      if (g == null || !_onScreenP(g.$1, size, margin: 30)) continue;
      final tp = ((phase - 0.88) / 0.12).clamp(0.0, 1.0);
      final s = (2.6 + 2.0 * _h(i, 106)) * g.$2 * 0.7;
      if (s < 0.6) continue;
      canvas.save();
      canvas.translate(g.$1.dx, g.$1.dy);
      canvas.rotate(time * 1.4 + _h(i, 107) * math.pi * 2);
      canvas.scale(1, 0.5);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: s * 1.8, height: s),
        Paint()..color = color.withValues(alpha: 0.75 * f * (1 - tp * 0.6)),
      );
      canvas.restore();
      continue;
    }
    final p = cam.project(wx, wy, z);
    if (p == null || !_onScreenP(p.$1, size)) continue;
    final s = (2.6 + 2.0 * _h(i, 106)) * p.$2 * 0.7;
    if (s < 0.6) continue;
    canvas.save();
    canvas.translate(p.$1.dx, p.$1.dy);
    canvas.rotate(time * (1.4 + sy * 1.8) + _h(i, 107) * math.pi * 2);
    final flat = 0.45 + 0.55 * math.cos(time * 2.1 + _h(i, 104) * 3.0).abs();
    canvas.scale(1, flat);
    final path = Path()
      ..moveTo(0, s)
      ..cubicTo(s * 0.92, s * 0.50, s * 0.98, -s * 0.42, s * 0.22, -s)
      ..lineTo(0, -s * 0.62)
      ..lineTo(-s * 0.22, -s)
      ..cubicTo(-s * 0.98, -s * 0.42, -s * 0.92, s * 0.50, 0, s)
      ..close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.9 * f));
    canvas.drawLine(
      Offset(0, s * 0.72),
      Offset(0, -s * 0.5),
      Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.28 * f)
        ..strokeWidth = math.max(0.6, s * 0.10),
    );
    canvas.restore();
  }
}

void _paintWindy3D(
  Canvas canvas,
  Size size,
  double time,
  double f,
  WeatherView view,
) {
  canvas.drawRect(
    Offset.zero & size,
    Paint()..color = const Color(0xFFDDEBD8).withValues(alpha: 0.05 * f),
  );
  final cam = _Cam3(view);
  const span = 640.0;
  const fallH = 250.0;
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  // Wind gust arcs anchored in the world at low height.
  for (var i = 0; i < 12; i++) {
    final seed = _h(i, 111);
    final wy = _anchored(_h(i, 112), view.camY, span);
    final wx = _anchored(
      seed + time * (0.28 + 0.26 * _h(i, 113)),
      view.camX,
      span,
    );
    final z = 26 + 75 * _h(i, 114);
    final len = 90 + 110 * _h(i, 115);
    final a = cam.project(wx, wy, z);
    final b = cam.project(wx + len, wy, z);
    final mid = cam.project(wx + len * 0.5, wy, z - (8 + 14 * _h(i, 116)));
    if (a == null || b == null || mid == null) continue;
    if (!_onScreenP(a.$1, size, margin: 120) &&
        !_onScreenP(b.$1, size, margin: 120)) {
      continue;
    }
    final path = Path()
      ..moveTo(a.$1.dx, a.$1.dy)
      ..quadraticBezierTo(mid.$1.dx, mid.$1.dy, b.$1.dx, b.$1.dy);
    stroke
      ..color = const Color(
        0xFFFFFFFF,
      ).withValues(alpha: (0.18 + 0.16 * _h(i, 117)) * f)
      ..strokeWidth = (1.2 * a.$2 * 0.5).clamp(0.6, 3.0);
    canvas.drawPath(path, stroke);
  }
  // Leaves carried on the wind, falling from the sky to the ground.
  for (var i = 0; i < 54; i++) {
    final sx = _h(i, 121);
    final sy = _h(i, 122);
    final speed = fallH * (0.24 + 0.30 * sy);
    final phase = _wrap(_h(i, 123) + time * speed / fallH, 1.0);
    final z = fallH * (1 - phase);
    final wx =
        _anchored(sx + time * 0.11, view.camX, span) -
        math.sin(time * 1.4 + _h(i, 124) * 6.0) * 18.0;
    final wy =
        _anchored(sy, view.camY, span) +
        math.cos(time * 1.1 + _h(i, 125) * 6.0) * 12.0;
    final color = _leafColors[i % _leafColors.length];
    if (phase > 0.88) {
      // Landing on the ground: the leaf lies flat and fades away.
      final g = cam.project(wx, wy, 0);
      if (g == null || !_onScreenP(g.$1, size, margin: 30)) continue;
      final tp = ((phase - 0.88) / 0.12).clamp(0.0, 1.0);
      final s = (2.8 + 2.4 * _h(i, 126)) * g.$2 * 0.75;
      if (s < 0.6) continue;
      canvas.save();
      canvas.translate(g.$1.dx, g.$1.dy);
      canvas.rotate(time * 1.6 + _h(i, 127) * math.pi * 2);
      canvas.scale(1, 0.36);
      final path = Path()
        ..moveTo(-s * 1.7, 0)
        ..quadraticBezierTo(0, -s * 1.0, s * 1.7, 0)
        ..quadraticBezierTo(0, s * 1.0, -s * 1.7, 0)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = color.withValues(alpha: 0.78 * f * (1 - tp * 0.5)),
      );
      canvas.restore();
      continue;
    }
    final p = cam.project(wx, wy, z);
    if (p == null || !_onScreenP(p.$1, size)) continue;
    final s = (2.8 + 2.4 * _h(i, 126)) * p.$2 * 0.75;
    if (s < 0.6) continue;
    canvas.save();
    canvas.translate(p.$1.dx, p.$1.dy);
    canvas.rotate(time * (1.6 + 2.2 * sy) + _h(i, 127) * math.pi * 2);
    final flat = 0.32 + 0.68 * math.cos(time * 2.0 + _h(i, 124) * 4.0).abs();
    canvas.scale(1, flat);
    final path = Path()
      ..moveTo(-s * 1.7, 0)
      ..quadraticBezierTo(0, -s * 1.0, s * 1.7, 0)
      ..quadraticBezierTo(0, s * 1.0, -s * 1.7, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.88 * f));
    canvas.restore();
  }
  // Dust racing along the ground.
  for (var i = 0; i < 40; i++) {
    final wx = _anchored(
      _h(i, 131) + time * (0.25 + 0.25 * _h(i, 132)),
      view.camX,
      span,
    );
    final wy = _anchored(_h(i, 133), view.camY, span);
    final z = 2 + 22 * _h(i, 134);
    final p = cam.project(wx, wy, z);
    if (p == null || !_onScreenP(p.$1, size)) continue;
    final r = (0.8 + 1.2 * _h(i, 135)) * p.$2 * 0.6;
    if (r < 0.4) continue;
    canvas.drawCircle(
      p.$1,
      r,
      Paint()..color = const Color(0xFFFFF6DC).withValues(alpha: 0.3 * f),
    );
  }
}
