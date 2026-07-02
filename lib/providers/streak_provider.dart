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
    final updated = state.checkIn(now);
    _save(updated);
  }

  Future<void> addFreeze(int days) async {
    _save(state.addFreeze(days));
  }

  Future<bool> useFreeze() async {
    final s = state.useFreeze();
    if (s != state) _save(s);
    return s != state;
  }

  /// Show ad to repair a specific missed date. Returns true on repair.
  bool repairDateWithAd(DateTime date) {
    final now = DateTime.now();
    final s = state.repairDate(date, now);
    if (s == state) return false;
    _save(s);
    return true;
  }

  Future<void> reset() async {
    _save(StreakData());
  }

  Future<void> debugSetStreak(int days) async {
    final now = DateTime.now();
    final todayEpoch = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch ~/ 86400000;
    final checked = <int>{todayEpoch};
    // Fill backwards so streak
    for (int i = 1; i < days; i++) {
      checked.add(todayEpoch - i);
    }
    final fresh = StreakData(
      currentStreak: days,
      longestStreak: days > state.longestStreak ? days : state.longestStreak,
      frozenDays: state.frozenDays,
      checkedInDays: checked,
      lastLoginDate: DateTime(now.year, now.month, now.day),
    );
    _save(fresh);
  }

  void _save(StreakData data) {
    final box = Hive.box<StreakData>('streak');
    box.put('streak', data);
    state = data;
  }
}

final streakProvider = NotifierProvider<StreakNotifier, StreakData>(
  StreakNotifier.new,
);

/// Derived provider: streak display info for UI.
final streakInfoProvider = Provider<StreakInfo>((ref) {
  final data = ref.watch(streakProvider);
  final now = DateTime.now();
  final todayDate = DateTime(now.year, now.month, now.day);
  final todayEpoch = data.checkedInDays.contains(
    todayDate.millisecondsSinceEpoch ~/ 86400000,
  );

  final weekdayNow = now.weekday - 1;
  final mondayDate = todayDate.subtract(Duration(days: weekdayNow));

  // Build checkedWeekdays from checkedInDays + repairedDateDays
  final checkedWeekdays = <int>{};
  for (final epochDay in data.checkedInDays) {
    final date = DateTime.fromMillisecondsSinceEpoch(epochDay * 86400000);
    if (date.isBefore(mondayDate)) continue;
    if (date.isAfter(todayDate)) continue;
    checkedWeekdays.add(date.weekday - 1);
  }
  for (final epochDay in data.repairedDateDays) {
    final date = DateTime.fromMillisecondsSinceEpoch(epochDay * 86400000);
    if (date.isBefore(mondayDate)) continue;
    if (date.isAfter(todayDate)) continue;
    checkedWeekdays.add(date.weekday - 1);
  }

  final missedThisWeek = <int>{};
  for (int i = 0; i < weekdayNow; i++) {
    if (!checkedWeekdays.contains(i)) missedThisWeek.add(i);
  }

  final canRepairYesterday = !todayEpoch &&
      data.lastLoginDate != null &&
      todayDate.difference(
        DateTime(data.lastLoginDate!.year, data.lastLoginDate!.month,
            data.lastLoginDate!.day),
      ).inDays ==
          2;

  return StreakInfo(
    currentStreak: data.currentStreak,
    longestStreak: data.longestStreak,
    frozenDays: data.frozenDays,
    checkedInToday: todayEpoch,
    currentStreakInWeek: checkedWeekdays.length,
    checkedWeekdays: checkedWeekdays,
    missedThisWeek: missedThisWeek,
    canRepairYesterday: canRepairYesterday,
  );
});

class StreakInfo {
  final int currentStreak;
  final int longestStreak;
  final int frozenDays;
  final bool checkedInToday;
  final int currentStreakInWeek;
  final Set<int> checkedWeekdays;
  final Set<int> missedThisWeek;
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
