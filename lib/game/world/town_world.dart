import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'feet_collision.dart';
import 'entrance_gate.dart';
import 'fountain_plaza.dart';
import 'interactable.dart';
import 'life_world.dart';
import 'map_data.dart';
import 'road_route.dart';
import 'pedestrian.dart';
import 'top_view_props.dart';
import 'vehicle.dart';
import 'interior_world.dart' show drawCenteredLabel;
import '../../models/location_dialogue.dart';
import '../systems/transport_system.dart';
import '../weather.dart';

class TownWorld extends LifeWorld implements TrafficHost {
  final void Function(Interactable?) onNearestChanged;
  final Random random;

  late final List<BuildingBlock> buildings;
  late final List<EntranceGate> gates;
  late final List<StreetProp> streetProps;
  late final List<TrashBinProp> trashBins;

  /// Landmark fountain with the LIFETRAIL billboard in the new central space.
  late final CenterFountainProp centerFountain;
  final List<Pedestrian> pedestrians = [];

  /// Short per-walker pause before a stand-off retarget is allowed again.
  final Map<Pedestrian, double> _standOffCooldown = {};
  final List<PositionComponent> _solids = [];
  final List<PositionComponent> _gateRails = [];

  /// Scenery solids that block townspeople. Entrance gates and their side
  /// rails are left out so walkers can reach a door court and go inside.
  late final List<PositionComponent> _walkerSolids;

  /// Static solids plus every vehicle, rebuilt once traffic has spawned.
  /// Kept separate from [solidBounds] so pedestrian tests and walk-band
  /// checks still see only permanent scenery.
  final List<PositionComponent> _playerSolids = [];
  late final List<Rect> _walkBands = buildPedestrianBands();

  /// Live traffic: staggered signals, cars and bicycles per highway.
  late final TrafficSystem traffic = TrafficSystem();
  final List<VehicleComponent> vehicles = [];

  /// Wait time before each pure ring vehicle leaves the ring again.
  final Map<RingVehicle, double> _ringExcursionWait = {};

  /// Sparse traffic on the two north-south streets. Kept separate from
  /// [vehicles]: highway following/wrapping logic is horizontal only.
  final List<CrossStreetVehicle> crossVehicles = [];
  final List<TrafficLightProp> signals = [];

  /// Player position fed in by LifeGame each frame (null inside rooms).
  /// Cars treat a player standing on a zebra crossing as a red light.
  @override
  Vector2? playerPosition;

  /// Current rain and wind strength (0..1), fed by LifeGame from the weather
  /// system. Townspeople open umbrellas in rain and lean with the wind.
  double rainAmount = 0;
  double windAmount = 0;

  /// Weather exposure for this frame. Rain soaks everyone when it is at
  /// least half strength; wind leans umbrellas and adds canopy sway.
  void setWeather(TownWeather kind, double fade) {
    final f = fade.clamp(0.0, 1.0).toDouble();
    rainAmount = kind == TownWeather.rain ? f : 0.0;
    windAmount = switch (kind) {
      TownWeather.windy => f,
      TownWeather.rain => f * 0.55,
      TownWeather.snow => f * 0.35,
      TownWeather.spring => f * 0.45,
      _ => 0.0,
    };
  }

  /// True at night: some townspeople switch on their flashlight.
  bool isNight = false;

  /// Sets the night state for every townsperson so the same share of them
  /// keep a flashlight on while walking in the dark.
  void setNight(bool night) {
    if (isNight == night) return;
    isNight = night;
    centerFountain.night = night;
    for (final walker in pedestrians) {
      walker.setNight(night);
    }
  }

  /// Hands this frame's rain and wind to every townsperson before they move,
  /// so umbrellas react on the same frame as the weather.
  @override
  void update(double dt) {
    super.update(dt);
    for (final walker in pedestrians) {
      walker.setWeatherExposure(rain: rainAmount, wind: windAmount);
      walker.setNight(isNight);
    }
  }

  /// Townspeople currently inside building [locationId]. They stay in the
  /// town's list (identity, look and weather state are kept) and show up as
  /// visitors when the player walks into the same building.
  Iterable<Pedestrian> occupantsOf(String locationId) =>
      pedestrians.where((p) => p.isHidden && p.insideLocationId == locationId);

  /// Number of townspeople inside buildings right now.
  int get indoorVisitorCount => pedestrians.where((p) => p.isHidden).length;

  TownWorld({required this.onNearestChanged, Random? random})
    : random = random ?? Random() {
    buildings = buildTownLocations()
        .map((loc) => BuildingBlock(location: loc))
        .toList();
    gates = [
      for (final loc in buildTownLocations()) EntranceGate.forLocation(loc),
    ];
    for (var i = 0; i < buildings.length; i++) {
      buildings[i].entranceGate = gates[i];
    }
    final solidDecorations = buildTownDecorations()
        .where((d) => d.solid)
        // Safety: lamps never spawn centered on asphalt or junctions —
        // grass/sidewalk edge only, so they never block the way.
        .where((d) => (d.kind != 'lamp') || !isOnAnyAsphalt(d.x, d.y));
    streetProps = solidDecorations
        .where((d) => d.kind != 'trashbin')
        .map((d) => StreetProp(decoration: d))
        .toList();
    trashBins = solidDecorations
        .where((d) => d.kind == 'trashbin')
        .map((d) => TrashBinProp(decoration: d))
        .toList();
    centerFountain = CenterFountainProp();
  }

  @override
  Vector2 get worldSize => Vector2(kWorldWidth, kWorldHeight);

  @override
  List<PositionComponent> solidBounds() => _solids;

  /// The player is blocked by the permanent scenery *and* by traffic.
  @override
  List<PositionComponent> collisionBounds() =>
      _playerSolids.isEmpty ? _solids : _playerSolids;

  /// The nearest vehicle moving faster than [minSpeed] whose body overlaps
  /// [feet], or null when the player is clear. Used both for crash damage and
  /// to keep a stopped car from being treated as a collision hazard.
  VehicleComponent? movingVehicleOverlapping(
    Rect feet, {
    double minSpeed = 24,
    bool skipRouted = false,
  }) {
    for (final vehicle in [...vehicles, ...crossVehicles]) {
      if (vehicle.speed < minSpeed) continue;
      if (skipRouted && vehicle.isRouted) continue;
      if (feet.overlaps(vehicle.toRect())) return vehicle;
    }
    return null;
  }

  @override
  Future<void> onLoad() async {
    add(TownBackdrop());

    for (final prop in streetProps) {
      _solids.add(prop);
      add(prop);
    }
    for (final bin in trashBins) {
      _solids.add(bin);
      add(bin);
    }
    for (final b in buildings) {
      _solids.add(b);
      add(b);
      // Lots whose visible shape needs more than one box (for example the
      // amusement park's slanted sides) add invisible boxes for the rest.
      for (final r in b.extraSolidRects) {
        _solids.add(
          RectangleComponent(
            position: Vector2(r.left, r.top),
            size: Vector2(r.width, r.height),
          ),
        );
      }
    }
    // Landmark centre fountain: the top-down prop sits under the buildings
    // and the player, and stacked collision boxes keep feet out of the round
    // basin while the paved ring, flower beds and benches stay walkable.
    add(centerFountain);
    for (final r in centerFountainSolidRects()) {
      _solids.add(
        RectangleComponent(
          position: Vector2(r.left, r.top),
          size: Vector2(r.width, r.height),
        ),
      );
    }

    // Each building has a closed metal-bar entrance gate; the barred leaves
    // are collision when shut, and the short side railings stop anyone from
    // slipping around into the doorway court.
    for (final gate in gates) {
      _solids.add(gate);
      add(gate);
      // The gate's paved floor and shadow sit below buildings and the
      // player so the player always walks on top of every gate floor.
      add(GateFloor(gate));
      for (final r in [gate.leftSideRect, gate.rightSideRect]) {
        final rail = RectangleComponent(
          position: Vector2(r.left, r.top),
          size: Vector2(r.width, r.height),
        );
        _gateRails.add(rail);
        _solids.add(rail);
      }
    }

    // Standalone cash machine in band 4, on the grass between the bank
    // (ends x1240) and the police station (starts x2120).
    final atm = AtmProp(at: Vector2(1650, 1960 + kCenterSpaceShift));
    _solids.add(atm);
    add(atm);
    _loadAtmSprite(atm);

    // Townspeople know every solid on the ground, gates and side rails
    // included, so they never stand inside a gate, fence, tree or wall.
    // They still step inside a building once they reach its door court.
    _walkerSolids = [..._solids];
    _spawnPedestrians();
    _spawnTraffic();

    // Load custom lot sprites in the background: assigning the field later
    // is safe (no mount lifecycle involved), and gameplay / collision must
    // not wait for image decodes. Art is cover-fit and clipped to the
    // lot in render, so visuals can never spill past collision (no
    // standing on building sides).
    _loadLotSprite('home.png', 'home', labelColor: Colors.white);
    _loadLotSprite('plaza.jpg', 'plaza', labelColor: Colors.white);
    _loadLotSprite('school.png', 'school', labelColor: Colors.white);
    _loadLotSprite('church.png', 'church', labelColor: Colors.white);
    _loadLotSprite('park.png', 'park', labelColor: Colors.white);
    _loadLotSprite('cafe.png', 'workplace', labelColor: Colors.white);
    _loadLotSprite('repair.png', 'repair', labelColor: Colors.white);
    _loadLotSprite('bookstore.png', 'bookstore', labelColor: Colors.white);
    _loadLotSprite('supermarket.png', 'supermarket', labelColor: Colors.white);
    _loadLotSprite('pizzahut.png', 'pizzahut', labelColor: Colors.white);
    _loadLotSprite('hospital.png', 'hospital', labelColor: Colors.white);
    _loadLotSprite('restaurant.png', 'restaurant', labelColor: Colors.white);
    _loadLotSprite('laundry.png', 'laundry', labelColor: Colors.white);
    _loadLotSprite('bank.png', 'bank', labelColor: Colors.white);
    _loadLotSprite('mall.png', 'mall', labelColor: Colors.white);
    _loadLotSprite('police.png', 'police', labelColor: Colors.white);
    _loadLotSprite('computer.png', 'computer', labelColor: Colors.white);
    _loadLotSprite('amusement.png', 'amusement', labelColor: Colors.white);
    _loadLotSprite('beach.png', 'beach', labelColor: Colors.white);
    _loadLotSprite('fishing.png', 'fishing', labelColor: Colors.white);
    _loadLotSprite('hotel.png', 'hotel', labelColor: Colors.white);
    _loadTreeSprite();
    _loadStreetSprites();
  }

  void _loadLotSprite(
    String file,
    String locationId, {
    Color labelColor = Colors.black87,
  }) {
    // Remember the asset immediately so the first-person view can show the
    // exact same lot art while the image decodes in the background.
    for (final b in buildings) {
      if (b.location.id == locationId) b.lotAsset = file;
    }
    Sprite.load(file)
        .then((sprite) {
          for (final b in buildings) {
            if (b.location.id == locationId) {
              b.setSprite(sprite, labelColor: labelColor);
            }
          }
        })
        .catchError((_) {});
  }

  /// Loads tree.png in the background and hands it to every tree prop.
  /// Gameplay / collision never waits for the decode; trees render the
  /// procedural canopy until the art arrives.
  void _loadTreeSprite() {
    Sprite.load('tree.png')
        .then((sprite) {
          for (final prop in streetProps) {
            if (prop.decoration.kind == 'tree') prop.setTreeSprite(sprite);
          }
        })
        .catchError((_) {});
  }

  /// Loads atm.png in the background for the standalone cash machine.
  void _loadAtmSprite(AtmProp atm) {
    Sprite.load('atm.png').then(atm.setBoothSprite).catchError((_) {});
  }

  /// Loads the street-prop sprites in the background. Props render their
  /// procedural fallback until the art arrives.
  void _loadStreetSprites() {
    const files = {'lamp': 'street_lamp.png', 'hydrant': 'street_hydrant.png'};
    files.forEach((kind, file) {
      Sprite.load(file)
          .then((sprite) {
            for (final prop in streetProps) {
              if (prop.decoration.kind == kind) prop.setStreetSprite(sprite);
            }
          })
          .catchError((_) {});
    });
  }

  /// A handful of townspeople wandering the sidewalks on their own routes.
  void _spawnPedestrians() {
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
    final bands = buildPedestrianBands();

    for (var i = 0; i < 10; i++) {
      final band = bands[i % bands.length];
      // Find a spot on the pavement, away from scenery and road asphalt.
      var spawn = _randomPointIn(band);
      for (
        var attempt = 0;
        attempt < 20 && (_overlapsSolid(spawn) || _onRoadAt(spawn.x, spawn.y));
        attempt++
      ) {
        spawn = _randomPointIn(band);
      }
      final walker = Pedestrian(
        spawn: spawn,
        target: spawn.clone(),
        random: random,
        shirt: shirts[i % shirts.length],
        hair: hairs[i % hairs.length],
        walkSpeed: 58 + random.nextDouble() * 32,
        variant: i % 5,
        // Some townspeople jog while the rest stroll.
        runner: i == 1 || i == 4 || i == 7,
      );
      walker.pickTarget(
        bands,
        allowCross: false,
        isFree: (p) => !_overlapsSolid(p) && !_onRoadAt(p.x, p.y),
      );
      walker.previousPosition.setFrom(walker.position);
      pedestrians.add(walker);
      add(walker);
    }
  }

  Vector2 _randomPointIn(Rect band) => Vector2(
    band.left + random.nextDouble() * band.width,
    band.top + random.nextDouble() * band.height,
  );

  bool _overlapsSolid(Vector2 point) {
    final rect = const FeetBody(halfWidth: 15, halfHeight: 15).rectAt(point);
    return _solids.any((solid) => rect.overlaps(solid.toRect()));
  }

  /// Flame updates a component *before* its children, so collision cleanup
  /// has to happen in [updateTree] - after the wanderers have moved this
  /// frame - otherwise somebody is always left standing inside a wall.
  @override
  void updateTree(double dt) {
    super.updateTree(dt);
    if (!isMounted) return;
    _updateSimulation(dt);
  }

  /// Keeps the town alive while the player is inside a building. When the
  /// interior is the active world the town is not mounted, so Flame does not
  /// update it. This runs the same update the mounted town gets, so traffic,
  /// walkers and gates stay live outside the doorway view.
  void updateWhileAway(double dt, {Vector2? playerPosition}) {
    if (isMounted) return;
    super.updateTree(dt);
    _updateSimulation(dt);
    updateEntranceGates(dt, playerPosition);
  }

