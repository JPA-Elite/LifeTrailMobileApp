import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifetrail/game/life_game.dart';
import 'package:lifetrail/game/state/game_state.dart';
import 'package:lifetrail/game/weather.dart';
import 'package:lifetrail/screens/game_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('rain prompt, umbrella, health drain and clock tick', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800 * 3, 360 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: GameScreen())),
    );
    LifeGame? game;
    for (var i = 0; i < 120; i++) {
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
    final gs = container.read(gameStateProvider);
    await tester.pump();
    expect(
      find.text(
        'Day ${gs.time.day} · ${gs.time.weekdayLabel} · ${gs.time.clock12Label}',
      ),
      findsOneWidget,
    );
    expect(gs.time.clock12Label, endsWith('AM'));
    final startMinutes = gs.time.day * 1440 + gs.time.minutes;
    await tester.pump(const Duration(seconds: 3));
    final afterMinutes = gs.time.day * 1440 + gs.time.minutes;
    // Around 3 real seconds -> around 3 game minutes.
    expect(afterMinutes - startMinutes, greaterThanOrEqualTo(2));
    expect(afterMinutes - startMinutes, lessThanOrEqualTo(5));

    // Force rain: no prompt yet until a tick rebuilds.
    game!.weather.setWeather(TownWeather.rain);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Rain is falling. Use an umbrella!'), findsOneWidget);
    final hpBefore = gs.player.health;
    // 5 seconds without umbrella loses 1 HP.
    await tester.pump(const Duration(seconds: 5));
    expect(gs.player.health, lessThan(hpBefore));

    // Tap use umbrella -> prompt changes and health stops dropping.
    await tester.tap(find.byKey(const ValueKey('rain_umbrella_action')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Umbrella open'), findsOneWidget);
    expect(game.playerUmbrella, isTrue);
    await tester.pump(const Duration(milliseconds: 300));
    expect(game.player!.umbrella, greaterThan(0.2));
    final hpWithUmbrella = gs.player.health;
    await tester.pump(const Duration(seconds: 6));
    expect(gs.player.health, hpWithUmbrella);

    // Rain stops -> prompt tells to put it away.
    game.weather.setWeather(TownWeather.sunny);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Rain stopped. Stop using the umbrella.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('rain_umbrella_action')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.playerUmbrella, isFalse);
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(game.player!.umbrella, lessThan(0.02));

    // Enter a roofed building during rain: no prompt and no health loss.
    game.weather.setWeather(TownWeather.rain);
    await game.enterLocation('home');
    await tester.pump(const Duration(seconds: 1));
    expect(game.isShelteredFromRain, isTrue);
    expect(find.byKey(const ValueKey('rain_umbrella_prompt')), findsNothing);
    // A roofed building also keeps the top-view umbrella folded.
    game.setPlayerUmbrella(true);
    await tester.pump(const Duration(milliseconds: 300));
    expect(game.player!.umbrella, lessThan(0.02));
    game.setPlayerUmbrella(false);
    final hpInside = gs.player.health;
    await tester.pump(const Duration(seconds: 7));
    expect(gs.player.health, hpInside);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });
}
