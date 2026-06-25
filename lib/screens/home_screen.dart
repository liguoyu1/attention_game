import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants.dart';
import '../models/game_mode.dart';
import '../models/milestone_data.dart';
import '../providers/cognitive_provider.dart';
import '../providers/progress_provider.dart';
import '../providers/streak_provider.dart';
import '../services/ad_config.dart';
import '../services/ad_service.dart';
import '../services/cognitive_age.dart';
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

    return Scaffold(
      body: Stack(
        children: [
          // Decorative accent blobs
          Positioned(top: -80, right: -60,
            child: Container(
              width: 200, height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [AppColors.primary.withAlpha(18), Colors.transparent],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
              ),
            ),
          ),
          Positioned(bottom: -40, left: -40,
            child: Container(
              width: 140, height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [AppColors.secondary.withAlpha(12), Colors.transparent],
                  begin: Alignment.topRight, end: Alignment.bottomLeft,
                ),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _StaggerItem(delay: 0.0, child: _HomeHeader()),
              const SizedBox(height: 16),
              _StaggerItem(delay: 0.10, child: const _BrainAgeCard()),
              const SizedBox(height: 12),
              _StaggerItem(delay: 0.20, child: _StatsBar()),
              const SizedBox(height: 12),
              _StaggerItem(
                delay: 0.30,
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: const [
                      Expanded(child: DailyCard(compact: true)),
                      SizedBox(width: 10),
                      Expanded(child: AbilityTestCard(compact: true)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _StaggerItem(
                delay: 0.40,
                child: _buildSectionDivider(context),
              ),
              const SizedBox(height: 20),
              _StaggerItem(delay: 0.50, child: const BannerAdWidget()),
              const SizedBox(height: 20),
              // ── 训练模式标题 ──
              _StaggerItem(
                delay: 0.55,
                child: Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Text(
                    l.trainingModes,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // ── 训练模式列表（依次入场）──
              ...GameMode.values.map((mode) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _StaggerItem(
                      delay: 0.65 + GameMode.values.indexOf(mode) * 0.08,
                      child: ModeCard(mode: mode),
                    ),
                  )),
            ],
          ),
        ),
      ),
      ],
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
        backgroundColor: Colors.transparent,
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
        builder: (_) => _StreakSummarySheet(
          streakDays: info.currentStreak,
          longestStreak: info.longestStreak,
          checkedWeekdays: info.checkedWeekdays,
        ),
      );
      return;
    }

    // 判断是否有昨天可补签，传进去让弹窗决定
    final notifier = ref.read(streakProvider.notifier);
    final canRepair = notifier.canRepairYesterday;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _CheckInCelebrationSheet(
        streakDays: info.currentStreak,
        longestStreak: info.longestStreak,
        canRepairYesterday: canRepair,
      ),
    );
  }

  void _showDebugPanel(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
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

// ─── 看广告补打卡（弹窗级通用） ────────────────────────────────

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
      Navigator.of(context).pop();
    }
  }
}

// ─── 打卡庆祝弹窗 ───────────────────────────────────────────────
// Two-phase flow:
//   Phase 1 (canRepairYesterday=true): show repair option → user chooses
//   Phase 2: execute checkIn → show celebration

class _CheckInCelebrationSheet extends StatefulWidget {
  final int streakDays;
  final int longestStreak;
  final bool canRepairYesterday;