  /// Collision cleanup and traffic rules that must run after every vehicle
  /// and walker has moved this frame.
  void _updateSimulation(double dt) {
    // Advance the signal cycle; vehicles read phases in their own update.
    traffic.update(dt);

    // Ring traffic now and then leaves the circular highway for a short drive
    // on the town roads, then comes back to the ring.
    _updateRingExcursions(dt);

    // Enforce bumper separation after every vehicle has moved.
    _separateTraffic();
    // Walkers in the path of a routed ride hurry off the road, so the ride
    // stays smooth and never hits or stops for them.
    _clearRoadForRoutedVehicles();

    final bands = _walkBands;
    // Stand a knocked-down walker back up on the nearest sidewalk as soon
    // as the tumble finishes. This must run before the collision pass,
    // because a recovered walker is no longer flagged as hit and would
    // otherwise be treated as standing in the road on the recovery frame
    // (and could be knocked again before ever leaving the roadway).
    for (final walker in pedestrians) {
      if (walker.isHit) continue;
      if (walker.consumeRecovered()) {
        final safe = _safeWalkPoint(walker.position);
        walker.position.setFrom(safe);
        walker.previousPosition.setFrom(safe);
        _assignTask(walker, bands, allowCross: false);
      }
      if (walker.consumeNeedsTarget()) {
        _assignTask(walker, bands, allowCross: false);
      }
    }
    // Townspeople collide with scenery and buildings. They never step into
    // moving traffic: before crossing they wait at the curb, and drivers
    // slow down for anyone already on the road.
    const walkerBody = FeetBody(halfWidth: 15, halfHeight: 15);
    // Walkers cannot step into moving traffic either: the vehicles' current
    // boxes act as solids for them, so a passing car nudges a walker aside
    // instead of clipping them at the curb edge.
    final walkerSolidsNow = <PositionComponent>[
      ..._walkerSolids,
      ...vehicles,
      ...crossVehicles,
    ];
    for (final key in _standOffCooldown.keys.toList()) {
      final left = _standOffCooldown[key]! - dt;
      if (left <= 0) {
        _standOffCooldown.remove(key);
      } else {
        _standOffCooldown[key] = left;
      }
    }
    for (final walker in pedestrians) {
      if (walker.isHit || walker.isHidden || walker.isSitting) continue;
      walker.paused =
          walker.isClearing && _onRoadAt(walker.position.x, walker.position.y)
          ? false
          : _shouldWaitForTraffic(walker);
      // Facing a standing vehicle on the road can dead-lock: the car waits
      // for the walker, the walker waits for the car. Turn the walker
      // toward the nearest pavement instead.
      if (walker.paused &&
          _onRoadAt(walker.position.x, walker.position.y) &&
          !_standOffCooldown.containsKey(walker) &&
          _stoppedVehicleBeside(walker)) {
        _pickWalkerTarget(walker, bands, allowCross: false);
        _standOffCooldown[walker] = 0.8;
        walker.paused = _shouldWaitForTraffic(walker);
      }
      final blocked = resolveFeetCollision(
        position: walker.position,
        previous: walker.previousPosition,
        solids: walkerSolidsNow,
        body: walkerBody,
      );
      if (walker.isHeadingToDoor) {
        final toDoor = walker.position.distanceTo(walker.target);
        final nearDoor = toDoor < 170;
        // Wait on the doorstep while the gate swings open, then go in at the
        // door court instead of disappearing mid-pavement.
        if (walker.hasArrived || (blocked && toDoor < 40)) {
          walker.enterNow();
        } else if (blocked && !nearDoor) {
          walker.cancelTask();
          _assignTask(walker, bands, allowCross: false);
          walker.position.x = walker.position.x.clamp(60.0, kWorldWidth - 60);
          walker.position.y = walker.position.y.clamp(100.0, kWorldHeight - 40);
        }
        walker.previousPosition.setFrom(walker.position);
        continue;
      }
      if (walker.isSitting || walker.isHidden) continue;
      if (walker.isHeadingToSeat) {
        if (blocked && walker.position.distanceTo(walker.target) > 30) {
          walker.cancelTask();
          _assignTask(walker, bands, allowCross: false);
        }
        walker.previousPosition.setFrom(walker.position);
        continue;
      }
      // Blocked or arrived: pick a new route instead of grinding against a
      // wall.
      if (blocked || walker.hasArrived) {
        _assignTask(walker, bands);
        walker.position.x = walker.position.x.clamp(60.0, kWorldWidth - 60);
        walker.position.y = walker.position.y.clamp(100.0, kWorldHeight - 40);
        walker.previousPosition.setFrom(walker.position);
      }
    }
    // Keep townspeople from walking through each other: nudge overlapping
    // pairs apart, then settle them out of any solid they were pushed into.
    for (var i = 0; i < pedestrians.length; i++) {
      final a = pedestrians[i];
      if (a.isHidden || a.isHit || a.isSitting) continue;
      for (var j = i + 1; j < pedestrians.length; j++) {
        final b = pedestrians[j];
        if (b.isHidden || b.isHit || b.isSitting) continue;
        final dx = b.position.x - a.position.x;
        final dy = b.position.y - a.position.y;
        final d = sqrt(dx * dx + dy * dy);
        const minDist = 24.0;
        if (d >= minDist) continue;
        final push = (minDist - d) * 0.5;
        final nx = d > 0.001 ? dx / d : 1.0;
        final ny = d > 0.001 ? dy / d : 0.0;
        a.position.x = (a.position.x - nx * push).clamp(60.0, kWorldWidth - 60);
        a.position.y = (a.position.y - ny * push * 0.5).clamp(
          100.0,
          kWorldHeight - 40,
        );
        b.position.x = (b.position.x + nx * push).clamp(60.0, kWorldWidth - 60);
        b.position.y = (b.position.y + ny * push * 0.5).clamp(
          100.0,
          kWorldHeight - 40,
        );
        resolveFeetCollision(
          position: a.position,
          previous: a.position,
          solids: walkerSolidsNow,
          body: walkerBody,
        );
        resolveFeetCollision(
          position: b.position,
          previous: b.position,
          solids: walkerSolidsNow,
          body: walkerBody,
        );
      }
    }
    // Public-life actions: wave at passing traffic, shake hands with a
    // neighbour, check a phone, stretch, look around or talk to themselves.
    _updatePedestrianActions(dt);
    // Vehicle impacts on townspeople (rare now that drivers yield and
    // walkers wait at the curb). A knocked-down walker tumbles for a moment,
    // then gets back up on the nearest sidewalk (handled above).
    for (final walker in pedestrians) {
      if (walker.isHit || walker.isHidden || walker.isSitting) continue;
      final hit = movingVehicleOverlapping(
        walkerBody.rectAt(walker.position),
        skipRouted: true,
      );
      if (hit != null) walker.takeHit(hit.dir.toDouble());
    }
  }

  /// Picks the next thing a townsperson does: wander, sit on a nearby bench,
  /// or step into a nearby building.
  void _assignTask(
    Pedestrian walker,
    List<Rect> bands, {
    bool allowCross = true,
  }) {
    // Nobody picks a bench in the rain: walkers with umbrellas head for a
    // shop, a café or the next stretch of pavement instead.
    if (rainAmount < 0.45 && random.nextDouble() < 0.07) {
      StreetProp? bestBench;
      var best = 520.0;
      for (final prop in streetProps) {
        if (prop.decoration.kind != 'bench') continue;
        final bx = prop.decoration.x;
        final by = prop.decoration.y + 24;
        final d =
            (bx - walker.position.x).abs() + (by - walker.position.y).abs();
        if (d > best) continue;
        final taken = pedestrians.any(
          (o) =>
              !identical(o, walker) &&
              (o.isSitting || o.isHeadingToSeat) &&
              (o.target.x - bx).abs() < 12 &&
              (o.target.y - by).abs() < 12,
        );
        if (taken) continue;
        best = d;
        bestBench = prop;
      }
      if (bestBench != null) {
        walker.goSitAt(
          Vector2(bestBench.decoration.x, bestBench.decoration.y + 24),
          facingX: random.nextBool() ? 1 : -1,
        );
        return;
      }
    }
    if (random.nextDouble() < 0.13) {
      BuildingBlock? bestBuilding;
      var best = 620.0;
      for (final b in buildings) {
        // The player's own house is private; townspeople visit the public
        // shops, cafés, offices and other accessible places.
        if (b.location.id == 'home') continue;
        if (occupantsOf(b.location.id).length >= 3) continue;
        final door =
            b.doorPosition +
            Vector2(b.location.doorOutX * 56, b.location.doorOutY * 56);
        final d =
            (door.x - walker.position.x).abs() +
            (door.y - walker.position.y).abs();
        if (d < best && _walkerPathClear(walker.position, door)) {
          best = d;
          bestBuilding = b;
        }
      }
      if (bestBuilding != null) {
        final door =
            bestBuilding.doorPosition +
            Vector2(
              bestBuilding.location.doorOutX * 56,
              bestBuilding.location.doorOutY * 56,
            );
        walker.goEnterBuilding(door, buildingId: bestBuilding.location.id);
        return;
      }
    }
    _pickWalkerTarget(walker, bands, allowCross: allowCross);
  }

  /// Sends [walker] to a new safe spot. Retries with clear straight-line
  /// routes so walkers do not grind into lamps, trees or benches on the way.
  void _pickWalkerTarget(
    Pedestrian walker,
    List<Rect> bands, {
    bool allowCross = true,
  }) {
    for (var attempt = 0; attempt < 6; attempt++) {
      walker.pickTarget(
        bands,
        allowCross: allowCross && attempt == 0,
        isFree: (p) => !_overlapsSolid(p) && !_onRoadAt(p.x, p.y),
      );
      if (_walkerPathClear(walker.position, walker.target)) break;
    }
  }

  /// True when the straight line from [from] to [to] stays clear of every
  /// static solid on the ground.
  bool _walkerPathClear(Vector2 from, Vector2 to) {
    final delta = to - from;
    final len = delta.length;
    if (len < 1) return true;
    final steps = max(1, (len / 18).ceil());
    for (var i = 1; i <= steps; i++) {
      final p = from + delta * (i / steps);
      if (_overlapsSolid(p)) return false;
    }
    return true;
  }

  bool _onRoadAt(double x, double y) {
    for (final top in kHighwayTops) {
      if (y > top - 2 && y < top + kHighwayHeight + 2) return true;
    }
    for (final left in kVerticalStreetLefts) {
      if (x > left - 2 && x < left + kCrossStreetWidth + 2) return true;
    }
    if (isOnRingAsphalt(x, y, margin: 2)) return true;
    return false;
  }

  /// True when a walker must hold still this frame: the ground they are
  /// about to step on is inside (or will be crossed by) a moving vehicle.
  /// Walkers approaching a road wait on the curb until the whole crossing
  /// window is clear; walkers already on the road keep going unless a
  /// vehicle is about to reach the spot right in front of them.
  bool _shouldWaitForTraffic(Pedestrian walker) {
    final pos = walker.position;
    final to = walker.target - pos;
    final len = to.length;
    if (len < 4) return false;
    final dir = to / len;
    final speed = walker.currentSpeed;
    final onRoad = _onRoadAt(pos.x, pos.y);
    final approaching = !onRoad && _roadAhead(pos, dir, speed);
    final horizon = approaching ? 2.0 : 0.7;
    final look = min(len, speed * horizon);
    final end = pos + dir * look;
    const bodyHalf = 15.0;
    final path = Rect.fromLTRB(
      min(pos.x, end.x) - bodyHalf,
      min(pos.y, end.y) - bodyHalf,
      max(pos.x, end.x) + bodyHalf,
      max(pos.y, end.y) + bodyHalf,
    );
    final nextFeet = const FeetBody(
      halfWidth: 15,
      halfHeight: 15,
    ).rectAt(pos + dir * min(len, max(1.0, speed / 30)));
    for (final v in [...vehicles, ...crossVehicles]) {
      final rect = v.toRect();
      if (v.speed < 4) {
        // A standing vehicle is yielding or stuck: keep crossing in front
        // of it, but never step into its body from the side.
        if (nextFeet.overlaps(rect)) return true;
        continue;
      }
      // Swept box of the vehicle over the same time window.
      final future = rect.shift(
        Offset(v.travelX * v.speed * horizon, v.travelY * v.speed * horizon),
      );
      final swept = rect.expandToInclude(future).inflate(10);
      if (path.overlaps(swept)) return true;
    }
    return false;
  }

  /// True when a standing vehicle overlaps the walker's feet, so the
  /// walker is waiting on a vehicle that is itself waiting.
  bool _stoppedVehicleBeside(Pedestrian walker) {
    final feet = const FeetBody(
      halfWidth: 15,
      halfHeight: 15,
    ).rectAt(walker.position).inflate(10);
    for (final v in [...vehicles, ...crossVehicles]) {
      if (v.speed >= 4) continue;
      if (feet.overlaps(v.toRect())) return true;
    }
    return false;
  }

  /// True when the next stretch of the walker's path touches a road edge.
  bool _roadAhead(Vector2 pos, Vector2 dir, double speed) {
    final reach = max(60.0, speed * 0.9);
    for (var d = 8.0; d <= reach; d += 12) {
      if (_onRoadAt(pos.x + dir.x * d, pos.y + dir.y * d)) return true;
    }
    return false;
  }

  /// Gives townspeople small public actions so the streets feel alive:
  /// waving at passing vehicles, shaking hands with a nearby person, and
  /// occasionally checking a phone, stretching or looking around.
  void _updatePedestrianActions(double dt) {
    for (final walker in pedestrians) {
      if (walker.isHit || !walker.canAct) continue;
      VehicleComponent? nearVehicle;
      for (final v in vehicles) {
        if (v.speed < 24) continue;
        final dx = (v.position.x - walker.position.x).abs();
        final dy = (v.position.y - walker.position.y).abs();
        if (dx < 230 && dy < 110) {
          nearVehicle = v;
          break;
        }
      }
      if (nearVehicle != null && random.nextDouble() < dt * 0.9) {
        final dx = nearVehicle.position.x - walker.position.x;
        walker.startAction(
          PedestrianAction.wave,
          facingX: dx >= 0 ? 1 : -1,
          duration: 1.5,
        );
        continue;
      }
      if (random.nextDouble() < dt * 0.075) {
        final pick = random.nextInt(5);
        if (pick == 4) {
          const lines = [
            'Nice day today.',
            'Where did I park?',
            'I could go for a coffee.',
            'What a breeze!',
            'Almost lunchtime...',
            'Did I lock the door?',
            'These shoes are new.',
          ];
          walker.startTalking(
            lines[random.nextInt(lines.length)],
            duration: 2.0 + random.nextDouble() * 1.2,
          );
          continue;
        }
        final action = switch (pick) {
          0 => PedestrianAction.phone,
          1 => PedestrianAction.stretch,
          2 => PedestrianAction.wave,
          _ => PedestrianAction.lookAround,
        };
        walker.startAction(
          action,
          facingX: walker.lookFacing,
          duration: 1.4 + random.nextDouble() * 0.8,
        );
      }
    }
    // Handshake between two nearby walkers who are both free.
    for (var i = 0; i < pedestrians.length; i++) {
      final a = pedestrians[i];
      if (a.isHit || !a.canAct) continue;
      for (var j = i + 1; j < pedestrians.length; j++) {
        final b = pedestrians[j];
        if (b.isHit || !b.canAct) continue;
        final dx = (a.position.x - b.position.x).abs();
        final dy = (a.position.y - b.position.y).abs();
        if (dx + dy > 110) continue;
        if (random.nextDouble() > dt * 0.8) continue;
        a.startAction(
          PedestrianAction.handshake,
          facingX: b.position.x >= a.position.x ? 1 : -1,
          duration: 1.8,
        );
        b.startAction(
          PedestrianAction.handshake,
          facingX: a.position.x >= b.position.x ? 1 : -1,
          duration: 1.8,
        );
        break;
      }
    }
  }

  /// Nearest pavement point to [near] that is not inside a static solid.
  Vector2 _safeWalkPoint(Vector2 near) {
    Rect? bestBand;
    var best = double.infinity;
    for (final band in _walkBands) {
      final nx = near.x.clamp(band.left, band.right).toDouble();
      final ny = near.y.clamp(band.top, band.bottom).toDouble();
      final d = (nx - near.x).abs() + (ny - near.y).abs();
      if (d < best) {
        best = d;
        bestBand = band;
      }
    }
    if (bestBand == null) {
      return Vector2(
        near.x.clamp(60.0, kWorldWidth - 60),
        near.y.clamp(100.0, kWorldHeight - 40),
      );
    }
    for (var i = 0; i < 24; i++) {
      final p = Vector2(
        bestBand.left + random.nextDouble() * bestBand.width,
        bestBand.top + random.nextDouble() * bestBand.height,
      );
      if (!_overlapsSolid(p)) return p;
    }
    return Vector2(bestBand.center.dx, bestBand.center.dy);
  }

  /// Opens/closes the entrance gates as the player walks up to them. A gate
  /// also swings open for a townsperson walking up to that building's door,
  /// so visitors pass through an open gate instead of a closed one.
  void updateEntranceGates(double dt, Vector2? playerPosition) {
    const reach = EntranceGate.openRadius + 46;
    final playerX = playerPosition?.x ?? 1e9;
    final playerY = playerPosition?.y ?? 1e9;
    for (var i = 0; i < gates.length; i++) {
      final gate = gates[i];
      final id = buildings[i].location.id;
      var walkerNear = false;
      for (final p in pedestrians) {
        if (p.targetBuildingId != id) continue;
        final dx = p.position.x - gate.doorX;
        final dy = p.position.y - gate.gateY;
        if (dx * dx + dy * dy <= reach * reach) {
          walkerNear = true;
          break;
        }
      }
      gate.updateState(dt, playerX, playerY, walkerNear: walkerNear);
    }
  }

