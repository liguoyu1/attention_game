import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// A test account profile stored locally.
class TestProfile {
  final String id;
  final String token;
  final String playerId;
  final bool isPro;
  final DateTime createdAt;

  TestProfile({
    required this.id,
    required this.token,
    required this.playerId,
    this.isPro = false,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'token': token,
        'playerId': playerId,
        'isPro': isPro,
        'createdAt': createdAt.toIso8601String(),
      };

  factory TestProfile.fromJson(Map<String, dynamic> j) => TestProfile(
        id: j['id'] as String,
        token: j['token'] as String,
        playerId: j['playerId'] as String? ?? '',
        isPro: j['isPro'] as bool? ?? false,
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}

/// Combined state for the debug accounts panel.
class DebugAccountsState {
  final List<TestProfile> profiles;
  final String? activeProfileId;

  const DebugAccountsState({this.profiles = const [], this.activeProfileId});
}

/// Manages test profiles for account switching in debug mode.
final debugAccountsProvider =
    NotifierProvider<DebugAccountsNotifier, DebugAccountsState>(
  DebugAccountsNotifier.new,
);

class DebugAccountsNotifier extends Notifier<DebugAccountsState> {
  static const _boxName = 'debug_accounts';
  static const _activeKey = 'active_profile_id';

  @override
  DebugAccountsState build() {
    if (!kDebugMode) return const DebugAccountsState();
    try {
      final box = Hive.box(_boxName);
      final raw = box.get('profiles', defaultValue: <dynamic>[]) as List;
      final profiles = raw
          .map((e) => TestProfile.fromJson(e as Map<String, dynamic>))
          .toList();
      final activeId = box.get(_activeKey) as String?;
      return DebugAccountsState(profiles: profiles, activeProfileId: activeId);
    } catch (_) {
      return const DebugAccountsState();
    }
  }

  Future<TestProfile?> createTestAccount() async {
    try {
      final rand = Random();
      final buf = List<int>.generate(32, (_) => rand.nextInt(256));
      final token = base64Encode(buf);
      final playerId = 'debug-${base64UrlEncode(buf.sublist(0, 12))}';

      final profile = TestProfile(
        id: 'test_${DateTime.now().millisecondsSinceEpoch}_${rand.nextInt(9999)}',
        token: token,
        playerId: playerId,
        createdAt: DateTime.now(),
      );

      state = DebugAccountsState(
        profiles: [...state.profiles, profile],
        activeProfileId: state.activeProfileId,
      );
      _persist();
      return profile;
    } catch (e) {
      debugPrint('DebugAccounts: create test account failed: $e');
      return null;
    }
  }

  Future<bool> switchToProfile(String profileId) async {
    final profile = state.profiles.where((p) => p.id == profileId).firstOrNull;
    if (profile == null) {
      debugPrint('[DebugAcct] switchToProfile: profile $profileId not found');
      return false;
    }

    debugPrint('[DebugAcct] switchToProfile: switching to $profileId '
        'isPro=${profile.isPro} state.activeProfileId=${state.activeProfileId}');
    try {
      final box = await Hive.openBox('auth');
      await box.put('anonymousToken', profile.token);
      await box.put('playerId', profile.playerId);

      // Persist active ID to Hive
      final dbBox = Hive.box(_boxName);
      await dbBox.put(_activeKey, profile.id);

      // Update reactive state to trigger UI rebuild
      state = DebugAccountsState(
        profiles: state.profiles,
        activeProfileId: profile.id,
      );
      debugPrint('[DebugAcct] switchToProfile: state updated, '
          'activeProfileId=${state.activeProfileId}');
      return true;
    } catch (e) {
      debugPrint('[DebugAcct] switch failed: $e');
      return false;
    }
  }

  void removeProfile(String profileId) {
    final remaining = state.profiles.where((p) => p.id != profileId).toList();
    final wasActive = state.activeProfileId == profileId;
    state = DebugAccountsState(
      profiles: remaining,
      activeProfileId: wasActive ? null : state.activeProfileId,
    );
    _persist();
  }

  void togglePro(String profileId) {
    final updated = state.profiles.map((p) {
      if (p.id != profileId) return p;
      return TestProfile(
        id: p.id,
        token: p.token,
        playerId: p.playerId,
        isPro: !p.isPro,
        createdAt: p.createdAt,
      );
    }).toList();
    state = DebugAccountsState(
      profiles: updated,
      activeProfileId: state.activeProfileId,
    );
    _persist();
  }

  void _persist() {
    try {
      final box = Hive.box(_boxName);
      box.put('profiles', state.profiles.map((p) => p.toJson()).toList());
      if (state.activeProfileId != null) {
        box.put(_activeKey, state.activeProfileId);
      } else {
        box.delete(_activeKey);
      }
    } catch (e) {
      debugPrint('DebugAccounts: persist failed: $e');
    }
  }
}
