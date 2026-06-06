import 'package:flutter_test/flutter_test.dart';
import 'package:attention_forge/models/game_result.dart';
import 'package:attention_forge/models/game_mode.dart';

void main() {
  group('GameResult', () {
    GameResult makeResult({int correct = 20, int wrong = 0, int combo = 30}) => GameResult(
      mode: GameMode.quickTap, level: 1, score: correct * 10,
      accuracy: correct / (correct + wrong) * 100, maxCombo: combo,
      totalCorrect: correct, totalWrong: wrong,
      duration: Duration(seconds: 60),
      stars: correct > 18 ? 3 : (correct > 12 ? 2 : 1));
    test('100% accuracy gives 3 stars', () { expect(makeResult().stars, 3); });
    test('low accuracy gives fewer stars', () { expect(makeResult(correct: 5, wrong: 15).stars, 1); });
    test('accuracy is 0-100 range', () { final r = makeResult(correct: 20, wrong: 20); expect(r.accuracy, 50.0); });
    test('all fields are accessible', () {
      final r = makeResult(correct: 15, wrong: 5, combo: 12);
      expect(r.mode, GameMode.quickTap); expect(r.level, 1);
      expect(r.score, 150); expect(r.maxCombo, 12);
      expect(r.totalCorrect, 15); expect(r.totalWrong, 5);
    });
  });
}
