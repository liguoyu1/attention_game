import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/storage_service.dart';
import 'debug_accounts_provider.dart';
import 'debug_pro_overrides.dart';
import '../services/api_client.dart';

/// Represents a single streak milestone (e.g. 7-day, 30-day badge).
class MilestoneData {
  final int days;
  final String emoji;
  final String title;
  final String subtitle;
  final int color;

  const MilestoneData({
    required this.days,
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  factory MilestoneData.fromJson(Map<String, dynamic> json) {
    final hex = (json['color'] as String?) ?? '#000000';
    return MilestoneData(
      days: (json['days'] as num?)?.toInt() ?? 0,
      emoji: (json['emoji'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      subtitle: (json['subtitle'] as String?) ?? '',
      color: int.parse(hex.replaceFirst('#', '0xFF')),
    );
  }

  /// Default milestones used as fallback when backend is unreachable.
  static const List<MilestoneData> defaults = [
    MilestoneData(days: 3, emoji: '🌱', title: '初露锋芒', subtitle: '已连续 3 天训练，习惯正在养成！', color: 0xFF10B981),
    MilestoneData(days: 7, emoji: '🔥', title: '一周达人', subtitle: '坚持一周了，你的大脑正在变强！', color: 0xFFF59E0B),
    MilestoneData(days: 14, emoji: '⚡', title: '两周战士', subtitle: '连续两周！自律让你与众不同', color: 0xFF8B5CF6),
    MilestoneData(days: 30, emoji: '🏆', title: '月度冠军', subtitle: '整整一个月！你已经超越 90% 的人', color: 0xFFEF4444),
    MilestoneData(days: 60, emoji: '💎', title: '钻石毅力', subtitle: '两个月不间断，钢铁般的意志力', color: 0xFF3B82F6),
    MilestoneData(days: 100, emoji: '👑', title: '百天王者', subtitle: '100 天！这是传奇级别的坚持', color: 0xFFD97706),
    MilestoneData(days: 200, emoji: '🌟', title: '璀璨星辰', subtitle: '200 天如一日，你已经不是普通人了', color: 0xFF6366F1),
    MilestoneData(days: 365, emoji: '🎯', title: '年度传说', subtitle: '一整年！你的名字将被永远铭记', color: 0xFF059669),
  ];

  /// Returns the milestone matching [streakDays], or null.
  static MilestoneData? hit(int streakDays, List<MilestoneData> milestones) {
    for (final m in milestones) {
      if (m.days == streakDays) return m;
    }
    return null;
  }
}

class SubscriptionState {
  /// Raw server-side Pro flag from the backend subscription
  /// endpoint. Does not include the local 3-day free trial — see
  /// [isPro] for the user-facing combined value.
  final bool backendIsPro;
  final DateTime? expiry;

  /// Days until the paid subscription expires (0 = expired or not
  /// subscribed). Computed by the server using calendar-day math.
  /// When this is 1-3, the client shows an in-app renewal reminder.
  final int daysUntilExpiry;

  final bool loading;
  final String? error;

  /// Trial bookkeeping. `trialStartedAt` is set on first call to
  /// `startOrGetTrial` and is the wall-clock anchor for the 3-day
  /// free-Pro window.
  final DateTime? trialStartedAt;
  final int trialDaysTotal;

  /// Pricing configured on the server side. The client uses these
  /// to display the subscription price — no hardcoded values.
  final String priceLabel;
  final int price;

  /// Streak milestones configured on the server side.
  final List<MilestoneData> milestones;

  /// Debug-only: true when a debug test profile with Pro toggle is active.
  /// Only effective in kDebugMode.
  final bool debugProOverride;

  /// Debug-only: true when any debug test profile is active (Free or Pro),
  /// meaning the 3-day trial is suppressed for testing purposes.
  final bool debugTestAccountActive;

  const SubscriptionState({
    this.backendIsPro = false,
    this.expiry,
    this.daysUntilExpiry = 0,
    this.loading = false,
    this.error,
    this.trialStartedAt,
    this.trialDaysTotal = 3,
    this.priceLabel = '',
    this.price = 0,
    this.milestones = const [],
    this.debugProOverride = false,
    this.debugTestAccountActive = false,
  });

  /// User-facing Pro flag. True if the user has an active paid
  /// subscription OR is inside the 3-day free trial window OR a
  /// debug test profile with Pro is active.
  bool get isPro => backendIsPro || _isInTrial() || debugProOverride;

  /// True only when the user has a real paid subscription (backend).
  /// Trial-only users do NOT qualify as paid Pro.
  bool get isPaidPro => backendIsPro;

  /// True when the paid subscription is about to expire (1-3 days
  /// remaining) — the client should show a renewal reminder.
  /// Only applies to real paid subs, not the free trial.
  bool get showExpiryWarning => backendIsPro && !_isInTrial() && daysUntilExpiry >= 1 && daysUntilExpiry <= 3;

  /// Remaining days in the trial (0 when expired or not started).
  /// Uses calendar-day arithmetic so the trial expires at midnight
  /// of the 3rd day regardless of what time it was started.
  int get trialDaysRemaining {
    final start = trialStartedAt;
    if (start == null) return 0;
    final now = DateTime.now();
    final startDay = DateTime(start.year, start.month, start.day);
    final today = DateTime(now.year, now.month, now.day);
    final elapsed = today.difference(startDay).inDays;
    final remaining = trialDaysTotal - elapsed;
    return remaining > 0 ? remaining : 0;
  }

  bool _isInTrial() {
    final start = trialStartedAt;
    if (start == null) return false;
    final now = DateTime.now();
    final startDay = DateTime(start.year, start.month, start.day);
    final today = DateTime(now.year, now.month, now.day);
    return today.difference(startDay).inDays < trialDaysTotal;
  }
}

class SubscriptionNotifier extends Notifier<SubscriptionState> {
  final ApiClient _api = ApiClient();

  @override
  SubscriptionState build() {
    // Seed the trial on the very first build so a brand-new install
    // can immediately see all Pro features. The timestamp is
    // persisted and reused on every subsequent build.
    final store = StorageService.instanceOrNull;
    final trialStart = store?.startOrGetTrial();
    _checkStatus();

    // Watch debug accounts so pro-override reacts to toggles.
    if (kDebugMode) {
      ref.watch(debugAccountsProvider);
    }

    // When a debug test account is active, suppress the 3-day trial
    // so Free vs Pro permission differences are clearly visible.
    final debugActivePro = _readDebugProOverride();
    final hasActiveTestAccount = _hasActiveTestAccount();
    final effectiveTrialStart = hasActiveTestAccount ? null : trialStart;

    debugPrint('[Sub] build: hasActiveTestAccount=$hasActiveTestAccount'
        ' debugProOverride=$debugActivePro trialStart=$trialStart'
        ' effectiveTrialStart=$effectiveTrialStart');

    return SubscriptionState(
      trialStartedAt: effectiveTrialStart,
      trialDaysTotal: store?.trialDaysTotal ?? 3,
      debugProOverride: debugActivePro,
      debugTestAccountActive: hasActiveTestAccount,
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
      final daysUntilExpiry = data['daysUntilExpiry'] as int? ?? 0;
      final priceLabel = data['priceLabel'] as String? ?? '';
      final price = data['price'] as int? ?? 0;

      // Parse milestones from server, fallback to defaults
      List<MilestoneData> milestones = MilestoneData.defaults;
      final rawMilestones = data['milestones'];
      if (rawMilestones is List && rawMilestones.isNotEmpty) {
        milestones = rawMilestones
            .map((m) => MilestoneData.fromJson(m as Map<String, dynamic>))
            .toList();
      }

      // Preserve the trial fields and debug pro override when
      // merging in the backend response.
      state = SubscriptionState(
        backendIsPro: backendIsPro,
        expiry: expiry,
        daysUntilExpiry: daysUntilExpiry,
        priceLabel: priceLabel,
        price: price,
        milestones: milestones,
        trialStartedAt: state.trialStartedAt,
        trialDaysTotal: state.trialDaysTotal,
        debugProOverride: _readDebugProOverride(),
        debugTestAccountActive: _hasActiveTestAccount(),
      );
    } catch (e) {
      debugPrint('[Sub] _checkStatus failed: $e');
      // Even when the backend is unreachable, keep the trial alive
      // — we don't want a flaky network to lock the user out of
      // their free window. Milestones default to built-in.
      // BUT: if a debug test account is active, suppress the trial
      // so Free vs Pro differences are visible.
      final hasAcct = _hasActiveTestAccount();
      final suppressedTrialStart = hasAcct ? null : state.trialStartedAt;
      debugPrint('[Sub] _checkStatus catch: hasActiveTestAccount=$hasAcct'
          ' suppressedTrialStart=$suppressedTrialStart'
          ' debugProOverride=${_readDebugProOverride()}');
      state = SubscriptionState(
        backendIsPro: false,
        trialStartedAt: suppressedTrialStart,
        trialDaysTotal: state.trialDaysTotal,
        debugProOverride: _readDebugProOverride(),
        debugTestAccountActive: hasAcct,
        milestones: MilestoneData.defaults,
        error: '无法获取订阅状态',
      );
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
      state = state.copyWith(backendIsPro: backendIsPro, debugTestAccountActive: _hasActiveTestAccount());
      return backendIsPro;
    } catch (e) {
      debugPrint('SubscriptionNotifier: verify receipt failed: $e');
      return false;
    }
  }

  Future<void> startTrial() async {
    final store = StorageService.instanceOrNull;
    if (store == null) return;
    store.startOrGetTrial();
    // Refresh state to pick up the new trialStartedAt
    state = SubscriptionState(
      trialStartedAt: store.loadTrialStart(),
      trialDaysTotal: state.trialDaysTotal,
      backendIsPro: state.backendIsPro,
      expiry: state.expiry,
      daysUntilExpiry: state.daysUntilExpiry,
      priceLabel: state.priceLabel,
      price: state.price,
      milestones: state.milestones,
      debugProOverride: _readDebugProOverride(),
      debugTestAccountActive: _hasActiveTestAccount(),
    );
  }

  Future<void> refresh() async {
    await _checkStatus();
  }

  /// Read the debug test-account pro override flag.
  bool _readDebugProOverride() {
    if (!kDebugMode) return false;
    try {
      final acct = ref.read(debugAccountsProvider);
      return debugProOverride(acct.profiles, acct.activeProfileId);
    } catch (_) {
      return false;
    }
  }

  /// True when a debug test profile is active (regardless of Pro/Free).
  bool _hasActiveTestAccount() {
    if (!kDebugMode) return false;
    try {
      return ref.read(debugAccountsProvider).activeProfileId != null;
    } catch (_) {
      return false;
    }
  }
}

extension on SubscriptionState {
  SubscriptionState copyWith({
    bool? backendIsPro,
    DateTime? expiry,
    int? daysUntilExpiry,
    bool? loading,
    String? error,
    DateTime? trialStartedAt,
    int? trialDaysTotal,
    String? priceLabel,
    int? price,
    List<MilestoneData>? milestones,
    bool? debugTestAccountActive,
  }) =>
      SubscriptionState(
        backendIsPro: backendIsPro ?? this.backendIsPro,
        expiry: expiry ?? this.expiry,
        daysUntilExpiry: daysUntilExpiry ?? this.daysUntilExpiry,
        loading: loading ?? this.loading,
        error: error,
        trialStartedAt: trialStartedAt ?? this.trialStartedAt,
        trialDaysTotal: trialDaysTotal ?? this.trialDaysTotal,
        priceLabel: priceLabel ?? this.priceLabel,
        price: price ?? this.price,
        milestones: milestones ?? this.milestones,
        debugTestAccountActive: debugTestAccountActive ?? this.debugTestAccountActive,
      );
}

final subscriptionProvider =
    NotifierProvider<SubscriptionNotifier, SubscriptionState>(
  SubscriptionNotifier.new,
);
