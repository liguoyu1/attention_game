import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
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

    // Auto check-in on build (app open)
    final now = DateTime.now();
    final updated = raw.checkIn(now);
    if (updated) {
      raw.save();
    }

    // Return the in-box object so subsequent `state` mutations persist via
    // `state.save()`. We use `state = state` (below) to nudge Riverpod's
    // state-change detection when needed.
    return raw;
  }

  /// Manually trigger a check-in (e.g., after watching an ad to recover)
  void checkIn() {
    final now = DateTime.now();
    final data = state;
    final updated = data.checkIn(now);
    if (updated) {
      // Persist the original (in-box) instance — `HiveObject.save()`
      // only works for objects already registered in a box.
      data.save();
    }
    // Always publish a NEW StreakData instance so Riverpod's
    // reference comparison sees a change and notifies downstream
    // listeners (notably `streakInfoProvider`, which drives the home
    // button's checked-in-today flag). Reassigning the same
    // HiveObject is a no-op because Notifier's `state =` setter
    // short-circuits on `==`.
    final fresh = StreakData(
      currentStreak: data.currentStreak,
      longestStreak: data.longestStreak,
      frozenDays: data.frozenDays,
      lastLoginDate: data.lastLoginDate,
    );
    final box = Hive.box<StreakData>('streak');
    box.put('streak', fresh);
    state = fresh;
  }

  /// Add freeze days (from rewarded ad or purchase)
  Future<void> addFreeze(int days) async {
    final data = state;
    data.addFreeze(days);
    await data.save();
    final box = Hive.box<StreakData>('streak');
    await box.put('streak', data);
    state = data;
  }

  /// Use a freeze to protect the streak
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

  /// Reward-ad flow: back-fill a single missed day, then perform a
  /// normal today check-in. Returns true when the repair actually
  /// changed something (i.e. yesterday was missed but the day
  /// before was checked).
  bool repairYesterdayWithAd() {
    final now = DateTime.now();
    final data = state;
    final repaired = data.repairMissedYesterday(now);
    if (!repaired) return false;
    data.checkIn(now);
    // Publish a new instance so Riverpod listeners (the home button
    // and the streakInfoProvider derived provider) actually rebuild.
    // Put the new instance into the box rather than calling
    // HiveObject.save() on it (save() requires the object to already
    // be in a box).
    final fresh = StreakData(
      currentStreak: data.currentStreak,
      longestStreak: data.longestStreak,
      frozenDays: data.frozenDays,
      lastLoginDate: data.lastLoginDate,
    );
    final box = Hive.box<StreakData>('streak');
    box.put('streak', fresh);
    state = fresh;
    return true;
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
    return diff == 2;
  }

  /// Reset streak (only for testing)
  Future<void> reset() async {
    final fresh = StreakData();
    final box = Hive.box<StreakData>('streak');
    await box.put('streak', fresh);
    state = fresh;
  }

  /// Debug: set streak to simulate N days of continuous check-in.
  /// Sets currentStreak=N, longestStreak=max(N, current), and back-dates
  /// lastLoginDate so the next manual checkIn will be N+1.
  Future<void> debugSetStreak(int days) async {
    final now = DateTime.now();
    final box = Hive.box<StreakData>('streak');
    final fresh = StreakData(
      currentStreak: days,
      longestStreak: days > state.longestStreak ? days : state.longestStreak,
      frozenDays: state.frozenDays,
      // Back-date so next checkIn today won't auto-trigger
      lastLoginDate: DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: 1)),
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

  // Which weekdays this week were checked in.
  // Walk backward from lastCheckinDate, marking each day that falls in this week.
  final todayDate = DateTime(now.year, now.month, now.day);
  final weekdayNow = now.weekday - 1; // 0=Mon..6=Sun
  final mondayDate = todayDate.subtract(Duration(days: weekdayNow));

  final checkedWeekdays = <int>{};
  int streakInWeek = 0;
  if (data.currentStreak > 0) {
    final lastCheckinDate = checkedInToday
        ? todayDate
        : todayDate.subtract(const Duration(days: 1));
    for (int d = 0; d < data.currentStreak; d++) {
      final date = lastCheckinDate.subtract(Duration(days: d));
      if (date.isBefore(mondayDate)) break;
      final idx = date.weekday - 1;
      if (idx >= 0 && idx <= 6) {
        checkedWeekdays.add(idx);
      }
    }
  }
  // Count checked days this week
  streakInWeek = checkedWeekdays.length;

  return StreakInfo(
    currentStreak: data.currentStreak,
    longestStreak: data.longestStreak,
    frozenDays: data.frozenDays,
    checkedInToday: checkedInToday,
    currentStreakInWeek: streakInWeek,
    checkedWeekdays: checkedWeekdays,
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
  final bool canRepairYesterday; // true when yesterday was missed

  StreakInfo({
    required this.currentStreak,
    required this.longestStreak,
    required this.frozenDays,
    required this.checkedInToday,
    this.currentStreakInWeek = 0,
    this.checkedWeekdays = const {},
    this.canRepairYesterday = false,
  });
}
