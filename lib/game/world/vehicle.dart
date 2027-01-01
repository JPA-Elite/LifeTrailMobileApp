import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../player/stick_figure.dart';
import 'map_data.dart';
import 'road_route.dart';

/// Signal phase at one highway × cross-street junction.
enum LightPhase { green, yellow, red }

/// What a vehicle needs from the town: signal phases, crosswalk
/// occupancy (player on the zebra) and the gap to the vehicle ahead.
/// Implemented by TownWorld; kept as an interface so this file has no
/// import cycle back into town_world.dart.
abstract class TrafficHost {
  LightPhase phaseAtJunction(int index);
  bool crossingBlocked(int index);

  /// Where the player is waiting right now, if known. A hailed vehicle held
  /// at a blocked signal checks this before it opens its door at the stop
  /// line, so it only picks up a passenger who is close enough.
  Vector2? get playerPosition;

  /// Distance from the vehicle's front bumper to the nearest pedestrian
  /// or player ahead in its lane (null when the lane ahead is clear).
  /// Wanderers stick to sidewalks, so this only fires for genuine
  /// jaywalking/crossing — never a town-wide freeze.
  double? pedestrianAhead(VehicleComponent self);

  /// Bumper gap to the nearest vehicle ahead in the same lane.
  double? gapAhead(VehicleComponent self);

  /// Speed of that vehicle ahead (for smooth following).
  double? speedAhead(VehicleComponent self);

  /// Nearest vehicle blocking a routed vehicle's path ahead: bumper gap
  /// along the route and the leader's speed along the same direction.
  RouteObstacle? routeObstacleAhead(
    VehicleComponent self,
    VehicleRoute route,
    double progress,
  );
}

/// One vehicle blocking a routed passenger ride ahead on its path.
class RouteObstacle {
  /// Bumper-to-bumper gap along the route ahead.
  final double gap;

  /// Speed of the blocking vehicle along the routed vehicle's travel.
  final double speed;

  const RouteObstacle(this.gap, this.speed);
}

/// Town-wide signal timing. Each junction runs green → yellow → red on
/// a shared period with a staggered offset, so lights don't flip together.
class TrafficSystem {
  static const double period = 12.0;
  static const double greenT = 7.0;
  static const double yellowT = 1.5;

  final List<double> offsets;
  double t = 0;

  TrafficSystem({List<double>? offsets})
    : offsets = offsets ?? const [0.0, 3.0, 6.0, 9.0];

  void update(double dt) {
    t += dt;
  }

  LightPhase phaseAt(int junction) {
    final local = (t + offsets[junction % offsets.length]) % period;
    if (local < greenT) return LightPhase.green;
    if (local < greenT + yellowT) return LightPhase.yellow;
    return LightPhase.red;
  }
}

enum VehicleKind {
  car,
  bicycle,
  ebike,
  tractor,
  bus,
  publicBus,
  minibus,
  truck,
  ambulance,
  fireTruck,
  van,
}

/// Short mission key for each vehicle type, used by the Mission Log crash
/// events (`crash.<key>`).
String vehicleMissionKey(VehicleKind kind) => switch (kind) {
  VehicleKind.car => 'car',
  VehicleKind.bicycle => 'bicycle',
  VehicleKind.ebike => 'ebike',
  VehicleKind.tractor => 'tractor',
  VehicleKind.bus => 'bus',
  VehicleKind.publicBus => 'public_bus',
  VehicleKind.minibus => 'minibus',
  VehicleKind.truck => 'truck',
  VehicleKind.ambulance => 'ambulance',
  VehicleKind.fireTruck => 'fire_truck',
  VehicleKind.van => 'van',
};

// Base lane box sizes (front along +x) before scaling. Each box mirrors its
// sprite's proportions; cars are wider so they read chunkier on the road.
const double _sizeScale = 1.15;
const Map<VehicleKind, (double, double)> _baseSizes = {
  VehicleKind.car: (120, 58),
  VehicleKind.bicycle: (76, 22),
  VehicleKind.ebike: (64, 26),
  VehicleKind.tractor: (96, 60),
  VehicleKind.bus: (150, 56),
  VehicleKind.publicBus: (150, 56),
  VehicleKind.minibus: (128, 54),
  VehicleKind.truck: (190, 56),
  VehicleKind.ambulance: (126, 60),
  VehicleKind.fireTruck: (150, 62),
  VehicleKind.van: (110, 62),
};

Vector2 _laneSizeFor(VehicleKind kind) {
  final (length, width) = _baseSizes[kind]!;
  return Vector2(length * _sizeScale, width * _sizeScale);
}

/// Lane box size of [kind] in world units (front along +x before rotation).
/// The seated cabin view uses it to find the real front, rear and side walls.
Vector2 vehicleLaneSize(VehicleKind kind) => _laneSizeFor(kind);

Vector2 _verticalSizeFor(VehicleKind kind) {
  final s = _laneSizeFor(kind);
  return Vector2(s.y, s.x);
}

/// Where a paying passenger sits inside a bus or van, in world units from
/// the vehicle centre. The front-right seat sits beside the driver and looks
/// forward over the bonnet; [eyeHeight] is above the road, so the camera
/// stays inside the cabin between the floor and the roof.
class PassengerSeat {
  final double ahead;
  final double side;
  final double eyeHeight;
  const PassengerSeat({
    required this.ahead,
    required this.side,
    required this.eyeHeight,
  });
}

/// How a passenger vehicle's cabin is shaped for the seated view.
enum PassengerCabinStyle { bus, van }

/// Shared configuration for every vehicle kind that carries paying
/// passengers. Adding a new public transport vehicle only needs an entry
/// here plus its model/asset; hailing, boarding, seats and naming all read
/// this registry instead of checking individual kinds.
class PassengerVehicleSpec {
  final String name;
  final PassengerCabinStyle cabin;
  final double aheadFactor;
  final double sideFactor;
  final double eyeHeight;

  const PassengerVehicleSpec({
    required this.name,
    required this.cabin,
    required this.aheadFactor,
    required this.sideFactor,
    required this.eyeHeight,
  });
}

const Map<VehicleKind, PassengerVehicleSpec> passengerVehicleSpecs = {
  VehicleKind.bus: PassengerVehicleSpec(
    name: 'School Bus',
    cabin: PassengerCabinStyle.bus,
    aheadFactor: 0.42,
    sideFactor: 0.46,
    eyeHeight: 57,
  ),
  VehicleKind.publicBus: PassengerVehicleSpec(
    name: 'Public Bus',
    cabin: PassengerCabinStyle.bus,
    aheadFactor: 0.42,
    sideFactor: 0.46,
    eyeHeight: 57,
  ),
  VehicleKind.van: PassengerVehicleSpec(
    name: 'Shuttle Van',
    cabin: PassengerCabinStyle.van,
    aheadFactor: 0.38,
    sideFactor: 0.47,
    eyeHeight: 49,
  ),
  VehicleKind.minibus: PassengerVehicleSpec(
    name: 'Minibus',
    cabin: PassengerCabinStyle.bus,
    aheadFactor: 0.40,
    sideFactor: 0.46,
    eyeHeight: 53,
  ),
};

PassengerVehicleSpec? passengerSpecFor(VehicleKind kind) =>
    passengerVehicleSpecs[kind];

bool isPassengerVehicleKind(VehicleKind kind) =>
    passengerVehicleSpecs.containsKey(kind);

bool passengerCabinIsBus(VehicleKind kind) =>
    passengerSpecFor(kind)?.cabin == PassengerCabinStyle.bus;

/// Seat geometry for a passenger vehicle. The eye height sits inside the
/// window band of each model in the first-person vehicle renderer (bus body
/// 15..76 with windows 41..63; van body 13..66 with windows 34..54), and the
/// seat offsets scale with the vehicle's own lane box.
PassengerSeat passengerSeatFor(VehicleKind kind) {
  final size = _laneSizeFor(kind);
  final halfLen = size.x / 2;
  final halfWid = size.y / 2;
  final spec = passengerSpecFor(kind);
  if (spec != null) {
    return PassengerSeat(
      ahead: halfLen * spec.aheadFactor,
      side: halfWid * spec.sideFactor,
      eyeHeight: spec.eyeHeight,
    );
  }
  return PassengerSeat(
    ahead: halfLen * 0.2,
    side: halfWid * 0.4,
    eyeHeight: halfWid * 1.3,
  );
}

/// One puff of tractor exhaust smoke that drifts up and fades.
class _SmokePuff {
  double x, y, age = 0;
  final double vx, vy, size, life;
  _SmokePuff(this.x, this.y, this.vx, this.vy, this.size, this.life);
}

/// A vehicle cruising its highway lane. Stops for red/yellow
/// signals, for the player on the crosswalk, and for the vehicle ahead;
/// wraps around the world edges. Never blocks the player physically
/// (roads stay walkable) — the stop behavior is the interaction.
class VehicleComponent extends PositionComponent {
  final TrafficHost host;
  final VehicleKind kind;
  double highwayTop;
  int junction;
  int dir; // +1 eastbound, -1 westbound.
  final double cruiseSpeed;
  final Color color;

  double speed = 0;

  /// Signed distance rolled along the road (world units). The first-person
  /// renderer uses it to spin the wheels at the true travel direction and
  /// speed, so the tyres stop when the vehicle stops and never spin backwards.
  double rollDistance = 0;

  /// True while the vehicle is slowing down or waiting at a stop, so its
  /// brake lights glow on the sprite.
  bool braking = false;

  /// Passenger-service state. [transportActive] means the vehicle is braking
  /// for [transportStopAt] (an x on a highway, a y on a cross street);
  /// [transportHolding] means it stands still at that stop while a hailing
  /// passenger books, boards or gets off.
  double? transportStopAt;
  bool transportActive = false;
  bool transportHolding = false;

  /// Passenger door: [doorRequested] opens it, [doorOpen] eases 0..1.
  bool doorRequested = false;
  double doorOpen = 0;

  /// Active passenger route for a hailed ride or for returning to normal
  /// traffic. Null while the vehicle cruises its home lane normally.
  VehicleRoute? transportRoute;
  double _routeProgress = 0;
  double? _routeStopAt;

  /// How long a routed vehicle has been held up by a vehicle on its path.
  double _blockedTime = 0;

  /// Short window where a routed vehicle ignores obstacles while it eases
  /// past a vehicle that keeps it waiting, so a ride never hangs forever.
  double _obstacleIgnore = 0;

