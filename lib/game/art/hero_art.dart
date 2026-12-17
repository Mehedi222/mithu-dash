import 'dart:math' as math;
import 'dart:ui';

import '../world.dart';

/// Mithu, the runner: a small fox-cat with big shiny eyes and a green scarf
/// with a red pin. Drawn entirely in code, so it stays sharp on every screen.
///
/// To use sprite art later, replace [paintHero] with a function that draws
/// your image frames at the same spot (feet centred on [x], [y]).
class HeroColors {
  static const fur = Color(0xFFFF8C42);
  static const furLight = Color(0xFFFFB27A);
  static const furDark = Color(0xFFE2662B);
  static const furBack = Color(0xFFC9551F);
  static const outline = Color(0xFF7A3414);
  static const cream = Color(0xFFFFF1DC);
  static const pink = Color(0xFFFF9FB2);
  static const scarf = Color(0xFF10A36A);
  static const scarfDark = Color(0xFF0A7A4C);
  static const pin = Color(0xFFEC3B55);
  static const eye = Color(0xFF2A1A33);
}

double _lerp(double a, double b, double t) => a + (b - a) * t;

Paint _fill(Color c) => Paint()
  ..color = c
  ..isAntiAlias = true;

Paint _stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..isAntiAlias = true;

void paintHeroShadow(Canvas c, double x, double groundY, double heightAbove) {
  final double k = 1 - math.min(0.65, heightAbove / 260);
  c.drawOval(
    Rect.fromCenter(center: Offset(x + 2, groundY + 1), width: 46 * k, height: 10 * k),
    _fill(const Color(0x55140A28)),
  );
}

