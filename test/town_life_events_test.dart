import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart' hide DayPeriod;
import 'package:flutter_test/flutter_test.dart';
import 'package:lifetrail/game/life_game.dart';
import 'package:lifetrail/game/world/map_data.dart';
import 'package:lifetrail/game/world/vehicle.dart';
import 'package:lifetrail/game/weather.dart';
import 'package:lifetrail/models/game_time.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('flashlight on and timed flashlight events fire at night', (
    tester,
  ) async {
    final events = <String>[];
    final game = await _readyGame(tester, onWorldEvent: events.add);

    // The flashlight only works at night.
    game.setPlayerFlashlight(true);
    expect(game.playerFlashlight, isFalse);
    expect(events, isEmpty);

    game.setDayPeriod(DayPeriod.night);
    game.setPlayerFlashlight(true);
    expect(game.playerFlashlight, isTrue);
    expect(events, ['flashlight.on']);

    // 61 seconds on: every duration milestone fires once.
    for (var i = 0; i < 1220; i++) {
      game.update(0.05);
    }
    expect(
      events,
      containsAllInOrder([
        'flashlight.on',
        'flashlight.5s',
        'flashlight.15s',
        'flashlight.30s',
        'flashlight.60s',
      ]),
    );

    // Turning it off resets the timer; turning it on again reports on.
    game.setPlayerFlashlight(false);
    game.setPlayerFlashlight(true);
    expect(
      events.where((e) => e == 'flashlight.on').length,
      2,
      reason: 'each switch-on counts',
    );
  });

  testWidgets('opening the umbrella in rain records the rain event', (
    tester,
  ) async {
    final events = <String>[];
    final game = await _readyGame(tester, onWorldEvent: events.add);

    game.weather.setWeather(TownWeather.rain);
    game.setPlayerUmbrella(true);
    expect(events, ['umbrella.rain']);

    // Opening it outside rain does not count.
    game.setPlayerUmbrella(false);
    game.weather.setWeather(TownWeather.sunny);
    events.clear();
    game.setPlayerUmbrella(true);
    expect(events, isEmpty);
  });

  testWidgets('walking around the fountain reports timed walk events', (
    tester,
  ) async {
    final events = <String>[];
    final game = await _readyGame(tester, onWorldEvent: events.add);
    final town = game.town!;
    for (final v in town.vehicles) {
      v.speed = 0;
      v.position = Vector2(-5000, -5000);
    }
    final hero = game.player!;
    hero.running = false;
    final spot = Vector2(kFountainX + 130, kFountainY);
    for (var i = 0; i < 210; i++) {
      hero.position.setFrom(spot);
      hero.previousPosition.setFrom(spot);
      hero.moveInput = Vector2(1, 0);
      game.update(0.05);
    }
    expect(events, contains('fountain.walk_10s'));
    expect(events, isNot(contains('fountain.walk_20s')));
  });

  testWidgets('a vehicle hit reports the vehicle type and any hit', (
    tester,
  ) async {
    final events = <String>[];
    final game = await _readyGame(tester, onWorldEvent: events.add);
    final town = game.town!;
    for (final v in town.vehicles) {
      v.speed = 0;
      v.position = Vector2(-5000, -5000);
    }
    final vehicle = town.vehicles.first
      ..position = Vector2(1500, 470)
      ..speed = 120;
    final kind = vehicle.kind;
    final hero = game.player!;
    hero.position = Vector2(1500, 470);
    hero.previousPosition.setFrom(hero.position);
    hero.moveInput = Vector2.zero();

    game.update(1 / 60);
    expect(events, contains('crash.${vehicleMissionKey(kind)}'));
    expect(events, contains('crash.any'));
  });
}

Future<LifeGame> _readyGame(
  WidgetTester tester, {
  void Function(String event)? onWorldEvent,
}) async {
  tester.view.physicalSize = const Size(800 * 3, 360 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final game = LifeGame(
    onNearestChanged: (_) {},
    onEnterLocation: (_) {},
    onOpenLocationMenu: (_) {},
    onLeftLocation: (_) {},
    onTalkTo: (_) {},
    onMessage: (_) {},
    onWorldEvent: onWorldEvent,
    random: Random(7),
  );
  await tester.pumpWidget(GameWidget(game: game));
  for (var i = 0; i < 80 && !game.isReady; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
  expect(game.isReady, isTrue);
  game.joystick = null;
  return game;
}
