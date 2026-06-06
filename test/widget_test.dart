import 'package:flutter_test/flutter_test.dart';
import 'package:attention_forge/models/game_mode.dart';
import 'package:attention_forge/models/level_data.dart';
import 'package:attention_forge/models/player_progress.dart';

void main() {
  group('GameMode', () {
    test('has correct display names (English, app forced to en)', () {
      expect(GameMode.quickTap.displayName, 'Quick Tap');
      expect(GameMode.colorClash.displayName, 'Color Clash');
    });

    test('quickTap is free, colorClash has 15 free levels', () {
      expect(GameMode.quickTap.isFree, true);
      expect(GameMode.colorClash.isFree, false);
      expect(GameMode.colorClash.freeLevelCount, 15);
    });
  });

  group('PlayerProgress', () {
    test('level 1 is always unlocked', () {
      final progress = PlayerProgress();
      progress.ensureInitialUnlocks();
      expect(progress.isLevelUnlocked(GameMode.quickTap, 1), true);
      expect(progress.isLevelUnlocked(GameMode.colorClash, 1), true);
    });

    test('level 2 is locked until level 1 completed', () {
      final progress = PlayerProgress();
      progress.ensureInitialUnlocks();
      expect(progress.isLevelUnlocked(GameMode.quickTap, 2), false);
    });
  });
}