/// Draws Mithu with its feet centred at ([x], [y]).
void paintHero(Canvas c, Runner r, double x, double y, double time) {
  final k = r.slideAmount.clamp(0.0, 1.0);
  final air = r.inAir;
  final hurt = r.hurt;
  final p = r.runPhase;
  final runAmt = (air || hurt) ? 0.0 : 1 - k;

  c.save();
  c.translate(x, y);

  // Body bounce while running, squash after landing.
  final bob = -(math.sin(p).abs()) * 4 * runAmt;
  c.translate(0, bob);
  final sq = r.squash;
  c.scale(1 + sq * 0.12, 1 - sq * 0.12);

  // Forward flip on a double jump.
  if (r.spin > 0) {
    final a = (1 - r.spin) * math.pi * 2;
    c.translate(0, -36);
    c.rotate(a);
    c.translate(0, 36);
  }

  final bodyC = Offset(0, _lerp(-31, -19, k));
  final head = Offset(_lerp(5, 17, k), _lerp(-58, -31, k));
  var tilt = _lerp(0, 0.18, k) + math.sin(p * 2) * 0.03 * runAmt;
  if (air && !hurt) tilt = r.vy < 0 ? -0.12 : 0.1;
  if (hurt) tilt = -0.25;

  // Leg and arm angles. 0 points straight down, positive points forward.
  double front, back, armF, armB;
  if (hurt) {
    front = 0.5;
    back = -0.3;
    armF = 2.4;
    armB = -2.4;
  } else if (air) {
    front = r.vy < 0 ? 0.9 : 0.4;
    back = r.vy < 0 ? -0.7 : -0.2;
    armF = 2.5;
    armB = -2.2;
  } else {
    final s = math.sin(p);
    front = _lerp(s * 0.95, 1.4, k);
    back = _lerp(-s * 0.95, 0.95, k);
    armF = _lerp(-s * 0.8, -1.2, k);
    armB = _lerp(s * 0.8, -1.4, k);
  }
  final hip = Offset(_lerp(0, -3, k), _lerp(-19, -11, k));
  final shoulder = bodyC + Offset(3, _lerp(-8, -4, k));

  void limb(Offset from, double angle, double len, double w, Color fur, Color paw) {
    final end = from + Offset(math.sin(angle) * len, math.cos(angle) * len);
    final mid = Offset.lerp(from, end, 0.5)! + Offset(-math.cos(angle) * 2, 0);
    final path = Path()
      ..moveTo(from.dx, from.dy)
      ..quadraticBezierTo(mid.dx, mid.dy, end.dx, end.dy);
    c.drawPath(path, _stroke(HeroColors.outline, w + 3));
    c.drawPath(path, _stroke(fur, w));
    c.drawCircle(end, w * 0.62 + 1.4, _fill(HeroColors.outline));
    c.drawCircle(end, w * 0.62, _fill(paw));
  }

  // Back leg and arm sit behind the body.
  limb(hip + const Offset(-3, 0), back, 15, 7.5, HeroColors.furBack, const Color(0xFFF2DEC4));
  limb(shoulder + const Offset(-4, 0), armB, 11, 6, HeroColors.furBack, const Color(0xFFF2DEC4));

  // Tail, fluffy, with a cream tip.
  final wag = math.sin(time * 9) * 4 + math.sin(p) * 2 * runAmt;
  final tBase = bodyC + Offset(-12, _lerp(5, 2, k));
  final tTip = tBase + Offset(-25, _lerp(-15, -4, k) + wag);
  final tail = Path()
    ..moveTo(tBase.dx, tBase.dy)
    ..quadraticBezierTo(tBase.dx - 20, tBase.dy + 3, tTip.dx, tTip.dy);
  c.drawPath(tail, _stroke(HeroColors.outline, 14));
  c.drawPath(tail, _stroke(HeroColors.fur, 11));
  c.drawCircle(tTip, 7.6, _fill(HeroColors.outline));
  c.drawCircle(tTip, 6.2, _fill(HeroColors.cream));

  // Body with a soft light from the upper right (the sunset).
  c.save();
  c.translate(bodyC.dx, bodyC.dy);
  c.rotate(tilt);
  final bw = _lerp(14, 19, k), bh = _lerp(17, 11.5, k);
  final bodyRect = Rect.fromCenter(center: Offset.zero, width: bw * 2, height: bh * 2);
  c.drawOval(
    bodyRect,
    Paint()
      ..shader = Gradient.radial(
        Offset(bw * 0.35, -bh * 0.45),
        bw * 1.6,
        [HeroColors.furLight, HeroColors.fur, HeroColors.furDark],
        [0, 0.55, 1],
      ),
  );
  c.drawOval(bodyRect, _stroke(HeroColors.outline, 2));
  c.drawOval(
    Rect.fromCenter(center: Offset(bw * 0.3, bh * 0.2), width: bw * 1.15, height: bh * 1.3),
    _fill(HeroColors.cream),
  );
  c.restore();

  // Front leg.
  limb(hip + const Offset(3, 0), front, 15, 7.5, HeroColors.furDark, HeroColors.cream);

  // Scarf ends flutter behind, faster when running fast.
  final neck = head + const Offset(-8, 17);
  for (var s = 0; s < 2; s++) {
    final path = Path();
    final len = s == 0 ? 30.0 : 24.0;
    final lift = air ? (r.vy > 0 ? -9.0 : 7.0) : 3.0;
    for (var i = 0; i <= 10; i++) {
      final u = i / 10;
      final px = neck.dx - u * len;
      final py = neck.dy + 2 + s * 4 + u * lift +
          math.sin(time * 15 - u * 5 + s * 1.3) * u * 5;
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    c.drawPath(path, _stroke(HeroColors.scarfDark, s == 0 ? 7.5 : 6.5));
    c.drawPath(path, _stroke(s == 0 ? HeroColors.scarf : const Color(0xFF0E8E5C), s == 0 ? 5.5 : 4.5));
  }

  // Head.
  c.save();
  c.translate(head.dx, head.dy);
  c.rotate(tilt * 0.6);
  final earSway = math.sin(p * 2) * 0.08 * runAmt + (air ? -0.18 : 0) - k * 0.35;
  _ear(c, const Offset(-9, -13), -0.45 + earSway);
  _ear(c, const Offset(8, -15), 0.22 + earSway);

  const headR = 20.0;
  c.drawCircle(Offset.zero, headR + 1, _fill(HeroColors.outline));
  c.drawCircle(
    Offset.zero,
    headR,
    Paint()
      ..shader = Gradient.radial(
        const Offset(6, -8),
        30,
        [const Color(0xFFFFC08F), HeroColors.fur, HeroColors.furDark],
        [0, 0.55, 1],
      ),
  );
  // Little hair curl on top.
  final curl = Path()
    ..moveTo(-5, -19)
    ..quadraticBezierTo(-2, -28, 6, -25)
    ..quadraticBezierTo(1, -23, 2, -19)
    ..close();
  c.drawPath(curl, _fill(HeroColors.fur));
  c.drawPath(curl, _stroke(HeroColors.outline, 1.6));
  // Cream blaze and muzzle.
  c.drawOval(Rect.fromCenter(center: const Offset(4, -11), width: 7, height: 11), _fill(HeroColors.cream));
  c.drawOval(Rect.fromCenter(center: const Offset(9, 7), width: 23, height: 15), _fill(HeroColors.cream));
  // Blush.
  c.drawOval(Rect.fromCenter(center: const Offset(-8, 6), width: 9, height: 5), _fill(const Color(0x88FF6E8C)));
  c.drawOval(Rect.fromCenter(center: const Offset(19.5, 7), width: 5, height: 4), _fill(const Color(0x77FF6E8C)));

  // Eyes.
  final closed = r.blink > 0;
  for (final e in const [Offset(-1, -2), Offset(11, -2)]) {
    if (hurt) {
      final pen = _stroke(HeroColors.eye, 2.2);
      c.drawLine(e + const Offset(-3, -3), e + const Offset(3, 3), pen);
      c.drawLine(e + const Offset(-3, 3), e + const Offset(3, -3), pen);
    } else if (closed) {
      final arc = Path()
        ..moveTo(e.dx - 4, e.dy)
        ..quadraticBezierTo(e.dx, e.dy + 3.5, e.dx + 4, e.dy);
      c.drawPath(arc, _stroke(HeroColors.eye, 2.2));
    } else {
      c.drawOval(Rect.fromCenter(center: e, width: 8.6, height: 11.4), _fill(HeroColors.eye));
      c.drawOval(
        Rect.fromCenter(center: e + const Offset(0, 2.5), width: 6, height: 4),
        _fill(const Color(0xFF5B3A78)),
      );
      c.drawCircle(e + const Offset(1.5, -2.3), 2.1, _fill(const Color(0xFFFFFFFF)));
      c.drawCircle(e + const Offset(-1.3, 2), 1, _fill(const Color(0xDDFFFFFF)));
    }
  }

  // Nose and mouth.
  c.drawOval(Rect.fromCenter(center: const Offset(18.5, 3.5), width: 6, height: 4.4), _fill(HeroColors.eye));
  c.drawCircle(const Offset(17.7, 2.6), 0.9, _fill(const Color(0xCCFFFFFF)));
  if (air || hurt) {
    c.drawOval(Rect.fromCenter(center: const Offset(14.5, 10.5), width: 5, height: 5), _fill(HeroColors.eye));
    c.drawOval(Rect.fromCenter(center: const Offset(14.5, 11.6), width: 3.4, height: 2.2), _fill(HeroColors.pink));
  } else {
    final mouth = Path()
      ..moveTo(11.5, 8.5)
      ..quadraticBezierTo(14, 11.5, 16, 9)
      ..quadraticBezierTo(18, 11.5, 19.5, 8.3);
    c.drawPath(mouth, _stroke(HeroColors.outline, 1.5));
  }
  c.restore();

  // Scarf band and pin, in front of the neck.
  final band = Rect.fromCenter(center: neck + const Offset(9, 0), width: 30, height: 10);
  c.drawOval(band, _fill(HeroColors.scarf));
  c.drawOval(band, _stroke(HeroColors.scarfDark, 1.6));
  c.drawLine(band.centerLeft + const Offset(5, -1), band.centerRight + const Offset(-5, -1),
      _stroke(const Color(0x66FFFFFF), 1.4));
  final pin = neck + const Offset(16, 1);
  c.drawCircle(pin, 4.2, _fill(const Color(0xFF8E1B2E)));
  c.drawCircle(pin, 3.4, _fill(HeroColors.pin));
  c.drawCircle(pin + const Offset(-1, -1.2), 1.1, _fill(const Color(0xCCFFFFFF)));

  // Front arm on top.
  limb(shoulder + const Offset(4, 0), armF, 11, 6, HeroColors.furDark, HeroColors.cream);

  c.restore();
}

void _ear(Canvas c, Offset at, double angle) {
  c.save();
  c.translate(at.dx, at.dy);
  c.rotate(angle);
  final outer = Path()
    ..moveTo(-8, 5)
    ..quadraticBezierTo(-6.5, -13, 0, -18)
    ..quadraticBezierTo(6.5, -13, 8, 5)
    ..close();
  c.drawPath(outer, _fill(HeroColors.fur));
  c.drawPath(outer, _stroke(HeroColors.outline, 2));
  final inner = Path()
    ..moveTo(-4.5, 3)
    ..quadraticBezierTo(-3.5, -8.5, 0, -12)
    ..quadraticBezierTo(3.5, -8.5, 4.5, 3)
    ..close();
  c.drawPath(inner, _fill(HeroColors.pink));
  c.restore();
}
