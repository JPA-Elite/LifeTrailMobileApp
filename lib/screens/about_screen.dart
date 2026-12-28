import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/state/game_state.dart';

/// Standalone About page. Shows app information and, when a session is
/// loaded, live stats from the current life.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  static const String _version = '0.1.0';

  String _money(int value) => value.toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (match) => '${match[1]},',
  );

  String _titleCase(String value) {
    if (value.isEmpty) return value;
    return value
        .split(RegExp(r'[_\s]+'))
        .map(
          (word) => word.isEmpty
              ? word
              : '${word[0].toUpperCase()}${word.substring(1)}',
        )
        .join(' ');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final game = ref.watch(gameStateProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                const SizedBox(height: 6),
                Center(
                  child: Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: scheme.primaryContainer,
                    ),
                    child: Icon(
                      Icons.hiking_rounded,
                      size: 42,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Center(
                  child: Text(
                    'Life Trail',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                  ),
                ),
                Center(
                  child: Text(
                    'Version $_version · Original offline life simulation',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Life Trail is a small, hand-built life simulation. Walk around '
                  'town, meet neighbours, work, study, cook, decorate, browse '
                  'the RetroWeb on the living-room television, and take each '
                  'day at your own pace.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 18),
                _sectionTitle('Your life so far'),
                if (!game.isLoaded)
                  Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      key: const ValueKey('about_no_game'),
                      leading: Icon(
                        Icons.nights_stay_outlined,
                        color: scheme.primary,
                      ),
                      title: const Text('No game in progress'),
                      subtitle: const Text(
                        'Start or continue a life from the intro screen to see '
                        'live health, energy, money, and time here.',
                      ),
                    ),
                  )
                else
                  _panel(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _stat(
                              scheme,
                              Icons.calendar_today_rounded,
                              'Day',
                              '${game.time.day}',
                            ),
                            _stat(
                              scheme,
                              Icons.schedule_rounded,
                              'Time',
                              '${game.time.weekdayLabel} '
                                  '${game.time.clockLabel}',
                            ),
                            _stat(
                              scheme,
                              Icons.auto_stories_rounded,
                              'Chapter',
                              '${game.chapter}',
                            ),
                            _stat(
                              scheme,
                              Icons.favorite_rounded,
                              'Health',
                              '${game.player.health}/100',
                            ),
                            _stat(
                              scheme,
                              Icons.bolt_rounded,
                              'Energy',
                              '${game.player.energy}/100',
                            ),
                            _stat(
                              scheme,
                              Icons.sentiment_satisfied_alt_rounded,
                              'Happiness',
                              '${game.player.happiness}/100',
                            ),
                            _stat(
                              scheme,
                              Icons.payments_rounded,
                              'Money',
                              '\$${_money(game.player.money)}',
                            ),
                            _stat(
                              scheme,
                              Icons.school_rounded,
                              'Education',
                              '${game.player.education}',
                            ),
                            _stat(
                              scheme,
                              Icons.place_rounded,
                              'Location',
                              _titleCase(game.player.locationId),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 10),
                _sectionTitle('Credits'),
                _panel(
                  children: const [
                    ListTile(
                      leading: Icon(Icons.brush_rounded),
                      title: Text('An original game'),
                      subtitle: Text(
                        'All characters, art, writing, and stories in Life '
                        'Trail are original. No third-party characters or '
                        'assets are used.',
                      ),
                    ),
                    Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.code_rounded),
                      title: Text('Built with Flutter and Flame'),
                      subtitle: Text(
                        'A single-player project made for quiet afternoons and '
                        'small screens.',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 6, left: 4),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  Widget _panel({required List<Widget> children}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }

  Widget _stat(ColorScheme scheme, IconData icon, String label, String value) {
    return Container(
      width: 152,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withAlpha(140),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: scheme.primary),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
