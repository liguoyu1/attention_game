import 'package:flutter_test/flutter_test.dart';
import 'package:attention_forge/models/player_progress.dart';
import 'package:attention_forge/models/game_mode.dart';
import 'dart:convert';

/// Regression tests for PlayerProgress Hive deserialization.
///
/// Hive's binary reader decodes objects as `Map<dynamic, dynamic>`,
/// NOT `Map<String, dynamic>`. The previous `fromJson` impl used a
/// direct `as Map<String, dynamic>?` cast that threw at runtime,
/// which manifested as a white-screen on app launch when the box
/// was first opened.
void main() {
  group('PlayerProgress fromJson — Hive interop', () {
    test('survives Map<dynamic, dynamic> input (as Hive emits)', () {
      // Simulate what Hive gives us after a round-trip:
      //   jsonEncode → decode back into a Map whose keys are dynamic
      final encoded = jsonEncode({
        'levelProgress': {
          'quickTap': [
            {
              'modeKey': 'quickTap',
              'level': 1,
              'stars': 3,
              'highScore': 1234,
              'bestAccuracy': 0.95,
              'gamesPlayed': 1,
              'unlocked': true,
            }
          ]
        },
        'totalGames': 1,
        'lastPlayed': DateTime.now().toIso8601String(),
      });
      final dynamicDecoded = jsonDecode(encoded) as Map; // Map<dynamic, dynamic>

      // The act that used to throw:
      final restored = PlayerProgress.fromJson(
        Map<String, dynamic>.from(dynamicDecoded),
      );

      expect(restored.totalGames, 1);
      expect(restored.isLevelUnlocked(GameMode.quickTap, 1), true);
    });

    test('handles missing levelProgress field gracefully', () {
      final dynamicDecoded = jsonDecode(jsonEncode({
        'totalGames': 0,
        'lastPlayed': DateTime.now().toIso8601String(),
      })) as Map;

      final restored = PlayerProgress.fromJson(
        Map<String, dynamic>.from(dynamicDecoded),
      );
      expect(restored.totalGames, 0);
      // Even with no data, level 1 should be unlocked via ensureInitialUnlocks.
      expect(restored.isLevelUnlocked(GameMode.quickTap, 1), true);
    });

    test('handles empty levelProgress map', () {
      final dynamicDecoded = jsonDecode(jsonEncode({
        'levelProgress': <String, dynamic>{},
        'totalGames': 0,
        'lastPlayed': DateTime.now().toIso8601String(),
      })) as Map;

      final restored = PlayerProgress.fromJson(
        Map<String, dynamic>.from(dynamicDecoded),
      );
      expect(restored.totalGames, 0);
    });
  });
}
