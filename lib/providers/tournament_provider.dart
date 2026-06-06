import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/tournament.dart';
import '../services/api_client.dart';

class TournamentState {
  final Tournament? tournament;
  final TournamentEntry? myEntry;
  final List<TournamentEntry> leaderboard;
  final int totalEntries;
  final int entriesToday;
  final bool loading;
  final String? error;

  const TournamentState({
    this.tournament,
    this.myEntry,
    this.leaderboard = const [],
    this.totalEntries = 0,
    this.entriesToday = 0,
    this.loading = false,
    this.error,
  });

  TournamentState copyWith({
    Tournament? tournament,
    TournamentEntry? myEntry,
    List<TournamentEntry>? leaderboard,
    int? totalEntries,
    int? entriesToday,
    bool? loading,
    String? error,
    bool clearError = false,
  }) {
    return TournamentState(
      tournament: tournament ?? this.tournament,
      myEntry: myEntry ?? this.myEntry,
      leaderboard: leaderboard ?? this.leaderboard,
      totalEntries: totalEntries ?? this.totalEntries,
      entriesToday: entriesToday ?? this.entriesToday,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class TournamentNotifier extends Notifier<TournamentState> {
  final ApiClient _api = ApiClient();

  @override
  TournamentState build() {
    _fetchCurrent();
    return const TournamentState(loading: true);
  }

  Future<void> _fetchCurrent() async {
    try {
      final data = await _api.getCurrentTournament();
      final leaderboardData = await _api.getTournamentLeaderboard();

      final tournament = Tournament.fromJson(data);

      TournamentEntry? myEntry;
      if (data['myEntry'] != null) {
        myEntry = TournamentEntry.fromJson(data['myEntry'] as Map<String, dynamic>);
      }

      final leaderboardList = (leaderboardData['entries'] as List<dynamic>?)
              ?.map((e) => TournamentEntry.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [];

      state = TournamentState(
        tournament: tournament,
        myEntry: myEntry,
        leaderboard: leaderboardList,
        totalEntries: leaderboardData['total'] as int? ?? 0,
      );
    } catch (e) {
      debugPrint('TournamentNotifier: failed to fetch: $e');
      state = TournamentState(error: '无法加载锦标赛数据');
    }
  }

  Future<void> submitScore({
    required int score,
    required double accuracy,
    required int stars,
  }) async {
    try {
      final result = await _api.submitTournamentScore(
        score: score,
        accuracy: accuracy,
        stars: stars,
      );
      state = state.copyWith(
        entriesToday: result['entriesToday'] as int? ?? 0,
      );
      await _fetchCurrent();
    } catch (e) {
      debugPrint('TournamentNotifier: submit failed: $e');
    }
  }

  Future<void> refresh() async {
    state = state.copyWith(loading: true, clearError: true);
    await _fetchCurrent();
  }
}

final tournamentProvider =
    NotifierProvider<TournamentNotifier, TournamentState>(
  TournamentNotifier.new,
);