  /// Lane the vehicle is on when a booked route ends early; lets the town
  /// return it to normal traffic from the right road.
  RoadLane? earlyStopLane;
  bool _routeResume = false;
  double? _headingX;
  double? _headingY;

  /// True while the vehicle follows a multi-road route.
  bool get isRouted => transportRoute != null;

  /// True for every configured public/passenger transport vehicle.
  /// Private cars, trucks, tractors, bicycles and emergency vehicles ignore
  /// a hail.
  bool get isPassengerVehicle => isPassengerVehicleKind(kind);

  /// Direction of travel on the map plane (unit vector). While routed this
  /// follows the current road leg, otherwise the vehicle's lane direction.
  double get travelX => _headingX ?? dir.toDouble();
  double get travelY => _headingY ?? 0;

  /// First-person yaw (0 = north, +pi/2 = east) of the direction of travel.
  double get travelYaw => atan2(travelX, -travelY);

  /// World point of the front passenger seat. Right of travel is (-fy, fx),
  /// so the seat stays on the same side of the cabin whichever way the
  /// vehicle drives.
  Vector2 get passengerSeatPoint {
    final seat = passengerSeatFor(kind);
    final fx = travelX;
    final fy = travelY;
    return Vector2(
      position.x + fx * seat.ahead - fy * seat.side,
      position.y + fy * seat.ahead + fx * seat.side,
    );
  }

  /// Eye height of a seated passenger above the road (world units).
  double get passengerEyeHeight => passengerSeatFor(kind).eyeHeight;

  /// Position along the vehicle's direction of travel (x on a highway,
  /// overridden to y on a north-south street).
  double get transitPos => position.x;
  set transitPos(double value) => position.x = value;

  /// True when the waiting player is within easy walking reach of this
  /// vehicle along its road. Used when a hailed vehicle is stopped by a
  /// signal: it can hold right there for the pickup instead of waiting for
  /// the light to turn green.
  bool _waitingPlayerNear(Vector2? p) {
    if (p == null) return false;
    final dx = p.x - position.x;
    final dy = p.y - position.y;
    final along = dx * travelX + dy * travelY;
    final lateral = (dx * -travelY + dy * travelX).abs();
    return along >= -80 && along <= 360 && lateral <= 240;
  }

  /// Painted sprite for this vehicle; null until the art decodes, in which
  /// case the procedural drawing is used as a fallback.
  Sprite? _sprite;
  bool _spriteLoadStarted = false;

  // Tractor exhaust smoke puffs (local lane coordinates).
  final List<_SmokePuff> _smoke = [];
  double _smokeClock = 0;
  static const double _smokeInterval = 0.1;

  VehicleComponent({
    required this.host,
    required this.kind,
    required this.highwayTop,
    required this.junction,
    required this.dir,
    required Vector2 spawn,
    required this.cruiseSpeed,
    required this.color,
  }) : super(
         position: spawn.clone(),
         size: _laneSizeFor(kind),
         anchor: Anchor.center,
         priority: 50,
       ) {
    // Stagger rolling starts so traffic doesn't launch as one convoy.
    speed = cruiseSpeed * (0.4 + 0.6 * _kRandom.nextDouble());
  }

  static final Random _kRandom = Random();

  // Paint colour -> sprite. Every car is a glossy top-down picture; the
  // nearest paint colour in the spawn palette picks the right one.
  static const List<(int, String)> _carSkins = [
    (0xFFCC4125, 'vehicles/car_red.png'),
    (0xFF4A86E8, 'vehicles/car_blue.png'),
    (0xFFBDC3C7, 'vehicles/car_silver.png'),
    (0xFF1F1A17, 'vehicles/car_black.png'),
    (0xFFFFD966, 'vehicles/car_taxi.png'),
    (0xFF8E7CC3, 'vehicles/car_purple.png'),
  ];

  /// Loaded sprites shared by every vehicle of the same colour.
  static final Map<String, Sprite> _spriteCache = {};

  // Region of the bicycle sprite around the 76x22 lane box. The rider is
  // taller than the box, so the picture keeps transparent space above it.
  static const double _bikeSpriteLeft = -2 * _sizeScale;
  static const double _bikeSpriteTop = -46 * _sizeScale;
  static const double _bikeSpriteWidth = 80 * _sizeScale;
  static const double _bikeSpriteHeight = 72 * _sizeScale;

  // Kinds with one fixed painted sprite (no paint-colour variants).
  static const Map<VehicleKind, String> _fixedAssets = {
    VehicleKind.bicycle: 'vehicles/bicycle.png',
    VehicleKind.tractor: 'vehicles/tractor.png',
    VehicleKind.bus: 'vehicles/bus.png',
    VehicleKind.publicBus: 'vehicles/bus.png',
    VehicleKind.minibus: 'vehicles/bus.png',
    VehicleKind.truck: 'vehicles/truck.png',
    VehicleKind.ambulance: 'vehicles/ambulance.png',
    VehicleKind.fireTruck: 'vehicles/firetruck.png',
    VehicleKind.van: 'vehicles/van.png',
  };

  /// Sprite asset for a vehicle, chosen from its kind and paint colour.
  static String spriteAssetFor(VehicleKind kind, Color color) {
    final fixed = _fixedAssets[kind];
    if (fixed != null) return fixed;
    final r = (color.r * 255).round();
    final g = (color.g * 255).round();
    final b = (color.b * 255).round();
    var best = _carSkins.first.$2;
    var bestDist = 1 << 30;
    for (final (hex, asset) in _carSkins) {
      final dr = ((hex >> 16) & 0xFF) - r;
      final dg = ((hex >> 8) & 0xFF) - g;
      final db = (hex & 0xFF) - b;
      final d = dr * dr + dg * dg + db * db;
      if (d < bestDist) {
        bestDist = d;
        best = asset;
      }
    }
    return best;
  }

  /// Sprite asset for this vehicle. Vertical-street vehicles override this
  /// to use art drawn from straight above, so it reads right when rotated.
  String get spriteAsset => spriteAssetFor(kind, color);

  /// Starts loading the sprite in the background; gameplay never waits.
  void _loadSprite() {
    if (_spriteLoadStarted) return;
    _spriteLoadStarted = true;
    // The electric unicycle is drawn procedurally in both views.
    if (kind == VehicleKind.ebike) return;
    final asset = spriteAsset;
    final cached = _spriteCache[asset];
    if (cached != null) {
      _sprite = cached;
      return;
    }
    Sprite.load(asset)
        .then((sprite) {
          _spriteCache[asset] = sprite;
          _sprite = sprite;
        })
        .catchError((_) {});
  }

  @override
  Future<void> onLoad() async {
    _loadSprite();
  }

  double get halfLen {
    final vertical = travelY.abs() > travelX.abs();
    return (vertical ? size.y : size.x) / 2;
  }

  /// Half of the body width across the direction of travel.
  double get halfWidth {
    final vertical = travelY.abs() > travelX.abs();
    return (vertical ? size.x : size.y) / 2;
  }

  /// Distance driven along the active route so far.
  double get routeProgress => _routeProgress;

  /// Starts a booked ride route. The vehicle follows the route's smooth
  /// world path at cruise speed, slowing into turns and the final stop.
  void startTransportRoute(VehicleRoute route) {
    transportRoute = route;
    _routeResume = false;
    _routeProgress = 0;
    _routeStopAt = null;
    _blockedTime = 0;
    _obstacleIgnore = 0;
    earlyStopLane = null;
    transportActive = true;
    transportHolding = false;
    doorRequested = false;
    speed = 0;
    if (route.path.length < 2 || route.isEmpty) {
      _finishRoute();
      return;
    }
    _placeOnRoute(route, 0);
  }

  /// Starts a brief route that puts a routed vehicle back onto a lane its
  /// class can cruise normally. When it finishes the vehicle resumes traffic.
  void startResumeRoute(VehicleRoute route) {
    transportRoute = route;
    _routeResume = true;
    _routeProgress = 0;
    _routeStopAt = null;
    _blockedTime = 0;
    _obstacleIgnore = 0;
    earlyStopLane = null;
    doorRequested = false;
    speed = 0;
    if (route.path.length < 2 || route.isEmpty) {
      _finishRoute();
      return;
    }
    _placeOnRoute(route, 0);
  }

  void _placeOnRoute(VehicleRoute route, double progress) {
    position.setFrom(route.pointAtDistance(progress));
    final heading = route.headingAtDistance(progress);
    _headingX = heading.x;
    _headingY = heading.y;
    // Keep the collision box aligned with the current road direction.
    size = heading.y.abs() > heading.x.abs()
        ? _verticalSizeFor(kind)
        : _laneSizeFor(kind);
  }

  void _clearRouteHeading() {
    _headingX = null;
    _headingY = null;
  }

  /// Drops the route and puts the vehicle on [lane] for normal traffic.
  void resumeOnLane(RoadLane lane) {
    transportRoute = null;
    _routeResume = false;
    _routeProgress = 0;
    _routeStopAt = null;
    _blockedTime = 0;
    _obstacleIgnore = 0;
    earlyStopLane = null;
    _clearRouteHeading();
    applyLaneForResume(lane);
    final coord = lane.alongOf(position);
    position.setFrom(lane.pointAt(coord));
    speed = 0;
    braking = false;
  }

  /// Updates the home lane fields after a routed trip. Subclasses that
  /// cruise a different road type override this.
  void applyLaneForResume(RoadLane lane) {
    highwayTop = kHighwayTops[lane.roadIndex];
    dir = lane.dir;
    junction = lane.roadIndex;
    size = _laneSizeFor(kind);
  }

  /// Asks a booked route to stop at the next safe roadside spot ahead.
  /// Returns false when no booked route is moving right now.
  bool requestRouteStop() {
    final route = transportRoute;
    if (route == null || _routeResume || transportHolding) return false;
    if (!transportActive || _routeStopAt != null) return false;
    final stop = _findRouteStopProgress(route);
    _routeStopAt = stop;
    earlyStopLane = _laneAt(
      route.pointAtDistance(stop),
      route.headingAtDistance(stop),
    );
    return true;
  }

