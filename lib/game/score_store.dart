import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the best score on the phone. Nothing leaves the device.
///
/// The value is checked when it is read, so a broken or edited value can't
/// crash the game. For an online leaderboard later, check scores on a server
/// you control, never trust a score sent by the app alone.
class ScoreStore {
  static const _key = 'best_score_v1';
  static const maxReasonableScore = 100000000;

  Future<int> loadBest() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final v = prefs.getInt(_key) ?? 0;
      if (v < 0 || v > maxReasonableScore) return 0;
      return v;
    } catch (_) {
      return 0;
    }
  }

  Future<void> saveBest(int score) async {
    if (score < 0 || score > maxReasonableScore) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_key, score);
    } catch (_) {
      // Saving the best score is a nice extra; the game goes on without it.
    }
  }
}
