import 'package:hive/hive.dart';

class StreakData extends HiveObject {
  int currentStreak;
  int longestStreak;
  int frozenDays;
  DateTime? lastLoginDate;

  StreakData({
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.frozenDays = 0,
    this.lastLoginDate,
  });

  /// Called on app open. Returns true if streak was updated.
  bool checkIn(DateTime today) {
    final last = lastLoginDate;
    final todayDate = DateTime(today.year, today.month, today.day);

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

  /// Repair a single missed day by back-dating `lastLoginDate` to
  /// yesterday, then performing a normal check-in for today. Returns
  /// true when the repair was applied (i.e. the player was exactly
  /// one day behind). Called by the rewarded-ad "back-fill" button.
  bool repairMissedYesterday(DateTime today) {
    final last = lastLoginDate;
    if (last == null) return false;
    final todayDate = DateTime(today.year, today.month, today.day);
    final lastDate = DateTime(last.year, last.month, last.day);
    final diff = todayDate.difference(lastDate).inDays;
    if (diff != 2) return false; // only valid when exactly 1 day behind
    // Increment streak for yesterday (the missed day)
    currentStreak++;
    if (currentStreak > longestStreak) longestStreak = currentStreak;
    // Move lastLogin to yesterday so the next checkIn(today) sees
    // diff == 1 and adds today's day as well.
    lastLoginDate = lastDate.add(const Duration(days: 1));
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
    );
  }

  @override
  void write(BinaryWriter writer, StreakData obj) {
    writer.writeMap({
      0: obj.currentStreak,
      1: obj.longestStreak,
      2: obj.frozenDays,
      3: obj.lastLoginDate?.millisecondsSinceEpoch,
    });
  }
}
