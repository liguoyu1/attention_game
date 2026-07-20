import 'package:flutter_test/flutter_test.dart';
import 'package:attention_forge/models/cognitive_profile.dart';
import 'package:attention_forge/services/cognitive_age.dart';

void main() {
  group('CognitiveAgeService', () {
    CognitiveProfile highPerformer() => CognitiveProfile()
      ..attention = 95
      ..memory = 90
      ..reaction = 92
      ..inhibition = 88
      ..focus = 90
      ..concentration = 90;

    CognitiveProfile midPerformer() => CognitiveProfile()
      ..attention = 60
      ..memory = 55
      ..reaction = 65
      ..inhibition = 58
      ..focus = 62
      ..concentration = 60;

    CognitiveProfile lowPerformer() => CognitiveProfile()
      ..attention = 20
      ..memory = 15
      ..reaction = 25
      ..inhibition = 18
      ..focus = 22
      ..concentration = 20;

    test('high performer → young age (18-25)', () {
      final age = CognitiveAgeService.computeAge(highPerformer());
      expect(age, lessThanOrEqualTo(25));
      expect(age, greaterThanOrEqualTo(18));
    });

    test('mid performer → middle age (26-50)', () {
      final age = CognitiveAgeService.computeAge(midPerformer());
      expect(age, lessThanOrEqualTo(50));
      expect(age, greaterThanOrEqualTo(26));
    });

    test('low performer → older age (50+)', () {
      final age = CognitiveAgeService.computeAge(lowPerformer());
      expect(age, greaterThanOrEqualTo(50));
    });

    test('age is clamped between 20 and 80', () {
      final maxed = CognitiveProfile()
        ..attention = 100
        ..memory = 100
        ..reaction = 100
        ..inhibition = 100
        ..focus = 100
        ..concentration = 100;
      expect(CognitiveAgeService.computeAge(maxed), 25);

      final zeroed = CognitiveProfile()
        ..attention = 0
        ..memory = 0
        ..reaction = 0
        ..inhibition = 0
        ..focus = 0
        ..concentration = 0;
      expect(CognitiveAgeService.computeAge(zeroed), 70);
    });

    test('age label keys are correct', () {
      expect(CognitiveAgeService.getAgeLabelKey(20), 'peak');
      expect(CognitiveAgeService.getAgeLabelKey(30), 'excellent');
      expect(CognitiveAgeService.getAgeLabelKey(40), 'good');
      expect(CognitiveAgeService.getAgeLabelKey(55), 'needsExercise');
      expect(CognitiveAgeService.getAgeLabelKey(70), 'needsAttention');
    });

    test('compareAges keys', () {
      expect(CognitiveAgeService.compareAgesKey(40, 35), 'youngerThanLast');
      expect(CognitiveAgeService.compareAgesKey(35, 38), 'olderThanLast');
      expect(CognitiveAgeService.compareAgesKey(35, 35), 'sameAsLast');
    });
  });
}
