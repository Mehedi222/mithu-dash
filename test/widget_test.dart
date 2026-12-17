import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mithu_dash/game/game_screen.dart';
import 'package:mithu_dash/game/score_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('menu shows, a tap starts a run, the pause button pauses', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1600, 760);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(home: GameScreen(store: ScoreStore())));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Mithu Dash'), findsWidgets);
    expect(find.text('Tap to run'), findsOneWidget);

    await tester.tapAt(const Offset(400, 200));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Tap to run'), findsNothing);
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Paused'), findsWidgets);
  });
}
