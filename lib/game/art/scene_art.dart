import 'dart:math' as math;
import 'dart:ui';

import '../world.dart';

/// The sunset meadow: sky, sun, stars, clouds, birds, hills, trees, a little
/// deer, fireflies, flowers and butterflies, all drawn in code.
///
/// Each layer is its own function, so any one of them can later be swapped
/// for painted art (for example an image that scrolls at the same speed).

double _hash(int i, [double seed = 0]) {
  final v = math.sin(i * 127.1 + seed * 311.7) * 43758.5453;
  return v - v.floorToDouble();
}

Paint _fill(Color c) => Paint()..color = c;

Paint _stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

class Palette {
  static const skyTop = Color(0xFF1B1A4E);
  static const skyHigh = Color(0xFF452C85);
  static const skyMid = Color(0xFFB14E8E);
  static const skyLow = Color(0xFFFF8A6B);
  static const skyHorizon = Color(0xFFFFC77E);
  static const farHill = Color(0xFF8A4F9E);
  static const midHill = Color(0xFF5E3689);
  static const nearHill = Color(0xFF3B2468);
  static const treeDark = Color(0xFF2C1B55);
  static const grass = Color(0xFF2DB884);
  static const grassLight = Color(0xFF8DF2C2);
  static const grassDark = Color(0xFF1C8A63);
  static const soil = Color(0xFF6E3F2B);
  static const soilDark = Color(0xFF3E2219);
  static const windowGlow = Color(0xFFFFD27A);
  static const flowers = [
    Color(0xFFFF7EB6),
    Color(0xFFFFF4F8),
    Color(0xFFFFD23F),
    Color(0xFFC79BFF),
    Color(0xFFFF6B6B),
    Color(0xFF7FE7FF),
  ];
}

void paintSky(Canvas c, GameWorld w) {
  final rect = Rect.fromLTWH(0, 0, w.width, w.groundY + 2);
  c.drawRect(
    rect,
    Paint()
      ..shader = Gradient.linear(
        Offset.zero,
        Offset(0, w.groundY),
        const [Palette.skyTop, Palette.skyHigh, Palette.skyMid, Palette.skyLow, Palette.skyHorizon],
        const [0, 0.32, 0.62, 0.85, 1],
      ),
  );

  // Stars fade out towards the warm horizon.
  for (var i = 0; i < 80; i++) {
    final x = _hash(i, 1) * w.width;
    final y = _hash(i, 2) * w.groundY * 0.5;
    final twinkle = 0.5 + 0.5 * math.sin(w.time * (1 + _hash(i, 3) * 2) + i);
    final fade = 1 - y / (w.groundY * 0.5);
    final a = (0.25 + 0.75 * twinkle) * fade;
    final r = 0.6 + _hash(i, 4) * 1.4;
    c.drawCircle(Offset(x, y), r, _fill(Color.fromRGBO(255, 245, 230, a)));
    if (r > 1.6) {
      final pen = _stroke(Color.fromRGBO(255, 245, 230, a * 0.6), 0.8);
      c.drawLine(Offset(x - 4, y), Offset(x + 4, y), pen);
      c.drawLine(Offset(x, y - 4), Offset(x, y + 4), pen);
    }
  }
}

void paintSun(Canvas c, GameWorld w) {
  final center = Offset(w.width * 0.7, w.groundY - 110);
  c.drawCircle(
    center,
    300,
    Paint()
      ..shader = Gradient.radial(center, 300, const [
        Color(0x88FFD39A),
        Color(0x33FF9E7A),
        Color(0x00FF9E7A),
      ], const [0, 0.35, 1]),
  );
  c.drawCircle(
    center,
    64,
    Paint()
      ..shader = Gradient.linear(
        center - const Offset(0, 64),
        center + const Offset(0, 64),
        const [Color(0xFFFFF8D2), Color(0xFFFFC46B), Color(0xFFFF8E62)],
        const [0, 0.55, 1],
      ),
  );
  // Soft light rays turning slowly.
  c.save();
  c.translate(center.dx, center.dy);
  c.rotate(w.time * 0.04);
  final ray = Paint()..color = const Color(0x0CFFF1C4);
  for (var i = 0; i < 12; i++) {
    c.rotate(math.pi / 6);
    final path = Path()
      ..moveTo(70, -4)
      ..lineTo(240, -16)
      ..lineTo(240, 16)
      ..lineTo(70, 4)
      ..close();
    c.drawPath(path, ray);
  }
  c.restore();
}

