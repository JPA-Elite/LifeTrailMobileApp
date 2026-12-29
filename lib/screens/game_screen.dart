import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../game/life_game.dart';
import '../game/systems/transport_system.dart';
import '../game/weather.dart';
import '../game/state/game_state.dart';
import '../game/state/phone_state.dart';
import '../game/world/interactable.dart';
import '../game/world/mini_map_scene.dart';
import '../services/game_data_service.dart';
import '../services/auto_save_service.dart';
import '../services/audio_service.dart';
import 'atm_screen.dart';
import '../game/world/map_data.dart';
import '../game/world/vehicle.dart';
import '../widgets/game_hud.dart';
import '../widgets/action_buttons.dart';
import '../widgets/dialogue_box.dart';
import '../widgets/mini_map.dart';
import '../models/location_dialogue.dart';
import '../models/npc_model.dart';
import '../models/outfit.dart';
import '../models/player_model.dart';
import '../models/prop_features.dart';
import '../models/quest_model.dart';
import '../models/venue.dart';
import '../game/systems/bookstore_features.dart';
import '../game/systems/core_systems.dart';
import '../game/systems/repair_shop_features.dart';
import '../game/systems/town_features.dart';
import '../game/systems/venue_system.dart';
import 'bench_relax_screen.dart';
import 'bookstore_relax_screen.dart';
import 'cooking_screen.dart';
import 'dining_table_screen.dart';
import 'phone/contacts_app.dart';
import 'phone/finance_app.dart';
import 'phone/messages_app.dart';
import 'phone/school_app.dart';
import 'phone/calendar_app.dart';
import 'phone/quests_app.dart';
import 'relax_scene_screen.dart';
import 'repair_relax_screen.dart';
import 'town_relax_screen.dart';
import 'transport_booking_sheet.dart';
import 'trash_bin_screen.dart';
import 'tv_screen.dart';
import 'venue_scene_screen.dart';
import 'wardrobe_screen.dart';
import 'window_view_screen.dart';

/// A tracked map pointer: position + landing time for pinch pairing.
class _TouchDown {
  Offset pos;
  final int timeMs;

  /// True when the finger landed on the joystick corner: it steers the
  /// player and must never pan the camera.
  final bool joystick;
  _TouchDown(this.pos, this.timeMs, {this.joystick = false});
}

enum _EmergencyStage {
  none,
  collapse,
  insideHelp,
  energyHelp,
  happinessHelp,
  ambulanceArrives,
  fading,
  riding,
  arriving,
  waking,
}

enum _EmergencyKind { health, energy, happiness }