  /// Best cruising lane for a straight point on the route, based on its
  /// world position and direction of travel.
  RoadLane _laneAt(Vector2 point, Vector2 heading) {
    final vertical = heading.y.abs() > heading.x.abs();
    final dir = vertical
        ? (heading.y >= 0 ? 1 : -1)
        : (heading.x >= 0 ? 1 : -1);
    if (vertical) {
      var best = 0;
      var bestDist = double.infinity;
      for (var s = 0; s < kVerticalStreetLefts.length; s++) {
        final d = (point.x - crossLaneCenterX(kVerticalStreetLefts[s], dir))
            .abs();
        if (d < bestDist) {
          bestDist = d;
          best = s;
        }
      }
      return RoadLane(true, best, dir);
    }
    var best = 0;
    var bestDist = double.infinity;
    for (var h = 0; h < kHighwayTops.length; h++) {
      final d = (point.y - laneCenterY(kHighwayTops[h], dir)).abs();
      if (d < bestDist) {
        bestDist = d;
        best = h;
      }
    }
    return RoadLane(false, best, dir);
  }

  /// Picks the nearest straight path point ahead that is clear of junctions,
  /// so a passenger can step off safely instead of waiting for the booked
  /// destination.
  double _findRouteStopProgress(VehicleRoute route) {
    final start = min(route.distance, _routeProgress + max(36.0, speed * 0.45));
    for (var s = start; s <= route.distance; s += 8.0) {
      final point = route.pointAtDistance(s);
      if (!_isSafeStopPoint(point)) continue;
      final before = route.headingAtDistance(max(0.0, s - 24.0));
      final after = route.headingAtDistance(min(route.distance, s + 24.0));
      if (before.x * after.x + before.y * after.y < 0.94) continue;
      return s;
    }
    return route.distance;
  }

  bool _isSafeStopPoint(Vector2 point) {
    const clearance = 130.0;
    if (point.x < 100 ||
        point.x > kWorldWidth - 100 ||
        point.y < 100 ||
        point.y > kWorldHeight - 100) {
      return false;
    }
    final radius = centerDistance(point.x, point.y);
    // A ring lane is a valid place to stop, as long as the vehicle does not
    // stop in a connector mouth where the ring joins a town road.
    if (radius > kRingInnerRadius + 20 &&
        radius < kRingOuterRadius - 20 &&
        !isOnRingConnector(point.x, point.y, margin: 40)) {
      return true;
    }
    // Never stop inside the central park or on the ring sidewalks.
    if (radius <= kRingOuterSidewalkRadius + 40) {
      return false;
    }
    for (final top in kHighwayTops) {
      if (point.y < top - clearance ||
          point.y > top + kHighwayHeight + clearance) {
        continue;
      }
      for (final left in kVerticalStreetLefts) {
        if (point.x >= left - clearance &&
            point.x <= left + kCrossStreetWidth + clearance) {
          return false;
        }
      }
    }
    return true;
  }

  /// Drives along the route's smooth path, easing off for sharp turns and
  /// braking into the final stop (or an early stop requested mid-ride). Runs
  /// instead of the normal lane movement.
  void _updateTransportRoute(double dt) {
    final route = transportRoute;
    if (route == null) return;
    final limit = _routeStopAt != null
        ? min(_routeStopAt!, route.distance)
        : route.distance;
    if (route.path.length < 2 || _routeProgress >= limit - 1e-4) {
      _finishRoute();
      return;
    }
    final remaining = max(0.0, limit - _routeProgress);
    var target = cruiseSpeed;
    if (!_routeResume) {
      final approach = sqrt(2 * _brake * 0.72 * remaining);
      target = min(target, max(18.0, min(cruiseSpeed, approach)));
    }
    target = min(target, _turnSpeedFor(route, _routeProgress));
    // Smart driving: follow or stop behind any vehicle on the path ahead so
    // a passenger ride never drives through traffic. A vehicle that stays
    // blocked for a while stops waiting for the obstacle so no ride can hang.
    if (_obstacleIgnore > 0) _obstacleIgnore = max(0.0, _obstacleIgnore - dt);
    final obstacle = _obstacleIgnore > 0
        ? null
        : host.routeObstacleAhead(this, route, _routeProgress);
    if (obstacle != null) {
      if (obstacle.gap < 230) {
        target = min(target, obstacle.speed);
        if (obstacle.gap < 96) target = 0;
      }
    }
    braking = target < speed - 1 || (target <= 0 && speed < 30);
    if (target < speed) {
      speed = max(0.0, speed - _brake * dt);
    } else {
      speed = min(target, speed + _accel * dt);
    }
    var step = speed * dt;
    if (obstacle != null) {
      final maxStep = obstacle.gap - 24;
      if (step > maxStep) {
        step = max(0.0, maxStep);
        if (maxStep <= 0) speed = 0;
      }
    }
    if (obstacle != null && step <= 0.01) {
      _blockedTime += dt;
      if (_blockedTime >= (_routeStopAt != null ? 1.2 : 3.0)) {
        _blockedTime = 0;
        if (_routeStopAt != null) {
          // The passenger asked to stop: step out where the vehicle waits.
          speed = 0;
          _finishRoute();
          return;
        }
        // Ease past the obstacle that keeps this vehicle waiting.
        _obstacleIgnore = 2.5;
      }
    } else {
      _blockedTime = 0;
    }
    if (step <= 0) return;
    final nextProgress = min(limit, _routeProgress + step);
    rollDistance += nextProgress - _routeProgress;
    _routeProgress = nextProgress;
    _placeOnRoute(route, _routeProgress);
    if (_routeProgress >= limit - 1e-4) {
      _finishRoute();
    }
  }

  /// Speed cap from the bend ahead, so the vehicle slows smoothly before a
  /// corner or U-turn instead of snapping its heading around it.
  double _turnSpeedFor(VehicleRoute route, double progress) {
    final look = max(52.0, speed * 0.5);
    final end = min(route.distance, progress + look);
    if (end - progress < 4) return cruiseSpeed;
    final h0 = route.headingAtDistance(progress);
    final h1 = route.headingAtDistance(end);
    final dot = (h0.x * h1.x + h0.y * h1.y).clamp(-1.0, 1.0);
    final angle = acos(dot);
    if (angle < 0.14) return cruiseSpeed;
    final factor = (angle / (pi * 0.85)).clamp(0.0, 1.0).toDouble();
    final cap = cruiseSpeed * (1.0 - 0.68 * factor);
    return max(38.0, cap);
  }

  void _finishRoute() {
    final route = transportRoute;
    final earlyStop = _routeStopAt != null;
    speed = 0;
    braking = true;
    _routeStopAt = null;
    if (route == null) return;
    if (_routeResume) {
      resumeOnLane(route.endLane);
      position.setFrom(route.endPoint);
      return;
    }
    transportActive = false;
    transportHolding = true;
    // An early stop ends where the passenger asked; arriving at the booked
    // destination still snaps exactly onto the final stop point.
    if (!earlyStop && route.path.isNotEmpty) {
      position.setFrom(route.endPoint);
    }
  }

  double get _accel => switch (kind) {
    VehicleKind.bicycle => 95,
    VehicleKind.ebike => 135,
    VehicleKind.tractor => 80,
    VehicleKind.bus ||
    VehicleKind.publicBus ||
    VehicleKind.minibus ||
    VehicleKind.truck ||
    VehicleKind.fireTruck => 120,
    _ => 170,
  };
  double get _brake => switch (kind) {
    VehicleKind.bicycle => 260,
    VehicleKind.ebike => 290,
    VehicleKind.tractor => 300,
    _ => 400,
  };

  /// Ages and emits tractor exhaust smoke. Runs for any tractor, stopped or
  /// rolling, so the pipe keeps chugging at red lights.
  void _updateSmoke(double dt) {
    if (kind != VehicleKind.tractor) return;
    for (final p in _smoke) {
      p.age += dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
    }
    _smoke.removeWhere((p) => p.age >= p.life);
    _smokeClock += dt;
    final lane = _laneSizeFor(kind);
    while (_smokeClock >= _smokeInterval) {
      _smokeClock -= _smokeInterval;
      _smoke.add(
        _SmokePuff(
          lane.x * 0.86 + (_kRandom.nextDouble() - 0.5) * 4,
          lane.y * 0.46 + (_kRandom.nextDouble() - 0.5) * 4,
          -18 - _kRandom.nextDouble() * 22,
          -8 - _kRandom.nextDouble() * 14,
          3.6 + _kRandom.nextDouble() * 2.6,
          0.85 + _kRandom.nextDouble() * 0.35,
        ),
      );
    }
  }

