import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifetrail/game/life_game.dart';
import 'package:lifetrail/screens/game_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('view toggle is labelled, large, and switches views', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(800 * 3, 360 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: GameScreen())),
    );

    // Boot loads JSON assets and waits for Flame's onLoad.
    LifeGame? game;
    final gameWidgetFinder = find.byWidgetPredicate((w) => w is GameWidget);
    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (gameWidgetFinder.evaluate().isNotEmpty) {
        final g =
            (tester.widget(gameWidgetFinder) as GameWidget).game as LifeGame;
        if (g.isReady) {
          game = g;
          break;
        }
      }
    }
    expect(game, isNotNull, reason: 'game failed to boot in test');
    final readyGame = game!;
    await tester.pump(const Duration(milliseconds: 100));

    final toggle = find.byKey(const ValueKey('view-toggle'));
    expect(toggle, findsOneWidget);
    expect(tester.getSize(toggle).height, greaterThanOrEqualTo(44));
    expect(
      find.descendant(of: toggle, matching: find.text('First Person')),
      findsOneWidget,
    );
    expect(readyGame.firstPerson, isTrue);

    await tester.tap(toggle);
    await tester.pump(const Duration(milliseconds: 100));
    expect(readyGame.firstPerson, isFalse);
    expect(
      find.descendant(of: toggle, matching: find.text('Top View')),
      findsOneWidget,
    );

    await tester.tap(toggle);
    await tester.pump(const Duration(milliseconds: 100));
    expect(readyGame.firstPerson, isTrue);
    expect(
      find.descendant(of: toggle, matching: find.text('First Person')),
      findsOneWidget,
    );

    // Drain the toast timer and unmount cleanly.
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
