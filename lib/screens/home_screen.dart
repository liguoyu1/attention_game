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
import '../services/ad_config.dart';
import '../services/ad_service.dart';
import '../services/cognitive_age.dart';
import '../widgets/mode_card.dart';
import '../widgets/daily_card.dart';
import '../widgets/ability_test_card.dart';
import '../widgets/banner_ad_widget.dart';
import '../i18n/app_localizations.dart';

/// Tracks whether the expiry warning dialog has been shown this session.
final _expiryDialogShownProvider = StateProvider<bool>((_) => false);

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
    final sub = ref.watch(subscriptionProvider);

    // Show expiry warning dialog once per session when paid subscription
    // is about to expire (≤3 days remaining).
    if (sub.showExpiryWarning && !ref.read(_expiryDialogShownProvider)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          ref.read(_expiryDialogShownProvider.notifier).state = true;
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              title: Text(l.member),
              content: Text(sub.daysUntilExpiry == 1
                  ? l.expiryWarningTomorrow
                  : l.expiryWarningDays(sub.daysUntilExpiry)),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l.gotIt),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    context.push('/pro');
                  },
                  child: Text(l.renewNow),
                ),
              ],
            ),
          );
        }
      });
    }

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
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: const [
                    Expanded(child: DailyCard(compact: true)),
                    SizedBox(width: 10),
                    Expanded(child: AbilityTestCard(compact: true)),
                  ],
                ),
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
          child: GestureDetector(
            onLongPress: () => _showDebugPanel(context),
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
    final info = ref.read(streakInfoProvider);
    if (info.checkedInToday) {
      // 已打卡 → 展示汇总
      showModalBottomSheet(
        context: context,
        backgroundColor: AppColors.background,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => _StreakSummarySheet(
          streakDays: info.currentStreak,
          longestStreak: info.longestStreak,
          checkedWeekdays: info.checkedWeekdays,
        ),
      );
      return;
    }
    // 执行打卡
    ref.read(streakProvider.notifier).checkIn();
    // 刷新后的数据
    final updatedInfo = ref.read(streakInfoProvider);
    final milestones = ref.read(subscriptionProvider).milestones;
    final milestone = MilestoneData.hit(updatedInfo.currentStreak, milestones);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _CheckInCelebrationSheet(
        streakDays: updatedInfo.currentStreak,
        longestStreak: updatedInfo.longestStreak,
        milestone: milestone,
        canRepairYesterday: updatedInfo.canRepairYesterday,
      ),
    );
  }

  void _showDebugPanel(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _DebugStreakPanel(),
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
      width: 2,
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

// ─── 里程碑数据 ─────────────────────────────────────────────────
// Milestones are now configured on the server side (via
// subscriptionProvider.milestones). No more hardcoded values.

// ─── 会员过期提醒横幅 ────────────────────────────────────────────

/// Banner shown on home screen when a paid subscription has ≤3 days
/// remaining. Tapping it navigates to the Pro/payment screen. The
/// user can dismiss it for the current session; it reappears on the
/// next app launch.
class _ExpiryWarningBanner extends ConsumerStatefulWidget {
  final int daysRemaining;
  const _ExpiryWarningBanner({required this.daysRemaining});

  @override
  ConsumerState<_ExpiryWarningBanner> createState() => _ExpiryWarningBannerState();
}

class _ExpiryWarningBannerState extends ConsumerState<_ExpiryWarningBanner> {
  bool _dismissed = false;

  String get _message {
    final d = widget.daysRemaining;
    final l = AppLocalizations.of(context)!;
    if (d <= 1) return l.expiryWarningTomorrow;
    return l.expiryWarningDays(d);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    if (_dismissed) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF59E0B).withAlpha(80)),
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withAlpha(30),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Center(
              child: Text('⏰', style: TextStyle(fontSize: 18)),
            ),
          ),
          const SizedBox(width: 10),
          // Message + CTA
          Expanded(
            child: GestureDetector(
              onTap: () => context.push('/pro'),
              child: RichText(
                text: TextSpan(
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF92400E),
                  ),
                  children: [
                    TextSpan(text: _message),
                    TextSpan(
                      text: ' ${l.renewNow}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Dismiss button
          GestureDetector(
            onTap: () => setState(() => _dismissed = true),
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withAlpha(30),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(
                Icons.close,
                size: 14,
                color: Color(0xFF92400E),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── 打卡庆祝弹窗 ───────────────────────────────────────────────

class _CheckInCelebrationSheet extends StatefulWidget {
  final int streakDays;
  final int longestStreak;
  final MilestoneData? milestone;
  final bool canRepairYesterday; // 看广告补签资格

  const _CheckInCelebrationSheet({
    required this.streakDays,
    required this.longestStreak,
    this.milestone,
    this.canRepairYesterday = false,
  });

  @override
  State<_CheckInCelebrationSheet> createState() => _CheckInCelebrationSheetState();
}

class _CheckInCelebrationSheetState extends State<_CheckInCelebrationSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _anim;
  late Animation<double> _scale;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _scale = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _anim, curve: Curves.elasticOut),
    );
    _fade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _anim, curve: const Interval(0.0, 0.3, curve: Curves.easeOut)),
    );
    _anim.forward();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  Future<void> _repairWithAd(BuildContext context) async {
    final rootRef = ProviderScope.containerOf(context);
    final result = await AdServiceManager.instance.showRewarded(
      adUnitId: AdConfig.rewardedFreeze,
      onReward: () {
        rootRef.read(streakProvider.notifier).repairYesterdayWithAd();
      },
    );
    if (context.mounted) {
      if (result == AdRewardResult.skipped) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.adNotCompleted),
            duration: const Duration(seconds: 2),
          ),
        );
      } else {
        Navigator.of(context).pop(); // 关闭打卡弹窗，刷新主页面
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final m = widget.milestone;
    final hasMilestone = m != null;
    final milestoneColor = m != null ? Color(m.color) : Colors.transparent;

    return AnimatedBuilder(
      animation: _anim,
      builder: (context, child) => FadeTransition(
        opacity: _fade,
        child: ScaleTransition(
          scale: _scale,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 拖拽条
                Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                // 火焰图标 + 天数
                Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF6B35), Color(0xFFFF8C42)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFF6B35).withAlpha(80),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        hasMilestone ? m.emoji : '🔥',
                        style: TextStyle(fontSize: hasMilestone ? 28 : 32),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.streakDays}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // 标题
                Text(
                  hasMilestone ? l.milestoneReached : l.checkInDone,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l.streakDaysRow(widget.streakDays),
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (hasMilestone) ...[
                  const SizedBox(height: 16),
                  // 里程碑卡片
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [milestoneColor.withAlpha(30), milestoneColor.withAlpha(10)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: milestoneColor.withAlpha(60)),
                    ),
                    child: Row(
                      children: [
                        Text(m.emoji, style: const TextStyle(fontSize: 36)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.title,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: milestoneColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                m.subtitle,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                // 最长记录
                if (widget.longestStreak > widget.streakDays) ...[
                  const SizedBox(height: 12),
                  Text(
                    l.longestRecord(widget.longestStreak),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                // 看广告补签昨天（昨天漏打卡时显示）
                if (widget.canRepairYesterday) ...[
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: () => _repairWithAd(context),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6366F1).withAlpha(15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF6366F1).withAlpha(40),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.play_circle_outline_rounded,
                            size: 18,
                            color: Color(0xFF6366F1),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l.adRepairYesterday,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF6366F1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                // 关闭按钮
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF6B35),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      l.continueTrainingBtn,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── 已打卡汇总弹窗 ─────────────────────────────────────────────

class _StreakSummarySheet extends StatelessWidget {
  final int streakDays;
  final int longestStreak;
  final Set<int> checkedWeekdays;

  const _StreakSummarySheet({
    required this.streakDays,
    required this.longestStreak,
    required this.checkedWeekdays,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final weekdayLabels = [
      l.weekdayMon, l.weekdayTue, l.weekdayWed,
      l.weekdayThu, l.weekdayFri, l.weekdaySat, l.weekdaySun,
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40, height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),
          // 已打卡图标
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withAlpha(20),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.check_circle_rounded, size: 40, color: Color(0xFF10B981)),
          ),
          const SizedBox(height: 16),
          Text(
            l.completedToday,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l.streakDaysRow(streakDays),
            style: const TextStyle(
              fontSize: 15,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          // 本周打卡状态
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.thisWeekCheckIn,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(7, (i) {
                    final checked = checkedWeekdays.contains(i);
                    return Column(
                      children: [
                        Container(
                          width: 36, height: 36,
                          decoration: BoxDecoration(
                            color: checked
                                ? const Color(0xFF10B981).withAlpha(20)
                                : AppColors.border.withAlpha(60),
                            borderRadius: BorderRadius.circular(10),
                            border: checked
                                ? Border.all(color: const Color(0xFF10B981).withAlpha(80))
                                : null,
                          ),
                          child: Center(
                            child: checked
                                ? const Icon(Icons.check, size: 18, color: Color(0xFF10B981))
                                : Text(
                                    weekdayLabels[i],
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // 最长记录
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.emoji_events_rounded, size: 18, color: Color(0xFFF59E0B)),
              const SizedBox(width: 6),
              Text(
                l.longestRecord(longestStreak),
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF6B35),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                l.ok,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── 调试面板：快速切换打卡天数 ─────────────────────────────────

class _DebugStreakPanel extends StatelessWidget {
  const _DebugStreakPanel();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40, height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.bug_report_rounded, size: 20, color: AppColors.warning),
              const SizedBox(width: 8),
              Text(
                l.debugStreakTitle,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(
                    color: AppColors.border.withAlpha(100),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.close, size: 16, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final days in [0, 1, 2, 3, 6, 7, 13, 14, 29, 30, 59, 60, 99, 100, 199, 200, 364, 365])
                _DebugDayChip(days: days),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _DebugDayChip extends ConsumerWidget {
  final int days;
  const _DebugDayChip({required this.days});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentStreak = ref.watch(streakProvider).currentStreak;
    final isActive = currentStreak == days;
    final l = AppLocalizations.of(context)!;

    return GestureDetector(
      onTap: () {
        ref.read(streakProvider.notifier).debugSetStreak(days);
        Navigator.of(context).pop();
        final l2 = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l2?.debugStreakSet(days) ?? 'Set to $days'),
            duration: const Duration(seconds: 1),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFFFF6B35).withAlpha(20) : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isActive ? const Color(0xFFFF6B35) : AppColors.border,
          ),
        ),
        child: Text(
          days == 0 ? l.dayUnit : '${days}${l.dayUnit}',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isActive ? const Color(0xFFFF6B35) : AppColors.text,
          ),
        ),
      ),
    );
  }
}