class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen>
    with WidgetsBindingObserver {
  LifeGame? _game;
  Interactable? _nearest;
  bool _running = false;
  String _message = '';
  Timer? _messageTimer;
  TownWeather _weather = TownWeather.sunny;
  DialogueNode? _dialogue;
  String? _dialogueNpcId;
  String? _locationSheet;
  String? _error;
  bool _hailReady = false;
  bool _rideDialogOpen = false;
  late final AutoSaveService _autoSave;
  Timer? _autoSaveTick;
  bool _autoSaveStarted = false;
  bool _exiting = false;

  /// Real-time gameplay clock: one game minute is added for every second of
  /// play. The same tick also runs the rain exposure rule (no umbrella in
  /// the rain costs one health every five seconds).
  Timer? _activityTick;
  bool _appPaused = false;
  bool _umbrellaOpen = false;
  int _rainExposure = 0;

  /// Sleep transition: fades the whole screen to black, advances to next
  /// morning, then fades back. While [_sleeping] the overlay blocks input.
  bool _sleeping = false;
  double _sleepFade = 0.0;

  /// 0-stat emergency cutscene. Health: collapse, NPC help (indoors),
  /// ambulance arrival, scripted Hospital ride and waking in the Hospital.
  /// Energy or happiness: collapse, a nearby person helps on the spot
  /// (food and water, or a kind talk), then the player stands back up.
  bool _emergency = false;
  double _emergencyDim = 0.0;
  _EmergencyStage _emergencyStage = _EmergencyStage.none;
  String _emergencyCaption = '';
  int _lastObservedHealth = 100;
  int _lastObservedEnergy = 100;
  int _lastObservedHappiness = 100;

  /// Raw two-finger tracking for pinch zoom, scoped to the GameWidget.
  /// Taps on buttons/HUD/dialogs hit-test above the game, so they never
  /// enter this tracker. A pinch engages ONLY when both fingers land
  /// within [_pinchTogetherMs] of each other (two hands together): the
  /// walking finger is seconds old, so walk + incidental brush/tap can
  /// never form a pinch pair and drift the zoom. A passive Listener
  /// sees every map pointer with no gesture-arena slop.
  final Map<int, _TouchDown> _touches = {};
  double _pinchBaseDist = 0;

  /// Fingers closer than this never start a pinch: near-adjacent
  /// pointers turn 1px tremors into huge ratios.
  static const double _minPinchDist = 48;

  /// Finger-distance change below this is thumb tremor, not a pinch.
  static const double _pinchSlop = 10;

  /// Both fingers must land within this window to count as one pinch.
  static const int _pinchTogetherMs = 500;

  /// Joystick corner (bottom-left): drags starting here steer the
  /// player and never pan the camera.
  static const double _joyZoneW = 200;
  static const double _joyZoneH = 240;

  bool _pinchActive = false;

  bool _inJoystickZone(Offset pos) {
    final h = MediaQuery.of(context).size.height;
    return pos.dx < _joyZoneW && pos.dy > h - _joyZoneH;
  }

  void _pinchDown(PointerDownEvent e) {
    _touches[e.pointer] = _TouchDown(
      e.position,
      DateTime.now().millisecondsSinceEpoch,
      joystick: _inJoystickZone(e.position),
    );
    _pinchActive = false;
    if (_touches.length == 2) {
      final pts = _touches.values.toList();
      // A steering thumb is never half of a pinch: pairing it with a map
      // finger turned steering wiggles into zoom pulses (screen shake).
      // Pinch needs two free map fingers landing together.
      if (pts.any((p) => p.joystick)) return;
      final landedTogether =
          (pts[0].timeMs - pts[1].timeMs).abs() <= _pinchTogetherMs;
      _pinchBaseDist = (pts[0].pos - pts[1].pos).distance;
      if (landedTogether && _pinchBaseDist >= _minPinchDist) {
        _pinchActive = true;
        _game?.pinchStart();
      }
    }
  }

  void _pinchMove(PointerMoveEvent e) {
    final touch = _touches[e.pointer];
    if (touch == null) return;
    touch.pos = e.position;
    // Single free finger dragging the open map: pan the camera so the
    // user can explore. Joystick drags are excluded, but in first-person
    // view a second free finger still turns the view while the joystick
    // is held for walking or running.
    if (!touch.joystick &&
        (_touches.length == 1 ||
            ((_game?.firstPerson ?? false) &&
                _touches.values.every(
                  (t) => identical(t, touch) || t.joystick,
                )))) {
      _game?.panBy(e.delta);
      return;
    }
    if (_touches.length != 2 || !_pinchActive || _pinchBaseDist <= 0) return;
    final pts = _touches.values.toList();
    // Belt and braces with _pinchDown: steering movement must never drive
    // the zoom, even if a pair somehow engaged mid-gesture.
    if (pts.any((p) => p.joystick)) {
      _pinchActive = false;
      _pinchBaseDist = 0;
      return;
    }
    final d = (pts[0].pos - pts[1].pos).distance;
    if (d <= 0 || (d - _pinchBaseDist).abs() < _pinchSlop) return;
    _game?.pinchZoomBy(d / _pinchBaseDist);
    _pinchBaseDist = d;
  }

  void _pinchUp(PointerEvent e) {
    _touches.remove(e.pointer);
    if (_touches.length < 2) {
      _pinchBaseDist = 0;
      _pinchActive = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _messageTimer?.cancel();
    _autoSaveTick?.cancel();
    _activityTick?.cancel();
    if (_autoSaveStarted) {
      // Best-effort final save for routes that leave without pressing Exit.
      if (!_exiting) unawaited(_autoSave.saveNow());
      _autoSave.stop();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _appPaused = true;
      if (_autoSaveStarted) unawaited(_autoSave.saveNow());
    } else if (state == AppLifecycleState.resumed) {
      _appPaused = false;
    }
  }

  /// Starts background saving after the saved world state (if any) has been
  /// restored, so a default spawn can never overwrite the real save.
  void _startAutoSave() {
    if (_autoSaveStarted) return;
    _autoSaveStarted = true;
    _autoSave.start();
    _autoSaveTick?.cancel();
    _autoSaveTick = Timer.periodic(const Duration(seconds: 3), (_) {
      _autoSave.onPositionTick();
    });
    _activityTick?.cancel();
    _activityTick = Timer.periodic(const Duration(seconds: 1), (_) {
      _onActivitySecond();
    });
  }

  /// One real second of gameplay: advance the game clock by one minute and
  /// apply rain exposure while the player is outside without an umbrella.
  void _onActivitySecond() {
    if (!mounted || _appPaused) return;
    final game = _game;
    if (game == null || !game.isReady) return;
    final gs = ref.read(gameStateProvider);
    gs.advanceMinutes(1);

    final sheltered = game.isShelteredFromRain;
    if (_umbrellaOpen && sheltered) {
      // Under a roof or inside a vehicle: put the umbrella away.
      _setUmbrella(false);
    }
    final raining = _isRainingNow(game);
    if (raining && !sheltered) {
      if (_umbrellaOpen) {
        _rainExposure = 0;
      } else {
        _rainExposure += 1;
        if (_rainExposure >= 5) {
          _rainExposure = 0;
          if (gs.player.health > 0) {
            gs.changeHealth(-1);
            _flashMessage(
              'You are getting soaked. -1 health. Use an umbrella!',
              seconds: 3,
            );
          }
        }
      }
    } else {
      _rainExposure = 0;
    }
  }

  void _setUmbrella(bool open) {
    final game = _game;
    if (game == null) return;
    game.setPlayerUmbrella(open);
    _syncState(() {
      _umbrellaOpen = open;
      if (!open) _rainExposure = 0;
    });
  }

  /// Frame-safe setState for game-engine callbacks (nearest-changed,
  /// enter/leave, toasts). The Flame engine ticks inside the framework's
  /// build/layout phase, so a raw setState there throws "setState() called
  /// during build". When a frame is in progress the update waits for its
  /// end (at most ~1 frame of delay); otherwise it applies immediately.
  void _syncState(VoidCallback fn) {
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.idle) {
      setState(fn);
    } else {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(fn);
      });
    }
  }

  /// Toast-style transient banner: shows for a few seconds then clears
  /// itself, so "You head back outside" never sticks on screen forever.
  void _flashMessage(String text, {int seconds = 3}) {
    _messageTimer?.cancel();
    _syncState(() => _message = text);
    _messageTimer = Timer(Duration(seconds: seconds), () {
      _syncState(() => _message = '');
    });
  }

  /// Switches the game between the first-person view and the top-down map.
  void _toggleView() {
    final game = _game;
    if (game == null) return;
    game.toggleFirstPerson();
    _flashMessage(
      game.firstPerson ? 'First Person view' : 'Top View',
      seconds: 2,
    );
  }

  /// View switch under the HUD cards.
  Widget _leftControls(LifeGame? game) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [_viewToggleButton(game)],
  );

  /// Starts the matching cutscene for the first stat that is at zero.
  void _startEmergencyForZeroStats() {
    if (!mounted) return;
    final gs = ref.read(gameStateProvider);
    final kind = gs.player.health <= 0
        ? _EmergencyKind.health
        : gs.player.energy <= 0
        ? _EmergencyKind.energy
        : gs.player.happiness <= 0
        ? _EmergencyKind.happiness
        : null;
    if (kind != null) unawaited(_startEmergency(kind));
  }

  /// View switch tucked under the HUD cards: a clear, labelled pill showing
  /// the current view and how to swap. The 48px tap target and plain wording
  /// replace the old tiny icon-only square, which was hard to spot and easy
  /// to miss with a thumb.
  Widget _viewToggleButton(LifeGame? game) {
    final firstPerson = game?.firstPerson ?? true;
    final title = firstPerson ? 'First Person' : 'Top View';
    final hint = firstPerson ? 'Tap for map' : 'Tap for 3D';
    return Semantics(
      button: true,
      label:
          '$title view. Tap to switch to '
          '${firstPerson ? 'top view' : 'first person view'}.',
      child: Tooltip(
        message: firstPerson
            ? 'Switch to Top View'
            : 'Switch to First Person view',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: const ValueKey('view-toggle'),
            onTap: _toggleView,
            borderRadius: BorderRadius.circular(24),
            child: Ink(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: firstPerson
                      ? const [Color(0xFF3C9A70), Color(0xFF1F5F45)]
                      : const [Color(0xFF3B6B96), Color(0xFF1F4260)],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.32),
                  width: 1.2,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    firstPerson ? Icons.person_rounded : Icons.map_rounded,
                    color: Colors.white,
                    size: 21,
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            height: 1.05,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          hint,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            height: 1.05,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    WidgetsBinding.instance.addObserver(this);
    _autoSave = AutoSaveService(
      ref.read(gameStateProvider),
      () => _game?.saveWorldState(),
    );
    // Watch for health, energy or happiness reaching zero from any source
    // (rain, crashes or walking) and start the
    // matching cutscene once. GameState is a ChangeNotifierProvider, so `prev`
    // and `next` are the same mutated object; keep our own previous values.
    _lastObservedHealth = ref.read(gameStateProvider).player.health;
    _lastObservedEnergy = ref.read(gameStateProvider).player.energy;
    _lastObservedHappiness = ref.read(gameStateProvider).player.happiness;
    ref.listenManual<GameState>(gameStateProvider, (prev, next) {
      final health = next.player.health;
      final energy = next.player.energy;
      final happiness = next.player.happiness;
      final beforeHealth = _lastObservedHealth;
      final beforeEnergy = _lastObservedEnergy;
      final beforeHappiness = _lastObservedHappiness;
      _lastObservedHealth = health;
      _lastObservedEnergy = energy;
      _lastObservedHappiness = happiness;
      final zeroed =
          (health <= 0 && beforeHealth > 0) ||
          (energy <= 0 && beforeEnergy > 0) ||
          (happiness <= 0 && beforeHappiness > 0);
      if (zeroed) {
        Future.microtask(() {
          if (mounted) _startEmergencyForZeroStats();
        });
      }
    });
    // Register schedule-sync listener once (not inside build).
    ref.listenManual<GameState>(gameStateProvider, (prev, next) {
      if (prev?.time.minutes != next.time.minutes ||
          prev?.time.day != next.time.day) {
        Future.microtask(() {
          _refreshNpcMarkers();
          // Keep the room/town tint in step with activities that advance
          // the clock (TV, cooking, eating, travel).
          _game?.setDayPeriod(next.time.period);
          _game?.setGameDay(next.time.day);
          _game?.setGameClock(next.time.day, next.time.minutes);
        });
      }
    });
    _boot();
  }

  Future<void> _boot() async {
    try {
      await GameDataService().loadAll();
      final gs = ref.read(gameStateProvider);
      if (!gs.isLoaded) {
        gs.loadSnapshot(
          player: gs.player,
          time: gs.time,
          npcs: Map.of(GameDataService().npcs),
          quests: Map.of(GameDataService().quests),
          flags: {},
          inventory: [],
        );
      }
      // Saves from before the kitchen existed get a one-time starter pantry.
      gs.ensureStarterPantry();
      _game = LifeGame(
        onNearestChanged: (n) => _syncState(() => _nearest = n),
        // Walking through a door swaps the Flame world for the interior
        // scene, so close the action sheet: inside, the room's own
        // activity point opens it again. Entry costs 20 min and follows the
        // building's real opening hours.
        canEnterLocation: (id) =>
            ref.read(gameStateProvider).canEnterBuilding(id),
        locationBlockedMessage: (id) =>
            ref.read(gameStateProvider).buildingBlockedMessage(id),
        onEnterLocation: _handleEnterLocation,
        onOpenLocationMenu: (id) => _syncState(() => _locationSheet = id),
        onLeftLocation: (id) {
          ref.read(gameStateProvider).setCurrentLocation('town');
          _syncState(() => _locationSheet = null);
          unawaited(_autoSave.saveNow());
        },
        onTalkTo: _talkTo,
        onMessage: (m) => _flashMessage(m),
        onSitDown: _performSitDown,
        onSleepInBed: _sleepInBed,
        onUseAtm: _openAtm,
        // Public transport wallet hooks: fares are paid once from the
        // player's cash in GameState, and never go negative.
        walletBalance: () => ref.read(gameStateProvider).player.money,
        chargeFare: (fare) => ref.read(gameStateProvider).removeMoney(fare).ok,
        onRideOffer: _handleRideOffer,
        onRideOfferClosed: _handleRideOfferClosed,
        onRideStateChanged: () => _syncState(() {}),
        onHailAvailable: (available) =>
            _syncState(() => _hailReady = available),
        // Walking burns 1 energy per minute, running 1 per 30 seconds.
        // GameState clamps at zero, so this is safe even when exhausted.
        onExertion: (points) {
          final gs = ref.read(gameStateProvider);
          if (!mounted || gs.player.energy <= 0) return;
          gs.changeEnergy(-points);
        },
        onWeatherChanged: (kind) {
          _syncState(() {
            _weather = kind;
            _rainExposure = 0;
          });
          _flashMessage('${kind.label}: ${kind.sentence}', seconds: 4);
        },
        onThunder: () {
          if (mounted) HapticFeedback.mediumImpact();
        },
        // Each vehicle impact costs exactly 1 health (LifeGame rate-limits
        // repeats to one hit every two seconds) and knocks 2 off your mood.
        onVehicleCrash: (kind) {
          final gs = ref.read(gameStateProvider);
          if (!mounted || gs.player.health <= 0) return;
          gs.changeHealth(-1);
          gs.addHappiness(-2);
          HapticFeedback.heavyImpact();
          AudioService().interact();
          final what = switch (kind) {
            VehicleKind.bicycle => 'bicycle',
            VehicleKind.ebike => 'e-bike',
            VehicleKind.tractor => 'tractor',
            VehicleKind.bus => 'bus',
            VehicleKind.publicBus => 'public bus',
            VehicleKind.minibus => 'minibus',
            VehicleKind.truck => 'truck',
            VehicleKind.ambulance => 'ambulance',
            VehicleKind.fireTruck => 'fire truck',
            VehicleKind.van => 'van',
            VehicleKind.car => 'car',
          };
          _flashMessage('A $what hit you! -1 health, -2 mood.');
        },
      );
      _weather = _game!.weather.kind;
      if (mounted) setState(() {});
      _waitForGameReady();
    } catch (e) {
      if (mounted) setState(() => _error = 'Failed to start game: $e');
    }
  }

  Future<void> _waitForGameReady() async {
    for (var i = 0; i < 200; i++) {
      final game = _game;
      if (!mounted) return;
      if (game != null && game.isReady) {
        final gs = ref.read(gameStateProvider);
        final resume = gs.resumeWorld;
        if (resume != null) {
          await game.restoreWorldState(resume);
          if (!mounted) return;
          gs.clearResumeWorld();
        }
        _startAutoSave();
        _refreshNpcMarkers();
        game.setDayPeriod(gs.time.period);
        game.setGameDay(gs.time.day);
        game.setGameClock(gs.time.day, gs.time.minutes);
        // Trigger a rebuild in case the first frame rendered
        // while the game was still loading.
        if (mounted) setState(() {});
        if (gs.player.health <= 0 ||
            gs.player.energy <= 0 ||
            gs.player.happiness <= 0) {
          Future.microtask(() {
            if (mounted) _startEmergencyForZeroStats();
          });
        }
        // First-person view: tell the player how to look around and how to
        // switch to the top-down map.
        _flashMessage(
          'Drag the screen to look around. Use the view button under the top bar to switch between First Person and Top View.',
          seconds: 6,
        );
        return;
      }
      await Future.delayed(const Duration(milliseconds: 50));
    }
    // Timed out but the GameWidget (shown unconditionally below) will
    // still finish loading on its own; refresh markers anyway.
    _refreshNpcMarkers();
  }

  void _refreshNpcMarkers() {
    final game = _game;
    if (game == null || !game.isReady) return;
    final gs = ref.read(gameStateProvider);
    // Summertime Saga: NPCs appear only where schedule says they are, and
    // they loiter by the door of that place. Positions come from the map
    // data so the markers can never drift out of sync with the town layout.
    final locCenters = <String, Vector2>{
      for (final l in buildTownLocations()) l.id: Vector2(l.doorX, l.doorY),
    };
    final positions = <String, Vector2>{};
    for (final e in gs.npcs.entries) {
      final loc = e.value.locationFor(gs.time.weekdayLabel, gs.time.minutes);
      // No conversations at the school gate: skip markers scheduled at school.
      if (loc == 'school') continue;
      final base = locCenters[loc] ?? Vector2(1600, 850);
      // small offset per NPC to avoid overlap (like Summertime Saga crowd)
      final offset = switch (e.key) {
        'alex' => Vector2(-80, -10),
        'maria' => Vector2(80, 10),
        'ben' => Vector2(0, 40),
        _ => Vector2.zero(),
      };
      positions[e.key] = base + offset;
    }
    _game?.spawnNpcMarkers(positions, {
      for (final e in gs.npcs.entries) e.key: e.value.name,
    });
  }

  void _talkTo(String npcId) {
    final gs = ref.read(gameStateProvider);
    final data = GameDataService();
    final npc = gs.npcs[npcId];
    if (npc == null) return;
    // Summertime Saga: NPC availability mirrors schedule
    final expectedLoc = npc.locationFor(gs.time.weekdayLabel, gs.time.minutes);
    // Not hard-blocking talk, but flavor if you catch them out of place
    AudioService().interact();
    if (!gs.canDoActivity('talk')) {
      _flashMessage('Too tired to talk. Rest!');
      return;
    }
    gs.applyActivity('talk');
    gs.adjustRelationship(npcId, 1);
    gs.setFlag('met_$npcId');
    _syncNpcQuests(gs, npc, expectedLoc);
    final allNodes = data.dialogues[npc.dialogueId] ?? [];
    // Filter nodes by Summertime Saga gates (relationship/flags/quest)
    final nodes = allNodes
        .where(
          (n) => n.isAvailable(
            relationship: npc.relationship,
            flags: gs.flags,
            quests: gs.quests,
          ),
        )
        .toList();
    if (nodes.isEmpty) {
      _flashMessage('${npc.name} ($expectedLoc): Hello!');
      return;
    }
    // Prefer 'start' that is available, else first available
    final start = nodes.where((n) => n.id == 'start');
    setState(() {
      _dialogueNpcId = npcId;
      _dialogue = start.isNotEmpty ? start.first : nodes.first;
    });
  }

  /// Summertime Saga flow: talking to an NPC starts any quest of theirs that
  /// has already unlocked, then advances its location/time-gated objectives.
  ///
  /// [locationId] is where the schedule says the NPC currently is, i.e. the
  /// only place they can be talked to.
  void _syncNpcQuests(GameState gs, NpcModel npc, String locationId) {
    final now = gs.time.minutes;
    for (final id in gs.quests.keys.toList()) {
      if (gs.quests[id]?.npcId != npc.id) continue;
      if (gs.quests[id]!.status == QuestStatus.available) gs.startQuest(id);
      if (gs.quests[id]!.status != QuestStatus.active) continue;
      switch (id) {
        case 'missing_wallet':
          gs.completeObjective(id, 'talk_maria');
          break;
        case 'alex_confide':
          // "Talk to Alex at the plaza after school (15:30-18:00)"
          if (locationId == 'plaza' && now >= 15 * 60 + 30 && now < 18 * 60) {
            gs.completeObjective(id, 'talk_alex_plaza');
          }
          // "Impress Alex with your charm"
          if (gs.player.charm >= 12) gs.completeObjective(id, 'charm_check');
          // "Return when Alex trusts you"
          if (npc.relationship >= 18) gs.completeObjective(id, 'earn_trust');
          // Opens the gated [Confide] branch in alex.json.
          gs.setFlag('alex_confided_check');
          break;
        case 'gym_initiation':
          // "Talk to Ben at the café after 17:00"
          if (locationId == 'workplace' && now >= 17 * 60) {
            gs.completeObjective(id, 'talk_ben_work');
          }
          // "Reach Strength 14 at park gym"
          if (gs.player.strength >= 14) {
            gs.completeObjective(id, 'train_strength');
          }
          break;
      }
    }
  }

  void _advanceDialogue() {
    final data = GameDataService();
    if (_dialogue == null || _dialogueNpcId == null) return;
    if (_dialogue!.next == null) {
      setState(() => _dialogue = null);
      return;
    }
    final nodes = data.dialogues[_dialogueNpcId!] ?? [];
    final next = nodes.where((n) => n.id == _dialogue!.next);
    setState(() => _dialogue = next.isEmpty ? null : next.first);
  }

  void _choose(DialogueChoice choice) {
    final gs = ref.read(gameStateProvider);
    // Summertime Saga: choices may affect relationship + stats via effects map
    for (final e in choice.effects.entries) {
      switch (e.key) {
        case 'relationship':
          if (_dialogueNpcId != null) {
            gs.adjustRelationship(_dialogueNpcId!, e.value);
          }
          break;
        case 'charm':
          gs.addCharm(e.value);
          break;
        case 'intelligence':
          gs.addIntelligence(e.value);
          break;
        case 'strength':
          gs.addStrength(e.value);
          break;
        case 'money':
          if (e.value >= 0) {
            gs.addMoney(e.value);
          } else {
            gs.removeMoney(-e.value);
          }
          break;
        case 'happiness':
          gs.addHappiness(e.value);
          break;
        case 'energy':
          gs.changeEnergy(e.value);
          break;
        case 'health':
          gs.changeHealth(e.value);
          break;
      }
    }
    if (choice.setFlag != null) gs.setFlag(choice.setFlag!);
    final data = GameDataService();
    if (choice.next == null) {
      setState(() => _dialogue = null);
      return;
    }
    final nodes = data.dialogues[_dialogueNpcId!] ?? [];
    final next = nodes.where((n) => n.id == choice.next);
    setState(() => _dialogue = next.isEmpty ? null : next.first);
  }

  void _performSitDown() {
    final gs = ref.read(gameStateProvider);
    final before = gs.player.energy;
    gs.restSit();
    AudioService().interact();
    final gained = gs.player.energy - before;
    _flashMessage(
      gained <= 0
          ? 'You take a seat and enjoy the moment.'
          : 'You sit down and catch your breath. (+$gained Energy)',
      seconds: 4,
    );
  }

  /// Sofa, park bench or repair-shop seat: open the dedicated relaxation
  /// scene. It adds happiness every five seconds and closes itself when the
  /// bar is full.
  void _performRelax(RelaxSpot spot, {String? venueId}) {
    final gs = ref.read(gameStateProvider);
    final isBench = spot == RelaxSpot.bench;
    if (gs.player.happiness >= PlayerModel.happinessMax) {
      _flashMessage(
        'You are already full of happiness — no need to sit down.',
        seconds: 4,
      );
      return;
    }
    AudioService().interact();
    showGeneralDialog<SofaRelaxResult>(
      context: context,
      barrierDismissible: false,
      barrierLabel: switch (spot) {
        RelaxSpot.bench => 'Relax on the bench',
        RelaxSpot.workbench => 'Take a break at the workbench',
        RelaxSpot.waitingChair => 'Wait on the waiting chair',
        RelaxSpot.readingChair => 'Sit in the reading chair',
        RelaxSpot.town => 'Take a quiet break',
        RelaxSpot.sofa => 'Relax on the sofa',
      },
      barrierColor: Colors.black.withAlpha(190),
      transitionDuration: const Duration(milliseconds: 380),
      pageBuilder: (_, animation, second) => switch (spot) {
        RelaxSpot.bench => const BenchRelaxScreen(),
        RelaxSpot.workbench => const RepairShopRelaxScreen(
          spot: RelaxSpot.workbench,
        ),
        RelaxSpot.waitingChair => const RepairShopRelaxScreen(
          spot: RelaxSpot.waitingChair,
        ),
        RelaxSpot.readingChair => const BookstoreRelaxScreen(),
        RelaxSpot.town => TownRelaxScreen(locationId: venueId ?? 'park'),
        RelaxSpot.sofa => const SofaRelaxScreen(),
      },
      transitionBuilder: (_, animation, second, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.97, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    ).then((result) {
      if (!mounted || result == null) return;
      if (result.reachedFull) {
        _flashMessage('Happiness full — you feel wonderful!', seconds: 4);
      } else if (result.gained > 0) {
        _flashMessage(
          isBench
              ? 'You stand up from the bench feeling +${result.gained} happier.'
              : 'You stand up feeling +${result.gained} happier.',
          seconds: 4,
        );
      } else {
        final message = switch (spot) {
          RelaxSpot.bench => 'You stand up from the bench feeling refreshed.',
          RelaxSpot.workbench =>
            'You stand up from the workbench feeling refreshed.',
          RelaxSpot.waitingChair =>
            'You stand up from the waiting chair feeling refreshed.',
          RelaxSpot.readingChair =>
            'You stand up from the reading chair feeling refreshed.',
          RelaxSpot.town => 'You stand up from your quiet corner refreshed.',
          RelaxSpot.sofa => 'You stand up feeling cozy.',
        };
        _flashMessage(message, seconds: 4);
      }
    });
  }

  /// Home closet: open the dress-up room. Changes are applied to the player
  /// model immediately, so the sprite behind the scene updates as soon as
  /// the player picks a tee or a pair of shorts.
  void _openWardrobe() {
    AudioService().interact();
    showGeneralDialog<WardrobeResult>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Close the closet',
      barrierColor: Colors.black.withAlpha(200),
      transitionDuration: const Duration(milliseconds: 450),
      pageBuilder: (_, animation, second) => const WardrobeScreen(),
      transitionBuilder: (_, animation, second, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    ).then((result) {
      if (!mounted || result == null) return;
      final player = ref.read(gameStateProvider).player;
      final tee = OutfitCatalog.shirtAt(player.shirtIndex);
      final bottoms = OutfitCatalog.shortsAt(player.shortsIndex);
      if (result.changed) {
        // Changing clothes takes a few minutes.
        ref.read(gameStateProvider).advanceMinutes(5);
        _flashMessage(
          'Looking sharp — ${tee.name} with ${bottoms.name}.',
          seconds: 4,
        );
      } else {
        _flashMessage('You close the closet. ${tee.name} it is.', seconds: 3);
      }
    });
  }

  /// Shared full-screen scene transition, matching the wardrobe/sofa
  /// presentation for the TV, kitchen, table, and window scenes.
  Future<T?> _showScene<T>({
    required Widget scene,
    required String barrierLabel,
    Color barrierColor = const Color(0xDE000000),
  }) {
    AudioService().interact();
    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: false,
      barrierLabel: barrierLabel,
      barrierColor: barrierColor,
      transitionDuration: const Duration(milliseconds: 380),
      pageBuilder: (_, animation, secondaryAnimation) => scene,
      transitionBuilder: (_, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.97, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  void _openTv() {
    _showScene<TvResult>(
      scene: const TvScreen(),
      barrierLabel: 'Watch television',
    ).then((result) {
      if (!mounted || result == null || !result.watched) return;
      final title = result.lastChannel?.title ?? 'television';
      final browsed = result.pagesVisited > 0
          ? ', ${result.pagesVisited} '
                '${result.pagesVisited == 1 ? 'page' : 'pages'} browsed'
          : '';
      _flashMessage(
        'You turn off $title. Energy -${result.energySpent}, '
        '+${result.minutes} min across ${result.sessions} '
        '${result.sessions == 1 ? 'visit' : 'visits'}$browsed.',
        seconds: 5,
      );
    });
  }

  Future<void> _openCooking() async {
    final result = await _showScene<CookingResult>(
      scene: const CookingScreen(),
      barrierLabel: 'Cook in the kitchen',
    );
    if (!mounted || result == null) return;
    if (result.openHomeMenu) {
      _syncState(() => _locationSheet = 'home');
      return;
    }
    if (result.lastCooked != null) {
      _flashMessage(
        '${result.lastCooked} is plated and waiting on the dining table.',
        seconds: 4,
      );
    }
    if (result.openTable) {
      unawaited(_openDiningTable());
    }
  }

  Future<void> _openDiningTable() async {
    final result = await _showScene<DiningResult>(
      scene: const DiningTableScreen(),
      barrierLabel: 'Look at the dining table',
    );
    if (!mounted || result == null) return;
    if (result.ateTitle != null) {
      _flashMessage(
        'You ate ${result.ateTitle}. Energy +${result.energyGained}.',
        seconds: 4,
      );
    }
    if (result.openKitchen) {
      unawaited(_openCooking());
    }
  }

  void _openWindowView() {
    // A quiet look outside is a real moment: five minutes pass and it lifts
    // your mood, but only once per day so it cannot be farmed.
    final gs = ref.read(gameStateProvider);
    if ((gs.flags['window_gaze_day'] ?? -1) != gs.time.day) {
      gs.flags['window_gaze_day'] = gs.time.day;
      gs.advanceMinutes(5);
      gs.addHappiness(1);
    }
    _showScene<void>(
      scene: const WindowViewScreen(),
      barrierLabel: 'Look out the window',
    );
  }

  /// Opens a secondary furniture prop's own feature scene inside its
  /// building (fountain, lockers, espresso machine, pharmacy counter...).
  Future<void> _openPropVenue(String locationId, String propId) async {
    final gs = ref.read(gameStateProvider);
    final venue =
        townFeatureVenue(gs, locationId, propId) ??
        bookstoreFeatureVenue(gs, locationId, propId) ??
        repairShopFeatureVenue(gs, locationId, propId) ??
        PropFeatureCatalog.venueFor(locationId, propId);
    if (venue == null) {
      await _openVenue(locationId);
      return;
    }
    final result = await _showScene<VenueSceneResult>(
      scene: VenueSceneScreen(
        venue: venue,
        showFullMenu: false,
        leaveLabel: 'Back',
      ),
      barrierLabel: 'Use ${venue.title}',
      barrierColor: const Color(0xF2000000),
    );
    if (!mounted || result == null) return;
    if (result.actionsTaken > 0) {
      _flashMessage(
        result.lastAction == null
            ? 'You step back from the ${venue.title}.'
            : '${result.lastAction} — you step back from the ${venue.title}.',
        seconds: 4,
      );
    }
  }

  /// Opens a town trash bin's full-screen scene: pick up litter, sort
  /// recyclables, and throw garbage into the bin.
  Future<void> _openTrashBin(String binId) async {
    final result = await _showScene<TrashBinResult>(
      scene: TrashBinScreen(binId: binId),
      barrierLabel: 'Use the trash bin',
    );
    if (!mounted || result == null) return;
    if (result.message != null && result.message!.isNotEmpty) {
      _flashMessage(result.message!, seconds: 4);
    }
  }

  /// Opens a town building's full-screen "step inside" scenario. Actions
  /// inside spend real money, energy and time through [applyVenueAction].
  /// The scene can hand back to the building's classic activity list
  /// ("Full menu") or walk the player back out onto the street ("Leave").
  Future<void> _openVenue(String locationId) async {
    final venue = VenueCatalog.forId(locationId);
    if (venue == null) {
      _syncState(() => _locationSheet = locationId);
      return;
    }
    final result = await _showScene<VenueSceneResult>(
      scene: VenueSceneScreen(venue: venue),
      barrierLabel: 'Step into ${venue.title}',
      barrierColor: const Color(0xF2000000),
    );
    if (!mounted || result == null) return;
    if (result.leaveBuilding) {
      await _leaveLocation();
      return;
    }
    if (result.openMenu) {
      _syncState(() => _locationSheet = locationId);
      return;
    }
    if (result.actionsTaken > 0) {
      _flashMessage(
        result.lastAction == null
            ? 'You step back out of ${venue.title}.'
            : '${result.lastAction} — you head back out of ${venue.title}.',
        seconds: 4,
      );
    }
  }

  /// Bed interaction: confirm, fade to black, sleep to next morning 07:00
  /// with full energy, then fade back revealing the new day.
  Future<void> _sleepInBed() async {
    if (_sleeping) return;
    final ok = await showSleepConfirmDialog(context);
    if (!ok || !mounted) return;
    await _sleepWithTransition();
  }

  /// Shared sleep transition used by the bed and the Home menu button.
  /// [onClosePanel] closes the location sheet (menu path only);
  /// bed path passes null because there is no sheet to close.
  Future<void> _sleepWithTransition({VoidCallback? onClosePanel}) async {
    if (_sleeping) return;
    _sleeping = true;
    // Fade to black (night → sleep).
    setState(() => _sleepFade = 1.0);
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    final gs = ref.read(gameStateProvider);
    AudioService().sleep();
    gs.sleep();
    unawaited(_autoSave.saveNow());
    _refreshNpcMarkers();
    // Hold black briefly while the clock/HUD already show morning behind it.
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    // Fade back in (morning reveal).
    setState(() => _sleepFade = 0.0);
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() => _sleeping = false);
    onClosePanel?.call();
    _flashMessage(
      'Good morning! Day ${gs.time.day} ${gs.time.clockLabel} ${gs.time.periodLabel}. Fully rested.',
      seconds: 4,
    );
  }

  /// 0-stat emergency sequence.
  ///
  /// Health: outside, the player collapses, an ambulance arrives while the
  /// screen fades, then the passenger-style ambulance cabin carries them to
  /// the Hospital. Indoors, nearby NPCs carry the player outside first, then
  /// the same ambulance sequence plays. The player wakes in the Hospital with
  /// some health restored so the emergency cannot loop.
  ///
  /// Energy: a nearby person comes to the player, gives them water and food
  /// until their energy returns. Happiness: a nearby person sits on the floor
  /// beside them and encourages them. Both end with the player standing up.
  /// The stat is restored to 40 so the cutscene cannot loop.
  Future<void> _startEmergency(_EmergencyKind kind) async {
    if (_emergency || _sleeping || !mounted) return;
    final game = _game;
    if (game == null || !game.isReady) return;
    final gs = ref.read(gameStateProvider);
    if (kind == _EmergencyKind.health && gs.player.health > 0) return;
    if (kind == _EmergencyKind.energy && gs.player.energy > 0) return;
    if (kind == _EmergencyKind.happiness && gs.player.happiness > 0) return;
    final roofedInside = game.isInsideBuilding && game.isShelteredFromRain;
    final hasHelpers = kind == _EmergencyKind.health && roofedInside;
    if (game.playerUmbrella) _setUmbrella(false);
    _messageTimer?.cancel();
    game.setEmergencyMode(true);
    // Energy and happiness: a nearby person starts walking over right away,
    // so the help happens in the world itself in both views.
    if (kind != _EmergencyKind.health) {
      game.spawnHelper(energy: kind == _EmergencyKind.energy);
    }
    HapticFeedback.heavyImpact();
    setState(() {
      _emergency = true;
      _emergencyDim = 0.0;
      _emergencyStage = hasHelpers
          ? _EmergencyStage.insideHelp
          : _EmergencyStage.collapse;
      _emergencyCaption = switch (kind) {
        _EmergencyKind.health =>
          hasHelpers
              ? 'You feel faint... people nearby rush to help you.'
              : 'You collapse... everything goes dark.',
        _EmergencyKind.energy => 'You are exhausted... your legs give way.',
        _EmergencyKind.happiness =>
          'Your heart feels heavy... you sink to the floor.',
      };
      _message = '';
      _dialogue = null;
      _dialogueNpcId = null;
      _locationSheet = null;
    });

    // Health: when the player collapses outside, send a real ambulance right
    // away so it drives to the roadside beside them while they fall.
    if (kind == _EmergencyKind.health &&
        !hasHelpers &&
        !game.isInsideBuilding) {
      final hero = game.player;
      if (hero != null) game.dispatchEmergencyAmbulance(hero.position);
    }

    // Let the slow collapse play out. Health dims the screen gently; the
    // energy and happiness scenes stay clear so the helper is easy to see.
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    if (kind == _EmergencyKind.health) {
      setState(() => _emergencyDim = 0.32);
    }
    await Future.delayed(const Duration(milliseconds: 2600));
    if (!mounted) return;

    if (kind != _EmergencyKind.health) {
      await _runHelpScene(kind, game);
      return;
    }
    await _runHealthScene(game, hasHelpers: hasHelpers);
  }

  /// 0 health: a real ambulance drives to the roadside beside the player,
  /// the player is loaded in, then the full passenger-style ride plays to the
  /// Hospital (cabin view, minimap and route guide). Only after the Hospital
  /// stop is reached does the screen fade to the Hospital wake scene.
  Future<void> _runHealthScene(
    LifeGame game, {
    required bool hasHelpers,
  }) async {
    if (hasHelpers) {
      // NPCs carry the player out to the door while the screen dims further.
      setState(() {
        _emergencyCaption = 'They carry you outside and call for help.';
        _emergencyDim = 0.82;
      });
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      await game.exitLocation();
      if (!mounted) return;
      setState(() => _locationSheet = null);
    } else if (game.isInsideBuilding) {
      // Open-air place (park, beach...): step outside so the ambulance can
      // reach the road beside the player.
      await game.exitLocation();
      if (!mounted) return;
      setState(() => _locationSheet = null);
    }

    final pickup = game.player?.position.clone() ?? Vector2(1560, 1595);
    final dispatched = game.dispatchEmergencyAmbulance(pickup);
    setState(() {
      _emergencyStage = _EmergencyStage.ambulanceArrives;
      _emergencyDim = 0.32;
      _emergencyCaption = dispatched
          ? 'An ambulance is on its way to you...'
          : 'An ambulance arrives. Paramedics rush to you.';
    });
    if (dispatched) {
      // Wait for the real in-world ambulance to reach the roadside stop.
      var waited = 0;
      while (mounted &&
          !game.isEmergencyAmbulanceArrived &&
          waited < 30000) {
        await Future.delayed(const Duration(milliseconds: 100));
        waited += 100;
      }
      if (!mounted) return;
      setState(() {
        _emergencyCaption = 'The ambulance arrives. Paramedics rush to you.';
      });
      await Future.delayed(const Duration(milliseconds: 1600));
    } else {
      await Future.delayed(const Duration(milliseconds: 2200));
    }
    if (!mounted) return;

    // Fade to black while the player is loaded into the ambulance.
    setState(() {
      _emergencyStage = _EmergencyStage.fading;
      _emergencyDim = 1.0;
      _emergencyCaption = '';
    });
    await Future.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;

    final started = game.startEmergencyHospitalRide();
    setState(() {
      if (started) {
        _emergencyStage = _EmergencyStage.riding;
        _emergencyDim = 0.0;
        _emergencyCaption = 'On the way to the Hospital...';
      } else {
        _emergencyStage = _EmergencyStage.fading;
        _emergencyDim = 1.0;
        _emergencyCaption = '';
      }
    });
    if (started) {
      // Ride the whole route to the Hospital stop. Game time can run slower
      // than wall time on heavy frames, so wait for the arrival itself.
      var waited = 0;
      while (mounted && !game.isEmergencyRideArrived && waited < 120000) {
        await Future.delayed(const Duration(milliseconds: 100));
        waited += 100;
      }
      if (!mounted) return;
      // Hold at the Hospital stop so the arrival is seen before the fade.
      await Future.delayed(const Duration(milliseconds: 700));
    } else {
      // No road route available: still complete the transition naturally.
      await Future.delayed(const Duration(milliseconds: 1200));
    }
    if (!mounted) return;

    // Arrived at the Hospital stop: fade into the Hospital.
    setState(() {
      _emergencyStage = _EmergencyStage.arriving;
      _emergencyDim = 1.0;
      _emergencyCaption = 'Arriving at the Hospital...';
    });
    await Future.delayed(const Duration(milliseconds: 950));
    if (!mounted) return;
    game.finishEmergencyHospitalRide();
    game.setEmergencyMode(false);
    await game.enterLocation('hospital');
    if (!mounted) return;
    final latest = ref.read(gameStateProvider);
    if (latest.player.health <= 0) {
      latest.changeHealth(40);
    }
    setState(() {
      _emergencyStage = _EmergencyStage.waking;
      _emergencyDim = 0.0;
      _emergencyCaption =
          'You wake up in the Hospital. The doctor says you need rest.';
    });
    await Future.delayed(const Duration(milliseconds: 1700));
    if (!mounted) return;
    setState(() {
      _emergency = false;
      _emergencyStage = _EmergencyStage.none;
      _emergencyDim = 0.0;
      _emergencyCaption = '';
    });
    _flashMessage(
      'You wake up in the Hospital. You arrived by ambulance. Health restored to 40.',
      seconds: 6,
    );
    unawaited(_autoSave.saveNow());
  }

  /// Energy or happiness hit zero: a nearby person walks straight to the
  /// player in the game world, helps them on the spot (water and food, or
  /// sitting beside them and encouraging them), then walks away while the
  /// player slowly stands back up. The stat is restored to 40 so the
  /// emergency cannot loop.
  Future<void> _runHelpScene(_EmergencyKind kind, LifeGame game) async {
    final energy = kind == _EmergencyKind.energy;
    setState(() {
      _emergencyStage = energy
          ? _EmergencyStage.energyHelp
          : _EmergencyStage.happinessHelp;
      _emergencyDim = 0.0;
      _emergencyCaption = energy
          ? 'Someone hurries over to you...'
          : 'Someone notices and hurries over to you...';
    });

    // Wait for the helper to reach the player before the helping starts.
    var waited = 0;
    while (mounted && !game.isHelperArrived && waited < 4500) {
      await Future.delayed(const Duration(milliseconds: 100));
      waited += 100;
    }
    if (!mounted) return;

    const durationMs = 6800;
    const stepMs = 100;
    var elapsed = 0;
    while (mounted && elapsed < durationMs) {
      await Future.delayed(const Duration(milliseconds: stepMs));
      elapsed += stepMs;
      if (!mounted) return;
      final p = (elapsed / durationMs).clamp(0.0, 1.0).toDouble();
      final caption = energy
          ? (p < 0.26
                ? '"Here, drink some water. Slowly."'
                : p < 0.56
                ? '"Now eat a little. You need your strength."'
                : 'Warmth returns. Your energy slowly comes back.')
          : (p < 0.22
                ? 'Someone sits down on the floor beside you.'
                : p < 0.46
                ? '"It\'s okay. Take your time. I\'m right here."'
                : p < 0.72
                ? '"You are not alone. One small step is enough."'
                : 'You breathe slowly. The heavy feeling starts to lift.');
      if (energy) {
        final bottle = _helpBand(p, 0.02, 0.30, 0.06);
        final food = _helpBand(p, 0.34, 0.60, 0.06);
        game.setHelperHelp(
          bottle: bottle,
          food: food,
          reach: bottle > food ? bottle : food,
        );
      } else {
        final pat = _helpBand(p, 0.20, 0.48, 0.06);
        final handUp = _helpBand(p, 0.50, 0.74, 0.06);
        final lift = _helpBand(p, 0.74, 0.98, 0.06);
        final reach = pat > lift ? pat : lift;
        game.setHelperHelp(reach: reach, wave: reach > 0.05 ? 0 : handUp);
      }
      setState(() => _emergencyCaption = caption);
    }
    if (!mounted) return;
    final latest = ref.read(gameStateProvider);
    if (energy) {
      if (latest.player.energy <= 0) latest.changeEnergy(40);
    } else if (latest.player.happiness <= 0) {
      latest.addHappiness(40);
    }
    // Helper stands up and walks off while the player gets back on their feet.
    game.setHelperHelp(sitting: false);
    game.dismissHelper();
    game.startEmergencyStandUp();
    setState(() {
      _emergencyStage = _EmergencyStage.waking;
      _emergencyDim = 0.0;
      _emergencyCaption = energy
          ? 'You feel stronger. You slowly get back on your feet.'
          : 'You feel a little lighter. You slowly stand up.';
    });
    await Future.delayed(const Duration(milliseconds: 1700));
    if (!mounted) return;
    game.setEmergencyMode(false);
    setState(() {
      _emergency = false;
      _emergencyStage = _EmergencyStage.none;
      _emergencyDim = 0.0;
      _emergencyCaption = '';
    });
    _flashMessage(
      energy
          ? 'A kind stranger helped you eat and drink. Energy restored to 40.'
          : 'Someone sat with you and lifted your spirits. Mood restored to 40.',
      seconds: 6,
    );
    unawaited(_autoSave.saveNow());
  }

  /// Soft 0..1 window that ramps up at [a], holds until [b], and ramps down.
  static double _helpBand(double p, double a, double b, double ramp) {
    if (p <= a || p >= b) return 0;
    final rise = ((p - a) / ramp).clamp(0.0, 1.0);
    final fall = ((b - p) / ramp).clamp(0.0, 1.0);
    return math.min(rise, fall).toDouble();
  }

  /// A hailing vehicle has stopped and the driver is ready for a booking.
  /// Opens the destination/fare sheet, then releases the vehicle if the
  /// player backs out without confirming a paid trip.
  void _handleRideOffer() {
    final game = _game;
    if (game == null || _rideDialogOpen || !mounted) return;
    final offer = game.rideOffer;
    if (offer == null) return;
    _rideDialogOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        _rideDialogOpen = false;
        return;
      }
      final gs = ref.read(gameStateProvider);
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => RideBookingDialog(
          offer: offer,
          walletBalance: gs.player.money,
          onConfirm: (destId) => game.confirmRide(destId),
          onCancel: game.cancelRideOffer,
          onPaid: (result) => _flashMessage(result.message, seconds: 4),
        ),
      );
      _rideDialogOpen = false;
      if (mounted) {
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      }
      if (game.ridePhase == RidePhase.booking) game.cancelRideOffer();
    });
  }

  /// The game cancelled the waiting ride (for example, the vehicle could not
  /// stop): close the booking sheet if it is still showing.
  void _handleRideOfferClosed() {
    if (!_rideDialogOpen || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_rideDialogOpen) return;
      final nav = Navigator.of(context, rootNavigator: true);
      if (nav.canPop()) nav.pop();
    });
  }

  void _openAtm() {
    showDialog(
      context: context,
      builder: (_) => const Dialog.fullscreen(child: AtmScreen()),
    ).then((_) {
      if (mounted) {
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      }
    });
  }

  void _sitOrInteract() {
    final target = _nearest;
    if (target == null) return;
    // Working trash bins open their own throw-garbage scene.
    if (target is TrashStation) {
      final bin = target as TrashStation;
      if (bin.opensTrashScene) {
        unawaited(_openTrashBin(bin.trashBinId));
        return;
      }
    }
    // Town buildings: stepping up to the main counter opens the building's
    // full-screen scenario (the "Full menu" button inside leads back to the
    // classic activity list). Secondary furniture opens its own feature scene.
    if (target is VenueScenario) {
      final venue = target as VenueScenario;
      if (venue.opensVenueScene) {
        final propId = venue.venuePropId;
        if (propId != null) {
          unawaited(_openPropVenue(venue.venueId, propId));
        } else {
          unawaited(_openVenue(venue.venueId));
        }
        return;
      }
    }
    // Living-room television: channel picker with real activity costs.
    if (target is Television) {
      final tv = target as Television;
      if (tv.opensTvScene) {
        _openTv();
        return;
      }
    }
    // Kitchen counter: cooking and pantry stock.
    if (target is CookingStation) {
      final kitchen = target as CookingStation;
      if (kitchen.opensCookingScene) {
        _openCooking();
        return;
      }
    }
    // Dining table: plated meals and eating.
    if (target is DiningTable) {
      final table = target as DiningTable;
      if (table.opensDiningScene) {
        _openDiningTable();
        return;
      }
    }
    // Interactive home window: period-aware neighbourhood view.
    if (target is WindowView) {
      final window = target as WindowView;
      if (window.opensWindowView) {
        _openWindowView();
        return;
      }
    }
    // The home closet opens the dress-up room.
    if (target is Wardrobe) {
      final wardrobe = target as Wardrobe;
      if (wardrobe.opensWardrobe) {
        _openWardrobe();
        return;
      }
    }
    // Sofas and benches open their dedicated relaxation scenes; every other
    // seat keeps the quick sit-and-rest action.
    if (target is RelaxationSeat) {
      final seat = target as RelaxationSeat;
      if (seat.opensRelaxScene) {
        _performRelax(seat.relaxSpot, venueId: seat.relaxVenueId);
        return;
      }
    }
    // Seats are handled on the Flutter side so energy/time actually update.
    if (target.isSeat) {
      _performSitDown();
      return;
    }
    _game?.interactNearest();
  }

  Future<void> _leaveLocation() async {
    setState(() => _locationSheet = null);
    await _game?.exitLocation();
  }

  /// Saves the latest progress and leaves the gameplay session for the
  /// intro screen. The automatic save makes a confirmation dialog needless.
  Future<void> _exitToMenu() async {
    if (_exiting) return;
    _exiting = true;
    _autoSaveTick?.cancel();
    if (_autoSaveStarted) {
      await _autoSave.saveNow();
    }
    _autoSave.stop();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }

  void _handleEnterLocation(String id) {
    // Stepping through a door costs a short 20 minutes of travel/settling.
    // Venue actions carry their own time cost, so entry no longer eats hours.
    final gs = ref.read(gameStateProvider);
    gs.setCurrentLocation(id);
    gs.registerBuildingEntry();
    unawaited(_autoSave.saveNow());
    _refreshNpcMarkers();
    _game?.setDayPeriod(gs.time.period);
    _game?.setGameDay(gs.time.day);
    _game?.setGameClock(gs.time.day, gs.time.minutes);
    _syncState(() => _locationSheet = null);
    _flashMessage(
      'Entered ${LocationHours.name(id)} (+20m) — Day ${gs.time.day} '
      '${gs.time.clockLabel} ${gs.time.periodLabel}',
      seconds: 4,
    );
  }

  @override
  Widget build(BuildContext context) {
    final gs = ref.watch(gameStateProvider);
    final game = _game;
    if (game != null) {
      game.setDayPeriod(gs.time.period);
      game.setGameDay(gs.time.day);
      game.setGameClock(gs.time.day, gs.time.minutes);
      game.setRunning(_running);
      game.setPlayerOutfit(gs.player.shirtIndex, gs.player.shortsIndex);
    }
    final rainPrompt = _rainPrompt(game);
    final flashlightPrompt = _flashlightPrompt(game);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(_exitToMenu());
      },
      child: Scaffold(
        extendBody: true,
        extendBodyBehindAppBar: true,
        resizeToAvoidBottomInset: false,
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            if (_error != null)
              Positioned.fill(
                child: Container(
                  color: const Color(0xFFEFE8D5),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(_error!, textAlign: TextAlign.center),
                    ),
                  ),
                ),
              )
            else if (_game != null)
              // Show the GameWidget immediately so Flame can run onLoad.
              // Gating this on `isReady` deadlocked: onLoad only runs after
              // the widget mounts, so `isReady` never became true.
              Positioned.fill(
                child: Listener(
                  onPointerDown: _pinchDown,
                  onPointerMove: _pinchMove,
                  onPointerUp: _pinchUp,
                  onPointerCancel: _pinchUp,
                  child: GameWidget(
                    game: _game!,
                    loadingBuilder: (_) => Container(
                      color: const Color(0xFFEFE8D5),
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                    errorBuilder: (_, ex) => Container(
                      color: const Color(0xFFEFE8D5),
                      child: Center(child: Text('Game failed to load: $ex')),
                    ),
                  ),
                ),
              )
            else
              Positioned.fill(
                child: Container(
                  color: const Color(0xFFEFE8D5),
                  child: const Center(child: CircularProgressIndicator()),
                ),
              ),
            // The map hangs under the HUD cards, using the same 6px gap as
            // the three cards. It shows the town map outside only; inside a
            // building the map is hidden.
            if (!_emergency || _emergencyStage == _EmergencyStage.riding)
              GameHud(
                onExit: _exitToMenu,
                weather: _weather,
                belowLeft: _leftControls(game),
                belowRight: (game != null)
                    ? ValueListenableBuilder<MiniMapScene>(
                        valueListenable: game.miniMapScene,
                        builder: (context, sceneValue, _) {
                          if (sceneValue.isInterior) {
                            return const SizedBox.shrink();
                          }
                          return GestureDetector(
                            onTap: _openTownMap,
                            child: MiniMap(
                              position: game.playerMapPosition,
                              scene: game.miniMapScene,
                              heading: game.playerMapHeading,
                              rideGuide: game.rideMapGuide,
                            ),
                          );
                        },
                      )
                    : null,
              ),
            if (!_emergency)
              ActionButtons(
                interactLabel: _nearest?.interactLabel,
                isSeat: _nearest?.isSeat ?? false,
                onInteract: _sitOrInteract,
                onPhone: () => _openPhone(),
                running: _running,
                onRunChanged: (v) => setState(() => _running = v),
                onHail: (game != null && game.showHailButton)
                    ? () => game.hailVehicle()
                    : null,
                hailReady: _hailReady,
                hailActive: game?.isHailing ?? false,
                onStopRide: (game != null && game.ridePhase == RidePhase.riding)
                    ? () => game.requestStopRide()
                    : null,
                stopRequested: game?.stopRideRequested ?? false,
              ),
            if (!_emergency && (rainPrompt != null || flashlightPrompt != null))
              Positioned(
                left: 0,
                right: 0,
                bottom: 8,
                child: Center(
                  child: SafeArea(
                    top: false,
                    minimum: const EdgeInsets.symmetric(horizontal: 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ?flashlightPrompt,
                        if (flashlightPrompt != null && rainPrompt != null)
                          const SizedBox(height: 6),
                        ?rainPrompt,
                      ],
                    ),
                  ),
                ),
              ),
            if (!_emergency && _message.isNotEmpty)
              Positioned(
                top: 136,
                left: 0,
                right: 0,
                child: Center(
                  child: GestureDetector(
                    onTap: () {
                      _messageTimer?.cancel();
                      setState(() => _message = '');
                    },
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 520),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(210),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white24),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black45,
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.info_outline,
                            color: Color(0xFFFFD966),
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              _message,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (_dialogue != null)
              DialogueBox(
                node: _dialogue!,
                onChoice: _choose,
                onNext: _advanceDialogue,
                onClose: () => setState(() => _dialogue = null),
              ),
            if (_locationSheet != null)
              _LocationPanel(
                locationId: _locationSheet!,
                onClose: () => setState(() => _locationSheet = null),
                onLeave: _leaveLocation,
                onMessage: (m) => _flashMessage(m),
                onOpenVenue: (id) {
                  setState(() => _locationSheet = null);
                  unawaited(_openVenue(id));
                },
                onSleep: () => _sleepWithTransition(
                  onClosePanel: () => setState(() => _locationSheet = null),
                ),
              ),
            // Balanced status chip: centered at the bottom so it never
            // overlaps the joystick (bottom-left) or action buttons
            // (bottom-right), and the screen feels symmetric.
            if (!_emergency && gs.isExhausted)
              Positioned(
                left: 0,
                right: 0,
                bottom: 24,
                child: Center(
                  child: SafeArea(
                    child: Chip(
                      backgroundColor: Colors.red.shade700,
                      label: const Text(
                        'Exhausted! Eat or sleep',
                        style: TextStyle(fontSize: 11, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
            // Sleep transition: fades the full screen to black, holds while
            // the clock jumps to next morning, then fades back. Blocks input
            // while visible so the player can't walk mid-sleep. The card is
            // the same night-themed design as the sleep confirm modal.
            if (_sleeping || _sleepFade > 0)
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: !_sleeping,
                  child: AnimatedOpacity(
                    opacity: _sleepFade,
                    duration: const Duration(milliseconds: 800),
                    child: Container(
                      color: Colors.black,
                      child: const Center(
                        child: _SleepNightCard(
                          title: 'Sleeping…',
                          message:
                              'Drifting off… you wake up at 07:00 Morning fully rested.',
                          showWakePill: false,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (_emergency)
              Positioned.fill(
                child: AbsorbPointer(
                  child: _EmergencyOverlay(
                    stage: _emergencyStage,
                    dim: _emergencyDim,
                    caption: _emergencyCaption,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Rain helper prompt: tells the player to open an umbrella in the rain,
  /// and to put it away once the rain stops. Hidden inside roofed buildings
  /// and vehicles where the rain cannot reach the player.
  bool _isRainingNow(LifeGame? game) {
    if (game == null) return false;
    final weather = game.weather;
    return weather.kind == TownWeather.rain && weather.fade > 0.2;
  }

  Widget? _rainPrompt(LifeGame? game) {
    if (game == null || !game.isReady) return null;
    final raining = _isRainingNow(game);
    final sheltered = game.isShelteredFromRain;
    if (raining && !sheltered) {
      if (!_umbrellaOpen) {
        return _rainPromptChip(
          key: const ValueKey('rain_umbrella_prompt'),
          text: 'Rain is falling. Use an umbrella!',
          action: 'USE UMBRELLA',
          onTap: () => _setUmbrella(true),
        );
      }
      return _rainPromptChip(
        key: const ValueKey('rain_umbrella_prompt'),
        text: 'Umbrella open',
        action: 'CLOSE',
        onTap: () => _setUmbrella(false),
      );
    }
    if (!raining && _umbrellaOpen) {
      return _rainPromptChip(
        key: const ValueKey('rain_umbrella_prompt'),
        text: 'Rain stopped. Stop using the umbrella.',
        action: 'PUT AWAY',
        onTap: () => _setUmbrella(false),
      );
    }
    return null;
  }

  /// Night-only flashlight prompt. Shown only when the game is in the night
  /// period, so the tool is never offered during the day. The chip switches
  /// between asking to turn it on and offering to turn it off.
  Widget? _flashlightPrompt(LifeGame? game) {
    if (game == null ||
        !game.isReady ||
        !game.canUseFlashlight ||
        game.isRiding) {
      return null;
    }
    final on = game.playerFlashlight;
    return _nightPromptChip(
      key: const ValueKey('flashlight_prompt'),
      actionKey: const ValueKey('flashlight_action'),
      icon: on ? Icons.flashlight_on_rounded : Icons.flashlight_off_rounded,
      text: on
          ? 'Flashlight on. Tap to put it away.'
          : 'It is night. Turn on the flashlight?',
      action: on ? 'TURN OFF' : 'TURN ON',
      onTap: _toggleFlashlight,
    );
  }

  void _toggleFlashlight() {
    final game = _game;
    if (game == null) return;
    if (!game.canUseFlashlight) return;
    game.setPlayerFlashlight(!game.playerFlashlight);
    _syncState(() {});
  }

  Widget _nightPromptChip({
    required Key key,
    required Key actionKey,
    required IconData icon,
    required String text,
    required String action,
    required VoidCallback onTap,
  }) {
    return Container(
      key: key,
      constraints: const BoxConstraints(maxWidth: 340),
      padding: const EdgeInsets.fromLTRB(8, 4, 4, 4),
      decoration: BoxDecoration(
        color: const Color(0xD91E2A4A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x55FFFFFF), width: 1),
        boxShadow: const [
          BoxShadow(color: Colors.black38, blurRadius: 5, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: const Color(0xFFFFE08A), size: 15),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 5),
          Material(
            color: const Color(0xFFE0A21A),
            borderRadius: BorderRadius.circular(11),
            child: InkWell(
              key: actionKey,
              onTap: onTap,
              borderRadius: BorderRadius.circular(11),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                child: Text(
                  action,
                  style: const TextStyle(
                    color: Color(0xFF1F1A17),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _rainPromptChip({
    required Key key,
    required String text,
    required String action,
    required VoidCallback onTap,
  }) {
    return Container(
      key: key,
      constraints: const BoxConstraints(maxWidth: 320),
      padding: const EdgeInsets.fromLTRB(8, 4, 4, 4),
      decoration: BoxDecoration(
        color: const Color(0xD9214737),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x55FFFFFF), width: 1),
        boxShadow: const [
          BoxShadow(color: Colors.black38, blurRadius: 5, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.beach_access_rounded,
            color: Color(0xFF9CD3FF),
            size: 15,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 5),
          Material(
            color: const Color(0xFF3E8FE0),
            borderRadius: BorderRadius.circular(11),
            child: InkWell(
              key: const ValueKey('rain_umbrella_action'),
              onTap: onTap,
              borderRadius: BorderRadius.circular(11),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                child: Text(
                  action,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openPhone() {
    final game = _game;
    if (game == null) return;
    // Seed the phone's contact book and conversations from the live NPC
    // roster the first time (and whenever someone new appears).
    final gs = ref.read(gameStateProvider);
    ref.read(phoneStateProvider).seed(gs.npcs, now: gs.time);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PhoneSheet(
        position: game.playerMapPosition,
        scene: game.miniMapScene,
        heading: game.playerMapHeading,
        rideGuide: game.rideMapGuide,
      ),
    ).then((_) {
      if (mounted) {
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      }
    });
  }

  void _openTownMap() {
    final game = _game;
    if (game == null || game.miniMapScene.value.isInterior) return;
    final size = MediaQuery.of(context).size;
    final title = game.miniMapScene.value.title;
    showDialog(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: const Color(0xFF111417),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$title Map — tap Close to return',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: MiniMap(
                        position: game.playerMapPosition,
                        scene: game.miniMapScene,
                        heading: game.playerMapHeading,
                        rideGuide: game.rideMapGuide,
                        width: (size.width - 24).clamp(280.0, 900.0),
                        mapHeightMax: size.height - 120,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).then((_) {
      if (mounted) {
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      }
    });
  }

  /// Shared pretty confirm dialog used by sleep / skip / work / eat prompts.
  static Future<bool> showGameConfirm(
    BuildContext context, {
    required String title,
    required String message,
    required IconData icon,
    String confirmLabel = 'Confirm',
  }) async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            backgroundColor: const Color(0xFFFBF7EC),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2E7D5B).withAlpha(25),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: const Color(0xFF2E7D5B)),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(title)),
              ],
            ),
            content: Text(message, style: const TextStyle(fontSize: 14)),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D5B),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(confirmLabel),
              ),
            ],
          ),
        ) ??
        false;
    return confirmed;
  }
}

/// Sleep confirm styled exactly like the conversation modal (Talk to Ben):
/// cream gradient card, green avatar, dark text bubble, green Sleep +
/// grey Cancel buttons. Used by the bed and the Home menu sleep button.
///
/// Top-level (not a static) so widget tests can open the real dialog and
/// audit it for stray lines/borders.
Future<bool> showSleepConfirmDialog(BuildContext context) async {
  final confirmed =
      await showDialog<bool>(
        context: context,
        barrierDismissible: true,
        // No backdrop outside the modal: the game stays fully visible
        // behind the sleep card.
        barrierColor: Colors.transparent,
        builder: (ctx) => Center(
          child: SingleChildScrollView(
            child: _SleepNightCard(
              title: 'Time to rest?',
              message:
                  'Drift off now and wake up fresh at 07:00 in the morning, fully rested.',
              onCancel: () => Navigator.of(ctx).pop(false),
              onSleep: () => Navigator.of(ctx).pop(true),
            ),
          ),
        ),
      ) ??
      false;
  return confirmed;
}

/// Night-themed sleep card shared by the sleep confirm modal and the
/// sleeping transition overlay: glowing moon, cream title, soft message,
/// wake-up pill, green Sleep + quiet Cancel. Deliberately line-free: no
/// borders, dividers, progress bars, grabbers, or underlined text.
class _SleepNightCard extends StatelessWidget {
  final String title;
  final String message;
  final bool showWakePill;
  final VoidCallback? onCancel;
  final VoidCallback? onSleep;

  const _SleepNightCard({
    required this.title,
    required this.message,
    this.showWakePill = true,
    this.onCancel,
    this.onSleep,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 340),
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1E3252), Color(0xFF0E1B30)],
        ),
        borderRadius: BorderRadius.all(Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF2A4468),
              boxShadow: [
                BoxShadow(
                  color: Color(0xFFF4F1DE).withAlpha(60),
                  blurRadius: 40,
                  spreadRadius: 4,
                ),
              ],
            ),
            child: const Icon(
              Icons.nights_stay,
              color: Color(0xFFF4F1DE),
              size: 44,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFF7F0DC),
              fontSize: 22,
              fontWeight: FontWeight.w800,
              decoration: TextDecoration.none,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFB9C4D6),
              fontSize: 14,
              height: 1.5,
              decoration: TextDecoration.none,
            ),
          ),
          if (showWakePill) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(20),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.wb_sunny_outlined,
                    color: Color(0xFFF4F1DE),
                    size: 16,
                  ),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      '07:00 · Morning',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Color(0xFFF4F1DE),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (onSleep != null) ...[
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onSleep,
                icon: const Icon(Icons.bedtime, size: 18),
                label: const Text('Sleep now'),
                style: FilledButton.styleFrom(
                  backgroundColor: Color(0xFF2E7D5B),
                  foregroundColor: Colors.white,
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],
          if (onCancel != null)
            TextButton(
              onPressed: onCancel,
              child: const Text(
                'Not yet',
                style: TextStyle(
                  color: Color(0xFF8EA0BC),
                  decoration: TextDecoration.none,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LocationPanel extends ConsumerWidget {
  final String locationId;
  final VoidCallback onClose;
  final VoidCallback onLeave;
  final void Function(String) onMessage;

  /// Opens the building's full-screen venue scenario. Null for Home, which
  /// already has its own sofa/TV/kitchen/dining scenes.
  final void Function(String)? onOpenVenue;

  /// Sleep with the fullscreen fade-to-morning transition (wired to
  /// GameScreen._sleepWithTransition). Falls back to instant sleep if null.
  final Future<void> Function()? onSleep;

  const _LocationPanel({
    required this.locationId,
    required this.onClose,
    required this.onLeave,
    required this.onMessage,
    this.onOpenVenue,
    this.onSleep,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gs = ref.watch(gameStateProvider);
    final screenH = MediaQuery.of(context).size.height;
    final venue = VenueCatalog.forId(locationId);
    // Full-width bottom sheet: stretches edge-to-edge so neither the
    // left nor right side looks spacious/empty on mobile.
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(maxHeight: screenH * 0.65),
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 12,
              offset: Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          // Bottom inset only: the sheet is edge-to-edge, and applying the
          // left/right system insets inside it padded just one side (phone
          // cutout) so the content looked shifted / too spacious.
          top: false,
          left: false,
          right: false,
          bottom: true,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      _title(locationId),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: onClose,
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                Text(
                  'Day ${gs.time.day} · ${gs.time.clockLabel} · Energy ${gs.player.energy}',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                if (onOpenVenue != null && venue != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10, bottom: 2),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: gs.isLocationOpen(locationId)
                            ? () {
                                onClose();
                                onOpenVenue!(locationId);
                              }
                            : null,
                        icon: Icon(venue.icon, size: 19),
                        label: Text(
                          gs.isLocationOpen(locationId)
                              ? 'Step into ${venue.title}'
                              : '${venue.title} is closed — '
                                    '${_hoursLabel(locationId)}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF2E5B8A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                ..._actions(context, ref),
                const Divider(height: 20),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: onLeave,
                    icon: const Icon(Icons.exit_to_app, size: 18),
                    label: Text('Leave ${_title(locationId)}'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _title(String id) => LocationHours.name(id);

  String _hoursLabel(String id) => LocationHours.label(id);

  List<Widget> _actions(BuildContext context, WidgetRef ref) {
    final gs = ref.read(gameStateProvider);
    final isOpen = gs.isLocationOpen(locationId);
    Widget btn(String label, VoidCallback fn, {bool enabled = true}) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: ElevatedButton(
        onPressed: enabled ? fn : null,
        style: ElevatedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
        child: Text(label),
      ),
    );

    if (!isOpen) {
      return [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.orange.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.orange.shade200),
          ),
          child: Text(
            '${_title(locationId)} is closed now.\n'
            'Open hours: ${_hoursLabel(locationId)}',
            style: const TextStyle(fontSize: 12),
          ),
        ),
        btn('Wait 60m', () {
          gs.advanceMinutes(60);
          onMessage('Time passes... ${gs.time.clockLabel}');
        }),
        btn('Look around (outside)', () {
          gs.applyActivity('walk');
          onMessage('You wander nearby for a while.');
        }),
      ];
    }

    if (locationId == 'home') {
      return [
        btn('Eat breakfast (+10 energy, 30m)', () {
          if (!gs.canDoActivity('eat')) {
            onMessage('Too exhausted to eat? Rest first!');
            return;
          }
          gs.eatMeal();
          onMessage('You ate a warm meal. Energy +10.');
        }, enabled: gs.canDoActivity('eat')),
        btn('Study (+Int +1, Edu +1, 60m)', () {
          if (!gs.canDoActivity('study')) {
            onMessage('Too tired to study. Rest!');
            return;
          }
          gs.study();
          onMessage('You studied. Intelligence +1, Education +1.');
        }, enabled: gs.canDoActivity('study')),
        btn('Rest (+20 energy, 30m)', () {
          gs.applyActivity('rest');
          onMessage('You rested a bit.');
        }),
        btn('Socialize with family (+Charm 2, 45m)', () {
          if (!gs.canDoActivity('socialize')) {
            onMessage('Need energy.');
            return;
          }
          gs.socialize();
          onMessage('Family chat. Charm +2.');
        }, enabled: gs.canDoActivity('socialize')),
        btn('Sleep → morning 07:00 (saves)', () async {
          final ok = await showSleepConfirmDialog(context);
          if (!ok) return;
          onClose();
          if (onSleep != null) {
            await onSleep!();
          } else {
            AudioService().sleep();
            gs.sleep();
            onMessage(
              'Morning! Day ${gs.time.day} ${gs.time.clockLabel} '
              '${gs.time.periodLabel}. Energy restored.',
            );
          }
        }),
      ];
    }

    return _venueActions(context, gs, locationId);
  }

  /// The activity sheet for every non-home building.
  ///
  /// The buttons are generated from [VenueCatalog] and applied through
  /// [applyVenueAction], so the sheet and the full-screen venue scene can
  /// never drift apart again (the old sheet had its own prices and effects).
  List<Widget> _venueActions(
    BuildContext context,
    GameState gs,
    String locationId,
  ) {
    Widget btn(String label, VoidCallback fn, {bool enabled = true}) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: ElevatedButton(
        onPressed: enabled ? fn : null,
        style: ElevatedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
        child: Text(label),
      ),
    );
    Future<void> confirmAnd(
      String title,
      String message,
      IconData icon,
      VoidCallback fn, {
      String confirmLabel = 'Confirm',
    }) async {
      final ok = await _GameScreenState.showGameConfirm(
        context,
        title: title,
        message: message,
        icon: icon,
        confirmLabel: confirmLabel,
      );
      if (ok) fn();
    }

    final venue = VenueCatalog.forId(locationId);
    if (venue == null) {
      return [btn('Look around', () => gs.applyActivity('walk'))];
    }

    final children = <Widget>[
      Text(
        '${venue.tagline} · Hours: ${LocationHours.label(locationId)}',
        style: const TextStyle(fontSize: 11, color: Colors.black54),
      ),
    ];
    if (locationId == 'school') {
      children.add(
        Text(
          'Attendance: ${(gs.player.attendanceRate * 100).toStringAsFixed(0)}%'
          ' · Int ${gs.player.intelligence}',
          style: const TextStyle(fontSize: 12),
        ),
      );
    }
    if (gs.isExhausted) {
      children.add(
        const Text(
          'Exhausted! Rest at home first.',
          style: TextStyle(fontSize: 11, color: Colors.red),
        ),
      );
    }

    for (final action in venue.actions) {
      final reason = venueUnavailableReason(gs, action, venue: venue);
      final chips = action.costChips.where((c) => !c.contains('min')).toList();
      children.add(
        btn(
          chips.isEmpty
              ? action.label
              : '${action.label} (${chips.join(' · ')})',
          () {
            final outcome = applyVenueAction(gs, action, venue: venue);
            if (outcome.ok) {
              AudioService().interact();
              HapticFeedback.selectionClick();
            } else {
              HapticFeedback.heavyImpact();
            }
            onMessage(outcome.message);
          },
          enabled: reason == null,
        ),
      );
      if (reason != null) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 2),
            child: Text(
              reason,
              style: const TextStyle(fontSize: 10, color: Colors.black54),
            ),
          ),
        );
      }
    }

    // Unique extras that are not part of the venue scene's action list.
    switch (locationId) {
      case 'school':
        final quiz = GameDataService().quizBySubject['mathematics'] ?? [];
        children.add(
          btn('Take quiz (${quiz.length} questions, 15m)', () {
            onClose();
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const QuizScreen(subject: 'mathematics'),
              ),
            );
          }),
        );
        children.add(
          btn('Skip class (warning!)', () {
            confirmAnd(
              'Skip class?',
              'A warning will be recorded and attendance drops.',
              Icons.warning_amber_rounded,
              () {
                gs.attendClass(present: false);
                onMessage('You skipped class. A warning was recorded.');
              },
              confirmLabel: 'Skip',
            );
          }),
        );
        break;
      case 'plaza':
        children.add(
          btn('Ask vendor about the wallet', () {
            if (gs.quests['missing_wallet']?.status != QuestStatus.active) {
              onMessage('Vendor: "Come back if you have a reason."');
              return;
            }
            gs.completeObjective('missing_wallet', 'talk_vendor');
            onMessage('Vendor: "Yes! Someone left a wallet here."');
          }),
        );
        children.add(
          btn('Return wallet to Maria (needs wallet)', () {
            if (!gs.hasItems({'wallet_maria': 1})) {
              onMessage('You do not have the wallet yet.');
              return;
            }
            gs.removeItem('wallet_maria', 1);
            gs.completeObjective('missing_wallet', 'return_wallet');
            AudioService().coins();
            onMessage('Maria is delighted! Reward paid, relationship up.');
          }),
        );
        break;
      case 'park':
        if (gs.quests['gym_initiation']?.status == QuestStatus.active) {
          children.add(
            btn('Spar with Ben', () {
              gs.applyActivity('exercise');
              gs.adjustRelationship('ben', 2);
              gs.completeObjective('gym_initiation', 'spar_ben');
              onMessage('You spar with Ben. He nods, impressed.');
            }),
          );
        }
        break;
      case 'workplace':
        children.add(
          btn('Café shift mini-game (tips up to ₱320)', () {
            if (!gs.canDoActivity('work')) {
              onMessage('Need energy for a shift!');
              return;
            }
            confirmAnd(
              'Start café shift?',
              'A 5-customer shift takes 3h and −25 energy. '
                  'Tips depend on service.',
              Icons.coffee,
              () {
                onClose();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CafeGameScreen()),
                );
              },
              confirmLabel: 'Start shift',
            );
          }, enabled: gs.canDoActivity('work')),
        );
        break;
      default:
        break;
    }
    return children;
  }
}

class _PhoneSheet extends ConsumerWidget {
  final ValueListenable<Vector2> position;
  final ValueListenable<MiniMapScene> scene;
  final ValueListenable<double> heading;
  final ValueListenable<RideMapGuide?>? rideGuide;

  const _PhoneSheet({
    required this.position,
    required this.scene,
    required this.heading,
    this.rideGuide,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gs = ref.watch(gameStateProvider);
    final phone = ref.watch(phoneStateProvider);
    final size = MediaQuery.of(context).size;
    final sheetW = (size.width * 0.92).clamp(280.0, 560.0);
    // Landscape phones are short (~360px tall): 78% with a 420 minimum
    // overflowed the screen. Fit inside the available height instead.
    final sheetH = (size.height * 0.92).clamp(300.0, 640.0);
    return SafeArea(
      child: Center(
        child: Container(
          width: sheetW,
          height: sheetH,
          decoration: BoxDecoration(
            color: const Color(0xFF111417),
            borderRadius: BorderRadius.circular(36),
          ),
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Center(
                child: Container(
                  width: 110,
                  height: 20,
                  margin: const EdgeInsets.only(top: 4),
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white24),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1B3A2D),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Text(
                      'Day ${gs.time.day} · ${gs.time.clockLabel}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      gs.pesoBalance,
                      style: const TextStyle(
                        color: Color(0xFFFFD966),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(240),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _phoneTile(
                              Icons.chat_bubble_rounded,
                              'Messages',
                              const Color(0xFF4A86E8),
                              () => _openApp(context, const MessagesApp()),
                              badge: phone.totalUnread,
                            ),
                            _phoneTile(
                              Icons.contacts_rounded,
                              'Contacts',
                              const Color(0xFF8E7CC3),
                              () => _openApp(context, const ContactsApp()),
                            ),
                            _phoneTile(
                              Icons.calendar_month_rounded,
                              'Calendar',
                              const Color(0xFFE69138),
                              () => _openApp(context, const CalendarApp()),
                              badge: 0,
                            ),
                            ValueListenableBuilder<MiniMapScene>(
                              valueListenable: scene,
                              builder: (_, sceneValue, _) {
                                if (sceneValue.isInterior) {
                                  return const SizedBox.shrink();
                                }
                                return _phoneTile(
                                  Icons.map_rounded,
                                  'Map',
                                  const Color(0xFF6AA84F),
                                  () => _phoneFullMap(
                                    context,
                                    heading,
                                    rideGuide: rideGuide,
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 44),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _phoneTile(
                              Icons.account_balance_wallet_rounded,
                              'Finance',
                              const Color(0xFFB45F06),
                              () => _openApp(context, const FinanceApp()),
                            ),
                            _phoneTile(
                              Icons.backpack_rounded,
                              'Quests',
                              const Color(0xFFCC4125),
                              () => _openApp(context, const QuestsApp()),
                              badge: gs.quests.values
                                  .where((q) => q.status == QuestStatus.active)
                                  .length,
                            ),
                            _phoneTile(
                              Icons.school_rounded,
                              'School',
                              const Color(0xFF2E7D5B),
                              () => _openApp(context, const SchoolApp()),
                            ),
                            _phoneTile(
                              Icons.settings_rounded,
                              'Settings',
                              const Color(0xFF5B5B5B),
                              () {
                                Navigator.of(context).pop();
                                Navigator.of(context).pushNamed('/settings');
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Center(
                child: Container(
                  width: 110,
                  height: 5,
                  margin: const EdgeInsets.only(top: 8, bottom: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(140),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _phoneTile(
    IconData icon,
    String label,
    Color tint,
    VoidCallback onTap, {
    int badge = 0,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: Colors.white, size: 22),
              ),
              if (badge > 0)
                Positioned(
                  top: -4,
                  right: -4,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 18),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE06666),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$badge',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              // The app grid panel is always white, but the app follows
              // the system theme: without an explicit color the labels
              // turn white-on-white in dark mode.
              color: Color(0xFF1A1D21),
            ),
          ),
        ],
      ),
    );
  }

  /// Opens one of the full-screen phone apps on top of the phone sheet.
  void _openApp(BuildContext context, Widget app) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => app));
  }

  void _phoneFullMap(
    BuildContext context,
    ValueListenable<double> heading, {
    ValueListenable<RideMapGuide?>? rideGuide,
  }) {
    if (scene.value.isInterior) return;
    final size = MediaQuery.of(context).size;
    showDialog(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: const Color(0xFF111417),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ValueListenableBuilder<MiniMapScene>(
                        valueListenable: scene,
                        builder: (_, sceneValue, _) => Text(
                          '${sceneValue.title} Map — tap Close to return',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: MiniMap(
                        position: position,
                        scene: scene,
                        heading: heading,
                        rideGuide: rideGuide,
                        width: (size.width - 24).clamp(280.0, 900.0),
                        mapHeightMax: size.height - 120,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class QuizScreen extends ConsumerStatefulWidget {
  final String subject;
  const QuizScreen({super.key, required this.subject});

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  int _index = 0;
  int _score = 0;
  QuizResult? _result;

  @override
  Widget build(BuildContext context) {
    final gs = ref.watch(gameStateProvider);
    final questions = GameDataService().quizBySubject[widget.subject] ?? [];
    if (questions.isEmpty) {
      return Scaffold(
        extendBody: true,
        extendBodyBehindAppBar: true,
        appBar: AppBar(title: const Text('Quiz')),
        body: const Center(child: Text('No questions yet.')),
      );
    }
    final result = _result;
    if (result != null) {
      return Scaffold(
        extendBody: true,
        extendBodyBehindAppBar: true,
        appBar: AppBar(title: Text('${widget.subject} quiz')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              margin: const EdgeInsets.all(16),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      result.passed
                          ? Icons.emoji_events_rounded
                          : Icons.school_rounded,
                      size: 44,
                      color: result.passed
                          ? const Color(0xFFE0A21A)
                          : Colors.black38,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Score: ${result.correct}/${result.total}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      result.message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Day ${gs.time.day} · ${gs.time.clockLabel} · '
                      'Energy ${gs.player.energy}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Done'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    final q = questions[_index % questions.length];
    final choices = (q['choices'] as List).cast<String>();
    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text('${widget.subject} quiz')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Question ${_index + 1} of ${questions.length}',
                    style: const TextStyle(fontSize: 11, color: Colors.black54),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    q['q'] as String,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...List.generate(choices.length, (i) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: ElevatedButton(
                        onPressed: () {
                          var score = _score;
                          if (i == (q['answer'] as int)) score++;
                          if (_index + 1 >= questions.length) {
                            // Grade the whole quiz once: 15 minutes, one
                            // score-scaled reward, no per-question classes.
                            final graded = gs.finishQuiz(
                              correct: score,
                              total: questions.length,
                            );
                            setState(() {
                              _score = score;
                              _index++;
                              _result = graded;
                            });
                          } else {
                            setState(() {
                              _score = score;
                              _index++;
                            });
                          }
                        },
                        child: Text(choices[i]),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CafeGameScreen extends ConsumerStatefulWidget {
  const CafeGameScreen({super.key});

  @override
  ConsumerState<CafeGameScreen> createState() => _CafeGameState();
}

class _CafeGameState extends ConsumerState<CafeGameScreen> {
  final _orders = ['Coffee', 'Bread', 'Coffee + Bread', 'Juice'];
  int _customer = 0;
  int _score = 0;
  static const int _total = 5;

  @override
  Widget build(BuildContext context) {
    final gs = ref.watch(gameStateProvider);
    if (_customer >= _total) {
      final ratio = _score / _total;
      final pay = ratio >= 0.9
          ? 320
          : ratio >= 0.6
          ? 280
          : 240;
      return Scaffold(
        extendBody: true,
        extendBodyBehindAppBar: true,
        appBar: AppBar(title: const Text('Shift complete')),
        body: Center(
          child: Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Score: $_score/$_total',
                    style: const TextStyle(fontSize: 20),
                  ),
                  Text(
                    'Pay: ₱$pay',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () {
                      gs.applyActivity('work');
                      gs.addMoney(pay);
                      gs.setFlag('worked_first_shift');
                      if (gs.quests['cafe_part_time']?.status ==
                          QuestStatus.available) {
                        gs.startQuest('cafe_part_time');
                      }
                      gs.completeObjective('cafe_part_time', 'meet_lena');
                      gs.completeObjective('cafe_part_time', 'lunch_rush');
                      gs.completeObjective('cafe_part_time', 'close_shift');
                      AudioService().coins();
                      Navigator.of(context).pop();
                    },
                    child: const Text('Finish shift'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final order = _orders[_customer % _orders.length];
    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text('Café shift ${_customer + 1}/$_total · Score $_score'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Customer ${_customer + 1} orders:',
                    style: const TextStyle(color: Colors.black54),
                  ),
                  Text(
                    order,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    children: ['Coffee', 'Bread', 'Juice', 'Coffee + Bread']
                        .map(
                          (choice) => ElevatedButton(
                            onPressed: () {
                              if (choice == order) _score++;
                              setState(() => _customer++);
                            },
                            child: Text(choice),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-screen cinematic layer for the 0-health emergency sequence.
class _EmergencyOverlay extends StatefulWidget {
  final _EmergencyStage stage;
  final double dim;
  final String caption;

  const _EmergencyOverlay({
    required this.stage,
    required this.dim,
    required this.caption,
  });

  @override
  State<_EmergencyOverlay> createState() => _EmergencyOverlayState();
}

class _EmergencyOverlayState extends State<_EmergencyOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  /// Painted cutscene art is only for the indoor carry-out. The ambulance is
  /// a real vehicle in the world, and the energy and happiness scenes play
  /// out in the world with an in-world helper, so those show just the caption
  /// and never cover the scene.
  bool get _showScene => widget.stage == _EmergencyStage.insideHelp;

  @override
  Widget build(BuildContext context) {
    return Stack(
      key: const ValueKey('emergency_overlay'),
      fit: StackFit.expand,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(end: widget.dim.clamp(0.0, 1.0)),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOut,
          builder: (_, value, _) =>
              ColoredBox(color: Colors.black.withValues(alpha: value)),
        ),
        if (_showScene)
          Positioned.fill(
            child: TweenAnimationBuilder<double>(
              key: ValueKey(widget.stage),
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 2200),
              curve: Curves.easeInOutCubic,
              builder: (context, arrival, _) => AnimatedBuilder(
                animation: _pulse,
                builder: (_, _) => CustomPaint(
                  painter: _EmergencyScenePainter(
                    stage: widget.stage,
                    arrival: arrival,
                    pulse: _pulse.value,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        Positioned(
          left: 24,
          right: 24,
          bottom: widget.stage == _EmergencyStage.riding ? 22 : 34,
          child: SafeArea(
            top: false,
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 500),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: widget.caption.isEmpty
                    ? const SizedBox(
                        key: ValueKey('no_caption'),
                        width: 0,
                        height: 0,
                      )
                    : _captionCard(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _captionCard() {
    final icon = switch (widget.stage) {
      _EmergencyStage.insideHelp => Icons.volunteer_activism_rounded,
      _EmergencyStage.energyHelp => Icons.restaurant_rounded,
      _EmergencyStage.happinessHelp => Icons.volunteer_activism_rounded,
      _EmergencyStage.collapse => Icons.favorite_rounded,
      _EmergencyStage.riding => Icons.local_hospital_rounded,
      _EmergencyStage.arriving => Icons.local_hospital_rounded,
      _EmergencyStage.waking => Icons.medical_services_rounded,
      _ => Icons.emergency_rounded,
    };
    return Container(
      key: ValueKey('emergency_caption_${widget.stage.name}_${widget.caption}'),
      constraints: const BoxConstraints(maxWidth: 560),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xE61C242C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x55FFFFFF)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: const Color(0xFFFF8A80), size: 17),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              widget.caption,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Paints the stylised ambulance arrival and NPC helper cutscene art.
class _EmergencyScenePainter extends CustomPainter {
  final _EmergencyStage stage;
  final double arrival;
  final double pulse;

  const _EmergencyScenePainter({
    required this.stage,
    required this.arrival,
    required this.pulse,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final s = math
        .min(size.width / 800.0, size.height / 360.0)
        .clamp(0.55, 1.35)
        .toDouble();
    if (stage == _EmergencyStage.insideHelp) {
      _paintHelpers(canvas, size, s);
    }
  }

  void _paintHelpers(Canvas canvas, Size size, double s) {
    final ground = size.height * 0.82;

    // Warm spotlight behind the helpers.
    final spot = Offset(size.width * 0.44, size.height * 0.62);
    canvas.drawCircle(
      spot,
      190 * s,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFD9A0).withValues(alpha: 0.28),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: spot, radius: 190 * s)),
    );

    // Exit door on the right: the helpers are carrying the player toward it.
    final doorRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(
        size.width * 0.72,
        size.height * 0.25,
        size.width * 0.93,
        ground + 4 * s,
      ),
      Radius.circular(10 * s),
    );
    canvas.drawRRect(doorRect, Paint()..color = const Color(0x331E2933));
    canvas.drawRRect(
      doorRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4 * s
        ..color = const Color(0xBBFFE4A3),
    );
    final signRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.775,
        size.height * 0.17,
        size.width * 0.10,
        21 * s,
      ),
      Radius.circular(5 * s),
    );
    canvas.drawRRect(signRect, Paint()..color = const Color(0xFF2E8B57));
    final sign = TextPainter(
      text: TextSpan(
        text: 'EXIT',
        style: TextStyle(
          color: Colors.white,
          fontSize: 13 * s,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.2,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    sign.paint(
      canvas,
      Offset(
        size.width * 0.825 - sign.width / 2,
        size.height * 0.17 + (21 * s - sign.height) / 2,
      ),
    );

    final bob = math.sin(pulse * math.pi * 2) * 2.2 * s;
    final groupX = size.width * 0.42 - 34 * s + 42 * s * arrival;
    final baseY = ground + bob;

    void drawHelper(double dx, Color shirt, {required bool leftSide}) {
      final x = groupX + dx;
      final legPaint = Paint()
        ..color = const Color(0xFF2B3245)
        ..strokeWidth = 7 * s
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(x - 5 * s, baseY - 45 * s),
        Offset(x - 8 * s, baseY),
        legPaint,
      );
      canvas.drawLine(
        Offset(x + 5 * s, baseY - 45 * s),
        Offset(x + 8 * s, baseY),
        legPaint,
      );
      canvas.drawRRect(
        RRect.fromLTRBR(
          x - 13 * s,
          baseY - 98 * s,
          x + 13 * s,
          baseY - 43 * s,
          Radius.circular(8 * s),
        ),
        Paint()..color = shirt,
      );
      // Arm reaches toward the carried player.
      final shoulder = Offset(x + (leftSide ? 4 : -4) * s, baseY - 88 * s);
      final hand = Offset(x + (leftSide ? 34 : -34) * s, baseY - 69 * s);
      canvas.drawLine(
        shoulder,
        hand,
        Paint()
          ..color = shirt
          ..strokeWidth = 6.5 * s
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(hand, 4 * s, Paint()..color = const Color(0xFFD6A276));
      // Head and hair.
      final head = Offset(x, baseY - 112 * s);
      canvas.drawCircle(head, 11 * s, Paint()..color = const Color(0xFFD6A276));
      canvas.drawArc(
        Rect.fromCircle(center: head, radius: 11 * s),
        math.pi,
        math.pi,
        true,
        Paint()..color = const Color(0xFF2A211C),
      );
    }

    // Carry the player horizontally between the two helpers.
    final bodyY = baseY - 70 * s;
    canvas.drawRRect(
      RRect.fromLTRBR(
        groupX - 32 * s,
        bodyY - 10 * s,
        groupX + 28 * s,
        bodyY + 10 * s,
        Radius.circular(10 * s),
      ),
      Paint()..color = const Color(0xFF3E6B8C),
    );
    // Legs trailing to the left.
    canvas.drawLine(
      Offset(groupX - 30 * s, bodyY + 3 * s),
      Offset(groupX - 48 * s, bodyY + 11 * s),
      Paint()
        ..color = const Color(0xFF2B3245)
        ..strokeWidth = 7 * s
        ..strokeCap = StrokeCap.round,
    );
    // Player head on the right side.
    final pHead = Offset(groupX + 37 * s, bodyY - 1 * s);
    canvas.drawCircle(pHead, 11 * s, Paint()..color = const Color(0xFFD6A276));
    canvas.drawArc(
      Rect.fromCircle(center: pHead, radius: 11 * s),
      math.pi,
      math.pi,
      true,
      Paint()..color = const Color(0xFF2A211C),
    );

    drawHelper(-58 * s, const Color(0xFF3C7A62), leftSide: true);
    drawHelper(58 * s, const Color(0xFF9B5E6D), leftSide: false);
  }

  @override
  bool shouldRepaint(covariant _EmergencyScenePainter oldDelegate) =>
      oldDelegate.stage != stage ||
      oldDelegate.arrival != arrival ||
      oldDelegate.pulse != pulse;
}
