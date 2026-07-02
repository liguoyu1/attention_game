import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../models/streak_data.dart';

class StreakNotifier extends Notifier<StreakData> {
  @override
  StreakData build() {
    final box = Hive.box<StreakData>('streak');
    final raw = box.get('streak');
    if (raw == null) {
      final fresh = StreakData();
      box.put('streak', fresh);
      return fresh;
    }
    return raw;
  }

  void checkIn() {
    final now = DateTime.now();
    final data = state;
    final updated = data.checkIn(now);
    if (updated) data.save();
    final fresh = StreakData(
      currentStreak: data.currentStreak,
      longestStreak: data.longestStreak,
      frozenDays: data.frozenDays,
      lastLoginDate: data.lastLoginDate,
      repairedDateDays: data.repairedDateDays,
      checkedInDays: data.checkedInDays,
    );
    final box = Hive.box<StreakData>('streak');
    box.put('streak', fresh);
    state = fresh;
  }

  Future<void> addFreeze(int days) async {
    final data = state;
    data.addFreeze(days);
    await data.save();
    final box = Hive.box<StreakData>('streak');
    await box.put('streak', data);
    state = data;
  }

  Future<bool> useFreeze() async {
    final data = state;
    final ok = data.useFreeze();
    if (ok) {
      await data.save();
      final box = Hive.box<StreakData>('streak');
      await box.put('streak', data);
      state = data;
    }
    return ok;
  }

  /// Legacy: repair yesterday + checkIn today. Delegate to per-date
  /// repair when possible, else try backwards-compat repairMissedYesterday.
  bool repairYesterdayWithAd() {
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));
    // Try new per-date repair first
    final data = state;
    if (data.repairDate(yesterday, now)) {
      // Repair succeeded — now checkIn for today
      data.checkIn(now);
    } else {
      // Already repaired or no gap — fallback to old logic
      final repaired = data.repairMissedYesterday(now);
      if (repaired) {
        data.checkIn(now);
      } else {
        data.frozenDays++;
      }
    }
    final fresh = StreakData(
      currentStreak: data.currentStreak,
      longestStreak: data.longestStreak,
      frozenDays: data.frozenDays,
      lastLoginDate: data.lastLoginDate,
      repairedDateDays: data.repairedDateDays,
      checkedInDays: data.checkedInDays,
    );
    final box = Hive.box<StreakData>('streak');
    box.put('streak', fresh);
    state = fresh;
    return true;
  }

  /// Repair a specific date by watching an ad. Returns true when
  /// the repair actually granted a streak day.
  bool repairDateWithAd(DateTime date) {
    final now = DateTime.now();
    final data = state;
    final ok = data.repairDate(date, now);
    if (ok) {
      final fresh = StreakData(
        currentStreak: data.currentStreak,
        longestStreak: data.longestStreak,
        frozenDays: data.frozenDays,
        lastLoginDate: data.lastLoginDate,
        repairedDateDays: data.repairedDateDays,
      checkedInDays: data.checkedInDays,
      );
      final box = Hive.box<StreakData>('streak');
      box.put('streak', fresh);
      state = fresh;
      return true;
    }
    return false;
  }

  /// True when the player has not checked in today AND missed exactly
  /// one day (yesterday). This is the eligibility for the
  /// "watch an ad to back-fill yesterday" CTA.
  bool get canRepairYesterday {
    final data = state;
    final last = data.lastLoginDate;
    if (last == null) return false;
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    final lastDate = DateTime(last.year, last.month, last.day);
    final diff = todayDate.difference(lastDate).inDays;
    return diff == 2 && !data.isDateRepaired(now.subtract(const Duration(days: 1)));
  }

  Future<void> reset() async {
    final fresh = StreakData();
    final box = Hive.box<StreakData>('streak');
    await box.put('streak', fresh);
    state = fresh;
  }

  Future<void> debugSetStreak(int days) async {
    final now = DateTime.now();
    final box = Hive.box<StreakData>('streak');
    final fresh = StreakData(
      currentStreak: days,
      longestStreak: days > state.longestStreak ? days : state.longestStreak,
      frozenDays: state.frozenDays,
      repairedDateDays: state.repairedDateDays,
      checkedInDays: state.checkedInDays,
      lastLoginDate: DateTime(now.year, now.month, now.day)
          .subtract(const Duration(days: 2)),
    );
    await box.put('streak', fresh);
    state = fresh;
  }
}

final streakProvider = NotifierProvider<StreakNotifier, StreakData>(
  StreakNotifier.new,
);

/// Derived provider: streak display info
final streakInfoProvider = Provider<StreakInfo>((ref) {
  final data = ref.watch(streakProvider);
  final now = DateTime.now();
  final last = data.lastLoginDate;

  bool checkedInToday = false;
  if (last != null) {
    final lastDate = DateTime(last.year, last.month, last.day);
    final todayDate = DateTime(now.year, now.month, now.day);
    checkedInToday = lastDate == todayDate;
  }

  final todayDate = DateTime(now.year, now.month, now.day);
  final weekdayNow = now.weekday - 1;
  final mondayDate = todayDate.subtract(Duration(days: weekdayNow));

  final checkedWeekdays = <int>{};
  int streakInWeek = 0;

  // Mark consecutive streak days ending at lastLoginDate
  if (last != null && data.currentStreak > 0) {
    final lastDate = DateTime(last.year, last.month, last.day);
    for (int d = 0; d < data.currentStreak; d++) {
      final date = lastDate.subtract(Duration(days: d));
      if (date.isBefore(mondayDate)) break;
      if (date.isAfter(todayDate)) continue;
      checkedWeekdays.add(date.weekday - 1);
    }
  }

  // Mark repaired dates that fall in this week
  for (final epochDay in data.repairedDateDays) {
    final date = DateTime.fromMillisecondsSinceEpoch(epochDay * 86400000);
    if (date.isBefore(mondayDate)) continue;
    if (date.isAfter(todayDate)) continue;
    checkedWeekdays.add(date.weekday - 1);
  }
  streakInWeek = checkedWeekdays.length;

  // This week's missing past days (not checked in, not repaired, not future)
  final missedThisWeek = <int>{};
  for (int i = 0; i < weekdayNow; i++) {
    if (!checkedWeekdays.contains(i)) missedThisWeek.add(i);
  }

  return StreakInfo(
    currentStreak: data.currentStreak,
    longestStreak: data.longestStreak,
    frozenDays: data.frozenDays,
    checkedInToday: checkedInToday,
    currentStreakInWeek: streakInWeek,
    checkedWeekdays: checkedWeekdays,
    missedThisWeek: missedThisWeek,
    canRepairYesterday: !checkedInToday &&
        last != null &&
        DateTime(now.year, now.month, now.day)
                .difference(DateTime(last.year, last.month, last.day))
                .inDays ==
            2,
  );
});

class StreakInfo {
  final int currentStreak;
  final int longestStreak;
  final int frozenDays;
  final bool checkedInToday;
  final int currentStreakInWeek;
  final Set<int> checkedWeekdays; // 0=Mon..6=Sun
  final Set<int> missedThisWeek;  // weekday idx missed this week, can be repaired
  final bool canRepairYesterday;

  StreakInfo({
    required this.currentStreak,
    required this.longestStreak,
    required this.frozenDays,
    required this.checkedInToday,
    this.currentStreakInWeek = 0,
    this.checkedWeekdays = const {},
    this.missedThisWeek = const {},
    this.canRepairYesterday = false,
  });
}
