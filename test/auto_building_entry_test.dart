import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifetrail/game/life_game.dart';
import 'package:lifetrail/game/world/interactable.dart';
import 'package:lifetrail/game/world/interior_data.dart';
import 'package:lifetrail/game/world/interior_world.dart';
import 'package:lifetrail/game/world/pedestrian.dart';
import 'package:lifetrail/game/world/town_world.dart';

Future<void> _pumpFrames(WidgetTester tester, int frames) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<LifeGame> _bootGame(
  WidgetTester tester, {
  required List<String> entered,
  required List<String> messages,
  void Function(Interactable?)? onNearest,
}) async {
  tester.view.physicalSize = const Size(800 * 3, 360 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final game = LifeGame(
    onNearestChanged: onNearest ?? (_) {},
    onEnterLocation: entered.add,
    onOpenLocationMenu: (_) {},
    onLeftLocation: (_) {},
    onTalkTo: (_) {},
    onMessage: messages.add,
    random: Random(7),
  );
  await tester.pumpWidget(GameWidget(game: game));
  for (var i = 0; i < 60 && !game.isReady; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
  expect(game.isReady, isTrue);
  game.setFirstPerson(false);
  return game;
}

Future<void> _disposeGame(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 16));
}

void main() {
  testWidgets('standing at an open entrance never pulls the player inside', (
    tester,
  ) async {
    final entered = <String>[];
    final messages = <String>[];
    final game = await _bootGame(
      tester,
      entered: entered,
      messages: messages,
    );
    final town = game.town!;
    final home = town.buildingById('home')!;
    // The player starts on the home doorstep; the gate opens on its own.
    await _pumpFrames(tester, 90);
    expect(home.entranceGate!.allowsEntry, isTrue);
    expect(game.isInsideBuilding, isFalse);
    expect(entered, isEmpty);
    await _disposeGame(tester);
  });

  testWidgets('walking into an open doorway enters the building automatically', (
    tester,
  ) async {
    final entered = <String>[];
    final messages = <String>[];
    final game = await _bootGame(
      tester,
      entered: entered,
      messages: messages,
    );
    final town = game.town!;
    final home = town.buildingById('home')!;
    // Wait for the gate to swing open at the doorstep.
    await _pumpFrames(tester, 70);
    expect(home.entranceGate!.allowsEntry, isTrue);

    // Push the joystick right (east): toward the home door on its west wall.
    const joystick = Offset(24 + 64.0, 360 - 24 - 64.0);
    final gesture = await tester.startGesture(joystick);
    await tester.pump(const Duration(milliseconds: 16));
    for (var i = 0; i < 8; i++) {
      await gesture.moveBy(const Offset(8, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    for (var i = 0; i < 150 && !game.isInsideBuilding; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 16));

    expect(game.isInsideBuilding, isTrue);
    expect(game.currentLocationId, 'home');
    expect(entered, contains('home'));
    expect(game.activeWorld, isA<InteriorWorld>());
    await _disposeGame(tester);
  });

  testWidgets('a closed door rejects automatic entry with a message', (
    tester,
  ) async {
    final entered = <String>[];
    final messages = <String>[];
    final game = await _bootGame(
      tester,
      entered: entered,
      messages: messages,
    );
    // The town is open for entry but force the home door shut.
    game.canEnterLocation = (_) => false;
    game.locationBlockedMessage = (id) => 'The $id is closed right now.';
    await _pumpFrames(tester, 70);
    const joystick = Offset(24 + 64.0, 360 - 24 - 64.0);
    final gesture = await tester.startGesture(joystick);
    await tester.pump(const Duration(milliseconds: 16));
    for (var i = 0; i < 8; i++) {
      await gesture.moveBy(const Offset(8, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await _pumpFrames(tester, 60);
    await gesture.up();
    expect(game.isInsideBuilding, isFalse);
    expect(entered, isEmpty);
    expect(messages.any((m) => m.contains('closed right now')), isTrue);
    await _disposeGame(tester);
  });

  testWidgets('building doors show no manual Enter popup near them', (
    tester,
  ) async {
    final entered = <String>[];
    final messages = <String>[];
    Interactable? nearest;
    final game = await _bootGame(
      tester,
      entered: entered,
      messages: messages,
      onNearest: (n) => nearest = n,
    );
    final town = game.town!;
    final home = town.buildingById('home')!;
    // The gate is wide open and the player stands on the doorstep.
    await _pumpFrames(tester, 70);
    expect(home.entranceGate!.allowsEntry, isTrue);
    expect(nearest, isNot(isA<BuildingBlock>()));
    expect(nearest?.interactLabel ?? '', isNot(startsWith('Enter ')));
    expect(entered, isEmpty);
    await _disposeGame(tester);
  });

  testWidgets('walking past an open door never pulls the player inside', (
    tester,
  ) async {
    final entered = <String>[];
    final messages = <String>[];
    final game = await _bootGame(
      tester,
      entered: entered,
      messages: messages,
    );
    final town = game.town!;
    final home = town.buildingById('home')!;
    await _pumpFrames(tester, 70);
    expect(home.entranceGate!.allowsEntry, isTrue);

    // Slide sideways along the pavement across the doorway zone: the feet
    // overlap it, but the walk is not aimed at the door.
    const joystick = Offset(24 + 64.0, 360 - 24 - 64.0);
    final gesture = await tester.startGesture(joystick);
    await tester.pump(const Duration(milliseconds: 16));
    for (var i = 0; i < 8; i++) {
      await gesture.moveBy(const Offset(0, -8));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await _pumpFrames(tester, 80);
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 16));
    expect(game.isInsideBuilding, isFalse);
    expect(entered, isEmpty);
    await _disposeGame(tester);
  });

  testWidgets('townspeople already inside appear as interior visitors', (
    tester,
  ) async {
    final entered = <String>[];
    final messages = <String>[];
    final game = await _bootGame(
      tester,
      entered: entered,
      messages: messages,
    );
    final town = game.town!;
    final visitor = Pedestrian(
      spawn: Vector2(1500, 1500),
      target: Vector2(1500, 1500),
      random: Random(5),
      shirt: const Color(0xFFCC4125),
      walkSpeed: 60,
    );
    visitor.goEnterBuilding(Vector2(1500, 1500), buildingId: 'home');
    visitor.enterNow();
    town.pedestrians.add(visitor);
    expect(town.occupantsOf('home'), contains(visitor));

    await game.enterLocation('home');
    await tester.pump(const Duration(milliseconds: 16));
    final room = game.activeWorld! as InteriorWorld;
    final layout = buildInterior('home', day: game.gameDay);
    expect(room.npcBlocks.length, layout.npcs.length + 1);
    expect(room.visitors.length, 1);
    expect(room.visitors.single.shirt, visitor.shirt.toARGB32());
    expect(
      room.visitors.single.message,
      contains(visitor.insideActivity),
    );

    // Leaving keeps the visitor in the town crowd (no duplication/loss).
    await game.exitLocation();
    await tester.pump(const Duration(milliseconds: 16));
    expect(town.pedestrians, contains(visitor));
    expect(visitor.isHidden, isTrue);
    await _disposeGame(tester);
  });
}
