import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'art/hero_art.dart';
import 'art/scene_art.dart';
import 'world.dart';

/// Paints one frame of the game. The world is laid out in its own units
/// (about 460 tall in landscape) and scaled to fit the screen.
class GamePainter extends CustomPainter {
  GamePainter(this.world, Listenable repaint) : super(repaint: repaint);

  final GameWorld world;
  final _rng = math.Random(7);

  @override
  void paint(Canvas canvas, Size size) {
    final w = world;
    if (w.width <= 0) return;
    final scale = size.width / w.width;
    canvas.save();
    canvas.scale(scale);
    if (w.shake > 0) {
      canvas.translate((_rng.nextDouble() - 0.5) * w.shake, (_rng.nextDouble() - 0.5) * w.shake);
    }

    paintSky(canvas, w);
    paintSun(canvas, w);
    paintClouds(canvas, w);
    paintBirds(canvas, w);
    paintHills(canvas, w);
    paintFireflies(canvas, w);
    paintGround(canvas, w);
    paintMeadowBack(canvas, w);

    for (final m in w.mangoes) {
      paintMango(canvas, m, w.time);
    }
    for (final o in w.obstacles) {
      paintObstacle(canvas, w, o);
    }

    final r = w.runner;
    paintHeroShadow(canvas, w.runnerX, w.groundY, -r.y);
    paintHero(canvas, r, w.runnerX, w.groundY + r.y, w.time);

    paintParticles(canvas, w);
    paintButterflies(canvas, w);
    paintMeadowFront(canvas, w);

    // Soft vignette for a warm, finished look.
    final rect = Rect.fromLTWH(0, 0, w.width, w.height);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.2),
          radius: 1.1,
          colors: const [Color(0x00000000), Color(0x55140A28)],
          stops: const [0.6, 1],
        ).createShader(rect),
    );
    if (w.flash > 0) {
      canvas.drawRect(rect, Paint()..color = Color.fromRGBO(255, 255, 255, 0.5 * w.flash));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => false;
}
