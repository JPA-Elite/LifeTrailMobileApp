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

  final Map<String, List<QuestTemplate>> byBuilding = {};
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
    byBuilding.clear();
    byId.clear();
    for (final (id, quests) in results) {
      byBuilding[id] = quests;
      for (final q in quests) {
        byId[q.id] = q;
      }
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

  /// Replaces the pool without reading assets. Used by tests.
  void setPoolForTesting(Map<String, List<QuestTemplate>> pool) {
    byBuilding
      ..clear()
      ..addAll(pool);
    byId.clear();
    for (final quests in pool.values) {
      for (final q in quests) {
        byId[q.id] = q;
      }
    }
    _ready = true;
  }
}
