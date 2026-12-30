import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifetrail/game/state/game_state.dart';
import 'package:lifetrail/game/systems/core_systems.dart';
import 'package:lifetrail/game/systems/venue_system.dart';
import 'package:lifetrail/models/building_quest.dart';
import 'package:lifetrail/models/game_time.dart';
import 'package:lifetrail/models/quest_model.dart';
import 'package:lifetrail/models/venue.dart';
import 'package:lifetrail/services/quest_board_service.dart';

QuestTemplate _tpl(
  String id, {
  String building = 'school',
  String tier = 'easy',
  String event = 'venue.school.attend_class',
  int count = 1,
  int money = 30,
  int requires = 0,
}) => QuestTemplate(
  id: id,
  buildingId: building,
  tier: tier,
  title: 'Title $id',
  description: 'Description $id',
  objectives: [
    QuestTemplateObjective(id: 'o1', event: event, text: 'Do the step', count: count),
  ],
  money: money,
  requiresCompleted: requires,
);

Map<String, List<QuestTemplate>> _smallPool() => {
  'school': [for (var i = 0; i < 40; i++) _tpl('school_$i')],
  'home': [
    for (var i = 0; i < 40; i++)
      _tpl('home_$i', building: 'home', event: 'activity.study'),
  ],
};

