import 'package:flutter/material.dart' hide DayPeriod;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../game/state/game_state.dart';
import '../game/weather.dart';
import '../models/game_time.dart';
import 'stat_bar.dart';

class GameHud extends ConsumerWidget {
  final VoidCallback? onSave;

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
    this.onSave,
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

  Widget _cardShell({required Color color, required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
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
    return _cardShell(
      color: Colors.black.withAlpha(140),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Day ${state.time.day} · ${state.time.weekdayLabel} · ${state.time.clockLabel}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Row(
            children: [
              Icon(periodIcon, color: const Color(0xFFFFD966), size: 12),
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
          Row(
            children: [
              Expanded(
                child: Text(
                  state.pesoBalance,
                  style: const TextStyle(
                    color: Color(0xFFFFD966),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (weather != null) ...[
                Icon(
                  _weatherIcon(weather!),
                  color: _weatherColor(weather!),
                  size: 12,
                ),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(
                    weather!.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 9.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _vitalsCard(GameState state) {
    return _cardShell(
      color: Colors.black.withAlpha(140),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          StatBar(
            label: 'HP',
            value: state.player.health,
            max: 100,
            color: Colors.red,
          ),
          StatBar(
            label: 'Energy',
            value: state.player.energy,
            max: 100,
            color: Colors.green,
          ),
          StatBar(
            label: 'Happy',
            value: state.player.happiness,
            max: 100,
            color: Colors.orange,
          ),
        ],
      ),
    );
  }

  Widget _skillsCard(GameState state) {
    return _cardShell(
      color: Colors.black.withAlpha(140),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Edu ${state.player.education} · Int ${state.player.intelligence}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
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
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (state.isDebtOverdue)
                  const Text(
                    'Debt overdue!',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.redAccent,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          if (onSave != null)
            InkWell(
              onTap: onSave,
              borderRadius: BorderRadius.circular(6),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(40),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.save, color: Colors.white, size: 14),
              ),
            ),
        ],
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

Color _weatherColor(TownWeather kind) => switch (kind) {
  TownWeather.sunny => const Color(0xFFFFD966),
  TownWeather.cloudy => const Color(0xFFD5DDE5),
  TownWeather.rain => const Color(0xFF8ECBFF),
  TownWeather.snow => const Color(0xFFE6F4FF),
  TownWeather.windy => const Color(0xFFCDE8D4),
  TownWeather.spring => const Color(0xFFFFB3D1),
};
