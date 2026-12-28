import 'dart:async';
import 'dart:convert';

import '../game/state/game_state.dart';
import 'save_service.dart';

/// Keeps the single automatic save record up to date.
///
/// [GameState] notifications (money, stats, time, inventory, quests, flags,
/// outfit, ...) are coalesced through a short debounce window, while callers
/// can persist important events at once with [saveNow] (building entry,
/// sleeping, app pause, Exit). Movement and heading are sampled by the game
/// screen through [onPositionTick] and only written when they changed.
class AutoSaveService {
  AutoSaveService(
    this._state,
    this._readWorld, {
    PrefsSaveService? save,
  }) : _save = save ?? PrefsSaveService();

  final GameState _state;
  final Map<String, dynamic>? Function() _readWorld;
  final PrefsSaveService _save;

  /// Window used to merge bursts of notifications into one write.
  static const Duration debounceWindow = Duration(milliseconds: 900);

  Timer? _debounce;
  Future<void> _writeChain = Future.value();
  bool _started = false;
  bool _stopped = false;
  bool _writing = false;
  bool _dirty = false;
  String? _lastWorldSignature;

  void start() {
    if (_started) return;
    _started = true;
    _stopped = false;
    _state.addListener(_onStateChanged);
    _lastWorldSignature = _signature(_readWorld());
  }

  /// Stops listening for changes. Does not delete anything; call [saveNow]
  /// first when the session is closing.
  void stop() {
    if (!_started) return;
    _stopped = true;
    _state.removeListener(_onStateChanged);
    _debounce?.cancel();
    _debounce = null;
  }

  void _onStateChanged() => scheduleSave();

  /// Schedules one save after [debounceWindow]. Notifications that arrive
  /// while a save is already scheduled do not push it back, so continuous
  /// changes (like walking energy drain) still write at a steady pace.
  void scheduleSave() {
    if (!_started || _stopped) return;
    if (_debounce?.isActive ?? false) return;
    _debounce = Timer(debounceWindow, () {
      _debounce = null;
      unawaited(saveNow());
    });
  }

  /// Called on a periodic timer by the game screen. Saves only when the
  /// player moved, turned, changed scene, or switched view mode.
  void onPositionTick() {
    if (!_started || _stopped) return;
    final signature = _signature(_readWorld());
    if (signature == _lastWorldSignature) return;
    scheduleSave();
  }

  /// Writes the latest state immediately. Safe to call at any time; writes
  /// are serialized so an older snapshot can never overwrite a newer one.
  Future<void> saveNow() {
    if (!_started) return Future.value();
    if (_writing) {
      _dirty = true;
      return _writeChain;
    }
    _writing = true;
    _writeChain = _writeLoop();
    return _writeChain;
  }

  Future<void> _writeLoop() async {
    try {
      do {
        _dirty = false;
        await _writeOnce();
      } while (_dirty);
    } catch (_) {
      // Never let a storage failure crash the game. The next change or tick
      // retries with fresh data.
    } finally {
      _writing = false;
    }
  }

  Future<void> _writeOnce() async {
    if (!_state.isLoaded) return;
    final world = _readWorld();
    _lastWorldSignature = _signature(world);
    final snap = _state.snapshot();
    await _save.saveGame(
      buildSaveData(
        player: snap.player,
        time: snap.time,
        npcs: snap.npcs,
        quests: snap.quests,
        flags: snap.flags,
        inventory: snap.inventory,
        weather: snap.weather,
        chapter: snap.chapter,
        world: world,
      ),
    );
  }

  String? _signature(Map<String, dynamic>? world) =>
      world == null ? null : json.encode(world);
}