  /// Where the player should stand after leaving [locationId], just in front
  /// of that building's door.
  Vector2 doorSpawn(String locationId) {
    for (final b in buildings) {
      if (b.location.id == locationId) {
        final loc = b.location;
        return b.doorPosition + Vector2(loc.doorOutX * 56, loc.doorOutY * 56);
      }
    }
    return Vector2(kWorldWidth / 2, kWorldHeight / 2);
  }

  BuildingBlock? buildingById(String locationId) {
    for (final b in buildings) {
      if (b.location.id == locationId) return b;
    }
    return null;
  }

  // --- Public transportation ------------------------------------------------

  /// Closest road coordinate (x on a highway) that is a safe place to stop:
  /// outside every junction box, with room for the vehicle beside the kerb.
  double safeHighwayStopX(double x) {
    var sx = x.clamp(100.0, kWorldWidth - 60.0).toDouble();
    for (var pass = 0; pass < 2; pass++) {
      for (final left in kVerticalStreetLefts) {
        final lo = left - 130;
        final hi = left + kCrossStreetWidth + 130;
        if (sx > lo && sx < hi) {
          sx = sx < (lo + hi) / 2 ? lo : hi;
        }
      }
    }
    return sx.clamp(100.0, kWorldWidth - 60.0).toDouble();
  }

  /// Closest road coordinate (y on a north-south street) that is a safe place
  /// to stop: clear of every highway junction.
  double safeCrossStopY(double y) {
    var sy = y.clamp(110.0, kWorldHeight - 40.0).toDouble();
    for (var pass = 0; pass < 2; pass++) {
      for (final top in kHighwayTops) {
        final lo = top - 130;
        final hi = top + kHighwayHeight + 130;
        if (sy > lo && sy < hi) {
          sy = sy < (lo + hi) / 2 ? lo : hi;
        }
      }
    }
    return sy.clamp(110.0, kWorldHeight - 40.0).toDouble();
  }

  /// Next safe roadside stop ahead of a cruising vehicle that is not on a
  /// booked route. Used when a passenger asks to stop early.
  double safeRideStopAhead(VehicleComponent v) {
    final isCross = v is CrossStreetVehicle;
    final from = v.transitPos;
    final dir = v.dir;
    double snap(double coord) =>
        isCross ? _nextCrossStop(coord, dir) : _nextHighwayStop(coord, dir);
    var target = snap(from + dir * 140);
    var guard = 0;
    while ((target - from) * dir < 4 && guard++ < 16) {
      target = snap(target + dir * 90);
    }
    return target;
  }

  /// World point on [v]'s lane at road coordinate [along].
  Vector2 vehicleLanePoint(VehicleComponent v, double along) {
    if (v is RingVehicle) {
      final p = ringLanePoint(v.lane, along);
      return Vector2(p.dx, p.dy);
    }
    if (v is CrossStreetVehicle) {
      return Vector2(crossLaneCenterX(v.streetLeft, v.dir), along);
    }
    return Vector2(along, laneCenterY(v.highwayTop, v.dir));
  }

  /// Kerb point on the ring sidewalk beside ring lane [lane] at [along].
  Vector2 _ringKerbPoint(int lane, double along) {
    final kerbRadius = lane == 0
        ? kRingInnerRadius - 14
        : kRingOuterRadius + 14;
    final p = ringPointAt(kerbRadius, along);
    return Vector2(p.dx, p.dy);
  }

  /// Kerb-side point next to [v] where the player walks to board or leaves.
  ///
  /// Uses the vehicle's actual direction of travel and body width, so it
  /// works for every road type and for a routed vehicle on a new road. When
  /// [atAlong] is given, the point is beside the planned stop coordinate
  /// instead of the vehicle's current position, so a hailing passenger can
  /// start walking to the kerb while the vehicle is still braking in.
  Vector2 boardingPointFor(VehicleComponent v, {double? atAlong}) {
    final tx = v.travelX;
    final ty = v.travelY;
    // Left of travel in screen coordinates (x east, y south).
    final lx = ty;
    final ly = -tx;
    final vertical = ty.abs() > tx.abs();
    final halfWidth = (vertical ? v.size.x : v.size.y) / 2;
    if (v is RingVehicle) {
      // At a ring stop the door opens onto the ring sidewalk beside the lane.
      if (atAlong != null) return _ringKerbPoint(v.lane, atAlong);
      if (v.transportRoute == null) return _ringKerbPoint(v.lane, v.along);
    }
    // Any vehicle that stands on a ring lane opens its door onto the ring
    // sidewalk beside that lane, not into the other lane.
    if (atAlong == null) {
      final radius = centerDistance(v.position.x, v.position.y);
      if (radius > kRingInnerRadius - 30 && radius < kRingOuterRadius + 30) {
        final lane =
            (radius - kRingLaneRadii[0]).abs() <=
                (radius - kRingLaneRadii[1]).abs()
            ? 0
            : 1;
        return _ringKerbPoint(lane, ringAlongAt(v.position.x, v.position.y));
      }
    }
    final base = atAlong == null ? v.position : vehicleLanePoint(v, atAlong);
    return Vector2(
      base.x + lx * (halfWidth + 24),
      base.y + ly * (halfWidth + 24),
    );
  }

  /// Finds the nearest eligible passenger vehicle approaching [from] on the
  /// road beside the player. Private cars, trucks, tractors and emergency
  /// vehicles are never returned.
  VehicleComponent? findHailableVehicle(Vector2 from) {
    VehicleComponent? best;
    var bestAhead = 560.0;
    for (final v in [...vehicles, ...crossVehicles]) {
      if (v is RingVehicle && v.onTour) continue;
      if (!v.isPassengerVehicle) continue;
      if (v.isRouted ||
          v.transportActive ||
          v.transportHolding ||
          v.transportStopAt != null) {
        continue;
      }
      double ahead;
      double lateral;
      if (v is RingVehicle) {
        lateral = (centerDistance(from.x, from.y) - v.laneRadius).abs();
        final playerAlong = ringAlongAt(from.x, from.y);
        ahead = ringForwardDistance(v.along, playerAlong) / v.alongPerWorld;
      } else if (v is CrossStreetVehicle) {
        lateral = (from.x - crossLaneCenterX(v.streetLeft, v.dir)).abs();
        ahead = (from.y - v.position.y) * v.dir;
      } else {
        lateral = (from.y - laneCenterY(v.highwayTop, v.dir)).abs();
        ahead = (from.x - v.position.x) * v.dir;
      }
      // Only the lane beside the player's kerb (two lanes are 100 apart).
      if (lateral > 120) continue;
      if (ahead < 26 || ahead > 560) continue;
      if (ahead < bestAhead) {
        bestAhead = ahead;
        best = v;
      }
    }
    return best;
  }

  /// True when a passenger vehicle is approaching the player's roadside.
  bool hasHailableVehicle(Vector2 from) => findHailableVehicle(from) != null;

  /// Moves a highway stop coordinate past any junction zone that contains it,
  /// continuing in [dir]. Unlike [safeHighwayStopX] it does not clamp to the
  /// world edges: the vehicle can wrap to a stop one loop ahead.
  double _nextHighwayStop(double x, int dir) {
    var sx = x;
    for (var pass = 0; pass < 8; pass++) {
      var moved = false;
      for (final left in kVerticalStreetLefts) {
        final lo = left - 130;
        final hi = left + kCrossStreetWidth + 130;
        if (sx > lo && sx < hi) {
          sx = dir > 0 ? hi : lo;
          moved = true;
        }
      }
      if (!moved) break;
    }
    return sx;
  }

  /// Same as [_nextHighwayStop] for a north-south street stop coordinate.
  double _nextCrossStop(double y, int dir) {
    var sy = y;
    for (var pass = 0; pass < 8; pass++) {
      var moved = false;
      for (final top in kHighwayTops) {
        final lo = top - 130;
        final hi = top + kHighwayHeight + 130;
        if (sy > lo && sy < hi) {
          sy = dir > 0 ? hi : lo;
          moved = true;
        }
      }
      if (!moved) break;
    }
    return sy;
  }

  /// Player hailed: the nearest approaching passenger vehicle recognizes the
  /// gesture and starts braking for a safe roadside pickup near [from].
  VehicleComponent? beginHail(Vector2 from) {
    final v = findHailableVehicle(from);
    if (v == null) return null;
    if (v is RingVehicle) {
      // The ring vehicle stops on its lane beside the player. A stopped
      // vehicle already at the player's side boards right there.
      final playerAlong = ringAlongAt(from.x, from.y);
      final aheadWorld =
          ringForwardDistance(v.along, playerAlong) / v.alongPerWorld;
      final alreadyStopped =
          v.speed <= 2.0 && aheadWorld >= 0 && aheadWorld <= 360;
      v
        ..transportStopAt = alreadyStopped ? v.along : playerAlong
        ..transportActive = !alreadyStopped
        ..transportHolding = alreadyStopped
        ..doorRequested = false;
      return v;
    }
    final isCross = v is CrossStreetVehicle;
    double stopAlong;
    if (isCross) {
      stopAlong = safeCrossStopY(from.y);
    } else {
      stopAlong = safeHighwayStopX(from.x);
      // A player standing on the zebra crossing would hold every highway
      // vehicle at the stop line, so pick the kerb before that junction.
      if (from.x > kCrossStreetLeft - 12 &&
          from.x < kCrossStreetRight + 12 &&
          (from.y - laneCenterY(v.highwayTop, v.dir)).abs() < 150) {
        stopAlong = v.dir > 0
            ? kCrossStreetLeft - 130
            : kCrossStreetRight + 130;
      }
    }
    // A passenger vehicle already stopped beside the waiting player (for
    // example at a red light) holds right where it stands. Otherwise the
    // stop moves past the junction and the player waits for the signal to
    // change before the vehicle drives back to the stop.
    final fromAlong = isCross ? from.y : from.x;
    final alongGap = (fromAlong - v.transitPos) * v.dir;
    final alreadyStopped = v.speed <= 2.0 && alongGap >= 0 && alongGap <= 360;
    if (alreadyStopped) {
      stopAlong = v.transitPos;
    } else {
      // The stop must stay clearly ahead of the approaching vehicle. If the
      // nearest safe stop is behind it, take the next safe stop ahead. A stop
      // past the world edge is allowed: the vehicle's wrap logic brings the
      // stop around with it instead of losing the pickup behind it.
      var guard = 0;
      while ((stopAlong - v.transitPos) * v.dir < 4 && guard++ < 16) {
        final next = stopAlong + v.dir * 90;
        stopAlong = isCross
            ? _nextCrossStop(next, v.dir)
            : _nextHighwayStop(next, v.dir);
      }
    }
    v
      ..transportStopAt = stopAlong
      ..transportActive = !alreadyStopped
      ..transportHolding = alreadyStopped
      ..doorRequested = false;
    return v;
  }

  /// Frees a vehicle from passenger service so it returns to its normal
  /// route. The door closes and the next frames roll it onward.
  void releaseTransportVehicle(VehicleComponent v) {
    final route = v.transportRoute;
    final earlyLane = v.earlyStopLane;
    v
      ..transportStopAt = null
      ..transportActive = false
      ..transportHolding = false
      ..doorRequested = false
      ..earlyStopLane = null;
    final centerRadius = centerDistance(v.position.x, v.position.y);
    if (v is RingVehicle) {
      if (centerRadius < kRingInnerRadius) {
        // Parked at the fountain drive: turn around and drive onto the ring.
        final back = planRingReturnFromFountain(
          from: v.position.clone(),
          ringLane: v.lane,
        );
        if (back != null) {
          v.startResumeRoute(back);
          return;
        }
      } else if (centerRadius > kRingOuterSidewalkRadius + 30) {
        // Parked on a town road: drive back to the ring through a connector.
        final fromLane = earlyLane ?? route?.endLane;
        if (fromLane != null) {
          final back = planRouteToRing(
            startLane: fromLane,
            startAlong: normaliseLaneCoord(
              fromLane,
              fromLane.alongOf(v.position),
            ),
            ringLane: v.lane,
          );
          if (back != null) {
            v.startResumeRoute(back);
            return;
          }
        }
      }
      // Stopped at its own ring stop or already beside the ring.
      v.resumeOnRing(ringAlongAt(v.position.x, v.position.y));
      return;
    }
    if (route == null) return;
    if (centerRadius < kRingInnerRadius) {
      // Parked at the fountain drive: turn around and drive back to the grid.
      final back = _fountainExitRouteFor(v);
      if (back != null) {
        v.startResumeRoute(back);
        return;
      }
    }
    // Stopped early on a ring lane: leave the ring through a connector and
    // join a town lane this vehicle can cruise normally.
    if (centerRadius <= kRingOuterRadius + 40) {
      final back = _ringExitRouteFor(v, v.position);
      if (back != null) {
        v.startResumeRoute(back);
        return;
      }
    }
    final endLane = earlyLane ?? route.endLane;
    final compatible = v is CrossStreetVehicle
        ? endLane.vertical
        : !endLane.vertical;
    if (compatible) {
      // The ride ended on a lane this vehicle can cruise normally.
      v.resumeOnLane(endLane);
      return;
    }
    // The ride ended on another road type: steer back to the nearest lane
    // this vehicle class uses, then resume normal traffic when it arrives.
    final returnRoute = _returnRouteFor(v, endLane, v.position);
    if (returnRoute != null) {
      v.startResumeRoute(returnRoute);
      return;
    }
    final fallback = _fallbackLaneFor(v);
    if (fallback != null) {
      v.resumeOnLane(fallback);
    }
  }

  /// Route that drives a vehicle parked at the fountain drive back to the
  /// town roads. Highway vehicles drive straight out onto the south highway;
  /// street vehicles first reach that highway and then steer to their own
  /// street. Each route ends well clear of a junction so the vehicle resumes
  /// normal traffic on a straight stretch of road.
  VehicleRoute? _fountainExitRouteFor(VehicleComponent v) {
    final from = v.position.clone();
    if (v is CrossStreetVehicle) {
      VehicleRoute? best;
      final goalAlong = safeCrossStopY(kFountainY + 520);
      for (var s = 0; s < kVerticalStreetLefts.length; s++) {
        for (final dir in const [1, -1]) {
          final goal = RoadLane(true, s, dir);
          final r = planFountainExitRoute(
            from: from,
            goalLane: goal,
            goalAlong: goalAlong,
          );
          if (r != null && (best == null || r.distance < best.distance)) {
            best = r;
          }
        }
      }
      return best;
    }
    return planFountainExitRoute(
      from: from,
      goalLane: const RoadLane(false, 2, 1),
      goalAlong: _clearHighwayGoal(),
    );
  }

  /// Straight road spot on highway 2, east of the ring, where a vehicle can
  /// resume normal driving after it leaves the ring. It is clear of every
  /// junction box.
  double _clearHighwayGoal() => safeHighwayStopX(kFountainX + 520);

  /// Route that leads a vehicle stopped on a ring lane back to a town lane
  /// of its own road class, leaving the ring through a connector.
  VehicleRoute? _ringExitRouteFor(VehicleComponent v, Vector2 position) {
    final radius = centerDistance(position.x, position.y);
    final ringLane =
        (radius - kRingLaneRadii[0]).abs() <= (radius - kRingLaneRadii[1]).abs()
        ? 0
        : 1;
    final along = ringAlongAt(position.x, position.y);
    if (v is CrossStreetVehicle) {
      var best = 0;
      var bestDist = double.infinity;
      for (var s = 0; s < kVerticalStreetLefts.length; s++) {
        final d =
            (position.x - (kVerticalStreetLefts[s] + kCrossStreetWidth / 2))
                .abs();
        if (d < bestDist) {
          bestDist = d;
          best = s;
        }
      }
      return planRouteFromRing(
        ringLane: ringLane,
        startAlong: along,
        goalLane: RoadLane(true, best, 1),
        goalAlong: safeCrossStopY(kFountainY + 520),
      );
    }
    return planRouteFromRing(
      ringLane: ringLane,
      startAlong: along,
      goalLane: const RoadLane(false, 2, 1),
      goalAlong: _clearHighwayGoal(),
    );
  }

