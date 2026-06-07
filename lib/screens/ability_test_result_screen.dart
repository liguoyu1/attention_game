import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants.dart';
import '../models/ability_test_session.dart';
import '../models/game_mode.dart';
import '../providers/ability_test_provider.dart';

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

    // 能力测试结果已通过 ability_test_provider._saveReport 保存到独立的能力测试报告历史中
    // 不与训练模式的 history / cognitive profile 混合
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('能力报告已保存')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(abilityTestProvider);
    if (session == null || session.profile == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('暂无测试数据',
                  style: TextStyle(
                      fontSize: 18,
                      color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.go('/'),
                child: const Text('返回首页'),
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
                const Text('综合能力报告',
                    style: TextStyle(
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
                _buildOverallCard(profile),
                const SizedBox(height: 20),

                // Radar / dimension scores
                _buildDimensionScores(profile),
                const SizedBox(height: 20),

                // Per-mode breakdown
                _buildModeBreakdown(results),
                const SizedBox(height: 16),

                // Tips
                _buildTips(profile),
                const SizedBox(height: 24),

                // Actions
                _buildActions(session),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverallCard(AbilityTestProfile profile) {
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
                  Text(level.englishName,
                      style: const TextStyle(
                          fontSize: 14,
                          color: Colors.white70)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('综合能力分',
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
            child: Text('🧠 估计脑年龄: ~$brainAge 岁',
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

  Widget _buildDimensionScores(AbilityTestProfile profile) {
    final dimensions = [
      ('反应力', profile.reaction, '⚡', 'Quick Tap 测试反应速度与处理能力',
          GameMode.quickTap.color),
      ('抑制控制', profile.inhibition, '🎯', 'Color Clash 测试干扰抑制能力',
          GameMode.colorClash.color),
      ('工作记忆', profile.memory, '🧩', 'Dual N-Back 测试工作记忆',
          GameMode.dualNBack.color),
      ('视觉注意力', profile.visualAttention, '🔍',
          'Visual Search 测试视觉搜索与注意', GameMode.visualSearch.color),
      ('持续专注', profile.focus, '👁️', 'Focus Track 测试持续注意力',
          GameMode.focusTrack.color),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('各项能力分',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.text)),
        const SizedBox(height: 12),
        ...dimensions.map((d) => _buildDimensionBar(
              d.$1, d.$2, d.$3, d.$4, d.$5)),
      ],
    );
  }

  Widget _buildDimensionBar(
      String name, int score, String emoji, String desc, Color color) {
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
                child: Text(level.englishName,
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

  Widget _buildModeBreakdown(Map<String, AbilityTestModeResult> results) {
    if (results.isEmpty) return const SizedBox.shrink();

    // Sort by normalized score descending
    final entries = results.entries.toList()
      ..sort((a, b) =>
          b.value.normalizedScore.compareTo(a.value.normalizedScore));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('各模式表现',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.text)),
        const SizedBox(height: 12),
        ...entries.map((e) => _buildModeRow(e.value)),
      ],
    );
  }

  Widget _buildModeRow(AbilityTestModeResult r) {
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
                Text(r.mode.displayName,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text)),
                Text(
                    '得分 ${r.score} · 正确率 ${(r.accuracy * 100).toInt()}% · ⭐${r.stars}',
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

  Widget _buildTips(AbilityTestProfile profile) {
    final weakest = profile.weakestDimension;
    final tip = _tipForDimension(weakest);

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
              const Text('提升建议',
                  style: TextStyle(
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

  String _tipForDimension(String dim) {
    switch (dim) {
      case 'reaction':
        return '多练习 Quick Tap 可以提高反应速度和处理能力。建议每天进行 10-15 分钟反应力训练。';
      case 'inhibition':
        return 'Color Clash 是训练抑制控制的最佳方式。尝试在干扰环境下保持专注，提升抗干扰能力。';
      case 'memory':
        return 'Dual N-Back 已证明可以提升工作记忆。坚持每天训练，逐步提高 N 值。';
      case 'visualAttention':
        return 'Visual Search 有助于提升视觉搜索效率。尝试在复杂场景中快速定位目标。';
      case 'focus':
        return 'Focus Track 训练持续注意力。建议在安静环境中进行，逐步延长专注时间。';
      default:
        return '持续练习各项训练，全面提升认知能力。';
    }
  }

  Widget _buildActions(AbilityTestSession session) {
    return Column(
      children: [
        // Sync to cognitive profile
        SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton.icon(
            onPressed: _saved ? null : _saveToProfile,
            icon: Icon(_saved ? Icons.check : Icons.save_rounded),
            label: Text(_saved ? '已保存' : '保存报告'),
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
                onPressed: () =>
                    context.go('/ability-test'),
                icon: const Icon(Icons.replay_rounded),
                label: const Text('重新测试'),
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
                label: const Text('返回首页'),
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
