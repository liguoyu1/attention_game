import 'package:hive/hive.dart';
import 'game_mode.dart';

class LevelData extends HiveObject {
  final String modeKey;
  final int level;
  int stars;
  int highScore;
  double bestAccuracy;
  int gamesPlayed;
  bool unlocked;

  LevelData({
    required this.modeKey,
    required this.level,
    this.stars = 0,
    this.highScore = 0,
    this.bestAccuracy = 0.0,
    this.gamesPlayed = 0,
    this.unlocked = false,
  });

  GameMode get mode => GameMode.values.firstWhere((m) => m.name == modeKey);

  bool get completed => stars >= 1;
  bool get perfected => stars >= 3;

  void updateResult(int score, double accuracy) {
    gamesPlayed++;
    if (score > highScore) highScore = score;
    if (accuracy > bestAccuracy) bestAccuracy = accuracy;
  }

  void setStars(int newStars) {
    if (newStars > stars) stars = newStars;
  }

  Map<String, dynamic> toJson() => {
        'modeKey': modeKey,
        'level': level,
        'stars': stars,
        'highScore': highScore,
        'bestAccuracy': bestAccuracy,
        'gamesPlayed': gamesPlayed,
        'unlocked': unlocked,
      };

  /// Tolerant of dynamic-keyed maps (Hive) and missing fields.
  /// Falls back to defaults on any malformed input — never throws.
  factory LevelData.fromJson(Map<dynamic, dynamic> json) {
    String s(String key) => json[key]?.toString() ?? '';
    int i(String key) {
      final v = json[key];
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse(v?.toString() ?? '') ?? 0;
    }

    double d(String key) {
      final v = json[key];
      if (v is num) return v.toDouble();
      return double.tryParse(v?.toString() ?? '') ?? 0.0;
    }

    bool b(String key) {
      final v = json[key];
      if (v is bool) return v;
      if (v is String) return v.toLowerCase() == 'true';
      return v != null;
    }

    return LevelData(
      modeKey: s('modeKey'),
      level: i('level').clamp(1, 20),
      stars: i('stars').clamp(0, 3),
      highScore: i('highScore'),
      bestAccuracy: d('bestAccuracy').clamp(0.0, 1.0),
      gamesPlayed: i('gamesPlayed'),
      unlocked: b('unlocked'),
    );
  }
}

class LevelDataAdapter extends TypeAdapter<LevelData> {
  @override
  final int typeId = 0;

  @override
  LevelData read(BinaryReader reader) {
    try {
      final raw = reader.readMap();
      return LevelData.fromJson(
        raw.map((k, v) => MapEntry(k.toString(), v)),
      );
    } catch (e, s) {
      // Corrupt record — return a minimal LevelData so the rest of the
      // app can keep loading. The factory is given a degenerate map that
      // will fall back to default field values.
      // ignore: avoid_print
      print('LevelDataAdapter: failed to deserialize, returning default: $e\n$s');
      return LevelData(modeKey: 'unknown', level: 1);
    }
  }

  @override
  void write(BinaryWriter writer, LevelData obj) {
    writer.writeMap(obj.toJson());
  }
}