  /// Draws hand-drawn cartoon smoke puffs (ink rim, grey shade, white gloss)
  /// that grow and fade as they drift off the exhaust pipe.
  void _renderSmoke(Canvas canvas) {
    for (final p in _smoke) {
      final t = (p.age / p.life).clamp(0.0, 1.0);
      final r = p.size * (1.0 + 2.2 * t);
      final a = (1.0 - t) * (1.0 - t) * 0.92;
      if (a <= 0.02) continue;
      final c = Offset(p.x, p.y);
      canvas.drawCircle(
        c,
        r,
        Paint()..color = Color.fromRGBO(240, 238, 232, a),
      );
      // Soft grey underside.
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r * 0.8),
        0.35,
        2.4,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.34
          ..strokeCap = StrokeCap.round
          ..color = Color.fromRGBO(150, 146, 140, a * 0.7),
      );
      // Ink rim, matching the hand-drawn sprites.
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1.1, r * 0.18)
          ..color = Color.fromRGBO(31, 26, 23, a * 0.65),
      );
      // Glossy dot.
      canvas.drawCircle(
        c + Offset(-r * 0.32, -r * 0.34),
        r * 0.24,
        Paint()..color = Color.fromRGBO(255, 255, 255, a * 0.85),
      );
    }
  }

  /// Eases the passenger door open or shut. A requested door still waits
  /// until the vehicle has come to rest at the stop, so nobody can board a
  /// moving bus.
  void _updateDoor(double dt) {
    final want = (doorRequested && transportHolding) ? 1.0 : 0.0;
    if (doorOpen == want) return;
    doorOpen += (want - doorOpen) * (dt * 8).clamp(0.0, 1.0);
    if ((doorOpen - want).abs() < 0.01) doorOpen = want;
  }

  /// Reaches the passenger stop exactly and holds there.
  void _arriveAtStop() {
    final stop = transportStopAt;
    if (stop != null) transitPos = stop;
    speed = 0;
    braking = true;
    transportActive = false;
    transportHolding = true;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _updateSmoke(dt);
    _updateDoor(dt);

    // Standing at a passenger stop: stay put until released.
    if (transportHolding) {
      speed = 0;
      braking = true;
      return;
    }

    // A booked ride (or return to the home lane) follows its road route.
    if (transportRoute != null) {
      _updateTransportRoute(dt);
      return;
    }

    var target = cruiseSpeed;
    double? holdAt; // max forward step: stop lines and people cap motion.
    double? axisCap; // max forward step to a passenger stop.

    // Passenger stop ahead: brake smoothly into it instead of passing it.
    if (transportActive && transportStopAt != null) {
      final dist = (transportStopAt! - transitPos) * dir;
      if (dist <= 2.0) {
        _arriveAtStop();
        return;
      }
      final approach = sqrt(2 * _brake * 0.72 * dist);
      target = min(target, max(18.0, min(cruiseSpeed, approach)));
      axisCap = dist;
    }

    // 0. Pedestrian / player in this lane ahead: halt before reaching
    // them, then roll again once the lane is clear.
    final pedDist = host.pedestrianAhead(this);
    if (pedDist != null && pedDist < 300) {
      target = 0;
      holdAt = pedDist - 24;
    }

    // 1. Signal + crosswalk: must halt behind the stop line. A passenger
    // vehicle already braking for its own pickup stop ignores the player
    // standing on the crossing; otherwise the waiting passenger holds the
    // bus forever at the stop line and the pickup never completes.
    final pickingUp = transportActive && transportStopAt != null;
    final stopX = stopLineX(dir);
    final frontX = position.x + dir * halfLen;
    final distToLine = (stopX - frontX) * dir;
    final blocked =
        host.phaseAtJunction(junction) != LightPhase.green ||
        (!pickingUp && host.crossingBlocked(junction));
    if (blocked && distToLine > -12 && distToLine < 300) {
      target = 0;
    }
    // A hailed vehicle stopped by the signal picks up the waiting passenger
    // right here. It does not wait for the light to change and then drive
    // on to a stop past the junction.
    if (pickingUp &&
        doorRequested &&
        blocked &&
        speed <= 1.0 &&
        distToLine > -12 &&
        distToLine < 300 &&
        _waitingPlayerNear(host.playerPosition)) {
      transportStopAt = transitPos;
      _arriveAtStop();
      return;
    }

    // 2. Car following: match the leader's speed, full stop when close.
    final gap = host.gapAhead(this);
    if (gap != null && gap < 220) {
      target = min(target, host.speedAhead(this) ?? 0);
      if (gap < 90) target = 0;
    }

    // Brake lights glow while slowing down or waiting at a stop.
    braking = target < speed - 1 || (target <= 0 && speed < 30);

    // 3. Ease toward target, then roll. Never cross a stop line or a
    // person: both cap the forward step.
    if (target < speed) {
      speed = max(0.0, speed - _brake * dt);
    } else {
      speed = min(target, speed + _accel * dt);
    }
    var step = dir * speed * dt;
    double? cap;
    if (target == 0 && blocked && distToLine > -12 && distToLine < 300) {
      cap = distToLine - 6;
    }
    if (holdAt != null && (cap == null || holdAt < cap)) cap = holdAt;
    if (axisCap != null && (cap == null || axisCap < cap)) cap = axisCap;
    if (cap != null) {
      if (step * dir > cap) {
        step = dir * max(0.0, cap);
        if (cap <= 0) speed = 0;
      }
    }
    position.x += step;
    rollDistance += step * dir;

    // Wrap around the world edges. A passenger stop one loop ahead wraps
    // with the vehicle, so the ride can reach stops behind the pickup too.
    if (dir > 0 && position.x - halfLen > kWorldWidth + 80) {
      position.x = -halfLen - 80;
      if (transportActive && transportStopAt != null) {
        transportStopAt = transportStopAt! - kWorldWidth;
      }
    } else if (dir < 0 && position.x + halfLen < -80) {
      position.x = kWorldWidth + halfLen + 80;
      if (transportActive && transportStopAt != null) {
        transportStopAt = transportStopAt! + kWorldWidth;
      }
    }
    if (transportActive &&
        transportStopAt != null &&
        (transportStopAt! - transitPos) * dir <= 2.0) {
      _arriveAtStop();
    }
  }

  @override
  void render(Canvas canvas) {
    // A routed vehicle can face any road direction, so draw it rotated to
    // its current travel vector. Normal lane traffic keeps the original
    // mirrored westbound art.
    if (_headingX != null) {
      _renderAlongHeading(canvas);
      return;
    }
    // Mirror westbound so the front always points at travel direction.
    canvas.save();
    if (dir < 0) {
      canvas.translate(size.x, 0);
      canvas.scale(-1, 1);
    }
    _paintBody(canvas, size.x, size.y);
    _paintServiceDoor(canvas, size.x, size.y);
    canvas.restore();
  }

  /// Draws the lane-box body turned to match [travelX]/[travelY].
  void _renderAlongHeading(Canvas canvas) {
    final box = _laneSizeFor(kind);
    final length = box.x;
    final width = box.y;
    canvas.save();
    canvas.translate(size.x / 2, size.y / 2);
    canvas.rotate(atan2(travelY, travelX));
    canvas.translate(-length / 2, -width / 2);
    _paintBody(canvas, length, width);
    _paintServiceDoor(canvas, length, width);
    canvas.restore();
  }

  /// Top-down open passenger door, so boarding reads in the map view too.
  void _paintServiceDoor(Canvas canvas, double w, double h) {
    if (!isPassengerVehicle || doorOpen <= 0.03) return;
    final t = doorOpen.clamp(0.0, 1.0).toDouble();
    final doorW = w * 0.13;
    final out = h * 0.4 * t;
    final x0 = w * 0.66 - doorW * 0.4;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(x0, -out, doorW, out + 4),
      const Radius.circular(3),
    );
    canvas.drawRRect(
      rect,
      Paint()
        ..color = Color.lerp(
          _fallbackColor(kind),
          const Color(0xFF000000),
          0.16,
        )!,
    );
    canvas.drawRRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xAA261F1B),
    );
    canvas.drawRect(
      Rect.fromLTWH(x0 + 2, -out + 3, doorW - 4, max(2, out * 0.36)),
      Paint()..color = const Color(0xCC243548),
    );
  }

  /// Draws the loaded sprite when available; the procedural art below is
  /// only a fallback for the moment before the image finishes decoding.
  void _paintBody(Canvas canvas, double w, double h) {
    if (kind == VehicleKind.ebike) {
      _renderEbike(canvas, w, h);
      return;
    }
    final sprite = _sprite;
    if (sprite != null) {
      final dst = kind == VehicleKind.bicycle
          ? const Rect.fromLTWH(
              _bikeSpriteLeft,
              _bikeSpriteTop,
              _bikeSpriteWidth,
              _bikeSpriteHeight,
            )
          : Rect.fromLTWH(0, 0, w, h);
      sprite.render(
        canvas,
        position: Vector2(dst.left, dst.top),
        size: Vector2(dst.width, dst.height),
      );
      _renderBrakeLights(canvas, w, h);
      _renderSmoke(canvas);
      return;
    }
    if (kind == VehicleKind.bicycle) {
      _renderBicycle(canvas, w, h);
    } else {
      _renderCar(
        canvas,
        w,
        h,
        paint: kind == VehicleKind.car ? null : _fallbackColor(kind),
      );
    }
    _renderSmoke(canvas);
  }

  /// Flat body paint for the brief moment before a fixed sprite decodes.
  static Color _fallbackColor(VehicleKind kind) => switch (kind) {
    VehicleKind.ebike => const Color(0xFF2E9BD6),
    VehicleKind.tractor => const Color(0xFF5CB82E),
    VehicleKind.bus => const Color(0xFFFFC61A),
    VehicleKind.publicBus => const Color(0xFF3D7EDB),
    VehicleKind.minibus => const Color(0xFFE06666),
    VehicleKind.truck => const Color(0xFFFF8A2B),
    VehicleKind.ambulance => const Color(0xFFF4F1EC),
    VehicleKind.fireTruck => const Color(0xFFD5281E),
    VehicleKind.van => const Color(0xFF7FD8C8),
    _ => const Color(0xFFCC4125),
  };

  /// Soft red brake-light glow at the rear corners while braking.
  void _renderBrakeLights(Canvas canvas, double w, double h) {
    if (kind != VehicleKind.car || !braking) return;
    final glow = Paint()
      ..color = const Color(0xAAFF2A1A)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3.4);
    final core = Paint()..color = const Color(0xFFFFE2D2);
    for (final fy in const [0.327, 0.673]) {
      final c = Offset(w * 0.095, h * fy);
      canvas.drawCircle(c, 5.4, glow);
      canvas.drawOval(
        Rect.fromCenter(center: c, width: 4.4, height: 6.0),
        core,
      );
    }
  }

  void _renderCar(Canvas canvas, double w, double h, {Color? paint}) {
    // Wheels.
    final wheel = Paint()..color = const Color(0xFF1F1A17);
    for (final wx in [w * 0.22, w * 0.78]) {
      for (final wy in [-4.0, h - 6.0]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(wx - 13, wy, 26, 10),
            const Radius.circular(4),
          ),
          wheel,
        );
      }
    }
    // Body.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, w, h),
        const Radius.circular(13),
      ),
      Paint()..color = paint ?? color,
    );
    // Roof + windshield.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.3, 7, w * 0.34, h - 14),
        const Radius.circular(7),
      ),
      Paint()..color = const Color(0xFF2B3B4E).withValues(alpha: 0.85),
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.62, 9, 10, h - 18),
      Paint()..color = const Color(0xFFA8DADC).withValues(alpha: 0.9),
    );
    // Headlights + taillights.
    final lamp = Paint()..color = const Color(0xFFFFF3D6);
    canvas.drawCircle(Offset(w - 4, 10), 4, lamp);
    canvas.drawCircle(Offset(w - 4, h - 10), 4, lamp);
    final tail = Paint()..color = const Color(0xFFC0392B);
    canvas.drawCircle(const Offset(4, 10), 3.5, tail);
    canvas.drawCircle(Offset(4, h - 10), 3.5, tail);
  }

  void _renderBicycle(Canvas canvas, double w, double h) {
    final cy = h / 2;
    const ink = Color(0xFF1F1A17);

    // Key points of the bike (side view, front wheel on the right).
    final rearHub = Offset(13, cy);
    final frontHub = Offset(w - 13, cy);
    final bb = Offset(w * 0.45, cy + 3.0);
    final seatJoint = Offset(w * 0.35, cy - 12.0);
    final headTop = Offset(w * 0.76, cy - 9.0);
    final headBottom = Offset(w * 0.78, cy - 3.0);
    final barTop = Offset(w * 0.75, cy - 16.0);
    final grip = Offset(w * 0.87, cy - 16.0);
    final hip = Offset(w * 0.36, cy - 15.5);
    final shoulder = Offset(w * 0.53, cy - 34.0);
    final headC = Offset(w * 0.60, cy - 43.5);

    void limb(List<Offset> pts, Color c, double width) {
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = width + 2.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    void sneaker(Offset at, Color sole, Color upper) {
      final body = RRect.fromRectAndRadius(
        Rect.fromCenter(center: at, width: 8.4, height: 4.4),
        const Radius.circular(2.0),
      );
      canvas.drawRRect(
        body,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );
      canvas.drawRRect(body, Paint()..color = upper);
      canvas.drawLine(
        Offset(at.dx - 3.4, at.dy + 1.4),
        Offset(at.dx + 3.4, at.dy + 1.4),
        Paint()
          ..color = sole
          ..strokeWidth = 1.2
          ..strokeCap = StrokeCap.round,
      );
    }

    final jacket = kPlayerJacketColor;
    final jacketDark = Color.lerp(jacket, ink, 0.32)!;
    final pants = const Color(0xFF3B5B80);
    final pantsDark = Color.lerp(pants, ink, 0.3)!;
    const hoodie = Color(0xFFF4EFE6);
    const skin = Color(0xFFF7CDAE);
    const hair = Color(0xFF3A2A23);

    // ---- Far arm (behind the frame and torso) ------------------------------
    final farElbow = Offset(w * 0.64, cy - 26.0);
    limb(
      [shoulder, farElbow, Offset(grip.dx - 3, grip.dy + 2)],
      jacketDark,
      4.0,
    );
    canvas.drawCircle(
      Offset(grip.dx - 3, grip.dy + 2),
      2.0,
      Paint()..color = skin,
    );

    // ---- Far leg (darker jeans, foot on the high pedal) ---------------------
    final farKnee = Offset(w * 0.52, cy - 11.0);
    final farAnkle = Offset(bb.dx - 4.0, bb.dy - 4.0);
    limb([hip, farKnee, farAnkle], pantsDark, 5.6);
    sneaker(farAnkle + const Offset(1.0, 1.4), hoodie, pantsDark);

    // ---- Wheels ------------------------------------------------------------
    final wheel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = ink;
    final spoke = Paint()
      ..color = ink.withValues(alpha: 0.35)
      ..strokeWidth = 1.0;
    for (final hub in [rearHub, frontHub]) {
      canvas.drawCircle(hub, 8.6, wheel);
      canvas.drawLine(
        hub - const Offset(5.6, 0),
        hub + const Offset(5.6, 0),
        spoke,
      );
      canvas.drawLine(
        hub - const Offset(0, 5.6),
        hub + const Offset(0, 5.6),
        spoke,
      );
      canvas.drawCircle(hub, 2.0, Paint()..color = ink);
    }

    // ---- Frame -------------------------------------------------------------
    final frame = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..color = color;
    final frameInk = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round
      ..color = ink;
    for (final seg in [
      [rearHub, seatJoint],
      [rearHub, bb],
      [bb, seatJoint],
      [seatJoint, headTop],
      [bb, headTop],
      [headBottom, frontHub],
    ]) {
      canvas.drawLine(seg[0], seg[1], frameInk);
    }
    for (final seg in [
      [rearHub, seatJoint],
      [rearHub, bb],
      [bb, seatJoint],
      [seatJoint, headTop],
      [bb, headTop],
      [headBottom, frontHub],
    ]) {
      canvas.drawLine(seg[0], seg[1], frame);
    }
    // Stem, handlebar and saddle.
    canvas.drawLine(headTop, barTop, frameInk);
    canvas.drawLine(headTop, barTop, frame);
    canvas.drawLine(
      barTop,
      grip,
      Paint()
        ..color = ink
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(grip, 1.6, Paint()..color = ink);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: seatJoint + const Offset(-0.5, -1.6),
          width: 12.0,
          height: 3.6,
        ),
        const Radius.circular(1.8),
      ),
      Paint()..color = ink,
    );
    // Chainring and pedals.
    canvas.drawCircle(
      bb,
      2.8,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
    final nearPedal = Offset(bb.dx + 3.0, bb.dy + 4.2);
    final farPedal = Offset(bb.dx - 4.0, bb.dy - 4.2);
    canvas.drawLine(
      bb,
      nearPedal,
      Paint()
        ..color = ink
        ..strokeWidth = 1.4,
    );
    canvas.drawLine(
      bb,
      farPedal,
      Paint()
        ..color = ink
        ..strokeWidth = 1.4,
    );

    // ---- Near leg (bright jeans, foot on the low pedal) ---------------------
    final nearKnee = Offset(w * 0.56, cy - 8.0);
    final nearAnkle = Offset(nearPedal.dx, nearPedal.dy - 1.4);
    limb([hip, nearKnee, nearAnkle], pants, 5.8);
    // Rolled cuff and sneaker.
    canvas.drawLine(
      Offset(nearAnkle.dx - 2.4, nearAnkle.dy - 2.0),
      Offset(nearAnkle.dx + 2.4, nearAnkle.dy - 2.0),
      Paint()
        ..color = Color.lerp(pants, Colors.white, 0.4)!
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );
    sneaker(
      nearAnkle + const Offset(1.4, 2.0),
      hoodie,
      const Color(0xFF2E5EA8),
    );

    // ---- Backpack on the rider's back ---------------------------------------
    final torsoAngle = atan2(shoulder.dx - hip.dx, hip.dy - shoulder.dy);
    canvas.save();
    canvas.translate(hip.dx, hip.dy);
    canvas.rotate(torsoAngle);
    final bag = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(-5.6, -10.5), width: 9.6, height: 15.0),
      const Radius.circular(3.0),
    );
    canvas.drawRRect(bag, Paint()..color = const Color(0xFF2C2826));
    canvas.drawRRect(
      bag,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: const Offset(-5.2, -7.5),
          width: 5.6,
          height: 5.6,
        ),
        const Radius.circular(1.6),
      ),
      Paint()..color = const Color(0xFF3E3833),
    );
    canvas.restore();

    // ---- Torso leaning forward over the frame -------------------------------
    limb([hip, shoulder], jacket, 8.2);
    // Hoodie collar at the chest.
    canvas.save();
    canvas.translate(shoulder.dx - 1.0, shoulder.dy + 3.2);
    canvas.rotate(torsoAngle);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 6.0, height: 4.2),
        const Radius.circular(2.0),
      ),
      Paint()..color = hoodie,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 6.0, height: 4.2),
        const Radius.circular(2.0),
      ),
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.restore();

    // ---- Head (chibi side profile, facing forward) --------------------------
    // Hair mass behind the face.
    canvas.drawCircle(headC, 8.8, Paint()..color = hair);
    canvas.drawCircle(
      headC,
      8.8,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
    // Spiky fringe along the top.
    final fringe = Path()
      ..moveTo(headC.dx - 7.8, headC.dy - 2.4)
      ..lineTo(headC.dx - 6.4, headC.dy - 7.0)
      ..lineTo(headC.dx - 3.4, headC.dy - 5.6)
      ..lineTo(headC.dx - 2.4, headC.dy - 9.4)
      ..lineTo(headC.dx + 0.6, headC.dy - 6.6)
      ..lineTo(headC.dx + 2.6, headC.dy - 9.0)
      ..lineTo(headC.dx + 4.0, headC.dy - 5.2)
      ..lineTo(headC.dx + 6.8, headC.dy - 6.0)
      ..lineTo(headC.dx + 6.4, headC.dy - 1.4)
      ..close();
    canvas.drawPath(fringe, Paint()..color = hair);
    // Face in front (lower-right) of the head.
    final face = headC + const Offset(1.8, 1.9);
    canvas.drawCircle(face, 6.4, Paint()..color = skin);
    canvas.drawCircle(
      face,
      6.4,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
    // Bangs over the forehead.
    final bangs = Path()
      ..moveTo(headC.dx - 5.2, headC.dy - 3.0)
      ..quadraticBezierTo(
        headC.dx - 1.0,
        headC.dy - 1.2,
        headC.dx + 5.6,
        headC.dy - 3.6,
      )
      ..quadraticBezierTo(
        headC.dx + 4.0,
        headC.dy + 0.4,
        headC.dx + 2.8,
        headC.dy - 0.4,
      )
      ..quadraticBezierTo(
        headC.dx + 0.8,
        headC.dy + 1.0,
        headC.dx - 1.6,
        headC.dy - 0.6,
      )
      ..quadraticBezierTo(
        headC.dx - 4.0,
        headC.dy + 0.6,
        headC.dx - 5.2,
        headC.dy - 3.0,
      )
      ..close();
    canvas.drawPath(bangs, Paint()..color = hair);
    canvas.drawPath(
      bangs,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );
    // Eye, brow and smile.
    canvas.drawOval(
      Rect.fromCenter(
        center: headC + const Offset(4.4, 2.2),
        width: 2.8,
        height: 3.6,
      ),
      Paint()..color = const Color(0xFF5C3722),
    );
    canvas.drawCircle(
      headC + const Offset(5.0, 1.3),
      0.8,
      Paint()..color = Colors.white,
    );
    canvas.drawLine(
      headC + const Offset(2.6, -0.2),
      headC + const Offset(6.0, -0.6),
      Paint()
        ..color = hair
        ..strokeWidth = 1.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: headC + const Offset(4.6, 4.0),
        width: 3.6,
        height: 2.8,
      ),
      0.12,
      2.2,
      false,
      Paint()
        ..color = const Color(0xFF7A3E2E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      headC + const Offset(1.6, 3.8),
      1.3,
      Paint()..color = const Color(0x55FF6B6B),
    );

    // ---- Near arm (front jacket sleeve) reaching the handlebar --------------
    final nearElbow = Offset(w * 0.66, cy - 23.0);
    final nearHand = Offset(grip.dx - 1.0, grip.dy + 1.0);
    limb([shoulder, nearElbow, nearHand], jacket, 4.4);
    canvas.drawCircle(nearHand, 2.2, Paint()..color = skin);
    canvas.drawCircle(
      nearHand,
      2.2,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );
  }

  /// Electric unicycle (e-bike with one wheel) and its standing rider, seen
  /// from the side like the bicycle art. The wheel rolls with [rollDistance]
  /// and the rider balances with arms and a forward lean.
  void _renderEbike(Canvas canvas, double w, double h) {
    final cy = h / 2;
    const ink = Color(0xFF1F1A17);
    final r = h * 0.42;
    final hub = Offset(w * 0.50, cy + r * 0.10);
    final jacket = color;
    final jacketDark = Color.lerp(jacket, ink, 0.34)!;
    final jacketLight = Color.lerp(jacket, Colors.white, 0.28)!;
    const pants = Color(0xFF2E4058);
    const skin = Color(0xFFF7CDAE);
    const hair = Color(0xFF3A2A23);
    const helmet = Color(0xFFF1F4F8);
    const metal = Color(0xFFB9C0C6);

    void limb(List<Offset> pts, Color c, double width) {
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = width + 2.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // Soft ground shadow under the single wheel.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(hub.dx, hub.dy + r * 0.82),
        width: r * 2.2,
        height: r * 0.42,
      ),
      Paint()..color = const Color(0x33000000),
    );

    // ---- The single fat wheel -------------------------------------------------
    canvas.drawCircle(hub, r, Paint()..color = const Color(0xFF202328));
    canvas.drawCircle(
      hub,
      r,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    canvas.drawCircle(
      hub,
      r * 0.78,
      Paint()
        ..color = const Color(0xFF2B2F35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    // Alloy rim and hub motor.
    canvas.drawCircle(hub, r * 0.62, Paint()..color = metal);
    canvas.drawCircle(
      hub,
      r * 0.62,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawCircle(hub, r * 0.36, Paint()..color = const Color(0xFF343A41));
    canvas.drawCircle(hub, r * 0.16, Paint()..color = jacketLight);
    // Rolling spoke marker so the wheel reads as spinning while riding.
    final spin = rollDistance / r;
    for (var i = 0; i < 3; i++) {
      final a = spin + i * (2 * pi / 3);
      final p0 = Offset(hub.dx + cos(a) * r * 0.20, hub.dy + sin(a) * r * 0.20);
      final p1 = Offset(hub.dx + cos(a) * r * 0.58, hub.dy + sin(a) * r * 0.58);
      canvas.drawLine(
        p0,
        p1,
        Paint()
          ..color = const Color(0xFF6E7780)
          ..strokeWidth = 1.1
          ..strokeCap = StrokeCap.round,
      );
    }

    // ---- Fender shell, battery pack and LED headlight --------------------------
    canvas.drawArc(
      Rect.fromCircle(center: hub, radius: r * 1.14),
      -2.55,
      1.95,
      false,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.34
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      Rect.fromCircle(center: hub, radius: r * 1.14),
      -2.50,
      1.85,
      false,
      Paint()
        ..color = jacket
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.22
        ..strokeCap = StrokeCap.round,
    );
    // Gloss stripe along the shell.
    canvas.drawArc(
      Rect.fromCircle(center: hub, radius: r * 1.20),
      -2.25,
      0.90,
      false,
      Paint()
        ..color = jacketLight.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round,
    );
    // Headlight on the front edge of the shell.
    final lamp = Offset(hub.dx + r * 0.92, hub.dy - r * 0.55);
    canvas.drawCircle(
      lamp,
      4.6,
      Paint()
        ..color = const Color(0x66FFF2B8)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0),
    );
    canvas.drawCircle(lamp, 2.3, Paint()..color = const Color(0xFFFFF7D6));
    // White LED light strip on the shell side.
    canvas.drawLine(
      Offset(hub.dx + r * 0.42, hub.dy - r * 0.78),
      Offset(hub.dx + r * 0.72, hub.dy - r * 0.66),
      Paint()
        ..color = const Color(0xFFE8FBFF)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );

    // ---- Standing rider --------------------------------------------------------
    final foot = Offset(hub.dx + 0.8, hub.dy - r * 0.16);
    final hip = Offset(hub.dx - 2.2, hub.dy - r * 1.86);
    final shoulder = Offset(hub.dx + 2.8, hub.dy - r * 3.02);
    final headC = Offset(hub.dx + 4.8, hub.dy - r * 3.84);

    // Far arm (darker, behind the torso) held out for balance.
    limb(
      [
        Offset(shoulder.dx - 1.0, shoulder.dy + 1.0),
        Offset(shoulder.dx - 5.5, shoulder.dy + 6.0),
        Offset(shoulder.dx - 8.0, shoulder.dy + 2.5),
      ],
      jacketDark,
      3.4,
    );
    // Far leg (darker) standing on the pedal.
    final farFoot = Offset(foot.dx - 2.2, foot.dy - 0.4);
    limb(
      [
        Offset(hip.dx - 1.2, hip.dy + 1.0),
        Offset(hip.dx + 0.8, hip.dy + r * 0.82),
        farFoot,
      ],
      Color.lerp(pants, ink, 0.28)!,
      4.6,
    );
    // Sneaker on the far pedal.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: farFoot, width: 7.4, height: 3.6),
        const Radius.circular(1.6),
      ),
      Paint()..color = const Color(0xFFE9ECEF),
    );

    // Pedal and axle bracket.
    canvas.drawLine(
      Offset(hub.dx - 4.6, hub.dy),
      Offset(hub.dx + 4.8, hub.dy),
      Paint()
        ..color = ink
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(hub.dx - 4.0, hub.dy - 0.6),
      Offset(hub.dx + 4.2, hub.dy - 0.6),
      Paint()
        ..color = const Color(0xFF4B535C)
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );

    // Near leg in trousers, bent slightly at the knee.
    final knee = Offset(hip.dx + 1.8, (hip.dy + foot.dy) * 0.5 + 1.0);
    limb([hip, knee, foot], pants, 5.0);
    // Near sneaker with a bright sole stripe.
    final shoe = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(foot.dx + 1.2, foot.dy + 0.2),
        width: 8.6,
        height: 4.0,
      ),
      const Radius.circular(2.0),
    );
    canvas.drawRRect(
      shoe,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawRRect(shoe, Paint()..color = const Color(0xFFF4EFE6));
    canvas.drawLine(
      Offset(foot.dx - 2.4, foot.dy + 1.4),
      Offset(foot.dx + 4.4, foot.dy + 1.4),
      Paint()
        ..color = jacket
        ..strokeWidth = 1.0
        ..strokeCap = StrokeCap.round,
    );

    // Torso leaning a little forward, jacket over a cream hoodie.
    final torsoAngle = atan2(shoulder.dx - hip.dx, hip.dy - shoulder.dy);
    limb([hip, shoulder], jacket, 7.6);
    canvas.save();
    canvas.translate(hip.dx, hip.dy);
    canvas.rotate(torsoAngle);
    // Reflective safety strip across the back of the jacket.
    canvas.drawLine(
      const Offset(-4.5, -13.5),
      const Offset(4.2, -13.5),
      Paint()
        ..color = const Color(0xFFEAF3FF)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
    // Small compact backpack / battery bag.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: const Offset(-5.0, -8.0),
          width: 7.0,
          height: 11.0,
        ),
        const Radius.circular(2.4),
      ),
      Paint()..color = const Color(0xFF2C2826),
    );
    canvas.restore();
    // Hoodie collar at the chest.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(shoulder.dx + 0.4, shoulder.dy + 3.0),
          width: 5.6,
          height: 3.8,
        ),
        const Radius.circular(1.8),
      ),
      Paint()..color = const Color(0xFFF4EFE6),
    );

    // Near arm bent forward for balance.
    limb(
      [
        Offset(shoulder.dx + 1.2, shoulder.dy + 1.4),
        Offset(shoulder.dx + 6.6, shoulder.dy + 5.2),
        Offset(shoulder.dx + 10.2, shoulder.dy + 1.0),
      ],
      jacket,
      3.8,
    );
    canvas.drawCircle(
      Offset(shoulder.dx + 10.4, shoulder.dy + 0.8),
      2.2,
      Paint()..color = skin,
    );

    // Head with a rounded helmet and dark visor band.
    canvas.drawCircle(headC, 8.2, Paint()..color = skin);
    canvas.drawCircle(
      headC,
      8.2,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    // Hair peeking under the helmet at the back.
    canvas.drawCircle(
      Offset(headC.dx - 3.2, headC.dy + 2.0),
      4.2,
      Paint()..color = hair,
    );
    // Helmet dome covers the top and back of the head.
    final dome = Path()
      ..moveTo(headC.dx - 8.4, headC.dy + 1.2)
      ..arcTo(
        Rect.fromCircle(center: headC, radius: 8.6),
        pi * 1.02,
        pi * 1.05,
        false,
      )
      ..lineTo(headC.dx + 5.8, headC.dy - 0.2)
      ..close();
    canvas.drawPath(dome, Paint()..color = helmet);
    canvas.drawPath(
      dome,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
    // Coloured helmet stripe and front visor.
    canvas.drawArc(
      Rect.fromCircle(center: headC, radius: 8.2),
      pi * 1.12,
      1.45,
      false,
      Paint()
        ..color = jacket
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(headC.dx + 5.4, headC.dy + 2.2),
          width: 5.8,
          height: 3.4,
        ),
        const Radius.circular(1.6),
      ),
      Paint()..color = const Color(0xFF263140),
    );
    canvas.drawCircle(
      headC + const Offset(5.2, 2.2),
      0.9,
      Paint()..color = const Color(0xFFBDE4FF),
    );
    // Small chin strap.
    canvas.drawLine(
      Offset(headC.dx - 1.0, headC.dy + 6.4),
      Offset(headC.dx + 1.8, headC.dy + 8.0),
      Paint()
        ..color = const Color(0xFF3A3F45)
        ..strokeWidth = 1.0
        ..strokeCap = StrokeCap.round,
    );

    // Rear brake light glows while slowing down.
    if (braking) {
      canvas.drawCircle(
        Offset(hub.dx - r * 0.98, hub.dy - r * 0.45),
        4.0,
        Paint()
          ..color = const Color(0x66FF2A1A)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.6),
      );
      canvas.drawCircle(
        Offset(hub.dx - r * 0.98, hub.dy - r * 0.45),
        1.9,
        Paint()..color = const Color(0xFFFF5A4A),
      );
    }
  }
}