  /// Ring traffic leaves the circular highway now and then for a short drive
  /// on the connected town roads, then comes back to its ring lane. This
  /// keeps ring traffic looking natural instead of circling forever.
  void _updateRingExcursions(double dt) {
    for (final v in vehicles) {
      if (v is! RingVehicle || v.onTour) continue;
      final wait = (_ringExcursionWait[v] ?? _ringExcursionDelay(v)) - dt;
      if (wait > 0) {
        _ringExcursionWait[v] = wait;
        continue;
      }
      if (v.isRouted ||
          v.transportHolding ||
          v.transportActive ||
          v.transportStopAt != null) {
        _ringExcursionWait[v] = 1.0;
        continue;
      }
      // Never drive off while a waiting player can still hail this vehicle.
      final p = playerPosition;
      if (p != null) {
        final r = centerDistance(p.x, p.y);
        if ((r - v.laneRadius).abs() <= 120) {
          final ahead =
              ringForwardDistance(v.along, ringAlongAt(p.x, p.y)) /
              v.alongPerWorld;
          if (ahead >= 0 && ahead <= 700) {
            _ringExcursionWait[v] = 2.0;
            continue;
          }
        }
      }
      final route = _planRingExcursion(v);
      if (route == null) {
        _ringExcursionWait[v] = 2.0;
        continue;
      }
      v.startResumeRoute(route);
      _ringExcursionWait[v] = v.isPassengerVehicle
          ? 42.0 + random.nextDouble() * 40.0
          : 16.0 + random.nextDouble() * 24.0;
    }
  }

  /// First wait before a ring vehicle leaves the ring. Passenger vehicles
  /// wait longer so a ride can still be hailed on the ring most of the time.
  double _ringExcursionDelay(RingVehicle v) =>
      (v.isPassengerVehicle ? 28.0 : 8.0) + random.nextDouble() * 20.0;

  /// Route for one ring excursion: a random lane on the town's outer roads
  /// and a point on it far from the ring, so the vehicle leaves the ring,
  /// crosses town and comes back through another connector.
  VehicleRoute? _planRingExcursion(RingVehicle v) {
    for (var attempt = 0; attempt < 6; attempt++) {
      final RoadLane lane;
      double along;
      if (random.nextBool()) {
        final h = random.nextInt(kHighwayTops.length);
        final dir = random.nextBool() ? 1 : -1;
        lane = RoadLane(false, h, dir);
        along = safeHighwayStopX(
          600.0 + random.nextDouble() * (kWorldWidth - 1200.0),
        );
      } else {
        final s = random.nextInt(kVerticalStreetLefts.length);
        final dir = random.nextBool() ? 1 : -1;
        lane = RoadLane(true, s, dir);
        along = safeCrossStopY(
          700.0 + random.nextDouble() * (kWorldHeight - 1400.0),
        );
      }
      final route = planRingExcursionRoute(
        ringLane: v.lane,
        startAlong: v.along,
        roadLane: lane,
        roadAlong: along,
      );
      // Keep an excursion a short outing, not a second lap of the whole town.
      if (route != null && route.distance > 600 && route.distance < 2800) {
        return route;
      }
    }
    return null;
  }

  VehicleRoute? _returnRouteFor(
    VehicleComponent v,
    RoadLane fromLane,
    Vector2 position,
  ) {
    final startAlong = fromLane.alongOf(position);
    VehicleRoute? best;
    if (v is CrossStreetVehicle) {
      // A cross-street vehicle belongs on a north-south street.
      for (var s = 0; s < kVerticalStreetLefts.length; s++) {
        for (final dir in const [1, -1]) {
          final goal = RoadLane(true, s, dir);
          final goalAlong = fromLane.laneCoord;
          final r = planRoadRoute(
            startLane: fromLane,
            startAlong: startAlong,
            goalLane: goal,
            goalAlong: goalAlong,
          );
          if (r != null && (best == null || r.distance < best.distance)) {
            best = r;
          }
        }
      }
    } else {
      // A highway vehicle belongs on an east-west highway.
      for (var h = 0; h < kHighwayTops.length; h++) {
        for (final dir in const [1, -1]) {
          final goal = RoadLane(false, h, dir);
          final goalAlong = fromLane.laneCoord;
          final r = planRoadRoute(
            startLane: fromLane,
            startAlong: startAlong,
            goalLane: goal,
            goalAlong: goalAlong,
          );
          if (r != null && (best == null || r.distance < best.distance)) {
            best = r;
          }
        }
      }
    }
    return best;
  }

  RoadLane? _fallbackLaneFor(VehicleComponent v) {
    if (v is CrossStreetVehicle) {
      var bestStreet = 0;
      var bestDist = double.infinity;
      for (var s = 0; s < kVerticalStreetLefts.length; s++) {
        final d =
            (v.position.x - (kVerticalStreetLefts[s] + kCrossStreetWidth / 2))
                .abs();
        if (d < bestDist) {
          bestDist = d;
          bestStreet = s;
        }
      }
      final dir = v.dir >= 0 ? 1 : -1;
      return RoadLane(true, bestStreet, dir);
    }
    var bestHighway = 0;
    var bestDist = double.infinity;
    for (var h = 0; h < kHighwayTops.length; h++) {
      final d = (v.position.y - (kHighwayTops[h] + kHighwayHeight / 2)).abs();
      if (d < bestDist) {
        bestDist = d;
        bestHighway = h;
      }
    }
    final dir = v.dir >= 0 ? 1 : -1;
    return RoadLane(false, bestHighway, dir);
  }

  /// Road lanes that traffic can use, both directions on every highway and
  /// north-south street.
  List<RoadLane> _allRoadLanes() {
    final lanes = <RoadLane>[];
    for (var h = 0; h < kHighwayTops.length; h++) {
      lanes.add(RoadLane(false, h, 1));
      lanes.add(RoadLane(false, h, -1));
    }
    for (var s = 0; s < kVerticalStreetLefts.length; s++) {
      lanes.add(RoadLane(true, s, 1));
      lanes.add(RoadLane(true, s, -1));
    }
    return lanes;
  }

  /// Nearest safe roadside stop to [near] on any road lane.
  ({RoadLane lane, double along})? nearestRoadStop(Vector2 near) {
    ({RoadLane lane, double along})? best;
    var bestDist = double.infinity;
    final sx = safeHighwayStopX(near.x);
    final sy = safeCrossStopY(near.y);
    for (final lane in _allRoadLanes()) {
      final along = lane.vertical ? sy : sx;
      final d = lane.pointAt(along).distanceTo(near);
      if (d < bestDist) {
        bestDist = d;
        best = (lane: lane, along: along);
      }
    }
    return best;
  }

  /// Plans a drive from some distance away to [goalLane] at [goalAlong],
  /// preferring a route about 650 units long so the ambulance is seen coming.
  VehicleRoute? _planAmbulanceApproach(RoadLane goalLane, double goalAlong) {
    VehicleRoute? best;
    var bestScore = double.infinity;
    const target = 650.0;
    void consider(RoadLane startLane, double startAlong) {
      if (startAlong < 20 || startAlong > startLane.length - 20) return;
      final r = planRoadRoute(
        startLane: startLane,
        startAlong: startAlong,
        goalLane: goalLane,
        goalAlong: goalAlong,
      );
      if (r == null || r.distance < 120) return;
      final score =
          (r.distance - target).abs() + (r.distance > 1500 ? 1000 : 0);
      if (score < bestScore) {
        bestScore = score;
        best = r;
      }
    }

    // Prefer the same lane, coming up the road from behind the stop.
    for (final back in const [650.0, 480.0, 820.0, 340.0, 950.0]) {
      consider(goalLane, goalAlong - goalLane.dir * back);
    }
    if (best == null) {
      // The stop is close to a world edge: come in from another road.
      for (final lane in _allRoadLanes()) {
        for (final f in const [0.2, 0.5, 0.8]) {
          consider(lane, lane.length * f);
        }
      }
    }
    return best;
  }

  /// Sends a real ambulance vehicle to the roadside stop nearest [near].
  /// The vehicle drives there on the road network and stops with its door
  /// open. Returns null when no route can be planned.
  ({VehicleComponent vehicle, RoadLane lane, double along})?
  dispatchEmergencyAmbulance(Vector2 near, {double cruiseSpeed = 200}) {
    final pickup = nearestRoadStop(near);
    if (pickup == null) return null;
    final lane = pickup.lane;
    final route = _planAmbulanceApproach(lane, pickup.along);
    if (route == null) return null;
    final vertical = lane.vertical;
    final vehicle = VehicleComponent(
      host: this,
      kind: VehicleKind.ambulance,
      highwayTop: vertical ? kHighwayTops.first : kHighwayTops[lane.roadIndex],
      junction: vertical ? 0 : lane.roadIndex,
      dir: lane.dir,
      spawn: route.startPoint,
      cruiseSpeed: cruiseSpeed,
      color: const Color(0xFFF4F1EC),
    );
    vehicles.add(vehicle);
    add(vehicle);
    _playerSolids.add(vehicle);
    vehicle.startTransportRoute(route);
    vehicle.doorRequested = true;
    return (vehicle: vehicle, lane: lane, along: pickup.along);
  }

  /// Plans the emergency drive from [fromLane] at [fromAlong] to the
  /// Hospital roadside stop, using the same stop rules as normal rides.
  RideDestination? planHospitalRide(RoadLane fromLane, double fromAlong) {
    LocationModel? loc;
    for (final b in buildings) {
      if (b.location.id == 'hospital') {
        loc = b.location;
        break;
      }
    }
    if (loc == null) return null;
    RideDestination? best;
    for (final stop in _roadStopsFor(loc)) {
      final r = planRoadRoute(
        startLane: fromLane,
        startAlong: fromAlong,
        goalLane: stop.lane,
        goalAlong: stop.stopCoordinate,
      );
      if (r == null || r.distance <= 0.01) continue;
      if (best == null || r.distance < best.distance) {
        best = RideDestination(
          id: loc.id,
          name: loc.name,
          stopAlong: stop.stopCoordinate,
          exitPoint: stop.exitPoint,
          distance: r.distance,
          route: r,
        );
      }
    }
    return best;
  }

  String _pickupNameFor(Vector2 point) {
    BuildingBlock? best;
    var bestDist = 460.0;
    for (final b in buildings) {
      final d = b.doorPosition.distanceTo(point);
      if (d < bestDist) {
        bestDist = d;
        best = b;
      }
    }
    return best == null
        ? 'Roadside stop'
        : 'Roadside near ${best.location.name}';
  }

  /// Road-side stops that serve [loc], based on the entrance facing and the
  /// existing road network. Future buildings automatically get stops from
  /// the same road geometry; nothing is a fixed list of destination ids.
  List<_RoadStop> _roadStopsFor(LocationModel loc) {
    final door = Vector2(loc.doorX, loc.doorY);
    final cx = loc.x + loc.w / 2;
    final cy = loc.y + loc.h / 2;
    final out = <_RoadStop>[];
    void consider(RoadLane lane, double stopCoord, Vector2 exit) {
      final clampedExit = Vector2(
        exit.x.clamp(50.0, kWorldWidth - 50).toDouble(),
        exit.y.clamp(80.0, kWorldHeight - 50).toDouble(),
      );
      final d = clampedExit.distanceTo(door);
      if (d <= 420) {
        out.add(_RoadStop(lane, stopCoord, clampedExit, d));
      }
    }

    if (loc.doorOnLeft) {
      // Entrance faces west onto a north-south street to its west. Heading
      // south (dir +1) puts the vehicle on the street's east kerb.
      for (var s = 0; s < kVerticalStreetLefts.length; s++) {
        final left = kVerticalStreetLefts[s];
        if (left + kCrossStreetWidth > loc.doorX) continue;
        final stopY = safeCrossStopY(cy);
        consider(
          RoadLane(true, s, 1),
          stopY,
          Vector2(left + kCrossStreetWidth + 18, stopY),
        );
      }
    } else {
      for (var h = 0; h < kHighwayTops.length; h++) {
        final top = kHighwayTops[h];
        final stopX = safeHighwayStopX(cx);
        if (loc.doorOnTop) {
          // Entrance faces north onto the highway above it. Heading west
          // (dir -1) puts the vehicle on the south kerb.
          if (top + kHighwayHeight > loc.doorY) continue;
          consider(
            RoadLane(false, h, -1),
            stopX,
            Vector2(stopX, top + kHighwayHeight + 44),
          );
        } else {
          // Entrance faces south onto the highway below it. Heading east
          // (dir +1) puts the vehicle on the north kerb.
          if (top < loc.doorY) continue;
          consider(RoadLane(false, h, 1), stopX, Vector2(stopX, top - 44));
        }
      }
    }

    if (out.isEmpty) {
      // Fallback for entrances that do not face a standard road: consider
      // every road side, still restricted to stops near the building.
      final stopX = safeHighwayStopX(cx);
      for (var h = 0; h < kHighwayTops.length; h++) {
        final top = kHighwayTops[h];
        consider(RoadLane(false, h, 1), stopX, Vector2(stopX, top - 44));
        consider(
          RoadLane(false, h, -1),
          stopX,
          Vector2(stopX, top + kHighwayHeight + 44),
        );
      }
      final stopY = safeCrossStopY(cy);
      for (var s = 0; s < kVerticalStreetLefts.length; s++) {
        final left = kVerticalStreetLefts[s];
        consider(
          RoadLane(true, s, 1),
          stopY,
          Vector2(left + kCrossStreetWidth + 18, stopY),
        );
        consider(RoadLane(true, s, -1), stopY, Vector2(left - 18, stopY));
      }
    }
    out.sort((a, b) => a.doorDistance.compareTo(b.doorDistance));
    return out;
  }

  /// Best route and stop for one ride destination, or null when no stop can
  /// be reached from the pickup point. [plan] builds the route to one stop.
  RideDestination? _planRideTo({
    required List<_RoadStop> stops,
    required String id,
    required String name,
    required VehicleRoute? Function(_RoadStop stop) plan,
  }) {
    RideDestination? best;
    for (final stop in stops) {
      final r = plan(stop);
      if (r == null || r.distance <= 0.01) continue;
      final distance = r.distance;
      if (best == null || distance < best.distance) {
        best = RideDestination(
          id: id,
          name: name,
          stopAlong: stop.stopCoordinate,
          exitPoint: stop.exitPoint,
          distance: distance,
          route: r,
        );
      }
    }
    return best;
  }

