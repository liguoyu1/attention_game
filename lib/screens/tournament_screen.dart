import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants.dart';
import '../providers/tournament_provider.dart';
import '../models/tournament.dart';
import '../i18n/app_localizations.dart';

class TournamentScreen extends ConsumerWidget {
  const TournamentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(tournamentProvider);
    final tournament = state.tournament;
    final my = state.myEntry;
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(l10n.weeklyTournament),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.text,
      ),
      body: state.loading
          ? const Center(child: CircularProgressIndicator())
          : state.error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(state.error!, style: const TextStyle(color: AppColors.textSecondary)),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => ref.read(tournamentProvider.notifier).refresh(),
                        child: Text(l10n.retry),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => ref.read(tournamentProvider.notifier).refresh(),
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      _buildHeader(l10n, tournament),
                      const SizedBox(height: 20),
                      if (my != null) _buildMyEntry(l10n, my),
                      if (my != null) const SizedBox(height: 20),
                      Text(l10n.leaderboard, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text)),
                      const SizedBox(height: 8),
                      if (state.leaderboard.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Center(child: Text(l10n.noParticipants, style: const TextStyle(color: AppColors.textSecondary))),
                        )
                      else
                        ...List.generate(state.leaderboard.length, (i) => _buildLeaderboardRow(l10n, state.leaderboard[i], i)),
                    ],
                  ),
                ),
    );
  }

  Widget _buildHeader(AppLocalizations l10n, Tournament? t) {
    if (t == null) return const SizedBox.shrink();
    final daysRemaining = t.weekEnd.difference(DateTime.now()).inDays;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF6C63FF), Color(0xFF8B5CF6)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('🏆 ${l10n.currentSeason}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 4),
          Text('${t.weekStart.month}/${t.weekStart.day} - ${t.weekEnd.month}/${t.weekEnd.day}', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: Colors.white.withAlpha(30), borderRadius: BorderRadius.circular(12)),
            child: Text(l10n.daysLeft(daysRemaining), style: const TextStyle(color: Colors.white, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildMyEntry(AppLocalizations l10n, TournamentEntry my) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF6C63FF).withAlpha(40)),
      ),
      child: Row(
        children: [
          Container(width: 40, height: 40, decoration: const BoxDecoration(color: Color(0xFF6C63FF), shape: BoxShape.circle),
            child: Center(child: Text('#${my.rank}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l10n.myScore, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            Text('${my.score}${l10n.scoreUnit}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text)),
          ])),
          _starRow(my.stars),
        ],
      ),
    );
  }

  Widget _buildLeaderboardRow(AppLocalizations l10n, TournamentEntry entry, int index) {
    final isMe = entry.playerId.startsWith('local-');
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isMe ? const Color(0xFF6C63FF).withAlpha(10) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: isMe ? Border.all(color: const Color(0xFF6C63FF).withAlpha(40)) : null,
      ),
      child: Row(
        children: [
          SizedBox(width: 28, child: Text('${entry.rank}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: entry.rank <= 3 ? AppColors.warning : AppColors.textSecondary))),
          const SizedBox(width: 8),
          Container(width: 8, height: 8, decoration: BoxDecoration(color: isMe ? const Color(0xFF6C63FF) : AppColors.disabled, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Expanded(child: Text(isMe ? l10n.me : '${l10n.player} ${entry.playerId.substring(0, 6)}', style: TextStyle(fontSize: 13, fontWeight: isMe ? FontWeight.w700 : FontWeight.w500, color: isMe ? const Color(0xFF6C63FF) : AppColors.text))),
          Text('${entry.score}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
        ],
      ),
    );
  }

  Widget _starRow(int stars) {
    return Row(mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) => Icon(i < stars ? Icons.star : Icons.star_border, size: 14, color: AppColors.warning)));
  }
}
