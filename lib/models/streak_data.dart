import 'package:hive/hive.dart';

class StreakData extends HiveObject {
  int currentStreak;
  int longestStreak;
  int frozenDays;
  DateTime? lastLoginDate;
  /// Epoch day numbers of dates repaired via ad-watch reward.
  /// Each value = DateTime(year, month, day).millisecondsSinceEpoch ~/ 86400000.
  Set<int> repairedDateDays;
  /// Epoch day numbers the user actually checked in.
  /// Used by [repairDate] to recalculate streak continuity.
  Set<int> checkedInDays;

  StreakData({
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.frozenDays = 0,
    this.lastLoginDate,
    Set<int>? repairedDateDays,
    Set<int>? checkedInDays,
  })  : repairedDateDays = repairedDateDays ?? {},
        checkedInDays = checkedInDays ?? {};

  static int _epochDay(DateTime d) =>
      DateTime(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

  /// Called on app open. Returns true if streak was updated.
  bool checkIn(DateTime today) {
    final last = lastLoginDate;
    final todayDate = DateTime(today.year, today.month, today.day);
    final todayEpoch = _epochDay(todayDate);

    // Record this check-in for streak recalculation
    checkedInDays = {...checkedInDays, todayEpoch};

    // First time ever
    if (last == null) {
      currentStreak = 1;
      longestStreak = 1;
      lastLoginDate = todayDate;
      return true;
    }

    final lastDate = DateTime(last.year, last.month, last.day);
    final diff = todayDate.difference(lastDate).inDays;

    if (diff == 0) {
      // Same day, no update needed
      return false;
    }

    if (diff == 1) {
      // Consecutive day!
      currentStreak++;
      if (currentStreak > longestStreak) {
        longestStreak = currentStreak;
      }
      lastLoginDate = todayDate;
      return true;
    }

    if (diff > 1) {
      // Check if ALL gap days have been repaired via ad
      bool allGapsRepaired = true;
      for (int d = 1; d < diff; d++) {
        final gapDate = lastDate.add(Duration(days: d));
        if (!repairedDateDays.contains(_epochDay(gapDate))) {
          allGapsRepaired = false;
          break;
        }
      }

      if (allGapsRepaired) {
        // All gap days repaired → recalc from today so gap days count
        lastLoginDate = todayDate;
        _recalcStreak();
        return true;
      }

      // Streak broken! Check if we have a freeze
      if (frozenDays > 0) {
        frozenDays--;
        // Streak preserved
        currentStreak++;
        if (currentStreak > longestStreak) {
          longestStreak = currentStreak;
        }
        lastLoginDate = todayDate;
        return true;
      }

      // Reset
      currentStreak = 1;
      lastLoginDate = todayDate;
      return true;
    }

    return false;
  }

  /// Use a freeze to protect streak
  bool useFreeze() {
    if (frozenDays > 0) {
      frozenDays--;
      return true;
    }
    return false;
  }

  /// Repair a specific past date by watching an ad.
  /// Validates: date must be before today, not already repaired.
  /// On success: records the date and recalculates currentStreak by
  /// walking backwards from [lastLoginDate], counting consecutive days
  /// present in either [checkedInDays] or [repairedDateDays].
  bool repairDate(DateTime date, DateTime today) {
    final day = _epochDay(date);
    final todayDay = _epochDay(today);
    if (day >= todayDay) return false;
    if (repairedDateDays.contains(day)) return false;
    repairedDateDays = {...repairedDateDays, day};
    _recalcStreak();
    return true;
  }

  /// Walk backwards from [lastLoginDate], count consecutive days that
  /// were either real check-ins (checkedInDays) or repaired (repairedDateDays).
  void _recalcStreak() {
    if (lastLoginDate == null) return;
    int count = 0;
    var cursor = DateTime(
      lastLoginDate!.year, lastLoginDate!.month, lastLoginDate!.day,
    );
    while (true) {
      final e = _epochDay(cursor);
      if (checkedInDays.contains(e) || repairedDateDays.contains(e)) {
        count++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    currentStreak = count;
    if (currentStreak > longestStreak) longestStreak = currentStreak;
  }

  /// True when [date] has already been repaired via ad.
  bool isDateRepaired(DateTime date) =>
      repairedDateDays.contains(_epochDay(date));

/// Repair a single missed day by back-dating [lastLoginDate] to
  /// yesterday, then performing a normal check-in for today. Returns
  /// true when the repair was applied (i.e. the player was exactly
  /// one day behind). Called by the rewarded-ad "back-fill" button.
  bool repairMissedYesterday(DateTime today) {
    final last = lastLoginDate;
    if (last == null) return false;
    final todayDate = DateTime(today.year, today.month, today.day);
    final lastDate = DateTime(last.year, last.month, last.day);
    final diff = todayDate.difference(lastDate).inDays;
    if (diff != 2) return false;
    // Record yesterday as repaired so _recalcStreak() can count it
    final yesterdayDate = todayDate.subtract(const Duration(days: 1));
    repairedDateDays = {...repairedDateDays, _epochDay(yesterdayDate)};
    currentStreak++;
    if (currentStreak > longestStreak) longestStreak = currentStreak;
    lastLoginDate = todayDate;
    return true;
  }

  /// Add frozen days (from ad or purchase)
  void addFreeze(int days) {
    frozenDays += days;
  }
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
