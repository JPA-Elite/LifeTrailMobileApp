import 'dart:async';
import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart' hide DayPeriod;
import '../models/game_time.dart';
import 'player/player_component.dart';
import 'world/feet_collision.dart';
import 'world/helper_npc.dart';
import 'world/town_world.dart';
import 'world/interior_world.dart';
import 'world/interior_data.dart';
import 'world/interactable.dart';
import 'world/life_world.dart';
import 'world/map_data.dart';
import 'world/road_route.dart';
import 'world/mini_map_scene.dart';
import 'world/vehicle.dart';
import 'systems/transport_system.dart';
import 'view/first_person_view.dart';
import 'view/joystick_skin.dart';
import 'weather.dart';
import 'state/game_snapshot.dart';
import 'world/pedestrian.dart' show insideMessageFor;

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

  /// Wallet hooks for public transport. [walletBalance] reports the current
  /// cash on hand; [chargeFare] deducts one fare once (both wired to GameState
  /// in GameScreen). Defaults keep tests safe: no money is ever taken.
  final int Function() walletBalance;
  final bool Function(int fare)? chargeFare;

  /// Called when a hailing vehicle has stopped and the booking sheet should
  /// open. The sheet reads [rideOffer] and calls [confirmRide] or
  /// [cancelRideOffer].
  final void Function()? onRideOffer;

  /// Reports when a passenger vehicle starts or stops approaching the player,
  /// so the HAIL button can light up.
  final void Function(bool available)? onHailAvailable;

  /// Called when the game itself has to dismiss the booking sheet, for
  /// example when the hailed vehicle cannot stop safely.
  final void Function()? onRideOfferClosed;

  /// Reports changes to the ride phase or to an early stop request, so the
  /// in-game STOP control can appear, update, and hide.
  final void Function()? onRideStateChanged;

  /// Reports a real ride action for the Mission Log, e.g. `ride.hail`,
  /// `ride.finish`, `ride.stop_early`, `ride.bus`, `ride.van` or
  /// `ride.fountain`. Wired to `GameState.recordEvent` in GameScreen.
  final void Function(String eventKey)? onRideEvent;

  /// Reports world actions for the Mission Log, e.g. `flashlight.on`,
  /// `umbrella.rain`, `fountain.walk_10s`, `crash.car` or
  /// `emergency.health`. Wired to `GameState.recordEvent` in GameScreen.
  final void Function(String eventKey)? onWorldEvent;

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

  /// Road path to the destination while riding a vehicle, shown as a line
  /// on the minimap and the full town map.
  final ValueNotifier<RideMapGuide?> rideMapGuide = ValueNotifier(null);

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

  /// Seated head tilt limits inside a passenger vehicle: the roof and floor
  /// stop the view sooner than an open-air look up at the sky or down at the
  /// ground. Positive looks down, negative looks up.
  static const double maxRidePitchDown = 0.65;
  static const double maxRidePitchUp = 0.85;

  /// Seated look direction inside a passenger vehicle, relative to the
  /// vehicle's travel direction. Dragging turns the passenger's head:
  /// 0 looks straight ahead, +pi/2 looks out the right side, -pi/2 out the
  /// left, and ±pi looks back over the shoulder. Kept separate from
  /// [viewYaw] so stepping off the vehicle never leaves a turned view behind.
  double _rideLookYaw = 0;
  double _rideLookYawTarget = 0;

  /// Seated look tilt relative to straight ahead (same sign as [viewPitch]).
  double _rideLookPitch = 0;
  double _rideLookPitchTarget = 0;

  /// Current head turn (radians, relative to the vehicle) inside a ride.
  double get rideLookYaw => _rideLookYaw;

  /// Current head tilt (radians) inside a ride.
  double get rideLookPitch => _rideLookPitch;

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

  // --- Automatic building entry state --------------------------------------
  String? _autoEnterBuildingId;
  double _autoEnterTime = 0;
  double _autoEnterCooldown = 0;
  String? _entryIntentId;
  double _entryIntentTime = 0;
  double _entryBlockedCooldown = 0;

  // --- Hailing and public transport state ----------------------------------
  RidePhase _ridePhase = RidePhase.idle;
  double _hailGestureTimer = 0;
  double _hailVisual = 0;
  double _hailCooldown = 0;
  bool _hailAvailable = false;
  VehicleComponent? _hailedVehicle;
  RideOffer? _rideOffer;
  RideDestination? _rideDestination;
  bool _stopRequested = false;
  double _rideStepTimer = 0;
  double _rideWaitTimer = 0;
  Vector2? _exitGoal;
  bool _exitStarted = false;

  // --- Scripted 0-health ambulance ride -----------------------------------
  bool _emergencyLocked = false;
  double _emergencyCollapseRaw = 0;
  double _emergencyCollapse = 0;
  static const double _emergencyCollapseDuration = 2.6;
  bool _emergencyStandingUp = false;
  double _emergencyStandElapsed = 0;
  static const double _emergencyStandDuration = 1.5;

  /// Real in-world ambulance sent to the player on 0 health.
  VehicleComponent? _emergencyAmbulance;
  RoadLane? _emergencyAmbulanceLane;
  double _emergencyAmbulanceAlong = 0;
  bool _emergencyRideArrived = false;

  /// In-world person who walks to the player during the energy and
  /// happiness help scenes and sits beside them.
  HelperNpc? _helper;

  /// True while a 0-health emergency cutscene owns the player.
  bool get isEmergencyLocked => _emergencyLocked;

  /// True while the in-world emergency helper is on the scene.
  bool get hasHelper => _helper != null;

  /// True once the helper reached the player and settled beside them.
  bool get isHelperArrived => _helper != null && _helper!.arrived;

  /// Eased 0..1 progress of the player slowly falling to the ground during
  /// the 0-health emergency.
  double get emergencyCollapse => _emergencyCollapse;

  /// Locks or unlocks player control for the emergency sequence.
  void setEmergencyMode(bool active) {
    if (_emergencyLocked == active) return;
    _emergencyLocked = active;
    _emergencyCollapseRaw = 0;
    _emergencyCollapse = 0;
    _emergencyStandingUp = false;
    _emergencyStandElapsed = 0;
    player?.collapse = 0;
    // A helper that was still sitting when an emergency ends must not stay.
    // One already walking away finishes its exit on its own.
    if (!active && _helper != null && !_helper!.isLeaving) _clearHelper();
    if (!active) {
      _emergencyRideArrived = false;
      final amb = _emergencyAmbulance;
      if (amb != null && !identical(_hailedVehicle, amb)) {
        town?.releaseTransportVehicle(amb);
        _emergencyAmbulance = null;
        _emergencyAmbulanceLane = null;
        _emergencyAmbulanceAlong = 0;
      }
    }
    if (active) {
      player?.moveInput = Vector2.zero();
      _autoEnterBuildingId = null;
      _entryIntentId = null;
      _entryIntentTime = 0;
      if (_ridePhase == RidePhase.hailing) _resetRide();
    }
  }

  /// Starts slowly standing the player back up after a 0-stat help scene.
  void startEmergencyStandUp() {
    if (!_emergencyLocked || _ridePhase == RidePhase.riding) return;
    _emergencyStandingUp = true;
    _emergencyStandElapsed = 0;
    _emergencyCollapseRaw = 1.0;
    _emergencyCollapse = 1.0;
  }

  bool _helperSpotFree(Vector2 p, LifeWorld w, {double margin = 34}) {
    final size = w.worldSize;
    if (p.x < margin + 12 || p.x > size.x - margin - 12) return false;
    if (p.y < margin + 34 || p.y > size.y - margin - 8) return false;
    // Match the collision body used while walking so the helper never stops
    // on a spot that would shove them away from the player.
    final feet = const FeetBody().rectAt(p);
    for (final solid in w.solidBounds()) {
      if (feet.overlaps(solid.toRect())) return false;
    }
    return true;
  }

  /// True when the straight walk from [from] to [to] stays clear of solids.
  bool _helperPathClear(Vector2 from, Vector2 to, LifeWorld w) {
    for (var i = 1; i <= 8; i++) {
      final t = i / 8;
      final p = from + (to - from) * t;
      if (!_helperSpotFree(p, w, margin: 20)) return false;
    }
    return true;
  }

  /// Spawns a nearby person who walks straight to the player for the
  /// 0-energy (water and food) or 0-happiness (sit and encourage) scene.
  /// The helper approaches from in front of where the player looks or faces,
  /// so both the top view and the first-person view show them coming in.
  void spawnHelper({required bool energy}) {
    final hero = player;
    final w = _activeWorld;
    if (hero == null || w == null || !_emergencyLocked) return;
    _clearHelper();
    final p = hero.position;
    final yaw = firstPerson ? viewYaw : hero.facingYaw;
    final fx = sin(yaw);
    final fy = -cos(yaw);
    final rx = cos(yaw);
    final ry = sin(yaw);
    final solids = w.solidBounds();
    // Approach angles measured from straight ahead, in radians.
    final offsets = energy
        ? const [0.55, -0.55, 0.9, -0.9, 0.25, -0.25, 1.4, -1.4, 2.2, -2.2, pi]
        : const [
            0.85,
            -0.85,
            0.55,
            -0.55,
            1.15,
            -1.15,
            0.25,
            -0.25,
            1.9,
            -1.9,
            pi,
          ];
    final forward = energy ? 44.0 : 34.0;
    final side = energy ? 26.0 : 40.0;
    var target =
        p + Vector2(fx * forward + rx * side, fy * forward + ry * side);
    var spawn = target.clone();
    var foundTarget = false;
    for (final o in offsets) {
      final dx = fx * cos(o) + rx * sin(o);
      final dy = fy * cos(o) + ry * sin(o);
      final cand = p + Vector2(dx, dy) * 52.0;
      if (!_helperSpotFree(cand, w)) continue;
      Vector2? spot;
      for (final d in const [230.0, 170.0, 120.0]) {
        final s = cand + Vector2(dx, dy) * d;
        if (_helperSpotFree(s, w, margin: 24) && _helperPathClear(s, cand, w)) {
          spot = s;
          break;
        }
      }
      target = cand;
      spawn = spot ?? (cand + Vector2(dx, dy) * 110.0);
      foundTarget = true;
      break;
    }
    if (!foundTarget) {
      spawn = target + Vector2(rx, ry) * 110.0;
    }
    final helper = HelperNpc(
      spawn: spawn,
      target: target,
      facePoint: p,
      energy: energy,
      solids: solids,
      walkSpeed: energy ? 74 : 68,
      leaveTarget: spawn,
      variant: energy ? 0 : 1,
    );
    _helper = helper;
    w.add(helper);
  }

  /// Updates the helper's helping pose while the help scene plays.
  void setHelperHelp({
    bool sitting = true,
    double bottle = 0,
    double food = 0,
    double reach = 0,
    double wave = 0,
  }) {
    _helper?.setPose(
      sitting: sitting,
      bottle: bottle,
      food: food,
      reach: reach,
      wave: wave,
    );
  }

  /// Sends the helper back the way they came once the scene is done.
  void dismissHelper() {
    _helper?.startLeaving();
  }

  void _clearHelper() {
    final h = _helper;
    _helper = null;
    if (h != null && h.parent != null) h.removeFromParent();
  }

  /// True while the emergency ambulance is on its way to the player.
  bool get hasEmergencyAmbulance => _emergencyAmbulance != null;

  /// True once the ambulance reached the stop beside the player.
  bool get isEmergencyAmbulanceArrived {
    final v = _emergencyAmbulance;
    return v != null && v.transportHolding && !v.transportActive;
  }

  /// True once the emergency ride reached the Hospital stop.
  bool get isEmergencyRideArrived => _emergencyRideArrived;

  /// Sends a real ambulance vehicle to the road stop nearest [near].
  bool dispatchEmergencyAmbulance(Vector2 near) {
    final t = town;
    if (!isLoaded || t == null) return false;
    if (_emergencyAmbulance != null) return true;
    if (isInsideBuilding) return false;
    final sent = t.dispatchEmergencyAmbulance(near);
    if (sent == null) return false;
    _emergencyAmbulance = sent.vehicle;
    _emergencyAmbulanceLane = sent.lane;
    _emergencyAmbulanceAlong = sent.along;
    _emergencyRideArrived = false;
    return true;
  }

  /// Boards the waiting ambulance and drives to the Hospital using the same
  /// passenger ride system as a hailed vehicle: real route, seated cabin view
  /// and a minimap guide line all the way to the Hospital stop.
  bool startEmergencyHospitalRide() {
    final t = town;
    final v = _emergencyAmbulance;
    final hero = player;
    final lane = _emergencyAmbulanceLane;
    if (t == null || v == null || hero == null || lane == null) return false;
    if (!isLoaded) return false;
    final dest = t.planHospitalRide(
      lane,
      normaliseLaneCoord(lane, _emergencyAmbulanceAlong),
    );
    final route = dest?.route;
    if (dest == null || route == null) return false;
    _emergencyRideArrived = false;
    _hailedVehicle = v;
    _rideDestination = dest;
    _ridePhase = RidePhase.riding;
    _stopRequested = false;
    _rideStepTimer = 0;
    _rideWaitTimer = 0;
    v.doorRequested = false;
    v.transportHolding = false;
    v.transportActive = true;
    v.transportStopAt = dest.stopAlong;
    v.startTransportRoute(route);
    hero.hidden = true;
    hero.moveInput = Vector2.zero();
    hero.position.setFrom(v.position);
    hero.previousPosition.setFrom(v.position);
    _publishRideGuide(v, dest);
    _snapViewYaw(v.travelYaw);
    _resetRideLook();
    _followPlayer(instant: true);
    playerMapPosition.value = Vector2(v.position.x, v.position.y);
    playerMapHeading.value = v.travelYaw;
    onRideStateChanged?.call();
    return true;
  }

  /// Ends the emergency ride after the Hospital stop is reached and lets the
  /// ambulance return to normal traffic.
  void finishEmergencyHospitalRide() {
    final t = town;
    final v = _emergencyAmbulance;
    if (v != null && t != null) t.releaseTransportVehicle(v);
    _emergencyAmbulance = null;
    _emergencyAmbulanceLane = null;
    _emergencyAmbulanceAlong = 0;
    _emergencyRideArrived = false;
    _resetRide();
    final hero = player;
    if (hero != null) {
      hero.hidden = false;
      hero.moveInput = Vector2.zero();
    }
    onWorldEvent?.call('emergency.health');
  }

  /// Which step of a trip the player is in (idle when walking normally).
  RidePhase get ridePhase => _ridePhase;

  /// True while the player is inside or entering a passenger vehicle.
  bool get isRiding =>
      _ridePhase == RidePhase.boarding ||
      _ridePhase == RidePhase.booking ||
      _ridePhase == RidePhase.riding ||
      _ridePhase == RidePhase.exiting;

  /// True while the player is hailing a vehicle.
  bool get isHailing => _hailGestureTimer > 0 || _hailVisual > 0.05;

  /// True when a passenger vehicle is approaching and can be hailed now.
  bool get hailAvailable => _hailAvailable;

  /// True when the HAIL button can start a request.
  bool get canHail =>
      town != null &&
      !isInsideBuilding &&
      _ridePhase == RidePhase.idle &&
      _hailCooldown <= 0 &&
      _autoEnterBuildingId == null;

  /// Whether the HAIL button belongs on screen: only while a passenger
  /// vehicle is near enough to wave down (or the wave is in progress).
  bool get showHailButton =>
      town != null &&
      !isInsideBuilding &&
      !isRiding &&
      _ridePhase != RidePhase.booking &&
      (_hailAvailable || _ridePhase == RidePhase.hailing);

  /// Active offer while the booking sheet is open (null otherwise).
  RideOffer? get rideOffer =>
      _ridePhase == RidePhase.booking ? _rideOffer : null;

  /// True after the passenger asks the vehicle to stop early, until the
  /// ride ends.
  bool get stopRideRequested => _stopRequested;

  /// True when the STOP control can end the current ride early.
  bool get canStopRide =>
      _ridePhase == RidePhase.riding &&
      !_stopRequested &&
      _hailedVehicle != null &&
      !_hailedVehicle!.transportHolding;

  /// Computes the fare quote for [dest] with the given wallet [balance].
  RideQuote? quoteRideFor(RideDestination dest, int balance) {
    final offer = _rideOffer;
    if (offer == null) return null;
    return quoteRide(offer, dest, balance);
  }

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
    this.onThunder,
    int Function()? walletBalance,
    this.chargeFare,
    this.onRideOffer,
    this.onHailAvailable,
    this.onRideOfferClosed,
    this.onRideStateChanged,
    this.onRideEvent,
    this.onWorldEvent,
    Random? random,
    WeatherSystem? weather,
    this.canEnterLocation,
    this.locationBlockedMessage,
  }) : onSitDown = onSitDown ?? (() {}),
       onSleepInBed = onSleepInBed ?? (() {}),
       onUseAtm = onUseAtm ?? (() {}),
       onExertion = onExertion ?? ((_) {}),
       onVehicleCrash = onVehicleCrash ?? ((_) {}),
       walletBalance = walletBalance ?? (() => 0),
       random = random ?? Random(),
       weather =
           weather ??
           WeatherSystem(onChanged: onWeatherChanged, onThunder: onThunder);

  /// Called when lightning strikes during rain (haptic thunder cue).
  final void Function()? onThunder;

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

  /// True when rain cannot reach the player: inside a roofed building or
  /// riding in a vehicle. Open-air interiors (park, plaza, beach, fishing,
  /// amusement) still count as outdoors.
  bool get isShelteredFromRain =>
      isRiding ||
      (isInsideBuilding && !_openAirInteriors.contains(_interiorId));

  bool _playerUmbrella = false;
  double _umbrellaVisual = 0;
  bool _playerFlashlight = false;
  double _flashlightVisual = 0;
  double _flashlightUseSeconds = 0;
  double _fountainWalkSeconds = 0;

  /// Seconds the flashlight must stay on for each Town Life mission event.
  static const List<(double, String)> flashlightTimeEvents = [
    (5, 'flashlight.5s'),
    (15, 'flashlight.15s'),
    (30, 'flashlight.30s'),
    (60, 'flashlight.60s'),
  ];

  /// Seconds of walking near the fountain for each Town Life mission event.
  static const List<(double, String)> fountainWalkTimeEvents = [
    (10, 'fountain.walk_10s'),
    (20, 'fountain.walk_20s'),
    (30, 'fountain.walk_30s'),
    (60, 'fountain.walk_60s'),
  ];

  /// How close to the fountain a walk still counts as around it.
  static const double fountainWalkRadius = kFountainPlazaRadius + 100;

  /// True while the player has the umbrella open.
  bool get playerUmbrella => _playerUmbrella;

  /// True while the player's flashlight is on. It only works at night.
  bool get playerFlashlight => _playerFlashlight;

  /// The flashlight can only be switched on during the night period.
  bool get canUseFlashlight => dayPeriod == DayPeriod.night;

  /// Switches the player's flashlight on or off. Turning it on outside the
  /// night is ignored, so the light is never available by day.
  void setPlayerFlashlight(bool value) {
    final next = value && canUseFlashlight;
    if (_playerFlashlight == next) return;
    _playerFlashlight = next;
    _flashlightUseSeconds = 0;
    if (next) onWorldEvent?.call('flashlight.on');
  }

  /// Opens or closes the player's umbrella. The first-person view eases the
  /// canopy into the top of the screen. Opening it in the rain outdoors counts
  /// as a real action for the Mission Log.
  void setPlayerUmbrella(bool value) {
    if (_playerUmbrella == value) return;
    _playerUmbrella = value;
    if (value &&
        !isShelteredFromRain &&
        weather.kind == TownWeather.rain &&
        weather.fade > 0.2) {
      onWorldEvent?.call('umbrella.rain');
    }
  }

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

    final base = JoystickBase(radius: 64);
    final knob = JoystickKnob(radius: 28);
    final stick = JoystickComponent(
      knob: knob,
      background: base,
      // Generous side/bottom margin, symmetric with ActionButtons so the
      // left and right gutters match on portrait and landscape phones.
      // Keep top at 0: Flame places the joystick at the top when top is set.
      margin: const EdgeInsets.only(left: 24, bottom: 24),
    );
    base.stick = stick;
    knob.stick = stick;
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
    if (_emergencyLocked) return;
    if (canEnterLocation != null && !(canEnterLocation!(locationId))) {
      onMessage(
        locationBlockedMessage?.call(locationId) ??
            '$locationId is closed right now.',
      );
      return;
    }
    final hero = player;
    if (hero == null || !isLoaded || _interiorId == locationId) return;
    _autoEnterBuildingId = null;
    _autoEnterTime = 0;
    _entryIntentId = null;
    _entryIntentTime = 0;
    final layout = buildInterior(locationId, day: gameDay);
    // Townspeople who are inside this building right now carry over as
    // visitors, with their look, activity and identity intact.
    final visitors = _buildInteriorVisitors(town, layout);
    final interior = InteriorWorld(
      layout: layout,
      onNearestChanged: _handleNearest,
      visitors: visitors,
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
    _autoEnterBuildingId = null;
    _entryIntentId = null;
    _entryIntentTime = 0;
    _autoEnterCooldown = 0.7;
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

  /// Captures the player's world state for the automatic save: active scene,
  /// coordinates, heading, look tilt and view mode.
  Map<String, dynamic>? saveWorldState() {
    final hero = player;
    if (hero == null) return null;
    return WorldSaveState(
      interiorId: _interiorId,
      x: double.parse(hero.position.x.toStringAsFixed(2)),
      y: double.parse(hero.position.y.toStringAsFixed(2)),
      yaw: double.parse(
        (firstPerson ? viewYaw : hero.facingYaw).toStringAsFixed(4),
      ),
      pitch: double.parse(viewPitch.toStringAsFixed(4)),
      firstPerson: firstPerson,
    ).toJson();
  }

  /// Restores a saved world state after [onLoad] (Continue). Unlike
  /// [enterLocation], this bypasses opening-hours checks so a save made inside
  /// a building always resumes inside that same room.
  Future<void> restoreWorldState(WorldSaveState? saved) async {
    final hero = player;
    final townWorld = town;
    if (saved == null || hero == null || townWorld == null || !isLoaded) {
      return;
    }
    final interiorId = saved.interiorId;
    final yaw = saved.yaw != null && saved.yaw!.isFinite ? saved.yaw! : 0.0;
    final pitch = saved.pitch == null || !saved.pitch!.isFinite
        ? 0.0
        : saved.pitch!.clamp(-maxViewPitch, maxViewPitch).toDouble();
    _autoEnterBuildingId = null;
    _autoEnterTime = 0;
    _entryIntentId = null;
    _entryIntentTime = 0;
    try {
      if (interiorId != null) {
        final layout = buildInterior(interiorId, day: gameDay);
        final visitors = _buildInteriorVisitors(townWorld, layout);
        final interior = InteriorWorld(
          layout: layout,
          onNearestChanged: _handleNearest,
          visitors: visitors,
        );
        _interiorId = layout.id;
        _activeWorld = interior;
        miniMapScene.value = buildMiniMapScene(layout.id);
        world = interior;
        townWorld.playerPosition = null;
        final spawn = saved.hasPosition
            ? Vector2(saved.x!, saved.y!)
            : interior.entrySpawn;
        hero.position = spawn;
        hero.previousPosition.setFrom(spawn);
        hero.moveInput = Vector2.zero();
        _snapViewYaw(yaw);
        setViewPitch(pitch);
        await interior.add(hero);
        _applyCameraBounds(interior);
        _followPlayer(instant: true);
        _handleNearest(null);
        if (firstPerson != saved.firstPerson) {
          setFirstPerson(saved.firstPerson);
        }
        return;
      }
      final spawn = saved.hasPosition
          ? Vector2(saved.x!, saved.y!)
          : townWorld.doorSpawn('home');
      hero.position = spawn;
      hero.previousPosition.setFrom(spawn);
      hero.moveInput = Vector2.zero();
      _snapViewYaw(yaw);
      setViewPitch(pitch);
      _applyCameraBounds(townWorld);
      _followPlayer(instant: true);
      _handleNearest(null);
      if (firstPerson != saved.firstPerson) {
        setFirstPerson(saved.firstPerson);
      }
    } catch (_) {
      // Unknown building id or malformed save: fall back to the town
      // doorstep instead of leaving the session in a broken scene.
      _interiorId = null;
      _activeWorld = townWorld;
      miniMapScene.value = buildMiniMapScene(null);
      world = townWorld;
      final spawn = townWorld.doorSpawn('home');
      hero.position = spawn;
      hero.previousPosition.setFrom(spawn);
      hero.moveInput = Vector2.zero();
      _snapViewYaw(0);
      _applyCameraBounds(townWorld);
      _followPlayer(instant: true);
      _handleNearest(null);
    }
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
        side: attempted.x < minX ? WorldBorderSide.west : WorldBorderSide.east,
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

  // -------------------------------------------------------------------------
  // Automatic building entry
  // -------------------------------------------------------------------------

  /// Where the feet should walk by themselves right now, or null to use the
  /// joystick. Used for open-gate entry, boarding a bus and stepping off it.
  Vector2? _autoWalkGoal(PlayerComponent hero) {
    final t = town;
    if (t == null) return null;
    if (_ridePhase == RidePhase.boarding) {
      final v = _hailedVehicle;
      if (v == null) return hero.position.clone();
      // Walk to the planned kerb stop right away, even before the door
      // opens. Leaving the lane or the crossing lets the bus and the
      // traffic ahead of it reach the stop instead of waiting for us.
      return t.boardingPointFor(v, atAlong: v.transportStopAt);
    }
    if (_ridePhase == RidePhase.exiting) {
      return _exitStarted ? _exitGoal : hero.position.clone();
    }
    if (_ridePhase != RidePhase.idle) return null;
    final id = _autoEnterBuildingId;
    if (id != null) return t.buildingById(id)?.doorPosition;
    return null;
  }

  /// Watches for the player deliberately walking into an open doorway. The
  /// gate must be open, the feet must be in the door zone and the stick must
  /// push toward the door for a short moment, so simply standing near a
  /// building or walking past it never pulls the player inside.
  void _updateEntryIntent(PlayerComponent hero, TownWorld town, double dt) {
    if (_autoEnterBuildingId != null) return;
    if (_ridePhase != RidePhase.idle || _autoEnterCooldown > 0) {
      _entryIntentId = null;
      _entryIntentTime = 0;
      return;
    }
    String? candidate;
    if (hero.isMoving) {
      final dir = hero.moveInput.normalized();
      final feet = hero.feetRect;
      for (final b in town.buildings) {
        final gate = b.entranceGate;
        if (gate == null || !gate.allowsEntry || gate.openAmount < 0.55) {
          continue;
        }
        if (!feet.overlaps(b.touchRect)) continue;
        final toDoor = b.doorPosition - hero.position;
        final dist = toDoor.length;
        if (dist > 150) continue;
        if (dist > 0.01) {
          final dot = (dir.x * toDoor.x + dir.y * toDoor.y) / dist;
          if (dot < 0.45) continue;
        }
        candidate = b.location.id;
        break;
      }
    }
    if (candidate == null) {
      _entryIntentId = null;
      _entryIntentTime = 0;
      return;
    }
    if (_entryIntentId != candidate) {
      _entryIntentId = candidate;
      _entryIntentTime = 0;
    }
    _entryIntentTime += dt;
    if (_entryIntentTime < 0.16) return;
    final id = candidate;
    _entryIntentId = null;
    _entryIntentTime = 0;
    final allowed = canEnterLocation?.call(id) ?? true;
    if (!allowed) {
      if (_entryBlockedCooldown <= 0) {
        _entryBlockedCooldown = 2.5;
        onMessage(
          locationBlockedMessage?.call(id) ?? '$id is closed right now.',
        );
      }
      _autoEnterCooldown = 0.8;
      return;
    }
    _autoEnterBuildingId = id;
    _autoEnterTime = 0;
    hero.moveInput = Vector2.zero();
  }

  /// In first person, leaves a live-gate lot automatically once the player
  /// walks through the open exit gate. In top view those lots use the
  /// "Leave ..." button instead. Returns true on the frame the scene changes.
  bool _updateAutoGateExit(PlayerComponent hero, InteriorWorld room) {
    final layout = room.layout;
    if (!liveGateLotIds.contains(layout.id)) return false;
    if (!firstPerson) return false;
    if (_emergencyLocked) return false;
    final feet = hero.feetRect;
    final doorway = Rect.fromLTWH(
      layout.width / 2 - layout.doorWidth / 2,
      layout.height - InteriorWorld.wallThickness,
      layout.doorWidth,
      InteriorWorld.wallThickness,
    );
    if (!feet.overlaps(doorway)) return false;
    _autoEnterCooldown = 0.8;
    hero.moveInput = Vector2.zero();
    unawaited(exitLocation());
    return true;
  }

  /// Walks the player through an open gate into the doorway, then swaps to
  /// the interior scene. Returns true on the frame the scene changes.
  bool _updateAutoBuilding(PlayerComponent hero, TownWorld town, double dt) {
    final id = _autoEnterBuildingId;
    if (id == null) return false;
    final b = town.buildingById(id);
    if (b == null) {
      _autoEnterBuildingId = null;
      return false;
    }
    _autoEnterTime += dt;
    final gate = b.entranceGate;
    final dist = hero.position.distanceTo(b.doorPosition);
    if (dist < 36 || _autoEnterTime > 1.4) {
      if (gate != null && !gate.allowsEntry) {
        _autoEnterBuildingId = null;
        _autoEnterCooldown = 0.8;
        return false;
      }
      _autoEnterBuildingId = null;
      _autoEnterCooldown = 0.8;
      hero.moveInput = Vector2.zero();
      unawaited(enterLocation(id));
      return true;
    }
    // Pushed far from the door or the gate closed again: give control back.
    if (dist > 170 || (gate != null && gate.blocks)) {
      _autoEnterBuildingId = null;
      _autoEnterCooldown = 0.8;
    }
    return false;
  }

  // -------------------------------------------------------------------------
  // Public transportation: hail, booking, boarding, ride and exit
  // -------------------------------------------------------------------------

  /// Player tapped HAIL: raises a hand and checks for an approaching bus or
  /// van right away. When one is in range it starts braking for the kerb;
  /// the player climbs in and the destination sheet opens while seated.
  /// Only passenger vehicles respond; private cars ignore the gesture.
  void hailVehicle() {
    final t = town;
    final hero = player;
    if (t == null || hero == null || !isLoaded) return;
    if (_emergencyLocked) return;
    if (isInsideBuilding || _ridePhase != RidePhase.idle) return;
    if (_hailCooldown > 0 || _autoEnterBuildingId != null) return;
    // A lowering arm is still part of the last gesture: let it finish so two
    // hails can never overlap their animations.
    if (_hailVisual > 0.02) return;
    _ridePhase = RidePhase.hailing;
    _hailGestureTimer = 1.2;
    _rideStepTimer = 0;
    _rideWaitTimer = 0;
    if (!_respondToHail(t, hero.position)) {
      onMessage('You raise your hand to hail a ride.');
    }
  }

  /// An approaching passenger vehicle answers the signal: brake to a safe
  /// kerb stop, then the player climbs in and the ride sheet opens while
  /// seated. Returns false when no vehicle is close enough or it has no
  /// destinations.
  bool _respondToHail(TownWorld t, Vector2 from) {
    if (_hailedVehicle != null) return true;
    final v = t.beginHail(from);
    if (v == null) return false;
    final offer = t.buildRideOffer(v);
    if (offer == null) {
      t.releaseTransportVehicle(v);
      return false;
    }
    _hailedVehicle = v;
    _rideOffer = offer;
    _rideDestination = null;
    _rideStepTimer = 0;
    _rideWaitTimer = 0;
    _ridePhase = RidePhase.boarding;
    _hailGestureTimer = 0.7;
    // The door opens as soon as the vehicle is standing at the kerb stop.
    v.doorRequested = true;
    onRideEvent?.call('ride.hail');
    onMessage('${passengerVehicleName(v.kind)} is stopping for you.');
    return true;
  }

  /// Pays the fare once while seated inside and starts the trip right away.
  /// The fare is validated again here, so a wallet that changed since the
  /// sheet opened can never ride for free or go negative. Money is only
  /// taken after the player is inside, so a failed pickup never costs cash.
  RidePaymentResult confirmRide(String destinationId) {
    final offer = _rideOffer;
    final v = _hailedVehicle;
    final hero = player;
    if (_ridePhase != RidePhase.booking ||
        offer == null ||
        v == null ||
        hero == null ||
        !hero.hidden) {
      return const RidePaymentResult(
        ok: false,
        message: 'No ride is waiting right now.',
      );
    }
    RideDestination? dest;
    for (final d in offer.destinations) {
      if (d.id == destinationId) {
        dest = d;
        break;
      }
    }
    if (dest == null) {
      return const RidePaymentResult(
        ok: false,
        message: 'Choose a destination first.',
      );
    }
    if (!dest.reachable) {
      return RidePaymentResult(
        ok: false,
        message:
            '${dest.name} is not reachable right now. '
            '${dest.unavailableReason ?? 'No road connection.'}',
      );
    }
    final balance = walletBalance();
    final quote = quoteRide(offer, dest, balance);
    if (!quote.canAfford) {
      return RidePaymentResult(
        ok: false,
        message:
            'You need ₱${quote.shortfall} more for this trip. '
            'Your wallet has ₱$balance and the fare is ₱${quote.fare}.',
        fare: quote.fare,
        remaining: balance,
      );
    }
    final charge = chargeFare;
    if (charge != null && !charge(quote.fare)) {
      return RidePaymentResult(
        ok: false,
        message: 'Not enough money for the ₱${quote.fare} fare.',
        fare: quote.fare,
        remaining: walletBalance(),
      );
    }
    _rideDestination = dest;
    _ridePhase = RidePhase.riding;
    _stopRequested = false;
    _rideStepTimer = 0;
    _rideWaitTimer = 0;
    // Already seated: the trip starts on the same frame the fare is paid.
    v.doorRequested = false;
    v.transportHolding = false;
    v.transportActive = true;
    v.transportStopAt = dest.stopAlong;
    if (dest.route != null) {
      v.startTransportRoute(dest.route!);
    }
    _publishRideGuide(v, dest);
    _snapViewYaw(v.travelYaw);
    _resetRideLook();
    _followPlayer(instant: true);
    playerMapPosition.value = Vector2(v.position.x, v.position.y);
    playerMapHeading.value = v.travelYaw;
    onMessage('Riding the ${offer.vehicleName} to ${dest.name}.');
    onRideStateChanged?.call();
    return RidePaymentResult(
      ok: true,
      message: 'Fare paid: ₱${quote.fare}. Riding to ${dest.name}.',
      fare: quote.fare,
      remaining: walletBalance(),
    );
  }

  /// Passenger tapped STOP during a paid ride: the vehicle slows down and
  /// stops at the next safe roadside spot instead of driving all the way to
  /// the booked destination. The passenger then steps out there, and the
  /// vehicle resumes its normal route. The fare is not refunded.
  bool requestStopRide() {
    if (!canStopRide) return false;
    final v = _hailedVehicle;
    final t = town;
    if (v == null || t == null) return false;
    if (v.isRouted) {
      if (!v.requestRouteStop()) return false;
    } else {
      v
        ..transportStopAt = t.safeRideStopAhead(v)
        ..transportActive = true
        ..transportHolding = false;
    }
    _stopRequested = true;
    onMessage(
      'Stop requested. The ${passengerVehicleName(v.kind)} will stop at the '
      'next safe spot.',
    );
    onRideStateChanged?.call();
    return true;
  }

  /// Player closed the booking sheet before paying: step out at the kerb and
  /// let the waiting vehicle resume its route. Cancelling before boarding
  /// simply waves the vehicle on.
  void cancelRideOffer() {
    if (_ridePhase != RidePhase.booking && _ridePhase != RidePhase.boarding) {
      return;
    }
    final v = _hailedVehicle;
    final t = town;
    final hero = player;
    if (v != null) {
      if (t != null && hero != null && hero.hidden) {
        final kerb = t.boardingPointFor(v);
        hero.position.setFrom(kerb);
        hero.previousPosition.setFrom(kerb);
        hero.hidden = false;
        hero.moveInput = Vector2.zero();
        final toKerb = kerb - v.position;
        if (toKerb.length > 2) {
          _snapViewYaw(atan2(toKerb.x, -toKerb.y));
        }
        _followPlayer(instant: true);
        playerMapPosition.value = Vector2(kerb.x, kerb.y);
        playerMapHeading.value = firstPerson ? viewYaw : hero.facingYaw;
      }
      t?.releaseTransportVehicle(v);
    }
    _resetRide();
    _hailCooldown = 0.6;
  }

  /// Tells the UI when the HAIL button can light up (a bus or van is near).
  void _updateHailAvailability(PlayerComponent hero, TownWorld town) {
    final can =
        _ridePhase == RidePhase.idle &&
        _autoEnterBuildingId == null &&
        town.hasHailableVehicle(hero.position);
    if (can == _hailAvailable) return;
    _hailAvailable = can;
    onHailAvailable?.call(can);
  }

  /// Steps that happen on foot in town: hailing, waiting for the vehicle to
  /// stop, walking to the open door, and walking off at the destination.
  void _updateTransportOnFoot(PlayerComponent hero, TownWorld town, double dt) {
    switch (_ridePhase) {
      case RidePhase.hailing:
        if (_hailedVehicle == null && _respondToHail(town, hero.position)) {
          break;
        }
        if (_ridePhase == RidePhase.hailing && _hailGestureTimer <= 0) {
          _ridePhase = RidePhase.idle;
          _hailCooldown = 0.8;
          onMessage(
            'No passenger vehicle is approaching. '
            'Try again when a passenger vehicle comes near.',
          );
        }
        break;
      case RidePhase.booking:
        break;
      case RidePhase.boarding:
        final v = _hailedVehicle;
        if (v == null) {
          _resetRide();
          break;
        }
        // Wait beside the road until the vehicle stops at the kerb and its
        // passenger door has swung open.
        if (!v.transportHolding) {
          _rideWaitTimer += dt;
          if (_rideWaitTimer > 24.0) {
            town.releaseTransportVehicle(v);
            _resetRide();
            onMessage('The vehicle could not stop here.');
          }
          break;
        }
        if (v.doorOpen < 0.45) break;
        _rideStepTimer += dt;
        final goal = town.boardingPointFor(v, atAlong: v.transportStopAt);
        final arrived = hero.position.distanceTo(goal) < 18;
        if (arrived || _rideStepTimer > 3.2) {
          _enterVehicleAndBook(hero, town, v);
        }
        break;
      case RidePhase.exiting:
        final v = _hailedVehicle;
        if (!_exitStarted || v == null) break;
        _rideStepTimer += dt;
        final goal = _exitGoal;
        final arrived = goal != null && hero.position.distanceTo(goal) < 16;
        if (arrived || _rideStepTimer > 2.4) {
          _finishExit(hero, town);
        }
        break;
      case RidePhase.idle:
      case RidePhase.riding:
        break;
    }
  }

  /// Climbs into the stopped vehicle at the kerb and opens the destination
  /// sheet while seated inside. The vehicle waits at the stop, and no fare
  /// is taken until the player confirms a destination.
  void _enterVehicleAndBook(
    PlayerComponent hero,
    TownWorld town,
    VehicleComponent v,
  ) {
    final offer = _rideOffer;
    if (offer == null) {
      town.releaseTransportVehicle(v);
      _resetRide();
      return;
    }
    _ridePhase = RidePhase.booking;
    _rideStepTimer = 0;
    _rideWaitTimer = 0;
    hero.hidden = true;
    hero.moveInput = Vector2.zero();
    hero.position.setFrom(v.position);
    hero.previousPosition.setFrom(v.position);
    // Sit facing the way the vehicle travels, so the passenger seat looks
    // over the road ahead in both views from the first frame.
    _snapViewYaw(v.travelYaw);
    _resetRideLook();
    v.doorRequested = false;
    // The ride camera and the town map both follow the vehicle.
    _followPlayer(instant: true);
    playerMapPosition.value = Vector2(v.position.x, v.position.y);
    playerMapHeading.value = v.travelYaw;
    onMessage('You are inside the ${offer.vehicleName}. Choose a destination.');
    onRideOffer?.call();
  }

  /// Seated inside the vehicle: the hero rides with it and the camera skips
  /// foot collision. Also handles the door opening at the destination.
  void _updateRideSeated(PlayerComponent hero, TownWorld town, double dt) {
    final v = _hailedVehicle;
    if (v == null) {
      _resetRide();
      hero.hidden = false;
      return;
    }
    hero.moveInput = Vector2.zero();
    hero.position.setFrom(v.position);
    hero.previousPosition.setFrom(v.position);
    if (_ridePhase == RidePhase.booking || _ridePhase == RidePhase.idle) {
      return;
    }
    if (_ridePhase == RidePhase.riding) {
      _rideStepTimer += dt;
      if (_rideDestination != null &&
          v.transportHolding &&
          !v.transportActive) {
        // Emergency ride: hold at the Hospital stop and let the emergency
        // flow own the arrival instead of stepping out like a paid ride.
        if (_emergencyLocked) {
          _emergencyRideArrived = true;
          return;
        }
        _ridePhase = RidePhase.exiting;
        _rideStepTimer = 0;
        _exitStarted = false;
        _exitGoal = null;
        v.doorRequested = true;
        if (_stopRequested) {
          onMessage('The vehicle stopped. You can step out here.');
        } else {
          onMessage('You have arrived at ${_rideDestination!.name}.');
        }
        onRideStateChanged?.call();
      }
      return;
    }
    if (_ridePhase == RidePhase.exiting && !_exitStarted) {
      if (v.doorOpen >= 0.65) {
        final kerb = town.boardingPointFor(v);
        hero.position.setFrom(kerb);
        hero.previousPosition.setFrom(kerb);
        hero.hidden = false;
        final dest = _rideDestination;
        // An early stop ends right at the kerb; a normal arrival walks the
        // rest of the way to the building's roadside exit point.
        _exitGoal = _stopRequested
            ? kerb.clone()
            : (dest?.exitPoint ?? kerb).clone();
        // Face the way the player steps off, not down the road.
        final toExit = _exitGoal! - hero.position;
        if (toExit.length > 4) {
          _snapViewYaw(atan2(toExit.x, -toExit.y));
        }
        _exitStarted = true;
        _rideStepTimer = 0;
      }
    }
  }

  /// Finished walking off at the destination: hand control back and let the
  /// vehicle return to its normal route.
  void _finishExit(PlayerComponent hero, TownWorld town) {
    final v = _hailedVehicle;
    final dest = _rideDestination;
    // A paid ride that just ended counts as a real ride for the Mission Log.
    // The emergency hospital ride is not a paid ride and does not count.
    if (!_emergencyLocked && v != null && dest != null) {
      onRideEvent?.call('ride.finish');
      if (_stopRequested) {
        onRideEvent?.call('ride.stop_early');
      } else if (dest.id == kBillboardFountainId) {
        onRideEvent?.call('ride.fountain');
      }
      if (passengerCabinIsBus(v.kind)) {
        onRideEvent?.call('ride.bus');
      } else if (v.kind == VehicleKind.van) {
        onRideEvent?.call('ride.van');
      }
    }
    if (v != null) town.releaseTransportVehicle(v);
    _resetRide();
    hero.hidden = false;
    hero.moveInput = Vector2.zero();
    _hailCooldown = 0.6;
    // Tracking returns to the character's own feet as soon as the player
    // steps off the vehicle.
    playerMapPosition.value = Vector2(hero.position.x, hero.position.y);
    playerMapHeading.value = firstPerson ? viewYaw : hero.facingYaw;
  }

  void _publishRideGuide(VehicleComponent v, RideDestination dest) {
    final route = dest.route;
    final List<Vector2> points;
    if (route != null && route.path.length >= 2) {
      points = route.path;
    } else {
      final stop = v.transportStopAt ?? v.transitPos;
      final end = town?.vehicleLanePoint(v, stop) ?? v.position.clone();
      points = [v.position.clone(), end];
    }
    rideMapGuide.value = RideMapGuide(
      points: points,
      destinationName: dest.name,
    );
  }

  /// Clears any seated head turn when a ride starts or ends.
  void _resetRideLook() {
    _rideLookYaw = 0;
    _rideLookYawTarget = 0;
    _rideLookPitch = 0;
    _rideLookPitchTarget = 0;
  }

  void _resetRide() {
    _resetRideLook();
    rideMapGuide.value = null;
    _hailedVehicle = null;
    _rideOffer = null;
    _rideDestination = null;
    _rideStepTimer = 0;
    _rideWaitTimer = 0;
    _exitGoal = null;
    _exitStarted = false;
    final wasActive = _ridePhase != RidePhase.idle;
    _stopRequested = false;
    _ridePhase = RidePhase.idle;
    if (wasActive) onRideStateChanged?.call();
  }

  /// Snapshot for the first-person seated ride view (null while on foot).
  /// Covers the destination sheet (seated, booking), the trip itself and the
  /// moment before stepping out, so both views show the player inside during
  /// the whole selection and ride.
  RideViewData? _rideViewData() {
    final v = _hailedVehicle;
    final dest = _rideDestination;
    final hero = player;
    if (v == null) return null;
    final booking = _ridePhase == RidePhase.booking;
    final riding = _ridePhase == RidePhase.riding;
    final stillInside =
        _ridePhase == RidePhase.exiting && (hero?.hidden ?? false);
    if (!booking && !riding && !stillInside) return null;
    if (!booking && dest == null) return null;
    final isCross = v is CrossStreetVehicle;
    final lane = isCross
        ? crossLaneCenterX(v.streetLeft, v.dir)
        : laneCenterY(v.highwayTop, v.dir);
    return RideViewData(
      kind: v.kind,
      color: v.color,
      crossStreet: v.travelY.abs() > v.travelX.abs(),
      along: isCross ? v.position.y : v.position.x,
      laneCoord: lane,
      dir: v.dir,
      speed: v.speed,
      doorOpen: v.doorOpen,
      destinationName: _stopRequested ? 'Next stop' : (dest?.name ?? ''),
      vehicleName: passengerVehicleName(v.kind),
      cameraPoint: v.passengerSeatPoint,
      headingYaw: v.travelYaw,
      eyeHeight: v.passengerEyeHeight,
      booking: booking,
      vehicle: v,
    );
  }

  // -------------------------------------------------------------------------
  // Interior visitors (townspeople inside the building the player enters)
  // -------------------------------------------------------------------------

  /// Turns the town's current occupants of this building into interior NPCs
  /// with their own look and activity, placed at free floor spots.
  List<InteriorNpc> _buildInteriorVisitors(
    TownWorld? townWorld,
    InteriorLayout layout,
  ) {
    if (townWorld == null) return const [];
    final occupants = townWorld.occupantsOf(layout.id).take(4).toList();
    if (occupants.isEmpty) return const [];
    final spots = _visitorSpots(layout, occupants.length);
    const names = ['Mika', 'Ben', 'Tess', 'Jun', 'Aya', 'Lito', 'Nena', 'Kiko'];
    final out = <InteriorNpc>[];
    for (var i = 0; i < occupants.length && i < spots.length; i++) {
      final ped = occupants[i];
      final spot = spots[i];
      final activity = ped.insideActivity.isEmpty
          ? 'looking around'
          : ped.insideActivity;
      out.add(
        InteriorNpc(
          name: names[(ped.variant + i * 3) % names.length],
          x: spot.dx,
          y: spot.dy,
          facing: i.isEven ? 1 : -1,
          speed: 38,
          shirt: ped.shirt.toARGB32(),
          skin: ped.skin.toARGB32(),
          hair: ped.hair.toARGB32(),
          message: insideMessageFor(activity),
        ),
      );
    }
    return out;
  }

  /// Free floor spots inside [layout] for visiting townspeople, clear of
  /// furniture and the doorway.
  List<Offset> _visitorSpots(InteriorLayout layout, int count) {
    final spots = <Offset>[];
    final w = layout.width;
    final h = layout.height;
    for (var gy = 0; gy < 6 && spots.length < count; gy++) {
      for (var gx = 0; gx < 7 && spots.length < count; gx++) {
        final x = 120.0 + gx * ((w - 240) / 6);
        final y = 230.0 + gy * ((h - 380) / 5);
        if (y < 210 || y > h - 110) continue;
        var blocked = false;
        for (final p in layout.props) {
          if (x > p.x - 34 &&
              x < p.x + p.w + 34 &&
              y > p.y - 44 &&
              y < p.y + p.h + 26) {
            blocked = true;
            break;
          }
        }
        if (blocked) continue;
        if ((x - w / 2).abs() < 80 && y > h - 170) continue;
        spots.add(Offset(x, y));
      }
    }
    while (spots.length < count) {
      spots.add(Offset(w * (0.35 + 0.08 * spots.length), h * 0.45));
    }
    return spots;
  }

  void _detectVehicleCrash(PlayerComponent hero, TownWorld town) {
    if (_crashCooldown > 0) return;
    final hit = town.movingVehicleOverlapping(
      hero.feetRect,
      minSpeed: crashMinVehicleSpeed,
    );
    if (hit == null) return;
    _crashCooldown = crashCooldownSeconds;
    onWorldEvent?.call('crash.${vehicleMissionKey(hit.kind)}');
    onWorldEvent?.call('crash.any');
    onVehicleCrash(hit.kind);
  }

  /// Counts continuous seconds the flashlight stays on at night and reports
  /// each duration mission event once per on-session.
  void _trackFlashlightUse(double dt) {
    if (!_playerFlashlight || _emergencyLocked || isRiding) {
      _flashlightUseSeconds = 0;
      return;
    }
    final before = _flashlightUseSeconds;
    _flashlightUseSeconds += dt;
    for (final (seconds, event) in flashlightTimeEvents) {
      if (before < seconds && _flashlightUseSeconds >= seconds) {
        onWorldEvent?.call(event);
      }
    }
  }

  /// Counts continuous seconds walking near the Billboard Fountain and reports
  /// each walk-duration mission event once per walk.
  void _trackFountainWalk(PlayerComponent hero, LifeWorld world, double dt) {
    final moved = (hero.position - hero.previousPosition).length > 0.001;
    if (world is! TownWorld || !hero.isMoving || !moved) {
      _fountainWalkSeconds = 0;
      return;
    }
    final dx = hero.position.x - kFountainX;
    final dy = hero.position.y - kFountainY;
    if (dx * dx + dy * dy > fountainWalkRadius * fountainWalkRadius) {
      _fountainWalkSeconds = 0;
      return;
    }
    final before = _fountainWalkSeconds;
    _fountainWalkSeconds += dt;
    for (final (seconds, event) in fountainWalkTimeEvents) {
      if (before < seconds && _fountainWalkSeconds >= seconds) {
        onWorldEvent?.call(event);
      }
    }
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
    final umbrellaTarget = _playerUmbrella ? 1.0 : 0.0;
    _umbrellaVisual +=
        (umbrellaTarget - _umbrellaVisual) * (dt * 6).clamp(0.0, 1.0);
    if ((_umbrellaVisual - umbrellaTarget).abs() < 0.01) {
      _umbrellaVisual = umbrellaTarget;
    }
    // Top-down view: show the same open umbrella over the player outdoors or
    // in open-air places, and hide it inside roofed buildings or on a ride.
    final showTopUmbrella =
        !isRiding &&
        !_emergencyLocked &&
        !(isInsideBuilding && !_openAirInteriors.contains(_interiorId));
    player?.umbrella = showTopUmbrella ? _umbrellaVisual : 0;
    // Player flashlight eases on and off, and shows in both views.
    final flashlightTarget = _playerFlashlight ? 1.0 : 0.0;
    _flashlightVisual +=
        (flashlightTarget - _flashlightVisual) * (dt * 8).clamp(0.0, 1.0);
    if ((_flashlightVisual - flashlightTarget).abs() < 0.01) {
      _flashlightVisual = flashlightTarget;
    }
    player?.flashlight = !_emergencyLocked && !isRiding ? _flashlightVisual : 0;
    // Night state for townspeople and people inside the room, so a share of
    // them switch their own flashlights on.
    final nightNow = dayPeriod == DayPeriod.night;
    town?.setNight(nightNow);
    if (_activeWorld is InteriorWorld) {
      (_activeWorld! as InteriorWorld).setNight(nightNow);
    }

    // 0-health emergency: let the body sink slowly to the ground while the
    // cutscene owns the player. The same progress lowers the first-person
    // camera, so both views show the same collapse.
    if (_emergencyLocked && _ridePhase != RidePhase.riding) {
      if (_emergencyStandingUp) {
        _emergencyStandElapsed += dt;
        final t = (_emergencyStandElapsed / _emergencyStandDuration)
            .clamp(0.0, 1.0)
            .toDouble();
        _emergencyCollapseRaw = 1.0 - Curves.easeInOutCubic.transform(t);
        if (t >= 1.0) _emergencyStandingUp = false;
      } else {
        _emergencyCollapseRaw = min(
          1.0,
          _emergencyCollapseRaw + dt / _emergencyCollapseDuration,
        );
      }
      _emergencyCollapse = Curves.easeInOutCubic.transform(
        _emergencyCollapseRaw,
      );
      final hero = player;
      if (hero != null) {
        hero.collapse = _emergencyCollapse;
        hero.hail = 0;
        hero.moveInput = Vector2.zero();
      }
    }
    // Pass the weather to the town: townspeople open umbrellas in rain.
    town?.setWeather(weather.kind, weather.fade);
    // While the player is inside a building the town is not mounted, so drive
    // it here. Traffic, walkers and gates stay live outside the doorway view.
    if (isInsideBuilding) {
      final townWorld = town;
      final locationId = _interiorId;
      if (townWorld != null && locationId != null) {
        final door = townWorld.buildingById(locationId)?.doorPosition;
        townWorld.updateWhileAway(dt, playerPosition: door);
      }
    }

    // Short state timers for auto-entry and public transport.
    if (_autoEnterCooldown > 0) {
      _autoEnterCooldown = max(0, _autoEnterCooldown - dt);
    }
    if (_entryBlockedCooldown > 0) {
      _entryBlockedCooldown = max(0, _entryBlockedCooldown - dt);
    }
    if (_hailCooldown > 0) _hailCooldown = max(0, _hailCooldown - dt);
    if (_hailGestureTimer > 0) {
      _hailGestureTimer = max(0, _hailGestureTimer - dt);
    }
    final hailTarget = _hailGestureTimer > 0 ? 1.0 : 0.0;
    _hailVisual += (hailTarget - _hailVisual) * (dt * 8).clamp(0.0, 1.0);
    if ((_hailVisual - hailTarget).abs() < 0.01) _hailVisual = hailTarget;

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
      // Seated head turn inside a passenger vehicle eases the same way.
      final rideYawDiff = _rideLookYawTarget - _rideLookYaw;
      if (rideYawDiff.abs() < 0.0002) {
        _rideLookYaw = _rideLookYawTarget;
      } else {
        _rideLookYaw += rideYawDiff * (1 - pow(0.5, dt * 14)).toDouble();
      }
      final ridePitchDiff = _rideLookPitchTarget - _rideLookPitch;
      if (ridePitchDiff.abs() < 0.0002) {
        _rideLookPitch = _rideLookPitchTarget;
      } else {
        _rideLookPitch += ridePitchDiff * (1 - pow(0.5, dt * 14)).toDouble();
      }
    }

    // Feed this frame's joystick input to the player before it moves. In
    // first-person view the stick moves relative to where the player looks:
    // push up to walk forward, left and right to sidestep. While walking
    // automatically (through an open gate, to the bus door, off at a stop)
    // the feet steer themselves along the same walk controller.
    final hero = player;
    final stick = joystick;
    if (hero != null) {
      hero.hail = _emergencyLocked ? 0 : _hailVisual;
      if (hero.hidden || _emergencyLocked) {
        hero.moveInput = Vector2.zero();
      } else {
        final autoGoal = _autoWalkGoal(hero);
        if (autoGoal != null) {
          final to = autoGoal - hero.position;
          hero.moveInput = to.length > 4
              ? to.normalized() * 0.6
              : Vector2.zero();
        } else if (stick != null) {
          final raw = stick.relativeDelta;
          if (firstPerson) {
            final c = cos(viewYaw);
            final s = sin(viewYaw);
            hero.moveInput = Vector2(
              raw.x * c - raw.y * s,
              raw.x * s + raw.y * c,
            );
          } else {
            hero.moveInput = raw;
          }
        }
      }
    }

    super.update(dt);

    _trackFlashlightUse(dt);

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

    // Emergency cutscene: keep the town alive but do not let the player walk,
    // enter doors, hail vehicles or take crash damage.
    if (_emergencyLocked) {
      if (world is TownWorld) {
        // A seated passenger is inside a vehicle, so traffic must not treat
        // them as a person standing on the road.
        world.playerPosition = hero.hidden ? null : hero.position;
        world.updateEntranceGates(dt, hero.position);
        // Seated in the emergency ambulance: the hero rides with it, and the
        // map keeps tracking the vehicle all the way to the Hospital stop.
        final v = _hailedVehicle;
        if (v != null && _ridePhase == RidePhase.riding) {
          _updateRideSeated(hero, world, dt);
          playerMapPosition.value = Vector2(v.position.x, v.position.y);
          if ((v.travelYaw - playerMapHeading.value).abs() > 0.002) {
            playerMapHeading.value = v.travelYaw;
          }
          _updateCamera(dt);
          _clampCamera();
          return;
        }
      } else if (world is InteriorWorld) {
        world.playerPosition = hero.position;
      }
      // The world update is skipped while the player is locked, so drive
      // the in-world helper here: they walk to the player and sit beside
      // them before the help captions start.
      _helper?.update(dt);
      _updateCamera(dt);
      _clampCamera();
      return;
    }
    final leavingHelper = _helper;
    if (leavingHelper != null && leavingHelper.isFinishedLeaving) {
      _helper = null;
    }

    // Seated on a ride: the hero follows the vehicle. Keep the town feed
    // (gates, hail readiness) running but skip foot collision, crashes and
    // energy drain while inside the bus.
    if (world is TownWorld &&
        _hailedVehicle != null &&
        (hero.hidden || _ridePhase == RidePhase.riding)) {
      _updateRideSeated(hero, world, dt);
      // A seated passenger is inside a vehicle, so traffic must not treat
      // them as a person standing on the road.
      world.playerPosition = hero.hidden ? null : hero.position;
      world.updateEntranceGates(dt, hero.position);
      _updateHailAvailability(hero, world);
      // While seated inside, the vehicle is the player's effective position
      // and heading on both the minimap and the full map. Only after the
      // player steps out does tracking return to the character.
      final v = _hailedVehicle;
      final inside =
          v != null && (hero.hidden || _ridePhase == RidePhase.riding);
      final mapPos = inside ? v.position : hero.position;
      playerMapPosition.value = Vector2(mapPos.x, mapPos.y);
      final heading = inside
          ? v.travelYaw
          : (firstPerson ? viewYaw : hero.facingYaw);
      if ((heading - playerMapHeading.value).abs() > 0.002) {
        playerMapHeading.value = heading;
      }
      _updateCamera(dt);
      _clampCamera();
      return;
    }

    // Walking / running drains energy. Exertion follows the joystick input,
    // so an idle stick never spends energy, and switching gait keeps whatever
    // fraction already accrued.
    _trackExertion(hero, dt);
    _trackFountainWalk(hero, world, dt);

    // Traffic is solid, so the hero can no longer walk through a car or a
    // bicycle. A moving vehicle that reaches the feet also hurts: report it
    // before the collision resolver pushes the player clear. While boarding
    // or leaving a stopped bus, its body must not count as a crash.
    if (world is TownWorld &&
        _ridePhase != RidePhase.boarding &&
        _ridePhase != RidePhase.exiting) {
      _detectVehicleCrash(hero, world);
    }

    // Report the position and facing for the minimap (no rebuild while
    // standing still).
    playerMapPosition.value = Vector2(hero.position.x, hero.position.y);
    final heading = firstPerson ? viewYaw : hero.facingYaw;
    if ((heading - playerMapHeading.value).abs() > 0.002) {
      playerMapHeading.value = heading;
    }

    // Feed the town's traffic: cars halt when the player is on a zebra.
    // Feed interiors too: furniture depth-sorts against the player.
    if (world is TownWorld) {
      final t = world;
      t.playerPosition = hero.position;
      // Entrance gates open as the player walks up to them; run before the
      // collision pass so the leaves clear in the same frame.
      t.updateEntranceGates(dt, hero.position);
      _updateHailAvailability(hero, t);
      // Enter a building automatically once the player deliberately walks
      // into its open doorway (no popup tap needed).
      _updateEntryIntent(hero, t, dt);
      if (_updateAutoBuilding(hero, t, dt)) return;
      _updateTransportOnFoot(hero, t, dt);
    } else if (world is InteriorWorld) {
      world.playerPosition = hero.position;
      // Closed buildings exit through the interaction button ("Leave ...")
      // that sits above RUN and PHONE. Walking into the closed door does
      // nothing. In first person the live-gate lots have an open gate, so
      // walking through it leaves automatically; in top view they show the
      // "Leave ..." button instead.
      if (_updateAutoGateExit(hero, world)) return;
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
      // In first person the live-gate lots exit automatically through the
      // open gate, so their doorway offers no "Leave ..." button. Top view
      // keeps the button.
      if (firstPerson &&
          world is InteriorWorld &&
          liveGateLotIds.contains(world.layout.id) &&
          target is ExitDoor) {
        continue;
      }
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
    if (period != DayPeriod.night) {
      _playerFlashlight = false;
      _flashlightUseSeconds = 0;
    }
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
    final riding = _rideViewData() != null;
    if (_emergencyLocked && !riding) return;
    // First-person: the finger turns the view the same way it moves, like
    // the usual touch look. Drag left to look left (yaw falls), drag right
    // to look right (yaw rises); drag up to look up at the sky and drag
    // down to look down toward the ground.
    if (firstPerson) {
      // Seated in a passenger vehicle: drag turns the passenger's head
      // inside the cabin, relative to the direction of travel. They can
      // look out either side or turn all the way around to the rear window.
      // This uses its own look state, so the on-foot view is untouched.
      if (riding) {
        _rideLookYawTarget += screenDelta.dx * 0.006;
        _rideLookPitchTarget = (_rideLookPitchTarget + screenDelta.dy * 0.0045)
            .clamp(-maxRidePitchUp, maxRidePitchDown)
            .toDouble();
        return;
      }
      _yawTarget += screenDelta.dx * 0.006;
      _pitchTarget = (_pitchTarget + screenDelta.dy * 0.0045)
          .clamp(-maxViewPitch, maxViewPitch)
          .toDouble();
      return;
    }
    // In top-down view both maps stay locked to the vehicle during a ride.
    if (riding) return;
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

  /// Erases a soft cone of night darkening in front of the player in the top
  /// view, so the flashlight lights the ground and buildings ahead of the
  /// player, like a real torch beam in a dark town.
  void _paintTopViewFlashlightCutout(
    Canvas canvas,
    Size size,
    Vector2 playerPos,
    double facingYaw,
    double amount,
  ) {
    final zoom = camera.viewfinder.zoom;
    final cam = camera.viewfinder.position;
    final origin = Offset(
      size.width / 2 + (playerPos.x - cam.x) * zoom,
      size.height / 2 + (playerPos.y - cam.y) * zoom,
    );
    final length = min(size.width, size.height) * 0.72 * (0.9 + 0.1 * amount);
    // Beam direction in screen space. yaw 0 = up, +pi/2 = right.
    final beamAngle = facingYaw - pi / 2;
    const halfAngle = 0.52;
    final path = Path()
      ..moveTo(origin.dx, origin.dy)
      ..arcTo(
        Rect.fromCircle(center: origin, radius: length),
        beamAngle - halfAngle,
        halfAngle * 2,
        false,
      )
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..blendMode = BlendMode.dstOut
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          max(4.0, length * 0.07),
        )
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: amount),
            Colors.white.withValues(alpha: 0.92 * amount),
            Colors.white.withValues(alpha: 0.45 * amount),
            Colors.white.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.38, 0.72, 1.0],
        ).createShader(Rect.fromCircle(center: origin, radius: length)),
    );
  }

  @override
  void render(Canvas canvas) {
    final hero = player;
    final world = _activeWorld;
    final ride = world is TownWorld && !isInsideBuilding
        ? _rideViewData()
        : null;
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
      // On a ride the eye sits at the passenger seat inside the vehicle, so
      // the camera moves with the vehicle and never clips the cabin.
      final eye = ride != null
          ? ride.cameraPoint.clone()
          : _firstPersonView.eyePosition(
              hero.position,
              town: world is TownWorld ? town : null,
              interior: world is InteriorWorld ? world : null,
            );
      viewPos = eye;
      // On a ride the camera looks from the seat along the vehicle heading
      // plus the passenger's head turn, so dragging can look around inside.
      final lookYaw = ride != null ? ride.headingYaw + _rideLookYaw : viewYaw;
      final lookPitch = ride != null ? _rideLookPitch : viewPitch;
      _firstPersonView.render(
        canvas,
        screen: Size(canvasSize.x, canvasSize.y),
        player: eye,
        yaw: lookYaw,
        pitch: lookPitch,
        time: _elapsed,
        period: dayPeriod,
        weather: weather.kind,
        zoom: zoom,
        hail: ride == null && world is TownWorld ? _hailVisual : 0,
        umbrella: ride != null
            ? 0
            : (world is InteriorWorld &&
                  !_openAirInteriors.contains(world.layout.id))
            ? 0
            : _umbrellaVisual,
        ride: ride,
        town: town,
        interior: world is InteriorWorld ? world : null,
        helper: _helper,
        collapse: _emergencyLocked && ride == null ? _emergencyCollapse : 0.0,
      );
      if (!_emergencyLocked) {
        camera.viewport.renderTree(canvas);
      }
    } else {
      super.render(canvas);
    }
    final nightSize = Size(canvasSize.x, canvasSize.y);
    final flash =
        (hero != null && _flashlightVisual > 0.01 && !_emergencyLocked)
        ? _flashlightVisual
        : 0.0;
    if (nightAlpha > 0.01) {
      if (flash <= 0.01) {
        canvas.drawRect(
          Rect.fromLTWH(0, 0, nightSize.width, nightSize.height),
          Paint()..color = dayNightTint.withValues(alpha: nightAlpha),
        );
      } else {
        // Night darkening layer with the flashlight pool cut out, so the
        // real scene stays bright near the player and dark farther away.
        final full = Rect.fromLTWH(0, 0, nightSize.width, nightSize.height);
        canvas.saveLayer(full, Paint());
        canvas.drawRect(
          full,
          Paint()..color = dayNightTint.withValues(alpha: nightAlpha),
        );
        if (firstPerson) {
          _firstPersonView.paintFlashlightCutout(canvas, nightSize, flash);
        } else {
          _paintTopViewFlashlightCutout(
            canvas,
            nightSize,
            hero!.position,
            hero.facingYaw,
            flash,
          );
        }
        canvas.restore();
      }
    }
    // The player's hand torch shows on top of the night darkening.
    if (firstPerson && hero != null && flash > 0.01) {
      _firstPersonView.paintFlashlightOverlay(canvas, nightSize, flash);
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
        final camPos = viewPos ?? hero.position;
        final weatherYaw = ride != null
            ? ride.headingYaw + _rideLookYaw
            : viewYaw;
        final weatherPitch = ride != null ? _rideLookPitch : viewPitch;
        view = WeatherView(
          firstPerson: true,
          yaw: weatherYaw,
          pitch: weatherPitch,
          focal: focal,
          cx: size.width / 2,
          cy: size.height / 2,
          camX: camPos.x,
          camY: camPos.y,
        );
      } else if (hero != null) {
        // Top-down map: pass the map camera so spring petals stay fixed to
        // the town ground instead of sliding along with the screen.
        view = WeatherView(
          topDown: true,
          camX: camera.viewfinder.position.x,
          camY: camera.viewfinder.position.y,
          topDownZoom: camera.viewfinder.zoom,
        );
      }
      weather.paint(canvas, size, _elapsed, view: view);
    }
  }
}
