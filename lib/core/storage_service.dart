import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../models/player_progress.dart';
import '../models/level_data.dart';
import '../models/history_record.dart';
import '../models/streak_data.dart';
import '../models/cognitive_profile.dart';
import '../providers/daily_provider.dart';

/// Safe alternative to [Hive.box] that returns `null` instead of throwing.
/// Callers should check the result or use `?.` chaining.
Box<dynamic>? safeBox(String name) {
  try {
    if (!Hive.isBoxOpen(name)) return null;
    return Hive.box(name);
  } catch (_) {
    return null;
  }
}

/// Typed variant for non-nullable scenarios — returns a fallback if unavailable.
Box<T>? safeBoxT<T>(String name) {
  try {
    if (!Hive.isBoxOpen(name)) return null;
    return Hive.box<T>(name);
  } catch (_) {
    return null;
  }
}

class StorageService {
  static const String _progressBox = 'progress';
  static const String _settingsBox = 'settings';
  static const String _historyBox = 'history';
  static const String _dailyBox = 'daily';
  static const String _leaderboardBox = 'leaderboard';
  static const String _streakBox = 'streak';
  static const String _progressKey = 'playerProgress';

  /// Whether a corrupted box was auto-recovered during init (UI may show
  /// a one-time warning banner).
  static bool hadRecovery = false;

  static StorageService? _instance;
  static StorageService get instance {
    if (_instance == null) {
      throw StateError('StorageService not initialized. Call StorageService.init() first.');
    }
    return _instance!;
  }
  static StorageService? get instanceOrNull => _instance;

  late Box _progressBoxRef;
  late Box _settingsBoxRef;

  static Future<void> init() async {
    if (_instance != null) return; // Prevent double initialization

    await Hive.initFlutter();

    // Register adapters
    Hive.registerAdapter(LevelDataAdapter());
    Hive.registerAdapter(PlayerProgressAdapter());
    Hive.registerAdapter(HistoryRecordAdapter());
    Hive.registerAdapter(DailyCompletionAdapter());
    Hive.registerAdapter(StreakDataAdapter());
    Hive.registerAdapter(ProfileSnapshotAdapter());
    Hive.registerAdapter(CognitiveProfileAdapter());

    final s = StorageService();

    // Open every box with isolated error handling — one corrupted box
    // must not prevent the app from launching.
    // Before deleting, attempt to back up the corrupted file for recovery.
    Future<Box<T>> safeOpenTyped<T>(String name) async {
      try {
        return await Hive.openBox<T>(name);
      } catch (e) {
        debugPrint('StorageService: failed to open typed box "$name" ($e); recreating');
        await _tryBackupBox(name);
        hadRecovery = true;
        await Hive.deleteBoxFromDisk(name);
        return await Hive.openBox<T>(name);
      }
    }

    Future<Box<dynamic>> safeOpenUntyped(String name) async {
      try {
        return await Hive.openBox(name);
      } catch (e) {
        debugPrint('StorageService: failed to open untyped box "$name" ($e); recreating');
        await _tryBackupBox(name);
        hadRecovery = true;
        await Hive.deleteBoxFromDisk(name);
        return await Hive.openBox(name);
      }
    }

    s._progressBoxRef = await safeOpenUntyped(_progressBox);
    s._settingsBoxRef = await safeOpenUntyped(_settingsBox);
    await safeOpenTyped<HistoryRecord>(_historyBox);
    await safeOpenTyped<DailyCompletion>(_dailyBox);
    await safeOpenUntyped(_leaderboardBox);
    await safeOpenTyped<StreakData>(_streakBox);
    await safeOpenTyped<CognitiveProfile>('profile');
    await safeOpenTyped<ProfileSnapshot>('profileHistory');
    await safeOpenUntyped('assessment');
    await safeOpenUntyped('ability_test');
    _instance = s;
  }

  /// Attempts to back up a corrupted Hive box file before deletion.
  static Future<void> _tryBackupBox(String name) async {
    try {
      final dir = (await getApplicationDocumentsDirectory()).path;
      final boxFile = File('$dir/$name.hive');
      final lockFile = File('$dir/$name.lock');
      if (await boxFile.exists()) {
        final backupFile = File('$dir/$name.hive.corrupted_backup');
        await boxFile.copy(backupFile.path);
        debugPrint('StorageService: backed up corrupted "$name" to $backupFile');
      }
      if (await lockFile.exists()) {
        try { await lockFile.delete(); } catch (_) {}
      }
    } catch (e) {
      debugPrint('StorageService: could not backup box "$name": $e');
    }
  }

  // ─── Player Progress ───────────────────────────────────