void paintClouds(Canvas c, GameWorld w) {
  final span = w.width + 400;
  for (var i = 0; i < 7; i++) {
    final base = _hash(i, 10) * span;
    var x = (base - w.scroll * 0.05 - w.time * (6 + i * 2)) % span;
    if (x < 0) x += span;
    x -= 200;
    final y = 40 + _hash(i, 11) * w.groundY * 0.38;
    final s = 0.6 + _hash(i, 12) * 0.8;
    _cloud(c, Offset(x, y), s);
  }
}

void _cloud(Canvas c, Offset o, double s) {
  final shade = _fill(const Color(0x55D46A9A));
  final light = _fill(const Color(0x77FFD8E6));
  final puffs = const [
    [-46.0, 6.0, 22.0],
    [-18.0, -6.0, 30.0],
    [18.0, -2.0, 26.0],
    [46.0, 8.0, 18.0],
  ];
  for (final p in puffs) {
    c.drawCircle(o + Offset(p[0] * s, (p[1] + 6) * s), p[2] * s, shade);
  }
  for (final p in puffs) {
    c.drawCircle(o + Offset(p[0] * s, p[1] * s), p[2] * s, light);
  }
}

void paintBirds(Canvas c, GameWorld w) {
  final span = w.width + 300;
  for (var f = 0; f < 2; f++) {
    var fx = (_hash(f, 20) * span - w.scroll * 0.12 - w.time * 30) % span;
    if (fx < 0) fx += span;
    fx -= 100;
    final fy = 60 + _hash(f, 21) * w.groundY * 0.3 + math.sin(w.time * 0.7 + f) * 10;
    for (var b = 0; b < 4; b++) {
      final bx = fx + b * 22 + (b.isOdd ? 6 : 0);
      final by = fy + (b % 2) * 12 + b * 3;
      final flap = math.sin(w.time * 9 + b * 1.7 + f) * 5;
      final path = Path()
        ..moveTo(bx - 8, by - flap)
        ..quadraticBezierTo(bx - 4, by - 3, bx, by)
        ..quadraticBezierTo(bx + 4, by - 3, bx + 8, by - flap);
      c.drawPath(path, _stroke(const Color(0xCC2A1A4A), 2));
    }
  }
}

double _ridge(double x, double seed) {
  return (math.sin(x * 0.0042 + seed) * 0.5 +
          math.sin(x * 0.0097 + seed * 2) * 0.3 +
          math.sin(x * 0.021 + seed * 3) * 0.2 +
          1) *
      0.5;
}

void _paintRidge(Canvas c, GameWorld w, double parallax, double baseY, double amp,
    Color color, double seed, {Color? rim}) {
  final off = w.scroll * parallax;
  final path = Path()..moveTo(0, w.groundY + 2);
  for (var x = 0.0; x <= w.width + 20; x += 16) {
    path.lineTo(x, baseY - _ridge(x + off, seed) * amp);
  }
  path
    ..lineTo(w.width, w.groundY + 2)
    ..close();
  c.drawPath(path, _fill(color));
  if (rim != null) {
    final edge = Path();
    for (var x = 0.0; x <= w.width + 20; x += 16) {
      final y = baseY - _ridge(x + off, seed) * amp;
      if (x == 0) {
        edge.moveTo(x, y);
      } else {
        edge.lineTo(x, y);
      }
    }
    c.drawPath(edge, _stroke(rim, 2));
  }
}

