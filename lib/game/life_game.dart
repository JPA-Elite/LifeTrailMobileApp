import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart' hide DayPeriod;
import '../models/game_time.dart';
import 'player/player_component.dart';
import 'world/feet_collision.dart';
import 'world/town_world.dart';
import 'world/interior_world.dart';
import 'world/interior_data.dart';
import 'world/interactable.dart';
import 'world/life_world.dart';
import 'world/mini_map_scene.dart';
import 'world/vehicle.dart';
import 'view/first_person_view.dart';
import 'weather.dart';

class LifeGame extends FlameGame {
  final void Function(Interactable?) onNearestChanged;

  /// Called whenever the player walks through a door into a building.
  final void Function(String locationId) onEnterLocation;

  /// Called when a room's activity point opens the location action menu.
  final void Function(String locationId) onOpenLocationMenu;

  /// Called when the player leaves a building.
  final void Function(String locationId) onLeftLocation;

  final void Function(String npcId) onTalkTo;
  final void Function(String message) onMessage;

  /// Sitting restores energy via the app's GameState (wired in GameScreen).
  /// Defaults to a no-op so unit tests can construct LifeGame without it.
  final void Function() onSitDown;

  /// Sleeping in the home bed: fades to morning via GameScreen.
  /// Defaults to a no-op so unit tests can construct LifeGame without it.
  final void Function() onSleepInBed;

  /// Using the town ATM (wired in GameScreen, no-op in tests).
  final void Function() onUseAtm;

  /// Reports energy points earned by movement: one point per
  /// [walkSecondsPerEnergy] seconds walking or [runSecondsPerEnergy] seconds
  /// running. Wired to GameState in GameScreen.
  final void Function(int points) onExertion;

  /// Reports a collision with a moving vehicle (car or bicycle) so the app
  /// can deduct health and show a message. Rate-limited by
  /// [crashCooldownSeconds].
  final void Function(VehicleKind kind) onVehicleCrash;

  /// Energy economy: walking costs 1 energy per minute, running 1 per 30s.
  static const double walkSecondsPerEnergy = 60;
  static const double runSecondsPerEnergy = 30;

  /// A crash can only hurt once per two seconds, so a car dragging along the
  /// player cannot drain the health bar in a handful of frames.
  static const double crashCooldownSeconds = 2;

  /// Vehicles slower than this are treated as parked and simply block.
  static const double crashMinVehicleSpeed = 24;

  double _walkExertionSeconds = 0;
  double _runExertionSeconds = 0;
  double _crashCooldown = 0;

  /// Randomness for the wandering townspeople (seed it in tests).
  final Random random;

  PlayerComponent? player;
  TownWorld? town;
  JoystickComponent? joystick;

  LifeWorld? _activeWorld;
  String? _interiorId;

  Interactable? _nearest;

  /// Where the player is right now, for the "you are here" minimap dot.
  final ValueNotifier<Vector2> playerMapPosition = ValueNotifier(
    Vector2.zero(),
  );

  /// Where the player faces on the map: 0 = north/up, +pi/2 = east/right.
  /// First-person uses the view yaw; top-down uses the last walk direction.
  final ValueNotifier<double> playerMapHeading = ValueNotifier(0);

  /// The map currently on screen: the town, or the room the player is in.
  /// Kept in step with the active scene so the minimap always matches.
  final ValueNotifier<MiniMapScene> miniMapScene = ValueNotifier(
    buildMiniMapScene(null),
  );

  static const double dayNightAlphaDay = 0.0;
  static const double dayNightAlphaNight = 0.45;
  double nightAlpha = 0.0;

  /// First-person view: the game draws the active scene from the player's
  /// eyes instead of the top-down map. True by default. The top-down camera
  /// logic still runs underneath so it stays valid if the view is turned off.
  bool firstPerson = true;

  /// Where the player looks, in radians: 0 = north (up on the map),
  /// +pi/2 = east. Dragging the screen turns this target; the view eases
  /// toward it every frame.
  double viewYaw = 0;
  double _yawTarget = 0;

  /// Where the player looks vertically, in radians: 0 = straight ahead,
  /// positive = down toward the ground, negative = up toward the sky.
  /// Dragging up/down turns this target; the view eases toward it.
  double viewPitch = 0;
  double _pitchTarget = 0;

  /// How far the first-person view may tilt up or down (about 66 degrees).
  static const double maxViewPitch = 1.15;

  /// Latest day period fed by GameScreen; picks the first-person sky.
  DayPeriod dayPeriod = DayPeriod.morning;

  /// Random town weather. It changes on its own and draws over the scene
  /// (outdoors only), on top of both the first-person view and the map.
  final WeatherSystem weather;

