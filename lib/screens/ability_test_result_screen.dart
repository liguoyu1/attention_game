import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import '../core/constants.dart';
import '../i18n/app_localizations.dart';
import '../models/ability_test_session.dart';
import '../models/cognitive_profile.dart';
import '../models/game_mode.dart';
import '../providers/ability_test_provider.dart';
import '../providers/cognitive_provider.dart';
import '../services/ad_config.dart';
import '../services/ad_service.dart';

class AbilityTestResultScreen extends ConsumerStatefulWidget {
  const AbilityTestResultScreen({super.key});

  @override
  ConsumerState<AbilityTestResultScreen> createState() =>
      _AbilityTestResultScreenState();
}

class _AbilityTestResultScreenState
    extends ConsumerState<AbilityTestResultScreen>
    with SingleTickerProviderStateMixin {
  bool _saved = false;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _saveToProfile() {
    if (_saved) return;
    _saved = true;

    final session = ref.read(abilityTestProvider);
    final profile = session?.profile;
    if (profile == null) return;

    final cp = ref.read(cognitiveProfileProvider.notifier).currentProfile;
    cp.reaction = profile.reaction;
    cp.inhibition = profile.inhibition;
    cp.memory = profile.memory;
    cp.attention = profile.visualAttention;
    cp.focus = profile.focus;
    cp.concentration = profile.concentration;
    cp.readings = cp.readings + 1;
    cp.lastUpdated = DateTime.now();
    cp.save();
    final box = Hive.box<CognitiveProfile>('profile');
    box.put('profile', cp);

    final l = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l.reportSaved)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final session = ref.watch(abilityTestProvider);
    if (session == null || session.profile == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l.noTestData,
                  style: const TextStyle(
                      fontSize: 18,
                      color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.go('/'),
                child: Text(l.backToHome),
              ),
            ],
          ),
        ),
      );
    }

    final profile = session.profile!;
    final results = session.modeResults;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const SizedBox(height: 8),
                // Header
                const Text('🧪',
                    style: TextStyle(fontSize: 48)),
                const SizedBox(height: 8),
                Text(l.abilityReport,
                    style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text)),
                const SizedBox(height: 4),
                Text(
                  _formatDate(session.completedAt ?? DateTime.now()),
                  style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary),
                ),
                const SizedBox(height: 20),

                // Overall score card
                _buildOverallCard(profile, l),
                const SizedBox(height: 20),

                // Radar / dimension scores
                _buildDimensionScores(profile, l),
                const SizedBox(height: 20),

                // Per-mode breakdown
                _buildModeBreakdown(results, l),
                const SizedBox(height: 16),

                // Tips
                _buildTips(profile, l),
                const SizedBox(height: 24),

                // Actions
                _buildActions(session, l),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverallCard(AbilityTestProfile profile, AppLocalizations l) {
    final overall = profile.overall.round();
    final level = AbilityLevel.forScore(overall);
    final brainAge = _estimateBrainAge(profile);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withAlpha(80),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('$overall',
                  style: const TextStyle(
                      fontSize: 56,
                      fontWeight: FontWeight.w800,
                      color: Colors.white)),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(level.emoji,
                      style: const TextStyle(fontSize: 28)),
                  Text(level.localizedDisplayName(l),
                      style: const TextStyle(
                          fontSize: 14,
                          color: Colors.white70)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(l.overallAbilityScore,
              style: const TextStyle(
                  fontSize: 14, color: Colors.white70)),
          const SizedBox(height: 12),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(30),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(l.estimatedBrainAge(brainAge),
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
          ),
        ],
      ),
    );
  }

  int _estimateBrainAge(AbilityTestProfile profile) {
    final overall = profile.overall;
    // Similar mapping to cognitive_age.dart
    if (overall >= 90) return 25;
    if (overall >= 75) return 30;
    if (overall >= 60) return 40;
    if (overall >= 45) return 50;
    if (overall >= 30) return 60;
    return 70;
  }

  Widget _buildDimensionScores(AbilityTestProfile profile, AppLocalizations l) {
    final dimensions = [
      (l.reactionDim, profile.reaction, '⚡', l.dimReactionDesc,
          GameMode.quickTap.color),
      (l.inhibitionDim, profile.inhibition, '🎯', l.dimInhibitionDesc,
          GameMode.colorClash.color),
      (l.workingMemoryDim, profile.memory, '🧩', l.dimMemoryDesc,
          GameMode.dualNBack.color),
      (l.visualAttentionDim, profile.visualAttention, '🔍',
          l.dimVisualDesc, GameMode.visualSearch.color),
      (l.sustainedFocusDim, profile.focus, '👁️', l.dimFocusDesc,
          GameMode.focusTrack.color),
      (GameMode.schulteGrid.localizedDisplayName(l), profile.concentration, '🔢',
          GameMode.schulteGrid.localizedDescription(l), GameMode.schulteGrid.color),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.dimensionScores,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.text)),
        const SizedBox(height: 12),
        ...dimensions.map((d) => _buildDimensionBar(
              d.$1, d.$2, d.$3, d.$4, d.$5, l)),
      ],
    );
  }

  Widget _buildDimensionBar(
      String name, int score, String emoji, String desc, Color color, AppLocalizations l) {
    final level = AbilityLevel.forScore(score);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(name,
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text)),
              ),
              Text('$score',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: color)),
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withAlpha(25),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(level.localizedDisplayName(l),
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: color)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: score / 100,
              minHeight: 6,
              backgroundColor: AppColors.border,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 4),
          Text(desc,
              style: const TextStyle(
                  fontSize: 11, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _buildModeBreakdown(Map<String, AbilityTestModeResult> results, AppLocalizations l) {
    if (results.isEmpty) return const SizedBox.shrink();

    // Sort by normalized score descending
    final entries = results.entries.toList()
      ..sort((a, b) =>
          b.value.normalizedScore.compareTo(a.value.normalizedScore));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.modePerformance,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.text)),
        const SizedBox(height: 12),
        ...entries.map((e) => _buildModeRow(e.value, l)),
      ],
    );
  }

  Widget _buildModeRow(AbilityTestModeResult r, AppLocalizations l) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: r.mode.color.withAlpha(22),
              borderRadius: BorderRadius.circular(10),
            ),
            child:
                Icon(r.mode.icon, color: r.mode.color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.mode.localizedDisplayName(l),
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text)),
                Text(
                    l.scoreRow(r.score, (r.accuracy * 100).toInt(), r.stars),
                    style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary)),
              ],
            ),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: r.mode.color.withAlpha(20),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text('${r.normalizedScore.round()}',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: r.mode.color)),
          ),
        ],
      ),
    );
  }

  Widget _buildTips(AbilityTestProfile profile, AppLocalizations l) {
    final weakest = profile.weakestDimension;
    final tip = _tipForDimension(weakest, l);

    return Container(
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
          Row(
            children: [
              const Text('💡',
                  style: TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Text(l.improvementTips,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text)),
            ],
          ),
          const SizedBox(height: 8),
          Text(tip,
              style: const TextStyle(
                  fontSize: 14, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  String _tipForDimension(String dim, AppLocalizations l) {
    switch (dim) {
      case 'reaction':
        return l.tipReaction;
      case 'inhibition':
        return l.tipInhibition;
      case 'memory':
        return l.tipMemory;
      case 'visualAttention':
        return l.tipVisual;
      case 'focus':
        return l.tipFocus;
      case 'concentration':
        return l.tutorialSchulteGridTip;
      default:
        return l.tipDefault;
    }
  }

  Widget _buildActions(AbilityTestSession session, AppLocalizations l) {
    return Column(
      children: [
        // Sync to cognitive profile
        SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton.icon(
            onPressed: _saved ? null : _saveToProfile,
            icon: Icon(_saved ? Icons.check : Icons.save_rounded),
            label: Text(_saved ? l.saved : l.saveReport),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.secondary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final session = ref.read(abilityTestProvider);
                  final notifier = ref.read(abilityTestProvider.notifier);
                  if (session?.completed == true && notifier.extraAttemptUsed) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(AppLocalizations.of(context)!.testLimitReached)),
                      );
                    }
                    return;
                  }
                  if (session?.completed == true && !notifier.extraAttemptUsed) {
                    final result = await notifier.watchAdForExtraAttempt(
                      adUnitId: AdConfig.rewardedFreeze,
                    );
                    if (result != AdRewardResult.completed) return;
                  }
                  if (context.mounted) context.go('/ability-test');
                },
                icon: const Icon(Icons.replay_rounded),
                label: Text(l.retest),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.text,
                  side:
                      const BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(14)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => context.go('/'),
                icon: const Icon(Icons.home_rounded),
                label: Text(l.backToHome),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.text,
                  side:
                      const BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatDate(DateTime d) {
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
}