void paintHills(Canvas c, GameWorld w) {
  final g = w.groundY;
  _paintRidge(c, w, 0.06, g - 70, 190, Palette.farHill, 1.3, rim: const Color(0x66FFB68F));
  // Warm haze over the far hills.
  c.drawRect(
    Rect.fromLTWH(0, g - 200, w.width, 202),
    Paint()
      ..shader = Gradient.linear(Offset(0, g - 200), Offset(0, g),
          const [Color(0x00FF9E7A), Color(0x55FFB07A)]),
  );
  _paintRidge(c, w, 0.18, g - 25, 110, Palette.midHill, 4.1, rim: const Color(0x55FF9EB0));
  _paintTrees(c, w, 0.18, 150, g - 25, 110, 4.1, const Color(0xFF4C2C78), 0.7, 5);
  _paintRidge(c, w, 0.42, g + 2, 60, Palette.nearHill, 7.7, rim: const Color(0x44FFC0D0));
  _paintVillage(c, w);
  _paintTrees(c, w, 0.42, 120, g + 2, 60, 7.7, Palette.treeDark, 1, 9);
}

void _paintTrees(Canvas c, GameWorld w, double parallax, double spacing, double baseY,
    double amp, double seed, Color color, double scale, int salt) {
  final off = w.scroll * parallax;
  final first = (off / spacing).floor() - 1;
  final last = ((off + w.width) / spacing).ceil() + 1;
  for (var i = first; i <= last; i++) {
    if (_hash(i, salt.toDouble()) < 0.35) continue;
    final wx = i * spacing + _hash(i, salt + 0.5) * spacing * 0.6;
    final x = wx - off;
    final y = baseY - _ridge(x + off, seed) * amp + 4;
    final s = scale * (0.7 + _hash(i, salt + 0.7) * 0.6);
    if (_hash(i, salt + 0.9) < 0.5) {
      // Round tree.
      c.drawRect(Rect.fromLTWH(x - 2 * s, y - 18 * s, 4 * s, 18 * s), _fill(color));
      c.drawCircle(Offset(x, y - 26 * s), 14 * s, _fill(color));
      c.drawCircle(Offset(x - 9 * s, y - 20 * s), 9 * s, _fill(color));
      c.drawCircle(Offset(x + 9 * s, y - 21 * s), 10 * s, _fill(color));
    } else {
      // Pine.
      final path = Path()
        ..moveTo(x, y - 52 * s)
        ..lineTo(x + 13 * s, y - 8 * s)
        ..lineTo(x - 13 * s, y - 8 * s)
        ..close();
      c.drawPath(path, _fill(color));
      c.drawRect(Rect.fromLTWH(x - 2 * s, y - 10 * s, 4 * s, 10 * s), _fill(color));
    }
  }
}

void _paintVillage(Canvas c, GameWorld w) {
  const parallax = 0.42, spacing = 260.0;
  final off = w.scroll * parallax;
  final first = (off / spacing).floor() - 1;
  final last = ((off + w.width) / spacing).ceil() + 1;
  for (var i = first; i <= last; i++) {
    final h = _hash(i, 30);
    final x = i * spacing + _hash(i, 31) * 120 - off;
    final y = w.groundY + 2 - _ridge(x + off, 7.7) * 60 + 3;
    if (h < 0.45) {
      // A cottage with glowing windows.
      final hw = 26 + _hash(i, 32) * 14, hh = 20 + _hash(i, 33) * 12;
      c.drawRect(Rect.fromLTWH(x - hw / 2, y - hh, hw, hh), _fill(Palette.treeDark));
      final roof = Path()
        ..moveTo(x - hw / 2 - 5, y - hh)
        ..lineTo(x, y - hh - 16)
        ..lineTo(x + hw / 2 + 5, y - hh)
        ..close();
      c.drawPath(roof, _fill(Palette.treeDark));
      final glow = 0.75 + 0.25 * math.sin(w.time * 2 + i);
      for (var k = 0; k < 2; k++) {
        final wr = Rect.fromLTWH(x - hw / 2 + 5 + k * (hw - 16), y - hh + 6, 6, 7);
        c.drawCircle(wr.center, 9, _fill(Color.fromRGBO(255, 200, 110, 0.18 * glow)));
        c.drawRect(wr, _fill(Palette.windowGlow.withValues(alpha: glow)));
      }
    } else if (h < 0.62) {
      // A deer grazing on the hill.
      _deer(c, Offset(x, y), w.time + i);
    }
  }
}