  const _CheckInCelebrationSheet({
    required this.streakDays,
    required this.longestStreak,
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

  bool _repaired = false;   // true after ad repair completed
  bool _checkedIn = false;  // true after checkIn executed
  bool _repairing = false;  // true while ad is playing
  int _displayStreak = 0;   // streak after checkIn

  bool get _needRepair => widget.canRepairYesterday && !_repaired;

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

    // If no repair needed, go straight to checkIn
    if (!_needRepair) {
      _doCheckIn();
    }
  }

  void _doCheckIn() {
    if (_checkedIn) return;
    final rootRef = ProviderScope.containerOf(context);
    rootRef.read(streakProvider.notifier).checkIn();
    final info = rootRef.read(streakInfoProvider);
    setState(() {
      _checkedIn = true;
      _displayStreak = info.currentStreak;
    });
    _anim.forward(from: 0);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  Future<void> _onRepairWithAd() async {
    if (_repairing) return;
    setState(() => _repairing = true);
    final rootRef = ProviderScope.containerOf(context);
    final l = AppLocalizations.of(context)!;
    final result = await AdServiceManager.instance.showRewarded(
      adUnitId: AdConfig.rewardedFreeze,
      onReward: () {
        rootRef.read(streakProvider.notifier).repairYesterdayWithAd();
      },
    );
    if (!context.mounted) return;
    if (result == AdRewardResult.skipped) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l.adNotCompleted), duration: const Duration(seconds: 2)),
      );
      setState(() => _repairing = false);
      return;
    }
    // Repair done — now do checkIn
    setState(() => _repaired = true);
    _doCheckIn();
  }

  void _onSkipRepair() {
    // User chose not to repair — just checkIn and reset streak
    _doCheckIn();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;

    // Phase 1: repair prompt
    if (_needRepair) {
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
                  Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Icon(Icons.local_fire_department_rounded, size: 48, color: Color(0xFFFF6B35)),
                  const SizedBox(height: 16),
                  Text(
                    l.repairYesterday,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.text),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l.repairDesc,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.4),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: _repairing ? null : _onRepairWithAd,
                      icon: _repairing
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.play_circle_fill_rounded, size: 20),
                      label: Text(_repairing ? l.loading : l.adRepairYesterday,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF6366F1),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: _repairing ? null : _onSkipRepair,
                      child: Text(l.repairSkip,
                          style: const TextStyle(fontSize: 14)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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

    // Phase 2: celebration
    final hasMilestone = _displayStreak >= 3;
    final milestone = hasMilestone ? MilestoneData.hit(_displayStreak, MilestoneData.defaults) : null;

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
                Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                // Fire icon
                Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF6B35), Color(0xFFFF8C42)],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFF6B35).withAlpha(80),
                        blurRadius: 20, offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(hasMilestone ? (milestone?.emoji ?? '🔥') : '🔥',
                          style: TextStyle(fontSize: hasMilestone ? 28 : 32)),
                      const SizedBox(height: 2),
                      Text(
                        '$_displayStreak',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white, height: 1),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _repaired ? l.repairSuccess : l.checkInDone,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text),
                ),
                const SizedBox(height: 8),
                Text(
                  l.streakDaysRow(_displayStreak),
                  style: const TextStyle(fontSize: 15, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                ),
                if (widget.longestStreak > _displayStreak) ...[
                  const SizedBox(height: 12),
                  Text(
                    l.longestRecord(widget.longestStreak),
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                  ),
                ],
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
                    child: Text(l.continueTrainingBtn,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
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
              color: AppColors.success.withAlpha(20),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.check_circle_rounded, size: 40, color: AppColors.success),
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
                                ? AppColors.success.withAlpha(20)
                                : AppColors.border.withAlpha(60),
                            borderRadius: BorderRadius.circular(10),
                            border: checked
                                ? Border.all(color: AppColors.success.withAlpha(80))
                                : null,
                          ),
                          child: Center(
                            child: checked
                                ? const Icon(Icons.check, size: 18, color: AppColors.success)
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
              const Icon(Icons.emoji_events_rounded, size: 18, color: AppColors.warning),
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
          const SizedBox(height: 20),
          // 补打卡 + 确定 并列
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _repairWithAd(context),
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFF6366F1).withAlpha(25),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF6366F1).withAlpha(80)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.play_circle_outline_rounded, size: 18, color: Color(0xFF6366F1)),
                        const SizedBox(width: 4),
                        Text(l.adRepairYesterday,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF6366F1))),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF6B35),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l.ok, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── 调试面板：快速切换打卡天数 ─────────────────────────────────

// ─── Stagger 入场动画 ────────────────────────────────────────────

class _StaggerItem extends StatelessWidget {
  final double delay;
  final Widget child;
  const _StaggerItem({required this.delay, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 700),
      curve: Interval(delay, (delay + 0.4).clamp(0.0, 1.0),
          curve: Curves.easeOutCubic),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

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