  static const Set<String> _openAirInteriors = {
    'park',
    'plaza',
    'beach',
    'fishing',
    'amusement',
  };

  /// Seconds of game time, drives the pulsing first-person markers.
  double _elapsed = 0;

  final FirstPersonView _firstPersonView = FirstPersonView();

  /// Points the view at [yaw] right away (scene changes, boot).
  void _snapViewYaw(double yaw) {
    viewYaw = yaw;
    _yawTarget = yaw;
    viewPitch = 0;
    _pitchTarget = 0;
  }

  /// Turns the first-person view to [yaw] immediately.
  void setViewYaw(double yaw) => _snapViewYaw(yaw);

  /// Tilts the first-person view to [pitch] immediately. Positive looks
  /// down toward the ground, negative looks up toward the sky.
  void setViewPitch(double pitch) {
    final clamped = pitch.clamp(-maxViewPitch, maxViewPitch).toDouble();
    viewPitch = clamped;
    _pitchTarget = clamped;
  }

  /// Switches between the first-person view and the top-down map.
  void toggleFirstPerson() => setFirstPerson(!firstPerson);

  /// Turns the first-person view on or off. Turning it off shows the
  /// top-down map again, centred on the player.
  void setFirstPerson(bool value) {
    if (firstPerson == value) return;
    firstPerson = value;
    if (!value) _followPlayer(instant: true);
  }

  /// Current in-game day, fed in by GameScreen. Used for small day-varying
  /// room details such as the repair shop's loose wrench.
  int gameDay = 1;

  void setGameDay(int day) {
    if (day >= 1) gameDay = day;
  }

  /// Feeds the in-game clock into the weather system so a special weather
  /// returns to normal (sunny) after one in-game hour.
  void setGameClock(int day, int minutes) {
    weather.setClockMinutes(day * 1440 + minutes);
  }

  /// Tint drawn with [nightAlpha]. Changes per DayPeriod so morning reads
  /// bright, evening reads dusk-orange, and night reads dark blue — both
  /// in town and inside buildings (render overlay covers the active world).
  Color dayNightTint = const Color.fromRGBO(10, 10, 60, 1.0);

  /// Optional gate checked before swapping to an interior (wired in
  /// GameScreen to GameState.canEnterBuilding). When it returns false the
  /// door shows [onMessage] and the player stays outside.
  bool Function(String locationId)? canEnterLocation;

  /// Human explanation shown when [canEnterLocation] rejects a door.
  String Function(String locationId)? locationBlockedMessage;

  /// Default (fitted) zoom captured on the first pinch; the clamp stays
  /// relative to this across gestures so repeated pinches can't creep
  /// the range outward.
  double _defaultZoom = 0;

  /// Last orientation class seen in [onGameResize] (null until the first
  /// layout). Rotating between portrait and landscape refits the camera;
  /// staying in one class preserves the player's pinch zoom.
  bool? _wasLandscape;

  /// Smoothed zoom target. Finger events only move the target; update()
  /// eases the real zoom toward it every frame, so delayed or dropped
  /// touch events on a phone read as glide instead of stutter.
  /// 0 = no active pinch target (zoom stays where it is).
  double _targetZoom = 0;

  /// False while the user is free-looking (drag-panned away from the
  /// player). Walking via the joystick glides smoothly back to follow.
  bool _followingPlayer = true;

  /// Pending pan distance (world units). Drag events accumulate here;
  /// update() glides through it each frame so free-look moves smoothly
  /// instead of jumping with every raw touch event.
  Vector2 _pendingPan = Vector2.zero();

  /// True while the camera is animating home after free-look. Follow
  /// stays off until the glide converges, so there is never a snap.
  bool _snappingBack = false;

  /// How far (in world units) the player may drift from the centre of the
  /// screen before the camera starts moving. Thumb tremor on the joystick
  /// and the one-frame position correction when the feet meet furniture
  /// are smaller than this, so they can no longer drag the whole scene
  /// with them and make the screen shiver. Real walking closes the gap
  /// instantly, so the camera still tracks 1:1 beyond the zone.
  static const double _followDeadzone = 6.0;

  /// Size of the active scene, used to clamp the camera manually. Kept in
  /// step in [_applyCameraBounds].
  Vector2? _cameraWorldSize;

