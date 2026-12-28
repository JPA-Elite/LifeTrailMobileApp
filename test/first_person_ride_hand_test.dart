import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/material.dart' hide DayPeriod;
import 'package:flutter_test/flutter_test.dart';
import 'package:lifetrail/game/systems/transport_system.dart';
import 'package:lifetrail/game/view/first_person_view.dart';
import 'package:lifetrail/game/weather.dart';
import 'package:lifetrail/game/world/map_data.dart';
import 'package:lifetrail/game/world/town_world.dart';
import 'package:lifetrail/game/world/vehicle.dart';
import 'package:lifetrail/models/game_time.dart';

const Size _screen = Size(800, 400);

bool _samePixels(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

Future<Uint8List> _renderPixels(
  FirstPersonView view,
  TownWorld town, {
  required Vector2 player,
  required double yaw,
  double hail = 0,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    Rect.fromLTWH(0, 0, _screen.width, _screen.height),
    Paint()..color = Colors.black,
  );
  view.render(
    canvas,
    screen: _screen,
    player: player,
    yaw: yaw,
    pitch: 0,
    time: 2.0,
    period: DayPeriod.afternoon,
    weather: TownWeather.sunny,
    hail: hail,
    town: town,
  );
  final image = await recorder.endRecording().toImage(
    _screen.width.toInt(),
    _screen.height.toInt(),
  );
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  return data!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('first-person hailing arm', () {
    test(
      'no arm is drawn by default; only the right arm shows on a hail',
      () async {
        final town = TownWorld(onNearestChanged: (_) {}, random: Random(3));
        final view = FirstPersonView();
        const top = 1000.0;
        final laneY = laneCenterY(top, 1);
        final player = Vector2(1600, laneY - 40);
        final yaw = pi / 2;

        // Warm up lazy asset decoding until two base renders are identical,
        // so the comparisons below see a settled town.
        var hidden = await _renderPixels(view, town, player: player, yaw: yaw);
        for (var i = 0; i < 20; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 60));
          final next = await _renderPixels(
            view,
            town,
            player: player,
            yaw: yaw,
          );
          final stable = _samePixels(hidden, next);
          hidden = next;
          if (stable) break;
        }
        final nearlyZero = await _renderPixels(
          view,
          town,
          player: player,
          yaw: yaw,
          hail: 0.0009,
        );
        expect(
          nearlyZero,
          hidden,
          reason: 'no arm pixels may appear while not hailing',
        );

        final raised = await _renderPixels(
          view,
          town,
          player: player,
          yaw: yaw,
          hail: 1,
        );
        var changed = 0;
        var minX = _screen.width.toInt();
        var maxX = 0;
        var minY = _screen.height.toInt();
        for (var y = 0; y < _screen.height.toInt(); y++) {
          for (var x = 0; x < _screen.width.toInt(); x++) {
            final i = (y * _screen.width.toInt() + x) * 4;
            if (hidden[i] != raised[i] ||
                hidden[i + 1] != raised[i + 1] ||
                hidden[i + 2] != raised[i + 2]) {
              changed++;
              if (x < minX) minX = x;
              if (x > maxX) maxX = x;
              if (y < minY) minY = y;
            }
          }
        }
        expect(changed, greaterThan(1500), reason: 'the raised arm must draw');
        // Everything that changed is on the right side of the view: the left
        // arm never appears and the centre of the view stays clear.
        expect(minX, greaterThan((_screen.width * 0.6).toInt()));
        // The hand reaches the upper half of the screen.
        expect(minY, lessThan((_screen.height * 0.5).toInt()));
      },
    );
  });

  group('passenger seat geometry', () {
    test('bus, van and cross-street van seats sit inside the cabin', () {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(5));
      const top = 380.0;
      final bus = VehicleComponent(
        host: town,
        kind: VehicleKind.bus,
        highwayTop: top,
        junction: 0,
        dir: 1,
        spawn: Vector2(1400, laneCenterY(top, 1)),
        cruiseSpeed: 130,
        color: Colors.amber,
      );
      final van = CrossStreetVehicle(
        host: town,
        kind: VehicleKind.van,
        streetLeft: kVerticalStreetLefts[1],
        dir: 1,
        spawn: Vector2(crossLaneCenterX(kVerticalStreetLefts[1], 1), 900),
        cruiseSpeed: 120,
        color: const Color(0xFF7FD8C8),
      );

      // Eastbound bus: seat ahead of centre, on the right (south) side, and
      // the camera looks east.
      final busSeat = bus.passengerSeatPoint;
      expect(busSeat.x, greaterThan(bus.position.x));
      expect(busSeat.x - bus.position.x, lessThan(bus.halfLen));
      expect(busSeat.y, greaterThan(bus.position.y));
      expect(busSeat.y - bus.position.y, lessThan(bus.size.y / 2));
      expect(bus.travelYaw, closeTo(pi / 2, 0.0001));
      expect(bus.passengerEyeHeight, greaterThan(20));
      expect(bus.passengerEyeHeight, lessThan(70));

      // Southbound van: seat ahead (south), right side is west (-x), and the
      // camera looks south.
      final vanSeat = van.passengerSeatPoint;
      expect(vanSeat.y, greaterThan(van.position.y));
      expect(vanSeat.y - van.position.y, lessThan(van.halfLen));
      expect(vanSeat.x, lessThan(van.position.x));
      expect(van.position.x - vanSeat.x, lessThan(van.size.x / 2));
      expect(van.travelYaw, closeTo(pi, 0.0001));
      expect(van.passengerEyeHeight, greaterThan(20));
      expect(van.passengerEyeHeight, lessThan(60));

      // Westbound and northbound point the other way.
      final west = VehicleComponent(
        host: town,
        kind: VehicleKind.bus,
        highwayTop: top,
        junction: 0,
        dir: -1,
        spawn: Vector2(1400, laneCenterY(top, -1)),
        cruiseSpeed: 130,
        color: Colors.amber,
      );
      expect(west.travelYaw, closeTo(-pi / 2, 0.0001));
      final north = CrossStreetVehicle(
        host: town,
        kind: VehicleKind.van,
        streetLeft: kVerticalStreetLefts[1],
        dir: -1,
        spawn: Vector2(crossLaneCenterX(kVerticalStreetLefts[1], -1), 900),
        cruiseSpeed: 120,
        color: const Color(0xFF7FD8C8),
      );
      expect(north.travelYaw, closeTo(0, 0.0001));
      expect(north.passengerSeatPoint.y, lessThan(north.position.y));
    });

    test('either view renders a seated ride frame without errors', () async {
      final town = TownWorld(onNearestChanged: (_) {}, random: Random(3));
      const top = 1000.0;
      final laneY = laneCenterY(top, 1);
      final bus = VehicleComponent(
        host: town,
        kind: VehicleKind.bus,
        highwayTop: top,
        junction: 0,
        dir: 1,
        spawn: Vector2(1600, laneY),
        cruiseSpeed: 130,
        color: Colors.amber,
      );
      town.vehicles.add(bus);
      final view = FirstPersonView();
      final ride = RideViewData(
        kind: bus.kind,
        color: bus.color,
        crossStreet: false,
        along: bus.position.x,
        laneCoord: laneY,
        dir: bus.dir,
        speed: 120,
        doorOpen: 0,
        destinationName: 'Plaza',
        vehicleName: 'School Bus',
        cameraPoint: bus.passengerSeatPoint,
        headingYaw: bus.travelYaw,
        eyeHeight: bus.passengerEyeHeight,
        vehicle: bus,
      );
      // Forward, side and turned-around views all render the seated cabin
      // cleanly (the passenger can look around inside the vehicle).
      for (final offset in const [0.0, pi / 2, -pi / 2, pi]) {
        final r = ui.PictureRecorder();
        final c = Canvas(r);
        view.render(
          c,
          screen: _screen,
          player: bus.passengerSeatPoint,
          yaw: bus.travelYaw + offset,
          pitch: offset == pi ? 0.4 : 0,
          time: 1.5,
          period: DayPeriod.afternoon,
          weather: TownWeather.rain,
          ride: ride,
          town: town,
        );
        final image = await r.endRecording().toImage(
          _screen.width.toInt(),
          _screen.height.toInt(),
        );
        expect(image.width, _screen.width.toInt());
        image.dispose();
      }
    });
  });
}