  /// Builds every destination in the town that can be reached from [v]'s
  /// pickup stop through the road network. Each place gets the shortest
  /// valid route, its distance, exit point and fare inputs. Places with no
  /// road access are still listed as unavailable so none are silently lost.
  RideOffer? buildRideOffer(VehicleComponent v) {
    final RoadLane? startLane;
    if (v is RingVehicle) {
      startLane = null;
    } else if (v is CrossStreetVehicle) {
      final idx = kVerticalStreetLefts.indexOf(v.streetLeft);
      if (idx < 0) return null;
      startLane = RoadLane(true, idx, v.dir);
    } else {
      final idx = kHighwayTops.indexOf(v.highwayTop);
      if (idx < 0) return null;
      startLane = RoadLane(false, idx, v.dir);
    }
    // While the vehicle is still rolling to the kerb, the pickup is already
    // the planned stop, so the sheet names the right spot from first frame.
    final pickupAlong = v is RingVehicle
        ? normaliseRingAlong(v.transportStopAt ?? v.along)
        : normaliseLaneCoord(startLane!, v.transportStopAt ?? v.transitPos);
    final pickup = vehicleLanePoint(v, pickupAlong);
    final dests = <RideDestination>[];
    for (final b in buildings) {
      final loc = b.location;
      final best = _planRideTo(
        stops: _roadStopsFor(loc),
        id: loc.id,
        name: loc.name,
        plan: (stop) {
          if (v is RingVehicle) {
            return planRouteFromRing(
              ringLane: v.lane,
              startAlong: pickupAlong,
              goalLane: stop.lane,
              goalAlong: stop.stopCoordinate,
            );
          }
          return planRoadRoute(
            startLane: startLane!,
            startAlong: pickupAlong,
            goalLane: stop.lane,
            goalAlong: stop.stopCoordinate,
          );
        },
      );
      if (best != null) {
        dests.add(best);
      } else {
        final exit = Vector2(
          loc.doorX.clamp(50.0, kWorldWidth - 50).toDouble(),
          loc.doorY.clamp(80.0, kWorldHeight - 50).toDouble(),
        );
        dests.add(
          RideDestination(
            id: loc.id,
            name: loc.name,
            stopAlong: 0,
            exitPoint: exit,
            distance: 0,
            reachable: false,
            unavailableReason: 'No road connection',
          ),
        );
      }
    }
    // The billboard fountain in the middle of the ring highway is a ride
    // destination for every passenger vehicle. The vehicle drives to the
    // fountain and stops inside the plaza, so the rider steps out beside the
    // basin.
    final fountain = v is RingVehicle
        ? planFountainRouteFromRing(ringLane: v.lane, startAlong: pickupAlong)
        : planFountainRouteFromGrid(
            startLane: startLane!,
            startAlong: pickupAlong,
          );
    if (fountain != null) {
      dests.add(
        RideDestination(
          id: kBillboardFountainId,
          name: kBillboardFountainName,
          stopAlong: 0,
          exitPoint: fountain.exitPoint,
          distance: fountain.route.distance,
          route: fountain.route,
        ),
      );
    }
    if (dests.isEmpty) return null;
    dests.sort((a, b) {
      if (a.reachable != b.reachable) return a.reachable ? -1 : 1;
      return a.distance.compareTo(b.distance);
    });
    return RideOffer(
      vehicleName: passengerVehicleName(v.kind),
      pickupName: _pickupNameFor(pickup),
      pickupPoint: pickup,
      destinations: dests,
    );
  }

  // --- TrafficHost ----------------------------------------------------------

  @override
  LightPhase phaseAtJunction(int index) => traffic.phaseAt(index);

  /// True while the player stands on junction [index]'s zebra crossing:
  /// approaching vehicles treat it as a red light and halt.
  @override
  bool crossingBlocked(int index) {
    final p = playerPosition;
    if (p == null || index < 0 || index >= kHighwayTops.length) return false;
    final top = kHighwayTops[index];
    return p.x > kCrossStreetLeft - 12 &&
        p.x < kCrossStreetRight + 12 &&
        p.y > top - 6 &&
        p.y < top + kHighwayHeight + 6;
  }

  /// Bumper-to-bumper gap to the nearest vehicle ahead in the same lane,
  /// or null when the road ahead is clear.
  @override
  double? gapAhead(VehicleComponent self) {
    final lead = _leaderAhead(self);
    if (lead == null) return null;
    final dx = lead.position.x - self.position.x;
    final dy = lead.position.y - self.position.y;
    final ahead = dx * self.travelX + dy * self.travelY;
    return ahead - lead.halfLen - self.halfLen;
  }

  @override
  double? speedAhead(VehicleComponent self) => _leaderAhead(self)?.speed;

  /// Finds the nearest vehicle ahead in [self]'s own line of travel. This
  /// includes routed rides, so ordinary traffic keeps its distance from a
  /// passenger vehicle that is turning or changing roads.
  VehicleComponent? _leaderAhead(VehicleComponent self) {
    VehicleComponent? best;
    var bestDist = double.infinity;
    final fx = self.travelX;
    final fy = self.travelY;
    for (final v in [...vehicles, ...crossVehicles]) {
      if (identical(v, self)) continue;
      final dx = v.position.x - self.position.x;
      final dy = v.position.y - self.position.y;
      final ahead = dx * fx + dy * fy;
      if (ahead <= -10) continue;
      final lateral = (dx * -fy + dy * fx).abs();
      if (lateral > self.halfWidth + v.halfWidth + 12) continue;
      // Oncoming traffic in the opposite lane never counts as a leader.
      if (v.travelX * fx + v.travelY * fy < -0.2) continue;
      if (ahead < bestDist) {
        bestDist = ahead;
        best = v;
      }
    }
    return best;
  }

  @override
  RouteObstacle? routeObstacleAhead(
    VehicleComponent self,
    VehicleRoute route,
    double progress,
  ) {
    if (route.path.length < 2) return null;
    final frontProgress = (progress + self.halfLen)
        .clamp(0.0, route.distance)
        .toDouble();
    final endProgress = min(route.distance, frontProgress + 280.0);
    if (endProgress <= frontProgress + 0.5) return null;
    RouteObstacle? best;
    const step = 12.0;
    for (final other in [...vehicles, ...crossVehicles]) {
      if (identical(other, self)) continue;
      final reach = self.halfLen + other.halfLen + 360.0;
      if (other.position.distanceTo(self.position) > reach) continue;
      final otherHalfW = min(other.size.x, other.size.y) / 2;
      for (var d = frontProgress; d <= endProgress + 0.001; d += step) {
        final at = min(d, endProgress);
        final p = route.pointAtDistance(at);
        final h = route.headingAtDistance(at);
        final dx = other.position.x - p.x;
        final dy = other.position.y - p.y;
        final ahead = dx * h.x + dy * h.y;
        final lateral = (dx * -h.y + dy * h.x).abs();
        if (lateral > self.halfWidth + otherHalfW + 12) continue;
        if (ahead < -other.halfLen - 12 || ahead > other.halfLen + 12) {
          continue;
        }
        final gap = at - frontProgress;
        if (best != null && gap >= best.gap) continue;
        final leadSpeed = max(
          0.0,
          other.speed * (other.travelX * h.x + other.travelY * h.y),
        );
        best = RouteObstacle(max(0.0, gap), leadSpeed);
        break;
      }
    }
    return best;
  }

  /// Any walker standing on the road in the path of a routed vehicle is
  /// sent to the nearest pavement at a brisk pace. The vehicle does not stop
  /// for them, and they are never knocked down by it.
  void _clearRoadForRoutedVehicles() {
    if (pedestrians.isEmpty) return;
    for (final v in [...vehicles, ...crossVehicles]) {
      final route = v.transportRoute;
      if (route == null || route.path.length < 2 || v.speed < 4) continue;
      final start = max(0.0, v.routeProgress - v.halfLen - 24.0);
      final end = min(route.distance, v.routeProgress + 420.0);
      if (end <= start) continue;
      for (final walker in pedestrians) {
        if (walker.isHidden || walker.isHit || walker.isSitting) continue;
        if (walker.isClearing) continue;
        if (!_onRoadAt(walker.position.x, walker.position.y)) continue;
        var inPath = false;
        for (var d = start; d <= end; d += 14.0) {
          final p = route.pointAtDistance(min(d, end));
          final dx = p.x - walker.position.x;
          final dy = p.y - walker.position.y;
          if (dx * dx + dy * dy < (v.halfWidth + 30) * (v.halfWidth + 30)) {
            inPath = true;
            break;
          }
        }
        if (!inPath) continue;
        walker.dashTo(_nearestPavementPoint(walker.position));
      }
    }
  }

  /// Closest clear pavement point to [near].
  Vector2 _nearestPavementPoint(Vector2 near) {
    Vector2? best;
    var bestDist = double.infinity;
    for (final band in _walkBands) {
      final cx = near.x.clamp(band.left + 8, band.right - 8).toDouble();
      final cy = near.y.clamp(band.top + 8, band.bottom - 8).toDouble();
      final p = Vector2(cx, cy);
      final dx = p.x - near.x;
      final dy = p.y - near.y;
      final d = dx * dx + dy * dy;
      if (d >= bestDist) continue;
      if (_overlapsSolid(p)) continue;
      bestDist = d;
      best = p;
    }
    return best ?? _safeWalkPoint(near);
  }

  /// Distance from [self]'s front bumper to the player ahead in its lane
  /// (null when clear). Only the player makes traffic yield: townspeople
  /// share the road's risk, so drivers never stop for them.
  @override
  double? pedestrianAhead(VehicleComponent self) {
    double? best;
    void consider(Vector2 p) {
      // Yield for anyone whose feet are inside the lane (or close enough
      // that the next step puts them there). Sidewalk walkers stay 54px+
      // from the lane center, so they do not stop traffic.
      if ((p.y - self.position.y).abs() > self.size.y / 2 + 18) return;
      final d = (p.x - self.position.x) * self.dir - self.halfLen;
      if (d > -6 && d < 300 && (best == null || d < best!)) best = d;
    }

    // A passenger vehicle braking for its own pickup stop must not be held
    // back by the waiting passenger; it halts at the stop beside them.
    final pickingUp = self.transportActive && self.transportStopAt != null;
    final pp = playerPosition;
    if (pp != null && !pickingUp) consider(pp);
    for (final walker in pedestrians) {
      if (walker.isHidden || walker.isHit) continue;
      consider(walker.position);
    }
    return best;
  }

  /// Hard separation guarantee: after vehicles move, walk each lane
  /// front-to-back and push any overlapping rear bumper back. Visual
  /// overlap becomes impossible even across spawns and wrap-arounds.
  void _separateTraffic() {
    const minGap = 26.0;
    for (final top in kHighwayTops) {
      for (final dir in const [1, -1]) {
        // Front of the lane first: largest x eastbound, smallest west.
        final lane =
            [
              for (final v in vehicles)
                if (v.highwayTop == top && v.dir == dir) v,
            ]..sort(
              (a, b) => dir > 0
                  ? b.position.x.compareTo(a.position.x)
                  : a.position.x.compareTo(b.position.x),
            );
        for (var i = 1; i < lane.length; i++) {
          final front = lane[i - 1];
          final rear = lane[i];
          // A vehicle stopped for a boarding passenger stays at its stop,
          // and a routed vehicle steers itself across lanes.
          if (rear.transportHolding || rear.isRouted || front.isRouted) {
            continue;
          }
          final gap =
              (front.position.x - rear.position.x) * dir -
              front.halfLen -
              rear.halfLen;
          if (gap < minGap) {
            rear.position.x =
                front.position.x -
                dir * (front.halfLen + rear.halfLen + minGap);
            if (rear.speed > front.speed) rear.speed = front.speed;
          }
        }
      }
    }
    // Normal traffic also keeps clear of a routed ride ahead of it.
    for (final front in [...vehicles, ...crossVehicles]) {
      if (!front.isRouted) continue;
      for (final rear in vehicles) {
        if (rear.isRouted || identical(rear, front)) continue;
        if (rear.transportHolding) continue;
        final fx = rear.travelX;
        final fy = rear.travelY;
        final dx = front.position.x - rear.position.x;
        final dy = front.position.y - rear.position.y;
        final ahead = dx * fx + dy * fy;
        if (ahead <= -10) continue;
        final lateral = (dx * -fy + dy * fx).abs();
        if (lateral > rear.halfWidth + front.halfWidth + 6) continue;
        final gap = ahead - rear.halfLen - front.halfLen;
        if (gap < minGap) {
          final push = minGap - gap;
          rear.position.x -= fx * push;
          rear.position.y -= fy * push;
          if (rear.speed > front.speed) rear.speed = front.speed;
        }
      }
    }
  }

  /// Two signals (diagonal corners) per junction plus cars and a bicycle
  /// on every highway, spread out so nothing starts piled at a light.
  void _spawnTraffic() {
    const carColors = [
      Color(0xFFCC4125),
      Color(0xFF4A86E8),
      Color(0xFFBDC3C7),
      Color(0xFF1F1A17),
      Color(0xFFFFD966),
      Color(0xFF8E7CC3),
    ];
    // The second slot on every lane cycles through these rides so each
    // highway shows a mix without adding more traffic.
    const specialKinds = [
      VehicleKind.bus,
      VehicleKind.tractor,
      VehicleKind.truck,
      VehicleKind.ambulance,
      VehicleKind.fireTruck,
      VehicleKind.van,
      VehicleKind.publicBus,
      VehicleKind.minibus,
      VehicleKind.ebike,
    ];
    double cruiseFor(VehicleKind kind) {
      final r = random.nextDouble();
      return switch (kind) {
        VehicleKind.bicycle => 90 + r * 30,
        VehicleKind.ebike => 105 + r * 28,
        VehicleKind.tractor => 72 + r * 20,
        VehicleKind.truck => 118 + r * 22,
        VehicleKind.bus => 135 + r * 25,
        VehicleKind.publicBus => 135 + r * 25,
        VehicleKind.minibus => 145 + r * 28,
        VehicleKind.ambulance => 170 + r * 28,
        VehicleKind.fireTruck => 160 + r * 25,
        VehicleKind.van => 150 + r * 30,
        VehicleKind.car => 170 + r * 50,
      };
    }

    for (var j = 0; j < kHighwayTops.length; j++) {
      final top = kHighwayTops[j];
      final bottom = top + kHighwayHeight;
      signals.add(
        TrafficLightProp(
          host: this,
          junction: j,
          at: Vector2(kCrossStreetRight + 26, top - 30),
        ),
      );
      signals.add(
        TrafficLightProp(
          host: this,
          junction: j,
          at: Vector2(kCrossStreetLeft - 26, bottom + 34),
        ),
      );
      for (final dir in const [1, -1]) {
        // Deterministic slots spread down the lane: nobody spawns
        // piled up or overlapping, whatever the seed.
        for (var k = 0; k < 2; k++) {
          final x =
              kWorldWidth * (0.18 + 0.42 * k) +
              (random.nextDouble() - 0.5) * 240;
          final kind = k == 0
              ? VehicleKind.car
              : specialKinds[(j * 2 + (dir > 0 ? 0 : 1)) % specialKinds.length];
          vehicles.add(
            VehicleComponent(
              host: this,
              kind: kind,
              highwayTop: top,
              junction: j,
              dir: dir,
              spawn: Vector2(
                x.clamp(120.0, kWorldWidth - 120),
                laneCenterY(top, dir),
              ),
              cruiseSpeed: cruiseFor(kind),
              color:
                  carColors[(j * 2 + (dir > 0 ? k : k + 1)) % carColors.length],
            ),
          );
        }
        if (j.isEven == (dir > 0)) {
          vehicles.add(
            VehicleComponent(
              host: this,
              kind: VehicleKind.bicycle,
              highwayTop: top,
              junction: j,
              dir: dir,
              spawn: Vector2(
                (kWorldWidth * 0.82 + (random.nextDouble() - 0.5) * 200).clamp(
                  120.0,
                  kWorldWidth - 120,
                ),
                laneCenterY(top, dir) + (dir > 0 ? 22 : -22),
              ),
              cruiseSpeed: cruiseFor(VehicleKind.bicycle),
              color: const Color(0xFFE69138),
            ),
          );
        } else {
          // Electric one-wheel e-bike on the opposite lane of the same road,
          // so every highway shows both a bicycle and a one-wheel rider.
          // Fixed spawn and speed keep the traffic pattern stable.
          vehicles.add(
            VehicleComponent(
              host: this,
              kind: VehicleKind.ebike,
              highwayTop: top,
              junction: j,
              dir: dir,
              spawn: Vector2(
                (kWorldWidth * 0.30 + j * 53 - 80).clamp(
                  120.0,
                  kWorldWidth - 120,
                ),
                laneCenterY(top, dir) + (dir > 0 ? 22 : -22),
              ),
              cruiseSpeed: 118.0 + (j % 3) * 6,
              color: const Color(0xFF2E9BD6),
            ),
          );
        }
      }
    }
    for (final s in signals) {
      add(s);
    }
    _spawnRingTraffic();
    for (final v in vehicles) {
      add(v);
    }
    _spawnCrossTraffic();
    _playerSolids
      ..clear()
      ..addAll(_solids)
      ..addAll(vehicles)
      ..addAll(crossVehicles);
  }

