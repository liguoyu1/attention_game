import 'package:flutter_test/flutter_test.dart';
import 'package:attention_forge/models/achievement.dart';

void main() {
  group('Achievement Definitions', () {
    test('all achievements are complete', () {
      expect(allAchievements.length, 17);
      final ids = allAchievements.map((a) => a.id).toSet();
      expect(ids.length, allAchievements.length);
    });
    test('each achievement has non-empty fields', () {
      for (final a in allAchievements) {
        expect(a.id.isNotEmpty, true, reason: '${a.title} has empty id');
        expect(a.title.isNotEmpty, true);
        expect(a.description.isNotEmpty, true);
        expect(a.threshold, greaterThan(0));
      }
    });
  });
  group('AchievementState', () {
    test('default is locked', () {
      final state = AchievementState(id: 'test');
      expect(state.unlocked, false);
      expect(state.unlockedAt, isNull);
    });
    test('toJson and fromJson round-trip', () {
      final state = AchievementState(id: 'test', unlocked: true, unlockedAt: DateTime(2024, 1, 1));
      final json = state.toJson();
      final restored = AchievementState.fromJson(json);
      expect(restored.id, state.id);
      expect(restored.unlocked, state.unlocked);
    });
  });
}
