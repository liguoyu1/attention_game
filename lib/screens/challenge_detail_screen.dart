import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/constants.dart';
import '../i18n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/challenge_provider.dart';
import '../models/challenge.dart';

class ChallengeDetailScreen extends ConsumerWidget {
  final String code;
  const ChallengeDetailScreen({super.key, required this.code});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(challengeProvider);
    final challenge = state.challenges.whereType<Challenge>().firstWhere(
      (c) => c.code == code,
      orElse: () => Challenge.empty(),
    );
    final hasChallenge = challenge.code.isNotEmpty;

    return Scaffold(
      backgroundColor: const AppColors.background,
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.challengeDetail),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: const AppColors.text,
      ),
      body: !hasChallenge
          ? Center(child: Text(AppLocalizations.of(context)!.challengeNotFound, style: const TextStyle(color: AppColors.textSecondary)))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _buildHeader(context, challenge),
                const SizedBox(height: 20),
                _buildScoreCard(AppLocalizations.of(context)!.initiator, '${challenge.challengerScore}${AppLocalizations.of(context)!.scoreUnit}', challenge.challengerStars),
                const SizedBox(height: 8),
                if (challenge.challengeeScore != null)
                  _buildScoreCard(AppLocalizations.of(context)!.responder, '${challenge.challengeeScore}${AppLocalizations.of(context)!.scoreUnit}', challenge.challengeeStars ?? 0)
                else
                  _buildWaitingCard(context, challenge),
                const SizedBox(height: 20),
                _buildShareCode(context, challenge),
              ],
            ),
    );
  }

  Widget _buildHeader(BuildContext context, Challenge c) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF6C63FF), Color(0xFF8B5CF6)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(Icons.emoji_events, size: 40, color: Colors.white),
          const SizedBox(height: 8),
          Text('${c.mode} Lv.${c.level}', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(c.status == 'completed' ? AppLocalizations.of(context)!.ended : AppLocalizations.of(context)!.inProgress, style: TextStyle(color: Colors.white.withAlpha(180))),
        ],
      ),
    );
  }

  Widget _buildScoreCard(String label, String scoreText, int stars) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withAlpha(20)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text))),
          Text(scoreText, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF6C63FF))),
          const SizedBox(width: 8),
          Row(mainAxisSize: MainAxisSize.min, children: List.generate(3, (i) => Icon(i < stars ? Icons.star : Icons.star_border, size: 14, color: const AppColors.warning))),
        ],
      ),
    );
  }

  Widget _buildWaitingCard(BuildContext context, Challenge c) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const AppColors.warning.withAlpha(40)),
      ),
      child: Row(
        children: [
          const Icon(Icons.hourglass_empty, size: 20, color: AppColors.warning),
          const SizedBox(width: 8),
          Text(AppLocalizations.of(context)!.waitingResponse, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _buildShareCode(BuildContext context, Challenge c) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withAlpha(20)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppLocalizations.of(context)!.shareCode, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                Text(c.code, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text, letterSpacing: 2)),
              ],
            ),
          ),
          FilledButton.tonalIcon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: c.code));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(AppLocalizations.of(context)!.copied)),
              );
            },
            icon: const Icon(Icons.copy, size: 16),
            label: Text(AppLocalizations.of(context)!.copy),
          ),
        ],
      ),
    );
  }
}
