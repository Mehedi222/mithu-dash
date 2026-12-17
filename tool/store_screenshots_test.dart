// Makes store-style screenshots of the game without a phone:
//   flutter test tool/store_screenshots_test.dart --update-goldens
// Pictures land in tool/screenshots/.
import 'dart:math' as math;
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mithu_dash/game/game_screen.dart';
import 'package:mithu_dash/game/score_store.dart';
import 'package:mithu_dash/game/world.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> loadFonts() async {
  final bytes = File('assets/fonts/Baloo2-ExtraBold.ttf').readAsBytesSync();
  final loader = FontLoader('Baloo2')..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
  final icons = File('${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final l2 = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(icons.readAsBytesSync().buffer)));
    await l2.load();
  }
}

Future<void> shot(WidgetTester tester, String name, GameWorld w, void Function(GameWorld) setup,
    {double seconds = 0.5}) async {
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'Baloo2'),
    home: GameScreen(key: ValueKey(name), store: ScoreStore(), world: w),
  ));
  await tester.pump(const Duration(milliseconds: 16));
  setup(w);
  for (var i = 0; i < (seconds * 60).round(); i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
  await expectLater(find.byType(GameScreen), matchesGoldenFile('screenshots/$name.png'));
}

void main() {
  setUpAll(loadFonts);
  testWidgets('screenshots', (tester) async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(2340, 1080);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    await shot(tester, '1_menu', GameWorld(random: math.Random(3), best: 2480), (w) {}, seconds: 1.2);

    await shot(tester, '2_jump', GameWorld(random: math.Random(4)), (w) {
      w.start();
      w.scroll = 4200;
      w.mangoes.addAll([
        for (var i = 0; i < 5; i++)
          Mango(w.runnerX + 120 + i * 48, w.groundY - 60 - math.sin(i / 4 * math.pi) * 110, i.toDouble())
      ]);
      w.obstacles.add(Obstacle(ObstacleKind.hedgehog, w.runnerX + 230, 46));
      w.obstacles.add(Obstacle(ObstacleKind.lanterns, w.runnerX + 620, 84));
      w.jump();
    }, seconds: 0.25);

    await shot(tester, '3_slide', GameWorld(random: math.Random(5)), (w) {
      w.start();
      w.scroll = 9000;
      w.obstacles.add(Obstacle(ObstacleKind.lanterns, w.runnerX + 170, 84));
      w.obstacles.add(Obstacle(ObstacleKind.crate, w.runnerX + 640, 46, stack: 2));
      w.mangoes.addAll([for (var i = 0; i < 4; i++) Mango(w.runnerX + 176 + i * 26, w.groundY - 22, i.toDouble())]);
      w.slide();
    }, seconds: 0.12);

    await shot(tester, '4_game_over', GameWorld(random: math.Random(6), best: 900), (w) {
      w.start();
      w.scroll = 2000;
      w.distance = 13400;
      w.mangoCount = 23;
      w.obstacles.add(Obstacle(ObstacleKind.hedgehog, w.runnerX + 60, 46));
    }, seconds: 1.4);
  });
}