void _deer(Canvas c, Offset feet, double t) {
  final p = _fill(Palette.treeDark);
  final graze = (math.sin(t * 0.8) > 0.3) ? 1.0 : 0.0;
  c.drawOval(Rect.fromCenter(center: feet + const Offset(0, -16), width: 28, height: 12), p);
  for (final lx in const [-10.0, -6.0, 7.0, 11.0]) {
    c.drawLine(feet + Offset(lx, -14), feet + Offset(lx, 0), _stroke(Palette.treeDark, 2.2));
  }
  final neckTop = feet + Offset(16, graze > 0 ? -12 : -30);
  c.drawLine(feet + const Offset(10, -18), neckTop, _stroke(Palette.treeDark, 5));
  c.drawOval(Rect.fromCenter(center: neckTop + const Offset(4, 1), width: 11, height: 6), p);
  if (graze == 0) {
    final antler = _stroke(Palette.treeDark, 1.6);
    c.drawLine(neckTop, neckTop + const Offset(-3, -9), antler);
    c.drawLine(neckTop + const Offset(-2, -5), neckTop + const Offset(-7, -7), antler);
    c.drawLine(neckTop + const Offset(2, -1), neckTop + const Offset(4, -9), antler);
  }
  c.drawCircle(feet + const Offset(-14, -19), 3, p);
}

void paintFireflies(Canvas c, GameWorld w) {
  final span = w.width + 100;
  for (var i = 0; i < 18; i++) {
    var x = (_hash(i, 40) * span - w.scroll * 0.5 + math.sin(w.time * 0.7 + i) * 30) % span;
    if (x < 0) x += span;
    final y = w.groundY - 20 - _hash(i, 41) * 120 + math.sin(w.time * 1.3 + i * 2) * 14;
    final a = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(w.time * 3 + i * 1.9));
    final pos = Offset(x - 50, y);
    c.drawCircle(pos, 10, _fill(Color.fromRGBO(255, 226, 90, 0.16 * a)));
    c.drawCircle(pos, 5, _fill(Color.fromRGBO(255, 236, 110, 0.3 * a)));
    c.drawCircle(pos, 2.2, _fill(Color.fromRGBO(255, 252, 200, a)));
  }
}

void paintGround(Canvas c, GameWorld w) {
  final g = w.groundY;
  c.drawRect(
    Rect.fromLTWH(0, g, w.width, w.height - g + 4),
    Paint()
      ..shader = Gradient.linear(Offset(0, g), Offset(0, w.height),
          const [Palette.soil, Palette.soilDark]),
  );
  // Pebbles in the soil.
  const spacing = 70.0;
  final off = w.scroll;
  for (var i = (off / spacing).floor() - 1; i <= ((off + w.width) / spacing).ceil(); i++) {
    final x = i * spacing + _hash(i, 50) * 40 - off;
    final y = g + 26 + _hash(i, 51) * (w.height - g - 34);
    final r = 3 + _hash(i, 52) * 5;
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: r * 2.2, height: r * 1.4),
        _fill(const Color(0xFF52301F)));
    c.drawOval(Rect.fromCenter(center: Offset(x - 1, y - 1), width: r * 1.2, height: r * 0.6),
        _fill(const Color(0x33FFE0C0)));
  }
  // Grass band with a scalloped lower edge.
  c.drawRect(
    Rect.fromLTWH(0, g - 2, w.width, 14),
    Paint()
      ..shader = Gradient.linear(Offset(0, g - 2), Offset(0, g + 12),
          const [Palette.grass, Palette.grassDark]),
  );
  final scallop = _fill(Palette.grassDark);
  final s0 = -(off % 18);
  for (var x = s0; x < w.width + 18; x += 18) {
    c.drawCircle(Offset(x, g + 12), 7, scallop);
  }
  c.drawLine(Offset(0, g - 1), Offset(w.width, g - 1), _stroke(Palette.grassLight, 2.5));
}

/// Flowers and grass tufts on the path's back edge, moving with the ground.
void paintMeadowBack(Canvas c, GameWorld w) {
  const spacing = 34.0;
  final off = w.scroll;
  for (var i = (off / spacing).floor() - 1; i <= ((off + w.width) / spacing).ceil() + 1; i++) {
    final x = i * spacing + _hash(i, 60) * 20 - off;
    final sway = math.sin(w.time * 2.2 + i * 0.7) * 2.5;
    _tuft(c, Offset(x, w.groundY + 1), 0.8 + _hash(i, 61) * 0.5, sway);
    if (_hash(i, 62) < 0.55) {
      final color = Palette.flowers[(_hash(i, 63) * Palette.flowers.length).floor()];
      final h = 12 + _hash(i, 64) * 14;
      paintFlower(c, Offset(x + 8, w.groundY + 1), h, color, sway, _hash(i, 65) < 0.3);
    }
  }
}

