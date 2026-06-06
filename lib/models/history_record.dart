import 'package:hive/hive.dart';
import 'game_mode.dart';

class HistoryRecord extends HiveObject {
  final String modeKey;
  final int level;
  final int score;
  final double accuracy;
  final int stars;
  final DateTime date;
  final int durationSeconds;
  final bool isDaily;

  HistoryRecord({
    required this.modeKey,
    required this.level,
    required this.score,
    required this.accuracy,
    required this.stars,
    required this.date,
    this.durationSeconds = 0,
    this.isDaily = false,
  });

  GameMode? get mode {
    try {
      return GameMode.values.firstWhere((m) => m.name == modeKey);
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> toJson() => {
        'modeKey': modeKey,
        'level': level,
        'score': score,
        'accuracy': accuracy,
        'stars': stars,
        'date': date.toIso8601String(),
        'durationSeconds': durationSeconds,
        'isDaily': isDaily,
      };

  factory HistoryRecord.fromJson(Map<String, dynamic> json) => HistoryRecord(
        modeKey: json['modeKey'] as String,
        level: json['level'] as int,
        score: json['score'] as int,
        accuracy: (json['accuracy'] as num).toDouble(),
        stars: json['stars'] as int,
        date: DateTime.parse(json['date'] as String),
        durationSeconds: json['durationSeconds'] as int? ?? 0,
        isDaily: json['isDaily'] as bool? ?? false,
      );
}

class HistoryRecordAdapter extends TypeAdapter<HistoryRecord> {
  @override
  final int typeId = 2;

  @override
  HistoryRecord read(BinaryReader reader) {
    return HistoryRecord.fromJson(reader.readMap().cast<String, dynamic>());
  }

  @override
  void write(BinaryWriter writer, HistoryRecord obj) {
    writer.writeMap(obj.toJson());
  }
}
