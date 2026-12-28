import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/player_model.dart';
import '../models/game_time.dart';
import '../models/npc_model.dart';
import '../models/quest_model.dart';
import '../models/item_model.dart';

/// Version of the save file format written by [buildSaveData].
///
/// 1 = original slot format (player, time, npcs, quests, flags, inventory,
///     weather, chapter, savedAt).
/// 2 = single automatic save with [WorldSaveState] (position, heading,
///     current interior, view mode) and the version field.
const int kSaveDataVersion = 2;

abstract class SaveService {
  Future<void> saveGame(Map<String, dynamic> data);
  Future<Map<String, dynamic>?> loadGame();
  Future<bool> hasSave();

  /// True when any save record exists, even if it cannot be decoded.
  Future<bool> hasStoredData();
  Future<void> deleteSave();
}

/// Stores one automatic save in [SharedPreferences].
///
/// Writes go to [pendingKey] first, then to [autoKey], so a crash between the
/// two writes still leaves a valid copy behind. Older builds saved into
/// `lifetrail_save_slot1..3`; [loadGame] migrates the most recent readable
/// legacy slot once and removes the old keys so only one record remains.
class PrefsSaveService implements SaveService {
  static const autoKey = 'lifetrail_autosave';
  static const pendingKey = 'lifetrail_autosave_pending';
  static const legacyPrefix = 'lifetrail_save_';
  static const legacySlots = ['slot1', 'slot2', 'slot3'];

  @override
  Future<void> saveGame(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = json.encode(data);
    await prefs.setString(pendingKey, payload);
    await prefs.setString(autoKey, payload);
    await prefs.remove(pendingKey);
  }

  @override
  Future<Map<String, dynamic>?> loadGame() async {
    final prefs = await SharedPreferences.getInstance();
    final main = _decode(prefs.getString(autoKey));
    if (main != null) return main;
    final pending = _decode(prefs.getString(pendingKey));
    if (pending != null) return pending;
    return _migrateLegacy(prefs);
  }

  Future<Map<String, dynamic>?> _migrateLegacy(SharedPreferences prefs) async {
    Map<String, dynamic>? best;
    DateTime? bestAt;
    for (final slot in legacySlots) {
      final data = _decode(prefs.getString('$legacyPrefix$slot'));
      if (data == null) continue;
      final parsed = DateTime.tryParse(data['savedAt'] as String? ?? '');
      final at = parsed ?? DateTime.fromMillisecondsSinceEpoch(0);
      if (best == null || bestAt == null || at.isAfter(bestAt)) {
        best = data;
        bestAt = at;
      }
    }
    if (best == null) return null;
    try {
      await prefs.setString(autoKey, json.encode(best));
      for (final slot in legacySlots) {
        await prefs.remove('$legacyPrefix$slot');
      }
    } catch (_) {
      // Migration is best-effort; the returned data still lets the player
      // continue, and the next automatic save writes the new key.
    }
    return best;
  }

  Map<String, dynamic>? _decode(String? raw) {
    if (raw == null) return null;
    try {
      final decoded = json.decode(raw);
      if (decoded is! Map) return null;
      final data = Map<String, dynamic>.from(decoded);
      final version = (data['version'] as num?)?.toInt() ?? 1;
      if (version < 1 || version > kSaveDataVersion) return null;
      if (data['player'] is! Map || data['time'] is! Map) return null;
      return data;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> hasSave() async => (await loadGame()) != null;

  @override
  Future<bool> hasStoredData() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.containsKey(autoKey) || prefs.containsKey(pendingKey)) {
      return true;
    }
    return legacySlots.any((s) => prefs.containsKey('$legacyPrefix$s'));
  }

  @override
  Future<void> deleteSave() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(autoKey);
    await prefs.remove(pendingKey);
    for (final slot in legacySlots) {
      await prefs.remove('$legacyPrefix$slot');
    }
  }
}

Map<String, dynamic> buildSaveData({
  required PlayerModel player,
  required GameTime time,
  required Map<String, NpcModel> npcs,
  required Map<String, QuestModel> quests,
  required Map<String, int> flags,
  required List<InventoryStack> inventory,
  required String weather,
  required int chapter,
  Map<String, dynamic>? world,
  int version = kSaveDataVersion,
}) => {
  'version': version,
  'player': player.toJson(),
  'time': time.toJson(),
  'npcs': npcs.map((k, v) => MapEntry(k, v.relationship)),
  'quests': quests.map((k, v) => MapEntry(k, v.toJson())),
  'flags': flags,
  'inventory': inventory.map((e) => e.toJson()).toList(),
  'weather': weather,
  'chapter': chapter,
  'world': ?world,
  'savedAt': DateTime.now().toIso8601String(),
};