GameState _freshState() {
  final gs = GameState();
  gs.time = GameTime.morning(1);
  gs.flags = {};
  gs.quests = {};
  return gs;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('building quest JSON', () {
    test('every building has 1000 unique quests with real activities', () async {
      await QuestBoardService().loadAll();
      final service = QuestBoardService();
      expect(service.byBuilding.length, QuestBoardService.buildingIds.length);

      final knownActivityEvents = <String>{
        for (final id in Activities.configs.keys) 'activity.$id',
        'activity.telescope',
        'activity.wardrobe',
        'activity.eat_cooked',
        'activity.quiz',
        'activity.sleep',
      };
      const aliasActions = {
        'daily',
        'event',
        'job',
        'chalk',
        'challenge',
        'club',
        'any',
      };

      var total = 0;
      for (final id in QuestBoardService.buildingIds) {
        final quests = service.byBuilding[id]!;
        expect(quests.length, QuestBoardService.questsPerBuilding, reason: id);
        total += quests.length;
        final ids = quests.map((q) => q.id).toSet();
        expect(ids.length, quests.length, reason: '$id has duplicate ids');

        final tiers = quests.map((q) => q.tier).toSet();
        expect(tiers, {'easy', 'medium', 'hard'}, reason: id);

        for (final q in quests) {
          expect(q.title.trim(), isNotEmpty, reason: q.id);
          expect(q.objectives, isNotEmpty, reason: q.id);
          // Easy pays least, hard pays most.
          if (q.tier == 'easy') {
            expect(q.money, lessThanOrEqualTo(60), reason: q.id);
            expect(q.requiresCompleted, 0, reason: q.id);
          } else if (q.tier == 'medium') {
            expect(q.money, greaterThanOrEqualTo(70), reason: q.id);
            expect(q.money, lessThanOrEqualTo(200), reason: q.id);
          } else {
            expect(q.money, greaterThanOrEqualTo(200), reason: q.id);
            expect(q.requiresCompleted, 2, reason: q.id);
          }

          for (final o in q.objectives) {
            final e = o.event;
            expect(e, isNotEmpty, reason: q.id);
            if (e.startsWith('activity.')) {
              expect(knownActivityEvents, contains(e), reason: q.id);
              continue;
            }
            expect(e.startsWith('venue.$id.'), isTrue, reason: '${q.id} $e');
            final action = e.substring('venue.$id.'.length);
            if (aliasActions.contains(action)) continue;
            final venue = VenueCatalog.forId(id);
            final actionIds = venue == null
                ? const <String>[]
                : venue.actions.map((a) => a.id).toSet();
            expect(actionIds, contains(action), reason: '${q.id} $e');
          }
        }
      }
      expect(QuestBoardService.buildingIds.length, 21);
      expect(total, 21 * 1000);
    });
  });

  group('daily quest board', () {
    test('adds at most 5 quests per day and keeps unfinished ones', () {
      QuestBoardService().setPoolForTesting(_smallPool());
      final gs = _freshState();

      gs.ensureDailyQuests(random: Random(3));
      expect(gs.quests.length, 5);
      expect(
        gs.quests.values.every((q) => q.status == QuestStatus.available),
        isTrue,
      );

      // Same day again: nothing new.
      gs.ensureDailyQuests(random: Random(4));
      expect(gs.quests.length, 5);

      // Next morning: 5 more, and the first five stay.
      final firstIds = gs.quests.keys.toSet();
      gs.sleep();
      expect(gs.quests.length, 10);
      expect(gs.quests.keys, containsAll(firstIds));

      // Third morning: 5 more again.
      gs.sleep();
      expect(gs.quests.length, 15);
    });

    test('completed quests never come back', () {
      QuestBoardService().setPoolForTesting(_smallPool());
      final gs = _freshState();
      gs.ensureDailyQuests(random: Random(5));
      final firstBatch = gs.quests.keys.toList();
      for (final id in firstBatch) {
        gs.startQuest(id);
        gs.completeObjective(id, 'o1');
      }
      for (final id in firstBatch) {
        expect(gs.quests[id]!.status, QuestStatus.completed);
      }
      final seen = <String>{...gs.quests.keys};
      var expectedTotal = 5;
      for (var day = 0; day < 5; day++) {
        gs.sleep();
        final newIds = gs.quests.keys
            .where((id) => !seen.contains(id))
            .toList();
        expect(newIds.length, 5, reason: 'day ${day + 2} new quests');
        seen.addAll(newIds);
        expectedTotal += 5;
        expect(gs.quests.length, expectedTotal);
      }
      for (final id in firstBatch) {
        expect(gs.quests[id]!.status, QuestStatus.completed);
      }
    });

    test('each day mixes easy, medium and hard quests', () {
      QuestBoardService().setPoolForTesting({
        'school': [
          for (var i = 0; i < 30; i++) ...[
            _tpl('e_$i', tier: 'easy', money: 30),
            _tpl('m_$i', tier: 'medium', money: 100),
            _tpl('h_$i', tier: 'hard', money: 300, requires: 2),
          ],
        ],
      });
      final gs = _freshState();
      gs.ensureDailyQuests(random: Random(11));
      final byTier = <String, int>{};
      final statusByTier = <String, QuestStatus>{};
      for (final q in gs.quests.values) {
        byTier[q.tier!] = (byTier[q.tier!] ?? 0) + 1;
        statusByTier[q.tier!] = q.status;
      }
      expect(byTier['easy'], 2);
      expect(byTier['medium'], 2);
      expect(byTier['hard'], 1);
      expect(statusByTier['hard'], QuestStatus.locked);
      expect(statusByTier['easy'], QuestStatus.available);
    });

    test('hard quests stay locked until 2 quests are completed', () {
      QuestBoardService().setPoolForTesting({
        'school': [
          _tpl('e1', money: 20),
          _tpl('e2', money: 20),
          _tpl('h1', tier: 'hard', money: 300, requires: 2),
        ],
      });
      final gs = _freshState();
      // Put the two easy quests active and the hard quest locked.
      final easy1 = _tpl('e1', money: 20).toQuestModel(status: QuestStatus.active);
      final easy2 = _tpl('e2', money: 20).toQuestModel(status: QuestStatus.active);
      final hard = _tpl(
        'h1',
        tier: 'hard',
        money: 300,
        requires: 2,
      ).toQuestModel(status: QuestStatus.locked);
      gs.quests = {'e1': easy1, 'e2': easy2, 'h1': hard};
      gs.flags['quest_board_day'] = 1;

      gs.completeObjective('e1', 'o1');
      expect(gs.quests['h1']!.status, QuestStatus.locked);
      expect(gs.completedQuestCount, 1);

      gs.completeObjective('e2', 'o1');
      expect(gs.completedQuestCount, 2);
      expect(gs.quests['h1']!.status, QuestStatus.available);
    });

    test('doing a real building action pays the quest reward', () {
      QuestBoardService().setPoolForTesting(_smallPool());
      final gs = _freshState();
      gs.flags['quest_board_day'] = 1;
      final quest = _tpl(
        'school_0',
        event: 'venue.school.attend_class',
        count: 2,
        money: 45,
      ).toQuestModel(status: QuestStatus.active);
      gs.quests['school_0'] = quest;
      final startMoney = gs.player.money;

      final school = VenueCatalog.forId('school')!;
      final attend = school.actions.firstWhere((a) => a.id == 'attend_class');

      final first = applyVenueAction(gs, attend, venue: school);
      expect(first.ok, isTrue);
      expect(quest.objectives.first.done, isFalse);
      expect(gs.objectiveProgress('school_0', 'o1'), 1);

      final second = applyVenueAction(gs, attend, venue: school);
      expect(second.ok, isTrue);
      expect(gs.quests['school_0']!.status, QuestStatus.completed);
      expect(gs.player.money, startMoney + 45);
    });

    test('home activities move home quests forward', () {
      QuestBoardService().setPoolForTesting(_smallPool());
      final gs = _freshState();
      gs.flags['quest_board_day'] = 1;
      gs.quests['home_0'] = _tpl(
        'home_0',
        building: 'home',
        event: 'activity.study',
        count: 2,
        money: 50,
      ).toQuestModel(status: QuestStatus.active);
      final startMoney = gs.player.money;

      gs.applyActivity('study');
      expect(gs.objectiveProgress('home_0', 'o1'), 1);
      expect(gs.quests['home_0']!.status, QuestStatus.active);

      gs.applyActivity('study');
      expect(gs.quests['home_0']!.status, QuestStatus.completed);
      expect(gs.player.money, startMoney + 50);
    });
  });
}