  /// A few vehicles cruising the circular ring highway around the central
  /// park: three on each lane, spread so they never start piled together.
  void _spawnRingTraffic() {
    const specs = [
      (
        lane: 0,
        along: 0.06,
        kind: VehicleKind.car,
        color: Color(0xFFCC4125),
        speed: 168.0,
        tour: RingTourKind.topRight,
      ),
      (
        lane: 0,
        along: 0.38,
        kind: VehicleKind.bus,
        color: Color(0xFFF5BF18),
        speed: 132.0,
        tour: null,
      ),
      (
        lane: 0,
        along: 0.70,
        kind: VehicleKind.bicycle,
        color: Color(0xFFE69138),
        speed: 96.0,
        tour: RingTourKind.bottomLeft,
      ),
      (
        lane: 1,
        along: 0.20,
        kind: VehicleKind.car,
        color: Color(0xFF4A86E8),
        speed: 182.0,
        tour: RingTourKind.bottomRight,
      ),
      (
        lane: 1,
        along: 0.52,
        kind: VehicleKind.van,
        color: Color(0xFF7FD8C8),
        speed: 148.0,
        tour: null,
      ),
      (
        lane: 1,
        along: 0.83,
        kind: VehicleKind.car,
        color: Color(0xFFFFD966),
        speed: 176.0,
        tour: null,
      ),
    ];
    for (final spec in specs) {
      vehicles.add(
        RingVehicle(
          host: this,
          kind: spec.kind,
          lane: spec.lane,
          along: kRingCircumference * spec.along,
          cruiseSpeed: spec.speed,
          color: spec.color,
          tour: spec.tour,
        ),
      );
    }
  }

  /// Sparse north-south traffic: a car each way on both vertical streets.
  /// That is a fraction of the highway fleet, so the side streets stay
  /// quiet next to the main roads.
  void _spawnCrossTraffic() {
    const specs = [
      (
        left: kWestStreetLeft,
        dir: 1,
        y: 700.0,
        kind: VehicleKind.car,
        color: Color(0xFF4A86E8),
      ),
      (
        left: kWestStreetLeft,
        dir: -1,
        y: 1990.0,
        kind: VehicleKind.tractor,
        color: Color(0xFF5CB82E),
      ),
      (
        left: kCrossStreetLeft,
        dir: 1,
        y: 1360.0,
        kind: VehicleKind.bus,
        color: Color(0xFFFFD966),
      ),
      (
        left: kCrossStreetLeft,
        dir: -1,
        y: 2650.0,
        kind: VehicleKind.van,
        color: Color(0xFF7FD8C8),
      ),
    ];
    for (final spec in specs) {
      final signalized = spec.left == kCrossStreetLeft;
      final vehicle = CrossStreetVehicle(
        host: this,
        kind: spec.kind,
        streetLeft: spec.left,
        dir: spec.dir,
        spawn: Vector2(crossLaneCenterX(spec.left, spec.dir), spec.y),
        cruiseSpeed: switch (spec.kind) {
          VehicleKind.tractor => 62 + random.nextDouble() * 16,
          VehicleKind.bus => 100 + random.nextDouble() * 20,
          VehicleKind.van => 110 + random.nextDouble() * 24,
          VehicleKind.bicycle => 80 + random.nextDouble() * 20,
          VehicleKind.ebike => 95 + random.nextDouble() * 24,
          _ => 120 + random.nextDouble() * 40,
        },
        color: spec.color,
        junctionBlocked: (junction) =>
            _crossJunctionBlocked(spec.left, signalized, junction),
        playerAhead: _playerAheadOfCross,
      );
      crossVehicles.add(vehicle);
      add(vehicle);
    }
  }

  /// True when a vertical vehicle must hold at [junction]: its highway
  /// signal is not red yet (signalized street), or highway traffic is
  /// already crossing/approaching the box.
  bool _crossJunctionBlocked(double left, bool signalized, int junction) {
    final top = kHighwayTops[junction];
    if (signalized && traffic.phaseAt(junction) != LightPhase.red) {
      return true;
    }
    final area = signalized
        ? Rect.fromLTRB(
            left,
            top - 10,
            left + kCrossStreetWidth,
            top + kHighwayHeight + 10,
          )
        : Rect.fromLTRB(
            left - 90,
            top - 10,
            left + kCrossStreetWidth + 90,
            top + kHighwayHeight + 10,
          );
    return vehicles.any((v) => v.toRect().overlaps(area));
  }

  /// Distance from a vertical vehicle's front bumper to a person standing
  /// in its lane ahead (null when clear). Walkers on the pavement stay out
  /// of the check; anyone stepping onto the cross street makes it yield.
  double? _playerAheadOfCross(CrossStreetVehicle self) {
    double? best;
    void consider(Vector2 p) {
      if ((p.x - self.position.x).abs() > self.size.x / 2 + 18) return;
      final distance = (p.y - self.position.y) * self.dir - self.halfLen;
      if (distance > -6 &&
          distance < 300 &&
          (best == null || distance < best!)) {
        best = distance;
      }
    }

    // Same rule as highway pickups: the hailing passenger never blocks the
    // vehicle that is braking for them.
    final pickingUp = self.transportActive && self.transportStopAt != null;
    final p = playerPosition;
    if (p != null && !pickingUp) consider(p);
    for (final walker in pedestrians) {
      if (walker.isHidden || walker.isHit) continue;
      consider(walker.position);
    }
    return best;
  }
}

/// Ground, highway, sidewalks, lane markings and the soft planting. Purely
/// visual: everything the player collides with is a separate component.
class TownBackdrop extends PositionComponent {
  TownBackdrop()
    : super(
        position: Vector2.zero(),
        size: Vector2(kWorldWidth, kWorldHeight),
        priority: -10,
      );

  static final List<TownStrip> _roads = buildTownRoads();
  static final List<LocationModel> _lots = buildTownLocations();
  static final List<TownDecoration> _planting = [
    for (final d in buildTownDecorations())
      if (!d.solid &&
          d.kind != 'flowers' &&
          !decorationOnRoad(d.y, margin: 24) &&
          !isOnAnyAsphalt(d.x, d.y) &&
          !inCentralSpace(d.x, d.y, margin: 30))
        d,
  ];

  /// Soft large-scale tonal variation to break up tile repetition.
  /// Deterministic so it looks identical every run. Kept small (24)
  /// to limit full-screen overdraw on phones.
  static final List<_GrassPatch> _patches = (() {
    final r = Random(11);
    return List.generate(24, (_) {
      return _GrassPatch(
        x: r.nextDouble() * kWorldWidth,
        y: r.nextDouble() * kWorldHeight,
        radius: 140 + r.nextDouble() * 320,
        color: r.nextBool() ? const Color(0xFF5E7F43) : const Color(0xFF8FAE6B),
        opacity: 0.06 + r.nextDouble() * 0.07,
      );
    });
  })();

  ui.Image? _grassTile;

  // The whole backdrop is static, so it is recorded once into a Picture in
  // world coordinates and replayed each frame instead of rebuilding paints,
  // dashes and planting loops on every tick. Rebuilt only when the grass
  // tile finishes decoding.
  ui.Picture? _cachedPicture;
  ui.Image? _cachedTile;

  @override
  void onLoad() {
    super.onLoad();
    // Load the tile in the background: waiting for an image decode here
    // would hold up the lifecycle queue and stall every town object behind
    // this component (flat green fallback covers the first frames).
    Sprite.load('grass_tile.png')
        .then((sprite) {
          _grassTile = sprite.image;
        })
        .catchError((_) {
          _grassTile = null;
        });
  }

  @override
  void render(Canvas canvas) {
    final tile = _grassTile;
    if (_cachedPicture == null || _cachedTile != tile) {
      final recorder = ui.PictureRecorder();
      _paintBackdrop(Canvas(recorder), tile);
      _cachedPicture = recorder.endRecording();
      _cachedTile = tile;
    }
    canvas.drawPicture(_cachedPicture!);
  }

  void _paintBackdrop(Canvas canvas, ui.Image? tile) {
    // Ground: realistic tiled grass, single draw via ImageShader.
    // Falls back to a natural flat green if the tile is not ready.
    if (tile != null) {
      // Base underneath (seams / load gaps never flash light green).
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.x, size.y),
        Paint()..color = const Color(0xFF6F9155),
      );
      final shaderPaint = Paint()
        // Bilinear filtering: kills minification shimmer (pixel crawl)
        // when the camera moves while zoomed out.
        ..filterQuality = FilterQuality.medium
        ..shader = ui.ImageShader(
          tile,
          ui.TileMode.repeated,
          ui.TileMode.repeated,
          Float64List.fromList(const [
            1,
            0,
            0,
            0,
            0,
            1,
            0,
            0,
            0,
            0,
            1,
            0,
            0,
            0,
            0,
            1,
          ]),
        );
      canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), shaderPaint);
      // Large soft patches kill the visible tiling grid.
      for (final p in _patches) {
        canvas.drawCircle(
          Offset(p.x, p.y),
          p.radius,
          Paint()..color = p.color.withValues(alpha: p.opacity),
        );
      }
    } else {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.x, size.y),
        Paint()..color = const Color(0xFF6F9155),
      );
    }

    // Driveways: paved aprons from each door to the street so lots
    // merge into the ground. Drawn before roads so asphalt overlays
    // the far end like a real curb cut.
    _paintDriveways(canvas);

    // Roads and sidewalks.
    for (final strip in _roads) {
      canvas.drawRect(
        Rect.fromLTWH(strip.x, strip.y, strip.w, strip.h),
        Paint()..color = Color(strip.color),
      );
    }

    // New central circular space: park footpaths, ring highway and sidewalks.
    paintTownRingTop(canvas);
    // Roads that join the ring highway to the town grid.
    paintRingConnectorsTop(canvas);

    _paintLaneMarkings(canvas);
    _paintGroundDetails(canvas);
    _paintSoftPlanting(canvas);
  }

  /// Dirt and gravel details beside a few building walls plus a light
  /// scatter on the open grass. Deterministic and sparse so the town feels
  /// lived-in without turning into clutter.
  static final List<_GroundDetail> _groundDetails = _buildGroundDetails();

  static List<_GroundDetail> _buildGroundDetails() {
    final out = <_GroundDetail>[];
    final rnd = Random(2026);
    final lots = buildTownLocations();
    // Only some buildings get worn ground beside a wall: never all of them.
    for (var i = 0; i < lots.length; i++) {
      if ((i * 3 + 1) % 5 >= 2) continue;
      final lot = lots[i];
      final tryLeft = rnd.nextBool();
      for (final leftSide in [tryLeft, !tryLeft]) {
        final x = leftSide ? lot.x - 20 : lot.x + lot.w + 20;
        final y = lot.y + lot.h * (0.32 + rnd.nextDouble() * 0.45);
        if (_groundSpotOk(x, y, lots)) {
          out.add(
            _GroundDetail(
              kind: rnd.nextBool() ? 'dirt' : 'gravel',
              x: x,
              y: y,
              scale: 0.85 + rnd.nextDouble() * 0.35,
              seed: rnd.nextInt(1 << 30),
            ),
          );
          break;
        }
      }
    }
    // Light scatter of gravel and dirt on open grass.
    var scattered = 0;
    for (var attempt = 0; attempt < 120 && scattered < 12; attempt++) {
      final x = 120 + rnd.nextDouble() * (kWorldWidth - 240);
      final y = 120 + rnd.nextDouble() * (kWorldHeight - 240);
      if (!_groundSpotOk(x, y, lots)) continue;
      if (out.any((d) => (d.x - x).abs() < 220 && (d.y - y).abs() < 220)) {
        continue;
      }
      out.add(
        _GroundDetail(
          kind: rnd.nextDouble() < 0.6 ? 'gravel' : 'dirt',
          x: x,
          y: y,
          scale: 0.7 + rnd.nextDouble() * 0.5,
          seed: rnd.nextInt(1 << 30),
        ),
      );
      scattered++;
    }
    return out;
  }

  static bool _groundSpotOk(double x, double y, List<LocationModel> lots) {
    const margin = 44.0;
    if (x < margin ||
        x > kWorldWidth - margin ||
        y < margin ||
        y > kWorldHeight - margin) {
      return false;
    }
    if (isOnAnyAsphalt(x, y)) return false;
    if (decorationOnRoad(y, margin: 18)) return false;
    if (inCentralSpace(x, y, margin: 30)) return false;
    for (final lot in lots) {
      final rect = Rect.fromLTWH(lot.x, lot.y, lot.w, lot.h).inflate(6);
      if (rect.contains(Offset(x, y))) return false;
    }
    return true;
  }

  void _paintGroundDetails(Canvas canvas) {
    for (final d in _groundDetails) {
      final rnd = Random(d.seed);
      if (d.kind == 'dirt') {
        final dark = Paint()..color = const Color(0x99806A45);
        final light = Paint()..color = const Color(0x66A38860);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(d.x, d.y),
            width: 58 * d.scale,
            height: 30 * d.scale,
          ),
          light,
        );
        for (var i = 0; i < 4; i++) {
          final ox = (rnd.nextDouble() - 0.5) * 34 * d.scale;
          final oy = (rnd.nextDouble() - 0.5) * 14 * d.scale;
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(d.x + ox, d.y + oy),
              width: (20 + rnd.nextDouble() * 18) * d.scale,
              height: (10 + rnd.nextDouble() * 8) * d.scale,
            ),
            dark,
          );
        }
        // Small grass tufts around the edge.
        final tuft = Paint()
          ..color = const Color(0xFF4E7A3A).withValues(alpha: 0.7);
        for (var i = 0; i < 5; i++) {
          final a = rnd.nextDouble() * 6.283;
          final r = (20 + rnd.nextDouble() * 12) * d.scale;
          final tx = d.x + cos(a) * r;
          final ty = d.y + sin(a) * r * 0.5;
          canvas.drawOval(
            Rect.fromCenter(center: Offset(tx, ty - 3), width: 4, height: 9),
            tuft,
          );
        }
      } else {
        // Gravel cluster with a soft dusty base.
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(d.x, d.y + 2),
            width: 52 * d.scale,
            height: 24 * d.scale,
          ),
          Paint()..color = const Color(0x556B6149),
        );
        const tones = [
          Color(0xFFB9B3A6),
          Color(0xFF9C978B),
          Color(0xFFD4CEC0),
          Color(0xFF857F73),
        ];
        for (var i = 0; i < 16; i++) {
          final a = rnd.nextDouble() * 6.283;
          final r = rnd.nextDouble();
          final px = d.x + cos(a) * r * 24 * d.scale;
          final py = d.y + sin(a) * r * 11 * d.scale;
          final pr = (1.8 + rnd.nextDouble() * 3.0) * d.scale;
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(px, py),
              width: pr * 2.1,
              height: pr * 1.5,
            ),
            Paint()..color = tones[rnd.nextInt(tones.length)],
          );
        }
      }
    }
  }

  /// A concrete apron from every building's doorway toward the nearest
  /// street. Same footprint logic as doors/spawns, so pavement always
  /// lines up with where the player walks in.
  void _paintDriveways(Canvas canvas) {
    const width = 132.0;
    const reach = 150.0;
    // Same asphalt as the highways so lots read as connected road.
    final fill = Paint()..color = const Color(0xFF4A4A4A);
    final edge = Paint()..color = const Color(0xFF3A3A3A);
    for (final lot in _lots) {
      final Rect rect;
      if (lot.doorOnLeft) {
        final doorY = lot.doorY;
        rect = Rect.fromLTWH(
          lot.x - reach,
          doorY - width / 2,
          reach + 6,
          width,
        );
      } else if (lot.doorOnTop) {
        final doorX = lot.doorX;
        rect = Rect.fromLTWH(
          doorX - width / 2,
          lot.y - reach,
          width,
          reach + 6,
        );
      } else {
        final doorX = lot.doorX;
        rect = Rect.fromLTWH(
          doorX - width / 2,
          lot.y + lot.h - 6,
          width,
          reach + 6,
        );
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        fill,
      );
      // Darker wheel tracks for a worn, driven-on look.
      if (lot.doorOnLeft) {
        canvas.drawRect(
          Rect.fromLTWH(rect.left, rect.top + 18, rect.width, 16),
          edge,
        );
        canvas.drawRect(
          Rect.fromLTWH(rect.left, rect.bottom - 34, rect.width, 16),
          edge,
        );
      } else {
        canvas.drawRect(
          Rect.fromLTWH(rect.left + 18, rect.top, 16, rect.height),
          edge,
        );
        canvas.drawRect(
          Rect.fromLTWH(rect.right - 34, rect.top, 16, rect.height),
          edge,
        );
      }
    }
  }

  /// Dashed centre lines, solid edge lines and crosswalks, repeated for
  /// every highway that splits the town bands.
  void _paintLaneMarkings(Canvas canvas) {
    final dashes = Paint()..color = const Color(0xFFF2F2F2);
    const dashLength = 90.0;
    const gap = 70.0;

    for (final top in kHighwayTops) {
      final bottom = top + kHighwayHeight;
      final centreY = top + kHighwayHeight / 2;

      for (var x = 40.0; x < kWorldWidth - dashLength; x += dashLength + gap) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, centreY - 4, dashLength, 8),
            const Radius.circular(4),
          ),
          dashes,
        );
      }

      // Solid shoulders.
      for (final y in [top + 12, bottom - 20]) {
        canvas.drawRect(
          Rect.fromLTWH(0, y, kWorldWidth, 6),
          Paint()..color = const Color(0xFFEDEDED),
        );
      }

      // Zebra crossings where the vertical streets meet the highway.
      final crossing = Paint()..color = const Color(0xFFF2F2F2);
      for (final left in kVerticalStreetLefts) {
        for (var x = left + 14; x < left + kCrossStreetWidth - 14; x += 34) {
          canvas.drawRect(
            Rect.fromLTWH(x, top + 6, 20, kHighwayHeight - 12),
            crossing,
          );
        }
      }

      // Stop lines: where each lane halts for red lights / pedestrians.
      final stopPaint = Paint()
        ..color = const Color(0xFFF2F2F2).withValues(alpha: 0.85);
      canvas.drawRect(
        Rect.fromLTWH(stopLineX(1) - 5, laneCenterY(top, 1) - 30, 10, 60),
        stopPaint,
      );
      canvas.drawRect(
        Rect.fromLTWH(stopLineX(-1) - 5, laneCenterY(top, -1) - 30, 10, 60),
        stopPaint,
      );
    }

    // Dashed centre lines down both vertical streets, pausing at each
    // highway.
    for (final left in kVerticalStreetLefts) {
      for (var y = 40.0; y < kWorldHeight - dashLength; y += dashLength + gap) {
        if (kHighwayTops.any(
          (t) => y > t - 40 && y < t + kHighwayHeight + 40,
        )) {
          continue;
        }
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(left + kCrossStreetWidth / 2 - 4, y, 8, dashLength),
            const Radius.circular(4),
          ),
          dashes,
        );
      }
    }
  }

  /// Hedges and flower beds (the non-solid planting).
  /// Grass only: anything on the highway corridor or crossing junction
  /// is skipped so the 5-red-dot flower beds never sit centered on roads.
  void _paintSoftPlanting(Canvas canvas) {
    for (final d in _planting) {
      if (decorationOnRoad(d.y, margin: 24)) continue;
      if (isOnAnyAsphalt(d.x, d.y)) continue;
      if (inCentralSpace(d.x, d.y, margin: 30)) continue;
      switch (d.kind) {
        case 'bush':
          canvas.drawCircle(
            Offset(d.x, d.y - d.size * 0.2),
            d.size * 0.45,
            Paint()..color = const Color(0xFF4E7A3A),
          );
          canvas.drawCircle(
            Offset(d.x - d.size * 0.2, d.y - d.size * 0.35),
            d.size * 0.3,
            Paint()..color = const Color(0xFF5F9445),
          );
          break;
        case 'flowers':
          final petals = Paint()..color = const Color(0xFFE06666);
          final leaves = Paint()..color = const Color(0xFF6AA84F);
          canvas.drawCircle(Offset(d.x, d.y), d.size * 0.5, leaves);
          for (var i = 0; i < 5; i++) {
            final angle = i * 1.256;
            canvas.drawCircle(
              Offset(
                d.x + cos(angle) * d.size * 0.28,
                d.y - d.size * 0.1 + sin(angle) * d.size * 0.22,
              ),
              d.size * 0.13,
              petals,
            );
          }
          break;
      }
    }
  }
}

