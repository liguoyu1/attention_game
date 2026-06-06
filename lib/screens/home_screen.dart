import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants.dart';
import '../models/game_mode.dart';
import '../providers/cognitive_provider.dart';
import '../providers/daily_provider.dart';
import '../providers/progress_provider.dart';
import '../providers/streak_provider.dart';
import '../providers/subscription_provider.dart';
import '../services/cognitive_age.dart';
import '../services/ad_service.dart';
import '../widgets/mode_card.dart';
import '../widgets/daily_card.dart';
import '../widgets/assessment_card.dart';
import '../widgets/banner_ad_widget.dart';
import '../i18n/app_localizations.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    // Watch all providers that need real-time sync
    final progress = ref.watch(progressProvider);
    final streak = ref.watch(streakProvider);
    final profile = ref.watch(cognitiveProfileProvider);
    final daily = ref.watch(dailyProvider);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Header ──
              _HomeHeader(),
              const SizedBox(height: 16),
              // ── 脑年龄卡片 ──
              const _BrainAgeCard(),
              const SizedBox(height: 12),
              // ── 战绩卡片 ──
              _StatsBar(),
              const SizedBox(height: 12),
              // ── Streak 打卡 ──
              const _CompactStreakCard(),
              const SizedBox(height: 12),
              // ── 每日挑战 ──
              const DailyCard(),
              const SizedBox(height: 12),
              // ── 能力测评 ──
              const AssessmentCard(),
              const SizedBox(height: 16),
// ── Banner 广告 ──
              const BannerAdWidget(),
              const SizedBox(height: 20),
              // ── 训练模式标题 ──
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  l.trainingModes,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              const SizedBox(height: 10),
              // ── 训练模式列表 ──
              ...GameMode.values.map((mode) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ModeCard(mode: mode),
                  )),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Header ────────────────────────────────────────────────────

class _HomeHeader extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            AppLocalizations.of(context)!.homeTitle,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
              letterSpacing: -0.3,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        _HeaderIconButton(
          icon: Icons.shopping_cart_outlined,
          onTap: () => context.push('/store'),
        ),
        _HeaderIconButton(
          icon: Icons.assessment_outlined,
          onTap: () => context.push('/profile'),
        ),
        _HeaderIconButton(
          icon: Icons.settings_outlined,
          onTap: () => context.push('/settings'),
        ),
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _HeaderIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, size: 18, color: AppColors.textSecondary),
      ),
    );
  }
}

// ─── 脑年龄卡片 ────────────────────────────────────────────────

class _BrainAgeCard extends ConsumerWidget {
  const _BrainAgeCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(cognitiveProfileProvider);
    // Effective Pro status (paid subscription OR active 3-day free
    // trial). New users see their real brain age for 3 days before
    // the upgrade prompt reappears.
    final sub = ref.watch(subscriptionProvider);
    final isPro = sub.isPro;
    final age = CognitiveAgeService.computeAge(profile);
    final ageDisplay = '$age';
    final l10n = AppLocalizations.of(context)!;
    final label = CognitiveAgeService.getAgeLabel(age, l10n);
    final ageColor = Colors.white;

