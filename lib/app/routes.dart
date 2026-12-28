import 'package:flutter/material.dart';
import '../screens/main_menu_screen.dart';
import '../screens/game_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/about_screen.dart';
import '../screens/legal_screens.dart';

class Routes {
  static const mainMenu = '/';
  static const game = '/game';
  static const settings = '/settings';
  static const about = '/about';
  static const terms = '/terms';
  static const privacy = '/privacy';

  static Map<String, WidgetBuilder> get table => {
    mainMenu: (_) => const MainMenuScreen(),
    game: (_) => const GameScreen(),
    settings: (_) => const SettingsScreen(),
    about: (_) => const AboutScreen(),
    terms: (_) => const TermsOfServiceScreen(),
    privacy: (_) => const PrivacyPolicyScreen(),
  };
}
