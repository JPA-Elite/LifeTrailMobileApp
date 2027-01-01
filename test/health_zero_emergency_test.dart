import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifetrail/game/life_game.dart';
import 'package:lifetrail/game/state/game_state.dart';
import 'package:lifetrail/game/systems/transport_system.dart';
import 'package:lifetrail/models/quest_model.dart';
import 'package:lifetrail/screens/game_screen.dart';
import 'package:lifetrail/widgets/mini_map.dart';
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

  testWidgets('0 health outside: real ambulance arrives, full ride, hospital', (
    tester,
  ) async {
    final (game, gs) = await bootGame(tester);
    gs.quests['world_health_test'] = const QuestModel(
      id: 'world_health_test',
      title: 'Ambulance to Hospital',
      description: 'Ride the ambulance to the Hospital.',
      npcId: '',
      status: QuestStatus.active,
      objectives: [
        QuestObjective(
          id: 'o1',
          description: 'Collapse at 0 health and ride the ambulance',
          event: 'emergency.health',
        ),
      ],
    );
    gs.changeHealth(-gs.player.health);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(gs.player.health, 0);
    expect(find.byKey(const ValueKey('emergency_overlay')), findsOneWidget);
    expect(find.text('You collapse... everything goes dark.'), findsOneWidget);

    var sawAmbulance = false;
    var sawAmbulanceArrived = false;
    var sawRide = false;
    var sawRideGuide = false;
    var sawRideMiniMap = false;
    var sawRideCaption = false;
    var sawRideFinished = false;
    var sawArriving = false;
    for (var i = 0; i < 1000; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (game.hasEmergencyAmbulance) sawAmbulance = true;
      if (game.isEmergencyAmbulanceArrived) sawAmbulanceArrived = true;
      if (game.ridePhase == RidePhase.riding) sawRide = true;
      if (game.rideMapGuide.value != null) sawRideGuide = true;
      if (game.ridePhase == RidePhase.riding &&
          find.byType(MiniMap).evaluate().isNotEmpty) {
        sawRideMiniMap = true;
      }
      if (find
          .text('The ambulance arrives. Paramedics rush to you.')
          .evaluate()
          .isNotEmpty) {
        sawAmbulanceArrived = true;
      }
      if (find.text('On the way to the Hospital...').evaluate().isNotEmpty) {
        sawRideCaption = true;
      }
      if (game.isEmergencyRideArrived) sawRideFinished = true;
      if (find.text('Arriving at the Hospital...').evaluate().isNotEmpty) {
        sawArriving = true;
      }
      if (find.byKey(const ValueKey('emergency_overlay')).evaluate().isEmpty) {
        break;
      }
    }

    expect(sawAmbulance, isTrue);
    expect(sawAmbulanceArrived, isTrue);
    expect(sawRide, isTrue);
    expect(sawRideGuide, isTrue);
    expect(sawRideMiniMap, isTrue);
    expect(sawRideCaption, isTrue);
    expect(sawRideFinished, isTrue);
    expect(sawArriving, isTrue);
    expect(game.ridePhase, RidePhase.idle);
    expect(game.rideMapGuide.value, isNull);
    expect(game.currentLocationId, 'hospital');
    expect(gs.player.health, 40);
    expect(gs.quests['world_health_test']!.status, QuestStatus.completed);
    expect(find.byKey(const ValueKey('emergency_overlay')), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('0 health inside: carried out, then real ambulance and full ride', (
    tester,
  ) async {
    final (game, gs) = await bootGame(tester);
    await game.enterLocation('home');
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.currentLocationId, 'home');
    expect(game.isInsideBuilding, isTrue);

    gs.changeHealth(-gs.player.health);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(gs.player.health, 0);
    expect(find.byKey(const ValueKey('emergency_overlay')), findsOneWidget);
    expect(
      find.text('You feel faint... people nearby rush to help you.'),
      findsOneWidget,
    );

    var sawCarry = false;
    var leftBuilding = false;
    var sawAmbulance = false;
    var sawAmbulanceArrived = false;
    var sawRide = false;
    var sawRideGuide = false;
    var sawRideFinished = false;
    for (var i = 0; i < 1000; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (find
          .text('They carry you outside and call for help.')
          .evaluate()
          .isNotEmpty) {
        sawCarry = true;
      }
      if (!game.isInsideBuilding) leftBuilding = true;
      if (game.hasEmergencyAmbulance) sawAmbulance = true;
      if (game.isEmergencyAmbulanceArrived) sawAmbulanceArrived = true;
      if (game.ridePhase == RidePhase.riding) sawRide = true;
      if (game.rideMapGuide.value != null) sawRideGuide = true;
      if (game.isEmergencyRideArrived) sawRideFinished = true;
      if (find.byKey(const ValueKey('emergency_overlay')).evaluate().isEmpty) {
        break;
      }
    }

    expect(sawCarry, isTrue);
    expect(leftBuilding, isTrue);
    expect(sawAmbulance, isTrue);
    expect(sawAmbulanceArrived, isTrue);
    expect(sawRide, isTrue);
    expect(sawRideGuide, isTrue);
    expect(sawRideFinished, isTrue);
    expect(game.ridePhase, RidePhase.idle);
    expect(game.currentLocationId, 'hospital');
    expect(gs.player.health, 40);
    expect(gs.player.health, greaterThan(0));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });
}