/// Big blurred-looking grass and flowers close to the camera, at the bottom.
void paintMeadowFront(Canvas c, GameWorld w) {
  const spacing = 90.0;
  final off = w.scroll * 1.35;
  for (var i = (off / spacing).floor() - 1; i <= ((off + w.width) / spacing).ceil() + 1; i++) {
    if (_hash(i, 70) < 0.3) continue;
    final x = i * spacing + _hash(i, 71) * 50 - off;
    final sway = math.sin(w.time * 1.8 + i) * 4;
    final base = Offset(x, w.height + 6);
    _tuft(c, base, 2.2, sway, color: const Color(0xFF168057));
    if (_hash(i, 72) < 0.6) {
      final color = Palette.flowers[(_hash(i, 73) * Palette.flowers.length).floor()];
      paintFlower(c, base + const Offset(10, 0), 34 + _hash(i, 74) * 16, color, sway, false,
          size: 1.8);
    }
  }
}

void _tuft(Canvas c, Offset base, double s, double sway, {Color color = Palette.grass}) {
  final pen = _stroke(color, 2.2 * s * 0.6);
  for (var k = -2; k <= 2; k++) {
    final top = base + Offset(k * 3.2 * s + sway * s * 0.6, -(9 + (2 - k.abs()) * 3) * s);
    final path = Path()
      ..moveTo(base.dx + k * 1.5 * s, base.dy)
      ..quadraticBezierTo(base.dx + k * 2 * s, base.dy - 5 * s, top.dx, top.dy);
    c.drawPath(path, pen);
  }
}

void paintFlower(Canvas c, Offset base, double height, Color color, double sway, bool tulip,
    {double size = 1}) {
  final head = base + Offset(sway, -height);
  final stem = Path()
    ..moveTo(base.dx, base.dy)
    ..quadraticBezierTo(base.dx - 2, base.dy - height * 0.5, head.dx, head.dy);
  c.drawPath(stem, _stroke(const Color(0xFF1E9E6B), 1.8 * size));
  // A leaf.
  final leaf = Path()
    ..moveTo(base.dx - 1, base.dy - height * 0.35)
    ..quadraticBezierTo(base.dx + 7 * size, base.dy - height * 0.5, base.dx + 9 * size,
        base.dy - height * 0.3)
    ..quadraticBezierTo(base.dx + 4 * size, base.dy - height * 0.28, base.dx - 1,
        base.dy - height * 0.35);
  c.drawPath(leaf, _fill(const Color(0xFF2DB884)));
  c.drawCircle(head, 7 * size, _fill(color.withValues(alpha: 0.18)));
  if (tulip) {
    final cup = Path()
      ..moveTo(head.dx - 4.5 * size, head.dy - 5 * size)
      ..lineTo(head.dx - 2 * size, head.dy - 1.5 * size)
      ..lineTo(head.dx, head.dy - 5.5 * size)
      ..lineTo(head.dx + 2 * size, head.dy - 1.5 * size)
      ..lineTo(head.dx + 4.5 * size, head.dy - 5 * size)
      ..quadraticBezierTo(head.dx + 5 * size, head.dy + 3.5 * size, head.dx, head.dy + 3.5 * size)
      ..quadraticBezierTo(head.dx - 5 * size, head.dy + 3.5 * size, head.dx - 4.5 * size,
          head.dy - 5 * size)
      ..close();
    c.drawPath(cup, _fill(color));
  } else {
    for (var k = 0; k < 5; k++) {
      final a = k * math.pi * 2 / 5 + sway * 0.05;
      c.drawCircle(head + Offset(math.cos(a) * 3.6 * size, math.sin(a) * 3.6 * size), 3 * size,
          _fill(color));
    }
    c.drawCircle(head, 2.3 * size, _fill(const Color(0xFFFFB627)));
    c.drawCircle(head + Offset(-0.6 * size, -0.6 * size), 0.8 * size, _fill(const Color(0xAAFFFFFF)));
  }
}

