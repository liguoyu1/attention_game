import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/game_mode.dart';
import '../services/api_client.dart';

class LeaderboardEntry {
  final String modeKey;
  final int score;
  final double accuracy;
  final int stars;
  final int level;
  final DateTime date;
  final String playerName;
  final String playerId;
  final bool isMe;

  LeaderboardEntry({
    required this.modeKey,
    required this.score,
    required this.accuracy,
    required this.stars,
    required this.level,
    required this.date,
    this.playerName = '我',
    this.playerId = '',
    this.isMe = false,
  });

  Map<String, dynamic> toJson() => {
        'modeKey': modeKey,
        'score': score,
        'accuracy': accuracy,
        'stars': stars,
        'level': level,
        'date': date.toIso8601String(),
        'playerName': playerName,
        'playerId': playerId,
        'isMe': isMe,
      };

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) =>
      LeaderboardEntry(
        modeKey: json['modeKey'] as String? ?? '',
        score: (json['score'] as num).toInt(),
        accuracy: (json['accuracy'] as num).toDouble(),
        stars: (json['stars'] as num).toInt(),
        level: (json['level'] as num).toInt(),
        date: json['date'] != null
            ? DateTime.parse(json['date'] as String)
            : DateTime.now(),
        playerName: json['playerName'] as String? ?? '我',
        playerId: json['playerId'] as String? ?? '',
        isMe: json['isMe'] as bool? ?? false,
      );

  factory LeaderboardEntry.fromServer(Map<String, dynamic> json) =>
      LeaderboardEntry(
        modeKey: json['mode'] as String? ?? '',
        score: (json['score'] as num).toInt(),
        accuracy: (json['accuracy'] as num).toDouble(),
        stars: (json['stars'] as num).toInt(),
        level: (json['level'] as num).toInt(),
        date: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'] as String)
            : DateTime.now(),
        playerName: '玩家',
        playerId: json['playerId'] as String? ?? '',
        isMe: json['isMe'] as bool? ?? false,
      );
}

class LeaderboardNotifier
    extends Notifier<Map<String, List<LeaderboardEntry>>> {
  static const int maxEntries = 10;

  final ApiClient _api = ApiClient();

  @override
  Map<String, List<LeaderboardEntry>> build() {
    // Load from local Hive cache
    final box = Hive.box('leaderboard');
    final result = <String, List<LeaderboardEntry>>{};
    for (final mode in GameMode.values) {
      final stored = box.get(mode.name);
      if (stored != null && stored is List) {
        result[mode.name] = (stored).map((e) {
          if (e is LeaderboardEntry) return e;
          if (e is Map) return LeaderboardEntry.fromJson(e.cast<String, dynamic>());
          return LeaderboardEntry.fromJson(Map<String, dynamic>.from(e));
        }).toList();
      } else {
        result[mode.name] = [];
      }
    }
    return result;
  }

  List<LeaderboardEntry> getForMode(GameMode mode) =>
      state[mode.name] ?? [];

  /// Fetch remote leaderboard and merge with local
  Future<List<LeaderboardEntry>> fetchRemote(GameMode mode) async {
    try {
      final data = await _api.getLeaderboard(mode);
      final entries = (data['entries'] as List?)
              ?.map((e) =>
                  LeaderboardEntry.fromServer(e as Map<String, dynamic>))
              .toList() ??
          [];

      // Cache locally
      final box = Hive.box('leaderboard');
      await box.put(mode.name, entries.map((e) => e.toJson()).toList());

      // Update state
      final newState = Map<String, List<LeaderboardEntry>>.from(state);
      newState[mode.name] = entries;
      state = newState;

      return entries;
    } catch (e) {
      debugPrint('LeaderboardNotifier: failed to fetch remote: $e');
      return getForMode(mode);
    }
  }

  Future<void> submitScore(
      GameMode mode, int score, double accuracy, int stars, int level) async {
    // Submit to remote
    try {
      final result = await _api.submitScore(
        mode: mode,
        score: score,
        accuracy: accuracy,
        stars: stars,
        level: level,
      );
      final rank = result['rank'] as int?;
      debugPrint('LeaderboardNotifier: submitted, rank=$rank');

      // Refresh leaderboard
      await fetchRemote(mode);
    } catch (e) {
      debugPrint('LeaderboardNotifier: submit failed, saving locally: $e');
      // Fallback: save locally
      _saveLocal(mode, score, accuracy, stars, level);
    }
  }

  void _saveLocal(
      GameMode mode, int score, double accuracy, int stars, int level) {
    final entry = LeaderboardEntry(
      modeKey: mode.name,
      score: score,
      accuracy: accuracy,
      stars: stars,
      level: level,
      date: DateTime.now(),
      isMe: true,
    );

    final entries = List<LeaderboardEntry>.from(getForMode(mode))
      ..add(entry)
      ..sort((a, b) => b.score.compareTo(a.score));

    final trimmed = entries.take(maxEntries).toList();

    final box = Hive.box('leaderboard');
    box.put(mode.name, trimmed.map((e) => e.toJson()).toList());

    final newState = Map<String, List<LeaderboardEntry>>.from(state);
    newState[mode.name] = trimmed;
    state = newState;
  }
}

final leaderboardProvider = NotifierProvider<
    LeaderboardNotifier, Map<String, List<LeaderboardEntry>>>(
  LeaderboardNotifier.new,
);
