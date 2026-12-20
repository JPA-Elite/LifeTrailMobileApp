import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide DayPeriod;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/player/stick_figure.dart';
import '../game/state/game_state.dart';
import '../game/systems/core_systems.dart';
import '../models/game_time.dart';

/// A quiet look through the home's centre window.
///
/// The view is a live side-view street scene — the shopfronts across the
/// road, traffic in side profile, people on the pavement and the weather —
/// keyed to [GameTime.period] and the current weather. The player's own
/// home is never part of this scene. Drag to look along the street, pinch
/// or use the buttons to zoom like a telescope.
class WindowViewScreen extends ConsumerStatefulWidget {
  const WindowViewScreen({super.key});

  @override
  ConsumerState<WindowViewScreen> createState() => _WindowViewScreenState();
}

class _WindowViewScreenState extends ConsumerState<WindowViewScreen>
    with SingleTickerProviderStateMixin {
  static const double _minZoom = 1.0;
  static const double _maxZoom = 3.2;

  /// World units visible across the glass at zoom 1.
  static const double _baseViewWidth = 1500.0;

  /// Side-view scene size. The width matches the old town map so the four
  /// place chips still line up with their street sections.
  static const double _sceneWidth = 3900.0;
  static const double _sceneHeight = 600.0;

  /// Default view: Maple Apartments and the street below it.
  static const Offset _defaultCenter = Offset(0.415, 0.5);

  /// Current zoom of the telescope view and the normalised town point at
  /// the centre of the glass. Both drive drag-pan and pinch-zoom.
  double _zoom = _minZoom;
  Offset _center = _defaultCenter;
  Size _viewSize = Size.zero;

  double _gestureStartZoom = _minZoom;
  Offset _gestureStartCenter = _defaultCenter;
  Offset _gestureStartFocal = Offset.zero;
  bool _gestureActive = false;

  static const List<String> _placeNames = [
    'Rooftop garden',
    'Maple Apartments',
    'Corner Bakery',
    'Night Owl Laundromat',
  ];

  late final _TownSim _sim;
  late final Ticker _ticker;
  final ValueNotifier<int> _tick = ValueNotifier(0);
  final Map<String, ui.Image> _images = {};
  double _time = 0;
  Duration _lastElapsed = Duration.zero;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _sim = _TownSim();
    _ticker = createTicker((elapsed) {
      final dt = ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(
        0.0,
        0.05,
      );
      _lastElapsed = elapsed;
      _time += dt;
      _sim.update(dt);
      _tick.value++;
    });
    _ticker.start();
    _loadImages();
  }

  Future<void> _loadImages() async {
    const files = [
      'tree.png',
      'street_bench.png',
      'street_lamp.png',
      'street_hydrant.png',
    ];
    for (final file in files) {
      try {
        final data = await rootBundle.load('assets/images/$file');
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        if (_disposed) {
          frame.image.dispose();
          return;
        }
        _images[file] = frame.image;
        _tick.value++;
      } catch (_) {
        // Missing art falls back to the painted shapes.
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker.dispose();
    _tick.dispose();
    for (final image in _images.values) {
      image.dispose();
    }
    super.dispose();
  }

  Offset _clampCenter(Offset center, double zoom) {
    final size = _viewSize;
    if (size.isEmpty) return center;
    final glass = _WindowGeometry.glass(size);
    if (glass.width <= 0 || glass.height <= 0) return center;
    final viewW = _baseViewWidth / zoom;
    final viewH = viewW * glass.height / glass.width;
    final halfX = viewW / 2 / _sceneWidth;
    final halfY = viewH / 2 / _sceneHeight;
    return Offset(
      halfX >= 0.5 ? 0.5 : center.dx.clamp(halfX, 1 - halfX).toDouble(),
      halfY >= 0.5 ? 0.5 : center.dy.clamp(halfY, 1 - halfY).toDouble(),
    );
  }

  void _onScaleStart(ScaleStartDetails details) {
    _gestureActive = true;
    _gestureStartZoom = _zoom;
    _gestureStartCenter = _center;
    _gestureStartFocal = details.localFocalPoint;
  }

  void _onScaleUpdate(ScaleUpdateDetails details, Size size) {
    if (!_gestureActive) return;
    final glass = _WindowGeometry.glass(size);
    if (glass.width <= 0 || glass.height <= 0) return;
    final newZoom = (_gestureStartZoom * details.scale)
        .clamp(_minZoom, _maxZoom)
        .toDouble();

    double pxPerWorld(double z) => glass.width / (_baseViewWidth / z);
    final startLocal = _gestureStartFocal - glass.topLeft;
    final focalLocal = details.localFocalPoint - glass.topLeft;
    final startCenter = Offset(
      _gestureStartCenter.dx * _sceneWidth,
      _gestureStartCenter.dy * _sceneHeight,
    );
    // Pin the town point under the starting focal point while zooming, then
    // move it with the finger so one-finger drags pan the view.
    final anchor =
        startCenter +
        (startLocal - glass.center) / pxPerWorld(_gestureStartZoom);
    final newCenter =
        anchor - (focalLocal - glass.center) / pxPerWorld(newZoom);
    setState(() {
      _zoom = newZoom;
      _center = _clampCenter(
        Offset(newCenter.dx / _sceneWidth, newCenter.dy / _sceneHeight),
        newZoom,
      );
    });
  }

  void _onScaleEnd(ScaleEndDetails details) {
    _gestureActive = false;
  }

  void _zoomBy(double factor) {
    final next = (_zoom * factor).clamp(_minZoom, _maxZoom).toDouble();
    setState(() {
      _zoom = next;
      _center = _clampCenter(_center, next);
    });
  }

  void _resetView() {
    setState(() {
      _zoom = _minZoom;
      _center = _defaultCenter;
    });
  }

  int _activePlaceIndex() {
    if (_center.dx < 0.295) return 0;
    if (_center.dx < 0.477) return 1;
    if (_center.dx < 0.682) return 2;
    return 3;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(gameStateProvider);
    final period = state.time.period;
    final weather = state.weather;

    return Scaffold(
      backgroundColor: const Color(0xFF0D0A08),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          _viewSize = size;
          final zoomLabel = '${_zoom.toStringAsFixed(1)}×';
          return Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onScaleStart: _onScaleStart,
                onScaleUpdate: (details) => _onScaleUpdate(details, size),
                onScaleEnd: _onScaleEnd,
                child: AnimatedBuilder(
                  animation: _tick,
                  builder: (context, _) => CustomPaint(
                    painter: _WindowViewPainter(
                      tick: _tick.value,
                      t: _time,
                      period: period,
                      weather: weather,
                      center: _center,
                      zoom: _zoom,
                      sim: _sim,
                      images: _images,
                    ),
                  ),
                ),
              ),
              SafeArea(
                minimum: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                child: Column(
                  children: [
                    _topBar(state),
                    const Spacer(),
                    _bottomCard(state, period, weather, _activePlaceIndex()),
                  ],
                ),
              ),
              Positioned(
                right: 22,
                top: 0,
                bottom: 0,
                child: SafeArea(
                  child: Center(
                    child: _ZoomControls(
                      zoomLabel: zoomLabel,
                      canZoomIn: _zoom < _maxZoom - 0.01,
                      canZoomOut: _zoom > _minZoom + 0.01,
                      onZoomIn: () => _zoomBy(1.35),
                      onZoomOut: () => _zoomBy(1 / 1.35),
                      onReset: _resetView,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 56,
                child: IgnorePointer(
                  child: SafeArea(
                    bottom: false,
                    child: Center(
                      child: _TelescopeHint(
                        place: _placeNames[_activePlaceIndex()],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _topBar(GameState state) {
    return Row(
      children: [
        Material(
          color: Colors.black.withAlpha(145),
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            onTap: () => Navigator.of(context).pop(),
            borderRadius: BorderRadius.circular(999),
            child: const Padding(
              padding: EdgeInsets.fromLTRB(9, 6, 12, 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.arrow_back_rounded,
                    size: 16,
                    color: Color(0xFFFFF6E3),
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Step back',
                    style: TextStyle(
                      color: Color(0xFFFFF6E3),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'OUT THE WINDOW',
                style: TextStyle(
                  color: Color(0xFFFFF6E3),
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.7,
                  shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
                ),
              ),
              Text(
                'Maple Street, from the second floor',
                style: TextStyle(
                  color: Color(0xFFD7C9B8),
                  fontSize: 10,
                  shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
                ),
              ),
            ],
          ),
        ),
        _Pill(
          icon: Icons.schedule_rounded,
          label: state.time.clockLabel,
          tint: const Color(0xFF9BD8FF),
        ),
        const SizedBox(width: 6),
        _Pill(
          icon: Icons.wb_twilight_rounded,
          label: state.time.periodLabel,
          tint: _periodTint(state.time.period),
        ),
        const SizedBox(width: 6),
        _Pill(
          icon: _weatherIcon(state.weather),
          label: _weatherLabel(state.weather),
          tint: const Color(0xFFB8E6CF),
        ),
      ],
    );
  }

  Widget _bottomCard(
    GameState state,
    DayPeriod period,
    String weather,
    int activePlace,
  ) {
    return Align(
      alignment: Alignment.bottomLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500),
        padding: const EdgeInsets.fromLTRB(13, 10, 13, 10),
        decoration: BoxDecoration(
          color: const Color(0xFF17110D).withAlpha(225),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFFF6E3).withAlpha(28)),
          boxShadow: const [
            BoxShadow(
              color: Colors.black54,
              blurRadius: 22,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: _periodGradient(period),
                    ),
                  ),
                  child: Icon(
                    _periodIcon(period),
                    color: const Color(0xFFFFF6E3),
                    size: 16,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _lightLabel(state.time),
                        style: const TextStyle(
                          color: Color(0xFFFFF6E3),
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        _flavor(period),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFCFC0AF),
                          fontSize: 9.3,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Wrap(
              spacing: 5,
              runSpacing: 4,
              children: [
                for (var i = 0; i < _placeNames.length; i++)
                  _PlaceChip(label: _placeNames[i], active: i == activePlace),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _lightLabel(GameTime time) {
    if (time.period == DayPeriod.afternoon && time.hour < 15) {
      return 'Noon light';
    }
    switch (time.period) {
      case DayPeriod.morning:
        return 'Morning light';
      case DayPeriod.afternoon:
        return 'Afternoon light';
      case DayPeriod.evening:
        return 'Evening light';
      case DayPeriod.night:
        return 'Night light';
    }
  }

  static String _flavor(DayPeriod period) {
    switch (period) {
      case DayPeriod.morning:
        return 'The baker is rolling up the shutters. Cars roll down the '
            'highway and the town is already walking to school.';
      case DayPeriod.afternoon:
        return 'Sunlight slides across the rooftops. Traffic hums along the '
            'highway and neighbours cross the street below.';
      case DayPeriod.evening:
        return 'Windows blink on one by one. Headlights sweep the highway '
            'and a bicycle clicks home.';
      case DayPeriod.night:
        return 'The town hums low. Street lamps pool on the pavement while '
            'a few late cars pass below.';
    }
  }

  static List<Color> _periodGradient(DayPeriod period) {
    switch (period) {
      case DayPeriod.morning:
        return const [Color(0xFFFFB56B), Color(0xFF8ED8C4)];
      case DayPeriod.afternoon:
        return const [Color(0xFF5DB7E8), Color(0xFF8FD3F4)];
      case DayPeriod.evening:
        return const [Color(0xFFB54B6B), Color(0xFFFF9E5E)];
      case DayPeriod.night:
        return const [Color(0xFF25305A), Color(0xFF6A5AA8)];
    }
  }

  static Color _periodTint(DayPeriod period) {
    switch (period) {
      case DayPeriod.morning:
        return const Color(0xFFFFCF8A);
      case DayPeriod.afternoon:
        return const Color(0xFF9BD8FF);
      case DayPeriod.evening:
        return const Color(0xFFFFB4A2);
      case DayPeriod.night:
        return const Color(0xFFB6A8FF);
    }
  }

  static IconData _periodIcon(DayPeriod period) {
    switch (period) {
      case DayPeriod.morning:
        return Icons.wb_sunny_rounded;
      case DayPeriod.afternoon:
        return Icons.light_mode_rounded;
      case DayPeriod.evening:
        return Icons.wb_twilight_rounded;
      case DayPeriod.night:
        return Icons.nightlight_round;
    }
  }

  static IconData _weatherIcon(String weather) {
    switch (weather) {
      case WeatherKind.rainy:
      case WeatherKind.storm:
        return Icons.water_drop_rounded;
      case WeatherKind.cloudy:
        return Icons.cloud_rounded;
      default:
        return Icons.wb_sunny_outlined;
    }
  }

  static String _weatherLabel(String weather) {
    switch (weather) {
      case WeatherKind.rainy:
        return 'Rainy';
      case WeatherKind.storm:
        return 'Stormy';
      case WeatherKind.cloudy:
        return 'Cloudy';
      default:
        return 'Clear';
    }
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label, required this.tint});

  final IconData icon;
  final String label;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(130),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: tint, size: 13),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFFFF6E3),
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceChip extends StatelessWidget {
  const _PlaceChip({required this.label, this.active = false});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: active
            ? const Color(0xFFFFD27A).withAlpha(42)
            : Colors.white.withAlpha(13),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: active
              ? const Color(0xFFFFD27A).withAlpha(150)
              : Colors.white.withAlpha(18),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: active ? const Color(0xFFFFF6E3) : const Color(0xFFD7C9B8),
          fontSize: 8.2,
          fontWeight: active ? FontWeight.w700 : FontWeight.w600,
        ),
      ),
    );
  }
}

/// Small floating hint that makes pan and zoom discoverable.
class _TelescopeHint extends StatelessWidget {
  const _TelescopeHint({required this.place});

  final String place;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(135),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.visibility_rounded,
            size: 12,
            color: Color(0xFFFFD27A),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              '$place  ·  drag to look around  ·  pinch or +/− to zoom',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFEADFF2),
                fontSize: 8.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Vertical zoom pill over the right side of the window.
class _ZoomControls extends StatelessWidget {
  const _ZoomControls({
    required this.zoomLabel,
    required this.canZoomIn,
    required this.canZoomOut,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onReset,
  });

  final String zoomLabel;
  final bool canZoomIn;
  final bool canZoomOut;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    Widget button(
      IconData icon,
      String label,
      VoidCallback? onTap, {
      bool highlight = false,
    }) {
      return Tooltip(
        message: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(999),
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: Icon(
                icon,
                size: 19,
                color: onTap == null
                    ? const Color(0xFF7E756C)
                    : highlight
                    ? const Color(0xFFFFD27A)
                    : const Color(0xFFFFF6E3),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(145),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(
            Icons.zoom_in_rounded,
            'Zoom in',
            canZoomIn ? onZoomIn : null,
            highlight: true,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            child: Text(
              zoomLabel,
              style: const TextStyle(
                color: Color(0xFFFFF6E3),
                fontSize: 8.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          button(
            Icons.zoom_out_rounded,
            'Zoom out',
            canZoomOut ? onZoomOut : null,
          ),
          Container(width: 16, height: 1, color: Colors.white24),
          button(
            Icons.center_focus_strong_rounded,
            'Reset view',
            onReset,
            highlight: true,
          ),
        ],
      ),
    );
  }
}

class _WindowGeometry {
  /// Wooden frame around the window glass, in screen coordinates.
  static Rect window(Size size) => Rect.fromLTWH(
    size.width * 0.075,
    size.height * 0.095,
    size.width * 0.85,
    size.height * 0.78,
  );

  /// The glass pane the view is clipped to.
  static Rect glass(Size size) => window(size).deflate(24);
}

// --- Live town simulation ---------------------------------------------------

class _SimVehicle {
  double x;
  final int dir;
  final int lane;
  final bool bike;
  final double speed;
  final Color color;

  _SimVehicle({
    required this.x,
    required this.dir,
    required this.lane,
    required this.bike,
    required this.speed,
    required this.color,
  });
}

class _SimWalker {
  double x;
  final double facing;
  double phase = 0;
  double stride = 0;
  double idle = 0;
  double pause = 0;
  double pauseIn = 0;
  final double speed;
  final Color shirt;
  final Color skin;
  final Color hair;
  final int variant;

  _SimWalker({
    required this.x,
    required this.facing,
    required this.speed,
    required this.shirt,
    required this.skin,
    required this.hair,
    required this.variant,
  });
}

/// Lightweight side-view street traffic and pavement walkers for the window
/// view. Cars and bicycles share one road in two lanes, while townspeople
/// stroll side to side along the pavement in front of the shopfronts.
class _TownSim {
  static const double _street = _WindowViewScreenState._sceneWidth;

  final math.Random random;
  final List<_SimVehicle> vehicles = [];
  final List<_SimWalker> walkers = [];

  _TownSim({math.Random? random}) : random = random ?? math.Random(7) {
    _spawn();
  }

  void _spawn() {
    const carColors = [
      Color(0xFFCC4125),
      Color(0xFF4A86E8),
      Color(0xFFBDC3C7),
      Color(0xFF1F1A17),
      Color(0xFFFFD966),
      Color(0xFF8E7CC3),
    ];
    const laneSpeeds = [118.0, 136.0];
    for (var lane = 0; lane < 2; lane++) {
      final dir = lane == 0 ? 1 : -1;
      final speed = laneSpeeds[lane];
      const count = 4;
      for (var k = 0; k < count; k++) {
        vehicles.add(
          _SimVehicle(
            x: (k + random.nextDouble() * 0.45) * _street / count,
            dir: dir,
            lane: lane,
            bike: false,
            speed: speed,
            color: carColors[(k + lane * 2) % carColors.length],
          ),
        );
      }
      vehicles.add(
        _SimVehicle(
          x: (lane == 0 ? 1.72 : 2.38) * _street / count,
          dir: dir,
          lane: lane,
          bike: true,
          speed: speed,
          color: const Color(0xFFE69138),
        ),
      );
    }

    const shirts = [
      Color(0xFF6D9EEB),
      Color(0xFFE69138),
      Color(0xFF8E7CC3),
      Color(0xFF93C47D),
      Color(0xFFD5A6BD),
      Color(0xFF76A5AF),
      Color(0xFFCC4125),
      Color(0xFFB4A7D6),
    ];
    const hairs = [
      Color(0xFF3E2C22),
      Color(0xFF1F1A17),
      Color(0xFF6B4423),
      Color(0xFF2B2B2B),
    ];
    const skins = [
      Color(0xFFF7CDAE),
      Color(0xFFF2C9A4),
      Color(0xFFE0AC7E),
      Color(0xFFC68E63),
    ];
    for (var i = 0; i < 16; i++) {
      walkers.add(
        _SimWalker(
          x: random.nextDouble() * _street,
          facing: random.nextBool() ? 1.0 : -1.0,
          speed: 34 + random.nextDouble() * 24,
          shirt: shirts[i % shirts.length],
          skin: skins[i % skins.length],
          hair: hairs[i % hairs.length],
          variant: i % 5,
        ),
      );
    }
  }

  void update(double dt) {
    for (final v in vehicles) {
      v.x += v.dir * v.speed * dt;
      if (v.dir > 0 && v.x > _street + 140) v.x = -140;
      if (v.dir < 0 && v.x < -140) v.x = _street + 140;
    }
    for (final w in walkers) {
      w.idle += dt * 2.2;
      if (w.pause > 0) {
        w.pause -= dt;
        w.stride += (0 - w.stride) * (dt * 8).clamp(0.0, 1.0);
        continue;
      }
      w.pauseIn -= dt;
      if (w.pauseIn <= 0) {
        w.pauseIn = 7 + random.nextDouble() * 12;
        w.pause = 1.4 + random.nextDouble() * 3.0;
        continue;
      }
      w.x += w.facing * w.speed * dt;
      w.phase += dt * 8.4;
      w.stride += (1 - w.stride) * (dt * 8).clamp(0.0, 1.0);
      if (w.x < -50) w.x = _street + 50;
      if (w.x > _street + 50) w.x = -50;
    }
  }
}

// --- Painter ----------------------------------------------------------------

class _WindowViewPainter extends CustomPainter {
  _WindowViewPainter({
    required this.tick,
    required this.t,
    required this.period,
    required this.weather,
    required this.center,
    required this.zoom,
    required this.sim,
    required this.images,
  });

  final int tick;
  final double t;
  final DayPeriod period;
  final String weather;

  /// Normalised town point at the centre of the glass (0..1 per axis).
  final Offset center;
  final double zoom;
  final _TownSim sim;
  final Map<String, ui.Image> images;

  static const double baseViewWidth = _WindowViewScreenState._baseViewWidth;
  static const double sceneWidth = _WindowViewScreenState._sceneWidth;
  static const double sceneHeight = _WindowViewScreenState._sceneHeight;

  // Side-view layout in scene units. Buildings and props stand at [groundY],
  // the road sits between [curbY] and [roadBottomY], and the near pavement
  // fills the bottom edge of the glass.
  static const double groundY = 440.0;
  static const double curbY = 474.0;
  static const double roadBottomY = 566.0;
  static const double farLaneY = 518.0;
  static const double nearLaneY = 560.0;
  static const double walkY = 474.0;
  static const double propsY = 458.0;

  bool get _night => period == DayPeriod.night;
  bool get _evening => period == DayPeriod.evening;
  bool get _lit => _night || _evening;
  bool get _storm => weather == WeatherKind.storm;
  bool get _rainy => weather == WeatherKind.rainy || _storm;

  @override
  void paint(Canvas canvas, Size size) {
    _room(canvas, size);

    final window = _WindowGeometry.window(size);
    final glass = _WindowGeometry.glass(size);

    // Casing shadow.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        window.shift(const Offset(8, 10)).inflate(8),
        const Radius.circular(22),
      ),
      Paint()..color = Colors.black.withAlpha(100),
    );
    // Wooden frame.
    canvas.drawRRect(
      RRect.fromRectAndRadius(window, const Radius.circular(18)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7A4B2D), Color(0xFF3A2114)],
        ).createShader(window),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(window.deflate(5), const Radius.circular(14)),
      Paint()..color = const Color(0xFF25160E),
    );

    // The live town moves and zooms inside the clipped glass.
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(glass, const Radius.circular(8)));
    _town(canvas, glass);
    _weatherOverlay(canvas, glass);
    _glass(canvas, glass);
    canvas.restore();

    // Mullions.
    final bar = Paint()..color = const Color(0xFF6A4529);
    final barHi = Paint()
      ..color = const Color(0xFFB78352)
      ..strokeWidth = 1.5;
    canvas.drawRect(
      Rect.fromLTWH(glass.center.dx - 4, glass.top, 8, glass.height),
      bar,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        glass.left,
        glass.top + glass.height * 0.56,
        glass.width,
        7,
      ),
      bar,
    );
    canvas.drawLine(
      Offset(glass.center.dx - 1, glass.top),
      Offset(glass.center.dx - 1, glass.bottom),
      barHi,
    );
    canvas.drawLine(
      Offset(glass.left, glass.top + glass.height * 0.56 + 2),
      Offset(glass.right, glass.top + glass.height * 0.56 + 2),
      barHi,
    );
    // Brass latch.
    canvas.drawCircle(
      Offset(glass.center.dx, glass.top + glass.height * 0.56 + 4),
      4,
      Paint()..color = const Color(0xFFD9B75C),
    );
    canvas.drawCircle(
      Offset(glass.center.dx, glass.top + glass.height * 0.56 + 4),
      1.5,
      Paint()..color = const Color(0xFF7A5A1E),
    );

    _curtains(canvas, window);
    _sill(canvas, size, window);
  }

  void _room(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bg = Offset.zero & size;
    canvas.drawRect(
      bg,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _night
              ? const [Color(0xFF120E14), Color(0xFF1B1419), Color(0xFF0A0708)]
              : _evening
              ? const [Color(0xFF2A1B20), Color(0xFF3E241D), Color(0xFF150D09)]
              : const [Color(0xFF3A2A23), Color(0xFF4D392D), Color(0xFF1A110D)],
          stops: const [0, 0.7, 1],
        ).createShader(bg),
    );
    // Wallpaper lines.
    for (var x = 0.0; x < w; x += 46) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, h),
        Paint()..color = Colors.white.withAlpha(4),
      );
    }
    // Soft light pooling on the wall.
    final glow = Offset(w * 0.5, h * 0.36);
    canvas.drawCircle(
      glow,
      h * 0.55,
      Paint()
        ..shader = RadialGradient(
          colors: [
            (_night ? const Color(0xFF7F8FC9) : const Color(0xFFFFD9A0))
                .withAlpha(_night ? 12 : 18),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: glow, radius: h * 0.55)),
    );
  }

  /// Paints the live top-down town inside the glass.
  void _town(Canvas canvas, Rect glass) {
    final viewW = baseViewWidth / zoom;
    final viewH = viewW * glass.height / glass.width;
    final cx = center.dx * sceneWidth;
    final cy = center.dy * sceneHeight;
    final left = cx - viewW / 2;
    final top = cy - viewH / 2;
    final right = left + viewW;
    final bottom = top + viewH;
    final scale = glass.width / viewW;
    final horizonY = glass.top + (groundY - top) * scale;

    _sky(canvas, glass, horizonY);
    _skyline(canvas, glass, left, viewW, scale, horizonY);

    canvas.save();
    canvas.translate(glass.left, glass.top);
    canvas.scale(scale);
    canvas.translate(-left, -top);

    _ground(canvas, left, right, bottom);
    _hedgeBackdrop(canvas, left, right);
    _streetScenery(canvas, left, right);
    _streetProps(canvas, left, right);
    _walkers(canvas, left, right);
    _traffic(canvas, left, right);

    canvas.restore();
  }

  void _sky(Canvas canvas, Rect glass, double horizonY) {
    final ground = _night
        ? const Color(0xFF10131F)
        : _evening
        ? const Color(0xFF3A2A3F)
        : const Color(0xFF4E6A50);
    canvas.drawRect(glass, Paint()..color = ground);
    final bottomY = horizonY.clamp(glass.top + 1, glass.bottom + 1).toDouble();
    final skyRect = Rect.fromLTRB(glass.left, glass.top, glass.right, bottomY);
    final colors = _skyColors();
    canvas.drawRect(
      skyRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
          stops: const [0, 0.62, 1],
        ).createShader(skyRect),
    );
    if (_night) {
      for (var i = 0; i < 46; i++) {
        final fx = ((i * 73) % 97) / 97;
        final fy = ((i * 41) % 89) / 89;
        final sx = glass.left + fx * glass.width;
        final sy = glass.top + fy * glass.height * 0.72;
        if (sy > bottomY - 12) continue;
        final twinkle = (0.45 + 0.35 * math.sin(t * 2.1 + i * 1.7))
            .clamp(0.15, 0.9)
            .toDouble();
        canvas.drawCircle(
          Offset(sx, sy),
          0.9 + (i % 3) * 0.45,
          Paint()..color = Colors.white.withValues(alpha: twinkle),
        );
      }
    }
    _celestial(canvas, glass, horizonY);
    _clouds(canvas, glass, horizonY);
  }

  List<Color> _skyColors() {
    if (_storm) {
      return const [Color(0xFF2E3A4A), Color(0xFF4B5D6E), Color(0xFF6F8592)];
    }
    if (_rainy) {
      return const [Color(0xFF4C6273), Color(0xFF7A909E), Color(0xFFA9B9C2)];
    }
    switch (period) {
      case DayPeriod.morning:
        return const [Color(0xFF5E93C4), Color(0xFFF2B47E), Color(0xFFFFE2B8)];
      case DayPeriod.afternoon:
        return const [Color(0xFF4F9FE0), Color(0xFF8CC8EE), Color(0xFFD8EFFA)];
      case DayPeriod.evening:
        return const [Color(0xFF3B3A78), Color(0xFF9C4E7B), Color(0xFFFFA36A)];
      case DayPeriod.night:
        return const [Color(0xFF080E24), Color(0xFF172050), Color(0xFF343063)];
    }
  }

  void _celestial(Canvas canvas, Rect glass, double horizonY) {
    final hy = horizonY
        .clamp(
          glass.top + glass.height * 0.35,
          glass.bottom - glass.height * 0.10,
        )
        .toDouble();
    final (double fx, double above) = switch (period) {
      DayPeriod.morning => (0.20, glass.height * 0.36),
      DayPeriod.afternoon => (0.58, glass.height * 0.55),
      DayPeriod.evening => (0.82, glass.height * 0.32),
      DayPeriod.night => (0.74, glass.height * 0.45),
    };
    final cy = (hy - above).clamp(glass.top + 24, hy - 16).toDouble();
    final c = Offset(glass.left + glass.width * fx, cy);
    final r = (glass.shortestSide * 0.085).clamp(14.0, 34.0).toDouble();
    if (_night) {
      _glowDot(canvas, c, r * 4.2, const Color(0xFFDDE6FF), 0.18);
      canvas.drawCircle(c, r, Paint()..color = const Color(0xFFF3F1E2));
      canvas.drawCircle(
        c + Offset(-r * 0.30, -r * 0.20),
        r * 0.26,
        Paint()..color = const Color(0xFFD6D2BE),
      );
      canvas.drawCircle(
        c + Offset(r * 0.28, r * 0.24),
        r * 0.20,
        Paint()..color = const Color(0xFFD6D2BE),
      );
      return;
    }
    final sun = period == DayPeriod.evening
        ? const Color(0xFFFFB36B)
        : period == DayPeriod.morning
        ? const Color(0xFFFFD58A)
        : const Color(0xFFFFF2B0);
    _glowDot(canvas, c, r * 4.6, sun, _storm || _rainy ? 0.10 : 0.28);
    canvas.drawCircle(c, r, Paint()..color = sun);
  }

  void _clouds(Canvas canvas, Rect glass, double horizonY) {
    final color = _storm
        ? const Color(0xFF8C97A6)
        : _rainy
        ? const Color(0xFFC7D0DA)
        : _night
        ? const Color(0xFF2A3355)
        : _evening
        ? const Color(0xFFFFC9A8)
        : Colors.white;
    final span = glass.width + 280;
    for (var i = 0; i < 5; i++) {
      var fx =
          (i * 0.27 + t * 0.006 * (1 + i * 0.18) - center.dx * 0.35 + 4) % 1.0;
      fx = fx < 0 ? fx + 1 : fx;
      final cx = glass.left - 140 + fx * span;
      final cy = glass.top + glass.height * (0.10 + (i % 3) * 0.075);
      if (cy > horizonY - glass.height * 0.10) continue;
      final cw = glass.height * (0.24 + (i % 2) * 0.06);
      _cloud(canvas, Offset(cx, cy), cw, color);
    }
  }

  void _cloud(Canvas canvas, Offset c, double w, Color color) {
    final p = Paint()..color = color.withValues(alpha: _night ? 0.45 : 0.8);
    canvas.drawOval(Rect.fromCenter(center: c, width: w, height: w * 0.30), p);
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(-w * 0.22, -w * 0.08),
        width: w * 0.44,
        height: w * 0.32,
      ),
      p,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(w * 0.18, -w * 0.10),
        width: w * 0.48,
        height: w * 0.36,
      ),
      p,
    );
  }

  Color get _hillFar {
    if (_night) return const Color(0xFF1B2544);
    if (_evening) return const Color(0xFF5A3A55);
    if (_storm || _rainy) return const Color(0xFF5F7380);
    if (period == DayPeriod.morning) return const Color(0xFF7C9AA0);
    return const Color(0xFF7896A8);
  }

  Color get _hillNear {
    if (_night) return const Color(0xFF141C33);
    if (_evening) return const Color(0xFF3E2A40);
    if (_storm || _rainy) return const Color(0xFF465864);
    if (period == DayPeriod.morning) return const Color(0xFF5F7F7C);
    return const Color(0xFF5B7B84);
  }

  Color get _skylineColor {
    if (_night) return const Color(0xFF0E152B);
    if (_evening) return const Color(0xFF32233B);
    if (_storm || _rainy) return const Color(0xFF35444E);
    if (period == DayPeriod.morning) return const Color(0xFF4E6A70);
    return const Color(0xFF486471);
  }

  void _skyline(
    Canvas canvas,
    Rect glass,
    double left,
    double viewW,
    double scale,
    double horizonY,
  ) {
    if (horizonY <= glass.top - 40) return;
    final baseY = horizonY.clamp(glass.top - 20, glass.bottom + 140).toDouble();
    // Far hills.
    final farPeriod = 640.0 * scale;
    final farShift = left * 0.16 * scale;
    final farPaint = Paint()..color = _hillFar;
    for (
      double x = glass.left - farPeriod - (farShift % farPeriod);
      x < glass.right + farPeriod;
      x += farPeriod
    ) {
      final path = Path()
        ..moveTo(x, baseY + 2)
        ..quadraticBezierTo(
          x + farPeriod * 0.22,
          baseY - 76 * scale,
          x + farPeriod * 0.50,
          baseY - 34 * scale,
        )
        ..quadraticBezierTo(
          x + farPeriod * 0.72,
          baseY - 92 * scale,
          x + farPeriod,
          baseY + 2,
        )
        ..close();
      canvas.drawPath(path, farPaint);
    }
    // Near hills.
    final nearPeriod = 470.0 * scale;
    final nearShift = left * 0.28 * scale;
    final nearPaint = Paint()..color = _hillNear;
    for (
      double x = glass.left - nearPeriod - (nearShift % nearPeriod);
      x < glass.right + nearPeriod;
      x += nearPeriod
    ) {
      final path = Path()
        ..moveTo(x, baseY + 2)
        ..quadraticBezierTo(
          x + nearPeriod * 0.26,
          baseY - 46 * scale,
          x + nearPeriod * 0.52,
          baseY - 22 * scale,
        )
        ..quadraticBezierTo(
          x + nearPeriod * 0.78,
          baseY - 58 * scale,
          x + nearPeriod,
          baseY + 2,
        )
        ..close();
      canvas.drawPath(path, nearPaint);
    }
    // Distant rooftops.
    final silhouette = Paint()..color = _skylineColor;
    final firstK = ((left * 0.34 - 100) / 86.0).floor();
    final lastK = ((left * 0.34 + viewW + 100) / 86.0).ceil();
    for (var k = firstK; k <= lastK; k++) {
      final p = k * 86.0;
      final sx = glass.left + (p - left * 0.34) * scale;
      final bh = (26 + ((k * 37) % 23)) * scale;
      final bw = (44 + ((k * 19) % 26)) * scale;
      final topY = baseY - bh;
      canvas.drawRect(Rect.fromLTWH(sx, topY, bw, bh + 2), silhouette);
      if (k.isEven) {
        final roof = Path()
          ..moveTo(sx - 2, topY)
          ..lineTo(sx + bw / 2, topY - 10 * scale)
          ..lineTo(sx + bw + 2, topY)
          ..close();
        canvas.drawPath(roof, silhouette);
      }
      if (_lit) {
        final lit = Paint()
          ..color = const Color(
            0xFFFFD37A,
          ).withValues(alpha: _night ? 0.75 : 0.45);
        for (
          var wy = topY + 8 * scale;
          wy < baseY - 12 * scale;
          wy += 11 * scale
        ) {
          if (((k + wy.round()) % 3) != 0) continue;
          canvas.drawRect(
            Rect.fromLTWH(sx + bw * 0.28, wy, 4 * scale, 5 * scale),
            lit,
          );
          canvas.drawRect(
            Rect.fromLTWH(sx + bw * 0.58, wy, 4 * scale, 5 * scale),
            lit,
          );
        }
      }
    }
  }

  void _glowDot(Canvas canvas, Offset c, double r, Color color, double alpha) {
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  void _ground(Canvas canvas, double left, double right, double bottom) {
    final x0 = left - 40;
    final x1 = right + 40;
    final pave = _night ? const Color(0xFF55565E) : const Color(0xFFD6D0C4);
    final paveEdge = _night ? const Color(0xFF3E3F46) : const Color(0xFFB7B0A2);
    canvas.drawRect(
      Rect.fromLTRB(x0, groundY, x1, curbY),
      Paint()..color = pave,
    );
    canvas.drawRect(
      Rect.fromLTRB(x0, curbY - 4, x1, curbY),
      Paint()..color = paveEdge,
    );
    final seam = Paint()
      ..color = Colors.black.withValues(alpha: _night ? 0.16 : 0.07)
      ..strokeWidth = 1.4;
    for (var x = (left / 72).floor() * 72.0; x < right + 72; x += 72) {
      canvas.drawLine(Offset(x, groundY + 4), Offset(x, curbY - 5), seam);
    }
    canvas.drawLine(
      Offset(left - 40, groundY + 18),
      Offset(right + 40, groundY + 18),
      seam,
    );
    // Road.
    final road = _night
        ? const Color(0xFF1F2229)
        : _evening
        ? const Color(0xFF35343B)
        : const Color(0xFF464A50);
    canvas.drawRect(
      Rect.fromLTRB(x0, curbY, x1, roadBottomY),
      Paint()..color = road,
    );
    canvas.drawRect(
      Rect.fromLTRB(x0, curbY, x1, curbY + 5),
      Paint()..color = Colors.black.withValues(alpha: 0.22),
    );
    final line = const Color(0xFFE8E4D8);
    final dash = Paint()..color = line.withValues(alpha: _night ? 0.55 : 0.85);
    const dashLen = 86.0;
    const dashGap = 74.0;
    for (
      var x = (left / (dashLen + dashGap)).floor() * (dashLen + dashGap);
      x < right + dashLen;
      x += dashLen + dashGap
    ) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, curbY + 42, dashLen, 7),
          const Radius.circular(3.5),
        ),
        dash,
      );
    }
    final edge = Paint()..color = line.withValues(alpha: _night ? 0.35 : 0.55);
    canvas.drawRect(Rect.fromLTRB(x0, curbY + 10, x1, curbY + 14), edge);
    canvas.drawRect(
      Rect.fromLTRB(x0, roadBottomY - 14, x1, roadBottomY - 10),
      edge,
    );
    // Near pavement fills the bottom edge of the glass.
    final nearPave = _night ? const Color(0xFF43444B) : const Color(0xFFC9C2B5);
    canvas.drawRect(
      Rect.fromLTRB(x0, roadBottomY, x1, math.max(bottom, roadBottomY) + 120),
      Paint()..color = nearPave,
    );
    canvas.drawRect(
      Rect.fromLTRB(x0, roadBottomY, x1, roadBottomY + 5),
      Paint()..color = Colors.black.withValues(alpha: 0.2),
    );
  }

  /// Low hedge and tree line behind the shopfronts so gaps between buildings
  /// read as a green neighbourhood instead of empty sky.
  void _hedgeBackdrop(Canvas canvas, double left, double right) {
    final base = _night
        ? const Color(0xFF20301F)
        : _evening
        ? const Color(0xFF354A2A)
        : const Color(0xFF4E7438);
    final top = _night
        ? const Color(0xFF2C4129)
        : _evening
        ? const Color(0xFF466034)
        : const Color(0xFF659348);
    canvas.drawRect(
      Rect.fromLTRB(left - 40, groundY - 24, right + 40, groundY),
      Paint()..color = base,
    );
    final start = (left / 64).floor() * 64.0;
    for (var x = start; x < right + 64; x += 64) {
      final h = 20 + ((x.toInt() ~/ 64) * 7 % 9);
      canvas.drawCircle(
        Offset(x + 32, groundY - 24),
        h * 0.62,
        Paint()..color = top,
      );
    }
  }

  void _streetScenery(Canvas canvas, double left, double right) {
    if (right > 0 && left < 1180) _rooftopGarden(canvas);
    if (right > 1150 && left < 1860) _mapleApartments(canvas);
    if (right > 1860 && left < 2660) _cornerBakery(canvas);
    if (right > 2660 && left < 3900) _nightOwlLaundromat(canvas);
  }

  void _box(
    Canvas canvas,
    double x,
    double y,
    double w,
    double h,
    Color color, {
    double radius = 0,
  }) {
    if (radius <= 0) {
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), Paint()..color = color);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h),
          Radius.circular(radius),
        ),
        Paint()..color = color,
      );
    }
  }

  void _windowPane(
    Canvas canvas,
    double x,
    double y,
    double w,
    double h, {
    required bool lit,
    bool box = false,
    Color frame = const Color(0xFF4A382C),
  }) {
    _box(canvas, x - 4, y - 4, w + 8, h + 8, frame, radius: 3);
    if (lit) {
      _box(canvas, x, y, w, h, const Color(0xFFFFD37A), radius: 1);
      if (_lit) {
        _glowDot(
          canvas,
          Offset(x + w / 2, y + h / 2),
          w * 0.95,
          const Color(0xFFFFD37A),
          _night ? 0.26 : 0.14,
        );
      }
      _box(
        canvas,
        x + w * 0.36,
        y + h * 0.55,
        w * 0.28,
        h * 0.45,
        const Color(0xFF6B4A2A).withValues(alpha: 0.32),
      );
    } else {
      final glass = _night
          ? const Color(0xFF1B2233)
          : _evening
          ? const Color(0xFF3A2F45)
          : const Color(0xFF8FB8CE);
      _box(canvas, x, y, w, h, glass, radius: 1);
      final streak = Paint()
        ..color = Colors.white.withValues(alpha: _night ? 0.08 : 0.28)
        ..strokeWidth = math.max(2, w * 0.10);
      canvas.drawLine(
        Offset(x + w * 0.18, y + h * 0.85),
        Offset(x + w * 0.48, y + h * 0.12),
        streak,
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(x + w / 2 - 1.5, y, 3, h),
      Paint()..color = frame.withValues(alpha: 0.75),
    );
    _box(canvas, x - 6, y + h + 3, w + 12, 5, frame, radius: 1.5);
    if (box) {
      _flowerBox(canvas, x - 2, y + h + 8, w + 4);
    }
  }

  void _flowerBox(Canvas canvas, double x, double y, double w) {
    _box(canvas, x, y, w, 12, const Color(0xFF7A4B2D), radius: 2);
    final leaf = Paint()
      ..color = _night ? const Color(0xFF2E4A2A) : const Color(0xFF4F7D44);
    final bloom = Paint()
      ..color = _night ? const Color(0xFF9C4E5E) : const Color(0xFFE77A8B);
    final count = math.max(3, (w / 18).floor());
    for (var i = 0; i < count; i++) {
      final fx = x + 6 + i * (w - 12) / (count - 1);
      canvas.drawCircle(Offset(fx, y - 1), 6.5, leaf);
      if (i.isEven) canvas.drawCircle(Offset(fx + 1.5, y - 5), 3.2, bloom);
    }
  }

  void _signBoard(
    Canvas canvas,
    String text,
    double cx,
    double top, {
    double fontSize = 24,
    Color bg = const Color(0xFF3B2A22),
    Color fg = const Color(0xFFFFF3DC),
    Color? border,
    double padX = 14,
    double padY = 7,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: fg,
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final rect = Rect.fromCenter(
      center: Offset(cx, top + (tp.height + padY * 2) / 2),
      width: tp.width + padX * 2,
      height: tp.height + padY * 2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(6)),
      Paint()..color = bg,
    );
    if (border != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.deflate(2), const Radius.circular(5)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = border,
      );
    }
    tp.paint(
      canvas,
      Offset(rect.center.dx - tp.width / 2, rect.center.dy - tp.height / 2),
    );
  }

  void _awning(
    Canvas canvas,
    double x,
    double y,
    double w,
    double h,
    Color c1,
    Color c2,
  ) {
    const stripes = 14;
    final sw = w / stripes;
    for (var i = 0; i < stripes; i++) {
      final color = i.isEven ? c1 : c2;
      canvas.drawRect(
        Rect.fromLTWH(x + i * sw, y, sw + 0.5, h),
        Paint()..color = color,
      );
      canvas.drawArc(
        Rect.fromLTWH(x + i * sw, y + h - sw * 0.5, sw, sw),
        0,
        math.pi,
        true,
        Paint()..color = color,
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(x, y + h + sw * 0.42, w, 6),
      Paint()..color = Colors.black.withValues(alpha: 0.12),
    );
  }

  void _bush(Canvas canvas, double x, double baseY, double scale) {
    canvas.drawCircle(
      Offset(x, baseY - 16 * scale),
      22 * scale,
      Paint()
        ..color = _night ? const Color(0xFF22331F) : const Color(0xFF4E7A3A),
    );
    canvas.drawCircle(
      Offset(x - 14 * scale, baseY - 22 * scale),
      15 * scale,
      Paint()
        ..color = _night ? const Color(0xFF2B4126) : const Color(0xFF5F9445),
    );
    canvas.drawCircle(
      Offset(x + 15 * scale, baseY - 20 * scale),
      14 * scale,
      Paint()
        ..color = _night ? const Color(0xFF243722) : const Color(0xFF55893F),
    );
  }

  void _tree(Canvas canvas, double x, double baseY, double scale) {
    final image = images['tree.png'];
    if (image != null) {
      _spriteBottom(canvas, 'tree.png', x, baseY, 132 * scale);
      return;
    }
    final trunk = Paint()
      ..color = _night ? const Color(0xFF2E241D) : const Color(0xFF5A3E2B);
    canvas.drawRect(
      Rect.fromLTWH(x - 6 * scale, baseY - 60 * scale, 12 * scale, 60 * scale),
      trunk,
    );
    final leaf = _night ? const Color(0xFF22361F) : const Color(0xFF4F7D44);
    final leafLight = _night
        ? const Color(0xFF2C4527)
        : const Color(0xFF5F964F);
    canvas.drawCircle(
      Offset(x, baseY - 88 * scale),
      44 * scale,
      Paint()..color = leaf,
    );
    canvas.drawCircle(
      Offset(x - 30 * scale, baseY - 70 * scale),
      26 * scale,
      Paint()..color = leafLight,
    );
    canvas.drawCircle(
      Offset(x + 28 * scale, baseY - 74 * scale),
      28 * scale,
      Paint()..color = leaf,
    );
  }

  void _rooftopGarden(Canvas canvas) {
    const x = 250.0;
    const w = 590.0;
    final top = groundY - 148;
    // Low building with a rooftop garden.
    _box(canvas, x, top, w, 148, const Color(0xFFE9D8BD));
    _box(canvas, x, groundY - 16, w, 16, const Color(0xFFB98A63));
    _box(canvas, x, top, 18, 148, const Color(0xFFC79A74));
    _box(canvas, x + w - 18, top, 18, 148, const Color(0xFFC79A74));
    _windowPane(canvas, x + 52, top + 44, 104, 66, lit: _night, box: true);
    _windowPane(canvas, x + w - 156, top + 44, 104, 66, lit: _evening);
    // Door.
    final doorX = x + w / 2 - 30;
    _box(
      canvas,
      doorX - 5,
      top + 42,
      70,
      106,
      const Color(0xFF4A3222),
      radius: 3,
    );
    _box(canvas, doorX, top + 46, 60, 102, const Color(0xFF7A5437), radius: 2);
    _box(
      canvas,
      doorX + 8,
      top + 54,
      44,
      44,
      _lit ? const Color(0xFFFFD37A) : const Color(0xFFB8D4E3),
      radius: 2,
    );
    canvas.drawCircle(
      Offset(doorX + 52, top + 100),
      3.5,
      Paint()..color = const Color(0xFFE8C36A),
    );
    _box(
      canvas,
      doorX - 14,
      groundY - 7,
      88,
      7,
      const Color(0xFFB8AD9B),
      radius: 2,
    );
    _signBoard(
      canvas,
      'Rooftop Garden',
      x + w / 2,
      top + 2,
      fontSize: 15,
      bg: const Color(0xFF4E6B38),
      fg: const Color(0xFFF4F0D8),
      border: const Color(0xFF2E4420),
      padX: 10,
      padY: 3,
    );
    // Roof deck, railing and planters.
    _box(
      canvas,
      x - 8,
      top - 10,
      w + 16,
      12,
      const Color(0xFF8A5E3B),
      radius: 3,
    );
    final rail = Paint()
      ..color = const Color(0xFF5B4636)
      ..strokeWidth = 3;
    canvas.drawLine(Offset(x + 4, top - 34), Offset(x + w - 4, top - 34), rail);
    for (var i = 0; i <= 14; i++) {
      final rx = x + 4 + i * (w - 8) / 14;
      canvas.drawLine(Offset(rx, top - 34), Offset(rx, top - 10), rail);
    }
    for (final px in [x + 44.0, x + 180.0, x + 440.0, x + 512.0]) {
      _box(canvas, px, top - 26, 74, 16, const Color(0xFF8A5A3A), radius: 2);
      for (var i = 0; i < 4; i++) {
        canvas.drawCircle(
          Offset(px + 10 + i * 18, top - 28),
          12,
          Paint()
            ..color = i.isEven
                ? const Color(0xFF4F7D44)
                : const Color(0xFF5F964F),
        );
      }
      canvas.drawCircle(
        Offset(px + 24, top - 34),
        4,
        Paint()..color = const Color(0xFFF2A0B4),
      );
      canvas.drawCircle(
        Offset(px + 52, top - 33),
        4,
        Paint()..color = const Color(0xFFFFE07A),
      );
    }
    // Pergola frame.
    final px0 = x + 252;
    final px1 = px0 + 168;
    _box(canvas, px0, top - 74, 6, 64, const Color(0xFF6B4529));
    _box(canvas, px1 - 6, top - 74, 6, 64, const Color(0xFF6B4529));
    _box(
      canvas,
      px0 - 12,
      top - 80,
      px1 - px0 + 24,
      8,
      const Color(0xFF7A5333),
      radius: 2,
    );
    for (var i = 0; i < 6; i++) {
      final bx = px0 + 6 + i * (px1 - px0 - 12) / 5;
      _box(canvas, bx - 2, top - 88, 4, 10, const Color(0xFF5C3E26));
    }
    final vine = Paint()
      ..color = const Color(0xFF4F7D44)
      ..strokeWidth = 3;
    canvas.drawLine(Offset(px0 + 4, top - 10), Offset(px0 + 4, top - 66), vine);
    canvas.drawLine(Offset(px1 - 4, top - 10), Offset(px1 - 4, top - 60), vine);
    // String lights under the pergola.
    for (var i = 0; i < 5; i++) {
      final lx = px0 + 18 + i * 33;
      final ly = top - 62 + math.sin(i * math.pi / 4) * 6;
      final on = _lit;
      canvas.drawCircle(
        Offset(lx, ly),
        on ? 10 : 3,
        Paint()
          ..color = (on ? const Color(0xFFFFD37A) : const Color(0xFFE8D9B8))
              .withValues(alpha: on ? 0.22 : 0.8),
      );
      canvas.drawCircle(
        Offset(lx, ly),
        3.4,
        Paint()..color = on ? const Color(0xFFFFE6A8) : const Color(0xFFE8D9B8),
      );
    }
    // Roof tree in a planter.
    _tree(canvas, x + w - 44, top - 8, 0.78);
    _bush(canvas, x - 26, groundY - 2, 1.0);
    _bush(canvas, x + w + 34, groundY - 2, 0.9);
  }

  void _mapleApartments(Canvas canvas) {
    const x = 1200.0;
    const w = 620.0;
    const h = 330.0;
    final top = groundY - h;
    const wall = Color(0xFFB36850);
    const trim = Color(0xFF8D4B3B);
    const stone = Color(0xFFD9C7B2);
    _box(canvas, x, top, w, h, wall);
    final mortar = Paint()
      ..color = Colors.black.withValues(alpha: 0.06)
      ..strokeWidth = 1.2;
    for (var y = top + 40; y < groundY; y += 26) {
      canvas.drawLine(Offset(x, y), Offset(x + w, y), mortar);
    }
    // Cornice and stone base.
    _box(canvas, x - 12, top - 14, w + 24, 18, trim, radius: 3);
    _box(canvas, x - 6, top + 2, w + 12, 6, const Color(0xFFE3B7A0));
    _box(canvas, x, groundY - 26, w, 26, stone);
    _box(canvas, x, groundY - 30, w, 5, const Color(0xFFBFA98F));
    // Rooftop tank and antenna.
    final tankX = x + w - 100;
    final tankBase = top - 16;
    _box(canvas, tankX - 4, tankBase - 24, 6, 24, const Color(0xFF4E3A2C));
    _box(canvas, tankX + 44, tankBase - 24, 6, 24, const Color(0xFF4E3A2C));
    _box(
      canvas,
      tankX - 10,
      tankBase - 76,
      64,
      54,
      const Color(0xFF7B5B43),
      radius: 6,
    );
    _box(
      canvas,
      tankX - 12,
      tankBase - 84,
      68,
      10,
      const Color(0xFF5E4432),
      radius: 4,
    );
    final hoop = Paint()
      ..color = const Color(0xFF5E4432).withValues(alpha: 0.45)
      ..strokeWidth = 3;
    canvas.drawLine(
      Offset(tankX - 8, tankBase - 62),
      Offset(tankX + 52, tankBase - 62),
      hoop,
    );
    canvas.drawLine(
      Offset(tankX - 8, tankBase - 42),
      Offset(tankX + 52, tankBase - 42),
      hoop,
    );
    final antX = x + 74;
    final metal = Paint()
      ..color = const Color(0xFF3E3A35)
      ..strokeWidth = 3;
    canvas.drawLine(Offset(antX, top - 14), Offset(antX, top - 66), metal);
    canvas.drawLine(
      Offset(antX - 18, top - 52),
      Offset(antX + 18, top - 52),
      metal,
    );
    canvas.drawLine(
      Offset(antX - 12, top - 62),
      Offset(antX + 12, top - 62),
      metal,
    );
    // Rooftop sign.
    _signBoard(
      canvas,
      'Maple Apartments',
      x + w / 2,
      top - 54,
      fontSize: 23,
      bg: const Color(0xFF3E2B24),
      fg: const Color(0xFFFFE9C4),
      border: const Color(0xFFD9A441),
      padX: 16,
      padY: 6,
    );
    // Ground floor entrance.
    final groundTop = groundY - 104;
    const doorX = x + w / 2;
    _box(canvas, doorX - 64, groundTop + 14, 128, 14, trim, radius: 3);
    _box(
      canvas,
      doorX - 54,
      groundTop + 28,
      108,
      76,
      const Color(0xFF4B3324),
      radius: 3,
    );
    _box(
      canvas,
      doorX - 44,
      groundTop + 34,
      40,
      70,
      _lit ? const Color(0xFFFFD37A) : const Color(0xFFA9C7D8),
      radius: 2,
    );
    _box(
      canvas,
      doorX + 4,
      groundTop + 34,
      40,
      70,
      const Color(0xFF5E402C),
      radius: 2,
    );
    canvas.drawCircle(
      Offset(doorX + 12, groundTop + 70),
      3,
      Paint()..color = const Color(0xFFE8C36A),
    );
    _box(
      canvas,
      doorX - 70,
      groundY - 8,
      140,
      8,
      const Color(0xFFCFC3B0),
      radius: 2,
    );
    _box(
      canvas,
      doorX - 58,
      groundY - 15,
      116,
      8,
      const Color(0xFFBFB29E),
      radius: 2,
    );
    _windowPane(canvas, x + 58, groundTop + 26, 112, 68, lit: _lit, box: true);
    _windowPane(
      canvas,
      x + w - 170,
      groundTop + 26,
      112,
      68,
      lit: _night,
      box: true,
    );
    // Wall lamps.
    for (final lx in [doorX - 84.0, doorX + 84.0]) {
      _box(
        canvas,
        lx - 4,
        groundTop + 28,
        8,
        16,
        const Color(0xFF3E2E22),
        radius: 2,
      );
      if (_lit) {
        _glowDot(
          canvas,
          Offset(lx, groundTop + 32),
          26,
          const Color(0xFFFFD37A),
          0.35,
        );
      }
      canvas.drawCircle(
        Offset(lx, groundTop + 32),
        5,
        Paint()
          ..color = _lit ? const Color(0xFFFFE9B0) : const Color(0xFFE0D2B8),
      );
    }
    // Upper floors: windows and balconies.
    const cols = 5;
    const margin = 54.0;
    final colW = (w - margin * 2) / cols;
    for (var floor = 0; floor < 3; floor++) {
      final fy = groundTop - 64 - floor * 72;
      for (var col = 0; col < cols; col++) {
        final wx = x + margin + col * colW + (colW - 48) / 2;
        final lit = _lit && ((floor * 3 + col * 5 + 2) % 7 < (_night ? 4 : 3));
        final hasBalcony = (col == 1 || col == 3) && floor.isEven;
        _windowPane(canvas, wx, fy, 48, 52, lit: lit, box: hasBalcony);
        if (hasBalcony) {
          _box(canvas, wx - 16, fy + 56, 80, 7, stone, radius: 2);
          final railPaint = Paint()
            ..color = const Color(0xFF3F332B)
            ..strokeWidth = 2;
          canvas.drawLine(
            Offset(wx - 12, fy + 26),
            Offset(wx + 64, fy + 26),
            railPaint,
          );
          for (var i = 0; i < 6; i++) {
            final rx = wx - 12 + i * 76 / 5;
            canvas.drawLine(
              Offset(rx, fy + 26),
              Offset(rx, fy + 56),
              railPaint,
            );
          }
          canvas.drawCircle(
            Offset(wx - 2, fy + 28),
            7,
            Paint()
              ..color = _night
                  ? const Color(0xFF2E4428)
                  : const Color(0xFF4F7D44),
          );
        }
      }
    }
    _bush(canvas, x - 24, groundY - 2, 0.9);
    _bush(canvas, x + w + 24, groundY - 2, 0.9);
  }

  void _cornerBakery(Canvas canvas) {
    const x = 1920.0;
    const w = 620.0;
    const h = 250.0;
    final top = groundY - h;
    const wall = Color(0xFFF1D3A0);
    const timber = Color(0xFF6B4429);
    const trim = Color(0xFF8C5A38);
    _box(canvas, x, top, w, h, wall);
    // Timber framing.
    canvas.drawRect(Rect.fromLTWH(x, top + 112, w, 6), Paint()..color = timber);
    canvas.drawRect(Rect.fromLTWH(x, top, 12, h), Paint()..color = timber);
    canvas.drawRect(
      Rect.fromLTWH(x + w - 12, top, 12, h),
      Paint()..color = timber,
    );
    canvas.drawRect(Rect.fromLTWH(x, top, w, 10), Paint()..color = timber);
    _box(canvas, x, groundY - 22, w, 22, const Color(0xFFB7A48C));
    // Roof trim and scallops.
    _box(canvas, x - 10, top - 16, w + 20, 16, trim, radius: 3);
    for (var i = 0; i < 20; i++) {
      final sx = x + 14 + i * (w - 28) / 19;
      canvas.drawArc(
        Rect.fromCircle(center: Offset(sx, top + 2), radius: 10),
        0,
        math.pi,
        true,
        Paint()..color = trim,
      );
    }
    // Chimney with smoke.
    final chimX = x + 486;
    _box(canvas, chimX, top - 66, 44, 54, const Color(0xFF9C5B3C));
    _box(
      canvas,
      chimX - 5,
      top - 72,
      54,
      10,
      const Color(0xFF6B3E28),
      radius: 2,
    );
    for (var i = 0; i < 4; i++) {
      final rise = (t * 20 + i * 24) % 84;
      final puff = (1 - rise / 84).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(chimX + 22 + math.sin(t * 0.9 + i * 1.4) * 10, top - 82 - rise),
        7 + i * 2.2,
        Paint()
          ..color = (_night ? const Color(0xFF8D93A8) : Colors.white)
              .withValues(alpha: 0.40 * puff),
      );
    }
    // Pediment sign.
    final ped = Rect.fromCenter(
      center: Offset(x + w / 2, top - 42),
      width: 304,
      height: 70,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(ped, const Radius.circular(10)),
      Paint()..color = const Color(0xFF4A2E1E),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(ped.deflate(4), const Radius.circular(8)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFFE8B86B),
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(ped.left + 44, ped.center.dy + 5),
        width: 34,
        height: 26,
      ),
      math.pi,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFE8B86B),
    );
    _signBoard(
      canvas,
      'Corner Bakery',
      ped.center.dx + 14,
      ped.top + 19,
      fontSize: 22,
      bg: Colors.transparent,
      fg: const Color(0xFFFFE9C4),
      padX: 4,
      padY: 2,
    );
    // Upper floor windows.
    for (var i = 0; i < 3; i++) {
      final wx = x + 76 + i * 200;
      final lit = _lit && (i != 1 || _night);
      _windowPane(canvas, wx, top + 30, 72, 54, lit: lit, box: true);
    }
    // Shopfront: display window, door, second window.
    _bakeryWindow(canvas, x + 44, top + 142, 250, 64);
    final dx = x + 326;
    final doorTop = top + 120;
    final doorH = groundY - 22 - doorTop;
    _box(
      canvas,
      dx - 6,
      doorTop - 6,
      90,
      doorH + 6,
      const Color(0xFF6B4429),
      radius: 3,
    );
    _box(canvas, dx, doorTop, 78, doorH, const Color(0xFF8F5B34), radius: 2);
    _box(
      canvas,
      dx + 9,
      doorTop + 10,
      60,
      doorH * 0.50,
      _lit ? const Color(0xFFFFD995) : const Color(0xFFBED9E6),
      radius: 2,
    );
    canvas.drawLine(
      Offset(dx + 39, doorTop + 10),
      Offset(dx + 39, doorTop + 10 + doorH * 0.50),
      Paint()
        ..color = const Color(0xFF6B4429)
        ..strokeWidth = 4,
    );
    _box(
      canvas,
      dx + 9,
      doorTop + 18 + doorH * 0.50,
      60,
      doorH * 0.32,
      const Color(0xFF7A4B2A),
      radius: 2,
    );
    canvas.drawCircle(
      Offset(dx + 66, doorTop + 56),
      3.5,
      Paint()..color = const Color(0xFFE8C36A),
    );
    _box(
      canvas,
      dx - 10,
      groundY - 6,
      98,
      6,
      const Color(0xFFB8AD9B),
      radius: 2,
    );
    _bakeryWindow(canvas, x + 452, top + 142, 128, 64);
    // Striped awning over the shopfront.
    _awning(
      canvas,
      x + 20,
      top + 100,
      w - 40,
      22,
      const Color(0xFFD98B8B),
      const Color(0xFFFFF3E0),
    );
    // Wall lantern by the door.
    _box(
      canvas,
      dx - 26,
      doorTop + 6,
      8,
      15,
      const Color(0xFF3E2E22),
      radius: 2,
    );
    if (_lit) {
      _glowDot(
        canvas,
        Offset(dx - 22, doorTop + 10),
        30,
        const Color(0xFFFFD37A),
        0.35,
      );
    }
    canvas.drawCircle(
      Offset(dx - 22, doorTop + 10),
      5,
      Paint()..color = _lit ? const Color(0xFFFFE9B0) : const Color(0xFFE0D2B8),
    );
    // Sidewalk chalkboard and potted plants.
    final boardX = x + 190;
    final boardY = groundY + 24;
    canvas.drawLine(
      Offset(boardX - 14, boardY),
      Offset(boardX - 4, boardY - 38),
      Paint()
        ..color = const Color(0xFF6B4429)
        ..strokeWidth = 4,
    );
    canvas.drawLine(
      Offset(boardX + 14, boardY),
      Offset(boardX + 4, boardY - 38),
      Paint()
        ..color = const Color(0xFF6B4429)
        ..strokeWidth = 4,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(boardX - 16, boardY - 46, 32, 34),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF2E2A28),
    );
    for (var i = 0; i < 3; i++) {
      canvas.drawRect(
        Rect.fromLTWH(boardX - 10, boardY - 40 + i * 8, 20, 2.5),
        Paint()..color = const Color(0xFFE8DCC2).withValues(alpha: 0.8),
      );
    }
    for (final px in [dx - 42.0, dx + 104.0]) {
      _box(
        canvas,
        px - 11,
        groundY - 22,
        22,
        18,
        const Color(0xFFB7793E),
        radius: 3,
      );
      canvas.drawCircle(
        Offset(px, groundY - 32),
        13,
        Paint()
          ..color = _night ? const Color(0xFF2E4428) : const Color(0xFF4F7D44),
      );
      canvas.drawCircle(
        Offset(px + 5, groundY - 38),
        9,
        Paint()
          ..color = _night ? const Color(0xFF36502E) : const Color(0xFF5F964F),
      );
    }
  }

  void _bakeryWindow(Canvas canvas, double x, double y, double w, double h) {
    _box(
      canvas,
      x - 6,
      y - 6,
      w + 12,
      h + 12,
      const Color(0xFF6B4429),
      radius: 3,
    );
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(x, y, w, h));
    canvas.drawRect(
      Rect.fromLTWH(x, y, w, h),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _lit
              ? const [Color(0xFFFFE2A8), Color(0xFFF4B86A)]
              : const [Color(0xFFFFE9C4), Color(0xFFE9B97A)],
        ).createShader(Rect.fromLTWH(x, y, w, h)),
    );
    final shelf = Paint()..color = const Color(0xFF9C6A3C);
    for (final fy in [y + h * 0.42, y + h * 0.72]) {
      canvas.drawRect(Rect.fromLTWH(x + 4, fy, w - 8, 4), shelf);
    }
    final bread = Paint()..color = const Color(0xFFC9853F);
    final crust = Paint()
      ..color = const Color(0xFFA5642C)
      ..strokeWidth = 1.6;
    for (final fy in [y + h * 0.42, y + h * 0.72]) {
      final count = math.max(3, (w / 42).floor());
      for (var i = 0; i < count; i++) {
        final bx = x + 18 + i * (w - 36) / (count - 1);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(bx, fy - 9), width: 26, height: 15),
          bread,
        );
        canvas.drawLine(
          Offset(bx - 6, fy - 13),
          Offset(bx + 6, fy - 13),
          crust,
        );
      }
    }
    final count = math.max(3, (w / 46).floor());
    for (var i = 0; i < count; i++) {
      final bx = x + 22 + i * (w - 44) / (count - 1);
      canvas.drawCircle(
        Offset(bx, y + h - 15),
        10,
        Paint()
          ..color = i.isEven
              ? const Color(0xFFE8A0A8)
              : const Color(0xFFF2D28B),
      );
      canvas.drawCircle(
        Offset(bx, y + h - 19),
        4.5,
        Paint()..color = const Color(0xFFB4434F),
      );
    }
    canvas.restore();
    final frame = Paint()
      ..color = const Color(0xFF6B4429)
      ..strokeWidth = 5;
    canvas.drawLine(Offset(x + w / 2, y), Offset(x + w / 2, y + h), frame);
    canvas.drawLine(
      Offset(x + w * 0.20, y + 4),
      Offset(x + w * 0.36, y + h * 0.55),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..strokeWidth = 6,
    );
    _flowerBox(canvas, x - 2, y + h + 10, w + 4);
  }

  void _nightOwlLaundromat(Canvas canvas) {
    const x = 2740.0;
    const w = 670.0;
    const h = 230.0;
    final top = groundY - h;
    const wall = Color(0xFF3E3B6B);
    const trim = Color(0xFF28254A);
    const accent = Color(0xFFF2C14E);
    _box(canvas, x, top, w, h, wall);
    final mortar = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..strokeWidth = 1.2;
    for (var y = top + 34; y < groundY; y += 24) {
      canvas.drawLine(Offset(x, y), Offset(x + w, y), mortar);
    }
    _box(canvas, x - 10, top - 16, w + 20, 18, trim, radius: 3);
    _box(canvas, x - 4, top + 2, w + 8, 5, const Color(0xFF6B67A8));
    _box(canvas, x, top, 10, h, trim);
    _box(canvas, x + w - 10, top, 10, h, trim);
    _box(canvas, x, groundY - 20, w, 20, const Color(0xFF23203F));
    // Rooftop neon sign with owl and crescent moon.
    final signRect = Rect.fromCenter(
      center: Offset(x + w / 2, top - 38),
      width: 420,
      height: 64,
    );
    final neon = _lit;
    if (neon) {
      _glowDot(canvas, signRect.center, 250, accent, _night ? 0.30 : 0.18);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(signRect, const Radius.circular(12)),
      Paint()..color = const Color(0xFF191633),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(signRect.deflate(3), const Radius.circular(10)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = neon ? accent : const Color(0xFF8D86C9),
    );
    final owl = Offset(signRect.left + 46, signRect.center.dy);
    final feather = Paint()..color = const Color(0xFF5A4E8F);
    canvas.drawCircle(owl, 21, feather);
    final eyeWhite = Paint()
      ..color = neon ? const Color(0xFFFFE08A) : const Color(0xFFDDD8F0);
    canvas.drawCircle(owl + const Offset(-8, -3), 8, eyeWhite);
    canvas.drawCircle(owl + const Offset(8, -3), 8, eyeWhite);
    final pupil = Paint()..color = const Color(0xFF1B1733);
    canvas.drawCircle(owl + const Offset(-8, -3), 3.4, pupil);
    canvas.drawCircle(owl + const Offset(8, -3), 3.4, pupil);
    final beak = Path()
      ..moveTo(owl.dx, owl.dy + 3)
      ..lineTo(owl.dx - 5, owl.dy + 11)
      ..lineTo(owl.dx + 5, owl.dy + 11)
      ..close();
    canvas.drawPath(beak, Paint()..color = accent);
    canvas.drawArc(
      Rect.fromCircle(center: owl + const Offset(-13, -17), radius: 9),
      math.pi,
      math.pi,
      true,
      feather,
    );
    canvas.drawArc(
      Rect.fromCircle(center: owl + const Offset(13, -17), radius: 9),
      math.pi,
      math.pi,
      true,
      feather,
    );
    final moon = Offset(signRect.right - 34, signRect.center.dy);
    canvas.drawCircle(moon, 15, Paint()..color = const Color(0xFFFFE08A));
    canvas.drawCircle(
      moon + const Offset(7, -4),
      13,
      Paint()..color = const Color(0xFF191633),
    );
    _signBoard(
      canvas,
      'Night Owl Laundromat',
      signRect.left + 216,
      signRect.top + 18,
      fontSize: 19,
      bg: Colors.transparent,
      fg: neon ? const Color(0xFFFFE7A8) : const Color(0xFFE9E3FF),
      padX: 4,
      padY: 2,
    );
    // Upper floor windows.
    for (var i = 0; i < 3; i++) {
      final wx = x + 86 + i * 214;
      final lit = _lit && (i != 1 || _evening);
      _windowPane(
        canvas,
        wx,
        top + 22,
        68,
        42,
        lit: lit,
        frame: const Color(0xFF28254A),
      );
    }
    // Shopfront: big laundry window, glass door, second window.
    _laundryWindow(canvas, x + 34, top + 98, 330, 106, machines: 4);
    final dx = x + 388;
    final doorTop = top + 98;
    const doorH = 112.0;
    _box(
      canvas,
      dx - 6,
      doorTop - 6,
      96,
      doorH + 6,
      const Color(0xFF28254A),
      radius: 3,
    );
    _box(canvas, dx, doorTop, 84, doorH, const Color(0xFF3B376F), radius: 2);
    _box(
      canvas,
      dx + 9,
      doorTop + 10,
      66,
      62,
      _lit ? const Color(0xFFB7A7F2) : const Color(0xFFBED9E6),
      radius: 2,
    );
    canvas.drawLine(
      Offset(dx + 42, doorTop + 10),
      Offset(dx + 42, doorTop + 72),
      Paint()
        ..color = const Color(0xFF28254A)
        ..strokeWidth = 4,
    );
    // Open sign.
    if (_lit) {
      _glowDot(canvas, Offset(dx + 42, doorTop + 44), 30, accent, 0.4);
    }
    canvas.drawCircle(
      Offset(dx + 42, doorTop + 44),
      13,
      Paint()
        ..color = _lit
            ? const Color(0xFFFFE08A)
            : const Color(0xFF6B5FA8).withValues(alpha: 0.8),
    );
    canvas.drawCircle(
      Offset(dx + 42, doorTop + 44),
      13,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = accent,
    );
    _box(
      canvas,
      dx + 9,
      doorTop + 88,
      66,
      20,
      const Color(0xFF2E2A58),
      radius: 2,
    );
    canvas.drawCircle(
      Offset(dx + 70, doorTop + 58),
      3.5,
      Paint()..color = const Color(0xFFE8C36A),
    );
    _box(
      canvas,
      dx - 10,
      groundY - 6,
      104,
      6,
      const Color(0xFFB8AD9B),
      radius: 2,
    );
    _laundryWindow(canvas, x + 494, top + 98, 142, 106, machines: 2);
    // Awning.
    _awning(
      canvas,
      x + 20,
      top + 72,
      w - 40,
      22,
      const Color(0xFF4B468F),
      const Color(0xFFF2C14E),
    );
    // Potted plant by the door.
    _box(
      canvas,
      dx - 46,
      groundY - 22,
      22,
      18,
      const Color(0xFFB7793E),
      radius: 3,
    );
    canvas.drawCircle(
      Offset(dx - 35, groundY - 34),
      14,
      Paint()
        ..color = _night ? const Color(0xFF2E4428) : const Color(0xFF4F7D44),
    );
  }

  void _laundryWindow(
    Canvas canvas,
    double x,
    double y,
    double w,
    double h, {
    int machines = 4,
  }) {
    _box(
      canvas,
      x - 6,
      y - 6,
      w + 12,
      h + 12,
      const Color(0xFF28254A),
      radius: 4,
    );
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(x, y, w, h));
    canvas.drawRect(
      Rect.fromLTWH(x, y, w, h),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _lit
              ? const [Color(0xFFB7A7F2), Color(0xFF6A5FB0)]
              : const [Color(0xFFDDE7F5), Color(0xFF9FB7D9)],
        ).createShader(Rect.fromLTWH(x, y, w, h)),
    );
    canvas.drawRect(
      Rect.fromLTWH(x + 10, y + 8, w - 20, 4),
      Paint()
        ..color = const Color(0xFFFFF3D0).withValues(alpha: _lit ? 0.9 : 0.6),
    );
    final mw = (w - 24) / machines - 10;
    final mh = h - 34;
    for (var i = 0; i < machines; i++) {
      final mx = x + 16 + i * (mw + 10);
      final my = y + 20;
      _box(canvas, mx, my, mw, mh, const Color(0xFFE8ECF3), radius: 6);
      _box(canvas, mx, my, mw, 12, const Color(0xFFC5CEDB), radius: 4);
      canvas.drawCircle(
        Offset(mx + mw - 12, my + 20),
        3.2,
        Paint()..color = const Color(0xFF4F5870),
      );
      canvas.drawCircle(
        Offset(mx + 12, my + 20),
        2.4,
        Paint()
          ..color = i.isEven
              ? const Color(0xFF7BD389)
              : const Color(0xFFE06666),
      );
      final door = Offset(mx + mw / 2, my + mh * 0.58);
      final dr = math.min(mw, mh) * 0.30;
      canvas.drawCircle(door, dr + 4, Paint()..color = const Color(0xFF8E99AA));
      canvas.drawCircle(door, dr, Paint()..color = const Color(0xFF3B4660));
      canvas.save();
      canvas.translate(door.dx, door.dy);
      canvas.rotate(t * (i.isEven ? 2.4 : -2.0) + i);
      final cloth = Paint()
        ..color = [
          const Color(0xFFE77A8B),
          const Color(0xFF7BD389),
          const Color(0xFF6FA8DC),
          const Color(0xFFFFD966),
        ][i % 4];
      canvas.drawCircle(Offset(dr * 0.35, 0), dr * 0.38, cloth);
      canvas.drawCircle(
        Offset(-dr * 0.32, dr * 0.18),
        dr * 0.30,
        Paint()..color = Colors.white.withValues(alpha: 0.75),
      );
      canvas.restore();
      canvas.drawArc(
        Rect.fromCircle(center: door, radius: dr - 2),
        -2.4,
        1.0,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white.withValues(alpha: 0.45),
      );
    }
    if (_lit) {
      canvas.drawRect(
        Rect.fromLTWH(x, y + h - 16, w, 16),
        Paint()
          ..color = const Color(
            0xFFFFD37A,
          ).withValues(alpha: _night ? 0.28 : 0.16),
      );
    }
    canvas.restore();
    final frame = Paint()
      ..color = const Color(0xFF28254A)
      ..strokeWidth = 5;
    canvas.drawLine(Offset(x + w / 2, y), Offset(x + w / 2, y + h), frame);
    canvas.drawLine(
      Offset(x + 16, y + h - 6),
      Offset(x + w * 0.22, y + 12),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.16)
        ..strokeWidth = 8,
    );
  }

  void _streetProps(Canvas canvas, double left, double right) {
    for (final x in [
      70.0,
      180.0,
      900.0,
      1035.0,
      1160.0,
      1868.0,
      2638.0,
      3500.0,
      3640.0,
      3780.0,
    ]) {
      if (x < left - 160 || x > right + 160) continue;
      _tree(canvas, x, propsY + 2, 0.92 + (x.toInt() % 3) * 0.10);
    }
    for (final x in [140.0, 800.0, 1110.0, 1845.0, 2590.0, 3455.0, 3710.0]) {
      if (x < left - 80 || x > right + 80) continue;
      _lamp(canvas, x, propsY + 10);
    }
    for (final x in [980.0, 3690.0]) {
      if (x < left - 100 || x > right + 100) continue;
      _spriteBottom(canvas, 'street_bench.png', x, propsY + 12, 82);
    }
    for (final x in [870.0, 3435.0]) {
      if (x < left - 60 || x > right + 60) continue;
      _spriteBottom(canvas, 'street_hydrant.png', x, propsY + 12, 26);
    }
    for (final x in [1080.0, 2600.0, 3760.0]) {
      if (x < left - 60 || x > right + 60) continue;
      _trashBin(canvas, x, propsY + 14);
    }
  }

  void _lamp(Canvas canvas, double x, double baseY) {
    final image = images['street_lamp.png'];
    if (image == null) {
      canvas.drawRect(
        Rect.fromLTWH(x - 3, baseY - 140, 6, 140),
        Paint()..color = const Color(0xFF3E4A3A),
      );
      canvas.drawCircle(
        Offset(x, baseY - 144),
        9,
        Paint()
          ..color = _lit ? const Color(0xFFFFE6A8) : const Color(0xFFD8E2D0),
      );
      if (_lit) {
        _glowDot(
          canvas,
          Offset(x, baseY - 144),
          70,
          const Color(0xFFFFD88A),
          0.3,
        );
      }
      return;
    }
    _spriteBottom(canvas, 'street_lamp.png', x, baseY, 25);
    if (_lit) {
      final height = 25 * image.height / image.width;
      _glowDot(
        canvas,
        Offset(x, baseY - height + 22),
        _night ? 85 : 50,
        const Color(0xFFFFD88A),
        _night ? 0.30 : 0.16,
      );
    }
  }

  void _walkers(Canvas canvas, double left, double right) {
    for (final w in sim.walkers) {
      if (w.x < left - 60 || w.x > right + 60) continue;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(w.x, walkY), width: 34, height: 8),
        Paint()..color = Colors.black.withValues(alpha: 0.16),
      );
      canvas.save();
      canvas.translate(w.x - 16.5, walkY - 72);
      if (_rainy) {
        canvas.drawLine(
          const Offset(16.5, -12),
          const Offset(16.5, 12),
          Paint()
            ..color = const Color(0xFF3E3A35)
            ..strokeWidth = 2,
        );
        canvas.drawArc(
          Rect.fromCenter(
            center: const Offset(16.5, -12),
            width: 54,
            height: 34,
          ),
          math.pi,
          math.pi,
          true,
          Paint()
            ..color = _storm
                ? const Color(0xFF3B4A66)
                : const Color(0xFF4A6FA5),
        );
      }
      drawStickFigure(
        canvas,
        width: 33,
        height: 72,
        phase: w.phase,
        stride: w.stride,
        facing: w.facing,
        idle: w.idle,
        shirt: w.shirt,
        skin: w.skin,
        hair: w.hair,
        variant: w.variant,
      );
      canvas.restore();
    }
  }

  void _traffic(Canvas canvas, double left, double right) {
    for (final lane in [0, 1]) {
      final baseY = lane == 0 ? farLaneY : nearLaneY;
      for (final v in sim.vehicles) {
        if (v.lane != lane) continue;
        if (v.x < left - 180 || v.x > right + 180) continue;
        _vehicle(canvas, v, baseY);
      }
    }
  }

  void _spriteBottom(
    Canvas canvas,
    String file,
    double x,
    double y,
    double drawW,
  ) {
    final image = images[file];
    if (image == null) return;
    final drawH = drawW * image.height / image.width;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(x - drawW / 2, y - drawH, drawW, drawH),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  void _trashBin(Canvas canvas, double x, double y) {
    final green = ((x + y).round() % 2) == 0;
    final body = green ? const Color(0xFF2E8B57) : const Color(0xFF3A7CA5);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(x, y + 2), width: 42, height: 14),
      Paint()..color = Colors.black.withAlpha(50),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, y - 22), width: 36, height: 46),
        const Radius.circular(5),
      ),
      Paint()..color = body,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, y - 46), width: 42, height: 9),
        const Radius.circular(4),
      ),
      Paint()..color = Color.lerp(body, Colors.black, 0.28)!,
    );
    canvas.drawRect(
      Rect.fromCenter(center: Offset(x, y - 52), width: 14, height: 5),
      Paint()..color = Color.lerp(body, Colors.black, 0.4)!,
    );
    final mark = Paint()
      ..color = Colors.white.withAlpha(190)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(x, y - 22), width: 18, height: 18),
      0.4,
      4.2,
      false,
      mark,
    );
  }

  void _vehicle(Canvas canvas, _SimVehicle v, double baseY) {
    if (v.bike) {
      const w = 76.0;
      const h = 22.0;
      canvas.save();
      canvas.translate(v.x, baseY);
      if (v.dir < 0) canvas.scale(-1, 1);
      canvas.translate(-w / 2, -(h / 2 + 8.6));
      _bike(canvas, w, h, v.color);
      canvas.restore();
      return;
    }
    canvas.save();
    canvas.translate(v.x, baseY);
    if (v.dir < 0) canvas.scale(-1, 1);
    _carSide(canvas, v.speed, v.color);
    canvas.restore();
  }

  void _carSide(Canvas canvas, double speed, Color color) {
    const w = 112.0;
    // Shadow.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 1), width: w + 16, height: 12),
      Paint()..color = Colors.black.withValues(alpha: 0.25),
    );
    // Lower body.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-w / 2, -28, w, 20),
        const Radius.circular(8),
      ),
      Paint()..color = color,
    );
    // Cabin.
    final cabin = Path()
      ..moveTo(-w * 0.30, -28)
      ..lineTo(-w * 0.20, -44)
      ..lineTo(w * 0.14, -44)
      ..lineTo(w * 0.28, -28)
      ..close();
    canvas.drawPath(cabin, Paint()..color = color);
    // Windows.
    final glass = Paint()
      ..color = const Color(0xFFBBD9EA).withValues(alpha: _night ? 0.4 : 0.85);
    final win1 = Path()
      ..moveTo(-w * 0.25, -30)
      ..lineTo(-w * 0.18, -42)
      ..lineTo(-w * 0.04, -42)
      ..lineTo(-w * 0.04, -30)
      ..close();
    final win2 = Path()
      ..moveTo(-w * 0.01, -30)
      ..lineTo(-w * 0.01, -42)
      ..lineTo(w * 0.11, -42)
      ..lineTo(w * 0.22, -30)
      ..close();
    canvas.drawPath(win1, glass);
    canvas.drawPath(win2, glass);
    // Highlight line.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-w / 2 + 6, -24, w - 12, 3),
        const Radius.circular(2),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.18),
    );
    // Lights.
    if (_lit) {
      _glowDot(
        canvas,
        const Offset(w / 2 + 4, -18),
        20,
        const Color(0xFFFFF1B8),
        0.45,
      );
    }
    canvas.drawCircle(
      const Offset(w / 2 - 6, -18),
      4,
      Paint()..color = const Color(0xFFFFF3D6),
    );
    canvas.drawCircle(
      const Offset(-w / 2 + 5, -18),
      3.4,
      Paint()..color = const Color(0xFFC0392B),
    );
    // Bumpers.
    canvas.drawRect(
      Rect.fromLTWH(w / 2 - 4, -16, 5, 7),
      Paint()..color = const Color(0xFFBFC5CC),
    );
    canvas.drawRect(
      Rect.fromLTWH(-w / 2 - 1, -16, 5, 7),
      Paint()..color = const Color(0xFFBFC5CC),
    );
    // Wheels with turning spokes.
    final angle = t * speed / 10;
    for (final wx in [-w * 0.31, w * 0.31]) {
      canvas.drawCircle(
        Offset(wx, -9),
        9,
        Paint()..color = const Color(0xFF1F1A17),
      );
      canvas.drawCircle(
        Offset(wx, -9),
        4.6,
        Paint()..color = const Color(0xFFB8BEC4),
      );
      for (var i = 0; i < 3; i++) {
        final a = angle + i * math.pi * 2 / 3;
        canvas.drawLine(
          Offset(wx + math.cos(a) * 2, -9 + math.sin(a) * 2),
          Offset(wx + math.cos(a) * 4.2, -9 + math.sin(a) * 4.2),
          Paint()
            ..color = const Color(0xFF1F1A17)
            ..strokeWidth = 1.2,
        );
      }
    }
  }

  void _bike(Canvas canvas, double w, double h, Color color) {
    final cy = h / 2;
    const ink = Color(0xFF1F1A17);
    final wheel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = ink;
    final rear = Offset(13, cy);
    final front = Offset(w - 13, cy);
    for (final hub in [rear, front]) {
      canvas.drawCircle(hub, 8.6, wheel);
      canvas.drawCircle(hub, 2.0, Paint()..color = ink);
    }
    final frame = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..color = color;
    final bb = Offset(w * 0.45, cy + 3);
    final seat = Offset(w * 0.35, cy - 12);
    final head = Offset(w * 0.76, cy - 9);
    for (final seg in [
      [rear, seat],
      [rear, bb],
      [bb, seat],
      [seat, head],
      [bb, head],
      [head, front],
    ]) {
      canvas.drawLine(seg[0], seg[1], frame);
    }
    // Rider: leaning torso, head, backpack and legs.
    final hip = Offset(w * 0.36, cy - 15.5);
    final shoulder = Offset(w * 0.53, cy - 34);
    final headC = Offset(w * 0.60, cy - 43.5);
    canvas.drawLine(
      hip,
      shoulder,
      Paint()
        ..color = kPlayerJacketColor
        ..strokeWidth = 8.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      shoulder,
      Offset(w * 0.66, cy - 23),
      Paint()
        ..color = kPlayerJacketColor
        ..strokeWidth = 4.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      hip,
      Offset(w * 0.56, cy - 8),
      Paint()
        ..color = const Color(0xFF3B5B80)
        ..strokeWidth = 5.8
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(headC, 8.8, Paint()..color = const Color(0xFF3A2A23));
    canvas.drawCircle(
      headC + const Offset(1.8, 1.9),
      6.4,
      Paint()..color = const Color(0xFFF7CDAE),
    );
    canvas.drawCircle(
      headC + const Offset(4.4, 2.2),
      1.4,
      Paint()..color = const Color(0xFF5C3722),
    );
  }

  void _weatherOverlay(Canvas canvas, Rect glass) {
    Color? tint;
    var alpha = 0.0;
    if (_night) {
      tint = const Color(0xFF0A0A3C);
      alpha = 0.30;
    } else if (_evening) {
      tint = const Color(0xFF964614);
      alpha = 0.14;
    }
    if (_storm || _rainy) {
      tint = const Color(0xFF3B4A5A);
      alpha = math.max(alpha, 0.16);
    }
    if (tint != null) {
      canvas.drawRect(glass, Paint()..color = tint.withValues(alpha: alpha));
    }
    if (_rainy) {
      canvas.save();
      canvas.clipRect(glass);
      final paint = Paint()
        ..color = const Color(0xFFB7D7FF).withAlpha(_storm ? 110 : 70)
        ..strokeWidth = 1.1;
      for (var i = 0; i < 90; i++) {
        final x = glass.left + ((i * 83 + t * 180) % glass.width);
        final y = glass.top + ((i * 47 + t * 520) % glass.height);
        canvas.drawLine(Offset(x, y), Offset(x - 4, y + 15), paint);
      }
      canvas.restore();
    }
  }

  void _glass(Canvas canvas, Rect r) {
    // Diagonal reflection bands.
    final refl = Paint()..color = Colors.white.withAlpha(12);
    canvas.drawPath(
      Path()
        ..moveTo(r.left + r.width * 0.08, r.top)
        ..lineTo(r.left + r.width * 0.24, r.top)
        ..lineTo(r.left + r.width * 0.06, r.bottom)
        ..lineTo(r.left - r.width * 0.1, r.bottom)
        ..close(),
      refl,
    );
    canvas.drawPath(
      Path()
        ..moveTo(r.left + r.width * 0.36, r.top)
        ..lineTo(r.left + r.width * 0.43, r.top)
        ..lineTo(r.left + r.width * 0.25, r.bottom)
        ..lineTo(r.left + r.width * 0.18, r.bottom)
        ..close(),
      Paint()..color = Colors.white.withAlpha(7),
    );
    // Slight blue tint at the bottom of the glass.
    canvas.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            (_night ? const Color(0xFF7F8FC9) : const Color(0xFFD6EEFB))
                .withAlpha(18),
          ],
          stops: const [0.55, 1],
        ).createShader(r),
    );
  }

  void _curtains(Canvas canvas, Rect window) {
    final fabric = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: _night
            ? const [Color(0xFF3A1F2E), Color(0xFF251322)]
            : _evening
            ? const [Color(0xFF7A3B45), Color(0xFF4A2028)]
            : const [Color(0xFFB66A5E), Color(0xFF7A3B35)],
      ).createShader(window);
    final left = Path()
      ..moveTo(window.left - 8, window.top - 10)
      ..lineTo(window.left + window.width * 0.14, window.top - 10)
      ..quadraticBezierTo(
        window.left + window.width * 0.08,
        window.top + window.height * 0.45,
        window.left + window.width * 0.13,
        window.bottom + 12,
      )
      ..lineTo(window.left - 18, window.bottom + 12)
      ..close();
    canvas.drawPath(left, fabric);
    final right = Path()
      ..moveTo(window.right + 8, window.top - 10)
      ..lineTo(window.right - window.width * 0.14, window.top - 10)
      ..quadraticBezierTo(
        window.right - window.width * 0.08,
        window.top + window.height * 0.45,
        window.right - window.width * 0.13,
        window.bottom + 12,
      )
      ..lineTo(window.right + 18, window.bottom + 12)
      ..close();
    canvas.drawPath(right, fabric);
    // Curtain folds.
    final fold = Paint()
      ..color = Colors.black.withAlpha(35)
      ..strokeWidth = 2;
    for (var i = 0; i < 3; i++) {
      final lx = window.left + window.width * (0.03 + i * 0.035);
      canvas.drawLine(
        Offset(lx, window.top),
        Offset(lx - 5, window.bottom),
        fold,
      );
      final rx = window.right - window.width * (0.03 + i * 0.035);
      canvas.drawLine(
        Offset(rx, window.top),
        Offset(rx + 5, window.bottom),
        fold,
      );
    }
    // Rod.
    canvas.drawRect(
      Rect.fromLTWH(window.left - 22, window.top - 18, window.width + 44, 7),
      Paint()..color = const Color(0xFF4A2E1A),
    );
    canvas.drawCircle(
      Offset(window.left - 24, window.top - 14),
      5,
      Paint()..color = const Color(0xFFD9B75C),
    );
    canvas.drawCircle(
      Offset(window.right + 24, window.top - 14),
      5,
      Paint()..color = const Color(0xFFD9B75C),
    );
  }

  void _sill(Canvas canvas, Size size, Rect window) {
    final sill = Rect.fromLTWH(
      window.left - 18,
      window.bottom - 4,
      window.width + 36,
      20,
    );
    canvas.drawRect(
      sill.shift(const Offset(0, 8)),
      Paint()..color = Colors.black.withAlpha(80),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(sill, const Radius.circular(5)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFB78352), Color(0xFF6A4529)],
        ).createShader(sill),
    );
    // Small mug on the sill.
    final mug = Offset(window.left + window.width * 0.12, window.bottom - 7);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: mug, width: 16, height: 14),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFE8D1AE),
    );
    canvas.drawCircle(
      mug + const Offset(9, 0),
      4,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFFE8D1AE),
    );
    // Tiny plant.
    final pot = Offset(window.right - window.width * 0.12, window.bottom - 8);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: pot, width: 16, height: 13),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFB7793E),
    );
    for (var i = 0; i < 4; i++) {
      final a = -math.pi / 2 + (i - 1.5) * 0.5;
      canvas.drawOval(
        Rect.fromCenter(
          center: pot + Offset(math.cos(a) * 8, -8 + math.sin(a) * 7),
          width: 10,
          height: 5,
        ),
        Paint()..color = const Color(0xFF4E7D51),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WindowViewPainter oldDelegate) =>
      oldDelegate.tick != tick ||
      oldDelegate.period != period ||
      oldDelegate.weather != weather ||
      oldDelegate.center != center ||
      oldDelegate.zoom != zoom;
}
