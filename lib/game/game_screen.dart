import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'art/scene_art.dart';
import 'game_painter.dart';
import 'score_store.dart';
import 'world.dart';

/// The one screen of the game: the painted world, the touch controls and
/// the menu, score, pause and game-over panels on top.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.store, this.world});

  final ScoreStore? store;

  /// Lets tests and the screenshot tool set up a scene.
  final GameWorld? world;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final GameWorld world = widget.world ?? GameWorld();
  final ValueNotifier<int> frame = ValueNotifier(0);
  late final ScoreStore store = widget.store ?? ScoreStore();
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  final FocusNode _focus = FocusNode();

  // Swipe tracking.
  Offset? _down;
  bool _handled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_tick)..start();
    store.loadBest().then((b) {
      if (mounted && b > world.best) world.best = b;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    frame.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && world.phase == Phase.playing) {
      world.togglePause();
    }
  }

  void _tick(Duration now) {
    final dt = _last == Duration.zero ? 0.0 : (now - _last).inMicroseconds / 1e6;
    _last = now;
    world.update(dt);
    for (final e in world.events) {
      switch (e) {
        case 'jump':
        case 'jump2':
          HapticFeedback.selectionClick();
        case 'hit':
          HapticFeedback.mediumImpact();
          if (world.newBest) store.saveBest(world.best);
      }
    }
    world.events.clear();
    frame.value++;
  }

  void _primaryAction() {
    switch (world.phase) {
      case Phase.menu:
        world.start();
      case Phase.over:
        if (world.canRestart) world.start();
      case Phase.paused:
        world.togglePause();
      case Phase.playing:
        world.jump();
    }
  }

  void _onDown(PointerDownEvent e) {
    _focus.requestFocus();
    if (world.phase != Phase.playing) {
      _primaryAction();
      _down = null;
      return;
    }
    _down = e.localPosition;
    _handled = false;
  }

  void _onMove(PointerMoveEvent e) {
    final start = _down;
    if (start == null || _handled) return;
    final dy = e.localPosition.dy - start.dy;
    final threshold = MediaQuery.sizeOf(context).height * 0.05 + 8;
    if (dy < -threshold) {
      world.jump();
      _handled = true;
    } else if (dy > threshold) {
      world.slide();
      _handled = true;
    }
  }

  void _onUp(PointerUpEvent e) {
    if (_down != null && !_handled) world.jump();
    _down = null;
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.space ||
        k == LogicalKeyboardKey.arrowUp ||
        k == LogicalKeyboardKey.keyW) {
      _primaryAction();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.arrowDown || k == LogicalKeyboardKey.keyS) {
      world.slide();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.keyP || k == LogicalKeyboardKey.escape) {
      world.togglePause();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Palette.skyTop,
      body: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _onKey,
        child: LayoutBuilder(builder: (context, box) {
          world.resize(box.maxWidth, box.maxHeight);
          return Stack(
            fit: StackFit.expand,
            children: [
              Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: _onDown,
                onPointerMove: _onMove,
                onPointerUp: _onUp,
                child: CustomPaint(painter: GamePainter(world, frame)),
              ),
              ValueListenableBuilder<int>(
                valueListenable: frame,
                builder: (context, _, _) => _Overlay(world: world, onPause: world.togglePause),
              ),
            ],
          );
        }),
      ),
    );
  }
}

const _cream = Color(0xFFFFF1DC);
const _plum = Color(0xCC1B1A4E);
const _orange = Color(0xFFFF8C42);
const _pink = Color(0xFFFF7EB6);

class _Overlay extends StatelessWidget {
  const _Overlay({required this.world, required this.onPause});

  final GameWorld world;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    switch (world.phase) {
      case Phase.menu:
        return IgnorePointer(child: _Menu(world: world));
      case Phase.paused:
        return IgnorePointer(
          child: _Dim(
            child: _Card(children: [
              const _Title('Paused', size: 48),
              const SizedBox(height: 6),
              _Pulse(time: world.time, child: const _Hint('Tap to keep running')),
            ]),
          ),
        );
      case Phase.over:
        return IgnorePointer(child: _GameOver(world: world));
      case Phase.playing:
        return Padding(
          padding: EdgeInsets.fromLTRB(16 + pad.left, 12 + pad.top, 16 + pad.right, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Pill(child: Text('${world.score}', style: _txt(26))),
              const SizedBox(width: 10),
              _Pill(
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const SizedBox(width: 22, height: 26, child: CustomPaint(painter: _MangoIcon())),
                  const SizedBox(width: 6),
                  Text('${world.mangoCount}', style: _txt(22)),
                ]),
              ),
              const Spacer(),
              Semantics(
                button: true,
                label: 'Pause',
                child: GestureDetector(
                  onTap: onPause,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _plum,
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0x55FFF1DC), width: 1.5),
                    ),
                    child: const Icon(Icons.pause_rounded, color: _cream, size: 28),
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }
}

