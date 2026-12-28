import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifetrail/game/state/game_snapshot.dart';
import 'package:lifetrail/game/state/game_state.dart';
import 'package:lifetrail/models/game_time.dart';
import 'package:lifetrail/models/item_model.dart';
import 'package:lifetrail/models/player_model.dart';
import 'package:lifetrail/services/auto_save_service.dart';
import 'package:lifetrail/services/save_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CountingSave extends PrefsSaveService {
  int saves = 0;

  @override
  Future<void> saveGame(Map<String, dynamic> data) async {
    saves++;
    await super.saveGame(data);
  }
}

Map<String, dynamic> _minimalSave({String? savedAt, int? version}) => {
  'version': ?version,
  'player': {'money': 500, 'health': 85},
  'time': {'day': 2, 'minutes': 420},
  'npcs': {},
  'quests': {},
  'flags': {},
  'inventory': [],
  'weather': 'sunny',
  'chapter': 1,
  'savedAt': savedAt ?? '2026-12-01T10:00:00.000',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PrefsSaveService auto save', () {
    test('writes one record and round-trips data', () async {
      final service = PrefsSaveService();
      final data = buildSaveData(
        player: const PlayerModel(money: 1234, shirtIndex: 2, shortsIndex: 1),
        time: const GameTime(day: 4, minutes: 600),
        npcs: const {},
        quests: const {},
        flags: const {'debt_paid': 1},
        inventory: const [InventoryStack('bread', 3)],
        weather: 'rain',
        chapter: 2,
        world: const WorldSaveState(
          interiorId: 'school',
          x: 12.5,
          y: 34.25,
          yaw: 1.5,
          firstPerson: false,
        ).toJson(),
      );

      await service.saveGame(data);
      final loaded = await service.loadGame();

      expect(loaded, isNotNull);
      expect(loaded!['version'], kSaveDataVersion);
      expect((loaded['player'] as Map)['money'], 1234);
      expect((loaded['world'] as Map)['locationId'], 'school');
      expect((loaded['world'] as Map)['x'], 12.5);
      expect((loaded['world'] as Map)['firstPerson'], isFalse);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(PrefsSaveService.autoKey), isTrue);
      expect(prefs.containsKey(PrefsSaveService.pendingKey), isFalse);
      expect(prefs.containsKey('lifetrail_save_slot1'), isFalse);
      expect(await service.hasSave(), isTrue);
    });

    test('falls back to the pending copy when main data is corrupt', () async {
      SharedPreferences.setMockInitialValues({
        PrefsSaveService.autoKey: '{broken json',
        PrefsSaveService.pendingKey: jsonEncode(_minimalSave()),
      });
      final loaded = await PrefsSaveService().loadGame();
      expect(loaded, isNotNull);
      expect((loaded!['player'] as Map)['money'], 500);
    });

    test('corrupt save with no fallback reads as missing but is detected', () async {
      SharedPreferences.setMockInitialValues({
        PrefsSaveService.autoKey: 'not-json',
      });
      final service = PrefsSaveService();
      expect(await service.loadGame(), isNull);
      expect(await service.hasSave(), isFalse);
      expect(await service.hasStoredData(), isTrue);
    });

    test('rejects a newer incompatible save version', () async {
      SharedPreferences.setMockInitialValues({
        PrefsSaveService.autoKey: jsonEncode(_minimalSave(version: 99)),
      });
      expect(await PrefsSaveService().loadGame(), isNull);
    });

    test('migrates the newest legacy slot once and removes old slots', () async {
      SharedPreferences.setMockInitialValues({
        'lifetrail_save_slot1': jsonEncode(
          _minimalSave(savedAt: '2026-11-01T10:00:00.000'),
        ),
        'lifetrail_save_slot2': jsonEncode(
          _minimalSave(savedAt: '2026-12-02T10:00:00.000'),
        ),
        'lifetrail_save_slot3': '{bad',
      });
      final service = PrefsSaveService();
      final loaded = await service.loadGame();
      expect(loaded, isNotNull);
      expect(loaded!['savedAt'], '2026-12-02T10:00:00.000');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('lifetrail_save_slot1'), isFalse);
      expect(prefs.containsKey('lifetrail_save_slot2'), isFalse);
      expect(prefs.containsKey('lifetrail_save_slot3'), isFalse);
      expect(prefs.containsKey(PrefsSaveService.autoKey), isTrue);
    });

    test('deleteSave removes the auto save, pending copy and legacy keys', () async {
      SharedPreferences.setMockInitialValues({
        PrefsSaveService.autoKey: jsonEncode(_minimalSave()),
        PrefsSaveService.pendingKey: jsonEncode(_minimalSave()),
        'lifetrail_save_slot1': jsonEncode(_minimalSave()),
      });
      await PrefsSaveService().deleteSave();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey(PrefsSaveService.autoKey), isFalse);
      expect(prefs.containsKey(PrefsSaveService.pendingKey), isFalse);
      expect(prefs.containsKey('lifetrail_save_slot1'), isFalse);
    });
  });

  group('WorldSaveState', () {
    test('round-trips position, scene, heading and view mode', () {
      const state = WorldSaveState(
        interiorId: 'home',
        x: 100.25,
        y: 240.5,
        yaw: -1.25,
        pitch: 0.3,
        firstPerson: true,
      );
      final restored = WorldSaveState.fromJson(state.toJson());
      expect(restored.interiorId, 'home');
      expect(restored.x, 100.25);
      expect(restored.y, 240.5);
      expect(restored.yaw, -1.25);
      expect(restored.pitch, 0.3);
      expect(restored.firstPerson, isTrue);
    });

    test('ignores damaged numbers and missing fields', () {
      final restored = WorldSaveState.fromJson({
        'locationId': 42,
        'x': 'far',
        'y': double.nan,
        'yaw': null,
        'firstPerson': 'no',
      });
      expect(restored.interiorId, isNull);
      expect(restored.hasPosition, isFalse);
      expect(restored.yaw, isNull);
      expect(restored.firstPerson, isTrue);
    });

    test('outdoor save stores a null interior id', () {
      const state = WorldSaveState(x: 10, y: 20, firstPerson: false);
      final json = state.toJson();
      expect(json['inside'], isFalse);
      expect(json['locationId'], isNull);
      expect(WorldSaveState.fromJson(json).interiorId, isNull);
    });
  });

  group('AutoSaveService', () {
    GameState loadedState() => GameState()
      ..loadSnapshot(
        player: const PlayerModel(money: 100),
        time: GameTime.morning(1),
        npcs: const {},
        quests: const {},
        flags: const {},
        inventory: const [],
      );

    test('debounces burst changes into one write', () async {
      final save = _CountingSave();
      final state = loadedState();
      final service = AutoSaveService(
        state,
        () => const WorldSaveState(x: 1, y: 2).toJson(),
        save: save,
      );
      service.start();
      state.addMoney(5);
      state.addMoney(5);
      state.addMoney(5);
      expect(save.saves, 0);
      await Future<void>.delayed(
        AutoSaveService.debounceWindow + const Duration(milliseconds: 150),
      );
      expect(save.saves, 1);
      final data = await save.loadGame();
      expect((data!['player'] as Map)['money'], 115);
      service.stop();
    });

    test('position ticks save only when the world state changes', () async {
      final save = _CountingSave();
      final state = loadedState();
      var world = const WorldSaveState(x: 10, y: 20).toJson();
      final service = AutoSaveService(state, () => world, save: save);
      service.start();

      service.onPositionTick();
      await Future<void>.delayed(
        AutoSaveService.debounceWindow + const Duration(milliseconds: 150),
      );
      expect(save.saves, 0);

      world = const WorldSaveState(x: 55, y: 20).toJson();
      service.onPositionTick();
      await Future<void>.delayed(
        AutoSaveService.debounceWindow + const Duration(milliseconds: 150),
      );
      expect(save.saves, 1);
      final data = await save.loadGame();
      expect((data!['world'] as Map)['x'], 55.0);
      service.stop();
    });

    test('saveNow writes immediately and keeps the newest data', () async {
      final save = _CountingSave();
      final state = loadedState();
      final service = AutoSaveService(
        state,
        () => const WorldSaveState(x: 7, y: 8).toJson(),
        save: save,
      );
      service.start();
      state.addMoney(500);
      await service.saveNow();
      final first = await save.loadGame();
      expect((first!['player'] as Map)['money'], 600);

      state.addMoney(100);
      await service.saveNow();
      final second = await save.loadGame();
      expect((second!['player'] as Map)['money'], 700);
      expect(save.saves, 2);
      service.stop();
    });

    test('does not write before the state is loaded', () async {
      final save = _CountingSave();
      final state = GameState();
      final service = AutoSaveService(
        state,
        () => null,
        save: save,
      );
      service.start();
      await service.saveNow();
      expect(save.saves, 0);
      service.stop();
    });
  });
}
