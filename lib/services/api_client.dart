import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import '../models/game_mode.dart';

/// Centralized API client for the attention_game backend.
/// Manages anonymous auth token and provides typed responses.
class ApiClient {
  // Backend base URL — production: Railway deployment
  static const String _defaultBaseUrl = 'https://attention-api-production.up.railway.app';
  static const String _tokenBox = 'auth';
  static const String _tokenKey = 'anonymousToken';

  final String baseUrl;
  final http.Client _http = http.Client();
  String? _token;

  ApiClient({String? baseUrl}) : baseUrl = baseUrl ?? _defaultBaseUrl;

  // ─── Auth ───────────────────────────────────────────────

  Future<String> getToken() async {
    if (_token != null) return _token!;

    // Try loading from Hive (previously saved JWT or local fallback)
    final box = await Hive.openBox(_tokenBox);
    final stored = box.get(_tokenKey) as String?;
    if (stored != null && stored.isNotEmpty) {
      _token = stored;
      return _token!;
    }

    // Local-only fallback — no server-side account created.
    // Server features (leaderboard, daily, tournament) require explicit
    // login/register; local gameplay works without any account.
    final fallback = 'local-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(99999)}';
    _token = fallback;
    await box.put(_tokenKey, fallback);
    return fallback;
  }


  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body, {
    int retries = 1,
  }) async {
    final token = await getToken();
    final resp = await _http.post(
      Uri.parse('$baseUrl$path'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(body),
    );
    if (resp.statusCode == 401 && retries > 0) {
      // Stale JWT — clear and retry once (no anonymous re-registration)
      debugPrint('ApiClient: 401 on POST $path — clearing token and retrying');
      _token = null;
      final box = await Hive.openBox(_tokenBox);
      await box.delete(_tokenKey);
      return _post(path, body, retries: retries - 1);
    }
    if (resp.statusCode >= 400) {
      throw ApiException(resp.statusCode, resp.body);
    }
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> _get(String path, {int retries = 1}) async {
    final token = await getToken();
    final resp = await _http.get(
      Uri.parse('$baseUrl$path'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );
    if (resp.statusCode == 401 && retries > 0) {
      // Stale JWT — clear and retry once (no anonymous re-registration)
      debugPrint('ApiClient: 401 on GET $path — clearing token and retrying');
      _token = null;
      final box = await Hive.openBox(_tokenBox);
      await box.delete(_tokenKey);
      return _get(path, retries: retries - 1);
    }
    if (resp.statusCode >= 400) {
      throw ApiException(resp.statusCode, resp.body);
    }
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  // ─── Scores / Leaderboard ────────────────────────────────

  /// Submit a score. Returns { id, rank }
  Future<Map<String, dynamic>> submitScore({
    required GameMode mode,
    required int score,
    required double accuracy,
    required int stars,
    required int level,
    String signature = '',
  }) async {
    return _post('/v1/scores', {
      'mode': mode.name,
      'score': score,
      'accuracy': accuracy,
      'stars': stars,
      'level': level,
      'signature': signature,
    });
  }

  /// Get leaderboard for a mode. Returns { entries, myRank, myScore, total }
  Future<Map<String, dynamic>> getLeaderboard(
    GameMode mode, {
    int limit = 10,
    int offset = 0,
  }) async {
    return _get('/v1/leaderboard/${mode.name}?limit=$limit&offset=$offset');
  }

  // ─── Daily Challenge ─────────────────────────────────────

  /// Get today's daily challenge. Returns { mode, level, completed, myScore, myStars }
  Future<Map<String, dynamic>> getDailyChallenge() async {
    return _get('/v1/daily');
  }

  /// Complete today's daily challenge.
  Future<Map<String, dynamic>> completeDailyChallenge({
    required int score,
    required int stars,
  }) async {
    return _post('/v1/daily/complete', {
      'score': score,
      'stars': stars,
    });
  }

  // ─── Weekly Tournament ───────────────────────────────────

  /// Get current weekly tournament info + my entry.
  Future<Map<String, dynamic>> getCurrentTournament() async {
    return _get('/v1/tournament/current');
  }

  /// Submit a score to the current tournament.
  Future<Map<String, dynamic>> submitTournamentScore({
    required int score,
    required double accuracy,
    required int stars,
  }) async {
    return _post('/v1/tournament/submit', {
      'score': score,
      'accuracy': accuracy,
      'stars': stars,
    });
  }

  /// Get tournament leaderboard.
  Future<Map<String, dynamic>> getTournamentLeaderboard({
    int limit = 50,
    int offset = 0,
  }) async {
    return _get('/v1/tournament/leaderboard?limit=$limit&offset=$offset');
  }

  /// Get tournament history.
  Future<Map<String, dynamic>> getTournamentHistory() async {
    return _get('/v1/tournament/history');
  }

  // ─── Friend Challenges ──────────────────────────────────

  Future<Map<String, dynamic>> createChallenge({
    required String mode,
    required int level,
    required int score,
    required int stars,
  }) async {
    return _post('/v1/challenges/create', {
      'mode': mode,
      'level': level,
      'score': score,
      'stars': stars,
    });
  }

  Future<Map<String, dynamic>> getChallenge(String code) async {
    return _get('/v1/challenges/$code');
  }

  Future<Map<String, dynamic>> acceptChallenge({
    required String code,
    required int score,
    required int stars,
  }) async {
    return _post('/v1/challenges/$code/accept', {
      'score': score,
      'stars': stars,
    });
  }

  Future<Map<String, dynamic>> getMyChallenges() async {
    return _get('/v1/challenges/my');
  }

  // ─── Auth ────────────────────────────────────────────────

  /// Send a POST without the anonymous auth header (used for register/login).
  Future<Map<String, dynamic>> _postUnauthenticated(
    String path,
    Map<String, dynamic> body,
  ) async {
    final resp = await _http.post(
      Uri.parse('$baseUrl$path'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    if (resp.statusCode >= 400) {
      throw ApiException(resp.statusCode, resp.body);
    }
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> register(String email, String password, {String? displayName}) async {
    final data = await _postUnauthenticated('/v1/auth/register', {
      'email': email,
      'password': password,
      // ignore: use_null_aware_elements
      if (displayName != null) 'displayName': displayName,
    });
    // Replace anonymous token with JWT
    final jwt = data['token'] as String?;
    if (jwt != null) {
      _token = jwt;
      final box = await Hive.openBox(_tokenBox);
      await box.put(_tokenKey, _obfuscate(jwt));
    }
    return data;
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final data = await _postUnauthenticated('/v1/auth/login', {
      'email': email,
      'password': password,
    });
    // Replace anonymous token with JWT
    final jwt = data['token'] as String?;
    if (jwt != null) {
      _token = jwt;
      final box = await Hive.openBox(_tokenBox);
      await box.put(_tokenKey, _obfuscate(jwt));
    }
    return data;
  }

  Future<Map<String, dynamic>> linkEmail(String email, String password) async {
    return _post('/v1/auth/link-email', {
      'email': email,
      'password': password,
    });
  }

  Future<Map<String, dynamic>> _delete(String path, {int retries = 1}) async {
    final token = await getToken();
    final resp = await _http.delete(
      Uri.parse('$baseUrl$path'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );
    if (resp.statusCode == 401 && retries > 0) {
      debugPrint('ApiClient: 401 on DELETE $path — clearing token and retrying');
      _token = null;
      final box = await Hive.openBox(_tokenBox);
      await box.delete(_tokenKey);
      return _delete(path, retries: retries - 1);
    }
    if (resp.statusCode >= 400) {
      throw ApiException(resp.statusCode, resp.body);
    }
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  /// Permanently delete the authenticated account on the server.
  Future<Map<String, dynamic>> deleteAccount() async {
    return _delete('/v1/auth/account');
  }

  // Token obfuscation helpers (mirror StorageService)
  static const String _obfuscationKey = 'attention_forge_2024';
  static String _obfuscate(String text) {
    final keyBytes = utf8.encode(_obfuscationKey);
    final textBytes = utf8.encode(text);
    final result = List<int>.generate(textBytes.length, (i) => textBytes[i] ^ keyBytes[i % keyBytes.length]);
    return base64Encode(result);
  }

  /// Expose token setter for AuthNotifier to sync after login/register.
  Future<void> setToken(String token) async {
    _token = token;
    final box = await Hive.openBox(_tokenBox);
    await box.put(_tokenKey, _obfuscate(token));
  }
}

class ApiException implements Exception {
  final int statusCode;
  final String body;

  ApiException(this.statusCode, this.body);

  @override
  String toString() => 'ApiException($statusCode): $body';
}
