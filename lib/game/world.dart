import 'dart:math' as math;

/// Everything the game knows, with no Flutter drawing code in it.
/// This keeps the rules easy to read and easy to unit test.

enum Phase { menu, playing, paused, over }

enum ObstacleKind { hedgehog, crate, lanterns }

class Obstacle {
  Obstacle(this.kind, this.x, this.w, {this.stack = 1});
  final ObstacleKind kind;
  double x; // left edge, in world units on screen
  final double w;
  final int stack; // crates only: 1 or 2 boxes high
}

class Mango {
  Mango(this.x, this.y, this.seed);
  double x;
  final double y;
  final double seed;
  bool taken = false;
}

class Particle {
  Particle(this.x, this.y, this.vx, this.vy, this.life, this.size, this.kind);
  double x, y, vx, vy, life;
  final double size;
  final int kind; // 0 dust, 1 sparkle, 2 star burst
  double age = 0;
}

class Box {
  const Box(this.left, this.top, this.right, this.bottom);
  final double left, top, right, bottom;
  bool overlaps(Box o) =>
      left < o.right && right > o.left && top < o.bottom && bottom > o.top;
}

/// The runner. y is the height of the feet above the ground (0 = on ground,
/// negative = in the air), the same way the screen counts y downwards.
class Runner {
  double y = 0;
  double vy = 0;
  bool inAir = false;
  int jumps = 0;
  double slideTime = 0; // seconds of slide left
  double slideAmount = 0; // 0 standing .. 1 fully crouched (smoothed)
  double runPhase = 0;
  double squash = 0; // landing squash, fades out
  double spin = 0; // double-jump flip, 1 -> 0
  double blink = 0;
  double blinkTimer = 2;
  bool fastFall = false;
  bool hurt = false;

  bool get sliding => slideTime > 0 && !inAir;
}

class GameWorld {
  GameWorld({math.Random? random, this.best = 0})
      : _rng = random ?? math.Random();

  static const double gravity = 2600;
  static const double jumpSpeed = -900;
  static const double doubleJumpSpeed = -800;
  static const double startSpeed = 400;
  static const double maxSpeed = 1000;
  static const double slideSeconds = 0.75;

  final math.Random _rng;

  // Screen in world units. Set by [resize].
  double width = 900;
  double height = 460;
  double groundY = 368;
  double runnerX = 160;

  Phase phase = Phase.menu;
  final Runner runner = Runner();
  final List<Obstacle> obstacles = [];
  final List<Mango> mangoes = [];
  final List<Particle> particles = [];

  double time = 0; // total time, drives idle animation
  double runTime = 0; // time since this run started
  double overTime = 0; // time since game over
  double speed = 0;
  double scroll = 0; // how far the world has moved, for parallax
  double distance = 0;
  int mangoCount = 0;
  int best;
  bool newBest = false;
  double shake = 0;
  double flash = 0;
  double _nextGap = 700;

  /// Events for sound effects, read and cleared by the screen each frame.
  final List<String> events = [];

  int get score => (distance / 10).floor() + mangoCount * 10;

  void resize(double screenW, double screenH) {
    // Landscape: keep at least 800 units across and about 460 tall.
    // Portrait: show 620 units across so the runner stays a good size.
    final portrait = screenH > screenW;
    final scale = portrait
        ? screenW / 620
        : math.min(screenH / 460, screenW / 800);
    width = screenW / scale;
    height = screenH / scale;
    groundY = portrait ? height * 0.72 : height * 0.8;
    runnerX = math.max(90, width * 0.18);
  }

  void start() {
    phase = Phase.playing;
    obstacles.clear();
    mangoes.clear();
    particles.clear();
    runTime = 0;
    distance = 0;
    mangoCount = 0;
    newBest = false;
    speed = startSpeed;
    _nextGap = 650;
    final r = runner;
    r
      ..y = 0
      ..vy = 0
      ..inAir = false
      ..jumps = 0
      ..slideTime = 0
      ..fastFall = false
      ..spin = 0
      ..hurt = false;
    events.add('start');
  }

  void togglePause() {
    if (phase == Phase.playing) {
      phase = Phase.paused;
    } else if (phase == Phase.paused) {
      phase = Phase.playing;
    }
  }

