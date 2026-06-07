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
import '../widgets/ability_test_card.dart';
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
              // ── 每日挑战 + 综合能力测试（并列）──
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Expanded(child: DailyCard(compact: true)),
                  SizedBox(width: 10),
                  Expanded(child: AbilityTestCard(compact: true)),
                ],
              ),
              const SizedBox(height: 24),
              // ── 分隔：能力测试与训练模式 ──
              _buildSectionDivider(context),
              const SizedBox(height: 20),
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
          icon: Icons.local_fire_department_rounded,
          onTap: () => _showStreakCheckIn(context, ref),
        ),
        _HeaderIconButton(
          icon: Icons.settings_outlined,
          onTap: () => context.push('/settings'),
        ),
      ],
    );
  }

  void _showStreakCheckIn(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final info = ref.read(streakInfoProvider);
    if (info.checkedInToday) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.completedToday),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }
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

Widget _buildSectionDivider(BuildContext context) {
  return Row(
    children: [
      Expanded(
        child: Container(height: 1, color: AppColors.border.withAlpha(100)),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          '◆',
          style: TextStyle(
            fontSize: 8,
            color: AppColors.border.withAlpha(150),
          ),
        ),
      ),
      Expanded(
        child: Container(height: 1, color: AppColors.border.withAlpha(100)),
      ),
    ],
  );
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

