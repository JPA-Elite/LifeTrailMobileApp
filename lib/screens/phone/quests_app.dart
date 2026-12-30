import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../game/state/game_state.dart';
import '../../game/systems/core_systems.dart';
import '../../models/quest_model.dart';
import 'phone_ui.dart';

/// The in-game phone's Mission Log: the player's personal quest journal.
/// Every morning the town adds up to five new building missions: easy jobs
/// pay a little, medium jobs pay a fair amount and hard jobs pay big. A
/// finished mission stays in Completed and never comes back; an unfinished
/// mission stays on the board until it is done.
const Color _cAvailable = kPhoneAmber;
const Color _cActive = kPhoneBlue;
const Color _cCompleted = kPhoneGreen;
const Color _cFailed = kPhoneRose;
const Color _cLocked = kPhoneMuted;
const Color _cEasy = kPhoneGreen;
const Color _cMedium = kPhoneAmber;
const Color _cHard = kPhoneRose;

String _questStatusLabel(QuestStatus s) {
  switch (s) {
    case QuestStatus.available:
      return 'Ready to start';
    case QuestStatus.active:
      return 'In progress';
    case QuestStatus.completed:
      return 'Completed';
    case QuestStatus.failed:
      return 'Failed';
    case QuestStatus.locked:
      return 'Locked';
  }
}

String _tierLabel(String? tier) {
  switch (tier) {
    case 'medium':
      return 'Medium';
    case 'hard':
      return 'Hard';
    default:
      return 'Easy';
  }
}

Color _tierColor(String? tier) {
  switch (tier) {
    case 'medium':
      return _cMedium;
    case 'hard':
      return _cHard;
    default:
      return _cEasy;
  }
}

class QuestsApp extends ConsumerStatefulWidget {
  const QuestsApp({super.key});

  @override
  ConsumerState<QuestsApp> createState() => _QuestsAppState();
}

class _QuestsAppState extends ConsumerState<QuestsApp> {
  int _tab = 0;

  static const List<String> _tabs = [
    'Available',
    'Active',
    'Completed',
    'Locked',
  ];

  List<QuestModel> _filtered(GameState gs) {
    final all = gs.quests.values.toList();
    switch (_tab) {
      case 0:
        return all.where((q) => q.status == QuestStatus.available).toList();
      case 1:
        return all.where((q) => q.status == QuestStatus.active).toList();
      case 2:
        return all.where((q) => q.status == QuestStatus.completed).toList();
      default:
        return all.where((q) => q.status == QuestStatus.locked).toList();
    }
  }

  int _tabCount(GameState gs, int tab) {
    switch (tab) {
      case 0:
        return gs.quests.values
            .where((q) => q.status == QuestStatus.available)
            .length;
      case 1:
        return gs.quests.values
            .where((q) => q.status == QuestStatus.active)
            .length;
      case 2:
        return gs.quests.values
            .where((q) => q.status == QuestStatus.completed)
            .length;
      default:
        return gs.quests.values
            .where((q) => q.status == QuestStatus.locked)
            .length;
    }
  }

  @override
  Widget build(BuildContext context) {
    final gs = ref.watch(gameStateProvider);
    final quests = _filtered(gs);
    final activeCount = _tabCount(gs, 1);
    final doneCount = _tabCount(gs, 2);

    return PhoneAppScaffold(
      title: 'Mission Log',
      subtitle:
          'Day ${gs.time.day} · $activeCount active · $doneCount completed',
      icon: Icons.campaign_rounded,
      accent: _cActive,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _tabs.length,
              separatorBuilder: (_, _) => const SizedBox(width: 7),
              itemBuilder: (_, i) {
                final icons = [
                  Icons.task_alt_rounded,
                  Icons.play_circle_rounded,
                  Icons.check_circle_rounded,
                  Icons.lock_rounded,
                ];
                final accents = [
                  _cAvailable,
                  _cActive,
                  _cCompleted,
                  _cLocked,
                ];
                final count = _tabCount(gs, i);
                return _TabChip(
                  icon: icons[i],
                  label: count > 0 ? '${_tabs[i]} $count' : _tabs[i],
                  accent: accents[i],
                  selected: _tab == i,
                  onTap: () => setState(() => _tab = i),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: quests.isEmpty
                ? _EmptyState(tab: _tabs[_tab])
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 14),
                    itemCount: quests.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 9),
                    itemBuilder: (_, i) => _QuestCard(
                      gs: gs,
                      quest: quests[i],
                      onStart: () => gs.startQuest(quests[i].id),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Pill-shaped tab used by the mission log's horizontal tab strip.
class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.icon,
    required this.label,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? accent : kPhoneMuted;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.2) : kPhonePanelSoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? accent.withValues(alpha: 0.65)
                : Colors.white.withValues(alpha: 0.08),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: fg),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: fg,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Empty state shown when the selected tab has no quests.
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.tab});
  final String tab;

  @override
  Widget build(BuildContext context) {
    late IconData icon;
    late String title;
    late String message;
    late Color accent;
    switch (tab) {
      case 'Available':
        icon = Icons.task_alt_rounded;
        title = 'No new missions right now';
        message =
            'New town missions arrive every morning, up to 5 a day. Sleep at home to get the next set.';
        accent = _cAvailable;
        break;
      case 'Active':
        icon = Icons.play_circle_rounded;
        title = 'No active missions';
        message =
            'Accept a mission from Available. It stays here until you finish all its steps.';
        accent = _cActive;
        break;
      case 'Completed':
        icon = Icons.check_circle_rounded;
        title = 'No completed missions yet';
        message = 'Finish missions to see your story and rewards here.';
        accent = _cCompleted;
        break;
      default:
        icon = Icons.lock_rounded;
        title = 'No locked missions';
        message =
            'Complete 2 missions to unlock hard missions with big rewards.';
        accent = _cLocked;
        break;
    }
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 48, color: accent),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              color: kPhoneInk,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: kPhoneMuted.withValues(alpha: 0.9),
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