  PlayerProgress loadProgress() {
    final data = _progressBoxRef.get(_progressKey);
    if (data != null && data is PlayerProgress) {
      data.ensureInitialUnlocks();
      return data;
    }
    final fresh = PlayerProgress();
    fresh.ensureInitialUnlocks();
    return fresh;
  }

  Future<void> saveProgress(PlayerProgress progress) async {
    await _progressBoxRef.put(_progressKey, progress);
  }

  // ─── Settings ──────────────────────────────────────────

  bool loadSoundEnabled() {
    final v = _settingsBoxRef.get('soundEnabled');
    return (v is bool) ? v : true;
  }

  Future<void> saveSoundEnabled(bool enabled) async {
    await _settingsBoxRef.put('soundEnabled', enabled);
  }

  bool loadHapticEnabled() {
    final v = _settingsBoxRef.get('hapticEnabled');
    return (v is bool) ? v : true;
  }

  Future<void> saveHapticEnabled(bool enabled) async {
    await _settingsBoxRef.put('hapticEnabled', enabled);
  }

  bool loadHasSeenTutorial() {
    final v = _settingsBoxRef.get('hasSeenTutorial');
    return (v is bool) ? v : false;
  }

  Future<void> saveHasSeenTutorial(bool seen) async {
    await _settingsBoxRef.put('hasSeenTutorial', seen);
  }

  bool hasSeenModeTutorial(String modeKey) {
    final v = _settingsBoxRef.get('tutorial_$modeKey');
    return (v is bool) ? v : false;
  }

  Future<void> markModeTutorialSeen(String modeKey) async {
    await _settingsBoxRef.put('tutorial_$modeKey', true);
  }

  bool hasSeenDailyTutorial() {
    final v = _settingsBoxRef.get('tutorial_daily');
    return (v is bool) ? v : false;
  }

  Future<void> markDailyTutorialSeen() async {
    await _settingsBoxRef.put('tutorial_daily', true);
  }

  bool loadIsPurchased() {
    final v = _settingsBoxRef.get('isPurchased');
    return (v is bool) ? v : false;
  }

  Future<void> saveIsPurchased(bool purchased) async {
    await _settingsBoxRef.put('isPurchased', purchased);
  }

  // ─── Pro free trial ─────────────────────────────────────
  // Every new install gets a 3-day Pro trial starting at the first
  // launch. The start timestamp is persisted in the settings box
  // and is used by `SubscriptionState.isInTrial` to expose a derived
  // `isPro` flag. We never write to this key once the user has an
  // active paid subscription (handled by `clearTrialStart` below).
  static const int _kTrialDays = 3;

  DateTime? loadTrialStart() {
    final v = _settingsBoxRef.get('trialStartedAt');
    if (v is int) {
      return DateTime.fromMillisecondsSinceEpoch(v);
    }
    if (v is String) {
      return DateTime.tryParse(v);
    }
    return null;
  }

  /// Returns the trial start, writing `DateTime.now()` on first
  /// call. Idempotent: subsequent calls return the original
  /// timestamp so the 3-day window doesn't reset on every launch.
  DateTime startOrGetTrial() {
    final existing = loadTrialStart();
    if (existing != null) return existing;
    final now = DateTime.now();
    _settingsBoxRef.put('trialStartedAt', now.millisecondsSinceEpoch);
    return now;
  }

  /// True when the trial is active at [now]. Caller passes `now` so
  /// tests can pin a deterministic time.
  /// Uses calendar-day arithmetic so the trial expires at midnight
  /// of the 3rd day regardless of what time it was started.
  bool isTrialActive([DateTime? now]) {
    final start = loadTrialStart();
    if (start == null) return false;
    final n = now ?? DateTime.now();
    final startDay = DateTime(start.year, start.month, start.day);
    final today = DateTime(n.year, n.month, n.day);
    return today.difference(startDay).inDays < _kTrialDays;
  }

  int get trialDaysTotal => _kTrialDays;

  /// Days remaining in the trial at [now], or 0 when expired /
  /// not started. Used by the paywall banner to render the
  /// countdown.
  int trialDaysRemaining([DateTime? now]) {
    final start = loadTrialStart();
    if (start == null) return 0;
    final n = now ?? DateTime.now();
    final startDay = DateTime(start.year, start.month, start.day);
    final today = DateTime(n.year, n.month, n.day);
    final elapsed = today.difference(startDay).inDays;
    final remaining = _kTrialDays - elapsed;
    return remaining > 0 ? remaining : 0;
  }

  /// Called when the user converts to a paid subscription. We keep
  /// the timestamp so the UI can still show "you saved N days" if
  /// we want to surface that, but the actual gating logic prefers
  /// the paid `isPro` flag.
  Future<void> clearTrialStart() async {
    await _settingsBoxRef.delete('trialStartedAt');
  }