  LifeGame({
    required this.onNearestChanged,
    required this.onEnterLocation,
    required this.onOpenLocationMenu,
    required this.onLeftLocation,
    required this.onTalkTo,
    required this.onMessage,
    void Function()? onSitDown,
    void Function()? onSleepInBed,
    void Function()? onUseAtm,
    void Function(int points)? onExertion,
    void Function(VehicleKind kind)? onVehicleCrash,
    void Function(TownWeather kind)? onWeatherChanged,
    Random? random,
    WeatherSystem? weather,
    this.canEnterLocation,
    this.locationBlockedMessage,
  }) : onSitDown = onSitDown ?? (() {}),
       onSleepInBed = onSleepInBed ?? (() {}),
       onUseAtm = onUseAtm ?? (() {}),
       onExertion = onExertion ?? ((_) {}),
       onVehicleCrash = onVehicleCrash ?? ((_) {}),
       random = random ?? Random(),
       weather = weather ?? WeatherSystem(onChanged: onWeatherChanged);

  LifeInteractContext get interactContext => LifeInteractContext(
    showMessage: onMessage,
    enterLocation: enterLocation,
    openLocationMenu: onOpenLocationMenu,
    exitLocation: exitLocation,
    sitDown: onSitDown,
    sleepInBed: onSleepInBed,
    useAtm: onUseAtm,
    talkTo: onTalkTo,
    pickUp: onMessage,
  );

  bool get isReady => isLoaded && player != null && _activeWorld != null;

  /// The scene currently being rendered: the town or a building interior.
  LifeWorld? get activeWorld => _activeWorld;

  /// True while the player is inside a building scene.
  bool get isInsideBuilding => _interiorId != null;

  String? get currentLocationId => _interiorId;

  @override
  Color backgroundColor() => const Color(0xFFEFE8D5);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final newTown = TownWorld(onNearestChanged: _handleNearest, random: random);
    // Assign as the game's active world so the camera renders it.
    // (Previously `add(newWorld)` left the camera pointed at the default
    // empty World, and `isReady` polling before GameWidget mount
    // deadlocked the loading screen.)
    world = newTown;
    town = newTown;
    _activeWorld = newTown;

    // Start in front of the home door, not on top of the building.
    final hero = PlayerComponent(spawn: newTown.doorSpawn('home'));
    player = hero;
    await world.add(hero);

    final knobPaint = Paint()..color = Colors.white.withAlpha(200);
    final bgPaint = Paint()..color = Colors.black.withAlpha(90);
    final stick = JoystickComponent(
      knob: CircleComponent(radius: 28, paint: knobPaint),
      background: CircleComponent(radius: 64, paint: bgPaint),
      // Generous side/bottom margin, symmetric with ActionButtons so the
      // left and right gutters match on portrait and landscape phones.
      // Keep top at 0: Flame places the joystick at the top when top is set.
      margin: const EdgeInsets.only(left: 24, bottom: 24),
    );
    joystick = stick;
    camera.viewport.add(stick);

    // Start at the home doorstep looking out toward the street.
    _snapViewYaw(0);