/// Top-down landmark at the middle of town: the circular fountain plaza with
/// its animated water jets and the LIFETRAIL billboard on a single post. The
/// first-person view draws the same plaza in 3D.
class CenterFountainProp extends PositionComponent {
  CenterFountainProp()
    : super(
        position: Vector2(kFountainX, kFountainY),
        size: Vector2(kFountainPlazaRadius * 2, kFountainPlazaRadius * 2),
        anchor: Anchor.center,
        priority: 5,
      );

  double _time = 0;

  /// True at night: the billboard halo and plaza lamps glow.
  bool night = false;

  @override
  void update(double dt) {
    _time += dt;
  }

  @override
  void render(Canvas canvas) {
    paintCenterFountainTop(
      canvas,
      Offset(size.x / 2, size.y / 2),
      _time,
      night: night,
    );
  }
}

/// One dirt or gravel detail painted on the town ground.
class _GroundDetail {
  final String kind;
  final double x;
  final double y;
  final double scale;
  final int seed;

  const _GroundDetail({
    required this.kind,
    required this.x,
    required this.y,
    required this.scale,
    required this.seed,
  });
}

/// Large soft tonal blob to hide tiling repetition on the grass.
class _GrassPatch {
  final double x;
  final double y;
  final double radius;
  final Color color;
  final double opacity;

  const _GrassPatch({
    required this.x,
    required this.y,
    required this.radius,
    required this.color,
    required this.opacity,
  });
}

/// A physical piece of street dressing: trees, benches, lamps and hydrants.
/// Only the small footprint at its base blocks movement, so the player can
/// walk under a tree canopy or past a bench top.
///
/// Only benches surface an action button ("Sit on the bench"); trees, lamps
/// and hydrants are scenery and are filtered out of the interact scan.
class StreetProp extends PositionComponent
    implements Interactable, RelaxationSeat {
  final TownDecoration decoration;

  /// Custom tree art (tree.png), assigned in the background by TownWorld.
  /// Falls back to the procedural canopy until it arrives.
  Sprite? _treeSprite;

  /// Custom lamp / hydrant art, assigned in the background.
  Sprite? _lampSprite;
  Sprite? _hydrantSprite;

  void setTreeSprite(Sprite sprite) {
    _treeSprite = sprite;
  }

  void setStreetSprite(Sprite sprite) {
    switch (decoration.kind) {
      case 'lamp':
        _lampSprite = sprite;
        break;
      case 'hydrant':
        _hydrantSprite = sprite;
        break;
    }
  }

  /// True when the bench sits south of the highway it serves, so its seat
  /// faces north toward the road. North-side benches face south instead.
  bool get _facesNorth {
    var best = double.infinity;
    var north = false;
    for (final top in kHighwayTops) {
      final center = top + kHighwayHeight / 2;
      final d = (center - decoration.y).abs();
      if (d < best) {
        best = d;
        north = center < decoration.y;
      }
    }
    return north;
  }

  /// True when this prop uses the north-facing bench art. Public so the
  /// first-person view can pick the same sprite as the top-down map.
  bool get facesNorth => _facesNorth;

  /// Art asset drawn for this prop in the top-down view. Null for the
  /// procedurally painted kinds (bush, flowers).
  String? get artAsset => switch (decoration.kind) {
    'tree' => 'tree.png',
    'bench' => _facesNorth ? 'street_bench_north.png' : 'street_bench.png',
    'lamp' => 'street_lamp.png',
    'hydrant' => 'street_hydrant.png',
    _ => null,
  };

  /// Draws a prop sprite bottom-centre anchored at the ground contact point.
  void _drawBottomSprite(Canvas canvas, Sprite sprite, double drawW) {
    final src = sprite.srcSize;
    final drawH = drawW * src.y / src.x;
    sprite.render(
      canvas,
      position: Vector2((size.x - drawW) / 2, size.y - drawH),
      size: Vector2(drawW, drawH),
    );
  }

  StreetProp({required this.decoration})
    : super(
        // Standing street pieces (trees, lamps, hydrants, benches) draw
        // above pedestrians, vehicles and the player. Trees sit highest so
        // nearby lamps or seating never cover their canopies.
        priority: decoration.kind == 'tree' ? 120 : 110,
        anchor: Anchor.topLeft,
      ) {
    final s = decoration.size;
    size = switch (decoration.kind) {
      'tree' => Vector2(s * 0.34, s * 0.26),
      'bench' => Vector2(s, s * 0.3),
      'lamp' => Vector2(s * 0.22, s * 0.18),
      'hydrant' => Vector2(s * 0.66, s * 0.6),
      _ => Vector2(s, s * 0.5),
    };
    // decoration.x/y is the ground contact point at the centre of the base.
    position = Vector2(decoration.x - size.x / 2, decoration.y - size.y / 2);
  }

  @override
  void render(Canvas canvas) {
    // Lamps line the road — only skip them if centered on asphalt or
    // on the crossing junction where they would block the way.
    if (decoration.kind == 'lamp' &&
        isOnAnyAsphalt(decoration.x, decoration.y)) {
      return;
    }
    final s = decoration.size;
    switch (decoration.kind) {
      case 'tree':
        final tree = _treeSprite;
        if (tree != null) {
          // Bottom-center anchored on the ground contact point, rising
          // above the small collision footprint. Same visual bulk as
          // the old procedural canopy so spacing still reads.
          final src = tree.srcSize;
          final drawW = s * 1.05;
          final drawH = drawW * src.y / src.x;
          tree.render(
            canvas,
            position: Vector2((size.x - drawW) / 2, size.y - drawH),
            size: Vector2(drawW, drawH),
          );
          break;
        }
        final baseY = size.y;
        canvas.drawRect(
          Rect.fromLTWH(size.x / 2 - 7, 0, 14, baseY),
          Paint()..color = const Color(0xFF6B4423),
        );
        canvas.drawCircle(
          Offset(size.x / 2, -s * 0.28),
          s * 0.44,
          Paint()..color = const Color(0xFF3F7D3A),
        );
        canvas.drawCircle(
          Offset(size.x / 2 - s * 0.22, -s * 0.42),
          s * 0.3,
          Paint()..color = const Color(0xFF4E9946),
        );
        canvas.drawCircle(
          Offset(size.x / 2 + s * 0.2, -s * 0.36),
          s * 0.26,
          Paint()..color = const Color(0xFF357033),
        );
        break;
      case 'bench':
        // The bench photos are perspective shots that look tilted from
        // above; draw a level top-down bench so every bench lines up.
        drawTopViewBench(canvas, Rect.fromLTWH(0, 0, size.x, size.y));
        break;
      case 'lamp':
        final lampSprite = _lampSprite;
        if (lampSprite != null) {
          _drawBottomSprite(canvas, lampSprite, s * 0.30);
          break;
        }
        canvas.drawRect(
          Rect.fromLTWH(size.x / 2 - 3, -size.y * 4, 6, size.y * 5),
          Paint()..color = const Color(0xFF4A4A4A),
        );
        canvas.drawCircle(
          Offset(size.x / 2, -size.y * 4.2),
          11,
          Paint()..color = const Color(0xFFFFF3D6),
        );
        break;
      case 'hydrant':
        final hydrantSprite = _hydrantSprite;
        if (hydrantSprite != null) {
          _drawBottomSprite(canvas, hydrantSprite, s * 0.75);
          break;
        }
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(size.x * 0.2, 0, size.x * 0.6, size.y),
            const Radius.circular(6),
          ),
          Paint()..color = const Color(0xFFC0392B),
        );
        canvas.drawRect(
          Rect.fromLTWH(0, size.y * 0.35, size.x, 6),
          Paint()..color = const Color(0xFF922B21),
        );
        break;
    }
  }

  bool get _sittable => decoration.kind == 'bench';

  /// Only benches count as interactable: trees / lamps / hydrants return an
  /// empty anchor/label so the interact scan skips them entirely.
  bool get isInteractable => _sittable;

  @override
  String get interactId =>
      'prop_${decoration.kind}_${decoration.x.toInt()}_${decoration.y.toInt()}';

  @override
  String get interactLabel => 'Sit on the bench';

  @override
  bool get isSeat => _sittable;

  /// Benches open the full-screen bench relaxation scene, same as the
  /// home sofa.
  @override
  bool get opensRelaxScene => _sittable;

  @override
  RelaxSpot get relaxSpot => RelaxSpot.bench;

  @override
  String? get relaxVenueId => null;

  @override
  Vector2 get interactPosition => Vector2(decoration.x, decoration.y);

  /// Body contact: the bench's footprint plus a small margin (the player's
  /// feet box is stopped just outside the solid by collision, so the margin
  /// is what makes "standing right at the bench" count as touching it).
  @override
  Rect get touchRect => toRect().inflate(24);

  @override
  Future<void> onInteract(LifeInteractContext ctx) async {
    if (_sittable) {
      ctx.sitDown();
      return;
    }
    ctx.showMessage('Nothing interesting here.');
  }
}

/// A standalone cash machine on the grass south of the sidewalk.
/// Small solid footprint at its base; the kiosk body is drawn rising above
/// it so it reads upright from the top-down camera.
class AtmProp extends PositionComponent implements Interactable {
  /// Ground contact point (centre of the base).
  AtmProp({required Vector2 at})
    : super(priority: 110, anchor: Anchor.topLeft) {
    size = Vector2(56, 48);
    position = Vector2(at.x - size.x / 2, at.y - size.y / 2);
  }

  /// Custom booth art (atm.png), assigned in the background by TownWorld.
  /// Falls back to the procedural kiosk until it arrives.
  Sprite? _boothSprite;

  void setBoothSprite(Sprite sprite) {
    _boothSprite = sprite;
  }

  @override
  String get interactId => 'use_atm';

  @override
  String get interactLabel => 'Use ATM';

  @override
  bool get isSeat => false;

  @override
  Vector2 get interactPosition =>
      Vector2(position.x + size.x / 2, position.y + size.y / 2);

  @override
  Rect get touchRect => toRect().inflate(28);

  @override
  Future<void> onInteract(LifeInteractContext ctx) async {
    ctx.useAtm();
  }

  @override
  void render(Canvas canvas) {
    final booth = _boothSprite;
    if (booth != null) {
      // Bottom-center anchored booth rising above the small footprint.
      // Sized to match the other street props (the old 132px kiosk looked
      // larger than a building door in the top-down map).
      final src = booth.srcSize;
      const drawW = 54.0;
      final drawH = drawW * src.y / src.x;
      booth.render(
        canvas,
        position: Vector2((size.x - drawW) / 2, size.y - drawH),
        size: Vector2(drawW, drawH),
      );
      // Label pinned under the booth.
      canvas.save();
      canvas.translate(0, size.y + 6);
      drawCenteredLabel(
        canvas,
        Vector2(size.x, 28),
        'ATM',
        color: Colors.white,
        fontSize: 20,
        shadow: true,
      );
      canvas.restore();
      return;
    }
    const bodyW = 64.0;
    const bodyH = 104.0;
    final left = (size.x - bodyW) / 2;
    // Kiosk body rising above its footprint.
    final bodyTop = size.y - 6 - bodyH;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left, bodyTop, bodyW, bodyH),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF3E5C76),
    );
    // Header sign.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left + 6, bodyTop + 6, bodyW - 12, 20),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFF1D3557),
    );
    // Screen.
    canvas.drawRect(
      Rect.fromLTWH(left + 10, bodyTop + 34, bodyW - 20, 30),
      Paint()..color = const Color(0xFFA8DADC),
    );
    // Keypad + cash slot.
    canvas.drawRect(
      Rect.fromLTWH(left + 10, bodyTop + 70, 20, 16),
      Paint()..color = const Color(0xFFF1FAEE),
    );
    canvas.drawRect(
      Rect.fromLTWH(left + bodyW - 30, bodyTop + 70, 20, 8),
      Paint()..color = const Color(0xFF1D3557),
    );
    // Label pinned under the kiosk.
    canvas.save();
    canvas.translate(0, size.y + 6);
    drawCenteredLabel(
      canvas,
      Vector2(size.x, 28),
      'ATM',
      color: Colors.white,
      fontSize: 20,
      shadow: true,
    );
    canvas.restore();
  }
}