  // ─── Auth token ──────────────────────────────────────────
  // Encrypt/decrypt sensitive values with a simple XOR + Base64 obfuscation.
  // For production iOS, consider flutter_secure_storage for keychain-backed
  // storage. This is a defense-in-depth layer on top of Hive.
  static const String _obfuscationKey = 'af_2024_key_v1';

  static String _obfuscate(String value) {
    final bytes = utf8.encode(value);
    final keyBytes = utf8.encode(_obfuscationKey);
    final result = List<int>.generate(bytes.length, (i) => bytes[i] ^ keyBytes[i % keyBytes.length]);
    return base64Encode(result);
  }

  static String _deobfuscate(String encoded) {
    try {
      final bytes = base64Decode(encoded);
      final keyBytes = utf8.encode(_obfuscationKey);
      final result = List<int>.generate(bytes.length, (i) => bytes[i] ^ keyBytes[i % keyBytes.length]);
      return utf8.decode(result);
    } catch (_) {
      return encoded; // Fallback for legacy un-obfuscated values
    }
  }

  String? getAuthToken() {
    final raw = _settingsBoxRef.get('auth_token') as String?;
    if (raw == null) return null;
    // Try deobfuscate; if it fails (legacy data), return raw
    try { return _deobfuscate(raw); } catch (_) { return raw; }
  }

  Future<void> saveAuthToken(String token) async {
    await _settingsBoxRef.put('auth_token', _obfuscate(token));
  }

  String? getPlayerId() => _settingsBoxRef.get('player_id') as String?;
  Future<void> savePlayerId(String id) => _settingsBoxRef.put('player_id', id);

  String? getEmail() {
    final raw = _settingsBoxRef.get('email') as String?;
    if (raw == null) return null;
    try { return _deobfuscate(raw); } catch (_) { return raw; }
  }

  Future<void> saveEmail(String email) async {
    await _settingsBoxRef.put('email', _obfuscate(email));
  }

  String? getDisplayName() => _settingsBoxRef.get('display_name') as String?;
  Future<void> saveDisplayName(String name) => _settingsBoxRef.put('display_name', name);

  bool getNotificationsEnabled() {
    final v = _settingsBoxRef.get('notificationsEnabled');
    return (v is bool) ? v : true;
  }

  Future<void> saveNotificationsEnabled(bool enabled) async {
    await _settingsBoxRef.put('notificationsEnabled', enabled);
  }

  String? getOfflineQueue() => _settingsBoxRef.get('offline_queue') as String?;
  Future<void> saveOfflineQueue(String json) => _settingsBoxRef.put('offline_queue', json);

  Future<void> clearAuth() async {
    await _settingsBoxRef.delete('auth_token');
    await _settingsBoxRef.delete('player_id');
    await _settingsBoxRef.delete('email');
    await _settingsBoxRef.delete('display_name');
  }

  // ─── Achievements ────────────────────────────────────────
  String? getAchievements() => _settingsBoxRef.get('achievements') as String?;
  Future<void> saveAchievements(String json) => _settingsBoxRef.put('achievements', json);

  // ─── Game counter (persistent interstitial ad throttle) ──
  int loadGameCount() {
    final v = _settingsBoxRef.get('gameCount');
    return (v is int) ? v : 0;
  }

  Future<void> saveGameCount(int count) async {
    await _settingsBoxRef.put('gameCount', count);
  }

  // ─── Milestones ───────────────────────────────────────────
  // Persisted as a JSON list of acknowledged milestone ids. We use the
  // settings box (not a dedicated box) to avoid creating another
  // typeId and adapter.
  List<String> getMilestonesAck() {
    final raw = _settingsBoxRef.get('milestones_acknowledged') as String?;
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return decoded.map((e) => e.toString()).toList();
    } catch (_) {}
    return const [];
  }

  Future<void> saveMilestonesAck(List<String> ids) async {
    await _settingsBoxRef.put('milestones_acknowledged', jsonEncode(ids));
  }

  // ─── Generic settings ─────────────────────────────────────
  String? getSetting(String key) => _settingsBoxRef.get(key) as String?;
  Future<void> saveSetting(String key, String value) =>
      _settingsBoxRef.put(key, value);
  Future<void> deleteSetting(String key) =>
      _settingsBoxRef.delete(key);

  // ─── Daily challenge counter ───────────────────────────────
  int getDailyChallengeCount() {
    final v = _settingsBoxRef.get('dailyChallengeCount');
    return (v is int) ? v : 0;
  }

  Future<void> incrementDailyChallengeCount() async {
    await _settingsBoxRef.put('dailyChallengeCount', getDailyChallengeCount() + 1);
  }
}
