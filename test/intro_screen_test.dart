import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifetrail/game/state/game_state.dart';
import 'package:lifetrail/game/weather.dart';
import 'package:lifetrail/screens/legal_screens.dart';
import 'package:lifetrail/screens/main_menu_screen.dart';
import 'package:lifetrail/widgets/game_hud.dart';
import 'package:shared_preferences/shared_preferences.dart';

void useLandscapePhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(800 * 3, 360 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

Future<void> pumpIntro(WidgetTester tester, {List<NavigatorObserver>? observers}) async {
  useLandscapePhone(tester);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        initialRoute: '/',
        navigatorObservers: observers ?? const [],
        routes: {
          '/': (_) => const MainMenuScreen(),
          '/game': (_) => const Scaffold(body: Center(child: Text('GAME'))),
          '/settings': (_) =>
              const Scaffold(body: Center(child: Text('SETTINGS'))),
          '/terms': (_) => const TermsOfServiceScreen(),
          '/privacy': (_) => const PrivacyPolicyScreen(),
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Intro screen', () {
    testWidgets('shows Continue, header settings icon, legal links, no slots', (
      tester,
    ) async {
      await pumpIntro(tester);

      expect(find.byKey(const ValueKey('intro_continue')), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
      expect(find.byKey(const ValueKey('intro_settings')), findsOneWidget);
      expect(find.byKey(const ValueKey('intro_terms')), findsOneWidget);
      expect(find.byKey(const ValueKey('intro_privacy')), findsOneWidget);
      expect(find.text('Terms of Service'), findsOneWidget);
      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Slots'), findsNothing);
      expect(find.textContaining('Slot '), findsNothing);
      expect(find.text('New Game'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('settings icon opens the existing settings screen', (
      tester,
    ) async {
      await pumpIntro(tester);

      await tester.tap(find.byKey(const ValueKey('intro_settings')));
      await tester.pumpAndSettle();
      expect(find.text('SETTINGS'), findsOneWidget);
    });

    testWidgets('legal links open their pages and back returns to intro', (
      tester,
    ) async {
      await pumpIntro(tester);

      await tester.tap(find.byKey(const ValueKey('intro_terms')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('settings_terms_title')), findsOneWidget);
      expect(find.textContaining('Terms of Service'), findsWidgets);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('intro_continue')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('intro_privacy')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('privacy_policy_title')), findsOneWidget);
    });

    testWidgets('Continue with no save starts a new game', (tester) async {
      await pumpIntro(tester);

      await tester.tap(find.byKey(const ValueKey('intro_continue')));
      await tester.pumpAndSettle();

      expect(find.text('GAME'), findsOneWidget);
      final container = ProviderScope.containerOf(
        tester.element(find.text('GAME')),
      );
      final gs = container.read(gameStateProvider);
      expect(gs.isLoaded, isTrue);
      expect(gs.player.money, 500);
      expect(gs.time.day, 1);
      expect(gs.resumeWorld, isNull);
      expect(gs.inventory.any((e) => e.itemId == 'bread'), isTrue);
    });

    testWidgets('Continue restores saved progress and world position', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'lifetrail_autosave': jsonEncode({
          'version': 2,
          'player': {
            'money': 4321,
            'health': 60,
            'energy': 45,
            'happiness': 90,
            'intelligence': 22,
            'strength': 18,
            'charm': 15,
            'education': 33,
            'locationId': 'school',
            'shirtIndex': 2,
            'shortsIndex': 1,
          },
          'time': {'day': 9, 'minutes': 615},
          'npcs': {'alex': 55},
          'quests': {},
          'flags': {'debt_paid': 1, 'bank_balance': 999},
          'inventory': [
            {'itemId': 'bread', 'count': 3},
            {'itemId': 'apple', 'count': 2},
          ],
          'weather': 'rain',
          'chapter': 3,
          'world': {
            'inside': true,
            'locationId': 'school',
            'x': 123.5,
            'y': 456.25,
            'yaw': 1.2,
            'firstPerson': false,
          },
          'savedAt': '2026-12-27T12:00:00.000',
        }),
      });
      await pumpIntro(tester);

      await tester.tap(find.byKey(const ValueKey('intro_continue')));
      await tester.pumpAndSettle();

      expect(find.text('GAME'), findsOneWidget);
      final container = ProviderScope.containerOf(
        tester.element(find.text('GAME')),
      );
      final gs = container.read(gameStateProvider);
      expect(gs.player.money, 4321);
      expect(gs.player.health, 60);
      expect(gs.player.shirtIndex, 2);
      expect(gs.player.shortsIndex, 1);
      expect(gs.player.education, 33);
      expect(gs.player.locationId, 'school');
      expect(gs.time.day, 9);
      expect(gs.time.minutes, 615);
      expect(gs.flags['debt_paid'], 1);
      expect(gs.flags['bank_balance'], 999);
      expect(gs.chapter, 3);
      expect(gs.weather, 'rain');
      expect(gs.npcs['alex']?.relationship, 55);
      expect(gs.itemCount('bread'), 3);
      expect(gs.itemCount('apple'), 2);
      final resume = gs.resumeWorld;
      expect(resume, isNotNull);
      expect(resume!.interiorId, 'school');
      expect(resume.x, 123.5);
      expect(resume.y, 456.25);
      expect(resume.yaw, 1.2);
      expect(resume.firstPerson, isFalse);
    });

    testWidgets('corrupt save falls back to a new game', (tester) async {
      SharedPreferences.setMockInitialValues({
        'lifetrail_autosave': 'not valid json',
      });
      await pumpIntro(tester);

      await tester.tap(find.byKey(const ValueKey('intro_continue')));
      await tester.pumpAndSettle();

      expect(find.text('GAME'), findsOneWidget);
      final container = ProviderScope.containerOf(
        tester.element(find.text('GAME')),
      );
      final gs = container.read(gameStateProvider);
      expect(gs.player.money, 500);
      expect(gs.resumeWorld, isNull);
    });
  });

  group('Privacy Policy page', () {
    testWidgets('lists all 15 sections and real-data statements', (
      tester,
    ) async {
      useLandscapePhone(tester);
      await tester.pumpWidget(const MaterialApp(home: PrivacyPolicyScreen()));
      await tester.pumpAndSettle();

      for (final title in [
        '1. Introduction',
        '2. Information We Collect',
        '3. Information Stored Locally on Your Device',
        '4. Game Progress and Save Data',
        '5. Personal Information and Account Information',
        '6. Device Information and Technical Data',
        '7. How We Use Information',
        '8. Data Storage and Security',
        '9. Third-Party Services and Integrations',
        '10. Data Sharing and Disclosure',
        '11. Data Retention',
        '12. User Rights and Data Deletion',
        "13. Children's Privacy",
        '14. Changes to This Privacy Policy',
        '15. Contact Information',
      ]) {
        expect(find.text(title), findsOneWidget, reason: title);
      }
      expect(find.textContaining('does not collect any personal information'), findsOneWidget);
      expect(find.textContaining('single local'), findsOneWidget);
      expect(find.textContaining('to be provided'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });

  group('Main game third card', () {
    testWidgets('shows Exit control and no Save button', (tester) async {
      useLandscapePhone(tester);
      var exits = 0;
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: Stack(
                children: [
                  GameHud(
                    onExit: () => exits++,
                    weather: TownWeather.rain,
                    belowLeft: const SizedBox(width: 130, height: 48),
                    belowRight: const SizedBox(width: 168, height: 120),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('hud_exit')), findsOneWidget);
      expect(find.text('Exit'), findsOneWidget);
      expect(find.byIcon(Icons.logout_rounded), findsOneWidget);
      expect(find.byIcon(Icons.save_rounded), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey('hud_exit')));
      await tester.pump();
      expect(exits, 1);
    });
  });
}
