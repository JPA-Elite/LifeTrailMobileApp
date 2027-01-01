import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifetrail/game/life_game.dart';
import 'package:lifetrail/game/state/game_state.dart';
import 'package:lifetrail/game/world/helper_npc.dart';
import 'package:lifetrail/models/quest_model.dart';
import 'package:lifetrail/screens/game_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<(LifeGame, GameState)> bootGame(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800 * 3, 360 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: GameScreen())),
    );
    LifeGame? game;
    for (var i = 0; i < 160; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      final widgets = tester.widgetList<GameWidget>(
        find.byWidgetPredicate((w) => w is GameWidget),
      );
      if (widgets.isEmpty) continue;
      final g = widgets.first.game;
      if (g is LifeGame && g.isReady) {
        game = g;
        break;
      }
    }
    expect(game, isNotNull);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(GameScreen)),
    );
    return (game!, container.read(gameStateProvider));
  }

  testWidgets('0 energy: a stranger gives food and water, energy returns', (
    tester,
  ) async {
    final (game, gs) = await bootGame(tester);
    final startLocation = game.currentLocationId;
    gs.quests['world_energy_test'] = const QuestModel(
      id: 'world_energy_test',
      title: 'Zero Energy Help',
      description: 'Reach 0 energy and finish the helper scene.',
      npcId: '',
      status: QuestStatus.active,
      objectives: [
        QuestObjective(
          id: 'o1',
          description: 'Reach 0 energy and finish the helper scene',
          event: 'emergency.energy',
        ),
      ],
    );

    gs.changeEnergy(-gs.player.energy);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(gs.player.energy, 0);
    expect(find.byKey(const ValueKey('emergency_overlay')), findsOneWidget);
    expect(
      find.text('You are exhausted... your legs give way.'),
      findsOneWidget,
    );
    // A real NPC is added to the world and walks toward the player.
    expect(game.hasHelper, isTrue);
    final helper = game.activeWorld!.children.whereType<HelperNpc>().single;
    expect(helper.energy, isTrue);
    final startDist = helper.position.distanceTo(game.player!.position);
    expect(startDist, greaterThan(80));

    var sawApproach = false;
    var sawWater = false;
    var sawFood = false;
    var sawStandUp = false;
    var sawArrived = false;
    var sawBottle = false;
    var sawFoodProp = false;
    for (var i = 0; i < 260; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (find.text('Someone hurries over to you...').evaluate().isNotEmpty) {
        sawApproach = true;
      }
      if (game.isHelperArrived) {
        sawArrived = true;
        expect(helper.sitting, isTrue);
        expect(helper.position.distanceTo(game.player!.position), lessThan(90));
      }
      if (helper.bottleAmount > 0.5) sawBottle = true;
      if (helper.foodAmount > 0.5) sawFoodProp = true;
      if (find
          .text('"Here, drink some water. Slowly."')
          .evaluate()
          .isNotEmpty) {
        sawWater = true;
      }
      if (find
          .text('"Now eat a little. You need your strength."')
          .evaluate()
          .isNotEmpty) {
        sawFood = true;
      }
      if (find
          .text('You feel stronger. You slowly get back on your feet.')
          .evaluate()
          .isNotEmpty) {
        sawStandUp = true;
      }
      if (find.byKey(const ValueKey('emergency_overlay')).evaluate().isEmpty) {
        break;
      }
    }
    expect(sawApproach, isTrue);
    expect(sawArrived, isTrue);
    expect(sawBottle, isTrue);
    expect(sawFoodProp, isTrue);
    expect(sawWater, isTrue);
    expect(sawFood, isTrue);
    expect(sawStandUp, isTrue);
    expect(game.currentLocationId, startLocation);
    expect(gs.player.energy, 40);
    expect(gs.quests['world_energy_test']!.status, QuestStatus.completed);
    expect(game.isEmergencyLocked, isFalse);
    expect(find.byKey(const ValueKey('emergency_overlay')), findsNothing);

    // The helper walks away and leaves the world after the scene.
    for (var i = 0; i < 160 && game.hasHelper; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(game.hasHelper, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('0 happiness: someone sits beside you and encourages you', (
    tester,
  ) async {
    final (game, gs) = await bootGame(tester);
    final startLocation = game.currentLocationId;
    gs.quests['world_happiness_test'] = const QuestModel(
      id: 'world_happiness_test',
      title: 'Zero Mood Help',
      description: 'Reach 0 happiness and finish the cheering scene.',
      npcId: '',
      status: QuestStatus.active,
      objectives: [
        QuestObjective(
          id: 'o1',
          description: 'Reach 0 happiness and finish the cheering scene',
          event: 'emergency.happiness',
        ),
      ],
    );

    gs.addHappiness(-gs.player.happiness);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(gs.player.happiness, 0);
    expect(find.byKey(const ValueKey('emergency_overlay')), findsOneWidget);
    expect(
      find.text('Your heart feels heavy... you sink to the floor.'),
      findsOneWidget,
    );
    expect(game.hasHelper, isTrue);
    final helper = game.activeWorld!.children.whereType<HelperNpc>().single;
    expect(helper.energy, isFalse);

    var sawSit = false;
    var sawComfort = false;
    var sawEncourage = false;
    var sawStandUp = false;
    var sawArrived = false;
    for (var i = 0; i < 260; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (game.isHelperArrived && helper.sitting) {
        sawArrived = true;
        expect(helper.position.distanceTo(game.player!.position), lessThan(90));
      }
      if (find
          .text('Someone sits down on the floor beside you.')
          .evaluate()
          .isNotEmpty) {
        sawSit = true;
      }
      if (find
          .text('"It\'s okay. Take your time. I\'m right here."')
          .evaluate()
          .isNotEmpty) {
        sawComfort = true;
      }
      if (find
          .text('"You are not alone. One small step is enough."')
          .evaluate()
          .isNotEmpty) {
        sawEncourage = true;
      }
      if (find
          .text('You feel a little lighter. You slowly stand up.')
          .evaluate()
          .isNotEmpty) {
        sawStandUp = true;
      }
      if (find.byKey(const ValueKey('emergency_overlay')).evaluate().isEmpty) {
        break;
      }
    }
    expect(sawArrived, isTrue);
    expect(sawSit, isTrue);
    expect(sawComfort, isTrue);
    expect(sawEncourage, isTrue);
    expect(sawStandUp, isTrue);
    expect(game.currentLocationId, startLocation);
    // The mission reward adds 2 happiness after the scene restores 40.
    expect(gs.player.happiness, 42);
    expect(gs.quests['world_happiness_test']!.status, QuestStatus.completed);
    expect(game.isEmergencyLocked, isFalse);
    expect(find.byKey(const ValueKey('emergency_overlay')), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('energy help works in top view and the player stands back up', (
    tester,
  ) async {
    final (game, gs) = await bootGame(tester);
    await tester.tap(find.byKey(const ValueKey('view-toggle')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.firstPerson, isFalse);

    gs.changeEnergy(-gs.player.energy);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(gs.player.energy, 0);

    // During the help scene the body lies on the ground in the top view and
    // the helper walks over in the world.
    final helper = game.activeWorld!.children.whereType<HelperNpc>().single;
    var sawHelperWalk = false;
    var sawArrived = false;
    var sawCollapsed = false;
    var sawStandingUp = false;
    for (var i = 0; i < 260; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      final collapse = game.player?.collapse ?? 0;
      if (!sawArrived &&
          helper.position.distanceTo(game.player!.position) < 150) {
        sawHelperWalk = true;
      }
      if (game.isHelperArrived && helper.sitting) sawArrived = true;
      if (find
              .text('"Now eat a little. You need your strength."')
              .evaluate()
              .isNotEmpty &&
          collapse > 0.95) {
        sawCollapsed = true;
      }
      if (find
              .text('You feel stronger. You slowly get back on your feet.')
              .evaluate()
              .isNotEmpty &&
          collapse > 0.05 &&
          collapse < 0.95) {
        sawStandingUp = true;
      }
      if (find.byKey(const ValueKey('emergency_overlay')).evaluate().isEmpty) {
        break;
      }
    }
    expect(sawHelperWalk, isTrue);
    expect(sawArrived, isTrue);
    expect(sawCollapsed, isTrue);
    expect(sawStandingUp, isTrue);
    expect(gs.player.energy, 40);
    expect(game.player?.collapse ?? 0, 0);
    expect(game.isEmergencyLocked, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });
}
