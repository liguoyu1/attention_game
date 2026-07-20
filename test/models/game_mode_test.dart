import 'package:flutter_test/flutter_test.dart';
import 'package:attention_forge/models/game_mode.dart';

void main() {
  group('GameMode', () {
    test('freeLevelCount matches per-mode definition', () {
      for (final mode in GameMode.values) {
        expect(mode.freeLevelCount, mode == GameMode.quickTap ? 10 : 3);
      }
    });

    test('all modes have 20 total levels', () {
      for (final mode in GameMode.values) {
        expect(mode.totalLevels, 20);
      }
    });

    test('display names are non-empty', () {
      for (final mode in GameMode.values) {
        expect(mode.displayName.isNotEmpty, true);
      }
    });

    test('english names are non-empty', () {
      for (final mode in GameMode.values) {
        expect(mode.englishName.isNotEmpty, true);
      }
    });
  });

  group('GameVariants', () {
    test('all variants have valid references', () {
      expect(GameVariants.all.length, greaterThan(5));
      for (final v in GameVariants.all) {
        expect(v.id.isNotEmpty, true);
        expect(v.displayName.isNotEmpty, true);
        expect(v.gameMode, isNotNull);
      }
    });

    test('forMode returns correct variants', () {
      final quickTapVariants = GameVariants.forMode(GameMode.quickTap);
      expect(quickTapVariants.length, greaterThanOrEqualTo(3));
      expect(quickTapVariants.any((v) => v.id == 'doubleTap'), true);
      expect(quickTapVariants.any((v) => v.id == 'timeAttack'), true);
    });

    test('byId returns standard for unknown', () {
      expect(GameVariants.byId('nonexistent').id, 'standard');
    });
  });
}