    camera.viewfinder.anchor = Anchor.center;
    // Fit the world to the current orientation (auto-rotate): landscape
    // constrains width to 1280 world units (edge-to-edge, no side bars),
    // portrait constrains height instead so the view stays at the same
    // world scale instead of shrinking to a postage stamp.
    _applyVisibleFit();
    _applyCameraBounds(newTown);
    _followPlayer(instant: true);
  }

  /// Fits the camera to the current canvas orientation. Landscape locks
  /// the visible width (Flame derives zoom from it); portrait locks the
  /// visible height. Resets the smoothed pinch target so it can't fight
  /// the new fit. No-op before the first layout (size 0).
  void _applyVisibleFit() {
    final s = size;
    if (s.x <= 0 || s.y <= 0) return;
    if (s.x >= s.y) {
      camera.viewfinder.visibleGameSize = Vector2(1280, 0);
    } else {
      camera.viewfinder.visibleGameSize = Vector2(0, 1280);
    }
    _defaultZoom = camera.viewfinder.zoom;
    _targetZoom = 0;
  }

  /// Walk through a building door: swap the town for that building's interior.
  /// Blocked at night for every building except home (see GameState).
  Future<void> enterLocation(String locationId) async {
    if (canEnterLocation != null && !(canEnterLocation!(locationId))) {
      onMessage(
        locationBlockedMessage?.call(locationId) ??
            '$locationId is closed right now.',
      );
      return;
    }
    final hero = player;
    if (hero == null || !isLoaded || _interiorId == locationId) return;
    final layout = buildInterior(locationId, day: gameDay);
    final interior = InteriorWorld(
      layout: layout,
      onNearestChanged: _handleNearest,
    );
    _interiorId = layout.id;
    _activeWorld = interior;
    miniMapScene.value = buildMiniMapScene(layout.id);
    world = interior;
    town?.playerPosition = null;
    // Move the figure into the room first so it never renders for a frame at
    // its old town coordinates. Reset the previous position too: the next
    // collision pass would otherwise read the town-to-room jump as one huge
    // step and snap the player sideways.
    hero.position = interior.entrySpawn;
    hero.previousPosition.setFrom(interior.entrySpawn);
    hero.moveInput = Vector2.zero();
    // Walk in through the bottom doorway, looking into the room.
    _snapViewYaw(0);
    await interior.add(hero);
    _applyCameraBounds(interior);
    _followPlayer(instant: true);
    _handleNearest(null);
    onMessage(layout.entryMessage);
    onEnterLocation(layout.id);
  }

  /// Leave the current interior and return to the town, in front of its door.
  Future<void> exitLocation() async {
    final townWorld = town;
    final hero = player;
    final from = _activeWorld;
    final locationId = _interiorId;
    if (hero == null || townWorld == null || locationId == null) return;
    final message = from is InteriorWorld
        ? from.layout.exitMessage
        : 'You step back outside.';
    _interiorId = null;
    _activeWorld = townWorld;
    miniMapScene.value = buildMiniMapScene(null);
    world = townWorld;
    hero.position = townWorld.doorSpawn(locationId);
    hero.previousPosition.setFrom(hero.position);
    hero.moveInput = Vector2.zero();
    // Step out facing the street, away from the door just left.
    var exitYaw = pi;
    for (final b in townWorld.buildings) {
      if (b.location.id == locationId) {
        exitYaw = b.location.doorOnLeft
            ? -pi / 2
            : (b.location.doorOnTop ? 0.0 : pi);
        break;
      }
    }
    _snapViewYaw(exitYaw);
    await townWorld.add(hero);
    _applyCameraBounds(townWorld);
    _followPlayer(instant: true);
    _handleNearest(null);
    onMessage(message);
    onLeftLocation(locationId);
  }

  void _applyCameraBounds(LifeWorld target) {
    // Ripples belong to the scene that was touched; drop stale ones when
    // the view switches between the town and a room.
    _firstPersonView.clearBorderRipples();
    _cameraWorldSize = target.worldSize.clone();
    // Bounds are enforced manually in [_clampCamera] using the *visible*
    // world size. Flame's `considerViewport` mode measures the raw
    // viewport in screen pixels, which is only correct at zoom 1: with
    // `visibleGameSize` driving the zoom it clamps far too early (and can
    // leave the map edge showing). Its async setup also leaves duplicate
    // clamp behaviours behind when scenes are swapped. Clearing them here
    // keeps exactly one, deterministic clamp.
    camera.setBounds(null);
  }

  /// Keeps the view inside the active scene using the world size actually
  /// visible through the viewport (which accounts for pinch zoom). When the
  /// scene is smaller than the view on an axis, centre it instead of
  /// producing an inverted clamp range.
  void _clampCamera() {
    final world = _cameraWorldSize;
    if (world == null || !isLoaded) return;
    final visible = camera.visibleWorldRect.size;
    if (visible.width <= 0 || visible.height <= 0) return;
    final cam = camera.viewfinder.position.clone();
    final halfX = visible.width / 2;
    final halfY = visible.height / 2;
    cam.x = world.x <= visible.width
        ? world.x / 2
        : cam.x.clamp(halfX, world.x - halfX).toDouble();
    cam.y = world.y <= visible.height
        ? world.y / 2
        : cam.y.clamp(halfY, world.y - halfY).toDouble();
    camera.viewfinder.position = cam;
  }

  /// Steady camera follow, run *after* collision resolution so the view
  /// never follows a position the player was immediately pushed back out
  /// of. A small central dead zone absorbs joystick tremor and contact
  /// snap-backs; beyond it the camera tracks the player 1:1.
  void _updateCamera(double dt) {
    final hero = player;
    if (hero == null || _cameraWorldSize == null || !isLoaded) return;

    // Free-look: while the player stands still, leave the view where the
    // drag left it. Walking glides it back home instead of snapping.
    if (!_followingPlayer && !hero.isMoving) return;
    if (!_followingPlayer) {
      _pendingPan = Vector2.zero();
      _snappingBack = true;
    }

    final cam = camera.viewfinder.position.clone();
    if (_snappingBack) {
      final toPlayer = hero.position - cam;
      if (toPlayer.length <= _followDeadzone) {
        _snappingBack = false;
        _followingPlayer = true;
      } else {
        cam.add(toPlayer * (1 - pow(0.5, dt * 6)).toDouble());
        camera.viewfinder.position = cam;
        return;
      }
    }

    final delta = hero.position - cam;
    final distance = delta.length;
    if (distance > _followDeadzone) {
      cam.add(delta * ((distance - _followDeadzone) / distance));
    }
    camera.viewfinder.position = cam;
  }

  void _handleNearest(Interactable? value) {
    _nearest = value;
    onNearestChanged(value);
  }

  void setRunning(bool value) {
    player?.running = value;
  }

  /// Pushes the wardrobe choice into the live player sprite. Called from
  /// GameScreen whenever the player model changes.
  void setPlayerOutfit(int shirtIndex, int shortsIndex) {
    player?.setOutfit(shirtIndex, shortsIndex);
  }

  Future<void> interactNearest() async {
    final target = _nearest;
    if (target != null) await target.onInteract(interactContext);
  }

  void spawnNpcMarkers(
    Map<String, Vector2> positions,
    Map<String, String> names,
  ) {
    // NPCs only ever stand in the town, never inside a building.
    final world = town;
    if (world == null) return;
    for (final child in world.children.whereType<NpcMarker>().toList()) {
      child.removeFromParent();
    }
    positions.forEach((id, pos) {
      world.add(NpcMarker(npcId: id, npcName: names[id] ?? id, at: pos));
    });
  }

  /// Accumulates movement time and reports whole energy points. Partial
  /// seconds survive gait changes so a player alternating walk/run is not
  /// charged twice or short-changed.
  void _trackExertion(PlayerComponent hero, double dt) {
    if (!hero.isMoving) return;
    if (hero.running) {
      _runExertionSeconds += dt;
    } else {
      _walkExertionSeconds += dt;
    }
    var points = 0;
    while (_walkExertionSeconds >= walkSecondsPerEnergy) {
      _walkExertionSeconds -= walkSecondsPerEnergy;
      points++;
    }
    while (_runExertionSeconds >= runSecondsPerEnergy) {
      _runExertionSeconds -= runSecondsPerEnergy;
      points++;
    }
    if (points > 0) onExertion(points);
  }

  /// Starts a border ripple when the attempted move actually crosses the
  /// invisible town border. [attempted] is the player's position after this
  /// frame's movement, before the scene clamp stops it.
  void _reportBorderContact(
    Vector2 attempted,
    double minX,
    double maxX,
    double minY,
    double maxY,
  ) {
    final overX = attempted.x < minX
        ? minX - attempted.x
        : (attempted.x > maxX ? attempted.x - maxX : 0.0);
    final overY = attempted.y < minY
        ? minY - attempted.y
        : (attempted.y > maxY ? attempted.y - maxY : 0.0);
    if (overX <= 0.0001 && overY <= 0.0001) return;
    if (overX >= overY) {
      _firstPersonView.borderContact(
        time: _elapsed,
        side: attempted.x < minX
            ? WorldBorderSide.west
            : WorldBorderSide.east,
        along: attempted.y.clamp(minY, maxY).toDouble(),
      );
    } else {
      _firstPersonView.borderContact(
        time: _elapsed,
        side: attempted.y < minY
            ? WorldBorderSide.north
            : WorldBorderSide.south,
        along: attempted.x.clamp(minX, maxX).toDouble(),
      );
    }
  }

  void _detectVehicleCrash(PlayerComponent hero, TownWorld town) {
    if (_crashCooldown > 0) return;
    final hit = town.movingVehicleOverlapping(
      hero.feetRect,
      minSpeed: crashMinVehicleSpeed,
    );
    if (hit == null) return;
    _crashCooldown = crashCooldownSeconds;
    onVehicleCrash(hit.kind);
  }

  @override
  void update(double dt) {
    // Clamp wild time steps after hitches (shader compiles on a fresh
    // interior entry, GC, app resume): an unclamped dt teleports the
    // player deep into furniture and the snap-back correction reads as
    // screen shake. 50ms keeps motion smooth without visible slowdown.
    if (dt > 0.05) dt = 0.05;
    _elapsed += dt;
    weather.update(dt);

    // Ease the first-person view toward the drag target.
    if (firstPerson) {
      final diff = _yawTarget - viewYaw;
      if (diff.abs() < 0.0002) {
        viewYaw = _yawTarget;
      } else {
        viewYaw += diff * (1 - pow(0.5, dt * 14)).toDouble();
      }
      final pitchDiff = _pitchTarget - viewPitch;
      if (pitchDiff.abs() < 0.0002) {
        viewPitch = _pitchTarget;
      } else {
        viewPitch += pitchDiff * (1 - pow(0.5, dt * 14)).toDouble();
      }
    }

    // Feed this frame's joystick input to the player before it moves. In
    // first-person view the stick moves relative to where the player looks:
    // push up to walk forward, left and right to sidestep.
    final hero = player;
    final stick = joystick;
    if (hero != null && stick != null) {
      final raw = stick.relativeDelta;
      if (firstPerson) {
        final c = cos(viewYaw);
        final s = sin(viewYaw);
        hero.moveInput = Vector2(raw.x * c - raw.y * s, raw.x * s + raw.y * c);
      } else {
        hero.moveInput = raw;
      }
    }

    super.update(dt);

    // Crash immunity ticks even while the player is inside a building, so a
    // trip through a door can never leave a stale cooldown behind.
    if (_crashCooldown > 0) {
      _crashCooldown = max(0, _crashCooldown - dt);
    }

    // Ease the camera toward the pinch target (~10/s): smooth glide
    // even when touch events arrive late or drop on a real phone.
    if (_targetZoom > 0) {
      final z = camera.viewfinder.zoom;
      final diff = _targetZoom - z;
      if (diff.abs() < 0.0005) {
        camera.viewfinder.zoom = _targetZoom;
      } else {
        camera.viewfinder.zoom = z + diff * (1 - pow(0.5, dt * 10));
      }
    }

    // Glide through the pending drag distance (~14/s): free-look
    // moves smoothly even when touch events arrive in bursts.
    // Skipped while snapping home so the two motions never fight.
    if (!_snappingBack &&
        (_pendingPan.x.abs() > 0.05 || _pendingPan.y.abs() > 0.05)) {
      final step = _pendingPan * (1 - pow(0.5, dt * 14)).toDouble();
      camera.viewfinder.position += step;
      _pendingPan -= step;
    }

    final world = _activeWorld;
    if (!isLoaded || hero == null || world == null) return;

    // Walking / running drains energy. Exertion follows the joystick input,
    // so an idle stick never spends energy, and switching gait keeps whatever
    // fraction already accrued.
    _trackExertion(hero, dt);

    // Traffic is solid, so the hero can no longer walk through a car or a
    // bicycle. A moving vehicle that reaches the feet also hurts: report it
    // before the collision resolver pushes the player clear.
    if (world is TownWorld) _detectVehicleCrash(hero, world);

    // Report the position and facing for the minimap (no rebuild while
    // standing still).
    playerMapPosition.value = Vector2(hero.position.x, hero.position.y);
    final heading = firstPerson ? viewYaw : hero.facingYaw;
    if ((heading - playerMapHeading.value).abs() > 0.002) {
      playerMapHeading.value = heading;
    }

    // Feed the town's traffic: cars halt when the player is on a zebra.
    // Feed interiors too: furniture depth-sorts against the player.
    if (world == town) {
      town?.playerPosition = hero.position;
      // Entrance gates open as the player walks up to them; run before the
      // collision pass so the leaves clear in the same frame.
      town?.updateEntranceGates(dt, hero.position);
    } else if (world is InteriorWorld) {
      world.playerPosition = hero.position;
    }

    // Keep the figure inside the current scene.
    final bounds = world.worldSize;
    final minX = 42.0;
    final maxX = bounds.x - 42;
    final minY = hero.size.y;
    final maxY = bounds.y - 26;
    void clampToScene() {
      hero.position.x = hero.position.x.clamp(minX, maxX).toDouble();
      hero.position.y = hero.position.y.clamp(minY, maxY).toDouble();
    }

    // A real collision with the invisible outer border of the town starts a
    // water ripple at that exact point. The clamp below stays active every
    // frame, whether or not any ripple is showing.
    if (firstPerson && world is TownWorld) {
      _reportBorderContact(hero.position, minX, maxX, minY, maxY);
    }

    clampToScene();
    // Slide along walls instead of being snapped back and forth, which used
    // to make the player shake on contact with a building.
    resolveFeetCollision(
      position: hero.position,
      previous: hero.previousPosition,
      solids: world.collisionBounds(),
    );
    clampToScene();

    // Settle the camera from the *resolved* position only. Following
    // before collision let the view creep into furniture on contact and
    // spring back when the player released the stick.
    _updateCamera(dt);
    _clampCamera();

    Interactable? best;
    // No fixed radius cap: candidacy is gated by feet-overlap with the
    // target's touch zone (below), and the nearest overlapping target
    // wins. A fixed cap broke big furniture: the bed/kitchen/TV centers
    // sit 170-270px from any reachable touch point, so they could never
    // trigger no matter how the player rubbed against them.
    var bestDist = double.infinity;
    // Touch-only: the player's feet box must overlap the target's touch
    // zone. Same rule for benches, doors, NPCs and furniture — no
    // long-range "nearby" popups.
    final feet = hero.feetRect;
    void consider(Interactable target) {
      // Scenery StreetProps (trees / lamps / hydrants) never trigger:
      // only benches surface an action button.
      if (target is StreetProp && !target.isInteractable) return;
      if (!feet.overlaps(target.touchRect)) return;
      final d = target.interactPosition.distanceTo(hero.position);
      if (d < bestDist) {
        bestDist = d;
        best = target;
      }
    }

    for (final solid in world.solidBounds()) {
      if (solid is Interactable) consider(solid as Interactable);
    }
    for (final target in world.interactables()) {
      consider(target);
    }
    if (world is TownWorld) {
      for (final m in world.children.whereType<NpcMarker>()) {
        // Same touch-only rule as everything else (see comment above):
        // without the overlap gate, dropping the radius cap would let a
        // distant NPC hijack the action button.
        if (!feet.overlaps(m.touchRect)) continue;
        final d = m.interactPosition.distanceTo(hero.position);
        if (d < bestDist) {
          bestDist = d;
          best = m;
        }
      }
    }
    // Hysteresis: while the current target is still touched, a challenger
    // must be clearly closer (40px) to dethrone it. Without this, standing
    // on a zone boundary flips the target every frame, spamming full-screen
    // rebuilds (visible stutter) and making the action button flicker.
    final current = _nearest;
    if (best?.interactId != current?.interactId) {
      var keepCurrent = false;
      if (current != null && best != null) {
        final stillTouching =
            !(current is StreetProp && !current.isInteractable) &&
            feet.overlaps(current.touchRect);
        if (stillTouching) {
          final currentDist = current.interactPosition.distanceTo(
            hero.position,
          );
          if (bestDist > currentDist - 40.0) keepCurrent = true;
        }
      }
      _handleNearest(keepCurrent ? current : best);
    }
  }

  void setNightAlpha(double alpha) {
    nightAlpha = alpha.clamp(0.0, 0.55);
  }

  /// Day scenario visuals: morning = bright, afternoon = bright warm,
  /// evening = dusk orange, night = dark blue. Called every frame from
  /// GameScreen with the current GameTime period so town + interiors
  /// always match the clock. Keeps [setNightAlpha] working for tests.
  void setDayPeriod(DayPeriod period) {
    dayPeriod = period;
    switch (period) {
      case DayPeriod.morning:
        dayNightTint = const Color.fromRGBO(255, 244, 214, 1.0);
        nightAlpha = 0.0;
        break;
      case DayPeriod.afternoon:
        dayNightTint = const Color.fromRGBO(255, 250, 235, 1.0);
        nightAlpha = 0.0;
        break;
      case DayPeriod.evening:
        dayNightTint = const Color.fromRGBO(150, 70, 20, 1.0);
        nightAlpha = 0.22;
        break;
      case DayPeriod.night:
        dayNightTint = const Color.fromRGBO(10, 10, 60, 1.0);
        nightAlpha = 0.45;
        break;
    }
  }

  /// Drag the view (single finger on the open screen). In top-down this
  /// pans the map and stops following the player so the user can explore;
  /// the distance accumulates and update() glides through it smoothly,
  /// while world bounds clamp the camera. In first-person it looks around
  /// in the direction of the finger: drag left to look left, drag right to
  /// look right.
  void panBy(Offset screenDelta) {
    if (!isLoaded) return;
    // First-person: the finger turns the view the same way it moves, like
    // the usual touch look. Drag left to look left (yaw falls), drag right
    // to look right (yaw rises); drag up to look up at the sky and drag
    // down to look down toward the ground.
    if (firstPerson) {
      _yawTarget += screenDelta.dx * 0.006;
      _pitchTarget = (_pitchTarget + screenDelta.dy * 0.0045)
          .clamp(-maxViewPitch, maxViewPitch)
          .toDouble();
      return;
    }
    _snappingBack = false;
    if (_followingPlayer) {
      _followingPlayer = false;
      camera.stop();
    }
    _pendingPan +=
        Vector2(-screenDelta.dx, -screenDelta.dy) / camera.viewfinder.zoom;
  }

  void _followPlayer({bool instant = false}) {
    final hero = player;
    if (hero == null || !isLoaded) return;
    if (instant) {
      _snappingBack = false;
      _followingPlayer = true;
      _pendingPan = Vector2.zero();
      camera.stop();
      camera.viewfinder.position = hero.position.clone();
      _clampCamera();
      return;
    }
    // Animated: glide home in update(), engage follow on arrival.
    // Leftover drag distance is dropped so it can't fight the glide.
    if (!_followingPlayer) {
      _pendingPan = Vector2.zero();
      _snappingBack = true;
    }
  }

  /// Called when two fingers land on the open map: anchors the smoothed
  /// zoom target. Driven by raw pointer tracking in GameScreen scoped to
  /// the GameWidget, with no gesture-arena slop or dead zones.
  void pinchStart() {
    if (!isLoaded) return;
    if (_defaultZoom <= 0) _defaultZoom = camera.viewfinder.zoom;
    _targetZoom = camera.viewfinder.zoom;
  }

  /// Applies one incremental finger-distance ratio to the zoom target.
  /// Single-finger drags and UI taps never reach here (GameScreen only
  /// calls this with exactly two pointers down on the map), so the
  /// joystick is unaffected.
  void pinchZoomBy(double factor) {
    if (!isLoaded || factor <= 0 || !factor.isFinite) return;
    if (_defaultZoom <= 0) _defaultZoom = camera.viewfinder.zoom;
    if (_targetZoom <= 0) _targetZoom = camera.viewfinder.zoom;
    _targetZoom = (_targetZoom * factor).clamp(
      _defaultZoom * 0.5,
      _defaultZoom * 3.0,
    );
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    // Rotating between portrait and landscape refits the camera to the
    // new orientation class so the world scale stays right. Resizing
    // within one class preserves the player's pinch zoom instead.
    final landscape = size.x >= size.y;
    if (_wasLandscape == null || _wasLandscape != landscape) {
      _wasLandscape = landscape;
      _applyVisibleFit();
      return;
    }
    // Rotation/resize refits the zoom from visibleGameSize: carry the
    // user's relative zoom over to the new fit instead of dropping it,
    // so a walked/zoomed view stays put (permanent) instead of
    // snapping back to the default while playing.
    final fitted = camera.viewfinder.zoom;
    _defaultZoom = fitted;
    if (_targetZoom > 0) {
      _targetZoom = _targetZoom.clamp(_defaultZoom * 0.5, _defaultZoom * 3.0);
      camera.viewfinder.zoom = _targetZoom;
    }
  }

  @override
  void render(Canvas canvas) {
    final hero = player;
    final world = _activeWorld;
    Vector2? viewPos;
    if (firstPerson && hero != null && world != null && isLoaded) {
      // Draw the scene from the player's eyes in screen space, then keep the
      // on-screen controls (the joystick lives on the camera viewport).
      // Pinch zoom narrows or widens the first-person field of view.
      final zoom = _defaultZoom > 0 && camera.viewfinder.zoom > 0
          ? camera.viewfinder.zoom / _defaultZoom
          : 1.0;
      // The first-person eye keeps clear of walls, gate pillars, the church
      // tower and the room boundary. The body keeps its own feet collision.
      final eye = _firstPersonView.eyePosition(
        hero.position,
        town: world is TownWorld ? town : null,
        interior: world is InteriorWorld ? world : null,
      );
      viewPos = eye;
      _firstPersonView.render(
        canvas,
        screen: Size(canvasSize.x, canvasSize.y),
        player: eye,
        yaw: viewYaw,
        pitch: viewPitch,
        time: _elapsed,
        period: dayPeriod,
        weather: weather.kind,
        zoom: zoom,
        town: world is TownWorld ? town : null,
        interior: world is InteriorWorld ? world : null,
      );
      camera.viewport.renderTree(canvas);
    } else {
      super.render(canvas);
    }
    if (nightAlpha > 0.01) {
      final size = canvasSize;
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.x, size.y),
        Paint()..color = dayNightTint.withValues(alpha: nightAlpha),
      );
    }
    // Weather sits on top of the scene and the night tint. Only outdoors:
    // closed rooms hide the sky and keep their own light. In the first-person
    // view the camera is passed so rain, snow, petals and leaves fall in the
    // world from the sky to the ground and stay fixed while looking around.
    final outdoor =
        world is TownWorld ||
        (world is InteriorWorld && _openAirInteriors.contains(world.layout.id));
    if (outdoor && isLoaded) {
      final size = Size(canvasSize.x, canvasSize.y);
      WeatherView? view;
      if (firstPerson && hero != null) {
        final zoom = _defaultZoom > 0 && camera.viewfinder.zoom > 0
            ? camera.viewfinder.zoom / _defaultZoom
            : 1.0;
        final focal =
            max(size.width, size.height) * 0.62 * zoom.clamp(0.7, 2.2);
        view = WeatherView(
          firstPerson: true,
          yaw: viewYaw,
          pitch: viewPitch,
          focal: focal,
          cx: size.width / 2,
          cy: size.height / 2,
          camX: (viewPos ?? hero.position).x,
          camY: (viewPos ?? hero.position).y,
        );
      }
      weather.paint(canvas, size, _elapsed, view: view);
    }
  }
}