/// Two butterflies that flutter around the meadow.
void paintButterflies(Canvas c, GameWorld w) {
  for (var i = 0; i < 2; i++) {
    final t = w.time * 0.6 + i * 3;
    final span = w.width + 200;
    var x = (w.width * (0.35 + i * 0.4) + math.sin(t) * 120 - w.scroll * 0.15 * (i + 1)) % span;
    if (x < 0) x += span;
    final y = w.groundY - 70 - i * 40 + math.sin(t * 2.3) * 26;
    final flap = math.sin(w.time * 18 + i).abs();
    final colors = i == 0
        ? const [Color(0xFFFFB0D9), Color(0xFFFF5FA8)]
        : const [Color(0xFFB8F0FF), Color(0xFF5FC7FF)];
    c.save();
    c.translate(x - 100, y);
    for (final side in const [-1.0, 1.0]) {
      c.save();
      c.scale(side * (0.25 + 0.75 * flap), 1);
      final wing = Path()
        ..moveTo(0, 0)
        ..cubicTo(6, -14, 16, -10, 12, -1)
        ..cubicTo(14, 6, 6, 10, 0, 2)
        ..close();
      c.drawPath(
          wing,
          Paint()
            ..shader = Gradient.linear(const Offset(0, -10), const Offset(12, 8), colors));
      c.restore();
    }
    c.drawLine(const Offset(0, -4), const Offset(0, 5), _stroke(const Color(0xFF3A2452), 1.6));
    c.restore();
  }
}

// ----- Obstacles and pickups -----

void paintObstacle(Canvas c, GameWorld w, Obstacle o) {
  switch (o.kind) {
    case ObstacleKind.hedgehog:
      _hedgehog(c, Offset(o.x + o.w / 2, w.groundY), w.time);
    case ObstacleKind.crate:
      for (var i = 0; i < o.stack; i++) {
        _crate(c, Rect.fromLTWH(o.x, w.groundY - 42.0 * (i + 1), o.w, 42));
      }
      _potFlower(c, Offset(o.x + o.w * 0.5, w.groundY - 42.0 * o.stack), w.time);
    case ObstacleKind.lanterns:
      _lanternGate(c, w, o);
  }
}

void _hedgehog(Canvas c, Offset feet, double t) {
  final breathe = 1 + math.sin(t * 3) * 0.03;
  c.drawOval(Rect.fromCenter(center: feet + const Offset(0, 1), width: 52, height: 9),
      _fill(const Color(0x44140A28)));
  c.save();
  c.translate(feet.dx, feet.dy);
  c.scale(1, breathe);
  // Quills.
  final quill = _fill(const Color(0xFF5A3A2C));
  final tip = _fill(const Color(0xFFE9D4BC));
  for (var k = 0; k < 11; k++) {
    final a = math.pi * (1.05 + k * 0.085);
    final b = Offset(math.cos(a) * 16, math.sin(a) * 16 - 12);
    final end = Offset(math.cos(a) * 31, math.sin(a) * 31 - 12);
    final side = Offset(-math.sin(a) * 4, math.cos(a) * 4);
    final path = Path()
      ..moveTo(b.dx + side.dx, b.dy + side.dy)
      ..lineTo(end.dx, end.dy)
      ..lineTo(b.dx - side.dx, b.dy - side.dy)
      ..close();
    c.drawPath(path, quill);
    c.drawCircle(end, 1.4, tip);
  }
  // Body.
  final body = Rect.fromCenter(center: const Offset(0, -14), width: 46, height: 30);
  c.drawOval(
      body,
      Paint()
        ..shader = Gradient.radial(const Offset(6, -22), 30,
            const [Color(0xFF9B6A50), Color(0xFF6B4636)]));
  // Face on the left, looking at the runner.
  c.drawOval(Rect.fromCenter(center: const Offset(-15, -9), width: 20, height: 16),
      _fill(const Color(0xFFF3DCC2)));
  c.drawCircle(const Offset(-25, -8), 2.6, _fill(const Color(0xFF2A1A33)));
  final eye = Path()
    ..moveTo(-17, -12)
    ..quadraticBezierTo(-14, -9.5, -11, -12);
  c.drawPath(eye, _stroke(const Color(0xFF2A1A33), 1.6));
  c.drawOval(Rect.fromCenter(center: const Offset(-12, -6), width: 5, height: 3),
      _fill(const Color(0x99FF7E9A)));
  // Little feet.
  for (final x in const [-10.0, 8.0]) {
    c.drawOval(Rect.fromCenter(center: Offset(x, -1), width: 8, height: 4),
        _fill(const Color(0xFF4A2E22)));
  }
  c.restore();
  // Sleepy "z".
  final zt = (t * 0.8) % 1;
  _label(c, 'z', feet + Offset(-6 + zt * 8, -40 - zt * 18), 9 + zt * 4,
      Color.fromRGBO(255, 255, 255, 0.8 * (1 - zt)));
}

