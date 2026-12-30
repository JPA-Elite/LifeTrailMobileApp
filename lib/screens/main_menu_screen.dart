import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../game/state/game_snapshot.dart';
import '../game/state/game_state.dart';
import '../services/game_data_service.dart';
import '../services/save_service.dart';
import '../models/game_time.dart';
import '../models/item_model.dart';
import '../models/player_model.dart';
import '../models/quest_model.dart';
import '../widgets/intro_backdrop.dart';

class MainMenuScreen extends ConsumerStatefulWidget {
  const MainMenuScreen({super.key});

  @override
  ConsumerState<MainMenuScreen> createState() => _MainMenuState();
}

class _MainMenuState extends ConsumerState<MainMenuScreen> {
  final _save = PrefsSaveService();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    // Fullscreen: re-hide status/nav bars every time the menu shows
    // (dialogs and route pushes can reveal them).
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: const Color(0xFF2F3A2E),
      ),
    );
  }

  /// Continue loads the single automatic save. With no readable save it runs
  /// the new-game flow instead, so the button always has a clear result.
  Future<void> _continue() async {
    if (_loading) return;
    setState(() => _loading = true);
    HapticFeedback.selectionClick();
    try {
      await GameDataService().loadAll();
      final data = await _save.loadGame();
      if (!mounted) return;
      if (data == null) {
        final hadStored = await _save.hasStoredData();
        if (!mounted) return;
        if (hadStored) {
          _showMessage(
            'Saved progress could not be read. Starting a new game.',
          );
        }
        await _startNewGame();
        return;
      }
      try {
        _restoreFromSave(data);
      } catch (_) {
        if (!mounted) return;
        _showMessage('Saved progress could not be read. Starting a new game.');
        await _startNewGame();
        return;
      }
      if (mounted) Navigator.of(context).pushReplacementNamed('/game');
    } catch (_) {
      _showMessage('Could not load the game. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _startNewGame() async {
    await GameDataService().loadAll();
    final gs = ref.read(gameStateProvider);
    gs.reset();
    gs.loadSnapshot(
      player: const PlayerModel(),
      time: GameTime.morning(1),
      npcs: Map.of(GameDataService().npcs),
      quests: Map.of(GameDataService().quests),
      flags: {},
      inventory: [const InventoryStack('bread', 1)],
    );
    gs.ensureStarterPantry();
    if (mounted) Navigator.of(context).pushReplacementNamed('/game');
  }

  void _restoreFromSave(Map<String, dynamic> data) {
    final player = PlayerModel.fromJson(
      Map<String, dynamic>.from(data['player'] as Map),
    );
    final time = GameTime.fromJson(
      Map<String, dynamic>.from(data['time'] as Map),
    );

    final rels = data['npcs'] is Map
        ? Map<String, dynamic>.from(data['npcs'] as Map)
        : const <String, dynamic>{};
    final questsRaw = data['quests'] is Map
        ? Map<String, dynamic>.from(data['quests'] as Map)
        : const <String, dynamic>{};
    // Building quests are generated per save, so restore every saved quest
    // as it was: completed ones stay in the log and active ones keep their
    // progress in flags.
    final quests = <String, QuestModel>{};
    for (final entry in questsRaw.entries) {
      final saved = entry.value;
      if (saved is! Map) continue;
      try {
        quests[entry.key] = QuestModel.fromJson(
          Map<String, dynamic>.from(saved),
        );
      } catch (_) {
        // Skip a damaged quest instead of losing the whole save.
      }
    }
    // Any hand-written catalog quest not in the save is still offered.
    for (final entry in GameDataService().quests.entries) {
      quests.putIfAbsent(entry.key, () => entry.value);
    }

    final flags = <String, int>{};
    final flagsRaw = data['flags'];
    if (flagsRaw is Map) {
      for (final entry in flagsRaw.entries) {
        final value = entry.value;
        if (value is num) flags[entry.key.toString()] = value.toInt();
      }
    }

    final inventory = <InventoryStack>[];
    final invRaw = data['inventory'];
    if (invRaw is List) {
      for (final entry in invRaw) {
        if (entry is! Map) continue;
        try {
          inventory.add(
            InventoryStack.fromJson(Map<String, dynamic>.from(entry)),
          );
        } catch (_) {
          // Skip a damaged stack instead of losing the whole save.
        }
      }
    }

    WorldSaveState? resume;
    final worldRaw = data['world'];
    if (worldRaw is Map) {
      try {
        resume = WorldSaveState.fromJson(
          Map<String, dynamic>.from(worldRaw),
        );
      } catch (_) {
        resume = null;
      }
    }

    final gs = ref.read(gameStateProvider);
    gs.loadSnapshot(
      player: player,
      time: time,
      npcs: Map.of(GameDataService().npcs).map(
        (k, v) => MapEntry(
          k,
          v.copyWith(relationship: (rels[k] as num?)?.toInt() ?? 0),
        ),
      ),
      quests: quests,
      flags: flags,
      inventory: inventory,
      weather: data['weather'] as String? ?? 'sunny',
      chapter: (data['chapter'] as num?)?.toInt() ?? 1,
      resumeWorld: resume,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: false,
      backgroundColor: const Color(0xFF12291F),
      body: Stack(
        children: [
          const Positioned.fill(child: IntroBackdrop()),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _headerCard(context),
                      const SizedBox(height: 18),
                      _continueButton(),
                      const SizedBox(height: 12),
                      _legalLinks(context),
                      const SizedBox(height: 8),
                      const _AutoSaveHint(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _headerCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(120),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              'assets/images/lifetrail.webp',
              width: 72,
              height: 72,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'LIFE TRAIL',
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                      color: Colors.white,
                    ),
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'An original small-town life simulator',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12.5,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _HeaderSettingsButton(
            onPressed: () => Navigator.of(context).pushNamed('/settings'),
          ),
        ],
      ),
    );
  }

  Widget _continueButton() {
    const ink = Color(0xFF3A2C26);
    const gold = Color(0xFFFFD966);
    return Material(
      color: gold,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('intro_continue'),
        onTap: _loading ? null : _continue,
        splashColor: Colors.black.withValues(alpha: 0.12),
        highlightColor: Colors.black.withValues(alpha: 0.06),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.black.withAlpha(20),
                  shape: BoxShape.circle,
                ),
                child: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: ink,
                        ),
                      )
                    : const Icon(
                        Icons.play_arrow_rounded,
                        color: ink,
                        size: 24,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _loading ? 'Loading…' : 'Continue',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: ink,
                      ),
                    ),
                    Text(
                      _loading
                          ? 'Restoring your saved progress'
                          : 'Pick up where you left off',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: ink.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
              if (!_loading)
                Icon(
                  Icons.chevron_right_rounded,
                  color: ink.withValues(alpha: 0.65),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _legalLinks(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      runSpacing: 2,
      children: [
        _LegalLink(
          key: const ValueKey('intro_terms'),
          label: 'Terms of Service',
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.of(context).pushNamed('/terms');
          },
        ),
        Container(
          width: 3.5,
          height: 3.5,
          decoration: const BoxDecoration(
            color: Colors.white54,
            shape: BoxShape.circle,
          ),
        ),
        _LegalLink(
          key: const ValueKey('intro_privacy'),
          label: 'Privacy Policy',
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.of(context).pushNamed('/privacy');
          },
        ),
      ],
    );
  }
}

