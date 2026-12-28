import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifetrail/game/state/game_state.dart';
import 'package:lifetrail/models/game_time.dart';
import 'package:lifetrail/models/player_model.dart';
import 'package:lifetrail/screens/about_screen.dart';
import 'package:lifetrail/screens/legal_screens.dart';
import 'package:lifetrail/screens/settings_screen.dart';
import 'package:lifetrail/services/audio_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AudioService().enabled = true;
  });

  Future<void> pumpSettings(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          initialRoute: '/settings',
          routes: {
            '/': (_) => const Scaffold(body: Center(child: Text('Main menu'))),
            '/settings': (_) => const SettingsScreen(),
            '/about': (_) => const AboutScreen(),
            '/terms': (_) => const TermsOfServiceScreen(),
            '/privacy': (_) => const PrivacyPolicyScreen(),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sound switch persists through AudioService', (tester) async {
    await pumpSettings(tester);

    expect(AudioService().enabled, isTrue);
    await tester.tap(find.byKey(const ValueKey('settings_sound')));
    await tester.pumpAndSettle();

    expect(AudioService().enabled, isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(AudioService.prefsKey), isFalse);
  });

  testWidgets('settings shows game content directly with no tabs', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'lifetrail_save_slot1': jsonEncode({
        'player': {'money': 500},
        'time': {'day': 2, 'minutes': 420},
      }),
    });
    await pumpSettings(tester);

    expect(find.byType(TabBar), findsNothing);
    expect(find.byType(TabBarView), findsNothing);
    expect(find.text('Game'), findsNothing);
    expect(find.byKey(const ValueKey('settings_sound')), findsOneWidget);
    expect(find.byKey(const ValueKey('settings_autosave')), findsOneWidget);
    expect(find.text('Automatic saving'), findsOneWidget);
    expect(find.byKey(const ValueKey('settings_slot_slot1')), findsNothing);
    expect(find.text('Slot 1'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('about page shows the loaded life stats', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: AboutScreen())),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(AboutScreen)),
    );
    container
        .read(gameStateProvider)
        .loadSnapshot(
          player: const PlayerModel(health: 77, energy: 42, money: 1234),
          time: GameTime.morning(4),
          npcs: const {},
          quests: const {},
          flags: const {},
          inventory: const [],
        );
    await tester.pump();

    expect(find.text('YOUR LIFE SO FAR'), findsOneWidget);
    expect(find.text('77/100'), findsOneWidget);
    expect(find.text('42/100'), findsOneWidget);
    expect(find.text('\$1,234'), findsOneWidget);
    expect(find.text('Day'), findsOneWidget);
    expect(find.byKey(const ValueKey('about_no_game')), findsNothing);
  });

  testWidgets('About, Terms, and Privacy entries open their pages', (
    tester,
  ) async {
    await pumpSettings(tester);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('settings_about')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('settings_about')));
    await tester.pumpAndSettle();
    expect(find.byType(AboutScreen), findsOneWidget);
    expect(find.text('YOUR LIFE SO FAR'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('settings_terms')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('settings_terms')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('settings_terms_title')), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('settings_privacy')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('settings_privacy')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('privacy_policy_title')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reset all clears the auto save and legacy slots', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'lifetrail_autosave': jsonEncode({'player': {}, 'time': {}}),
      'lifetrail_save_slot1': jsonEncode({'player': {}, 'time': {}}),
      'lifetrail_save_slot2': jsonEncode({'player': {}, 'time': {}}),
    });
    await pumpSettings(tester);

    await tester.tap(find.byKey(const ValueKey('settings_reset')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings_confirm_reset')));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('lifetrail_autosave'), isFalse);
    for (final slot in ['slot1', 'slot2', 'slot3']) {
      expect(prefs.containsKey('lifetrail_save_$slot'), isFalse);
    }
    expect(find.text('Main menu'), findsOneWidget);
  });

  testWidgets('fits a compact landscape phone without overflowing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800 * 3, 360 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await pumpSettings(tester);
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('settings_privacy')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