void _crate(Canvas c, Rect r) {
  c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(3)), _fill(const Color(0xFF8F5526)));
  final inner = r.deflate(3.5);
  c.drawRect(
      inner,
      Paint()
        ..shader = Gradient.linear(inner.topLeft, inner.bottomRight,
            const [Color(0xFFE3A866), Color(0xFFC0803F)]));
  final pen = _stroke(const Color(0xFF9A5C2B), 1.4);
  for (var k = 1; k < 3; k++) {
    final y = inner.top + inner.height * k / 3;
    c.drawLine(Offset(inner.left, y), Offset(inner.right, y), pen);
  }
  final brace = _stroke(const Color(0xFF8F5526), 4.5);
  c.drawLine(inner.topLeft, inner.bottomRight, brace);
  c.drawLine(Offset(inner.left, inner.top), Offset(inner.left, inner.bottom), brace);
  c.drawLine(Offset(inner.right, inner.top), Offset(inner.right, inner.bottom), brace);
  for (final p in [inner.topLeft, inner.topRight, inner.bottomLeft, inner.bottomRight]) {
    c.drawCircle(p, 1.4, _fill(const Color(0xFF4A2A14)));
  }
  c.drawLine(r.topLeft + const Offset(3, 2), r.topRight + const Offset(-3, 2),
      _stroke(const Color(0x55FFFFFF), 1.5));
}

void _potFlower(Canvas c, Offset top, double t) {
  paintFlower(c, top + const Offset(-8, 0), 14, const Color(0xFFFF7EB6), math.sin(t * 2) * 1.5,
      false);
  paintFlower(c, top + const Offset(7, 0), 11, const Color(0xFFFFD23F), math.sin(t * 2 + 1) * 1.5,
      true);
}

void _lanternGate(Canvas c, GameWorld w, Obstacle o) {
  final beamTop = w.groundY - 66;
  final left = o.x + 12, right = o.x + o.w - 12;
  final rope = _stroke(const Color(0xFF3A2A4A), 3);
  c.drawLine(Offset(left, -10), Offset(left, beamTop), rope);
  c.drawLine(Offset(right, -10), Offset(right, beamTop), rope);
  // Lanterns on the ropes.
  for (var k = 0; k < 3; k++) {
    final y = beamTop - 70 - k * 95;
    if (y < -20) break;
    final swing = math.sin(w.time * 2 + k) * 2;
    _lantern(c, Offset(left + swing, y), k.isEven ? const Color(0xFFFF4D5E) : const Color(0xFFFFB13B));
    _lantern(c, Offset(right - swing, y - 40), k.isEven ? const Color(0xFFFFB13B) : const Color(0xFFFF4D5E));
  }
  // Painted wooden beam at head height.
  final beam = RRect.fromRectAndRadius(
      Rect.fromLTRB(o.x, beamTop, o.x + o.w, w.groundY - 48), const Radius.circular(5));
  c.drawRRect(beam, _fill(const Color(0xFF6A3418)));
  c.drawRRect(
      beam.deflate(2),
      Paint()
        ..shader = Gradient.linear(Offset(0, beamTop), Offset(0, w.groundY - 48),
            const [Color(0xFFC56A33), Color(0xFF8E4320)]));
  // Little bunting flags.
  final colors = [const Color(0xFF10A36A), const Color(0xFFFFD23F), const Color(0xFFEC3B55)];
  for (var k = 0; k < 5; k++) {
    final fx = o.x + 8 + k * (o.w - 16) / 4;
    final flag = Path()
      ..moveTo(fx - 5, beamTop + 4)
      ..lineTo(fx + 5, beamTop + 4)
      ..lineTo(fx, beamTop + 13)
      ..close();
    c.drawPath(flag, _fill(colors[k % 3]));
  }
}

