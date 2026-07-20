import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants.dart';
import '../models/cognitive_profile.dart';
import '../providers/cognitive_provider.dart';
import '../services/training_planner.dart';
import '../i18n/app_localizations.dart';

class TrainingScreen extends ConsumerWidget {
  const TrainingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(cognitiveProfileProvider);
    final weekPlan = TrainingPlanner.recommendWeek(profile);
    final todayRec = weekPlan.isNotEmpty ? weekPlan[0] : null;
    final displayPlan = weekPlan; // 全部免费展示
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(l10n.trainingPlan),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.text,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (todayRec != null) ...[
            _buildSpotlight(context, todayRec),
            const SizedBox(height: 24),
          ],
          _buildProfileSummary(context, profile),
          const SizedBox(height: 24),
          Text(l10n.thisWeekPlan, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text)),
          const SizedBox(height: 12),
          ...List.generate(displayPlan.length, (i) {
            final dayNames = [l10n.monday, l10n.tuesday, l10n.wednesday, l10n.thursday, l10n.friday];
            return _buildDayCard(context, i < dayNames.length ? dayNames[i] : l10n.dayN(i + 1), displayPlan[i]);
          }),
          // 全部免费展示，无需 Pro 升级
        ],
      ),
    );
  }

  Widget _buildSpotlight(BuildContext context, TrainingRecommendation rec) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFF6C63FF)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: Colors.white.withAlpha(30), borderRadius: BorderRadius.circular(8)),
          child: Text(AppLocalizations.of(context)!.todayRecommendation, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
        ),
        const SizedBox(height: 12),
        Text('${rec.mode.localizedDisplayName(AppLocalizations.of(context)!)} Lv.${rec.level}', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(resolveReason(rec.reason, AppLocalizations.of(context)!), style: TextStyle(color: Colors.white.withAlpha(180), fontSize: 13)),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => context.goNamed('game', pathParameters: {'mode': rec.mode.name, 'level': '${rec.level}'}),
          icon: const Icon(Icons.play_arrow, size: 18),
          label: Text(AppLocalizations.of(context)!.startTraining),
          style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF6C63FF)),
        ),
      ]),
    );
  }

  Widget _buildProfileSummary(BuildContext context, CognitiveProfile profile) {
    final l10n = AppLocalizations.of(context)!;
    final dims = [
      ('attention', l10n.attention, profile.attention),
      ('memory', l10n.memory, profile.memory),
      ('reaction', l10n.reaction, profile.reaction),
      ('inhibition', l10n.inhibition, profile.inhibition),
      ('focus', l10n.focus, profile.focus),
      ('concentration', l10n.trainsConcentration, profile.concentration),
    ];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.withAlpha(20))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l10n.currentAbility, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
        const SizedBox(height: 10),
        ...dims.map((d) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            SizedBox(width: 50, child: Text(d.$2, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
            const SizedBox(width: 8),
            Expanded(child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: d.$3 / 100.0,
                backgroundColor: Colors.grey.withAlpha(15),
                valueColor: AlwaysStoppedAnimation(d.$3 < 40 ? AppColors.error : d.$3 < 70 ? AppColors.warning : AppColors.success),
                minHeight: 6,
              ),
            )),
            const SizedBox(width: 6),
            SizedBox(width: 24, child: Text('${d.$3}', textAlign: TextAlign.right, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.text))),
          ]),
        )),
      ]),
    );
  }

  Widget _buildDayCard(BuildContext context, String dayLabel, TrainingRecommendation rec) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.grey.withAlpha(20))),
      child: InkWell(
        onTap: () => context.goNamed('game', pathParameters: {'mode': rec.mode.name, 'level': '${rec.level}'}),
        child: Row(children: [
          SizedBox(width: 40, child: Text(dayLabel, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary))),
          const SizedBox(width: 8),
          Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: rec.mode.color.withAlpha(20), borderRadius: BorderRadius.circular(8)), child: Icon(rec.mode.icon, size: 18, color: rec.mode.color)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${rec.mode.localizedDisplayName(AppLocalizations.of(context)!)} Lv.${rec.level}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
            Text(resolveReason(rec.reason, AppLocalizations.of(context)!), style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ])),
          const Icon(Icons.chevron_right, size: 18, color: AppColors.disabled),
        ]),
      ),
    );
  }
}