/// A car or bicycle cruising one of the north-south streets.
///
/// Vertical traffic is deliberately sparse next to the highway fleet, and
/// it yields at every crossing it reaches: it waits for a red highway
/// signal where there is one, and otherwise only pulls through when the
/// junction is clear of highway traffic.
class CrossStreetVehicle extends VehicleComponent {
  /// Left edge of the north-south street this vehicle drives on.
  double streetLeft;

  /// North-south art for kinds whose highway sprite is drawn in a 3/4 view
  /// (the visible side would tip sideways when the sprite is rotated).
  static const Map<VehicleKind, String> _verticalAssets = {
    VehicleKind.tractor: 'vehicles/tractor_top.png',
    VehicleKind.van: 'vehicles/van_top.png',
    VehicleKind.minibus: 'vehicles/van_top.png',
  };

  @override
  String get spriteAsset => _verticalAssets[kind] ?? super.spriteAsset;

  /// Whether junction [junction] is currently unsafe to enter.
  bool Function(int junction)? junctionBlocked;

  /// Distance to the player when they stand in this lane ahead, or null
  /// when the lane is clear. Vertical traffic halts for them just like the
  /// highway cars do.
  double? Function(CrossStreetVehicle self)? playerAhead;

  CrossStreetVehicle({
    required super.host,
    required super.kind,
    required this.streetLeft,
    required super.dir,
    required super.spawn,
    required super.cruiseSpeed,
    required super.color,
    this.junctionBlocked,
    this.playerAhead,
    // Highway fields are unused on a vertical vehicle, but the shared
    // kind/speed/collision plumbing lives on the base class.
  }) : super(highwayTop: -1, junction: 0) {
    size = _verticalSizeFor(kind);
  }

