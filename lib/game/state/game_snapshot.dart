import '../../models/player_model.dart';
import '../../models/game_time.dart';
import '../../models/npc_model.dart';
import '../../models/quest_model.dart';
import '../../models/item_model.dart';

/// Where the player was when the game was saved: the active scene (town or
/// building interior), world coordinates, view heading and view mode.
class WorldSaveState {
  final String? interiorId;
  final double? x;
  final double? y;
  final double? yaw;
  final double? pitch;
  final bool firstPerson;

  const WorldSaveState({
    this.interiorId,
    this.x,
    this.y,
    this.yaw,
    this.pitch,
    this.firstPerson = true,
  });

  bool get hasPosition => x != null && y != null;

  Map<String, dynamic> toJson() => {
    'inside': interiorId != null,
    'locationId': interiorId,
    if (x != null) 'x': x,
    if (y != null) 'y': y,
    if (yaw != null) 'yaw': yaw,
    if (pitch != null) 'pitch': pitch,
    'firstPerson': firstPerson,
  };

  /// Parses saved world data. Missing or invalid numbers are ignored so a
  /// damaged world block degrades to a default spawn instead of failing the
  /// whole save.
  factory WorldSaveState.fromJson(Map<String, dynamic> json) {
    double? number(dynamic value) {
      if (value is num && value.isFinite) return value.toDouble();
      return null;
    }

    final rawId = json['locationId'];
    final interiorId = rawId is String && rawId.isNotEmpty ? rawId : null;
    final x = number(json['x']);
    final y = number(json['y']);
    final yaw = number(json['yaw']);
    final pitch = number(json['pitch']);
    final firstPerson = json['firstPerson'] is bool
        ? json['firstPerson'] as bool
        : true;
    return WorldSaveState(
      interiorId: interiorId,
      x: x != null && x.isFinite ? x : null,
      y: y != null && y.isFinite ? y : null,
      yaw: yaw != null && yaw.isFinite ? yaw : null,
      pitch: pitch != null && pitch.isFinite ? pitch : null,
      firstPerson: firstPerson,
    );
  }
}

class GameStateSnapshot {
  final PlayerModel player;
  final GameTime time;
  final Map<String, NpcModel> npcs;
  final Map<String, QuestModel> quests;
  final Map<String, int> flags;
  final List<InventoryStack> inventory;
  final String weather;
  final int chapter;

  const GameStateSnapshot({
    required this.player,
    required this.time,
    required this.npcs,
    required this.quests,
    required this.flags,
    required this.inventory,
    this.weather = 'sunny',
    this.chapter = 1,
  });

  bool hasFlag(String key) => (flags[key] ?? 0) > 0;

  Map<String, dynamic> toJson() => {
    'player': player.toJson(),
    'time': time.toJson(),
    'npcs': npcs.map((k, v) => MapEntry(k, {'relationship': v.relationship})),
    'quests': quests.map((k, v) => MapEntry(k, v.toJson())),
    'flags': flags,
    'inventory': inventory.map((e) => e.toJson()).toList(),
    'weather': weather,
    'chapter': chapter,
  };
}
