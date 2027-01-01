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
    QuestTemplateObjective(
      id: 'o1',
      event: event,
      text: 'Do the step',
      count: count,
    ),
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
    test(
      'every building has 1000 unique quests with real activities',
      () async {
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
          expect(
            quests.length,
            QuestBoardService.questsPerBuilding,
            reason: id,
          );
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
      },
    );

    test(
      'ride mission pool has 1000 unique friendly bus and van quests',
      () async {
        await QuestBoardService().loadAll();
        final service = QuestBoardService();
        final rides = service.rideQuests;
        expect(rides.length, QuestBoardService.rideQuestsPerPool);
        expect(rides.length, 1000);
        expect(rides.map((q) => q.id).toSet().length, rides.length);
        expect(rides.map((q) => q.title).toSet().length, rides.length);
        expect(rides.map((q) => q.tier).toSet(), {'easy', 'medium', 'hard'});

        const rideEvents = {
          'ride.finish',
          'ride.bus',
          'ride.van',
          'ride.hail',
          'ride.stop_early',
          'ride.fountain',
        };
        for (final q in rides) {
          expect(q.buildingId, QuestBoardService.ridePoolId, reason: q.id);
          expect(q.title.trim(), isNotEmpty, reason: q.id);
          expect(q.description, contains('ride mission'), reason: q.id);
          expect(q.objectives, isNotEmpty, reason: q.id);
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
            expect(rideEvents, contains(o.event), reason: '${q.id} ${o.event}');
            expect(o.text.trim(), isNotEmpty, reason: q.id);
          }
          expect(service.byId[q.id], same(q), reason: q.id);
        }

        // A fresh day with the real pools has one ready-to-start ride mission
        // and one ready-to-start Town Life mission.
        final gs = _freshState();
        gs.ensureDailyQuests(random: Random(1));
        expect(gs.quests.length, 5);
        final rideBoard = gs.quests.values
            .where((q) => q.buildingId == QuestBoardService.ridePoolId)
            .toList();
        expect(rideBoard.length, 1);
        expect(rideBoard.single.status, QuestStatus.available);
        final worldBoard = gs.quests.values
            .where((q) => q.buildingId == QuestBoardService.worldPoolId)
            .toList();
        expect(worldBoard.length, 1);
        expect(worldBoard.single.status, QuestStatus.available);
      },
    );

    test(
      'town life pool has 1000 unique friendly quests for real actions',
      () async {
        await QuestBoardService().loadAll();
        final service = QuestBoardService();
        final worlds = service.worldQuests;
        expect(worlds.length, QuestBoardService.worldQuestsPerPool);
        expect(worlds.length, 1000);
        expect(worlds.map((q) => q.id).toSet().length, worlds.length);
        expect(worlds.map((q) => q.title).toSet().length, worlds.length);
        expect(worlds.map((q) => q.tier).toSet(), {'easy', 'medium', 'hard'});
        // Every special mission has its own title across both pools.
        final specialTitles = {
          ...worlds.map((q) => q.title),
          ...service.rideQuests.map((q) => q.title),
        };
        expect(specialTitles.length, worlds.length + service.rideQuests.length);

        const worldEvents = {
          'flashlight.on',
          'flashlight.5s',
          'flashlight.15s',
          'flashlight.30s',
          'flashlight.60s',
          'umbrella.rain',
          'fountain.walk_10s',
          'fountain.walk_20s',
          'fountain.walk_30s',
          'fountain.walk_60s',
          'emergency.health',
          'emergency.energy',
          'emergency.happiness',
          'crash.bicycle',
          'crash.ebike',
          'crash.tractor',
          'crash.bus',
          'crash.public_bus',
          'crash.minibus',
          'crash.truck',
          'crash.ambulance',
          'crash.fire_truck',
          'crash.van',
          'crash.car',
          'crash.any',
          'atm.open',
          'atm.withdraw',
          'atm.deposit',
          'atm.change_pin',
          'atm.transaction',
          'ride.hail',
        };
        for (final q in worlds) {
          expect(q.buildingId, QuestBoardService.worldPoolId, reason: q.id);
          expect(q.title.trim(), isNotEmpty, reason: q.id);
          expect(q.description, contains('town mission'), reason: q.id);
          expect(q.description, contains('Pays'), reason: q.id);
          expect(q.objectives, isNotEmpty, reason: q.id);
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
            expect(worldEvents, contains(o.event), reason: '${q.id} ${o.event}');
            expect(o.text.trim(), isNotEmpty, reason: q.id);
          }
          expect(service.byId[q.id], same(q), reason: q.id);
        }
        // Every Town Life action appears in the pool, including the ATM
        // missions at the end of the action list.
        final usedEvents = {
          for (final q in worlds)
            for (final o in q.objectives) o.event,
        };
        expect(usedEvents, worldEvents);
      },
    );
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
      final easy1 = _tpl(
        'e1',
        money: 20,
      ).toQuestModel(status: QuestStatus.active);
      final easy2 = _tpl(
        'e2',
        money: 20,
      ).toQuestModel(status: QuestStatus.active);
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

    test('a random unique ride mission joins the board each day', () {
      QuestTemplate rideTpl(
        String id,
        String tier,
        int money, {
        int requires = 0,
      }) => QuestTemplate(
        id: id,
        buildingId: QuestBoardService.ridePoolId,
        tier: tier,
        title: 'Ride $id',
        description: 'Ride mission $id',
        objectives: const [
          QuestTemplateObjective(
            id: 'o1',
            event: 'ride.finish',
            text: 'Take a bus or van ride',
          ),
        ],
        money: money,
        requiresCompleted: requires,
      );
      QuestBoardService().setPoolForTesting(
        {
          'school': [
            for (var i = 0; i < 30; i++) ...[
              _tpl('e_$i', tier: 'easy', money: 30),
              _tpl('m_$i', tier: 'medium', money: 100),
              _tpl('h_$i', tier: 'hard', money: 300, requires: 2),
            ],
          ],
        },
        ridePool: [
          for (var i = 0; i < 10; i++) ...[
            rideTpl('transport_e_$i', 'easy', 30),
            rideTpl('transport_m_$i', 'medium', 100),
            rideTpl('transport_h_$i', 'hard', 300, requires: 2),
          ],
        ],
      );
      final gs = _freshState();
      gs.ensureDailyQuests(random: Random(7));
      expect(gs.quests.length, 5);
      final board = gs.quests.values.toList();
      final rides = board
          .where((q) => q.buildingId == QuestBoardService.ridePoolId)
          .toList();
      expect(rides.length, 1);
      // Day 1: the ride mission is never the locked hard one.
      expect(rides.single.status, QuestStatus.available);
      expect(rides.single.tier, isNot('hard'));
      // The board still keeps its 2 easy, 2 medium and 1 hard mix.
      final byTier = <String, int>{};
      for (final q in board) {
        byTier[q.tier!] = (byTier[q.tier!] ?? 0) + 1;
      }
      expect(byTier, {'easy': 2, 'medium': 2, 'hard': 1});

      // Next morning adds a new ride mission, never the same one again.
      final firstRideId = rides.single.id;
      gs.sleep();
      expect(gs.quests.length, 10);
      final nextRides = gs.quests.values
          .where(
            (q) =>
                q.buildingId == QuestBoardService.ridePoolId &&
                q.id != firstRideId,
          )
          .toList();
      expect(nextRides.length, 1);
      expect(gs.quests[firstRideId]!.status, QuestStatus.available);
    });

    test('a finished paid ride completes a ride mission and pays', () {
      final ride = QuestTemplate(
        id: 'transport_0001',
        buildingId: QuestBoardService.ridePoolId,
        tier: 'easy',
        title: 'Quick: Bus or Van Ride',
        description: 'Easy ride mission. Pays ₱35.',
        objectives: const [
          QuestTemplateObjective(
            id: 'o1',
            event: 'ride.finish',
            text: 'Take a bus or van ride',
          ),
        ],
        money: 35,
      );
      QuestBoardService().setPoolForTesting({}, ridePool: [ride]);
      final gs = _freshState();
      gs.flags['quest_board_day'] = 1;
      gs.quests['transport_0001'] = ride.toQuestModel(
        status: QuestStatus.active,
      );
      final startMoney = gs.player.money;
      gs.recordEvent('ride.finish');
      expect(gs.quests['transport_0001']!.status, QuestStatus.completed);
      expect(gs.player.money, startMoney + 35);
    });

    test('a random unique Town Life mission joins the board each day', () {
      QuestTemplate worldTpl(String id, String tier, int money) =>
          QuestTemplate(
            id: id,
            buildingId: QuestBoardService.worldPoolId,
            tier: tier,
            title: 'Town $id',
            description: 'Town mission $id',
            objectives: const [
              QuestTemplateObjective(
                id: 'o1',
                event: 'flashlight.on',
                text: 'Flash the flashlight on',
              ),
            ],
            money: money,
            requiresCompleted: tier == 'hard' ? 2 : 0,
          );
      QuestBoardService().setPoolForTesting(
        {
          'school': [
            for (var i = 0; i < 30; i++) ...[
              _tpl('e_$i', tier: 'easy', money: 30),
              _tpl('m_$i', tier: 'medium', money: 100),
              _tpl('h_$i', tier: 'hard', money: 300, requires: 2),
            ],
          ],
        },
        worldPool: [
          for (var i = 0; i < 10; i++) ...[
            worldTpl('world_e_$i', 'easy', 30),
            worldTpl('world_m_$i', 'medium', 100),
            worldTpl('world_h_$i', 'hard', 300),
          ],
        ],
      );
      final gs = _freshState();
      gs.ensureDailyQuests(random: Random(9));
      expect(gs.quests.length, 5);
      final board = gs.quests.values.toList();
      final worlds = board
          .where((q) => q.buildingId == QuestBoardService.worldPoolId)
          .toList();
      expect(worlds.length, 1);
      // Day 1: the Town Life mission is never the locked hard one.
      expect(worlds.single.status, QuestStatus.available);
      expect(worlds.single.tier, isNot('hard'));
      // The board still keeps its 2 easy, 2 medium and 1 hard mix.
      final byTier = <String, int>{};
      for (final q in board) {
        byTier[q.tier!] = (byTier[q.tier!] ?? 0) + 1;
      }
      expect(byTier, {'easy': 2, 'medium': 2, 'hard': 1});

      // Next morning adds a new Town Life mission, never the same one again.
      final firstId = worlds.single.id;
      gs.sleep();
      expect(gs.quests.length, 10);
      final nextWorlds = gs.quests.values
          .where(
            (q) =>
                q.buildingId == QuestBoardService.worldPoolId &&
                q.id != firstId,
          )
          .toList();
      expect(nextWorlds.length, 1);
      expect(gs.quests[firstId]!.status, QuestStatus.available);
    });

    test('town life events complete their missions and pay', () {
      QuestTemplate worldTpl(String id, String event, int money) =>
          QuestTemplate(
            id: id,
            buildingId: QuestBoardService.worldPoolId,
            tier: 'easy',
            title: 'Town $id',
            description: 'Town mission $id',
            objectives: [
              QuestTemplateObjective(
                id: 'o1',
                event: event,
                text: 'Do the step',
              ),
            ],
            money: money,
          );
      QuestBoardService().setPoolForTesting(
        {},
        worldPool: [
          worldTpl('world_flash', 'flashlight.on', 30),
          worldTpl('world_umbrella', 'umbrella.rain', 35),
          worldTpl('world_fountain', 'fountain.walk_10s', 40),
          worldTpl('world_crash', 'crash.bicycle', 45),
          worldTpl('world_health', 'emergency.health', 50),
          worldTpl('world_energy', 'emergency.energy', 55),
          worldTpl('world_happy', 'emergency.happiness', 60),
        ],
      );
      final gs = _freshState();
      gs.flags['quest_board_day'] = 1;
      const events = {
        'world_flash': 'flashlight.on',
        'world_umbrella': 'umbrella.rain',
        'world_fountain': 'fountain.walk_10s',
        'world_crash': 'crash.bicycle',
        'world_health': 'emergency.health',
        'world_energy': 'emergency.energy',
        'world_happy': 'emergency.happiness',
      };
      for (final id in events.keys) {
        final tpl = QuestBoardService().worldQuests.firstWhere((q) => q.id == id);
        gs.quests[id] = tpl.toQuestModel(status: QuestStatus.active);
      }
      final startMoney = gs.player.money;
      var totalReward = 0;
      for (final entry in events.entries) {
        final tpl = QuestBoardService().worldQuests.firstWhere(
          (q) => q.id == entry.key,
        );
        totalReward += tpl.money;
        gs.recordEvent(entry.value);
        expect(gs.quests[entry.key]!.status, QuestStatus.completed);
      }
      expect(gs.player.money, startMoney + totalReward);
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
