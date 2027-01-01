import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/building_quest.dart';

/// Loads the per-building quest pools from
/// `assets/data/quests/buildings/<building>.json`.
///
/// Every building keeps 1000 quests. The daily quest board in
/// `GameState.ensureDailyQuests` picks from these pools, so a new building
/// feature should get its own quest entries in its building file.
class QuestBoardService {
  static final QuestBoardService _instance = QuestBoardService._();
  factory QuestBoardService() => _instance;
  QuestBoardService._();

  /// Every building that has its own quest pool, in town order.
  static const List<String> buildingIds = [
    'home',
    'school',
    'plaza',
    'church',
    'park',
    'workplace',
    'bank',
    'mall',
    'repair',
    'bookstore',
    'supermarket',
    'pizzahut',
    'hospital',
    'restaurant',
    'laundry',
    'police',
    'computer',
    'amusement',
    'beach',
    'fishing',
    'hotel',
  ];

  /// Quests per building. Kept at 1000 for every building.
  static const int questsPerBuilding = 1000;

  /// Pool id for the ride missions (assets/data/quests/rides.json). These
  /// quests are about hailing and riding the town's buses and vans, so they
  /// are not tied to one building.
  static const String ridePoolId = 'transport';

  /// Ride missions in the pool. Kept at 1000 so each daily ride mission is
  /// a new one.
  static const int rideQuestsPerPool = 1000;

  /// Pool id for the Town Life missions (assets/data/quests/world.json):
  /// flashlight, umbrella, fountain walk, zero-stat help, vehicle hits and
  /// hail counts.
  static const String worldPoolId = 'world';

  /// Town Life missions in the pool. Kept at 1000 so each daily mission is
  /// a new one.
  static const int worldQuestsPerPool = 1000;

  final Map<String, List<QuestTemplate>> byBuilding = {};

  /// Unique bus and van ride missions for the daily board.
  final List<QuestTemplate> rideQuests = [];

  /// Unique Town Life missions for the daily board.
  final List<QuestTemplate> worldQuests = [];
  final Map<String, QuestTemplate> byId = {};
  bool _ready = false;
  bool get isReady => _ready;

  Future<void> loadAll() async {
    if (_ready) return;
    final results = await Future.wait(
      buildingIds.map((id) async {
        try {
          return (id, await _loadBuilding(id));
        } catch (_) {
          return (id, <QuestTemplate>[]);
        }
      }),
    );
    final rides = await _loadRides();
    final worlds = await _loadWorld();
    byBuilding.clear();
    byId.clear();
    rideQuests.clear();
    worldQuests.clear();
    for (final (id, quests) in results) {
      byBuilding[id] = quests;
      for (final q in quests) {
        byId[q.id] = q;
      }
    }
    rideQuests.addAll(rides);
    for (final q in rideQuests) {
      byId[q.id] = q;
    }
    worldQuests.addAll(worlds);
    for (final q in worldQuests) {
      byId[q.id] = q;
    }
    _ready = true;
  }

  Future<List<QuestTemplate>> _loadBuilding(String buildingId) async {
    // Read bytes and decode here instead of `loadString`: loadString sends
    // large assets to a background isolate, which is slow to start and does
    // not finish inside widget tests.
    final data = await rootBundle.load(
      'assets/data/quests/buildings/$buildingId.json',
    );
    final text = utf8.decode(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    final raw = Map<String, dynamic>.from(json.decode(text) as Map);
    final list = (raw['quests'] as List?) ?? [];
    return [
      for (final e in list)
        QuestTemplate.fromJson(
          Map<String, dynamic>.from(e as Map),
          buildingId: buildingId,
        ),
    ];
  }

  Future<List<QuestTemplate>> _loadRides() async {
    try {
      final data = await rootBundle.load('assets/data/quests/rides.json');
      final text = utf8.decode(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      final raw = Map<String, dynamic>.from(json.decode(text) as Map);
      final list = (raw['quests'] as List?) ?? [];
      return [
        for (final e in list)
          QuestTemplate.fromJson(
            Map<String, dynamic>.from(e as Map),
            buildingId: ridePoolId,
          ),
      ];
    } catch (_) {
      return [];
    }
  }

  Future<List<QuestTemplate>> _loadWorld() async {
    try {
      final data = await rootBundle.load('assets/data/quests/world.json');
      final text = utf8.decode(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      final raw = Map<String, dynamic>.from(json.decode(text) as Map);
      final list = (raw['quests'] as List?) ?? [];
      return [
        for (final e in list)
          QuestTemplate.fromJson(
            Map<String, dynamic>.from(e as Map),
            buildingId: worldPoolId,
          ),
      ];
    } catch (_) {
      return [];
    }
  }

  /// Replaces the pool without reading assets. Used by tests.
  void setPoolForTesting(
    Map<String, List<QuestTemplate>> pool, {
    List<QuestTemplate>? ridePool,
    List<QuestTemplate>? worldPool,
  }) {
    byBuilding
      ..clear()
      ..addAll(pool);
    rideQuests
      ..clear()
      ..addAll(ridePool ?? const []);
    worldQuests
      ..clear()
      ..addAll(worldPool ?? const []);
    byId.clear();
    for (final quests in pool.values) {
      for (final q in quests) {
        byId[q.id] = q;
      }
    }
    for (final q in rideQuests) {
      byId[q.id] = q;
    }
    for (final q in worldQuests) {
      byId[q.id] = q;
    }
    _ready = true;
  }
}
