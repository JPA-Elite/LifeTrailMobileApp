import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifetrail/game/life_game.dart';

Future<void> _pumpFrames(WidgetTester tester, int frames) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<void> _dragStick(WidgetTester tester, Offset delta) async {
  const joystick = Offset(24 + 64.0, 360 - 24 - 64.0);
  final gesture = await tester.startGesture(joystick);
  await tester.pump(const Duration(milliseconds: 16));
  // Several small moves so Flame's drag recognizer registers a real drag.
  for (var i = 0; i < 6; i++) {
    await gesture.moveBy(delta / 6);
    await tester.pump(const Duration(milliseconds: 16));
  }
  await _pumpFrames(tester, 12);
  await gesture.up();
  await tester.pump(const Duration(milliseconds: 16));
}

void main() {
  testWidgets('first-person look drag moves the scene with the finger', (
    tester,
  ) async {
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
      random: Random(7),
    );
    await tester.pumpWidget(GameWidget(game: game));
    for (var i = 0; i < 60 && !game.isReady; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await _pumpFrames(tester, 10);

    // Drag up: the scene slides up, tilting the view down (pitch positive).
    game.setViewPitch(0);
    game.setViewYaw(0);
    game.panBy(const Offset(0, -100));
    await _pumpFrames(tester, 40);
    expect(game.viewPitch, greaterThan(0.2));

    // Drag down: the scene slides down, tilting the view up (pitch negative).
    game.setViewPitch(0);
    game.panBy(const Offset(0, 100));
    await _pumpFrames(tester, 40);
    expect(game.viewPitch, lessThan(-0.2));

    // Drag right: the scene slides right, turning the view left (yaw negative).
    game.setViewYaw(0);
    game.panBy(const Offset(100, 0));
    await _pumpFrames(tester, 40);
    expect(game.viewYaw, lessThan(-0.2));

    // Drag left: the scene slides left, turning the view right (yaw positive).
    game.setViewYaw(0);
    game.panBy(const Offset(-100, 0));
    await _pumpFrames(tester, 40);
    expect(game.viewYaw, greaterThan(0.2));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 16));
  });

  testWidgets('inside buildings the stick and minimap follow the view', (
    tester,
  ) async {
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
      random: Random(7),
    );
    await tester.pumpWidget(GameWidget(game: game));
    for (var i = 0; i < 60 && !game.isReady; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await _pumpFrames(tester, 10);

    await game.enterLocation('home');
    await _pumpFrames(tester, 5);
    final spawn = game.player!.position.clone();

    void resetAtSpawn(double yaw) {
      game.player!.position.setFrom(spawn);
      game.player!.previousPosition.setFrom(spawn);
      game.setViewYaw(yaw);
    }

    // Facing north: stick up walks north (y decreases) and the map dot moves
    // north too.
    resetAtSpawn(0);
    await _pumpFrames(tester, 2);
    await _dragStick(tester, const Offset(0, -60));
    final north = game.player!.position.clone();
    expect(north.y, lessThan(spawn.y - 5));
    expect((north.x - spawn.x).abs(), lessThan(1));
    expect(game.playerMapPosition.value.y, lessThan(spawn.y - 5));
    expect(game.miniMapScene.value.title, 'Home');

    // Facing east: stick up walks east (+x).
    resetAtSpawn(pi / 2);
    await _pumpFrames(tester, 2);
    await _dragStick(tester, const Offset(0, -60));
    final east = game.player!.position.clone();
    expect(east.x, greaterThan(spawn.x + 5));
    expect((east.y - spawn.y).abs(), lessThan(1));

    // Facing south: stick up walks south (+y).
    resetAtSpawn(pi);
    await _pumpFrames(tester, 2);
    await _dragStick(tester, const Offset(0, -60));
    final south = game.player!.position.clone();
    expect(south.y, greaterThan(spawn.y + 5));
    expect((south.x - spawn.x).abs(), lessThan(1));

    // Facing west: stick up walks west (-x).
    resetAtSpawn(-pi / 2);
    await _pumpFrames(tester, 2);
    await _dragStick(tester, const Offset(0, -60));
    final west = game.player!.position.clone();
    expect(west.x, lessThan(spawn.x - 5));
    expect((west.y - spawn.y).abs(), lessThan(1));

    // Facing east: pushing the stick right sidesteps south (+y), so the
    // stick's right is always the view's right.
    resetAtSpawn(pi / 2);
    await _pumpFrames(tester, 2);
    await _dragStick(tester, const Offset(60, 0));
    final right = game.player!.position.clone();
    expect(right.y, greaterThan(spawn.y + 5));
    expect((right.x - spawn.x).abs(), lessThan(1));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 16));
  });
}
