import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifetrail/game/life_game.dart';
import 'package:lifetrail/game/state/game_state.dart';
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

  testWidgets('0 health outside brings an ambulance ride and hospital wake', (
    tester,
  ) async {
    final (game, gs) = await bootGame(tester);
    expect(find.byKey(const ValueKey('emergency_test_button')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('emergency_test_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(gs.player.health, 0);
    expect(find.byKey(const ValueKey('emergency_overlay')), findsOneWidget);
    expect(find.text('You collapse... everything goes dark.'), findsOneWidget);
    expect(find.byKey(const ValueKey('emergency_test_button')), findsNothing);

    var sawAmbulance = false;
    var sawRide = false;
    var sawRideCaption = false;
    var sawArriving = false;
    for (var i = 0; i < 300; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (find
          .text('An ambulance arrives. Paramedics rush to you.')
          .evaluate()
          .isNotEmpty) {
        sawAmbulance = true;
      }
      if (game.isEmergencyRide) sawRide = true;
      if (find.text('On the way to the Hospital...').evaluate().isNotEmpty) {
        sawRideCaption = true;
      }
      if (find.text('Arriving at the Hospital...').evaluate().isNotEmpty) {
        sawArriving = true;
      }
      if (find.byKey(const ValueKey('emergency_overlay')).evaluate().isEmpty) {
        break;
      }
    }

    expect(sawAmbulance, isTrue);
    expect(sawRide, isTrue);
    expect(sawRideCaption, isTrue);
    expect(sawArriving, isTrue);
    expect(game.isEmergencyRide, isFalse);
    expect(game.currentLocationId, 'hospital');
    expect(gs.player.health, 40);
    expect(find.byKey(const ValueKey('emergency_overlay')), findsNothing);
    expect(find.byKey(const ValueKey('emergency_test_button')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('0 health inside: NPCs carry player outside, then same ride', (
    tester,
  ) async {
    final (game, gs) = await bootGame(tester);
    await game.enterLocation('home');
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.currentLocationId, 'home');
    expect(game.isInsideBuilding, isTrue);

    await tester.tap(find.byKey(const ValueKey('emergency_test_button')));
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
    var sawWaitingOutside = false;
    var sawRide = false;
    for (var i = 0; i < 320; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (find
          .text('They carry you outside and call for help.')
          .evaluate()
          .isNotEmpty) {
        sawCarry = true;
      }
      if (!game.isInsideBuilding) leftBuilding = true;
      if (find
          .text('Outside, they stay with you. An ambulance is on its way.')
          .evaluate()
          .isNotEmpty) {
        sawWaitingOutside = true;
      }
      if (game.isEmergencyRide) sawRide = true;
      if (find.byKey(const ValueKey('emergency_overlay')).evaluate().isEmpty) {
        break;
      }
    }

    expect(sawCarry, isTrue);
    expect(leftBuilding, isTrue);
    expect(sawWaitingOutside, isTrue);
    expect(sawRide, isTrue);
    expect(game.isEmergencyRide, isFalse);
    expect(game.currentLocationId, 'hospital');
    expect(gs.player.health, 40);
    expect(gs.player.health, greaterThan(0));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });
}
