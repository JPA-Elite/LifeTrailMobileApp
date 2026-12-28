import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifetrail/game/life_game.dart';
import 'package:lifetrail/game/state/game_snapshot.dart';

Future<void> _pumpFrames(WidgetTester tester, int frames) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<LifeGame> _readyGame(WidgetTester tester) async {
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
  await _pumpFrames(tester, 5);
  return game;
}

void main() {
  testWidgets('restores town position, heading, look tilt and view mode', (
    tester,
  ) async {
    final source = await _readyGame(tester);
    expect(source.firstPerson, isTrue);

    final target = source.town!.doorSpawn('school');
    source.player!.position.setFrom(target);
    source.player!.previousPosition.setFrom(target);
    source.setViewYaw(1.15);
    source.setViewPitch(0.25);

    final saved = source.saveWorldState()!;
    expect(saved['inside'], isFalse);
    expect(saved['locationId'], isNull);
    expect(saved['x'], closeTo(target.x, 0.01));
    expect(saved['y'], closeTo(target.y, 0.01));
    expect(saved['yaw'], closeTo(1.15, 0.001));
    expect(saved['firstPerson'], isTrue);

    final restored = WorldSaveState.fromJson(
      Map<String, dynamic>.from(saved),
    );
    final game = await _readyGame(tester);
    await game.restoreWorldState(restored);
    await _pumpFrames(tester, 3);

    expect(game.isInsideBuilding, isFalse);
    expect(game.player!.position.x, closeTo(target.x, 1.0));
    expect(game.player!.position.y, closeTo(target.y, 1.0));
    expect(game.viewYaw, closeTo(1.15, 0.01));
    expect(game.viewPitch, closeTo(0.25, 0.01));
    expect(game.firstPerson, isTrue);

    // Top-view saves keep the view mode too.
    game.setFirstPerson(false);
    final topSaved = WorldSaveState.fromJson(
      Map<String, dynamic>.from(game.saveWorldState()!),
    );
    expect(topSaved.firstPerson, isFalse);

    final third = await _readyGame(tester);
    await third.restoreWorldState(topSaved);
    await _pumpFrames(tester, 3);
    expect(third.firstPerson, isFalse);
    expect(third.player!.position.x, closeTo(target.x, 1.0));
    expect(third.player!.position.y, closeTo(target.y, 1.0));
  });

  testWidgets('restores a saved building interior and position', (
    tester,
  ) async {
    final source = await _readyGame(tester);
    await source.enterLocation('home');
    await _pumpFrames(tester, 3);
    expect(source.isInsideBuilding, isTrue);
    expect(source.currentLocationId, 'home');

    final spawn = source.player!.position.clone();
    final saved = source.saveWorldState()!;
    expect(saved['inside'], isTrue);
    expect(saved['locationId'], 'home');
    expect(saved['x'], closeTo(spawn.x, 0.01));
    expect(saved['y'], closeTo(spawn.y, 0.01));

    final target = await _readyGame(tester);
    expect(target.isInsideBuilding, isFalse);
    await target.restoreWorldState(
      WorldSaveState.fromJson(Map<String, dynamic>.from(saved)),
    );
    await _pumpFrames(tester, 3);

    expect(target.isInsideBuilding, isTrue);
    expect(target.currentLocationId, 'home');
    expect(target.player!.position.x, closeTo(spawn.x, 1.0));
    expect(target.player!.position.y, closeTo(spawn.y, 1.0));
  });
}
