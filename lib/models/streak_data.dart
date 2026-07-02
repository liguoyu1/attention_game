import 'package:hive/hive.dart';

/// Immutable streak state. Every mutation returns a new copy.
class StreakData extends HiveObject {
  final int currentStreak;
  final int longestStreak;
  final int frozenDays;
  final DateTime? lastLoginDate;
  /// Epoch day numbers (= msSinceEpoch ~/ 86400000) the user checked in.
  final Set<int> checkedInDays;
  /// Epoch day numbers repaired via ad-watch.
  final Set<int> repairedDateDays;

  StreakData({
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.frozenDays = 0,
    this.lastLoginDate,
    Set<int>? checkedInDays,
    Set<int>? repairedDateDays,
  })  : checkedInDays = checkedInDays ?? {},
        repairedDateDays = repairedDateDays ?? {};

  static int _epochDay(DateTime d) =>
      DateTime(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

  /// Record a check-in for [today], recalculates streak from today backward.
  StreakData checkIn(DateTime today) {
    final todayDate = DateTime(today.year, today.month, today.day);
    final todayEpoch = _epochDay(todayDate);
    final newChecked = {...checkedInDays, todayEpoch};
    final streak = _calcStreakFrom(todayDate, newChecked, repairedDateDays);
    return StreakData(
      currentStreak: streak,
      longestStreak: streak > longestStreak ? streak : longestStreak,
      frozenDays: frozenDays,
      lastLoginDate: todayDate,
      checkedInDays: newChecked,
      repairedDateDays: repairedDateDays,
    );
  }

  /// Repair [date] via ad. [date] must be before today, not already repaired.
  StreakData repairDate(DateTime date, DateTime today) {
    final day = _epochDay(date);
    final todayDay = _epochDay(today);
    if (day >= todayDay) return this;
    if (repairedDateDays.contains(day)) return this;
    final newRepaired = {...repairedDateDays, day};
    final refDate = lastLoginDate ?? today;
    final refDay = DateTime(refDate.year, refDate.month, refDate.day);
    final streak = _calcStreakFrom(refDay, checkedInDays, newRepaired);
    return StreakData(
      currentStreak: streak,
      longestStreak: streak > longestStreak ? streak : longestStreak,
      frozenDays: frozenDays,
      lastLoginDate: lastLoginDate,
      checkedInDays: checkedInDays,
      repairedDateDays: newRepaired,
    );
  }

  /// Walk backwards from [refDay], count consecutive days
  /// present in [checkedInDays] ∪ [repairedDateDays].
  static int _calcStreakFrom(
    DateTime refDay,
    Set<int> checkedInDays,
    Set<int> repairedDateDays,
  ) {
    int count = 0;
    var cursor = refDay;
    while (true) {
      final e = _epochDay(cursor);
      if (checkedInDays.contains(e) || repairedDateDays.contains(e)) {
        count++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return count;
  }

  StreakData useFreeze() {
    if (frozenDays <= 0) return this;
    return StreakData(
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      frozenDays: frozenDays - 1,
      lastLoginDate: lastLoginDate,
      checkedInDays: checkedInDays,
      repairedDateDays: repairedDateDays,
    );
  }

  StreakData addFreeze(int days) {
    return StreakData(
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      frozenDays: frozenDays + days,
      lastLoginDate: lastLoginDate,
      checkedInDays: checkedInDays,
      repairedDateDays: repairedDateDays,
    );
  }

  bool isDateRepaired(DateTime date) =>
      repairedDateDays.contains(_epochDay(date));
}

class StreakDataAdapter extends TypeAdapter<StreakData> {
  @override
  final int typeId = 203;

  @override
  StreakData read(BinaryReader reader) {
    final map = reader.readMap().cast<int, dynamic>();
    return StreakData(
      currentStreak: map[0] as int? ?? 0,
      longestStreak: map[1] as int? ?? 0,
      frozenDays: map[2] as int? ?? 0,
      lastLoginDate: map[3] != null
          ? DateTime.fromMillisecondsSinceEpoch(map[3] as int)
          : null,
      repairedDateDays: (map[4] as List?)?.cast<int>().toSet() ?? {},
      checkedInDays: (map[5] as List?)?.cast<int>().toSet() ?? {},
    );
  }

  @override
  void write(BinaryWriter writer, StreakData obj) {
    writer.writeMap({
      0: obj.currentStreak,
      1: obj.longestStreak,
      2: obj.frozenDays,
      3: obj.lastLoginDate?.millisecondsSinceEpoch,
      4: obj.repairedDateDays.toList(),
      5: obj.checkedInDays.toList(),
    });
  }
}