  @override
  double get travelX => _headingX ?? 0;
  @override
  double get travelY => _headingY ?? dir.toDouble();

  @override
  double get transitPos => position.y;
  @override
  set transitPos(double value) => position.y = value;

  @override
  void applyLaneForResume(RoadLane lane) {
    streetLeft = kVerticalStreetLefts[lane.roadIndex];
    dir = lane.dir;
    size = _verticalSizeFor(kind);
  }

  @override
  void update(double dt) {
    _updateDoor(dt);
    if (transportHolding) {
      speed = 0;
      braking = true;
      return;
    }
    if (transportRoute != null) {
      _updateTransportRoute(dt);
      return;
    }
    var target = cruiseSpeed;
    double? cap;
    double? axisCap;

    // Passenger stop ahead on the north-south street.
    if (transportActive && transportStopAt != null) {
      final dist = (transportStopAt! - position.y) * dir;
      if (dist <= 2.0) {
        _arriveAtStop();
        return;
      }
      final approach = sqrt(2 * _brake * 0.72 * dist);
      target = min(target, max(18.0, min(cruiseSpeed, approach)));
      axisCap = dist;
    }

    final frontY = position.y + dir * halfLen;

    // Nearest crossing ahead: stop at its line while it is not safe.
    int? junction;
    double? stopDistance;
    for (var j = 0; j < kHighwayTops.length; j++) {
      final top = kHighwayTops[j];
      final lineY = dir > 0 ? top - 46 : top + kHighwayHeight + 46;
      final distance = (lineY - frontY) * dir;
      if (distance > -12 &&
          distance < 320 &&
          (stopDistance == null || distance < stopDistance)) {
        stopDistance = distance;
        junction = j;
      }
    }
    if (junction != null && (junctionBlocked?.call(junction) ?? false)) {
      target = 0;
      cap = stopDistance! - 6;
      // A hailed vehicle held at the crossing boards its passenger right
      // here instead of waiting for the junction to clear.
      if (transportActive &&
          transportStopAt != null &&
          doorRequested &&
          speed <= 1.0 &&
          stopDistance > -12 &&
          stopDistance < 320 &&
          _waitingPlayerNear(host.playerPosition)) {
        transportStopAt = position.y;
        _arriveAtStop();
        return;
      }
    }

    final personDistance = playerAhead?.call(this);
    if (personDistance != null) {
      target = 0;
      final holdAt = personDistance - 24;
      if (cap == null || holdAt < cap) cap = holdAt;
    }

    braking = target < speed - 1 || (target <= 0 && speed < 30);
    _updateSmoke(dt);

    if (target < speed) {
      speed = max(0.0, speed - _brake * dt);
    } else {
      speed = min(target, speed + _accel * dt);
    }
    var step = dir * speed * dt;
    if (axisCap != null && (cap == null || axisCap < cap)) cap = axisCap;
    if (cap != null && step * dir > cap) {
      step = dir * max(0.0, cap);
      if (cap <= 0) speed = 0;
    }
    position.y += step;
    rollDistance += step * dir;

    // Wrap around the top and bottom edges; a passenger stop one loop ahead
    // wraps along with the vehicle.
    if (dir > 0 && position.y - halfLen > kWorldHeight + 80) {
      position.y = -halfLen - 80;
      if (transportActive && transportStopAt != null) {
        transportStopAt = transportStopAt! - kWorldHeight;
      }
    } else if (dir < 0 && position.y + halfLen < -80) {
      position.y = kWorldHeight + halfLen + 80;
      if (transportActive && transportStopAt != null) {
        transportStopAt = transportStopAt! + kWorldHeight;
      }
    }
    if (transportActive &&
        transportStopAt != null &&
        (transportStopAt! - position.y) * dir <= 2.0) {
      _arriveAtStop();
    }
  }

