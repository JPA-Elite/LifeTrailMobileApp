import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifetrail/game/life_game.dart';
import 'package:lifetrail/game/systems/transport_system.dart';
import 'package:lifetrail/game/world/map_data.dart';
import 'package:lifetrail/game/world/road_route.dart';
import 'package:lifetrail/game/world/town_world.dart';
import 'package:lifetrail/game/world/vehicle.dart';
import 'package:lifetrail/models/location_dialogue.dart';
import 'package:lifetrail/screens/transport_booking_sheet.dart';
import 'package:lifetrail/widgets/action_buttons.dart';
import 'package:lifetrail/widgets/mini_map.dart';
import 'package:lifetrail/game/world/mini_map_scene.dart';

VehicleComponent _bus(TownWorld town, {double x = 1400, double speed = 130}) {
  const top = 380.0;
  return VehicleComponent(
    host: town,
    kind: VehicleKind.bus,
    highwayTop: top,
    junction: 0,
    dir: 1,
    spawn: Vector2(x, laneCenterY(top, 1)),
    cruiseSpeed: speed,
    color: Colors.amber,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('fare rules', () {
    test('minimum fare is ₱15 and longer trips cost more', () {
      expect(TransportFare.minimum, 15);
      expect(TransportFare.fareFor(0), 15);
      expect(TransportFare.fareFor(150), 15);
      expect(TransportFare.fareFor(300), 15);
      expect(TransportFare.fareFor(450), greaterThan(15));
      final short = TransportFare.fareFor(700);
      final long = TransportFare.fareFor(2400);
      expect(long, greaterThan(short));
      expect(TransportFare.fareFor(900), 15 + ((900 - 300) / 150).ceil() * 5);
    });

    test('quote shows balance and remaining, and flags shortfall', () {
      final dest = RideDestination(
        id: 'mall',
        name: 'Mall',
        stopAlong: 2200,
        exitPoint: Vector2(3200, 350),
        distance: 1000,
      );
      final offer = RideOffer(
        vehicleName: 'School Bus',
        pickupName: 'Roadside near Plaza',
        pickupPoint: Vector2(1200, 430),
        destinations: [dest],
      );
      final fare = TransportFare.fareFor(1000);
      final rich = quoteRide(offer, dest, 200);
      expect(rich.fare, fare);
      expect(rich.canAfford, isTrue);
      expect(rich.remaining, 200 - fare);
      expect(rich.durationSeconds, greaterThan(5));

      final poor = quoteRide(offer, dest, 10);
      expect(poor.canAfford, isFalse);
      expect(poor.shortfall, fare - 10);
      expect(poor.remaining, lessThan(0));
    });
  });

  group('hailing detection', () {
    test('only approaching passenger vehicles are eligible', () {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
      const top = 380.0;
      final laneY = laneCenterY(top, 1);
      final player = Vector2(1600, laneY - 60);

      final car = VehicleComponent(
        host: town,
        kind: VehicleKind.car,
        highwayTop: top,
        junction: 0,
        dir: 1,
        spawn: Vector2(1450, laneY),
        cruiseSpeed: 140,
        color: Colors.red,
      );
      town.vehicles.add(car);
      expect(town.findHailableVehicle(player), isNull);
      expect(town.hasHailableVehicle(player), isFalse);
      expect(town.beginHail(player), isNull);

      final bus = _bus(town, x: 1420);
      town.vehicles.add(bus);
      expect(town.findHailableVehicle(player), same(bus));

      // A bus that has already passed the player is not approaching.
      bus.position.x = 1700;
      expect(town.findHailableVehicle(player), isNull);

      // A bus far away is outside the detection distance.
      bus.position.x = 700;
      expect(town.findHailableVehicle(player), isNull);
    });

    test('a bus on the opposite lane is not mistaken for the kerb lane', () {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
      const top = 380.0;
      final player = Vector2(1600, top - 10); // north kerb
      final southBus = VehicleComponent(
        host: town,
        kind: VehicleKind.bus,
        highwayTop: top,
        junction: 0,
        dir: -1, // south lane, heading west
        spawn: Vector2(1700, laneCenterY(top, -1)),
        cruiseSpeed: 140,
        color: Colors.amber,
      );
      town.vehicles.add(southBus);
      expect(town.findHailableVehicle(player), isNull);
    });

    test('stopping points stay out of junctions and the bus holds there', () {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
      // Right inside the cross-street junction.
      final safe1 = town.safeHighwayStopX(kCrossStreetLeft + 100);
      final safe2 = town.safeHighwayStopX(kWestStreetLeft + 80);
      expect((safe1 - kCrossStreetLeft).abs(), greaterThanOrEqualTo(130));
      expect((safe2 - kWestStreetLeft).abs(), greaterThanOrEqualTo(130));

      final laneY = laneCenterY(380, 1);
      final player = Vector2(1600, laneY - 60);
      final bus = _bus(town, x: 1400);
      town.vehicles.add(bus);
      final hailed = town.beginHail(player);
      expect(hailed, same(bus));
      expect(bus.transportActive, isTrue);
      expect(bus.transportHolding, isFalse);
      expect(bus.transportStopAt, 1600);

      // Step until the vehicle reaches its stop.
      for (var i = 0; i < 400 && !bus.transportHolding; i++) {
        bus.update(0.05);
      }
      expect(bus.transportHolding, isTrue);
      expect(bus.transportActive, isFalse);
      expect(bus.speed, 0);
      expect(bus.position.x, closeTo(1600, 2.5));

      // It stays put while the passenger books and boards.
      for (var i = 0; i < 40; i++) {
        bus.update(0.05);
      }
      expect(bus.position.x, closeTo(1600, 2.5));

      final offer = town.buildRideOffer(bus);
      expect(offer, isNotNull);
      expect(offer!.vehicleName, 'School Bus');
      expect(offer.pickupName, startsWith('Roadside'));
      expect(offer.pickupPoint.x, closeTo(1600, 3));
      expect(offer.destinations, isNotEmpty);
      for (var i = 1; i < offer.destinations.length; i++) {
        expect(
          offer.destinations[i].distance,
          greaterThanOrEqualTo(offer.destinations[i - 1].distance),
        );
      }
      for (final d in offer.destinations) {
        expect(d.distance, greaterThan(0));
        expect(d.name, isNotEmpty);
      }

      // Cancelling releases the vehicle back to its normal route.
      town.releaseTransportVehicle(bus);
      expect(bus.transportHolding, isFalse);
      expect(bus.transportStopAt, isNull);
      bus.update(0.5);
      expect(bus.speed, greaterThan(0));
    });

    test('a bus stopped at a red light boards the player right there', () {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
      const top = 380.0;
      final laneY = laneCenterY(top, 1);
      final bus = _bus(town, x: 2648);
      // The bus is halted at the stop line by a red signal.
      bus.speed = 0;
      town.vehicles.add(bus);
      final from = Vector2(2850, laneY);
      town.playerPosition = from;
      expect(town.beginHail(from), same(bus));
      // It holds at once instead of waiting for the light to turn green.
      expect(bus.transportHolding, isTrue);
      expect(bus.transportActive, isFalse);
      expect(bus.transportStopAt, closeTo(2648, 0.01));
      expect(bus.position.x, closeTo(2648, 0.01));
    });

    test(
      'a waiting passenger in the lane never stops the bus reaching its stop',
      () {
        final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
        const top = 380.0;
        final laneY = laneCenterY(top, 1);
        final bus = _bus(town, x: 1400);
        town.vehicles.add(bus);
        // Hail from the middle of the lane: the bus must still stop at the
        // planned kerb stop instead of stalling behind the standing player.
        final from = Vector2(1600, laneY);
        town.playerPosition = from;
        expect(town.beginHail(from), same(bus));
        for (var i = 0; i < 800 && !bus.transportHolding; i++) {
          bus.update(0.05);
        }
        expect(bus.transportHolding, isTrue);
        expect(bus.position.x, closeTo(1600, 2.5));
      },
    );

    test(
      'a pickup at a zebra crossing is not blocked by the waiting player',
      () {
        final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
        const top = 380.0;
        // The bus is right at the stop line, and the player waits on the zebra
        // in the centre of the highway. The nearest kerb stop is behind the
        // bus, so the stop moves past the junction; the bus must still cross
        // the junction and reach it instead of waiting for the player forever.
        final bus = _bus(town, x: 2648);
        town.vehicles.add(bus);
        final from = Vector2(2850, laneCenterY(top, 1));
        town.playerPosition = from;
        expect(town.crossingBlocked(0), isTrue);
        expect(town.beginHail(from), same(bus));
        expect(bus.transportActive, isTrue);
        expect(bus.transportStopAt, greaterThan(from.x));
        for (var i = 0; i < 1200 && !bus.transportHolding; i++) {
          bus.update(0.05);
        }
        expect(bus.transportHolding, isTrue);
        expect(bus.transportActive, isFalse);
        expect(bus.speed, 0);
      },
    );

    test(
      'a pickup stop stays ahead near the world edge and wraps with the bus',
      () {
        final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
        const top = 380.0;
        final laneY = laneCenterY(top, 1);
        final bus = _bus(town, x: kWorldWidth - 70);
        town.vehicles.add(bus);
        final player = Vector2(kWorldWidth - 42, laneY - 56);
        expect(town.findHailableVehicle(player), same(bus));
        expect(town.beginHail(player), same(bus));
        final stop = bus.transportStopAt!;
        expect((stop - bus.position.x) * bus.dir, greaterThan(0));
        for (var i = 0; i < 1200 && !bus.transportHolding; i++) {
          bus.update(0.05);
        }
        expect(bus.transportHolding, isTrue);
        expect(bus.speed, 0);
      },
    );

    test('a cross-street van can also be hailed and stops safely', () {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
      final laneX = crossLaneCenterX(kWestStreetLeft, 1);
      final van = CrossStreetVehicle(
        host: town,
        kind: VehicleKind.van,
        streetLeft: kWestStreetLeft,
        dir: 1,
        spawn: Vector2(laneX, 1200),
        cruiseSpeed: 120,
        color: const Color(0xFF7FD8C8),
      );
      town.crossVehicles.add(van);
      final player = Vector2(kWestStreetLeft + kCrossStreetWidth + 30, 1400);
      expect(town.findHailableVehicle(player), same(van));
      final hailed = town.beginHail(player);
      expect(hailed, same(van));
      // 1400 sits between two highways: a safe place to stop.
      expect(van.transportStopAt, 1400);
      for (var i = 0; i < 400 && !van.transportHolding; i++) {
        van.update(0.05);
      }
      expect(van.transportHolding, isTrue);
      expect(van.position.y, closeTo(1400, 2.5));

      final offer = town.buildRideOffer(van);
      expect(offer, isNotNull);
      expect(offer!.vehicleName, 'Shuttle Van');
      expect(offer.destinations, isNotEmpty);
      for (final d in offer.destinations) {
        // No drop-off lands inside a highway junction.
        for (final top in kHighwayTops) {
          final inside =
              d.exitPoint.y > top - 40 &&
              d.exitPoint.y < top + kHighwayHeight + 40;
          expect(inside, isFalse, reason: '${d.name} exit inside junction');
        }
      }
    });
  });

  group('passenger vehicle compatibility', () {
    test('every configured passenger kind can be hailed and offered', () {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
      const top = 380.0;
      final laneY = laneCenterY(top, 1);
      final player = Vector2(1600, laneY - 60);

      for (final kind in const [
        VehicleKind.bus,
        VehicleKind.publicBus,
        VehicleKind.van,
        VehicleKind.minibus,
      ]) {
        expect(isPassengerVehicleKind(kind), isTrue, reason: '$kind');
        town.vehicles.clear();
        final v = VehicleComponent(
          host: town,
          kind: kind,
          highwayTop: top,
          junction: 0,
          dir: 1,
          spawn: Vector2(1420, laneY),
          cruiseSpeed: 130,
          color: Colors.amber,
        );
        expect(v.isPassengerVehicle, isTrue, reason: '$kind');
        town.vehicles.add(v);
        expect(town.findHailableVehicle(player), same(v), reason: '$kind');
        final offer = town.buildRideOffer(v);
        expect(offer, isNotNull, reason: '$kind');
        expect(offer!.vehicleName, isNot('Vehicle'), reason: '$kind');
        expect(offer.destinations, isNotEmpty, reason: '$kind');
        final seat = v.passengerSeatPoint;
        expect((seat.x - v.position.x).abs(), lessThan(v.halfLen));
        expect((seat.y - v.position.y).abs(), lessThan(v.size.y / 2));
        expect(v.passengerEyeHeight, greaterThan(20));
      }

      for (final kind in const [
        VehicleKind.car,
        VehicleKind.bicycle,
        VehicleKind.tractor,
        VehicleKind.truck,
        VehicleKind.ambulance,
        VehicleKind.fireTruck,
      ]) {
        expect(isPassengerVehicleKind(kind), isFalse, reason: '$kind');
        town.vehicles.clear();
        final v = VehicleComponent(
          host: town,
          kind: kind,
          highwayTop: top,
          junction: 0,
          dir: 1,
          spawn: Vector2(1420, laneY),
          cruiseSpeed: 130,
          color: Colors.red,
        );
        town.vehicles.add(v);
        expect(town.findHailableVehicle(player), isNull, reason: '$kind');
        expect(town.beginHail(player), isNull, reason: '$kind');
      }
    });

    test('a cross-street minibus uses the same hailing system', () {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
      final laneX = crossLaneCenterX(kWestStreetLeft, 1);
      final bus = CrossStreetVehicle(
        host: town,
        kind: VehicleKind.minibus,
        streetLeft: kWestStreetLeft,
        dir: 1,
        spawn: Vector2(laneX, 1200),
        cruiseSpeed: 120,
        color: const Color(0xFFE06666),
      );
      town.crossVehicles.add(bus);
      final player = Vector2(kWestStreetLeft + kCrossStreetWidth + 30, 1400);
      expect(town.findHailableVehicle(player), same(bus));
      expect(town.beginHail(player), same(bus));
      for (var i = 0; i < 400 && !bus.transportHolding; i++) {
        bus.update(0.05);
      }
      expect(bus.transportHolding, isTrue);
      expect(town.buildRideOffer(bus)?.vehicleName, 'Minibus');
    });
  });

  group('all-world destinations', () {
    test('lists every town building with real names and valid routes', () {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
      final bus = _bus(town, x: 1600);
      town.vehicles.add(bus);
      final offer = town.buildRideOffer(bus)!;
      final locations = buildTownLocations();
      expect(offer.destinations.map((d) => d.id).toSet(), {
        ...locations.map((l) => l.id),
        kBillboardFountainId,
      });
      final names = <String>{};
      for (final loc in locations) {
        final d = offer.destinations.firstWhere((d) => d.id == loc.id);
        expect(d.name, loc.name);
        expect(d.reachable, isTrue, reason: '${loc.name} should be reachable');
        expect(d.distance, greaterThan(0));
        expect(d.exitPoint.x, inInclusiveRange(0, kWorldWidth));
        expect(d.exitPoint.y, inInclusiveRange(0, kWorldHeight));
        names.add(d.name);
      }
      expect(names.length, locations.length, reason: 'no duplicate labels');

      // The billboard fountain is a real, bookable destination too.
      final fountain = offer.destinations.firstWhere(
        (d) => d.id == kBillboardFountainId,
      );
      expect(fountain.name, kBillboardFountainName);
      expect(fountain.reachable, isTrue);
      expect(fountain.distance, greaterThan(0));
      expect(fountain.route, isNotNull);
      // The drop-off is inside the fountain plaza, right beside the basin.
      expect(
        fountain.exitPoint.distanceTo(Vector2(kFountainX, kFountainY)),
        inInclusiveRange(kFountainBasinRadius, kFountainPlazaRadius),
      );
      // The vehicle stops at the fountain itself, not on a far kerb.
      expect(
        fountain.route!.endPoint.distanceTo(Vector2(kFountainX, kFountainY)),
        closeTo(kFountainStopOffset, 0.5),
      );

      // Nearby and far trips use the same distance-based fare rules.
      final nearest = offer.destinations.first;
      final far = offer.destinations.firstWhere((d) => d.id == 'beach');
      expect(far.distance, greaterThan(nearest.distance));
      expect(far.route, isNotNull);
      expect(
        TransportFare.fareFor(far.distance),
        greaterThan(TransportFare.fareFor(nearest.distance)),
      );
      expect(TransportFare.fareFor(nearest.distance), greaterThanOrEqualTo(15));
    });

    test('a place with no road access is listed as unavailable', () {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
      town.buildings.add(
        BuildingBlock(
          location: const LocationModel(
            id: 'nowhere',
            name: 'Nowhere',
            x: 9000,
            y: 9000,
            w: 200,
            h: 200,
            color: 0xFF888888,
          ),
        ),
      );
      final bus = _bus(town, x: 1600);
      town.vehicles.add(bus);
      final offer = town.buildRideOffer(bus)!;
      final nowhere = offer.destinations.firstWhere((d) => d.id == 'nowhere');
      expect(nowhere.reachable, isFalse);
      expect(nowhere.unavailableReason, isNotEmpty);
      expect(offer.destinations.last.id, 'nowhere');
      // Reachable places stay bookable and sorted by distance.
      final reachable = offer.destinations.where((d) => d.reachable).toList();
      for (var i = 1; i < reachable.length; i++) {
        expect(
          reachable[i].distance,
          greaterThanOrEqualTo(reachable[i - 1].distance),
        );
      }
    });
  });

  group('smooth ride routes', () {
    test('routes stay inside town and every turn is gradual', () {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
      const top = 380.0;
      for (final dir in const [1, -1]) {
        for (final x in const [120.0, 900.0, 1600.0, 2700.0, 3820.0]) {
          final bus = VehicleComponent(
            host: town,
            kind: VehicleKind.bus,
            highwayTop: top,
            junction: 0,
            dir: dir,
            spawn: Vector2(x, laneCenterY(top, dir)),
            cruiseSpeed: 130,
            color: Colors.amber,
          );
          town.vehicles
            ..clear()
            ..add(bus);
          final offer = town.buildRideOffer(bus);
          expect(offer, isNotNull);
          for (final d in offer!.destinations) {
            expect(d.reachable, isTrue, reason: '${d.id} from $x dir $dir');
            final r = d.route!;
            expect(
              r.path.first.distanceTo(r.startLane.pointAt(x)),
              lessThan(0.5),
            );
            if (d.id == kBillboardFountainId) {
              // The fountain route ends inside the plaza, off the road lanes.
              expect(
                r.endPoint.distanceTo(Vector2(kFountainX, kFountainY)),
                closeTo(kFountainStopOffset, 0.5),
              );
            } else {
              expect(
                r.path.last.distanceTo(r.endLane.pointAt(r.endAlong)),
                lessThan(0.5),
              );
            }
            for (final p in r.path) {
              expect(p.x, inInclusiveRange(0, kWorldWidth));
              expect(p.y, inInclusiveRange(0, kWorldHeight));
            }
            final h0 = r.headingAtDistance(0);
            var prevAngle = atan2(h0.y, h0.x);
            for (var s = 8.0; s < r.distance; s += 8.0) {
              final h = r.headingAtDistance(s);
              final a = atan2(h.y, h.x);
              var diff = (a - prevAngle).abs() % (2 * pi);
              if (diff > pi) diff = 2 * pi - diff;
              expect(
                diff,
                lessThan(0.5),
                reason:
                    'sharp turn ${diff.toStringAsFixed(2)} '
                    '${d.id} from $x dir $dir at $s',
              );
              prevAngle = a;
            }
          }
        }
      }
    });
  });

  group('smart ride driving', () {
    test('a routed ride follows a vehicle ahead without overlapping it', () {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
      const top = 380.0;
      final bus = _bus(town, x: 1600);
      town.vehicles.add(bus);
      final offer = town.buildRideOffer(bus)!;
      final dest = offer.destinations.firstWhere((d) => d.id == 'pizzahut');
      final route = dest.route!;
      final car = VehicleComponent(
        host: town,
        kind: VehicleKind.car,
        highwayTop: top,
        junction: 0,
        dir: 1,
        spawn: route.pointAtDistance(340),
        cruiseSpeed: 60,
        color: Colors.red,
      );
      town.vehicles.add(car);
      bus.startTransportRoute(route);
      for (var i = 0; i < 160; i++) {
        car.update(0.05);
        bus.update(0.05);
        final gap =
            (car.position - bus.position).length - bus.halfLen - car.halfLen;
        expect(gap, greaterThan(12), reason: 'frame $i');
      }
      expect(bus.speed, greaterThan(20));
      expect(bus.transportHolding, isFalse);
      // The road clears: the bus speeds back up instead of staying stuck.
      town.vehicles.remove(car);
      for (var i = 0; i < 80; i++) {
        bus.update(0.05);
      }
      expect(bus.speed, greaterThan(60));
      expect(bus.transportHolding, isFalse);
    });

    testWidgets(
      'a walker on the highway centre clears off and the ride keeps moving',
      (tester) async {
        tester.view.physicalSize = const Size(800 * 3, 360 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);

        var wallet = 500;
        final game = LifeGame(
          onNearestChanged: (_) {},
          onEnterLocation: (_) {},
          onOpenLocationMenu: (_) {},
          onLeftLocation: (_) {},
          onTalkTo: (_) {},
          onMessage: (_) {},
          walletBalance: () => wallet,
          chargeFare: (fare) {
            if (wallet < fare) return false;
            wallet -= fare;
            return true;
          },
          random: Random(3),
        );
        await tester.pumpWidget(GameWidget(game: game));
        for (var i = 0; i < 60 && !game.isReady; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(game.isReady, isTrue);
        final town = game.town!;
        town.vehicles.clear();
        town.crossVehicles.clear();
        final top = kHighwayTops[0];
        final laneY = laneCenterY(top, 1);
        final bus = _bus(town, x: 1380);
        town.vehicles.add(bus);
        town.add(bus);
        final hero = game.player!;
        hero.position = Vector2(1600, laneY - 56);
        hero.previousPosition.setFrom(hero.position);
        await tester.pump(const Duration(milliseconds: 16));

        game.hailVehicle();
        for (var i = 0; i < 900 && game.ridePhase != RidePhase.booking; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(game.ridePhase, RidePhase.booking);
        expect(game.confirmRide('supermarket').ok, isTrue);

        final walker = town.pedestrians.firstWhere(
          (p) => !p.isHidden && !p.isSitting,
        );
        walker.cancelTask();
        walker.position.setValues(bus.position.x + 260, laneY);
        walker.previousPosition.setFrom(walker.position);
        walker.paused = false;
        final startX = bus.position.x;
        var hitSeen = false;
        var stoppedMidRide = false;
        var clearedOffRoad = false;
        for (var i = 0; i < 90; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          if (walker.isHit) hitSeen = true;
          final feet = Rect.fromLTWH(
            walker.position.x - 15,
            walker.position.y - 15,
            30,
            30,
          );
          expect(feet.overlaps(bus.toRect()), isFalse, reason: 'frame $i');
          final onRoad =
              walker.position.y > top &&
              walker.position.y < top + kHighwayHeight;
          if (!onRoad) clearedOffRoad = true;
          if (onRoad && i > 12 && bus.speed < 15) stoppedMidRide = true;
        }
        expect(hitSeen, isFalse);
        expect(stoppedMidRide, isFalse);
        expect(clearedOffRoad, isTrue);
        expect(bus.speed, greaterThan(40));
        expect(bus.position.x, greaterThan(startX + 60));

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 16));
      },
    );
  });

  group('ride flow', () {
    testWidgets('hail, book, pay once, board, ride and exit', (tester) async {
      tester.view.physicalSize = const Size(800 * 3, 360 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      var wallet = 500;
      var charged = 0;
      var offers = 0;
      final messages = <String>[];
      final rideEvents = <String>[];
      final game = LifeGame(
        onNearestChanged: (_) {},
        onEnterLocation: (_) {},
        onOpenLocationMenu: (_) {},
        onLeftLocation: (_) {},
        onTalkTo: (_) {},
        onMessage: messages.add,
        walletBalance: () => wallet,
        chargeFare: (fare) {
          if (wallet < fare) return false;
          wallet -= fare;
          charged += fare;
          return true;
        },
        onRideOffer: () => offers++,
        onRideEvent: rideEvents.add,
        random: Random(3),
      );
      await tester.pumpWidget(GameWidget(game: game));
      for (var i = 0; i < 60 && !game.isReady; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(game.isReady, isTrue);

      final town = game.town!;
      // Clear ambient traffic lists so only the test bus is in play.
      town.vehicles.clear();
      town.crossVehicles.clear();
      final top = kHighwayTops[0];
      final laneY = laneCenterY(top, 1);
      final bus = _bus(town, x: 1380);
      town.vehicles.add(bus);
      town.add(bus);
      final hero = game.player!;
      hero.position = Vector2(1600, laneY - 56);
      hero.previousPosition.setFrom(hero.position);
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 16));

      expect(game.showHailButton, isTrue);
      expect(game.canHail, isTrue);
      game.hailVehicle();
      // The bus starts braking. The player is not inside yet, no sheet is
      // open and no money has been taken.
      expect(game.ridePhase, RidePhase.boarding);
      expect(offers, 0);
      expect(game.rideOffer, isNull);
      expect(bus.transportActive, isTrue);
      expect(bus.transportStopAt, isNotNull);
      expect(hero.hail, greaterThanOrEqualTo(0));
      expect(charged, 0);
      expect(rideEvents, ['ride.hail']);

      // Paying before climbing in is rejected and never charges the wallet.
      final badEarly = game.confirmRide('anywhere');
      expect(badEarly.ok, isFalse);
      expect(charged, 0);
      expect(game.ridePhase, RidePhase.boarding);

      // The bus stops at the kerb, the door opens and the player climbs in;
      // the sheet opens only while the player is seated inside.
      for (var i = 0; i < 900 && game.ridePhase != RidePhase.booking; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(game.ridePhase, RidePhase.booking);
      expect(offers, 1);
      expect(game.rideOffer, isNotNull);
      expect(game.showHailButton, isFalse);
      expect(hero.hidden, isTrue);
      expect(bus.transportHolding, isTrue);
      expect(bus.doorRequested, isFalse);
      final offer = game.rideOffer!;
      expect(offer.vehicleName, 'School Bus');
      expect(offer.pickupName, startsWith('Roadside'));
      // The pickup already names the planned stop.
      expect(offer.pickupPoint.x, closeTo(bus.transportStopAt!, 1));
      // Both views keep the passenger inside while choosing a destination.
      expect(
        (game.playerMapPosition.value - bus.position).length,
        lessThan(0.5),
      );
      game.toggleFirstPerson();
      expect(game.firstPerson, isFalse);
      await tester.pump(const Duration(milliseconds: 16));
      expect(game.ridePhase, RidePhase.booking);
      expect(hero.hidden, isTrue);
      expect(game.rideOffer, same(offer));
      game.toggleFirstPerson();
      expect(game.firstPerson, isTrue);
      await tester.pump(const Duration(milliseconds: 16));
      expect(game.ridePhase, RidePhase.booking);
      expect(hero.hidden, isTrue);

      // A repeated hail cannot open a second request or recalculate fares.
      final quoted = [
        for (final d in offer.destinations) TransportFare.fareFor(d.distance),
      ];
      game.hailVehicle();
      await tester.pump(const Duration(milliseconds: 16));
      expect(offers, 1);
      expect(game.rideOffer, same(offer));
      expect([
        for (final d in game.rideOffer!.destinations)
          TransportFare.fareFor(d.distance),
      ], quoted);

      // Insufficient funds: never rides and never charges.
      wallet = 5;
      final bad = game.confirmRide(offer.destinations.first.id);
      expect(bad.ok, isFalse);
      expect(bad.message, contains('need ₱'));
      expect(game.ridePhase, RidePhase.booking);
      expect(charged, 0);

      // Enough money: charged once and the trip starts at once, still seated.
      wallet = 500;
      final dest = offer.destinations.first;
      final fare = TransportFare.fareFor(dest.distance);
      final ok = game.confirmRide(dest.id);
      expect(ok.ok, isTrue);
      expect(charged, fare);
      expect(wallet, 500 - fare);
      expect(game.ridePhase, RidePhase.riding);
      expect(hero.hidden, isTrue);
      expect(bus.doorRequested, isFalse);
      expect(bus.transportActive, isTrue);
      expect(bus.transportStopAt, dest.stopAlong);
      final guide = game.rideMapGuide.value;
      expect(guide, isNotNull);
      expect(guide!.destinationName, dest.name);
      expect(guide.points.length, greaterThan(1));
      expect(guide.points.first.distanceTo(bus.position), lessThan(2));
      await tester.pump(const Duration(milliseconds: 16));
      expect(game.ridePhase, RidePhase.riding);
      expect(charged, fare, reason: 'fare must never be charged twice');
      // The first-person seated view renders while riding, and switching
      // between views keeps the vehicle, passenger and ride state intact.
      expect(game.firstPerson, isTrue);
      game.toggleFirstPerson();
      expect(game.firstPerson, isFalse);
      await tester.pump(const Duration(milliseconds: 16));
      expect(game.ridePhase, RidePhase.riding);
      expect(hero.hidden, isTrue);
      expect(bus.transportStopAt, dest.stopAlong);
      game.toggleFirstPerson();
      expect(game.firstPerson, isTrue);
      await tester.pump(const Duration(milliseconds: 16));
      expect(game.ridePhase, RidePhase.riding);
      expect(hero.hidden, isTrue);
      expect(bus.transportStopAt, dest.stopAlong);

      // Jump the bus to just short of the real destination stop and watch
      // it roll in, open the door, and let the player walk out.
      if (dest.stopAlong <= kWorldWidth) {
        bus.position.x = dest.stopAlong - bus.dir * 24;
      }
      bus.transportStopAt = dest.stopAlong;
      bus.transportActive = true;
      bus.transportHolding = false;
      for (var i = 0; i < 600 && game.ridePhase != RidePhase.idle; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(game.ridePhase, RidePhase.idle);
      expect(hero.hidden, isFalse);
      expect(game.rideMapGuide.value, isNull);
      expect(bus.transportHolding, isFalse);
      expect(bus.transportActive, isFalse);
      expect(bus.doorRequested, isFalse);
      expect(messages.any((m) => m.contains('arrived')), isTrue);
      expect(hero.position.distanceTo(dest.exitPoint), lessThan(80));
      // The ride moved the Mission Log ride events: a finished bus ride.
      expect(rideEvents, containsAll(['ride.hail', 'ride.finish', 'ride.bus']));
      expect(rideEvents, isNot(contains('ride.stop_early')));
      expect(
        rideEvents.contains('ride.fountain'),
        dest.id == kBillboardFountainId,
      );

      // Switching views keeps the ride state intact.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 16));
    });

    testWidgets('seated first-person drag turns the head inside the cabin', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800 * 3, 360 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      var wallet = 500;
      final game = LifeGame(
        onNearestChanged: (_) {},
        onEnterLocation: (_) {},
        onOpenLocationMenu: (_) {},
        onLeftLocation: (_) {},
        onTalkTo: (_) {},
        onMessage: (_) {},
        walletBalance: () => wallet,
        chargeFare: (fare) {
          if (wallet < fare) return false;
          wallet -= fare;
          return true;
        },
        random: Random(3),
      );
      await tester.pumpWidget(GameWidget(game: game));
      for (var i = 0; i < 60 && !game.isReady; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(game.isReady, isTrue);
      final town = game.town!;
      town.vehicles.clear();
      town.crossVehicles.clear();
      final top = kHighwayTops[0];
      final laneY = laneCenterY(top, 1);
      final bus = _bus(town, x: 1380);
      town.vehicles.add(bus);
      town.add(bus);
      final hero = game.player!;
      hero.position = Vector2(1600, laneY - 56);
      hero.previousPosition.setFrom(hero.position);
      await tester.pump(const Duration(milliseconds: 16));

      game.hailVehicle();
      for (var i = 0; i < 900 && game.ridePhase != RidePhase.booking; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(game.ridePhase, RidePhase.booking);
      final dest = game.rideOffer!.destinations.firstWhere(
        (d) => d.id == 'pizzahut',
      );
      expect(game.confirmRide(dest.id).ok, isTrue);
      expect(game.ridePhase, RidePhase.riding);
      expect(game.firstPerson, isTrue);

      Future<void> pumpFrames(int frames) async {
        for (var i = 0; i < frames; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
      }

      final viewYawBefore = game.viewYaw;
      expect(game.rideLookYaw, 0);
      expect(game.rideLookPitch, 0);

      // Drag right: the passenger's head turns right from the seat, while
      // the on-foot view direction stays unchanged for after the ride.
      game.panBy(const Offset(100, 0));
      await pumpFrames(40);
      expect(game.rideLookYaw, greaterThan(0.5));
      expect(game.viewYaw, closeTo(viewYawBefore, 0.001));
      expect(game.ridePhase, RidePhase.riding);

      // A large drag left turns the head all the way around to the rear
      // window, past a half turn from straight ahead.
      game.panBy(const Offset(-620, 0));
      await pumpFrames(45);
      expect(game.rideLookYaw, lessThan(-2.9));
      expect(game.viewYaw, closeTo(viewYawBefore, 0.001));
      expect(game.ridePhase, RidePhase.riding);

      // Looking down and up stays inside the natural seated limits.
      game.panBy(const Offset(0, 2000));
      await pumpFrames(45);
      expect(game.rideLookPitch, closeTo(LifeGame.maxRidePitchDown, 0.02));
      game.panBy(const Offset(0, -4000));
      await pumpFrames(50);
      expect(game.rideLookPitch, closeTo(-LifeGame.maxRidePitchUp, 0.02));
      expect(game.ridePhase, RidePhase.riding);

      // Top-down view keeps the maps locked: dragging does not move the
      // seated head turn while the map view is active.
      game.toggleFirstPerson();
      expect(game.firstPerson, isFalse);
      final heldYaw = game.rideLookYaw;
      final heldPitch = game.rideLookPitch;
      game.panBy(const Offset(80, 40));
      await pumpFrames(3);
      expect(game.rideLookYaw, closeTo(heldYaw, 0.0001));
      expect(game.rideLookPitch, closeTo(heldPitch, 0.0001));
      game.toggleFirstPerson();
      expect(game.firstPerson, isTrue);

      // Finish the trip: the head turn clears for the next ride and does
      // not leave a turned view on foot.
      if (dest.stopAlong <= kWorldWidth) {
        bus.position.x = dest.stopAlong - bus.dir * 24;
      }
      bus.transportStopAt = dest.stopAlong;
      bus.transportActive = true;
      bus.transportHolding = false;
      for (var i = 0; i < 900 && game.ridePhase != RidePhase.idle; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(game.ridePhase, RidePhase.idle);
      expect(game.rideLookYaw, 0);
      expect(game.rideLookPitch, 0);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 16));
    });

    testWidgets('hailing from the centre with traffic ahead still boards', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800 * 3, 360 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      var offers = 0;
      final game = LifeGame(
        onNearestChanged: (_) {},
        onEnterLocation: (_) {},
        onOpenLocationMenu: (_) {},
        onLeftLocation: (_) {},
        onTalkTo: (_) {},
        onMessage: (_) {},
        walletBalance: () => 500,
        onRideOffer: () => offers++,
        random: Random(3),
      );
      await tester.pumpWidget(GameWidget(game: game));
      for (var i = 0; i < 60 && !game.isReady; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(game.isReady, isTrue);
      final town = game.town!;
      town.vehicles.clear();
      town.crossVehicles.clear();
      final top = kHighwayTops[0];
      final laneY = laneCenterY(top, 1);
      final bus = _bus(town, x: 2400);
      final car = VehicleComponent(
        host: town,
        kind: VehicleKind.car,
        highwayTop: top,
        junction: 0,
        dir: 1,
        spawn: Vector2(2600, laneY),
        cruiseSpeed: 170,
        color: Colors.red,
      );
      town.vehicles
        ..add(bus)
        ..add(car);
      town.add(bus);
      town.add(car);
      final hero = game.player!;
      // Standing in the middle of the highway on the zebra crossing.
      hero.position = Vector2(2850, laneY);
      hero.previousPosition.setFrom(hero.position);
      await tester.pump(const Duration(milliseconds: 16));

      expect(game.canHail, isTrue);
      game.hailVehicle();
      expect(game.ridePhase, RidePhase.boarding);
      // The player walks to the kerb, the crossing clears, and the bus
      // behind the car still reaches the stop and opens the sheet.
      for (var i = 0; i < 1600 && game.ridePhase != RidePhase.booking; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(game.ridePhase, RidePhase.booking);
      expect(offers, 1);
      expect(hero.hidden, isTrue);
      expect(bus.transportHolding, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 16));
    });

    testWidgets('hailing a bus stopped at a red light boards at once', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800 * 3, 360 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      var offers = 0;
      final game = LifeGame(
        onNearestChanged: (_) {},
        onEnterLocation: (_) {},
        onOpenLocationMenu: (_) {},
        onLeftLocation: (_) {},
        onTalkTo: (_) {},
        onMessage: (_) {},
        walletBalance: () => 500,
        onRideOffer: () => offers++,
        random: Random(3),
      );
      await tester.pumpWidget(GameWidget(game: game));
      for (var i = 0; i < 60 && !game.isReady; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(game.isReady, isTrue);
      final town = game.town!;
      town.vehicles.clear();
      town.crossVehicles.clear();
      final top = kHighwayTops[0];
      final laneY = laneCenterY(top, 1);
      final bus = _bus(town, x: 2648);
      // The bus is halted at the stop line by a red signal.
      bus.speed = 0;
      town.vehicles.add(bus);
      town.add(bus);
      town.traffic.t = 9.0;
      expect(town.traffic.phaseAt(0), LightPhase.red);
      final hero = game.player!;
      hero.position = Vector2(2748, laneY - 60);
      hero.previousPosition.setFrom(hero.position);
      await tester.pump(const Duration(milliseconds: 16));

      expect(game.canHail, isTrue);
      game.hailVehicle();
      expect(game.ridePhase, RidePhase.boarding);
      // The sheet opens right away while the light is still red.
      for (var i = 0; i < 160 && game.ridePhase != RidePhase.booking; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(game.ridePhase, RidePhase.booking);
      expect(offers, 1);
      expect(hero.hidden, isTrue);
      expect(bus.transportHolding, isTrue);
      expect(
        town.traffic.phaseAt(0),
        LightPhase.red,
        reason: 'boarding must not wait for the light to turn green',
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 16));
    });

    testWidgets('a pickup that never stops takes no money', (tester) async {
      tester.view.physicalSize = const Size(800 * 3, 360 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      var wallet = 500;
      var charged = 0;
      final messages = <String>[];
      final game = LifeGame(
        onNearestChanged: (_) {},
        onEnterLocation: (_) {},
        onOpenLocationMenu: (_) {},
        onLeftLocation: (_) {},
        onTalkTo: (_) {},
        onMessage: messages.add,
        walletBalance: () => wallet,
        chargeFare: (fare) {
          if (wallet < fare) return false;
          wallet -= fare;
          charged += fare;
          return true;
        },
        random: Random(3),
      );
      await tester.pumpWidget(GameWidget(game: game));
      for (var i = 0; i < 60 && !game.isReady; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(game.isReady, isTrue);
      final town = game.town!;
      town.vehicles.clear();
      town.crossVehicles.clear();
      final laneY = laneCenterY(kHighwayTops[0], 1);
      final bus = _bus(town, x: 1380);
      town.vehicles.add(bus);
      town.add(bus);
      final hero = game.player!;
      hero.position = Vector2(1600, laneY - 56);
      hero.previousPosition.setFrom(hero.position);
      await tester.pump(const Duration(milliseconds: 16));

      game.hailVehicle();
      expect(game.ridePhase, RidePhase.boarding);
      // The bus loses its stop request (for example a blocked route): the
      // pickup times out and the player is free again with the wallet intact.
      bus.transportActive = false;
      bus.transportStopAt = null;
      bus.transportHolding = false;
      for (var i = 0; i < 600 && game.ridePhase == RidePhase.boarding; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(game.ridePhase, RidePhase.idle);
      expect(hero.hidden, isFalse);
      expect(charged, 0);
      expect(wallet, 500);
      expect(game.rideOffer, isNull);
      expect(messages.any((m) => m.contains('could not stop')), isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 16));
    });

    testWidgets('cancelling a hail lowers the arm and releases the bus', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800 * 3, 360 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      var offers = 0;
      final game = LifeGame(
        onNearestChanged: (_) {},
        onEnterLocation: (_) {},
        onOpenLocationMenu: (_) {},
        onLeftLocation: (_) {},
        onTalkTo: (_) {},
        onMessage: (_) {},
        walletBalance: () => 500,
        onRideOffer: () => offers++,
        random: Random(3),
      );
      await tester.pumpWidget(GameWidget(game: game));
      for (var i = 0; i < 60 && !game.isReady; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(game.isReady, isTrue);
      final town = game.town!;
      town.vehicles.clear();
      town.crossVehicles.clear();
      final laneY = laneCenterY(kHighwayTops[0], 1);
      final bus = _bus(town, x: 1380);
      town.vehicles.add(bus);
      town.add(bus);
      final hero = game.player!;
      hero.position = Vector2(1600, laneY - 56);
      hero.previousPosition.setFrom(hero.position);
      await tester.pump(const Duration(milliseconds: 16));

      game.hailVehicle();
      expect(game.ridePhase, RidePhase.boarding);
      expect(offers, 0);
      expect(game.isHailing, isTrue);
      for (var i = 0; i < 900 && game.ridePhase != RidePhase.booking; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(game.ridePhase, RidePhase.booking);
      expect(offers, 1);
      expect(hero.hidden, isTrue);
      expect(bus.transportHolding, isTrue);
      game.cancelRideOffer();
      expect(game.ridePhase, RidePhase.idle);
      expect(game.rideOffer, isNull);
      expect(hero.hidden, isFalse);
      expect(bus.transportActive, isFalse);
      expect(bus.transportHolding, isFalse);
      // Stepped out at the kerb beside the stopped bus.
      expect(hero.position.distanceTo(bus.position), lessThan(120));

      // The arm returns smoothly and then hides; a new hail waits for it.
      for (var i = 0; i < 150 && game.isHailing; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      for (var i = 0; i < 60 && !game.canHail; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(game.isHailing, isFalse);
      expect(game.canHail, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 16));
    });

    testWidgets('hailing with no passenger vehicle never opens the sheet', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800 * 3, 360 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      var offers = 0;
      final messages = <String>[];
      final game = LifeGame(
        onNearestChanged: (_) {},
        onEnterLocation: (_) {},
        onOpenLocationMenu: (_) {},
        onLeftLocation: (_) {},
        onTalkTo: (_) {},
        onMessage: messages.add,
        onRideOffer: () => offers++,
        random: Random(3),
      );
      await tester.pumpWidget(GameWidget(game: game));
      for (var i = 0; i < 60 && !game.isReady; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(game.isReady, isTrue);
      final town = game.town!;
      town.vehicles.clear();
      town.crossVehicles.clear();
      final laneY = laneCenterY(kHighwayTops[0], 1);
      final hero = game.player!;
      hero.position = Vector2(1600, laneY - 56);
      hero.previousPosition.setFrom(hero.position);
      await tester.pump(const Duration(milliseconds: 16));

      expect(game.hailAvailable, isFalse);
      expect(game.showHailButton, isFalse);
      game.hailVehicle();
      expect(game.ridePhase, RidePhase.hailing);
      expect(offers, 0);
      expect(game.rideOffer, isNull);
      // A second tap during the same gesture is ignored.
      game.hailVehicle();
      await tester.pump(const Duration(milliseconds: 16));
      expect(offers, 0);
      expect(game.rideOffer, isNull);

      // The short gesture window ends with a brief notice, not a popup.
      for (var i = 0; i < 200 && game.ridePhase != RidePhase.idle; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(game.ridePhase, RidePhase.idle);
      expect(offers, 0);
      expect(game.rideOffer, isNull);
      // The raised arm lowers smoothly and then hides completely.
      for (var i = 0; i < 120 && game.isHailing; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(game.isHailing, isFalse);
      expect(messages.any((m) => m.contains('No passenger vehicle')), isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 16));
    });
  });

  group('ride tracking', () {
    testWidgets(
      'a cross-road ride follows its route and both maps track the vehicle',
      (tester) async {
        tester.view.physicalSize = const Size(800 * 3, 360 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);

        var wallet = 500;
        final messages = <String>[];
        final game = LifeGame(
          onNearestChanged: (_) {},
          onEnterLocation: (_) {},
          onOpenLocationMenu: (_) {},
          onLeftLocation: (_) {},
          onTalkTo: (_) {},
          onMessage: messages.add,
          walletBalance: () => wallet,
          chargeFare: (fare) {
            if (wallet < fare) return false;
            wallet -= fare;
            return true;
          },
          random: Random(3),
        );
        await tester.pumpWidget(GameWidget(game: game));
        for (var i = 0; i < 60 && !game.isReady; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(game.isReady, isTrue);

        final town = game.town!;
        town.vehicles.clear();
        town.crossVehicles.clear();
        final top = kHighwayTops[0];
        final laneY = laneCenterY(top, 1);
        final bus = VehicleComponent(
          host: town,
          kind: VehicleKind.minibus,
          highwayTop: top,
          junction: 0,
          dir: 1,
          spawn: Vector2(1380, laneY),
          cruiseSpeed: 130,
          color: const Color(0xFFE06666),
        );
        town.vehicles.add(bus);
        town.add(bus);
        final hero = game.player!;
        hero.position = Vector2(1600, laneY - 56);
        hero.previousPosition.setFrom(hero.position);
        await tester.pump(const Duration(milliseconds: 16));

        game.hailVehicle();
        for (var i = 0; i < 900 && game.ridePhase != RidePhase.booking; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(game.ridePhase, RidePhase.booking);
        expect(hero.hidden, isTrue);
        final offer = game.rideOffer!;
        expect(offer.vehicleName, 'Minibus');
        final dest = offer.destinations.firstWhere((d) => d.id == 'beach');
        expect(dest.reachable, isTrue);
        expect(dest.route, isNotNull);
        expect(game.confirmRide(dest.id).ok, isTrue);
        expect(game.ridePhase, RidePhase.riding);
        expect(hero.hidden, isTrue);

        final headings = <int>{};
        var firstMapPos = game.playerMapPosition.value.clone();
        var lastMapPos = firstMapPos.clone();
        var frames = 0;
        while (game.ridePhase != RidePhase.idle && frames < 2400) {
          if (frames == 5) game.toggleFirstPerson();
          if (frames == 12) game.toggleFirstPerson();
          await tester.pump(const Duration(milliseconds: 50));
          frames++;
          if (game.ridePhase == RidePhase.riding && hero.hidden) {
            final mapPos = game.playerMapPosition.value;
            expect(
              (mapPos - bus.position).length,
              lessThan(0.5),
              reason: 'map arrow must sit on the moving vehicle',
            );
            final heading = game.playerMapHeading.value;
            var diff = (heading - bus.travelYaw).abs() % (2 * pi);
            if (diff > pi) diff = 2 * pi - diff;
            expect(
              diff,
              lessThan(0.02),
              reason: 'map arrow must face the vehicle travel direction',
            );
            headings.add((bus.travelYaw * 100).round());
            lastMapPos = mapPos.clone();
          }
        }
        expect(game.ridePhase, RidePhase.idle);
        expect(frames, lessThan(2400));
        // The vehicle turned through a junction and the marker followed it.
        expect(headings.length, greaterThanOrEqualTo(2));
        expect(lastMapPos.distanceTo(firstMapPos), greaterThan(150));

        expect(hero.hidden, isFalse);
        expect(bus.transportHolding, isFalse);
        expect(bus.transportActive, isFalse);
        expect(bus.transportStopAt, isNull);
        expect(hero.position.distanceTo(dest.exitPoint), lessThan(90));
        // After stepping off, tracking returns to the character's own feet.
        final mapPos = game.playerMapPosition.value;
        expect((mapPos - hero.position).length, lessThan(1));
        var headingDiff =
            (game.playerMapHeading.value - game.viewYaw).abs() % (2 * pi);
        if (headingDiff > pi) headingDiff = 2 * pi - headingDiff;
        expect(headingDiff, lessThan(0.05));
        expect(messages.any((m) => m.contains('arrived')), isTrue);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 16));
      },
    );
  });

  group('routed vehicle resumption', () {
    test('a routed bus returns to a highway lane after a street stop', () {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
      final bus = _bus(town, x: 1600);
      town.vehicles.add(bus);
      final offer = town.buildRideOffer(bus)!;
      final hotel = offer.destinations.firstWhere((d) => d.id == 'hotel');
      expect(hotel.reachable, isTrue);
      expect(hotel.route, isNotNull);
      bus.startTransportRoute(hotel.route!);
      for (var i = 0; i < 6000 && !bus.transportHolding; i++) {
        bus.update(0.05);
      }
      expect(bus.transportHolding, isTrue);
      expect(bus.transportActive, isFalse);
      expect(bus.position.distanceTo(hotel.exitPoint), lessThan(120));
      final kerb = town.boardingPointFor(bus);
      expect(kerb.x.isFinite, isTrue);
      expect(kerb.y.isFinite, isTrue);

      town.releaseTransportVehicle(bus);
      expect(bus.transportHolding, isFalse);
      expect(bus.transportActive, isFalse);
      for (var i = 0; i < 4000 && bus.isRouted; i++) {
        bus.update(0.05);
      }
      expect(bus.isRouted, isFalse);
      expect(kHighwayTops, contains(bus.highwayTop));
      bus.update(0.2);
      expect(bus.speed, greaterThan(0));
    });

    test('a cross-street van returns to a street lane after a road stop', () {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
      final van = CrossStreetVehicle(
        host: town,
        kind: VehicleKind.van,
        streetLeft: kWestStreetLeft,
        dir: 1,
        spawn: Vector2(crossLaneCenterX(kWestStreetLeft, 1), 1400),
        cruiseSpeed: 120,
        color: const Color(0xFF7FD8C8),
      );
      town.crossVehicles.add(van);
      final offer = town.buildRideOffer(van)!;
      final beach = offer.destinations.firstWhere((d) => d.id == 'beach');
      expect(beach.route, isNotNull);
      van.startTransportRoute(beach.route!);
      for (var i = 0; i < 8000 && !van.transportHolding; i++) {
        van.update(0.05);
      }
      expect(van.transportHolding, isTrue);
      town.releaseTransportVehicle(van);
      for (var i = 0; i < 4000 && van.isRouted; i++) {
        van.update(0.05);
      }
      expect(van.isRouted, isFalse);
      expect(kVerticalStreetLefts, contains(van.streetLeft));
      van.update(0.2);
      expect(van.speed, greaterThan(0));
    });
  });

  group('ride map guide', () {
    testWidgets('minimap draws the route line while riding', (tester) async {
      final pos = ValueNotifier<Vector2>(Vector2(1600, 430));
      final scene = ValueNotifier<MiniMapScene>(buildMiniMapScene(null));
      final heading = ValueNotifier<double>(pi / 2);
      final guide = ValueNotifier<RideMapGuide?>(
        RideMapGuide(
          points: [
            Vector2(1600, 430),
            Vector2(2930, 430),
            Vector2(2930, 1050),
            Vector2(2350, 1050),
          ],
          destinationName: 'Plaza',
        ),
      );
      addTearDown(pos.dispose);
      addTearDown(scene.dispose);
      addTearDown(heading.dispose);
      addTearDown(guide.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: MiniMap(
                position: pos,
                scene: scene,
                heading: heading,
                rideGuide: guide,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(MiniMap), findsOneWidget);

      // The painter repaints when the guide appears or clears.
      final withGuide = MiniMapPainter(
        scene: scene.value,
        position: pos.value,
        rideGuide: guide.value,
      );
      final withoutGuide = MiniMapPainter(
        scene: scene.value,
        position: pos.value,
      );
      expect(withGuide.shouldRepaint(withoutGuide), isTrue);

      // Moving along the route and clearing the guide redraws cleanly.
      pos.value = Vector2(2930, 700);
      await tester.pump();
      guide.value = null;
      await tester.pump();
      expect(find.byType(MiniMap), findsOneWidget);
    });
  });

  group('booking sheet', () {
    testWidgets('shows fare details and blocks trips the wallet cannot cover', (
      tester,
    ) async {
      final offer = RideOffer(
        vehicleName: 'School Bus',
        pickupName: 'Roadside near Plaza',
        pickupPoint: Vector2(1200, 430),
        destinations: [
          RideDestination(
            id: 'far',
            name: 'Far Mall',
            stopAlong: 2200,
            exitPoint: Vector2(2200, 360),
            distance: 900, // ₱35
          ),
          RideDestination(
            id: 'near',
            name: 'Near Park',
            stopAlong: 1500,
            exitPoint: Vector2(1500, 360),
            distance: 100, // ₱15
          ),
        ],
      );
      String? confirmed;
      var cancelled = 0;
      RidePaymentResult? paid;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RideBookingDialog(
              offer: offer,
              walletBalance: 20,
              onConfirm: (id) {
                confirmed = id;
                final dest = offer.destinations.firstWhere((d) => d.id == id);
                final q = quoteRide(offer, dest, 20);
                if (!q.canAfford) {
                  return RidePaymentResult(
                    ok: false,
                    message: 'no money',
                    fare: q.fare,
                    remaining: 20,
                  );
                }
                return RidePaymentResult(
                  ok: true,
                  message: 'paid',
                  fare: q.fare,
                  remaining: 20 - q.fare,
                );
              },
              onCancel: () => cancelled++,
              onPaid: (r) => paid = r,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Pickup, balance and fare are all visible before confirming.
      expect(
        find.textContaining('Pickup: Roadside near Plaza'),
        findsOneWidget,
      );
      expect(find.textContaining('Wallet balance'), findsOneWidget);
      expect(find.text('₱20'), findsOneWidget);
      // First destination (₱35) is unaffordable with ₱20: clear notice and
      // the confirm button is disabled.
      expect(find.textContaining('need ₱15 more'), findsOneWidget);
      final farBtn = tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.textContaining('Pay ₱35'),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(farBtn.onPressed, isNull);

      // Switch to the affordable destination.
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Near Park').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('need ₱'), findsNothing);
      expect(find.textContaining('Pay ₱15 & Ride'), findsOneWidget);

      await tester.tap(find.textContaining('Pay ₱15 & Ride'));
      await tester.pumpAndSettle();
      expect(confirmed, 'near');
      expect(paid?.ok, isTrue);
      expect(paid?.remaining, 5);
      expect(cancelled, 0);
    });

    testWidgets('shows an unavailable destination clearly and blocks it', (
      tester,
    ) async {
      final offer = RideOffer(
        vehicleName: 'Minibus',
        pickupName: 'Roadside stop',
        pickupPoint: Vector2.zero(),
        destinations: [
          RideDestination(
            id: 'near',
            name: 'Near Park',
            stopAlong: 100,
            exitPoint: Vector2(100, 100),
            distance: 100,
          ),
          RideDestination(
            id: 'nowhere',
            name: 'Nowhere',
            stopAlong: 0,
            exitPoint: Vector2.zero(),
            distance: 0,
            reachable: false,
            unavailableReason: 'No road connection',
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RideBookingDialog(
              offer: offer,
              walletBalance: 100,
              onConfirm: (_) =>
                  const RidePaymentResult(ok: false, message: 'blocked'),
              onCancel: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      expect(find.textContaining('Nowhere  (Unavailable)'), findsOneWidget);
      await tester.tap(find.textContaining('Nowhere  (Unavailable)').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('currently unavailable'), findsOneWidget);
      expect(find.text('Unavailable'), findsOneWidget);
      final button = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Unavailable'),
      );
      expect(button.onPressed, isNull);
    });
  });

  group('early ride stop', () {
    test('a routed ride stops early on a safe straight road and resumes', () {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
      final bus = _bus(town, x: 1600);
      town.vehicles.add(bus);
      final offer = town.buildRideOffer(bus)!;
      final dest = offer.destinations.firstWhere((d) => d.id == 'beach');
      final route = dest.route!;
      bus.startTransportRoute(route);
      for (var i = 0; i < 40; i++) {
        bus.update(0.05);
      }
      expect(bus.isRouted, isTrue);
      expect(bus.speed, greaterThan(30));
      final before = bus.position.clone();
      expect(bus.requestRouteStop(), isTrue);
      expect(bus.requestRouteStop(), isFalse);
      for (var i = 0; i < 2000 && !bus.transportHolding; i++) {
        bus.update(0.05);
      }
      expect(bus.transportHolding, isTrue);
      expect(bus.transportActive, isFalse);
      expect(bus.speed, 0);
      expect(bus.position.distanceTo(route.endPoint), greaterThan(150));
      expect(bus.position.distanceTo(before), greaterThan(10));
      // The early stop keeps clear of every junction box.
      for (final top in kHighwayTops) {
        if (bus.position.y < top - 130 ||
            bus.position.y > top + kHighwayHeight + 130) {
          continue;
        }
        for (final left in kVerticalStreetLefts) {
          final inJunction =
              bus.position.x >= left - 130 &&
              bus.position.x <= left + kCrossStreetWidth + 130;
          expect(inJunction, isFalse);
        }
      }
      expect(bus.earlyStopLane, isNotNull);
      // Releasing returns it to normal traffic from the road where it stopped.
      town.releaseTransportVehicle(bus);
      expect(bus.transportRoute, isNull);
      expect(bus.transportHolding, isFalse);
      expect(bus.earlyStopLane, isNull);
      for (var i = 0; i < 20; i++) {
        bus.update(0.05);
      }
      expect(bus.speed, greaterThan(20));
    });

    testWidgets('Stop ends a paid ride early and lets the player step out', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800 * 3, 360 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      var wallet = 500;
      var stateUpdates = 0;
      final messages = <String>[];
      final rideEvents = <String>[];
      final game = LifeGame(
        onNearestChanged: (_) {},
        onEnterLocation: (_) {},
        onOpenLocationMenu: (_) {},
        onLeftLocation: (_) {},
        onTalkTo: (_) {},
        onMessage: messages.add,
        walletBalance: () => wallet,
        chargeFare: (fare) {
          if (wallet < fare) return false;
          wallet -= fare;
          return true;
        },
        onRideStateChanged: () => stateUpdates++,
        onRideEvent: rideEvents.add,
        random: Random(3),
      );
      await tester.pumpWidget(GameWidget(game: game));
      for (var i = 0; i < 60 && !game.isReady; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(game.isReady, isTrue);
      final town = game.town!;
      town.vehicles.clear();
      town.crossVehicles.clear();
      final top = kHighwayTops[0];
      final laneY = laneCenterY(top, 1);
      final bus = _bus(town, x: 1380);
      town.vehicles.add(bus);
      town.add(bus);
      final hero = game.player!;
      hero.position = Vector2(1600, laneY - 56);
      hero.previousPosition.setFrom(hero.position);
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 16));

      game.hailVehicle();
      for (var i = 0; i < 900 && game.ridePhase != RidePhase.booking; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(game.ridePhase, RidePhase.booking);
      final dest = game.rideOffer!.destinations.firstWhere(
        (d) => d.id == 'beach',
      );
      expect(game.confirmRide(dest.id).ok, isTrue);
      expect(game.ridePhase, RidePhase.riding);
      expect(game.canStopRide, isTrue);
      final updatesAfterStart = stateUpdates;
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final stoppedFrom = bus.position.clone();
      expect(game.requestStopRide(), isTrue);
      expect(game.stopRideRequested, isTrue);
      expect(game.canStopRide, isFalse);
      expect(game.requestStopRide(), isFalse);
      expect(stateUpdates, greaterThan(updatesAfterStart));
      expect(messages.any((m) => m.contains('Stop requested')), isTrue);

      var frames = 0;
      while (game.ridePhase != RidePhase.idle && frames < 1500) {
        await tester.pump(const Duration(milliseconds: 16));
        frames++;
      }
      expect(game.ridePhase, RidePhase.idle);
      expect(frames, lessThan(1500));
      expect(hero.hidden, isFalse);
      expect(game.stopRideRequested, isFalse);
      expect(game.canStopRide, isFalse);
      expect(bus.transportHolding, isFalse);
      expect(bus.transportActive, isFalse);
      expect(bus.transportStopAt, isNull);
      expect(messages.any((m) => m.contains('stopped')), isTrue);
      // The ride ended near where STOP was pressed, not at the far beach.
      expect(hero.position.distanceTo(dest.exitPoint), greaterThan(200));
      expect(hero.position.distanceTo(stoppedFrom), lessThan(500));
      // An early stop counts as a ride and as an early stop for the Mission
      // Log, but it is not a fountain arrival.
      expect(
        rideEvents,
        containsAll([
          'ride.hail',
          'ride.finish',
          'ride.stop_early',
          'ride.bus',
        ]),
      );
      expect(rideEvents, isNot(contains('ride.fountain')));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 16));
    });

    testWidgets('STOP replaces RUN during a ride and locks while stopping', (
      tester,
    ) async {
      var stops = 0;
      Widget buttons({required bool requested}) => MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              ActionButtons(
                interactLabel: null,
                onInteract: () {},
                onPhone: () {},
                running: false,
                onRunChanged: (_) {},
                onStopRide: () => stops++,
                stopRequested: requested,
              ),
            ],
          ),
        ),
      );

      await tester.pumpWidget(buttons(requested: false));
      expect(find.text('STOP'), findsOneWidget);
      expect(find.text('RUN'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('action_stop_ride')));
      expect(stops, 1);

      await tester.pumpWidget(buttons(requested: true));
      expect(find.text('STOPPING'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('action_stop_ride')));
      expect(stops, 1);
      expect(tester.takeException(), isNull);
    });
  });

  group('ring hailing and fountain rides', () {
    test('a ring bus can be hailed beside the fountain and rides to it', () {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
      final bus = RingVehicle(
        host: town,
        kind: VehicleKind.bus,
        lane: 0,
        along: 700,
        cruiseSpeed: 130,
        color: Colors.amber,
      );
      town.vehicles.add(bus);
      // Player on the inner ring sidewalk beside the park, near the fountain.
      final from = Vector2(kFountainX - 150, kFountainY + 340);
      expect(town.hasHailableVehicle(from), isTrue);
      expect(town.beginHail(from), same(bus));
      for (var i = 0; i < 2000 && !bus.transportHolding; i++) {
        bus.update(0.05);
      }
      expect(bus.transportHolding, isTrue);
      expect(bus.transportActive, isFalse);
      expect(bus.speed, 0);
      // It stops on its own ring lane beside the player.
      final stopPoint = town.vehicleLanePoint(bus, bus.along);
      expect(bus.position.distanceTo(stopPoint), lessThan(2));
      expect(
        centerDistance(bus.position.x, bus.position.y),
        closeTo(bus.laneRadius, 1),
      );
      final kerb = town.boardingPointFor(bus, atAlong: bus.transportStopAt);
      expect(
        centerDistance(kerb.x, kerb.y),
        inInclusiveRange(kParkRadius, kRingInnerRadius),
      );

      final offer = town.buildRideOffer(bus)!;
      expect(offer.vehicleName, 'School Bus');
      expect(offer.pickupName, startsWith('Roadside'));
      // Every town place is still bookable from the ring.
      expect(offer.destinations.length, buildTownLocations().length + 1);
      final fountain = offer.destinations.firstWhere(
        (d) => d.id == kBillboardFountainId,
      );
      expect(fountain.reachable, isTrue);
      expect(
        fountain.exitPoint.distanceTo(Vector2(kFountainX, kFountainY)),
        inInclusiveRange(kFountainBasinRadius, kFountainPlazaRadius),
      );
      final route = fountain.route!;
      expect(route.path.first.distanceTo(bus.position), lessThan(0.5));
      expect(
        route.endPoint.distanceTo(Vector2(kFountainX, kFountainY)),
        closeTo(kFountainStopOffset, 0.5),
      );
      expect(route.endPoint.distanceTo(fountain.exitPoint), lessThan(160));
      // The fountain is a short ring hop plus the drive in.
      expect(fountain.distance, lessThan(1200));

      // The ride drives the bus to the fountain inside the plaza.
      bus.startTransportRoute(route);
      for (var i = 0; i < 8000 && !bus.transportHolding; i++) {
        bus.update(0.05);
      }
      expect(bus.transportHolding, isTrue);
      expect(bus.position.distanceTo(route.endPoint), lessThan(2));
      // Releasing it sends the ring bus back to its ring lane.
      town.releaseTransportVehicle(bus);
      expect(bus.isRouted, isTrue);
      for (var i = 0; i < 8000 && (bus.isRouted || bus.transportHolding); i++) {
        bus.update(0.05);
      }
      expect(bus.isRouted, isFalse);
      expect(
        (centerDistance(bus.position.x, bus.position.y) - bus.laneRadius).abs(),
        lessThan(20),
      );
      bus.update(0.2);
      expect(bus.speed, greaterThan(0));
    });

    test('a ring van answers a hail from the outer sidewalk', () {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
      final van = RingVehicle(
        host: town,
        kind: VehicleKind.van,
        lane: 1,
        along: 700,
        cruiseSpeed: 150,
        color: const Color(0xFF7FD8C8),
      );
      town.vehicles.add(van);
      // Player on the outer ring sidewalk, ahead of the van.
      final kerb = ringPointAt(kRingOuterSidewalkRadius - 14, 900);
      final from = Vector2(kerb.dx, kerb.dy);
      expect(centerDistance(from.x, from.y), greaterThan(kRingOuterRadius));
      expect(town.findHailableVehicle(from), same(van));
      expect(town.beginHail(from), same(van));
      for (var i = 0; i < 2000 && !van.transportHolding; i++) {
        van.update(0.05);
      }
      expect(van.transportHolding, isTrue);
      final offer = town.buildRideOffer(van)!;
      expect(offer.vehicleName, 'Shuttle Van');
      final fountain = offer.destinations.firstWhere(
        (d) => d.id == kBillboardFountainId,
      );
      expect(
        fountain.route!.endPoint.distanceTo(Vector2(kFountainX, kFountainY)),
        closeTo(kFountainStopOffset, 0.5),
      );
    });

    test('a town bus drives to the fountain stop inside the plaza', () {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
      final bus = _bus(town, x: 1600);
      town.vehicles.add(bus);
      final offer = town.buildRideOffer(bus)!;
      final fountain = offer.destinations.firstWhere(
        (d) => d.id == kBillboardFountainId,
      );
      final route = fountain.route!;
      expect(route.path.first.distanceTo(bus.position), lessThan(0.5));
      expect(
        route.endPoint.distanceTo(Vector2(kFountainX, kFountainY)),
        closeTo(kFountainStopOffset, 0.5),
      );
      expect(
        fountain.exitPoint.distanceTo(Vector2(kFountainX, kFountainY)),
        inInclusiveRange(kFountainBasinRadius, kFountainPlazaRadius),
      );
      // The last stretch drives straight in to the fountain.
      expect(
        route
            .pointAtDistance(route.distance - 1)
            .distanceTo(fountain.exitPoint),
        lessThan(170),
      );
      bus.startTransportRoute(route);
      for (var i = 0; i < 20000 && !bus.transportHolding; i++) {
        bus.update(0.05);
      }
      expect(bus.transportHolding, isTrue);
      expect(bus.position.distanceTo(route.endPoint), lessThan(2));
      town.releaseTransportVehicle(bus);
      for (
        var i = 0;
        i < 20000 && (bus.isRouted || bus.transportHolding);
        i++
      ) {
        bus.update(0.05);
      }
      expect(bus.isRouted, isFalse);
      expect(kHighwayTops, contains(bus.highwayTop));
      bus.update(0.2);
      expect(bus.speed, greaterThan(0));
    });

    test('ring routes stay inside town and every turn is gradual', () {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
      for (final lane in const [0, 1]) {
        for (final frac in const [0.0, 0.2, 0.45, 0.7, 0.9]) {
          final bus = RingVehicle(
            host: town,
            kind: lane == 0 ? VehicleKind.bus : VehicleKind.van,
            lane: lane,
            along: kRingCircumference * frac,
            cruiseSpeed: 130,
            color: Colors.amber,
          );
          town.vehicles
            ..clear()
            ..add(bus);
          final offer = town.buildRideOffer(bus)!;
          for (final d in offer.destinations) {
            expect(d.reachable, isTrue, reason: '${d.id} lane $lane $frac');
            final r = d.route!;
            expect(
              r.path.first.distanceTo(bus.position),
              lessThan(0.5),
              reason: '${d.id} start lane $lane $frac',
            );
            for (final p in r.path) {
              expect(p.x, inInclusiveRange(0, kWorldWidth));
              expect(p.y, inInclusiveRange(0, kWorldHeight));
            }
            final h0 = r.headingAtDistance(0);
            var prevAngle = atan2(h0.y, h0.x);
            for (var s = 8.0; s < r.distance; s += 8.0) {
              final h = r.headingAtDistance(s);
              final a = atan2(h.y, h.x);
              var diff = (a - prevAngle).abs() % (2 * pi);
              if (diff > pi) diff = 2 * pi - diff;
              expect(
                diff,
                lessThan(0.5),
                reason:
                    'sharp turn ${diff.toStringAsFixed(2)} '
                    '${d.id} lane $lane $frac at $s',
              );
              prevAngle = a;
            }
          }
        }
      }
    });

    test('ring traffic leaves the ring for a town drive and comes back', () {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
      for (final lane in const [0, 1]) {
        final bus = RingVehicle(
          host: town,
          kind: lane == 0 ? VehicleKind.bus : VehicleKind.van,
          lane: lane,
          along: 900,
          cruiseSpeed: 130,
          color: Colors.amber,
        );
        town.vehicles.add(bus);
        final route = planRingExcursionRoute(
          ringLane: lane,
          startAlong: bus.along,
          roadLane: const RoadLane(false, 2, 1),
          roadAlong: 2470,
        );
        expect(route, isNotNull, reason: 'lane $lane');
        bus.startResumeRoute(route!);
        var leftRing = false;
        for (var i = 0; i < 12000 && bus.isRouted; i++) {
          bus.update(0.05);
          if (centerDistance(bus.position.x, bus.position.y) >
              kRingOuterSidewalkRadius + 120) {
            leftRing = true;
          }
        }
        expect(leftRing, isTrue, reason: 'lane $lane');
        expect(bus.isRouted, isFalse, reason: 'lane $lane');
        expect(
          (centerDistance(bus.position.x, bus.position.y) - bus.laneRadius)
              .abs(),
          lessThan(20),
          reason: 'lane $lane',
        );
        bus.update(0.2);
        expect(bus.speed, greaterThan(0));
        town.vehicles.clear();
      }
    });

    test(
      'a fountain ride on the ring can stop early and let the rider out',
      () {
        final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
        final bus = RingVehicle(
          host: town,
          kind: VehicleKind.bus,
          lane: 0,
          along: 700,
          cruiseSpeed: 130,
          color: Colors.amber,
        );
        town.vehicles.add(bus);
        final fountain = town
            .buildRideOffer(bus)!
            .destinations
            .firstWhere((d) => d.id == kBillboardFountainId);
        bus.startTransportRoute(fountain.route!);
        for (var i = 0; i < 30; i++) {
          bus.update(0.05);
        }
        expect(bus.speed, greaterThan(20));
        expect(bus.requestRouteStop(), isTrue);
        for (var i = 0; i < 4000 && !bus.transportHolding; i++) {
          bus.update(0.05);
        }
        expect(bus.transportHolding, isTrue);
        expect(
          bus.position.distanceTo(fountain.route!.endPoint),
          greaterThan(150),
        );
        // It stops on its ring lane, not in the park.
        expect(
          (centerDistance(bus.position.x, bus.position.y) - bus.laneRadius)
              .abs(),
          lessThan(12),
        );
        final kerb = town.boardingPointFor(bus);
        expect(
          centerDistance(kerb.x, kerb.y),
          inInclusiveRange(kParkRadius, kRingInnerRadius),
        );
        town.releaseTransportVehicle(bus);
        expect(bus.isRouted, isFalse);
        bus.update(0.2);
        expect(bus.speed, greaterThan(0));
      },
    );

    test('a town bus stopped on a ring lane drives back to the town roads', () {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
      final bus = _bus(town, x: 1200);
      town.vehicles.add(bus);
      final fountain = town
          .buildRideOffer(bus)!
          .destinations
          .firstWhere((d) => d.id == kBillboardFountainId);
      bus.startTransportRoute(fountain.route!);
      var guard = 0;
      while (guard++ < 8000 &&
          centerDistance(bus.position.x, bus.position.y) >
              kRingLaneRadii[0] + 8) {
        bus.update(0.05);
      }
      expect(bus.isRouted, isTrue);
      expect(
        centerDistance(bus.position.x, bus.position.y),
        lessThanOrEqualTo(kRingLaneRadii[0] + 8),
      );
      expect(bus.requestRouteStop(), isTrue);
      for (var i = 0; i < 4000 && !bus.transportHolding; i++) {
        bus.update(0.05);
      }
      expect(bus.transportHolding, isTrue);
      expect(
        centerDistance(bus.position.x, bus.position.y),
        inInclusiveRange(kRingInnerRadius, kRingOuterRadius),
      );
      // The rider steps off onto the ring sidewalk beside the lane.
      final kerb = town.boardingPointFor(bus);
      expect(
        centerDistance(kerb.x, kerb.y),
        inInclusiveRange(kParkRadius, kRingInnerRadius),
      );
      town.releaseTransportVehicle(bus);
      expect(bus.isRouted, isTrue);
      for (var i = 0; i < 12000 && bus.isRouted; i++) {
        bus.update(0.05);
      }
      expect(bus.isRouted, isFalse);
      expect(kHighwayTops, contains(bus.highwayTop));
      // It resumes on a straight stretch of road, clear of the connectors.
      expect(
        bus.position.distanceTo(
          Vector2(kFountainX, laneCenterY(bus.highwayTop, bus.dir)),
        ),
        greaterThan(300),
      );
    });

    testWidgets(
      'a ring bus hails, rides to the fountain and lets the player out there',
      (tester) async {
        tester.view.physicalSize = const Size(800 * 3, 360 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);

        var wallet = 500;
        final messages = <String>[];
        final rideEvents = <String>[];
        final game = LifeGame(
          onNearestChanged: (_) {},
          onEnterLocation: (_) {},
          onOpenLocationMenu: (_) {},
          onLeftLocation: (_) {},
          onTalkTo: (_) {},
          onMessage: messages.add,
          walletBalance: () => wallet,
          chargeFare: (fare) {
            if (wallet < fare) return false;
            wallet -= fare;
            return true;
          },
          onRideEvent: rideEvents.add,
          random: Random(3),
        );
        await tester.pumpWidget(GameWidget(game: game));
        for (var i = 0; i < 60 && !game.isReady; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(game.isReady, isTrue);
        final town = game.town!;
        town.vehicles.clear();
        town.crossVehicles.clear();
        final bus = RingVehicle(
          host: town,
          kind: VehicleKind.bus,
          lane: 0,
          along: 700,
          cruiseSpeed: 130,
          color: Colors.amber,
        );
        town.vehicles.add(bus);
        town.add(bus);
        final hero = game.player!;
        hero.position = Vector2(kFountainX - 150, kFountainY + 340);
        hero.previousPosition.setFrom(hero.position);
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump(const Duration(milliseconds: 16));

        game.hailVehicle();
        for (var i = 0; i < 1500 && game.ridePhase != RidePhase.booking; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(game.ridePhase, RidePhase.booking);
        final dest = game.rideOffer!.destinations.firstWhere(
          (d) => d.id == kBillboardFountainId,
        );
        expect(game.confirmRide(dest.id).ok, isTrue);
        var frames = 0;
        while (game.ridePhase != RidePhase.idle && frames < 4000) {
          await tester.pump(const Duration(milliseconds: 50));
          frames++;
        }
        expect(game.ridePhase, RidePhase.idle);
        expect(hero.hidden, isFalse);
        // The player steps out inside the fountain plaza, beside the basin.
        expect(
          centerDistance(hero.position.x, hero.position.y),
          inInclusiveRange(kFountainBasinRadius, kFountainPlazaRadius),
        );
        expect(messages.any((m) => m.contains('arrived')), isTrue);
        // Reaching the fountain counts as a fountain ride and a bus ride.
        expect(
          rideEvents,
          containsAll([
            'ride.hail',
            'ride.finish',
            'ride.fountain',
            'ride.bus',
          ]),
        );
        expect(rideEvents, isNot(contains('ride.stop_early')));

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 16));
      },
    );

    testWidgets('a finished shuttle van ride records the van mission event', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800 * 3, 360 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      var wallet = 500;
      final messages = <String>[];
      final rideEvents = <String>[];
      final game = LifeGame(
        onNearestChanged: (_) {},
        onEnterLocation: (_) {},
        onOpenLocationMenu: (_) {},
        onLeftLocation: (_) {},
        onTalkTo: (_) {},
        onMessage: messages.add,
        walletBalance: () => wallet,
        chargeFare: (fare) {
          if (wallet < fare) return false;
          wallet -= fare;
          return true;
        },
        onRideEvent: rideEvents.add,
        random: Random(3),
      );
      await tester.pumpWidget(GameWidget(game: game));
      for (var i = 0; i < 60 && !game.isReady; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(game.isReady, isTrue);
      final town = game.town!;
      town.vehicles.clear();
      town.crossVehicles.clear();
      final van = RingVehicle(
        host: town,
        kind: VehicleKind.van,
        lane: 1,
        along: 700,
        cruiseSpeed: 150,
        color: const Color(0xFF7FD8C8),
      );
      town.vehicles.add(van);
      town.add(van);
      final hero = game.player!;
      final kerb = ringPointAt(kRingOuterSidewalkRadius - 14, 900);
      hero.position = Vector2(kerb.dx, kerb.dy);
      hero.previousPosition.setFrom(hero.position);
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 16));

      game.hailVehicle();
      for (var i = 0; i < 1500 && game.ridePhase != RidePhase.booking; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(game.ridePhase, RidePhase.booking);
      expect(game.rideOffer!.vehicleName, 'Shuttle Van');
      final dest = game.rideOffer!.destinations.firstWhere((d) => d.reachable);
      expect(game.confirmRide(dest.id).ok, isTrue);
      var frames = 0;
      while (game.ridePhase != RidePhase.idle && frames < 6000) {
        await tester.pump(const Duration(milliseconds: 50));
        frames++;
      }
      expect(game.ridePhase, RidePhase.idle);
      expect(hero.hidden, isFalse);
      expect(rideEvents, containsAll(['ride.hail', 'ride.finish', 'ride.van']));
      expect(rideEvents, isNot(contains('ride.bus')));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 16));
    });
  });
}
