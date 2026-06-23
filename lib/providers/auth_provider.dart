import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/storage_service.dart';
import '../services/api_client.dart';

enum AuthStatus { uninitialized, anonymous, authenticated, loading }

class AuthState {
  final AuthStatus status;
  final String? token;
  final String? playerId;
  final String? email;
  final String? displayName;
  final String? error;

  const AuthState({
    this.status = AuthStatus.uninitialized,
    this.token,
    this.playerId,
    this.email,
    this.displayName,
    this.error,
  });

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isAnonymous => status == AuthStatus.anonymous;
}

class AuthNotifier extends Notifier<AuthState> {
  final ApiClient _api = ApiClient();

  @override
  AuthState build() {
    _initialize();
    return const AuthState();
  }

  Future<void> _initialize() async {
    final store = StorageService.instanceOrNull;
    if (store == null) return;
    final token = store.getAuthToken();
    final playerId = store.getPlayerId();
    final email = store.getEmail();

    if (token != null && playerId != null && email != null && email.isNotEmpty) {
      // Has email → truly authenticated (registered/logged in)
      final displayName = store.getDisplayName();
      state = AuthState(
        status: AuthStatus.authenticated,
        token: token,
        playerId: playerId,
        email: email,
        displayName: displayName,
      );
    } else if (token != null && playerId != null) {
      // Has token but no email → anonymous
      state = AuthState(
        status: AuthStatus.anonymous,
        token: token,
        playerId: playerId,
      );
    } else {
      state = const AuthState(status: AuthStatus.anonymous);
    }
  }

  Future<void> register(String email, String password, {String? displayName}) async {
    state = const AuthState(status: AuthStatus.loading);
    try {
      final data = await _api.register(email, password, displayName: displayName);
      await _saveSession(data);
    } catch (e) {
      debugPrint('AuthNotifier.register failed: $e');
      state = AuthState(status: AuthStatus.anonymous, error: '注册失败: $e');
    }
  }

  Future<void> login(String email, String password) async {
    state = const AuthState(status: AuthStatus.loading);
    try {
      final data = await _api.login(email, password);
      await _saveSession(data);
    } catch (e) {
      debugPrint('AuthNotifier.login failed: $e');
      state = AuthState(status: AuthStatus.anonymous, error: '登录失败: $e');
    }
  }

  Future<void> linkEmail(String email, String password) async {
    state = const AuthState(status: AuthStatus.loading);
    try {
      final data = await _api.linkEmail(email, password);
      await _saveSession(data);
    } catch (e) {
      debugPrint('AuthNotifier.linkEmail failed: $e');
      state = AuthState(status: AuthStatus.authenticated, error: '绑定邮箱失败: $e', token: state.token);
    }
  }

  Future<void> _saveSession(Map<String, dynamic> data) async {
    final token = data['token'] as String?;
    final playerId = data['playerId'] as String?;
    final email = data['email'] as String?;
    final displayName = data['displayName'] as String?;

    if (token != null) {
      StorageService.instanceOrNull?.saveAuthToken(token);
      // Sync token to ApiClient so subsequent API calls use the JWT
      await _api.setToken(token);
    }
    if (playerId != null) StorageService.instanceOrNull?.savePlayerId(playerId);
    if (email != null) StorageService.instanceOrNull?.saveEmail(email);
    if (displayName != null) StorageService.instanceOrNull?.saveDisplayName(displayName);

    state = AuthState(
      status: AuthStatus.authenticated,
      token: token,
      playerId: playerId,
      email: email,
      displayName: displayName,
    );
  }

  Future<void> logout() async {
    StorageService.instanceOrNull?.clearAuth();
    state = const AuthState(status: AuthStatus.anonymous);
  }

  Future<void> deleteAccount() async {
    state = const AuthState(status: AuthStatus.loading);
    try {
      await _api.deleteAccount();
    } catch (e) {
      debugPrint('AuthNotifier.deleteAccount API call failed (server may not support this endpoint): $e');
    }
    // Clear local auth data regardless of API result
    StorageService.instanceOrNull?.clearAuth();
    state = const AuthState(status: AuthStatus.anonymous);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
