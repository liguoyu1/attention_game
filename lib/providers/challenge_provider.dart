import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/challenge.dart';
import '../services/api_client.dart';

class ChallengeState {
  final List<Challenge> challenges;
  final bool loading;
  final String? error;
  final String? lastSharedCode;

  const ChallengeState({
    this.challenges = const [],
    this.loading = false,
    this.error,
    this.lastSharedCode,
  });
}

class ChallengeNotifier extends Notifier<ChallengeState> {
  final ApiClient _api = ApiClient();

  @override
  ChallengeState build() {
    _fetchMyChallenges();
    return const ChallengeState(loading: true);
  }

  Future<void> _fetchMyChallenges() async {
    try {
      final data = await _api.getMyChallenges();
      final list = (data['challenges'] as List<dynamic>?)
              ?.map((e) => Challenge.fromJson(e as Map<String, dynamic>))
              .toList() ?? [];
      state = ChallengeState(challenges: list);
    } catch (e) {
      debugPrint('ChallengeNotifier: fetch failed: $e');
      state = const ChallengeState(error: '无法加载挑战');
    }
  }

  Future<String?> createChallenge({
    required String mode,
    required int level,
    required int score,
    required int stars,
  }) async {
    try {
      final data = await _api.createChallenge(
        mode: mode, level: level, score: score, stars: stars,
      );
      final challenge = Challenge.fromJson(data['challenge'] as Map<String, dynamic>);
      state = ChallengeState(
        challenges: [challenge, ...state.challenges],
        lastSharedCode: challenge.code,
      );
      return challenge.code;
    } catch (e) {
      debugPrint('ChallengeNotifier: create failed: $e');
      return null;
    }
  }

  Future<void> refresh() async {
    state = const ChallengeState(loading: true);
    await _fetchMyChallenges();
  }
}

final challengeProvider = NotifierProvider<ChallengeNotifier, ChallengeState>(
  ChallengeNotifier.new,
);
