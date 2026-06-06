import 'package:flutter_test/flutter_test.dart';
import 'package:attention_forge/models/player_progress.dart';
import 'package:attention_forge/models/game_mode.dart';

void main() {
  group('PlayerProgress', () {
    test('level 1 is always unlocked', () {
      final progress = PlayerProgress();
      progress.ensureInitialUnlocks();
      expect(progress.isLevelUnlocked(GameMode.quickTap, 1), true);
      expect(progress.isLevelUnlocked(GameMode.colorClash, 1), true);
    });

    test('level N requires level N-1 completion', () {
      final progress = PlayerProgress();
      progress.ensureInitialUnlocks();
      expect(progress.isLevelUnlocked(GameMode.quickTap, 5), false);
    });

    test('adaptiveLevels is empty by default', () {
      final progress = PlayerProgress();
      expect(progress.adaptiveLevels, isEmpty);
    });

    test('recordGame increases totalGames', () {
      final progress = PlayerProgress();
      progress.ensureInitialUnlocks();
      progress.recordGame(GameMode.quickTap, 1, 100, 95);
      expect(progress.totalGames, 1);
      expect(progress.getLevels(GameMode.quickTap).length, 1);
    });

    test('toJson and fromJson round-trip', () {
      final progress = PlayerProgress();
      progress.ensureInitialUnlocks();
      progress.recordGame(GameMode.quickTap, 1, 100, 95);
      final json = progress.toJson();
      final restored = PlayerProgress.fromJson(json);
      expect(restored.totalGames, progress.totalGames);
      expect(restored.isLevelUnlocked(GameMode.quickTap, 1), true);
    });
  });
}