  /// Game over screen waits a moment so a late tap doesn't restart at once.
  bool get canRestart => phase == Phase.over && overTime > 0.6;

  void jump() {
    if (phase != Phase.playing) return;
    final r = runner;
    if (!r.inAir) {
      r
        ..vy = jumpSpeed
        ..inAir = true
        ..jumps = 1
        ..slideTime = 0;
      _dust(5, burst: true);
      events.add('jump');
    } else if (r.jumps < 2) {
      r
        ..vy = doubleJumpSpeed
        ..jumps = 2
        ..fastFall = false
        ..spin = 1;
      _sparkles(runnerX, groundY + r.y - 30, 10);
      events.add('jump2');
    }
  }

  void slide() {
    if (phase != Phase.playing) return;
    final r = runner;
    if (r.inAir) {
      r
        ..fastFall = true
        ..vy = math.max(r.vy, 900);
    } else {
      r.slideTime = slideSeconds;
    }
    events.add('slide');
  }

  void update(double dt) {
    dt = dt.clamp(0, 1 / 30);
    time += dt;
    final r = runner;

    // Blinking and soft animation run on every screen.
    r.blinkTimer -= dt;
    if (r.blinkTimer < 0) {
      r.blink = 0.14;
      r.blinkTimer = 2 + _rng.nextDouble() * 3;
    }
    if (r.blink > 0) r.blink -= dt;
    r.squash *= math.pow(0.0005, dt).toDouble();
    if (r.spin > 0) r.spin = math.max(0, r.spin - dt / 0.45);
    shake = math.max(0, shake - dt * 40);
    flash = math.max(0, flash - dt * 3);

    _updateParticles(dt);

    switch (phase) {
      case Phase.menu:
        r.runPhase += dt * 11;
        scroll += 170 * dt;
        if (_rng.nextDouble() < dt * 6) _dust(1);
        return;
      case Phase.paused:
        return;
      case Phase.over:
        overTime += dt;
        _fall(dt);
        return;
      case Phase.playing:
        break;
    }

    runTime += dt;
    speed = math.min(maxSpeed, startSpeed + runTime * 11);
    final dx = speed * dt;
    scroll += dx;
    distance += dx;

    _fall(dt);
    if (r.slideTime > 0) r.slideTime -= dt;
    final target = r.sliding ? 1.0 : 0.0;
    r.slideAmount += (target - r.slideAmount) * math.min(1, dt * 18);
    r.runPhase += dt * speed / 38;
    if (!r.inAir && _rng.nextDouble() < dt * (r.sliding ? 30 : 7)) _dust(1);

    _nextGap -= dx;
    if (_nextGap <= 0) _spawn();

    for (final o in obstacles) {
      o.x -= dx;
    }
    obstacles.removeWhere((o) => o.x + o.w < -120);
    for (final m in mangoes) {
      m.x -= dx;
    }
    mangoes.removeWhere((m) => m.x < -60 || m.taken);

    final body = runnerBox();
    for (final o in obstacles) {
      if (body.overlaps(obstacleBox(o))) {
        _gameOver();
        return;
      }
    }
    for (final m in mangoes) {
      final mb = Box(m.x - 13, m.y - 15, m.x + 13, m.y + 15);
      if (!m.taken && body.overlaps(mb)) {
        m.taken = true;
        mangoCount++;
        _sparkles(m.x, m.y, 8);
        events.add('mango');
      }
    }
  }

  void _fall(double dt) {
    final r = runner;
    if (!r.inAir) return;
    r.vy += gravity * dt * (r.fastFall ? 1.7 : 1);
    r.y += r.vy * dt;
    if (r.y >= 0) {
      r
        ..y = 0
        ..vy = 0
        ..inAir = false
        ..jumps = 0
        ..squash = 1;
      if (phase == Phase.playing) _dust(7, burst: true);
      if (r.fastFall) {
        r
          ..fastFall = false
          ..slideTime = 0.6;
      }
    }
  }

  /// The runner's hit box, a little smaller than the drawing so near misses
  /// feel fair.
  Box runnerBox() {
    final r = runner;
    final feet = groundY + r.y;
    if (r.sliding) {
      return Box(runnerX - 14, feet - 38, runnerX + 26, feet - 2);
    }
    return Box(runnerX - 12, feet - 68, runnerX + 16, feet - 6);
  }