  @override
  void render(Canvas canvas) {
    if (_headingX != null) {
      _renderAlongHeading(canvas);
      return;
    }
    final box = _laneSizeFor(kind);
    final length = box.x;
    final width = box.y;
    canvas.save();
    canvas.translate(size.x / 2, size.y / 2);
    // Local +x maps onto the direction of travel.
    canvas.rotate(dir > 0 ? pi / 2 : -pi / 2);
    canvas.translate(-length / 2, -width / 2);
    _paintBody(canvas, length, width);
    _paintServiceDoor(canvas, length, width);
    canvas.restore();
  }
}

/// A vehicle cruising one lane of the circular ring highway at the heart of
/// town. Both lanes move clockwise. It keeps distance from the leader ahead
/// and halts for the player standing in its lane.
///
/// A vehicle with a [tour] also leaves the ring through a connector road,
/// drives on the connected town highway and comes back to the ring through
/// another connector, so ring traffic uses the whole connected road network.
class RingVehicle extends VehicleComponent {
  /// 0 = inner lane, 1 = outer lane of the ring highway.
  final int lane;

  /// Optional town loop this vehicle drives instead of an endless ring lap.
  final RingTourKind? tour;

  /// Position along the ring in along-units (0 .. [kRingCircumference]).
  double _along;

  /// Prepared closed loop for [tour], or null for a pure ring vehicle.
  RingTourPath? _tourPath;

  /// Position along [_tourPath] in world units (0 .. path length).
  double _tourDist = 0;

  RingVehicle({
    required super.host,
    required super.kind,
    required this.lane,
    required double along,
    required super.cruiseSpeed,
    required super.color,
    this.tour,
    // Highway lane fields are unused on the ring; the shared kind, sprite
    // and collision plumbing lives on the base class.
  }) : _along = normaliseRingAlong(along),
       super(highwayTop: -1, junction: 0, dir: 1, spawn: Vector2.zero()) {
    final tourKind = tour;
    if (tourKind != null) {
      final path = buildRingTourPath(tourKind, lane);
      _tourPath = path;
      _tourDist = path.length * (along / kRingCircumference);
      _syncToTour();
    } else {
      _syncToRing();
    }
  }

  /// Current position along the ring.
  double get along => _along;

  /// True when this vehicle follows a tour that leaves the ring.
  bool get onTour => _tourPath != null;

  /// Radius of the lane this vehicle drives on.
  double get laneRadius => kRingLaneRadii[lane];

  /// Along-units travelled per world unit on this lane.
  double get alongPerWorld => kRingCenterRadius / laneRadius;
  double get _alongPerWorld => alongPerWorld;

  /// Puts the vehicle back on its ring lane at [along] and clears any
  /// passenger route or stop, so it cruises the ring again.
  void resumeOnRing(double along) {
    transportRoute = null;
    _routeResume = false;
    _routeProgress = 0;
    _routeStopAt = null;
    _blockedTime = 0;
    _obstacleIgnore = 0;
    earlyStopLane = null;
    _clearRouteHeading();
    _along = normaliseRingAlong(along);
    _syncToRing();
    speed = 0;
    braking = false;
  }

  /// A ring vehicle always returns to its own ring lane after a route.
  @override
  void resumeOnLane(RoadLane lane) =>
      resumeOnRing(ringAlongAt(position.x, position.y));

  @override
  double get transitPos => _tourPath != null ? _tourDist : _along;

  @override
  set transitPos(double value) {
    if (_tourPath != null) {
      _tourDist = value % _tourPath!.length;
      _syncToTour();
      return;
    }
    _along = normaliseRingAlong(value);
    _syncToRing();
  }

  /// Snaps the body onto its lane and points its nose along the ring.
  void _syncToRing() {
    final p = ringLanePoint(lane, _along);
    position.setValues(p.dx, p.dy);
    final t = ringTangentAt(_along);
    _headingX = t.dx;
    _headingY = t.dy;
    size = t.dy.abs() > t.dx.abs()
        ? _verticalSizeFor(kind)
        : _laneSizeFor(kind);
  }

  /// Snaps the body onto its tour path and points its nose along the path.
  void _syncToTour() {
    final path = _tourPath!;
    final p = path.pointAtDistance(_tourDist);
    position.setValues(p.x, p.y);
    final h = path.headingAtDistance(_tourDist);
    _headingX = h.x;
    _headingY = h.y;
    size = h.y.abs() > h.x.abs() ? _verticalSizeFor(kind) : _laneSizeFor(kind);
  }

  /// Distance from the front bumper to the player standing ahead on the
  /// tour path, or null when the path ahead is clear.
  double? _playerAheadOnTour() {
    final path = _tourPath;
    final p = host.playerPosition;
    if (path == null || p == null) return null;
    final laneHalf = halfWidth + 18;
    for (var d = halfLen; d <= halfLen + 320; d += 8) {
      final at = _tourDist + d;
      final q = path.pointAtDistance(at);
      final h = path.headingAtDistance(at);
      final dx = p.x - q.x;
      final dy = p.y - q.y;
      final lateral = (dx * -h.y + dy * h.x).abs();
      final along = dx * h.x + dy * h.y;
      if (lateral <= laneHalf && along.abs() <= 14) {
        return d - halfLen;
      }
    }
    return null;
  }

