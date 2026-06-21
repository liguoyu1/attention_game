import 'package:hive/hive.dart';
import 'level_data.dart';
import 'game_mode.dart';

class AdaptiveLevel {
  int recommendedLevel;
  int consecutiveHigh;
  int consecutiveLow;
  AdaptiveLevel({this.recommendedLevel = 1, this.consecutiveHigh = 0, this.consecutiveLow = 0});
}

class PlayerProgress extends HiveObject {
  /// Map from modeKey -> list of LevelData (index = level-1)
  final Map<String, List<LevelData>> levelProgress;
  final Map<String, AdaptiveLevel> adaptiveLevels = {};
  int totalGames;
  DateTime lastPlayed;
  int totalDailyGames;
  int totalDailyScore;

  PlayerProgress({
    Map<String, List<LevelData>>? levelProgress,
    this.totalGames = 0,
    DateTime? lastPlayed,
    this.totalDailyGames = 0,
    this.totalDailyScore = 0,
  })  : levelProgress = levelProgress ?? {},
        lastPlayed = lastPlayed ?? DateTime.now();

  /// Returns a new [PlayerProgress] that copies every field from `other`.
  ///
  /// `levelProgress` and `adaptiveLevels` are shallow-copied (new outer maps,
  /// same inner `LevelData` / `AdaptiveLevel` references) so callers can
  /// continue to mutate them without leaking state across instances.
  factory PlayerProgress.copyWith(PlayerProgress other) {
    final copy = PlayerProgress(
      levelProgress: Map<String, List<LevelData>>.from(other.levelProgress),
      totalGames: other.totalGames,
      lastPlayed: other.lastPlayed,
      totalDailyGames: other.totalDailyGames,
      totalDailyScore: other.totalDailyScore,
    );
    copy.adaptiveLevels.addAll(Map<String, AdaptiveLevel>.from(
      other.adaptiveLevels,
    ));
    return copy;
  }

  int get totalStars {
    int sum = 0;
    for (final list in levelProgress.values) {
      for (final ld in list) {
        sum += ld.stars;
      }
    }
    return sum;
  }

  int get completedLevels {
    int count = 0;
    for (final list in levelProgress.values) {
      count += list.where((ld) => ld.completed).length;
    }
    return count;
  }

  bool isLevelUnlocked(GameMode mode, int level) {
    if (level == 1) return true;
    final levels = getLevels(mode);
    if (level - 2 >= levels.length) return false;
    return levels[level - 2].completed;
  }

  int getStarsForMode(GameMode mode) {
    int sum = 0;
    for (final ld in getLevels(mode)) {
      sum += ld.stars;
    }
    return sum;
  }

  List<LevelData> getLevels(GameMode mode) {
    return levelProgress[mode.name] ?? [];
  }

  LevelData getOrCreateLevel(GameMode mode, int level) {
    final list = levelProgress.putIfAbsent(mode.name, () => []);
    while (list.length < level) {
      list.add(LevelData(modeKey: mode.name, level: list.length + 1));
    }
    return list[level - 1];
  }

  void recordGame(GameMode mode, int level, int score, double accuracy, {bool isDaily = false}) {
    totalGames++;
    lastPlayed = DateTime.now();
    if (isDaily) {
      totalDailyGames++;
      totalDailyScore += score;
    }
    final ld = getOrCreateLevel(mode, level);
    ld.updateResult(score, accuracy);
  }

  /// Ensure level 1 of every mode is always unlocked
  void ensureInitialUnlocks() {
    for (final mode in GameMode.values) {
      final ld = getOrCreateLevel(mode, 1);
      ld.unlocked = true;
    }
  }

  /// 旧数据迁移：锁定免费范围外的关卡（之前版本可能已解锁）
  void enforceFreeTier() {
    for (final mode in GameMode.values) {
      for (int lvl = mode.freeLevelCount + 1; lvl <= mode.totalLevels; lvl++) {
        final ld = getOrCreateLevel(mode, lvl);
        ld.unlocked = false;
      }
    }
  }

  Map<String, dynamic> toJson() => {
        'levelProgress': levelProgress.map(
          (k, v) => MapEntry(k, v.map((ld) => ld.toJson()).toList()),
        ),
        'totalGames': totalGames,
        'lastPlayed': lastPlayed.toIso8601String(),
        'totalDailyGames': totalDailyGames,
        'totalDailyScore': totalDailyScore,
      };

  /// Tolerant of both `Map<String, dynamic>` and `Map<dynamic, dynamic>`.
  ///
  /// Hive's binary reader emits the latter, so the previous version of
  /// this factory (which did `as Map<String, dynamic>?` and
  /// `as List<dynamic>` on every value) threw at runtime when the box
  /// already contained data. We now coerce keys to String and look at
  /// every value with `is` checks so a corrupt record degrades to empty
  /// data rather than crashing the app.
  factory PlayerProgress.fromJson(Map<String, dynamic> json) {
    final Map<String, List<LevelData>> progress = {};
    final lvlProgRaw = json['levelProgress'];
    if (lvlProgRaw is Map) {
      lvlProgRaw.forEach((k, v) {
        final key = k.toString();
        if (v is List) {
          progress[key] = v
              .whereType<Map>()
              .map((e) => LevelData.fromJson(
                    e.map((kk, vv) => MapEntry(kk.toString(), vv)),
                  ))
              .toList();
        }
      });
    }

    final pp = PlayerProgress(
      levelProgress: progress,
      totalGames: json['totalGames'] is int
          ? json['totalGames'] as int
          : int.tryParse(json['totalGames']?.toString() ?? '') ?? 0,
      lastPlayed: (json['lastPlayed'] is String)
          ? DateTime.tryParse(json['lastPlayed'] as String) ?? DateTime.now()
          : DateTime.now(),
      totalDailyGames: json['totalDailyGames'] is int
          ? json['totalDailyGames'] as int
          : int.tryParse(json['totalDailyGames']?.toString() ?? '') ?? 0,
      totalDailyScore: json['totalDailyScore'] is int
          ? json['totalDailyScore'] as int
          : int.tryParse(json['totalDailyScore']?.toString() ?? '') ?? 0,
    );
    pp.ensureInitialUnlocks();
    return pp;
  }
}

class PlayerProgressAdapter extends TypeAdapter<PlayerProgress> {
  @override
  final int typeId = 1;

  @override
  PlayerProgress read(BinaryReader reader) {
    try {
      final raw = reader.readMap();
      // `raw` is `Map<dynamic, dynamic>`; coerce keys to String before
      // handing off to the type-narrowed factory.
      return PlayerProgress.fromJson(
        raw.map((k, v) => MapEntry(k.toString(), v)),
      );
    } catch (e, s) {
      // Corrupted or older-format data: return a fresh default.
      // `catch (e, s)` catches both Exceptions and Errors (e.g. TypeError).
      // ignore: avoid_print
      print('PlayerProgressAdapter: failed to deserialize, resetting: $e\n$s');
      return PlayerProgress()..ensureInitialUnlocks();
    }
  }

  @override
  void write(BinaryWriter writer, PlayerProgress obj) {
    writer.writeMap(obj.toJson());
  }
}