TextStyle _txt(double size, {Color color = _cream}) => TextStyle(
      fontFamily: 'Baloo2',
      fontSize: size,
      height: 1.1,
      color: color,
      fontWeight: FontWeight.w800,
      shadows: const [Shadow(color: Color(0x66140A28), offset: Offset(0, 2), blurRadius: 6)],
    );

class _Menu extends StatelessWidget {
  const _Menu({required this.world});
  final GameWorld world;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: const Alignment(0.25, -0.35),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _Title('Mithu Dash', size: 76),
            Text('Run through the sunset meadow', style: _txt(20, color: const Color(0xFFFFE3C9))),
            const SizedBox(height: 18),
            _Pulse(time: world.time, child: const _Button('Tap to run')),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: const [
                _Pill(child: _Hint('Tap: jump')),
                _Pill(child: _Hint('Tap again in the air: double jump')),
                _Pill(child: _Hint('Swipe down: slide')),
              ],
            ),
            if (world.best > 0) ...[
              const SizedBox(height: 12),
              Text('Best ${world.best}', style: _txt(20, color: const Color(0xFFFFD23F))),
            ],
          ],
        ),
      ),
    );
  }
}

class _GameOver extends StatelessWidget {
  const _GameOver({required this.world});
  final GameWorld world;

  @override
  Widget build(BuildContext context) {
    final appear = Curves.easeOutBack.transform((world.overTime / 0.45).clamp(0.0, 1.0));
    return _Dim(
      amount: (world.overTime * 2).clamp(0.0, 1.0),
      child: Transform.scale(
        scale: 0.6 + 0.4 * appear,
        child: Opacity(
          opacity: appear.clamp(0.0, 1.0),
          child: _Card(children: [
            const _Title('Ouch!', size: 54),
            Text('You woke the meadow up', style: _txt(18, color: const Color(0xFFFFE3C9))),
            const SizedBox(height: 10),
            Text('${world.score}', style: _txt(60)),
            Row(mainAxisSize: MainAxisSize.min, children: [
              const SizedBox(width: 20, height: 24, child: CustomPaint(painter: _MangoIcon())),
              const SizedBox(width: 6),
              Text('${world.mangoCount} mangoes', style: _txt(18)),
              const SizedBox(width: 16),
              Text('Best ${world.best}', style: _txt(18, color: const Color(0xFFFFD23F))),
            ]),
            if (world.newBest) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_orange, _pink]),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text('New best!', style: _txt(18)),
              ),
            ],
            const SizedBox(height: 14),
            Opacity(
              opacity: world.canRestart ? 1 : 0.4,
              child: _Pulse(time: world.time, child: const _Button('Run again')),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text, {required this.size});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontFamily: 'Baloo2', fontSize: size, height: 1, fontWeight: FontWeight.w800);
    return Stack(children: [
      Text(text,
          style: style.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = size * 0.14
              ..strokeJoin = StrokeJoin.round
              ..color = const Color(0xFF3A1F6B),
          )),
      ShaderMask(
        shaderCallback: (r) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF4C9), Color(0xFFFFB45C), _pink],
        ).createShader(r),
        child: Text(text, style: style.copyWith(color: Colors.white)),
      ),
    ]);
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(text, style: _txt(16));
}

class _Pill extends StatelessWidget {
  const _Pill({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: _plum,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: const Color(0x44FFF1DC)),
        ),
        child: child,
      );
}

class _Button extends StatelessWidget {
  const _Button(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [_orange, _pink]),
          borderRadius: BorderRadius.circular(99),
          boxShadow: const [BoxShadow(color: Color(0x88FF7E6B), blurRadius: 24, spreadRadius: 1)],
        ),
        child: Text(text, style: _txt(26)),
      );
}

class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.fromLTRB(40, 24, 40, 26),
            decoration: BoxDecoration(
              color: const Color(0xE61B1A4E),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0x55FFC77E), width: 1.5),
              boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 30)],
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: children),
          ),
        ),
      );
}

class _Dim extends StatelessWidget {
  const _Dim({required this.child, this.amount = 1});
  final Widget child;
  final double amount;
  @override
  Widget build(BuildContext context) =>
      ColoredBox(color: Color.fromRGBO(20, 10, 40, 0.35 * amount), child: child);
}

class _Pulse extends StatelessWidget {
  const _Pulse({required this.time, required this.child});
  final double time;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final s = 1 + 0.04 * (1 + math.sin(time * 4));
    return Transform.scale(scale: s, child: child);
  }
}

class _MangoIcon extends CustomPainter {
  const _MangoIcon();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2 + 2);
    canvas.scale(size.height / 30);
    paintMango(canvas, Mango(0, 0, 0)..taken = false, 0);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