  /// Drives one step around the tour loop with the same gentle braking,
  /// car following and player yielding as ring traffic.
  void _updateTour(double dt) {
    final path = _tourPath!;
    _updateSmoke(dt);
    _updateDoor(dt);
    if (transportHolding) {
      speed = 0;
      braking = true;
      _syncToTour();
      return;
    }
    if (transportRoute != null) {
      _updateTransportRoute(dt);
      return;
    }
    var target = cruiseSpeed;
    double? cap;

    // Car following: match the leader's speed, full stop when close.
    final gap = host.gapAhead(this);
    if (gap != null && gap < 220) {
      target = min(target, host.speedAhead(this) ?? 0);
      if (gap < 90) target = 0;
    }

    // Slow down for the corner ahead so the body eases around the turn.
    final look = max(52.0, speed * 0.5);
    final h0 = path.headingAtDistance(_tourDist);
    final h1 = path.headingAtDistance(_tourDist + look);
    final dot = (h0.x * h1.x + h0.y * h1.y).clamp(-1.0, 1.0);
    final angle = acos(dot);
    if (angle > 0.14) {
      final factor = (angle / (pi * 0.85)).clamp(0.0, 1.0).toDouble();
      target = min(target, max(38.0, cruiseSpeed * (1.0 - 0.68 * factor)));
    }

    // Player in the lane ahead: halt before reaching them.
    final hold = _playerAheadOnTour();
    if (hold != null && hold < 300) {
      target = 0;
      cap = max(0.0, hold - 24);
    }

    braking = target < speed - 1 || (target <= 0 && speed < 30);
    if (target < speed) {
      speed = max(0.0, speed - _brake * dt);
    } else {
      speed = min(target, speed + _accel * dt);
    }
    var step = speed * dt;
    if (cap != null && step > cap) {
      step = max(0.0, cap);
      if (cap <= 0) speed = 0;
    }
    _tourDist = (_tourDist + step) % path.length;
    rollDistance += step;
    _syncToTour();
  }

  /// World distance from the front bumper to the player standing in this
  /// lane ahead, or null when this lane ahead is clear.
  double? _playerAheadOnRing() {
    final p = host.playerPosition;
    if (p == null) return null;
    final dx = p.x - kFountainX;
    final dy = p.y - kFountainY;
    final r = sqrt(dx * dx + dy * dy);
    // Only a player inside this lane (or close enough to step into it) can
    // stop traffic; the other lane's walkers stay clear.
    if ((r - laneRadius).abs() > size.y / 2 + 18) return null;
    final ahead =
        ringForwardDistance(_along, ringAlongAt(p.x, p.y)) / _alongPerWorld -
        halfLen;
    if (ahead > -6 && ahead < 300) return ahead;
    return null;
  }

  @override
  void update(double dt) {
    if (_tourPath != null) {
      _updateTour(dt);
      return;
    }
    _updateSmoke(dt);
    _updateDoor(dt);
    if (transportHolding) {
      speed = 0;
      braking = true;
      // A routed vehicle holding at its stop off the ring keeps its place.
      if (transportRoute == null) _syncToRing();
      return;
    }
    if (transportRoute != null) {
      _updateTransportRoute(dt);
      return;
    }
    final alongPerWorld = _alongPerWorld;
    var target = cruiseSpeed;
    double? capAlong;
    double? axisCapAlong;

    // Passenger stop ahead on the ring: brake into it and hold there.
    if (transportActive && transportStopAt != null) {
      final distAlong = ringForwardDistance(_along, transportStopAt!);
      final dist = distAlong / alongPerWorld;
      if (dist <= 2.0) {
        _arriveAtStop();
        return;
      }
      final approach = sqrt(2 * _brake * 0.72 * dist);
      target = min(target, max(18.0, min(cruiseSpeed, approach)));
      axisCapAlong = distAlong;
    }

    // Car following: match the leader's speed, full stop when close.
    final gap = host.gapAhead(this);
    if (gap != null && gap < 220) {
      target = min(target, host.speedAhead(this) ?? 0);
      if (gap < 90) target = 0;
    }

    // Player in this lane ahead: halt before reaching them. A vehicle braking
    // for its own pickup stop is never held back by the waiting passenger.
    final pickingUp = transportActive && transportStopAt != null;
    final hold = pickingUp ? null : _playerAheadOnRing();
    if (hold != null && hold < 300) {
      target = 0;
      capAlong = max(0.0, (hold - 24) * alongPerWorld);
    }

    braking = target < speed - 1 || (target <= 0 && speed < 30);
    if (target < speed) {
      speed = max(0.0, speed - _brake * dt);
    } else {
      speed = min(target, speed + _accel * dt);
    }
    var stepAlong = speed * dt * alongPerWorld;
    if (capAlong != null && stepAlong > capAlong) {
      stepAlong = max(0.0, capAlong);
      if (capAlong <= 0) speed = 0;
    }
    if (axisCapAlong != null && stepAlong > axisCapAlong) {
      stepAlong = max(0.0, axisCapAlong);
      if (axisCapAlong <= 0) speed = 0;
    }
    _along = normaliseRingAlong(_along + stepAlong);
    rollDistance += stepAlong / alongPerWorld;
    _syncToRing();
    if (transportActive &&
        transportStopAt != null &&
        ringForwardDistance(_along, transportStopAt!) / alongPerWorld <= 2.0) {
      _arriveAtStop();
    }
  }

  @override
  void render(Canvas canvas) {
    _renderAlongHeading(canvas);
  }
}

/// A signal pole at one junction corner. Purely visual (non-solid);
/// the phase comes from the host's traffic system.
class TrafficLightProp extends PositionComponent {
  final TrafficHost host;
  final int junction;

  // Hand-drawn signal sprite (63x512): drawn 20px wide, the same housing
  // width as before, on a taller pole that matches the street lamps.
  static const double _drawWidth = 20;
  static const double _spriteAspect = 512 / 63;

  /// Painted sprite; null until the art decodes, so the procedural signal
  /// below is used as a fallback in the meantime.
  Sprite? _sprite;

  // Lens centres and radius as fractions of the sprite box, measured from
  // the art: red on top, yellow middle, green bottom.
  static const double _lensX = 0.483;
  static const double _lensRadius = 0.335;
  static const List<double> _lensY = [0.066, 0.1715, 0.277];

  TrafficLightProp({
    required this.host,
    required this.junction,
    required Vector2 at,
  }) : super(
         position: at.clone(),
         size: Vector2(_drawWidth, _drawWidth * _spriteAspect),
         anchor: Anchor.bottomCenter,
         // A standing street piece: above pedestrians, vehicles and the
         // player.
         priority: 110,
       );

  @override
  Future<void> onLoad() async {
    Sprite.load('vehicles/traffic_light.png')
        .then((sprite) {
          _sprite = sprite;
        })
        .catchError((_) {});
  }

  /// Glow, base and rim colours for each lit lamp.
  static const Map<LightPhase, (Color, Color, Color)> _lampColors = {
    LightPhase.red: (Color(0xFFFFE0D0), Color(0xFFFF4A36), Color(0xFFB51E10)),
    LightPhase.yellow: (
      Color(0xFFFFF7CC),
      Color(0xFFFFCC33),
      Color(0xFFC98A10),
    ),
    LightPhase.green: (Color(0xFFDCFFE6), Color(0xFF3FE06A), Color(0xFF14893A)),
  };

  @override
  void render(Canvas canvas) {
    final phase = host.phaseAtJunction(junction);
    final sprite = _sprite;
    if (sprite == null) {
      _renderFallback(canvas, phase);
      return;
    }
    final index = switch (phase) {
      LightPhase.red => 0,
      LightPhase.yellow => 1,
      LightPhase.green => 2,
    };
    final center = Offset(_lensX * size.x, _lensY[index] * size.y);
    final radius = _lensRadius * size.x;
    final (highlight, base, rim) = _lampColors[phase]!;

    // Soft coloured halo behind the housing.
    final haloR = radius * 2.2;
    canvas.drawCircle(
      center,
      haloR,
      Paint()
        ..shader = RadialGradient(
          colors: [base.withValues(alpha: 0.55), base.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: haloR)),
    );

    // Signal pole, housing and unlit lenses.
    sprite.render(canvas, position: Vector2.zero(), size: size);

    // Lit lens with a glassy gradient.
    final lens = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.32, -0.38),
          radius: 1.05,
          colors: [highlight, base, rim],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(lens),
    );
    // Thin dark rim so the lamp reads as glass inside the housing.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.14
        ..color = const Color(0x66000000),
    );
    // Glossy highlight, upper-right like the art's glass streak.
    canvas.drawLine(
      center + Offset(radius * 0.18, -radius * 0.42),
      center + Offset(radius * 0.5, -radius * 0.2),
      Paint()
        ..color = const Color(0xCCFFFFFF)
        ..strokeWidth = radius * 0.13
        ..strokeCap = StrokeCap.round,
    );
  }

  /// Simple drawn signal used for the moment before the sprite loads.
  void _renderFallback(Canvas canvas, LightPhase phase) {
    const w = 20.0;
    const h = 76.0;
    final scale = _drawWidth / w;
    canvas.save();
    canvas.translate(0, size.y - h * scale);
    canvas.scale(scale);
    canvas.drawRect(
      Rect.fromLTWH(w / 2 - 3, 18, 6, h - 18),
      Paint()..color = const Color(0xFF4A4A4A),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, w, 34),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF1F1A17),
    );
    final lamps = [LightPhase.red, LightPhase.yellow, LightPhase.green];
    for (var i = 0; i < 3; i++) {
      final on = phase == lamps[i];
      final c = switch (lamps[i]) {
        LightPhase.red => const Color(0xFFE06666),
        LightPhase.yellow => const Color(0xFFFFD966),
        LightPhase.green => const Color(0xFF6AA84F),
      };
      canvas.drawCircle(
        Offset(w / 2, 6 + i * 11),
        4.5,
        Paint()..color = on ? c : c.withValues(alpha: 0.25),
      );
    }
    if (phase == LightPhase.green) {
      canvas.drawCircle(
        Offset(w / 2, 28),
        7,
        Paint()..color = const Color(0xFF6AA84F).withValues(alpha: 0.3),
      );
    }
    canvas.restore();
  }
}
