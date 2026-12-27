import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifetrail/game/life_game.dart';
import 'package:lifetrail/game/world/interactable.dart';
import 'package:lifetrail/game/world/interior_world.dart';

/// Regression test: big home furniture must trigger from any side you can
/// stand on. Previously the 150px center-distance cap meant the bed bottom,
/// the kitchen, and the TV could never trigger at all.
void main() {
  testWidgets('home furniture triggers from every side', (tester) async {
    Interactable? nearest;
    final game = LifeGame(
      onNearestChanged: (n) => nearest = n,
      onEnterLocation: (_) {},
      onOpenLocationMenu: (_) {},
      onLeftLocation: (_) {},
      onTalkTo: (_) {},
      onMessage: (_) {},
      random: Random(7),
    );

    await tester.pumpWidget(GameWidget(game: game));
    for (var i = 0; i < 30 && !game.isReady; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(game.isReady, isTrue);

    await game.enterLocation('home');
    await tester.pump(const Duration(milliseconds: 16));
    expect(game.isInsideBuilding, isTrue);

    void stand(double x, double y) {
      game.player!.position.setValues(x, y);
      game.player!.previousPosition.setValues(x, y);
      // Two ticks: the first feeds the fresh position to the room, the
      // second depth-sorts on it.
      game.update(1 / 60);
      game.update(1 / 60);
    }

    InteriorPropBlock blockOf(String label) => (game.activeWorld! as InteriorWorld)
        .children
        .whereType<InteriorPropBlock>()
        .firstWhere((b) => b.prop.label == label);

    // South of the bed (bottom surface), clear of the wardrobe.
    stand(320, 415);
    expect(nearest?.interactLabel, 'Sleep in bed');
    // South of the bed: player in front, drawn over it.
    expect(blockOf('BED').priority, lessThan(game.player!.priority));

    // West of the kitchen (left surface).
    stand(1250, 330);
    expect(nearest?.interactLabel, 'Open Home menu');

    // East of the TV console (screen side, clear of the exit door and sofa).
    stand(130, 790);
    expect(nearest?.interactLabel, 'Turn on the TV');

    // North of the TV: player behind it, drawn under it (no more
    // sinking INTO the furniture).
    stand(130, 650);
    expect(blockOf('TV').priority, greaterThan(game.player!.priority));
  });

  testWidgets('player can walk from the door to every home furniture', (
    tester,
  ) async {
    Interactable? nearest;
    final game = LifeGame(
      onNearestChanged: (n) => nearest = n,
      onEnterLocation: (_) {},
      onOpenLocationMenu: (_) {},
      onLeftLocation: (_) {},
      onTalkTo: (_) {},
      onMessage: (_) {},
      random: Random(7),
    );

    await tester.pumpWidget(GameWidget(game: game));
    for (var i = 0; i < 30 && !game.isReady; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(game.isReady, isTrue);

    await game.enterLocation('home');
    await tester.pump(const Duration(milliseconds: 16));
    // Drive the hero directly instead of through the touch joystick.
    game.joystick = null;
    final hero = game.player!;
    final spawn = hero.position.clone();

    void reset() {
      hero.position.setFrom(spawn);
      hero.previousPosition.setFrom(spawn);
      hero.moveInput = Vector2.zero();
      game.update(1 / 60);
    }

    void walkTo(double x, double y) {
      for (var i = 0; i < 1200; i++) {
        final dx = x - hero.position.x;
        final dy = y - hero.position.y;
        final d = sqrt(dx * dx + dy * dy);
        if (d <= 2) break;
        hero.moveInput = Vector2(dx / d, dy / d);
        game.update(1 / 60);
      }
      hero.moveInput = Vector2.zero();
      final dx = x - hero.position.x;
      final dy = y - hero.position.y;
      expect(
        sqrt(dx * dx + dy * dy),
        lessThan(3),
        reason: 'the player should reach ($x, $y) without getting stuck',
      );
    }

    // Clear routes from the front door to every piece of furniture; the
    // last waypoint is an interaction spot inside its touch halo.
    const routes = <String, List<List<double>>>{
      'Look out the window': [
        [800, 220],
      ],
      'Sleep in bed': [
        [800, 415],
        [320, 415],
      ],
      'Open the closet': [
        [800, 415],
        [500, 415],
        [230, 415],
        [230, 500],
      ],
      'Open Home menu': [
        [1250, 904],
        [1250, 330],
      ],
      'Look at the table': [
        [1425, 948],
        [1425, 920],
      ],
      'Turn on the TV': [
        [800, 948],
        [130, 948],
        [130, 790],
      ],
      'Sit on the sofa': [
        [670, 800],
      ],
    };

    for (final entry in routes.entries) {
      reset();
      for (final point in entry.value) {
        walkTo(point[0], point[1]);
      }
      game.update(1 / 60);
      expect(
        nearest?.interactLabel,
        entry.key,
        reason: 'standing at the ${entry.key} spot must trigger it',
      );
    }
  });
}
