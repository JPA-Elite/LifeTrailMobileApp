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

  testWidgets('0 energy: a stranger gives food and water, energy returns', (
    tester,
  ) async {
    final (game, gs) = await bootGame(tester);
    expect(find.byKey(const ValueKey('energy_test_button')), findsOneWidget);
    expect(find.byKey(const ValueKey('happiness_test_button')), findsOneWidget);
    final startLocation = game.currentLocationId;

    await tester.tap(find.byKey(const ValueKey('energy_test_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(gs.player.energy, 0);
    expect(find.byKey(const ValueKey('emergency_overlay')), findsOneWidget);
    expect(
      find.text('You are exhausted... your legs give way.'),
      findsOneWidget,
    );

    var sawApproach = false;
    var sawWater = false;
    var sawFood = false;
    var sawStandUp = false;
    for (var i = 0; i < 220; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (find.text('Someone hurries over to you...').evaluate().isNotEmpty) {
        sawApproach = true;
      }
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
    expect(sawWater, isTrue);
    expect(sawFood, isTrue);
    expect(sawStandUp, isTrue);
    expect(game.currentLocationId, startLocation);
    expect(gs.player.energy, 40);
    expect(game.isEmergencyLocked, isFalse);
    expect(find.byKey(const ValueKey('emergency_overlay')), findsNothing);
    expect(find.byKey(const ValueKey('energy_test_button')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('0 happiness: someone sits beside you and encourages you', (
    tester,
  ) async {
    final (game, gs) = await bootGame(tester);
    final startLocation = game.currentLocationId;

    await tester.tap(find.byKey(const ValueKey('happiness_test_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(gs.player.happiness, 0);
    expect(find.byKey(const ValueKey('emergency_overlay')), findsOneWidget);
    expect(
      find.text('Your heart feels heavy... you sink to the floor.'),
      findsOneWidget,
    );

    var sawSit = false;
    var sawComfort = false;
    var sawEncourage = false;
    var sawStandUp = false;
    for (var i = 0; i < 220; i++) {
      await tester.pump(const Duration(milliseconds: 100));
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
    expect(sawSit, isTrue);
    expect(sawComfort, isTrue);
    expect(sawEncourage, isTrue);
    expect(sawStandUp, isTrue);
    expect(game.currentLocationId, startLocation);
    expect(gs.player.happiness, 40);
    expect(game.isEmergencyLocked, isFalse);
    expect(find.byKey(const ValueKey('emergency_overlay')), findsNothing);
    expect(find.byKey(const ValueKey('happiness_test_button')), findsOneWidget);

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

    await tester.tap(find.byKey(const ValueKey('energy_test_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(gs.player.energy, 0);

    // During the help scene the body lies on the ground in the top view.
    var sawCollapsed = false;
    var sawStandingUp = false;
    for (var i = 0; i < 220; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      final collapse = game.player?.collapse ?? 0;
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
    expect(sawCollapsed, isTrue);
    expect(sawStandingUp, isTrue);
    expect(gs.player.energy, 40);
    expect(game.player?.collapse ?? 0, 0);
    expect(game.isEmergencyLocked, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });
}