    // Normalize age for progress bar (0 = 80+, 1 = 18)
    final progress = ((80 - age) / 62).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withAlpha(60),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(40),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Center(
                  child: Text('🧠', style: TextStyle(fontSize: 24)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.brainAge,
                      style: TextStyle(
                        color: Colors.white.withAlpha(180),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          ageDisplay,
                          style: TextStyle(
                            color: ageColor,
                            fontSize: 36,
                            fontWeight: FontWeight.w800,
                            height: 1,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4, left: 4),
                          child: Text(
                            l10n.brainAgeUnit,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(30),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.white.withAlpha(40),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── 战绩卡片 ──────────────────────────────────────────────────

class _StatsBar extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final streak = ref.watch(streakProvider);
    final l = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _StatTile(
            icon: Icons.star_rounded,
            value: '${progress.totalStars}',
            label: l.totalStars,
            color: AppColors.warning,
          ),
          _DividerDot(),
          _StatTile(
            icon: Icons.check_circle_outline_rounded,
            value: '${progress.completedLevels}',
            label: l.completedLevels,
            color: AppColors.success,
          ),
          _DividerDot(),
          _StatTile(
            icon: Icons.play_circle_outline_rounded,
            value: '${progress.totalGames}',
            label: l.totalGames,
            color: AppColors.primary,
          ),
          _DividerDot(),
          _StatTile(
            icon: Icons.local_fire_department_rounded,
            value: '${streak.currentStreak}',
            label: l.streakShort,
            color: const Color(0xFFFF6B35),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 64,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withAlpha(20),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
              height: 1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _DividerDot extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 28,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.transparent,
            AppColors.border,
            Colors.transparent,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
    );
  }
}

// ─── 紧凑 Streak 打卡卡片 ──────────────────────────────────────

class _CompactStreakCard extends ConsumerWidget {
  const _CompactStreakCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final info = ref.watch(streakInfoProvider);

    final emoji = info.currentStreak >= 30
        ? '👑'
        : info.currentStreak >= 7
            ? '🔥'
            : info.currentStreak >= 3
                ? '⭐'
                : '🔥';

    final label = _streakLabel(info.currentStreak, l);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFFF6B35).withAlpha(18),
            const Color(0xFFF7A05B).withAlpha(8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFFF6B35).withAlpha(35),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Top row: Week dots ──
          Row(
            children: [
              // Week streak dots (compact)
              ...List.generate(7, (i) {
                final weekdayNow = DateTime.now().weekday - 1; // 0=Mon..6=Sun
                final isToday = i == weekdayNow;
                final isFuture = i > weekdayNow;
                // Checked only if this specific weekday was actually checked in
                final isChecked = info.checkedWeekdays.contains(i);

                return Container(
                  margin: EdgeInsets.only(right: i < 6 ? 4 : 0),
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: isChecked
                        ? const Color(0xFFFF6B35)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: isChecked
                          ? const Color(0xFFFF6B35)
                          : isFuture
                              ? const Color(0xFFE2E8F0)
                              : const Color(0xFFFF6B35).withAlpha(60),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: isChecked
                        ? const Icon(Icons.check_rounded,
                            color: Colors.white, size: 14)
                        : Text(
                            _weekdayLabel(i, l),
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                              color: isToday
                                  ? const Color(0xFFFF6B35)
                                  : isFuture
                                      ? const Color(0xFFCBD5E1)
                                      : const Color(0xFF94A3B8),
                            ),
                          ),
                  ),
                );
              }),
              const SizedBox(width: 12),
              // Streak count
              Text(
                emoji,
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(width: 3),
              Text(
                '${info.currentStreak}${l.dayUnit}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E293B),
                ),
              ),
              const Spacer(),
              // ── Repair yesterday (rewarded ad) ──
              // Shown only when the player missed exactly one day and
              // hasn't yet checked in today. Tap plays a rewarded ad
              // and back-fills yesterday's check-in, then immediately
              // checks in for today.
              if (info.canRepairYesterday && !info.checkedInToday) ...[
                GestureDetector(
                  onTap: () => _repairYesterday(context, ref),
                  child: Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3B82F6).withAlpha(20),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFF3B82F6).withAlpha(60),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.replay_rounded,
                            size: 12, color: Color(0xFF3B82F6)),
                        const SizedBox(width: 3),
                        Text(
                          l.repairYesterday,
                          style: const TextStyle(
                            color: Color(0xFF3B82F6),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              // Check-in button / done icon. Wrapped in `Material` +
              // `InkWell` instead of a bare `GestureDetector` so the
              // button reliably receives taps even when the row is
              // tightly packed and the layout would otherwise have
              // suppressed hit-testing on the gradient container.
              if (!info.checkedInToday)
                Material(
                  color: const Color(0xFFFF6B35),
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _checkIn(context, ref),
                    child: SizedBox(
                      width: 80,
                      height: 32,
                      child: Center(
                        child: Text(
                          l.checkIn,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withAlpha(20),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Color(0xFF10B981),
                    size: 16,
                  ),
                ),
              // Freeze badge
              if (info.frozenDays > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3B82F6).withAlpha(18),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.ac_unit_rounded, size: 10, color: Color(0xFF3B82F6)),
                      const SizedBox(width: 1),
                      Text(
                        '${info.frozenDays}',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF3B82F6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          // ── Bottom row: label text ──
          if (label.isNotEmpty) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                info.checkedInToday ? l.completedToday : label,
                style: const TextStyle(
                  fontSize: 10,
                  color: Color(0xFF94A3B8),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _weekdayLabel(int index, AppLocalizations l) {
    return [
      l.weekdayMon,
      l.weekdayTue,
      l.weekdayWed,
      l.weekdayThu,
      l.weekdayFri,
      l.weekdaySat,
      l.weekdaySun,
    ][index];
  }

  String _streakLabel(int days, AppLocalizations l) {
    if (days >= 30) return l.legendary;
    if (days >= 14) return l.master;
    if (days >= 7) return l.persister;
    if (days >= 3) return l.beginnerStreak;
    return l.startChallenge;
  }

  void _checkIn(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    ref.read(streakProvider.notifier).checkIn();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l.checkInSuccess),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _repairYesterday(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final result = await AdServiceManager.instance.showRewarded(
      adUnitId: 'ca-app-pub-3940256099942544/5224354917',
      onReward: () {
        final ok = ref.read(streakProvider.notifier).repairYesterdayWithAd();
        if (!ok) {
          // Race: user already checked in by the time the ad
          // completed, or the diff is no longer 2.
          messenger.showSnackBar(
            SnackBar(
              content: Text(l.repairFailed),
              duration: const Duration(seconds: 2),
            ),
          );
        } else {
          messenger.showSnackBar(
            SnackBar(
              content: Text(l.repairSuccess),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
    );
    if (context.mounted && result == AdRewardResult.skipped) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l.adNotCompleted),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}