/// A town building lot. Buildings are not manual interaction targets any
/// more: their door is entered automatically when the player walks toward it
/// through an open gate (see LifeGame's automatic building entry).
class BuildingBlock extends RectangleComponent {
  final LocationModel location;

  static const double doorWidth = 96;
  static const double doorHeight = 26;

  Sprite? _lotSprite;
  Color _spriteLabelColor = Colors.black87;

  /// Asset file of the lot art shown in the top-down view (e.g. 'home.png').
  /// The first-person view textures the building walls with the same art.
  String? lotAsset;

  BuildingBlock({required this.location})
    : super(
        position: Vector2(location.x, location.y),
        size: Vector2(location.w, location.h),
        priority: 10,
        paint: Paint()..color = Color(location.color),
      );

  /// Called once [TownWorld] finishes loading the lot art in the
  /// background. Synchronous so mounting a building never races with
  /// swapping the world in/out.
  void setSprite(Sprite sprite, {Color labelColor = Colors.black87}) {
    _lotSprite = sprite;
    _spriteLabelColor = labelColor;
  }

  /// Visible part of each lot art in local coordinates. Transparent
  /// margins and clipped corners in the art are open ground, not walls,
  /// so collision follows the building picture instead of the whole lot
  /// rect. Lots not listed here fill their whole rect.
  static const Map<String, List<Rect>> _lotSolidRects = {
    'repair': [Rect.fromLTWH(0, 25.7, 440, 227.7)],
    'bookstore': [Rect.fromLTWH(79.1, 0, 281.2, 280)],
    'supermarket': [Rect.fromLTWH(0, 1.1, 560, 276.7)],
    'pizzahut': [Rect.fromLTWH(0, 23.8, 480, 231.5)],
    'hospital': [Rect.fromLTWH(23.0, 0, 393.2, 280)],
    'restaurant': [Rect.fromLTWH(11.4, 0, 417.2, 260)],
    'laundry': [Rect.fromLTWH(2.5, 0, 435.0, 280)],
    'school': [Rect.fromLTWH(0, 8.5, 440, 263.0)],
    'church': [Rect.fromLTWH(73.7, 0, 232.6, 260)],
    'home': [Rect.fromLTWH(32.3, 0, 375.4, 280)],
    'plaza': [Rect.fromLTWH(0, 0, 460, 323.1)],
    'workplace': [Rect.fromLTWH(44.0, 0, 512.0, 335)],
    'bank': [Rect.fromLTWH(10.3, 0, 439.4, 270)],
    'police': [Rect.fromLTWH(71.6, 0, 316.2, 270)],
    'computer': [Rect.fromLTWH(23.6, 0, 392.8, 300)],
    'hotel': [Rect.fromLTWH(0, 3.3, 550.9, 284.9)],
    // The park picture is clipped to a trapezoid; these slices follow its
    // slanted sides so the open corners beside it stay walkable.
    'amusement': [
      Rect.fromLTWH(32.5, 0, 495.6, 37.5),
      Rect.fromLTWH(27.6, 37.5, 505.1, 37.5),
      Rect.fromLTWH(22.7, 75.0, 514.7, 37.5),
      Rect.fromLTWH(17.8, 112.5, 524.2, 37.5),
      Rect.fromLTWH(13.0, 150.0, 533.8, 37.5),
      Rect.fromLTWH(8.1, 187.5, 543.3, 37.5),
      Rect.fromLTWH(3.2, 225.0, 552.9, 37.5),
      Rect.fromLTWH(0, 262.5, 560, 37.5),
    ],
  };

  List<Rect> get _localSolidRects =>
      _lotSolidRects[location.id] ?? [Rect.fromLTWH(0, 0, size.x, size.y)];

  @override
  Rect toRect() {
    final local = _localSolidRects.first;
    return local.shift(Offset(position.x, position.y));
  }

  /// Extra collision boxes for lots whose visible shape needs more than
  /// one rectangle. Absolute world coordinates.
  List<Rect> get extraSolidRects {
    final rects = _localSolidRects;
    if (rects.length <= 1) return const [];
    final origin = Offset(position.x, position.y);
    return [for (final r in rects.skip(1)) r.shift(origin)];
  }

  /// Doorway on the wall facing the street, so the player can see where to
  /// go in.
  Vector2 get doorPosition => Vector2(location.doorX, location.doorY);

  /// The building's entrance gate: while it is closed the doorway cannot
  /// be entered.
  EntranceGate? entranceGate;

  /// Body contact: the doorway zone on the street side of the door.
  /// Tall enough (140px) to include the doorSpawn point 56px in front of
  /// the door, so walking toward the open door is recognised. Stays empty
  /// until the entrance gate has opened for the player.
  Rect get touchRect {
    final gate = entranceGate;
    if (gate != null && !gate.allowsEntry) {
      return const Rect.fromLTWH(-100000, -100000, 0, 0);
    }
    return Rect.fromCenter(
      center: Offset(doorPosition.x, doorPosition.y),
      width: 140,
      height: 140,
    );
  }

  @override
  void render(Canvas canvas) {
    // Buildings with custom art render it as a top-down lot tile filling
    // the lot exactly (cover-fit + clip): visuals can never spill past
    // the collision rect, so the player can't stand on building sides.
    // Collision / door logic is unchanged.
    final lotSprite = _lotSprite;
    if (lotSprite != null) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, 0, size.x, size.y));
      final src = lotSprite.srcSize;
      final cover = max(size.x / src.x, size.y / src.y);
      final drawSize = Vector2(src.x * cover, src.y * cover);
      final offset = (size - drawSize) / 2;
      if (location.id == 'amusement') {
        // Drop the outer sidewalk/trees border along the left and right of
        // the park picture so the park wall itself is the side edge.
        double toX(double sx) => offset.x + sx * cover;
        double toY(double sy) => offset.y + sy * cover;
        double leftX(double sy) => 42 - 0.1303 * (sy - 70);
        double rightX(double sy) => 718 + 0.1242 * sy;
        final park = Path()
          ..moveTo(toX(leftX(0)), toY(0))
          ..lineTo(toX(leftX(src.y)), toY(src.y))
          ..lineTo(toX(rightX(src.y)), toY(src.y))
          ..lineTo(toX(rightX(0)), toY(0))
          ..close();
        canvas.clipPath(park);
      } else if (location.id == 'plaza') {
        // Cut the dark background band under the plaza picture's bottom
        // wall so the wall itself is the bottom edge of the lot.
        const wallBottomPx = 812.0;
        canvas.clipRect(
          Rect.fromLTWH(0, 0, size.x, offset.y + wallBottomPx * cover),
        );
      }
      lotSprite.render(canvas, position: offset, size: drawSize);
      canvas.restore();
      // Some lot arts already carry their own signs, and some buildings
      // should not show a word label in the top view.
      if (!_noTopLabel.contains(location.id)) {
        drawCenteredLabel(
          canvas,
          Vector2(size.x, size.y + 36),
          location.name,
          color: _spriteLabelColor,
          fontSize: 28,
        );
      }
      return;
    }
    super.render(canvas);

    // Roof trim, windows and the doorway.
    final trim = Paint()..color = const Color(0x33FFFFFF);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, 14), trim);
    final window = Paint()..color = const Color(0x662B3B4E);
    for (var i = 0; i < 4; i++) {
      final x = 26 + i * (size.x - 52) / 4 + 8;
      canvas.drawRect(Rect.fromLTWH(x, size.y * 0.42, 42, 46), window);
    }

    final onTop = location.doorOnTop;
    final onLeft = location.doorOnLeft;
    final doorLeft = onLeft ? 0.0 : (size.x - doorWidth) / 2;
    final doorTop = onLeft
        ? (size.y - doorWidth) / 2
        : (onTop ? 0.0 : size.y - doorHeight);
    final doorRect = onLeft
        ? Rect.fromLTWH(doorLeft, doorTop, doorHeight, doorWidth)
        : Rect.fromLTWH(doorLeft, doorTop, doorWidth, doorHeight);
    final light = Paint()..color = const Color(0xFFFFF3D6);

    canvas.drawRect(doorRect.inflate(4), light);
    canvas.drawRect(doorRect, Paint()..color = const Color(0xFF5B3A1E));
    canvas.drawRect(
      onLeft
          ? Rect.fromLTWH(
              doorLeft + 6,
              doorTop + 8,
              doorHeight - 14,
              doorWidth - 16,
            )
          : Rect.fromLTWH(
              doorLeft + 8,
              doorTop + 6,
              doorWidth - 16,
              doorHeight - 14,
            ),
      Paint()..color = const Color(0xFF8C6239),
    );
    canvas.drawCircle(
      onLeft
          ? Offset(doorLeft + doorHeight / 2, doorTop + doorWidth - 16)
          : Offset(doorLeft + doorWidth - 16, doorTop + doorHeight / 2),
      4,
      light,
    );

    // Step and entrance marker on the street side of the door.
    if (onLeft) {
      final stepLeft = doorLeft - 24;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            stepLeft,
            (size.y - doorWidth - 40) / 2,
            14,
            doorWidth + 40,
          ),
          const Radius.circular(6),
        ),
        Paint()..color = const Color(0xFF9E9E9E),
      );
      canvas.drawRect(
        Rect.fromLTWH(doorLeft - 38, size.y / 2 - 10, 6, 20),
        light,
      );
    } else {
      final stepTop = onTop ? -24.0 : size.y + 6;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            (size.x - doorWidth - 40) / 2,
            stepTop,
            doorWidth + 40,
            14,
          ),
          const Radius.circular(6),
        ),
        Paint()..color = const Color(0xFF9E9E9E),
      );
      canvas.drawRect(
        Rect.fromLTWH(size.x / 2 - 10, onTop ? -38 : size.y + 26, 20, 6),
        light,
      );
    }

    if (!_noTopLabel.contains(location.id)) {
      drawCenteredLabel(
        canvas,
        Vector2(size.x, size.y * 0.6),
        location.name,
        color: Colors.white,
        fontSize: 28,
        shadow: true,
      );
    }
  }
}

/// Building ids that show no name label in the top-down view.
const Set<String> _noTopLabel = {
  'police',
  'repair',
  'bookstore',
  'supermarket',
  'pizzahut',
  'school',
  'hospital',
  'restaurant',
  'workplace', // Café
  'bank',
  'laundry',
  'computer',
  'hotel',
};

class NpcMarker extends PositionComponent implements Interactable {
  final String npcId;
  final String npcName;
  @override
  String get interactId => 'talk_$npcId';
  @override
  String get interactLabel => 'Talk to $npcName';
  @override
  bool get isSeat => false;
  @override
  Vector2 get interactPosition => position;

  /// Body contact: the marker's own 56px circle.
  @override
  Rect get touchRect => Rect.fromCenter(
    center: Offset(position.x, position.y),
    width: 72,
    height: 72,
  );

  NpcMarker({required this.npcId, required this.npcName, required Vector2 at})
    : super(
        position: at,
        size: Vector2(56, 56),
        anchor: Anchor.center,
        priority: 60,
      );

  /// Initial letter never changes: lay out once instead of every frame.
  late final TextPainter _initialPainter = TextPainter(
    text: TextSpan(
      text: npcName.isEmpty ? '?' : npcName[0],
      style: const TextStyle(color: Colors.white, fontSize: 24),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  @override
  void render(Canvas canvas) {
    final paint = Paint()..color = const Color(0xFF4A86E8);
    canvas.drawCircle(const Offset(28, 28), 26, paint);
    final tp = _initialPainter;
    tp.paint(canvas, Offset(28 - tp.width / 2, 28 - tp.height / 2));
  }

  @override
  Future<void> onInteract(LifeInteractContext ctx) async {
    ctx.talkTo(npcId);
  }
}

/// A working street trash bin. Solid at its small base, drawn rising above
/// it, and tapping it opens the full-screen trash scene where the player
/// can pick up litter, sort recyclables and throw garbage into the bin.
class TrashBinProp extends PositionComponent
    implements Interactable, TrashStation {
  final TownDecoration decoration;

  TrashBinProp({required this.decoration})
    : super(priority: 110, anchor: Anchor.topLeft) {
    size = Vector2(48, 34);
    position = Vector2(decoration.x - size.x / 2, decoration.y - size.y / 2);
  }

  bool get _green => ((decoration.x + decoration.y).round() % 2) == 0;

  @override
  String get interactId =>
      'trashbin_${decoration.x.toInt()}_${decoration.y.toInt()}';

  @override
  String get interactLabel => 'Use trash bin';

  @override
  bool get isSeat => false;

  @override
  String get trashBinId => interactId;

  @override
  bool get opensTrashScene => true;

  @override
  Vector2 get interactPosition =>
      Vector2(position.x + size.x / 2, position.y + size.y / 2);

  @override
  Rect get touchRect => toRect().inflate(26);

  @override
  Future<void> onInteract(LifeInteractContext ctx) async {
    ctx.showMessage('A town trash bin. Walk up and use it.');
  }

  @override
  void render(Canvas canvas) {
    final body = _green ? const Color(0xFF2E8B57) : const Color(0xFF3A7CA5);
    final cx = size.x / 2;
    final groundY = size.y;
    // Soft ground shadow.
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, groundY - 3), width: 46, height: 13),
      Paint()..color = const Color(0x33000000),
    );
    // Body rising above the small footprint.
    const bodyW = 40.0;
    const bodyH = 52.0;
    final left = cx - bodyW / 2;
    final top = groundY - 8 - bodyH;
    // Wheels.
    for (final wx in [left + 8, left + bodyW - 8]) {
      canvas.drawCircle(
        Offset(wx, groundY - 5),
        4.5,
        Paint()..color = const Color(0xFF1F1A17),
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, bodyW, bodyH),
        const Radius.circular(6),
      ),
      Paint()..color = body,
    );
    // Vertical ribs.
    final rib = Paint()
      ..color = Colors.black.withAlpha(28)
      ..strokeWidth = 1.6;
    for (final f in const [0.3, 0.5, 0.7]) {
      canvas.drawLine(
        Offset(left + bodyW * f, top + 8),
        Offset(left + bodyW * f, top + bodyH - 8),
        rib,
      );
    }
    // Lid and handle.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left - 3, top - 7, bodyW + 6, 10),
        const Radius.circular(4),
      ),
      Paint()..color = Color.lerp(body, Colors.black, 0.28)!,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, top - 10), width: 16, height: 5),
        const Radius.circular(2.5),
      ),
      Paint()..color = Color.lerp(body, Colors.black, 0.42)!,
    );
    // Recycle-style mark on the front.
    final mark = Paint()
      ..color = Colors.white.withAlpha(205)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final markCenter = Offset(cx, top + 25);
    canvas.drawArc(
      Rect.fromCenter(center: markCenter, width: 17, height: 17),
      -0.4,
      3.6,
      false,
      mark,
    );
    final tip = markCenter + const Offset(5.6, -5.2);
    final head = Path()
      ..moveTo(tip.dx - 5.0, tip.dy - 1.0)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(tip.dx - 1.0, tip.dy + 5.0);
    canvas.drawPath(head, mark);
  }
}

class _RoadStop {
  final RoadLane lane;
  final double stopCoordinate;
  final Vector2 exitPoint;
  final double doorDistance;

  const _RoadStop(
    this.lane,
    this.stopCoordinate,
    this.exitPoint,
    this.doorDistance,
  );
}