  Box obstacleBox(Obstacle o) {
    switch (o.kind) {
      case ObstacleKind.hedgehog:
        return Box(o.x + 8, groundY - 34, o.x + o.w - 8, groundY);
      case ObstacleKind.crate:
        return Box(o.x + 4, groundY - 42.0 * o.stack + 4, o.x + o.w - 4, groundY);
      case ObstacleKind.lanterns:
        return Box(o.x + 8, -100000, o.x + o.w - 8, groundY - 50);
    }
  }

  void _spawn() {
    final x = width + 60;
    final roll = _rng.nextDouble();
    var kind = roll < 0.38
        ? ObstacleKind.hedgehog
        : roll < 0.7
            ? ObstacleKind.crate
            : ObstacleKind.lanterns;
    if (runTime < 4 && kind == ObstacleKind.lanterns) kind = ObstacleKind.hedgehog;

    switch (kind) {
      case ObstacleKind.hedgehog:
        obstacles.add(Obstacle(kind, x, 46));
      case ObstacleKind.crate:
        final tall = speed > 520 && _rng.nextDouble() < 0.45;
        obstacles.add(Obstacle(kind, x, 46, stack: tall ? 2 : 1));
      case ObstacleKind.lanterns:
        obstacles.add(Obstacle(kind, x, 84));
    }

    // Mangoes: an arc over things you jump, a low line under the lanterns.
    final m = _rng.nextDouble();
    if (m < 0.55) {
      if (kind == ObstacleKind.lanterns) {
        for (var i = 0; i < 4; i++) {
          mangoes.add(Mango(x + 6 + i * 26.0, groundY - 22, i.toDouble()));
        }
      } else {
        for (var i = 0; i < 5; i++) {
          final k = i / 4;
          mangoes.add(Mango(x - 70 + i * 48.0,
              groundY - 60 - math.sin(k * math.pi) * 110, i.toDouble()));
        }
      }
    } else if (m < 0.8) {
      for (var i = 0; i < 5; i++) {
        mangoes.add(Mango(x + 210 + i * 36.0, groundY - 30, i.toDouble()));
      }
    }

    final minGap = speed * 0.8 + 180;
    _nextGap = minGap + _rng.nextDouble() * (260 + speed * 0.3);
  }

  void _gameOver() {
    phase = Phase.over;
    overTime = 0;
    runner.hurt = true;
    runner.slideTime = 0;
    shake = 14;
    flash = 1;
    _sparkles(runnerX + 10, groundY + runner.y - 40, 14);
    if (score > best) {
      best = score;
      newBest = true;
    }
    events.add('hit');
  }

  void _dust(int n, {bool burst = false}) {
    for (var i = 0; i < n; i++) {
      particles.add(Particle(
        runnerX - 6 + _rng.nextDouble() * 8,
        groundY - 2,
        -(burst ? 60 : speed * 0.25) - _rng.nextDouble() * 80 +
            (burst ? (_rng.nextDouble() - 0.5) * 160 : 0),
        -20 - _rng.nextDouble() * (burst ? 90 : 40),
        0.35 + _rng.nextDouble() * 0.35,
        3 + _rng.nextDouble() * 4,
        0,
      ));
    }
  }

  void _sparkles(double x, double y, int n) {
    for (var i = 0; i < n; i++) {
      final a = _rng.nextDouble() * math.pi * 2;
      final s = 80 + _rng.nextDouble() * 160;
      particles.add(Particle(x, y, math.cos(a) * s, math.sin(a) * s,
          0.4 + _rng.nextDouble() * 0.3, 2 + _rng.nextDouble() * 3, 1));
    }
  }

  void _updateParticles(double dt) {
    final moving = phase == Phase.playing ? speed : 0.0;
    for (final p in particles) {
      p.age += dt;
      p.x += (p.vx - (p.kind == 1 ? moving * 0.5 : 0)) * dt;
      p.y += p.vy * dt;
      p.vy += (p.kind == 0 ? 120 : 260) * dt;
    }
    particles.removeWhere((p) => p.age >= p.life);
  }
}
