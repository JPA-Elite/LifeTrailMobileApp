import 'dart:math' as math;
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../../models/outfit.dart';
import '../world/feet_collision.dart';
import '../world/umbrella.dart';
import 'stick_figure.dart';

/// The player: a chibi cartoon character with a walk / run cycle.
class PlayerComponent extends PositionComponent {
  Vector2 moveInput = Vector2.zero();
  bool running = false;

  /// Hail pose amount (0..1): the front arm lifts high to signal a passing
  /// passenger vehicle. Driven by LifeGame while the player is hailing.
  double hail = 0;

  /// Open umbrella amount (0..1) shown over the player in the top view.
  double umbrella = 0;

  /// Same navy two-tone umbrella the first-person view shows overhead.
  static const UmbrellaDesign playerUmbrella = UmbrellaDesign(
    style: UmbrellaStyle.twoTone,
    color: Color(0xFF2E4A7D),
    accent: Color(0xFF9CC3E6),
    shaft: Color(0xFF2A2F3A),
  );

  /// True while the player is inside a vehicle (or otherwise should not be
  /// drawn in the current scene, e.g. seated on a ride).
  bool hidden = false;
  final double walkSpeed = 220;
  final double runSpeed = 330;

  static const double kWidth = 37;
  static const double kHeight = 82;

  /// Render above the scene. Without this the player is drawn *before* a
  /// freshly loaded room's floor and walls (they are added later), which made
  /// the stickman vanish whenever a building was entered.
  static const int renderPriority = 100;

  /// Position at the start of the current frame, used to resolve collisions
  /// without snapping or shaking.
  final Vector2 previousPosition = Vector2.zero();

  /// +1 faces right, -1 faces left.
  double _facing = 1;

  /// Last movement direction in the top-down plane, for the map arrow.
  double _dirX = 1;
  double _dirY = 0;

  /// Walk cycle phase, in radians.
  double _phase = 0;

  /// Idle breathing phase.
  double _idle = 0;

  /// How much of the walk pose to apply: 0 = standing, 1 = full stride.
  double _stride = 0;

  /// Indexes into [OutfitCatalog] for the current tee and shorts.
  int _shirtIndex = 0;
  int _shortsIndex = 0;

  /// Applies the wardrobe choice. Cheap no-op when nothing changed, so
  /// GameScreen can call this from every build.
  void setOutfit(int shirtIndex, int shortsIndex) {
    final nextShirt = OutfitCatalog.clampShirt(shirtIndex);
    final nextShorts = OutfitCatalog.clampShorts(shortsIndex);
    if (nextShirt == _shirtIndex && nextShorts == _shortsIndex) return;
    _shirtIndex = nextShirt;
    _shortsIndex = nextShorts;
  }

  PlayerComponent({required Vector2 spawn})
    : super(
        position: spawn,
        size: Vector2(kWidth, kHeight),
        anchor: Anchor.bottomCenter,
        priority: renderPriority,
      ) {
    previousPosition.setFrom(spawn);
  }

  double get speed => running ? runSpeed : walkSpeed;

  /// Stick deflection below this is thumb rest / sensor noise, not intent:
  /// without a deadband, a resting thumb sends full-speed micro-steps that
  /// shake the camera (and flicker the walk pose) whenever a trigger
  /// button is up. Above the band, speed ramps proportionally so light
  /// touches creep instead of lurching; full tilt is unchanged.
  static const double stickDeadband = 0.15;

  bool get isMoving => moveInput.length > stickDeadband;

  /// Walk-cycle amount (0 standing .. 1 full stride) and cycle phase, used
  /// by the first-person arm viewmodel so it bobs in step with the body.
  double get strideAmount => _stride;
  double get walkPhase => _phase;

  /// Facing angle for the map arrow: 0 = north/up, +pi/2 = east/right.
  double get facingYaw => math.atan2(_dirX, -_dirY);

  /// Small box around the feet: what collides with the world and interacts.
  ///
  /// Shares [FeetBody] with `resolveFeetCollision`, so the box used to detect
  /// touch (benches, doors, furniture) is exactly the box the world blocks
  /// with. They used to differ by 18px vertically, which left a gap no
  /// interact zone could ever reach — the bench "Sit" button never appeared.
  static const FeetBody feetBody = FeetBody();

  Rect get feetRect => feetBody.rectAt(position);

  @override
  void update(double dt) {
    previousPosition.setFrom(position);

    if (isMoving) {
      final direction = moveInput.normalized();
      _dirX = direction.x;
      _dirY = direction.y;
      final strength =
          ((moveInput.length - stickDeadband) / (1.0 - stickDeadband)).clamp(
            0.0,
            1.0,
          );
      position += direction * speed * strength * dt;
      if (direction.x.abs() > 0.15) {
        _facing = direction.x >= 0 ? 1 : -1;
      }
      // Faster cadence while running.
      _phase += dt * (running ? 13.5 : 9.0);
    }

    final target = isMoving ? 1.0 : 0.0;
    _stride += (target - _stride) * math.min(1.0, dt * 12);
    _idle += dt * 2.2;

    super.update(dt);
  }

  /// Key-art jacket color: the player always wears the blue jacket from
  /// the cover, over a hoodie colored by the chosen top.
  static const Color jacketColor = kPlayerJacketColor;

  /// Cream hoodie tone derived from the chosen top.
  Color get hoodieColor {
    final tee = OutfitCatalog.shirtAt(_shirtIndex);
    return tee.pattern == OutfitPattern.solid
        ? Color.lerp(tee.accent, Colors.white, 0.55)!
        : Color.lerp(tee.primary, Colors.white, 0.7)!;
  }

  @override
  void render(Canvas canvas) {
    if (hidden) return;
    final tee = OutfitCatalog.shirtAt(_shirtIndex);
    final bottoms = OutfitCatalog.shortsAt(_shortsIndex);
    // Solid starter top (Coral Classic) shows its cream trim as a white
    // hoodie, matching the cover art; patterned tops tint the hoodie.
    final hoodie = hoodieColor;
    drawStickFigure(
      canvas,
      width: size.x,
      height: size.y,
      phase: _phase,
      stride: _stride,
      facing: _facing,
      idle: _idle,
      running: running,
      hail: hail,
      umbrella: umbrella,
      shirt: tee.primary,
      shirtAccent: tee.accent,
      shirtPattern: tee.pattern,
      shorts: bottoms.primary,
      shortsAccent: bottoms.accent,
      shortsPattern: bottoms.pattern,
      jacket: jacketColor,
      hoodie: hoodie,
      backpack: true,
    );
    if (umbrella > 0.02) {
      paintUmbrella(
        canvas,
        width: size.x,
        height: size.y,
        design: playerUmbrella,
        open: umbrella,
        sway: math.sin(_idle * 1.3) * 0.25,
      );
    }
  }
}
