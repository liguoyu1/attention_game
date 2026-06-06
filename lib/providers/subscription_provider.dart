import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/storage_service.dart';
import '../services/api_client.dart';

class SubscriptionState {
  /// Raw server-side Pro flag from the backend subscription
  /// endpoint. Does not include the local 3-day free trial — see
  /// [isPro] for the user-facing combined value.
  final bool backendIsPro;
  final DateTime? expiry;
  final bool loading;
  final String? error;

  /// Trial bookkeeping. `trialStartedAt` is set on first call to
  /// `startOrGetTrial` and is the wall-clock anchor for the 3-day
  /// free-Pro window.
  final DateTime? trialStartedAt;
  final int trialDaysTotal;

  const SubscriptionState({
    this.backendIsPro = false,
    this.expiry,
    this.loading = false,
    this.error,
    this.trialStartedAt,
    this.trialDaysTotal = 3,
  });

  /// User-facing Pro flag. True if the user has an active paid
  /// subscription OR is inside the 3-day free trial window.
  bool get isPro => backendIsPro || _isInTrial();

  /// Remaining days in the trial (0 when expired or not started).
  int get trialDaysRemaining {
    final start = trialStartedAt;
    if (start == null) return 0;
    final elapsed = DateTime.now().difference(start).inDays;
    final remaining = trialDaysTotal - elapsed;
    return remaining > 0 ? remaining : 0;
  }

  bool _isInTrial() {
    final start = trialStartedAt;
    if (start == null) return false;
    return DateTime.now().difference(start).inDays < trialDaysTotal;
  }
}

class SubscriptionNotifier extends Notifier<SubscriptionState> {
  final ApiClient _api = ApiClient();

  @override
  SubscriptionState build() {
    // Seed the trial on the very first build so a brand-new install
    // can immediately see all Pro features. The timestamp is
    // persisted and reused on every subsequent build.
    final trialStart = StorageService.instance.startOrGetTrial();
    _checkStatus();
    return SubscriptionState(
      trialStartedAt: trialStart,
      trialDaysTotal: StorageService.instance.trialDaysTotal,
    );
  }

  Future<void> _checkStatus() async {
    try {
      final data = await _api.getSubscriptionStatus();
      final backendIsPro = data['isPro'] as bool? ?? false;
      DateTime? expiry;
      if (data['expiry'] != null) {
        expiry = DateTime.tryParse(data['expiry'] as String);
      }
      // Preserve the trial fields when merging in the backend
      // response.
      state = SubscriptionState(
        backendIsPro: backendIsPro,
        expiry: expiry,
        trialStartedAt: state.trialStartedAt,
        trialDaysTotal: state.trialDaysTotal,
      );
    } catch (e) {
      debugPrint('SubscriptionNotifier: failed to check status: $e');
      // Even when the backend is unreachable, keep the trial alive
      // — we don't want a flaky network to lock the user out of
      // their free window.
      state = state.copyWith(error: '无法获取订阅状态');
    }
  }

  Future<String?> getStripeCheckoutUrl() async {
    try {
      final data = await _api.createStripeCheckout();
      return data['url'] as String?;
    } catch (e) {
      debugPrint('SubscriptionNotifier: create checkout failed: $e');
      return null;
    }
  }

  Future<bool> verifyReceipt(String receipt, String provider) async {
    try {
      final data =
          await _api.verifyReceipt(receipt: receipt, provider: provider);
      final backendIsPro = data['isPro'] as bool? ?? false;
      state = state.copyWith(backendIsPro: backendIsPro);
      return backendIsPro;
    } catch (e) {
      debugPrint('SubscriptionNotifier: verify receipt failed: $e');
      return false;
    }
  }

  Future<void> refresh() async {
    await _checkStatus();
  }
}

extension on SubscriptionState {
  SubscriptionState copyWith({
    bool? backendIsPro,
    DateTime? expiry,
    bool? loading,
    String? error,
    DateTime? trialStartedAt,
    int? trialDaysTotal,
  }) =>
      SubscriptionState(
        backendIsPro: backendIsPro ?? this.backendIsPro,
        expiry: expiry ?? this.expiry,
        loading: loading ?? this.loading,
        error: error,
        trialStartedAt: trialStartedAt ?? this.trialStartedAt,
        trialDaysTotal: trialDaysTotal ?? this.trialDaysTotal,
      );
}

final subscriptionProvider =
    NotifierProvider<SubscriptionNotifier, SubscriptionState>(
  SubscriptionNotifier.new,
);