void _lantern(Canvas c, Offset o, Color color) {
  c.drawCircle(o, 26, _fill(color.withValues(alpha: 0.18)));
  c.drawLine(o - const Offset(0, 16), o - const Offset(0, 12), _stroke(const Color(0xFF3A2A4A), 2));
  final body = Rect.fromCenter(center: o, width: 20, height: 24);
  c.drawOval(
      body,
      Paint()
        ..shader = Gradient.radial(o - const Offset(3, 4), 16, [const Color(0xFFFFF1B0), color]));
  c.drawLine(o + const Offset(0, -11), o + const Offset(0, 11), _stroke(const Color(0x55000000), 1));
  c.drawRect(Rect.fromCenter(center: o + const Offset(0, -12.5), width: 10, height: 3),
      _fill(const Color(0xFF3A2A4A)));
  c.drawRect(Rect.fromCenter(center: o + const Offset(0, 12.5), width: 10, height: 3),
      _fill(const Color(0xFF3A2A4A)));
}

void paintMango(Canvas c, Mango m, double t) {
  final bob = math.sin(t * 4 + m.seed) * 3;
  final o = Offset(m.x, m.y + bob);
  c.drawCircle(o, 20, _fill(const Color(0x33FFD24A)));
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(0.35 + math.sin(t * 2 + m.seed) * 0.1);
  final body = Rect.fromCenter(center: Offset.zero, width: 20, height: 25);
  c.drawOval(body.inflate(1.4), _fill(const Color(0xFFB8561A)));
  c.drawOval(
      body,
      Paint()
        ..shader = Gradient.linear(const Offset(-8, -10), const Offset(8, 12),
            const [Color(0xFFFFE66B), Color(0xFFFFA21F), Color(0xFFF2602B)], const [0, 0.6, 1]));
  c.drawOval(Rect.fromCenter(center: const Offset(-3.5, -5), width: 4, height: 8),
      _fill(const Color(0xCCFFFFFF)));
  final leaf = Path()
    ..moveTo(1, -12)
    ..quadraticBezierTo(8, -20, 13, -16)
    ..quadraticBezierTo(8, -11, 1, -12)
    ..close();
  c.drawPath(leaf, _fill(const Color(0xFF3CC46E)));
  c.restore();
}

void paintParticles(Canvas c, GameWorld w) {
  for (final p in w.particles) {
    final life = 1 - p.age / p.life;
    if (p.kind == 0) {
      c.drawCircle(Offset(p.x, p.y), p.size * (1.4 - life * 0.4),
          _fill(Color.fromRGBO(255, 236, 214, 0.55 * life)));
    } else {
      _sparkle(c, Offset(p.x, p.y), p.size * 1.6 * life + 1,
          Color.fromRGBO(255, 230, 120, life));
    }
  }
}

void _sparkle(Canvas c, Offset o, double r, Color color) {
  final path = Path()
    ..moveTo(o.dx, o.dy - r * 2)
    ..quadraticBezierTo(o.dx, o.dy, o.dx + r * 2, o.dy)
    ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy + r * 2)
    ..quadraticBezierTo(o.dx, o.dy, o.dx - r * 2, o.dy)
    ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy - r * 2)
    ..close();
  c.drawPath(path, _fill(color));
}

void _label(Canvas c, String text, Offset at, double size, Color color) {
  final pb = ParagraphBuilder(ParagraphStyle(fontFamily: 'Baloo2', fontSize: size))
    ..pushStyle(TextStyle(color: color, fontFamily: 'Baloo2', fontSize: size))
    ..addText(text);
  final p = pb.build()..layout(const ParagraphConstraints(width: 60));
  c.drawParagraph(p, at);
}