/// Compact gear inside the header card, on the far right and vertically
/// centred, with hover/pressed feedback and a comfortable tap area.
class _HeaderSettingsButton extends StatefulWidget {
  final VoidCallback onPressed;

  const _HeaderSettingsButton({required this.onPressed});

  @override
  State<_HeaderSettingsButton> createState() => _HeaderSettingsButtonState();
}

class _HeaderSettingsButtonState extends State<_HeaderSettingsButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Settings',
      child: Semantics(
        button: true,
        label: 'Settings',
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _hovered
                  ? Colors.white.withValues(alpha: 0.22)
                  : Colors.white.withValues(alpha: 0.10),
              shape: BoxShape.circle,
              border: Border.all(
                color: _hovered ? const Color(0x99FFD966) : Colors.white24,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const ValueKey('intro_settings'),
                customBorder: const CircleBorder(),
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.onPressed();
                },
                splashColor: const Color(0x44FFD966),
                highlightColor: const Color(0x22FFD966),
                child: const Center(
                  child: Icon(
                    Icons.settings_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Text link (not a button) for the legal pages, with subtle hover and tap
/// feedback.
class _LegalLink extends StatefulWidget {
  final String label;
  final VoidCallback onTap;

  const _LegalLink({
    super.key,
    required this.label,
    required this.onTap,
  });

  @override
  State<_LegalLink> createState() => _LegalLinkState();
}

class _LegalLinkState extends State<_LegalLink> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final color = _hovered ? const Color(0xFFFFE9A8) : const Color(0xFFFFF3D6);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          hoverColor: Colors.white.withValues(alpha: 0.10),
          splashColor: Colors.white.withValues(alpha: 0.12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Text(
              widget.label,
              style: TextStyle(
                color: color,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                decoration: TextDecoration.underline,
                decorationColor: color.withValues(alpha: 0.75),
                decorationThickness: 1.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AutoSaveHint extends StatelessWidget {
  const _AutoSaveHint();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.autorenew_rounded, color: Colors.white60, size: 13),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            'Progress saves automatically on this device',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.68),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
