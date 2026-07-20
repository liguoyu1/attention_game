import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import '../models/game_mode.dart';

/// Centralized API client for the attention_game backend.
/// Manages anonymous auth token and provides typed responses.
class ApiClient {
  static const String _defaultBaseUrl = 'https://attention-api-production.up.railway.app';
  static const String _tokenBox = 'auth';
  static const String _tokenKey = 'anonymousToken';

  final String baseUrl;
  final http.Client _http = http.Client();
  final Duration requestTimeout;
  String? _token;

  ApiClient({
    String? baseUrl,
    this.requestTimeout = const Duration(seconds: 10),
  }) : baseUrl = baseUrl ?? _defaultBaseUrl;

  // ─── Auth ───────────────────────────────────────────────

  Future<String> getToken() async {
    if (_token != null) return _token!;

    // Try loading from Hive (previously saved JWT)
    final box = await Hive.openBox(_tokenBox);
    final stored = box.get(_tokenKey) as String?;
    if (stored != null && stored.isNotEmpty) {
      _token = stored;
      return _token!;
    }

    // No token yet → auto-register as anonymous user on server,
    return _anonymousAuth();
  }

  Future<String> _anonymousAuth() async {
    try {
      final resp = await _http.post(
        Uri.parse('$baseUrl/v1/auth/anonymous'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(requestTimeout);
      if (resp.statusCode >= 400) {
        debugPrint('ApiClient: anonymous auth failed (${resp.statusCode}), using local fallback');
        return _localFallback();
      }
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final jwt = data['token'] as String;
      _token = jwt;
      final box = await Hive.openBox(_tokenBox);
      await box.put(_tokenKey, jwt);
      debugPrint('ApiClient: anonymous auth OK, playerId=${data['playerId']}');
      return jwt;
    } catch (e) {
      debugPrint('ApiClient: anonymous auth error ($e), using local fallback');
      return _localFallback();
    }
  }

  Future<String> _localFallback() async {
    final fallback = 'local-${DateTime.now().millisecondsSinceEpoch}-${Random().nextInt(99999)}';
    _token = fallback;
    final box = await Hive.openBox(_tokenBox);
    await box.put(_tokenKey, fallback);
    return fallback;
  }

  /// Shared send method with timeout, 401 refresh, and backoff retry.
  Future<Map<String, dynamic>> _send({
    required String method,
    required String path,
    Map<String, dynamic>? body,
    int retries = 2,
  }) async {
    for (int attempt = 0; attempt <= retries; attempt++) {
      if (attempt > 0) {
        final delay = Duration(milliseconds: (pow(2, attempt) * 1000).toInt());
        await Future.delayed(delay);
      }
      try {
        final result = await _sendOnce(method: method, path: path, body: body);
        return result;
      } on ApiException catch (e) {
        // 401 → clear token and retry once
        if (e.statusCode == 401 && attempt < retries) {
          debugPrint('ApiClient: 401 on $method $path — clearing token and retrying');
          _token = null;
          final box = await Hive.openBox(_tokenBox);
          await box.delete(_tokenKey);
          continue;
        }
        // 5xx → retry with backoff
        if (e.statusCode >= 500 && attempt < retries) {
          debugPrint('ApiClient: ${e.statusCode} on $method $path — retry $attempt/$retries');
          continue;
        }
        rethrow;
      } on TimeoutException {
        if (attempt >= retries) rethrow;
        debugPrint('ApiClient: timeout on $method $path — retry $attempt/$retries');
      } on http.ClientException {
        if (attempt >= retries) rethrow;
        debugPrint('ApiClient: network error on $method $path — retry $attempt/$retries');
      }
    }
    throw StateError('_send exhausted retries for $method $path');
  }

  Future<Map<String, dynamic>> _sendOnce({
    required String method,
    required String path,
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final token = await getToken();
    final headers = <String, String>{
      'Authorization': 'Bearer $token',
    };
    if (method == 'POST' || method == 'PUT') {
      headers['Content-Type'] = 'application/json';
    }

    late http.Response resp;
    switch (method) {
      case 'GET':
        resp = await _http.get(uri, headers: headers).timeout(requestTimeout);
        break;
      case 'POST':
        resp = await _http.post(uri, headers: headers, body: body != null ? jsonEncode(body) : null)
            .timeout(requestTimeout);
        break;
      case 'PUT':
        resp = await _http.put(uri, headers: headers, body: body != null ? jsonEncode(body) : null)
            .timeout(requestTimeout);
        break;
      case 'DELETE':
        resp = await _http.delete(uri, headers: headers).timeout(requestTimeout);
        break;
      default:
        throw ArgumentError('Unsupported HTTP method: $method');
    }

    if (resp.statusCode >= 400) {
      throw ApiException(resp.statusCode, resp.body);
    }
    if (resp.body.isEmpty) return {};
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  /// Public send method for OfflineQueue replay — same retry/backoff as internal.
  Future<Map<String, dynamic>> sendAuthenticatedRequest({
    required String method,
    required String path,
    Map<String, dynamic>? body,
  }) {
    return _send(method: method, path: path, body: body, retries: 2);
  }

  Future<Map<String, dynamic>> _post(
    String path, Map<String, dynamic> body, {int retries = 2}) {
    return _send(method: 'POST', path: path, body: body, retries: retries);
  }

  Future<Map<String, dynamic>> _get(String path, {int retries = 2}) {
    return _send(method: 'GET', path: path, retries: retries);
  }

  // ─── Scores / Leaderboard ────────────────────────────────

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

  Future<Map<String, dynamic>> getLeaderboard(
    GameMode mode, {
    int limit = 10,
    int offset = 0,
  }) async {
    return _get('/v1/leaderboard/${mode.name}?limit=$limit&offset=$offset');
  }

  // ─── Daily Challenge ─────────────────────────────────────

  Future<Map<String, dynamic>> getDailyChallenge() async {
    return _get('/v1/daily');
  }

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

  Future<Map<String, dynamic>> getCurrentTournament() async {
    return _get('/v1/tournament/current');
  }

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

  Future<Map<String, dynamic>> getTournamentLeaderboard({
    int limit = 50,
    int offset = 0,
  }) async {
    return _get('/v1/tournament/leaderboard?limit=$limit&offset=$offset');
  }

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

  Future<Map<String, dynamic>> _postUnauthenticated(
    String path, Map<String, dynamic> body,
  ) async {
    final resp = await _http.post(
      Uri.parse('$baseUrl$path'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    ).timeout(requestTimeout);
    if (resp.statusCode >= 400) {
      throw ApiException(resp.statusCode, resp.body);
    }
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> register(String email, String password, {String? displayName}) async {
    final data = await _postUnauthenticated('/v1/auth/register', {
      'email': email,
      'password': password,
      if (displayName != null) 'displayName': displayName,
    });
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

  Future<Map<String, dynamic>> _delete(String path, {int retries = 2}) async {
    return _send(method: 'DELETE', path: path, retries: retries);
  }

  Future<Map<String, dynamic>> deleteAccount() async {
    return _delete('/v1/auth/account');
  }

  // Token obfuscation
  static const String _obfuscationKey = 'attention_forge_2024';
  static String _obfuscate(String text) {
    final keyBytes = utf8.encode(_obfuscationKey);
    final textBytes = utf8.encode(text);
    final result = List<int>.generate(textBytes.length, (i) => textBytes[i] ^ keyBytes[i % keyBytes.length]);
    return base64Encode(result);
  }

  Future<void> setToken(String token) async {
    _token = token;
    final box = await Hive.openBox(_tokenBox);
    await box.put(_tokenKey, _obfuscate(token));
  }

  // ─── Analytics ────────────────────────────────────────────

  /// Send a batch of analytics events.
  Future<Map<String, dynamic>> sendAnalyticsEvents({
    required List<Map<String, dynamic>> events,
    required String sessionId,
    String? deviceId,
    String? platform,
    String? osVersion,
    String? language,
  }) async {
    return _post('/v1/analytics/events', {
      'events': events,
      'sessionId': sessionId,
      'deviceId': deviceId,
      'platform': platform,
      'osVersion': osVersion,
      'language': language,
    });
  }

  /// Send an error report.
  Future<Map<String, dynamic>> sendErrorReport({
    required String error,
    required String stack,
    required String sessionId,
  }) async {
    return _post('/v1/analytics/errors', {
      'error': error,
      'stack': stack,
      'sessionId': sessionId,
    });
  }
}

class ApiException implements Exception {
  final int statusCode;
  final String body;

  ApiException(this.statusCode, this.body);

  @override
  String toString() => 'ApiException($statusCode): $body';
}
