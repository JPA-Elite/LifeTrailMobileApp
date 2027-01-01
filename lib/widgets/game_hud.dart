import 'package:flutter/material.dart' hide DayPeriod;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../game/state/game_state.dart';
import '../game/weather.dart';
import '../models/game_time.dart';
import 'stat_bar.dart';

/// Shared colours for the in-game HUD cards: dark indigo glass with a soft
/// white border and warm gold accents for money and icons.
const Color _hudCardTop = Color(0xCC38364F);
const Color _hudCardBottom = Color(0xCC1D1C2C);
const Color _hudBorder = Color(0x40FFFFFF);
const Color _hudGold = Color(0xFFFFD966);

class GameHud extends ConsumerWidget {
  /// Saves and returns to the intro screen (wired to GameScreen._exitToMenu).
  final VoidCallback? onExit;

  /// Optional widget tucked under the cards and aligned to the left,
  /// separated by the same 6px gap used between the three cards.
  final Widget? belowLeft;

  /// Optional widget tucked under the cards and aligned to the right,
  /// separated by the same 6px gap used between the three cards.
  final Widget? belowRight;

  /// Current town weather, shown as a small icon and label on the clock card.
  final TownWeather? weather;

  const GameHud({
    super.key,
    this.onExit,
    this.belowLeft,
    this.belowRight,
    this.weather,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameStateProvider);
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      // 2px top margin: the 3 cards sit almost flush against the top edge.
      // Side and bottom margins stay symmetric.
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 2, 18, 14),
        child: belowLeft == null && belowRight == null
            ? _cardsRow(state)
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _cardsRow(state),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: belowLeft == null
                        ? MainAxisAlignment.end
                        : MainAxisAlignment.spaceBetween,
                    children: [
                      if (belowLeft != null) Flexible(child: belowLeft!),
                      ?belowRight,
                    ],
                  ),
                ],
              ),
      ),
    );
  }

  Widget _cardsRow(GameState state) {
    return IntrinsicHeight(
      // Stretch + intrinsic height so all three cards are exactly
      // as tall as the tallest one. Previously the short left card
      // (date + money) left a big empty gap under it, which read as
      // "the left side is too spacious".
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Width is split with equal sides: left clock/money and
          // right skills share the same flex, center vitals
          // (HP/Energy/Happy) gets slightly more for its fixed bars.
          Expanded(flex: 3, child: _clockCard(state)),
          const SizedBox(width: 6),
          Expanded(flex: 4, child: _vitalsCard(state)),
          const SizedBox(width: 6),
          Expanded(flex: 3, child: _skillsCard(state)),
        ],
      ),
    );
  }

  /// Modern glass-style card: rounded corners, a soft forest-green gradient
  /// and a thin light border. Shared by all three HUD cards so they read as
  /// one matching set.
  Widget _cardShell({required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_hudCardTop, _hudCardBottom],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _hudBorder, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _clockCard(GameState state) {
    // Day scenario icon follows GameTime.period so the date/time readout
    // always matches the town + interior visuals.
    final periodIcon = switch (state.time.period) {
      DayPeriod.morning => Icons.wb_sunny_outlined,
      DayPeriod.afternoon => Icons.wb_sunny,
      DayPeriod.evening => Icons.wb_twilight,
      DayPeriod.night => Icons.nights_stay,
    };
    final clockColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Day ${state.time.day} · ${state.time.weekdayLabel} · ${state.time.clock12Label}',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 11,
            letterSpacing: 0.2,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Icon(periodIcon, color: _hudGold, size: 12),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                state.time.periodLabel,
                style: const TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                  fontSize: 10,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          state.pesoBalance,
          style: const TextStyle(
            color: _hudGold,
            fontWeight: FontWeight.w900,
            fontSize: 12,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
    final currentWeather = weather;
    if (currentWeather == null) {
      return _cardShell(child: clockColumn);
    }
    // The right quarter of the card is a small weather tile: its own sky
    // background, icon and full label, so the weather reads at a glance
    // without sharing a line with the wallet balance.
    return _cardShell(
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: 3, child: clockColumn),
            const SizedBox(width: 6),
            Expanded(flex: 1, child: _weatherTile(currentWeather)),
          ],
        ),
      ),
    );
  }

  /// Weather block for the right 25% of the clock card: a themed sky
  /// gradient (warm sun, blue rain, pink spring...) with a soft glow,
  /// the weather icon and the full weather label.
  Widget _weatherTile(TownWeather kind) {
    final (top, bottom) = _weatherGradient(kind);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [top, bottom],
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.36),
          width: 1,
        ),
      ),
      child: Stack(
        children: [
          // Soft glow in the corner gives the tile a lit-sky feel.
          Positioned(
            top: -12,
            right: -12,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.18),
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_weatherIcon(kind), color: Colors.white, size: 17),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      kind.label,
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 10.5,
                        letterSpacing: 0.4,
                        height: 1.0,
                        shadows: [
                          Shadow(
                            color: Color(0x66000000),
                            blurRadius: 2,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _vitalsCard(GameState state) {
    return _cardShell(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          StatBar(
            label: 'HP',
            icon: Icons.favorite_rounded,
            value: state.player.health,
            max: 100,
            color: const Color(0xFFFF6B6B),
          ),
          const SizedBox(height: 1),
          StatBar(
            label: 'Energy',
            icon: Icons.bolt_rounded,
            value: state.player.energy,
            max: 100,
            color: const Color(0xFF5FD68B),
          ),
          const SizedBox(height: 1),
          StatBar(
            label: 'Happy',
            icon: Icons.sentiment_satisfied_alt_rounded,
            value: state.player.happiness,
            max: 100,
            color: const Color(0xFFFFB454),
          ),
        ],
      ),
    );
  }

  Widget _skillsCard(GameState state) {
    return _cardShell(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: onExit == null ? 1 : 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Edu ${state.player.education} · Int ${state.player.intelligence}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'Str ${state.player.strength} · Chm ${state.player.charm}',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.white70,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (state.isDebtOverdue)
                  const Text(
                    'Debt overdue!',
                    style: TextStyle(
                      fontSize: 10,
                      color: Color(0xFFFF7B72),
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          if (onExit != null) ...[
            const SizedBox(width: 6),
            Expanded(flex: 1, child: _exitTile()),
          ],
        ],
      ),
    );
  }

  /// Exit control sized like the weather tile in the first card: it fills
  /// the right quarter of the skills card and the full inner card height.
  Widget _exitTile() {
    return Semantics(
      button: true,
      label: 'Exit game and save progress',
      child: Tooltip(
        message: 'Save and Exit',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: const ValueKey('hud_exit'),
            onTap: onExit,
            borderRadius: BorderRadius.circular(10),
            splashColor: const Color(0x44FFD966),
            highlightColor: const Color(0x22FFD966),
            child: Ink(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0x40FFFFFF), Color(0x14FFFFFF)],
                ),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0x55FFFFFF)),
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.logout_rounded,
                        color: _hudGold,
                        size: 17,
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Exit',
                          maxLines: 1,
                          softWrap: false,
                          style: const TextStyle(
                            color: _hudGold,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                            height: 1.0,
                            shadows: [
                              Shadow(
                                color: Color(0x66000000),
                                blurRadius: 2,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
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

IconData _weatherIcon(TownWeather kind) => switch (kind) {
  TownWeather.sunny => Icons.wb_sunny_rounded,
  TownWeather.cloudy => Icons.cloud_rounded,
  TownWeather.rain => Icons.water_drop_rounded,
  TownWeather.snow => Icons.ac_unit_rounded,
  TownWeather.windy => Icons.air_rounded,
  TownWeather.spring => Icons.local_florist_rounded,
};

/// Sky gradient (top-left to bottom-right) for each weather tile. Colours
/// stay deep enough that the white icon and label read clearly.
(Color, Color) _weatherGradient(TownWeather kind) => switch (kind) {
  TownWeather.sunny => (const Color(0xFFF0A63A), const Color(0xFFC2680F)),
  TownWeather.cloudy => (const Color(0xFF8FA2B7), const Color(0xFF4E6176)),
  TownWeather.rain => (const Color(0xFF4E86C4), const Color(0xFF1E3A66)),
  TownWeather.snow => (const Color(0xFF7FAFD8), const Color(0xFF446F9C)),
  TownWeather.windy => (const Color(0xFF8ED6C4), const Color(0xFF2E7F72)),
  TownWeather.spring => (const Color(0xFFE88BB4), const Color(0xFFA64B7A)),
};