Widget _chip(String label, Color color) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: color.withValues(alpha: 0.38)),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: color,
        fontSize: 9.5,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class _QuestCard extends StatelessWidget {
  const _QuestCard({
    required this.gs,
    required this.quest,
    required this.onStart,
  });

  final GameState gs;
  final QuestModel quest;
  final VoidCallback onStart;

  Color get _statusColor {
    switch (quest.status) {
      case QuestStatus.available:
        return _cAvailable;
      case QuestStatus.active:
        return _cActive;
      case QuestStatus.completed:
        return _cCompleted;
      case QuestStatus.failed:
        return _cFailed;
      case QuestStatus.locked:
        return _cLocked;
    }
  }

  String get _buildingName {
    final id = quest.buildingId;
    if (id == null || id.isEmpty) return 'Town';
    return LocationHours.name(id);
  }

  int get _doneCount => quest.objectives.where((o) => o.done).length;

  int _progress(QuestObjective o) {
    if (o.done) return o.count;
    final p = gs.objectiveProgress(quest.id, o.id);
    return p > o.count ? o.count : p;
  }

  Widget _objectiveRow(QuestObjective o) {
    final progress = _progress(o);
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: o.done ? kPhoneGreen : kPhonePanelSoft,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: o.done
                    ? kPhoneGreen
                    : Colors.white.withValues(alpha: 0.15),
              ),
            ),
            child: Center(
              child: Text(
                o.done ? '✓' : '○',
                style: TextStyle(
                  color: o.done ? const Color(0xFF07110B) : kPhoneMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              o.description,
              style: TextStyle(
                color: o.done ? kPhoneMuted.withValues(alpha: 0.75) : kPhoneInk,
                fontSize: 12,
                decoration: o.done ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
          if (o.count > 1 || !o.done) ...[
            const SizedBox(width: 8),
            Text(
              '$progress/${o.count}',
              style: TextStyle(
                color: o.done ? kPhoneGreen : kPhoneMuted,
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _footer() {
    switch (quest.status) {
      case QuestStatus.available:
        return PhoneButton(
          label: 'Accept Mission',
          icon: Icons.flag_rounded,
          onPressed: onStart,
          color: _statusColor,
          enabled: true,
        );
      case QuestStatus.active:
        return Row(
          children: [
            const Icon(Icons.play_circle_rounded, size: 15, color: _cActive),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                'In progress. Finish the steps above.',
                style: TextStyle(
                  color: kPhoneMuted.withValues(alpha: 0.95),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      case QuestStatus.completed:
        return Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              size: 15,
              color: kPhoneGreen,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                quest.rewardMoney > 0
                    ? 'Completed. Reward ₱${quest.rewardMoney} paid.'
                    : 'Completed. Reward paid.',
                style: const TextStyle(
                  color: kPhoneGreen,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      case QuestStatus.failed:
        return const Text(
          'This mission failed.',
          style: TextStyle(color: _cFailed, fontSize: 11),
        );
      case QuestStatus.locked:
        final need = quest.requiresCompleted;
        final got = gs.completedQuestCount;
        return Row(
          children: [
            const Icon(Icons.lock_rounded, size: 15, color: _cLocked),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                need > 0
                    ? 'Unlocks after you complete $need quests ($got/$need).'
                    : 'Locked for now.',
                style: TextStyle(
                  color: kPhoneMuted.withValues(alpha: 0.95),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tier = quest.tier;
    final hasTier = tier != null && tier.isNotEmpty;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: kPhonePanel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  quest.title,
                  style: const TextStyle(
                    color: kPhoneInk,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4.5,
                ),
                decoration: BoxDecoration(
                  color: _statusColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _statusColor.withValues(alpha: 0.5),
                    width: 1,
                  ),
                ),
                child: Text(
                  _questStatusLabel(quest.status),
                  style: TextStyle(
                    color: _statusColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 7,
                  runSpacing: 5,
                  children: [
                    _chip(_buildingName, kPhoneBlue),
                    if (hasTier) _chip(_tierLabel(tier), _tierColor(tier)),
                  ],
                ),
              ),
              if (quest.rewardMoney > 0) ...[
                const SizedBox(width: 7),
                _chip('₱${quest.rewardMoney}', _cCompleted),
              ],
              if (quest.rewardRelationship > 0) ...[
                const SizedBox(width: 7),
                _chip(
                  '+${quest.rewardRelationship} ${_npcName()}',
                  _cCompleted,
                ),
              ],
            ],
          ),
          const SizedBox(height: 9),
          Text(
            quest.description,
            style: TextStyle(
              color: kPhoneInk.withValues(alpha: 0.95),
              fontSize: 12.5,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Text(
                'Steps',
                style: TextStyle(
                  color: kPhoneMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                '$_doneCount/${quest.objectives.length}',
                style: TextStyle(
                  color: kPhoneMuted.withValues(alpha: 0.8),
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...quest.objectives.map(_objectiveRow),
          const SizedBox(height: 11),
          _footer(),
        ],
      ),
    );
  }

  String _npcName() {
    final npcId = quest.npcId;
    if (npcId.isEmpty) return 'Friend';
    return gs.npcs[npcId]?.name ?? 'Friend';
  }
}
