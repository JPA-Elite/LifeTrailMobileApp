import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifetrail/game/world/pedestrian.dart';
import 'package:lifetrail/game/world/town_world.dart';
import 'package:lifetrail/game/world/umbrella.dart';
import 'package:lifetrail/game/weather.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('townspeople vary in umbrella colour, style and size', () {
    final designs = <String>{};
    final colors = <int>{};
    final styles = <UmbrellaStyle>{};
    for (var i = 0; i < 30; i++) {
      final d = UmbrellaDesign.fromSeed(i * 7919 + 13);
      designs.add(
        '${d.style}-${d.color.toARGB32()}-${d.size.toStringAsFixed(2)}',
      );
      colors.add(d.color.toARGB32());
      styles.add(d.style);
    }
    expect(colors.length, greaterThan(4));
    expect(styles.length, greaterThan(2));
    expect(designs.length, greaterThan(10));
    for (final d in [
      for (var i = 0; i < 30; i++) UmbrellaDesign.fromSeed(i * 7919 + 13),
    ]) {
      expect(d.size, inInclusiveRange(0.85, 1.25));
    }
  });

  test('umbrella opens when rain starts and closes when it stops', () {
    final walker = Pedestrian(
      spawn: Vector2(500, 400),
      target: Vector2(900, 400),
      random: Random(4),
      shirt: Colors.blue,
      walkSpeed: 60,
    );
    expect(walker.umbrellaOpen, 0);

    walker.setWeatherExposure(rain: 1, wind: 0.5);
    for (var i = 0; i < 30; i++) {
      walker.update(1 / 30);
    }
    expect(walker.umbrellaOpen, closeTo(1.0, 0.01));
    // The canopy leans with the wind and walking direction.
    expect(walker.umbrellaTilt, isNot(0));

    // The walker keeps moving with the umbrella up instead of stopping.
    expect(walker.position.x, greaterThan(500));

    // Rain stops: the umbrella closes again.
    walker.setWeatherExposure(rain: 0, wind: 0);
    for (var i = 0; i < 30; i++) {
      walker.update(1 / 30);
    }
    expect(walker.umbrellaOpen, closeTo(0.0, 0.01));
  });

  test('rain never opens an umbrella for someone indoors', () {
    final walker = Pedestrian(
      spawn: Vector2(500, 400),
      target: Vector2(500, 400),
      random: Random(4),
      shirt: Colors.blue,
    );
    walker.goEnterBuilding(Vector2(500, 400), buildingId: 'mall');
    walker.enterNow();
    expect(walker.isHidden, isTrue);
    walker.setWeatherExposure(rain: 1, wind: 0);
    for (var i = 0; i < 20; i++) {
      walker.update(0.05);
    }
    expect(walker.umbrellaOpen, 0);
  });

  test('TownWorld feeds rain to walkers and opens their umbrellas', () {
    final town = TownWorld(onNearestChanged: (_) {}, random: Random(11));
    // Unmounted towns have no spawned crowd yet: add two walkers by hand.
    final a = Pedestrian(
      spawn: Vector2(400, 300),
      target: Vector2(400, 300),
      random: Random(1),
      shirt: Colors.blue,
    );
    final b = Pedestrian(
      spawn: Vector2(900, 300),
      target: Vector2(900, 300),
      random: Random(2),
      shirt: Colors.red,
    );
    town.pedestrians.addAll([a, b]);
    // Drive the weather like LifeGame does each frame.
    town.setWeather(TownWeather.rain, 1.0);
    expect(town.rainAmount, 1.0);
    for (var i = 0; i < 40; i++) {
      town.update(1 / 30);
      a.update(1 / 30);
      b.update(1 / 30);
    }
    for (final walker in [a, b]) {
      expect(walker.umbrellaOpen, closeTo(1.0, 0.02));
    }
    town.setWeather(TownWeather.sunny, 1.0);
    expect(town.rainAmount, 0.0);
    for (var i = 0; i < 40; i++) {
      town.update(1 / 30);
      a.update(1 / 30);
      b.update(1 / 30);
    }
    for (final walker in [a, b]) {
      expect(walker.umbrellaOpen, closeTo(0.0, 0.02));
    }
  });

  test('painting an umbrella at every opening amount draws without errors', () {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 200, 400),
      Paint()..color = Colors.white,
    );
    for (final style in UmbrellaStyle.values) {
      final design = UmbrellaDesign(
        style: style,
        color: const Color(0xFFD64541),
        accent: const Color(0xFFF7E7CE),
      );
      for (final open in const [0.0, 0.2, 0.5, 1.0]) {
        paintUmbrella(
          canvas,
          width: 44,
          height: 96,
          design: design,
          open: open,
          tilt: -0.4,
          sway: 0.3,
        );
        canvas.translate(44, 0);
      }
      canvas.translate(-44 * 4, 100);
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(220, 420);
    final bytes = image.toByteData();
    expect(bytes, isNotNull);
  });

  test('rain lightning flashes sometimes and fades away', () {
    var thunder = 0;
    final weather = WeatherSystem(random: Random(1), onThunder: () => thunder++)
      ..setWeather(TownWeather.rain);
    var brightest = 0.0;
    for (var i = 0; i < 3000; i++) {
      weather.update(0.05);
      if (weather.lightningFlash > brightest) {
        brightest = weather.lightningFlash;
      }
    }
    expect(thunder, greaterThan(0));
    expect(brightest, greaterThan(0.5));
    // A flash is brief: it is gone again shortly after a strike.
    weather.setWeather(TownWeather.rain);
    var sawFlash = false;
    for (var i = 0; i < 400 && !sawFlash; i++) {
      weather.update(0.05);
      sawFlash = weather.lightningFlash > 0.2;
    }
    expect(sawFlash, isTrue);
    for (var i = 0; i < 30; i++) {
      weather.update(0.05);
    }
    expect(weather.lightningFlash, 0);
  });

  test('spring petals paint in the top view with a map camera', () {
    final weather = WeatherSystem(random: Random(1))
      ..setWeather(TownWeather.spring);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 800, 360),
      Paint()..color = Colors.white,
    );
    weather.paint(
      canvas,
      const Size(800, 360),
      4.2,
      view: const WeatherView(
        topDown: true,
        camX: 1600,
        camY: 430,
        topDownZoom: 0.625,
      ),
    );
    final image = recorder.endRecording().toImageSync(800, 360);
    expect(image.toByteData(), isNotNull);
  });

  test(
    'top view weather stays fixed to the town when the camera moves',
    () async {
      Future<List<int>> paint(TownWeather kind, double camX) async {
        final weather = WeatherSystem(random: Random(1))..setWeather(kind);
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        weather.paint(
          canvas,
          const Size(800, 360),
          4.2,
          view: WeatherView(
            topDown: true,
            camX: camX,
            camY: 0,
            topDownZoom: 0.625,
          ),
        );
        final image = recorder.endRecording().toImageSync(800, 360);
        final bytes = await image.toByteData();
        return bytes!.buffer.asUint8List();
      }

      for (final kind in [
        TownWeather.cloudy,
        TownWeather.rain,
        TownWeather.snow,
        TownWeather.windy,
        TownWeather.spring,
      ]) {
        final a = await paint(kind, 0);
        final b = await paint(kind, 160);
        var diff = 0;
        for (var i = 0; i < a.length; i++) {
          if (a[i] != b[i]) diff++;
        }
        // A screen-locked effect would look identical after only moving the
        // map camera. World-anchored particles shift with the town instead.
        expect(
          diff,
          greaterThan(200),
          reason: '${kind.name} moved with screen',
        );
      }
    },
  );

  test('a gate opens for a visiting townsperson and closes again', () {
    final town = TownWorld(onNearestChanged: (_) {}, random: Random(3));
    final gate = town.gates.first;
    // The player is far away, so only the walker flag can open the gate.
    for (var i = 0; i < 20; i++) {
      gate.updateState(0.05, 99999, 99999, walkerNear: true);
    }
    expect(gate.allowsEntry, isTrue);
    expect(gate.openAmount, closeTo(1.0, 0.01));
    expect(gate.blocks, isFalse);

    for (var i = 0; i < 30; i++) {
      gate.updateState(0.05, 99999, 99999);
    }
    expect(gate.allowsEntry, isFalse);
    expect(gate.blocks, isTrue);
  });

  test('NPC building visits keep identity, activity and return outside', () {
    final ped = Pedestrian(
      spawn: Vector2(600, 400),
      target: Vector2(600, 400),
      random: Random(5),
      shirt: const Color(0xFFCC4125),
      walkSpeed: 60,
    );
    final shirt = ped.shirt;
    final umbrella = ped.umbrella;
    ped.goEnterBuilding(Vector2(640, 430), buildingId: 'mall');
    expect(ped.targetBuildingId, 'mall');
    ped.enterNow();
    expect(ped.isHidden, isTrue);
    expect(ped.insideLocationId, 'mall');
    expect(insideActivitiesFor('mall'), contains(ped.insideActivity));

    // Still inside after a few seconds: they stay in the simulation.
    for (var i = 0; i < 20; i++) {
      ped.update(0.1);
    }
    expect(ped.isHidden, isTrue);
    expect(ped.insideLocationId, 'mall');

    // After the visit ends they come back out with the same look.
    for (var i = 0; i < 260; i++) {
      ped.update(0.1);
    }
    expect(ped.isHidden, isFalse);
    expect(ped.insideLocationId, isNull);
    expect(ped.insideActivity, isEmpty);
    expect(ped.shirt, shirt);
    expect(ped.umbrella, same(umbrella));
  });

  test('town keeps occupants of a building in the crowd list', () {
    final town = TownWorld(onNearestChanged: (_) {}, random: Random(8));
    final walker = Pedestrian(
      spawn: Vector2(700, 500),
      target: Vector2(700, 500),
      random: Random(9),
      shirt: Colors.green,
    );
    walker.goEnterBuilding(Vector2(700, 500), buildingId: 'supermarket');
    walker.enterNow();
    town.pedestrians.add(walker);
    expect(town.occupantsOf('supermarket'), contains(walker));
    expect(town.occupantsOf('mall'), isNot(contains(walker)));
    expect(town.indoorVisitorCount, 1);
    expect(town.pedestrians, contains(walker));
  });

  test('EntranceGate keeps its default player-only behaviour', () {
    final town = TownWorld(onNearestChanged: (_) {}, random: Random(2));
    final gate = town.gates.first;
    gate.updateState(0.05, gate.doorX, gate.gateY);
    expect(gate.allowsEntry, isTrue);
  });
}
