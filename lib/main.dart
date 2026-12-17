import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'game/game_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // A runner reads best sideways, with room to see what's coming.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const MithuDashApp());
}

class MithuDashApp extends StatelessWidget {
  const MithuDashApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mithu Dash',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Baloo2',
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFF8C42)),
      ),
      home: const GameScreen(),
    );
  }
}
