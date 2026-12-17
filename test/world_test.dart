import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:mithu_dash/game/world.dart';

GameWorld newWorld([int seed = 1]) {
  final w = GameWorld(random: math.Random(seed));
  w.resize(1600, 760);
  return w;
}

void step(GameWorld w, double seconds) {
  const dt = 1 / 60;
  for (var t = 0.0; t < seconds; t += dt) {
    w.update(dt);
  }
}

void main() {
  test('jump goes up about 155 units and lands again', () {
    final w = newWorld()..start();
    w.jump();
    var highest = 0.0;
    for (var i = 0; i < 120; i++) {
      w.update(1 / 60);
      highest = math.min(highest, w.runner.y);
      w.obstacles.clear();
    }
    expect(-highest, closeTo(155, 12));
    expect(w.runner.inAir, isFalse);
  });

  test('only one extra jump in the air', () {
    final w = newWorld()..start();
    w.jump();
    w.update(1 / 60);
    w.jump();
    expect(w.runner.jumps, 2);
    final vy = w.runner.vy;
    w.jump();
    expect(w.runner.vy, vy);
  });

  test('sliding fits under the lantern gate, standing does not', () {
    final w = newWorld()..start();
    final gate = Obstacle(ObstacleKind.lanterns, w.runnerX - 20, 84);
    expect(w.runnerBox().overlaps(w.obstacleBox(gate)), isTrue);
    w.slide();
    expect(w.runner.sliding, isTrue);
    expect(w.runnerBox().overlaps(w.obstacleBox(gate)), isFalse);
  });

  test('hitting a hedgehog ends the run and keeps the best score', () {
    final w = newWorld()..start();
    step(w, 1);
    w.obstacles
      ..clear()
      ..add(Obstacle(ObstacleKind.hedgehog, w.runnerX + 40, 46));
    step(w, 0.5);
    expect(w.phase, Phase.over);
    expect(w.best, w.score);
    expect(w.newBest, isTrue);
    expect(w.canRestart, isFalse);
    step(w, 1);
    expect(w.canRestart, isTrue);
  });

  test('speed rises and is capped', () {
    final w = newWorld()..start();
    step(w, 1);
    final early = w.speed;
    w.obstacles.clear();
    w.runTime = 500;
    w.update(1 / 60);
    expect(early, greaterThan(GameWorld.startSpeed));
    expect(w.speed, GameWorld.maxSpeed);
  });

  test('a simple auto-player can survive a minute, so the game is fair', () {
    for (var seed = 1; seed <= 5; seed++) {
      final w = newWorld(seed)..start();
      const dt = 1 / 60;
      for (var i = 0; i < 60 * 60 && w.phase == Phase.playing; i++) {
        for (final o in w.obstacles) {
          final gap = o.x - (w.runnerX + 16);
          final lead = w.speed * 0.16;
          if (gap > 0 && gap < lead) {
            if (o.kind == ObstacleKind.lanterns) {
              w.slide();
            } else if (!w.runner.inAir) {
              w.jump();
            }
          }
        }
        w.update(dt);
      }
      expect(w.phase, Phase.playing, reason: 'seed $seed died at score ${w.score}');
      expect(w.score, greaterThan(3000));
    }
  });
}
