import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/state/game_state.dart';
import '../services/audio_service.dart';
import '../services/save_service.dart';

/// Settings on one page: sound, orientation, automatic saving, and reset.
/// Below those are links to About, Terms of Service, and Privacy Policy.
///
/// Everything here is local to the device: the sound switch is persisted by
/// [AudioService] and the automatic save and reset action go through
/// [PrefsSaveService].
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final PrefsSaveService _save = PrefsSaveService();

  bool _sound = true;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _sound = AudioService().enabled;
    // main() initialises this, but the screen still works when opened
    // directly (tests, hot restart) before the singleton has read prefs.
    AudioService().init().then((_) {
      if (mounted) setState(() => _sound = AudioService().enabled);
    });
  }

  Future<void> _setSound(bool value) async {
    setState(() => _sound = value);
    HapticFeedback.selectionClick();
    if (value) AudioService().uiTap();
    await AudioService().setEnabled(value);
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String action,
    required Key actionKey,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: actionKey,
              style: FilledButton.styleFrom(
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(action),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  Future<void> _resetAll() async {
    final ok = await _confirm(
      title: 'Reset all progress?',
      message:
          'Your automatic save and the current session will be deleted. The '
          'game returns to the intro screen. This cannot be undone.',
      action: 'Reset everything',
      actionKey: const ValueKey('settings_confirm_reset'),
    );
    if (!ok) return;
    await _save.deleteSave();
    ref.read(gameStateProvider).reset();
    if (!mounted) return;
    HapticFeedback.heavyImpact();
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  void _open(String route) {
    HapticFeedback.selectionClick();
    Navigator.of(context).pushNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                _sectionTitle('Audio'),
                _panel(
                  children: [
                    SwitchListTile(
                      key: const ValueKey('settings_sound'),
                      secondary: Icon(
                        _sound
                            ? Icons.volume_up_rounded
                            : Icons.volume_off_rounded,
                        color: scheme.primary,
                      ),
                      title: const Text('Sound'),
                      subtitle: Text(
                        _sound
                            ? 'Sound and music are on.'
                            : 'Sound and music are muted.',
                      ),
                      value: _sound,
                      onChanged: _setSound,
                    ),
                    const Divider(height: 1),
                    const ListTile(
                      leading: Icon(Icons.screen_rotation_rounded),
                      title: Text('Orientation'),
                      subtitle: Text(
                        'Landscape only; it auto-rotates left or right.',
                      ),
                    ),
                  ],
                ),
                _sectionTitle('Saved progress'),
                _panel(
                  children: [
                    ListTile(
                      key: const ValueKey('settings_autosave'),
                      leading: Icon(
                        Icons.autorenew_rounded,
                        color: scheme.primary,
                      ),
                      title: const Text('Automatic saving'),
                      subtitle: const Text(
                        'Progress, money, inventory, and your position are saved '
                        'on this device as you play. Press Exit in the game to '
                        'save and return to the intro screen.',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    key: const ValueKey('settings_reset'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: scheme.error,
                      side: BorderSide(color: scheme.error.withAlpha(150)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    onPressed: _resetAll,
                    icon: const Icon(Icons.restart_alt_rounded),
                    label: const Text('Reset all progress'),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Reset all progress deletes the automatic save on this device. '
                  'This is permanent.',
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    key: const ValueKey('settings_about'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    onPressed: () => _open('/about'),
                    icon: const Icon(Icons.info_outline_rounded),
                    label: const Text('About'),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  runSpacing: 2,
                  children: [
                    TextButton(
                      key: const ValueKey('settings_terms'),
                      onPressed: () => _open('/terms'),
                      child: const Text('Terms of Service'),
                    ),
                    Text('·', style: TextStyle(color: scheme.onSurfaceVariant)),
                    TextButton(
                      key: const ValueKey('settings_privacy'),
                      onPressed: () => _open('/privacy'),
                      child: const Text('Privacy Policy'),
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
}
