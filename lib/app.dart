import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/app_lifecycle.dart';
import 'core/constants.dart';
import 'core/theme.dart';
import 'i18n/app_localizations.dart';
import 'models/game_mode.dart';
import 'providers/locale_provider.dart';
import 'providers/connectivity_provider.dart';
import 'services/ad_service.dart';
import 'services/analytics_service.dart';
import 'services/offline_queue.dart';
import 'widgets/milestone_overlay.dart';
import 'screens/home_screen.dart';
import 'screens/level_select_screen.dart';
import 'screens/game_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/assessment_screen.dart';
import 'screens/assessment_play_screen.dart';
import 'screens/ability_test_play_screen.dart';
import 'screens/ability_test_result_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/tournament_screen.dart';
import 'screens/challenge_screen.dart';
import 'screens/challenge_detail_screen.dart';
import 'screens/login_screen.dart';
import 'screens/achievement_screen.dart';
import 'screens/science_screen.dart';
import 'screens/result_screen.dart';
import 'screens/mode_tutorial_screen.dart';
import 'screens/daily_tutorial_screen.dart';
import 'screens/legal_screen.dart';
import 'screens/splash_body.dart';

/// Resolves a GameMode from a route parameter string safely.
GameMode _resolveMode(String? modeName) {
  return GameMode.values.firstWhere(
    (m) => m.name == modeName,
    orElse: () => GameMode.quickTap,
  );
}

/// Page transition — slide right + fade.
Page<T> _slidePage<T>(Widget child, GoRouterState state) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.04, 0),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          )),
          child: child,
        ),
      );
    },
  );
}

final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      name: 'home',
      pageBuilder: (_, state) => _slidePage(const HomeScreen(), state),
    ),
    GoRoute(
      path: '/tutorial/daily',
      name: 'dailyTutorial',
      pageBuilder: (_, state) => _slidePage(const DailyTutorialScreen(), state),
    ),
    GoRoute(
      path: '/tutorial/:mode',
      name: 'modeTutorial',
      pageBuilder: (_, state) {
        final mode = _resolveMode(state.pathParameters['mode']);
        return _slidePage(ModeTutorialScreen(mode: mode), state);
      },
    ),
    GoRoute(
      path: '/level-select/:mode',
      name: 'levelSelect',
      pageBuilder: (_, state) {
        final mode = _resolveMode(state.pathParameters['mode']);
        return _slidePage(LevelSelectScreen(mode: mode), state);
      },
    ),
    GoRoute(
      path: '/game/:mode/:level',
      name: 'game',
      pageBuilder: (_, state) {
        final mode = _resolveMode(state.pathParameters['mode']);
        final level = int.tryParse(state.pathParameters['level'] ?? '1') ?? 1;
        final extra = state.extra is Map ? state.extra as Map : <String, dynamic>{};
        final isDaily = extra['isDaily'] as bool? ?? false;
        final isAssessment = extra['isAssessment'] as bool? ?? false;
        final variantId = extra['variant'] as String? ?? 'standard';
        final variant = GameVariants.byId(variantId);
        return _slidePage(GameScreen(mode: mode, level: level, isDaily: isDaily, isAssessment: isAssessment, variant: variant), state);
      },
    ),
    GoRoute(
      path: '/settings',
      name: 'settings',
      pageBuilder: (_, state) => _slidePage(const SettingsScreen(), state),
    ),
    GoRoute(
      path: '/profile',
      name: 'profile',
      pageBuilder: (_, state) => _slidePage(const ProfileScreen(), state),
    ),
    GoRoute(
      path: '/tournament',
      name: 'tournament',
      pageBuilder: (_, state) => _slidePage(const TournamentScreen(), state),
    ),
    GoRoute(
      path: '/challenge',
      name: 'challenge',
      pageBuilder: (_, state) => _slidePage(const ChallengeScreen(), state),
    ),
    GoRoute(
      path: '/challenge/:code',
      name: 'challengeDetail',
      pageBuilder: (_, state) {
        final code = state.pathParameters['code'] ?? '';
        return _slidePage(ChallengeDetailScreen(code: code), state);
      },
    ),
    GoRoute(
      path: '/assessment',
      name: 'assessment',
      pageBuilder: (_, state) => _slidePage(const AssessmentScreen(), state),
    ),
    GoRoute(
      path: '/assessment-play',
      name: 'assessmentPlay',
      pageBuilder: (_, state) => _slidePage(const AssessmentPlayScreen(), state),
    ),
    GoRoute(
      path: '/ability-test',
      name: 'abilityTest',
      pageBuilder: (_, state) => _slidePage(const AbilityTestPlayScreen(), state),
    ),
    GoRoute(
      path: '/ability-test-result',
      name: 'abilityTestResult',
      pageBuilder: (_, state) => _slidePage(const AbilityTestResultScreen(), state),
    ),
    GoRoute(
      path: '/login',
      name: 'login',
      pageBuilder: (_, state) => _slidePage(const LoginScreen(), state),
    ),
    GoRoute(
      path: '/achievements',
      name: 'achievements',
      pageBuilder: (_, state) => _slidePage(const AchievementScreen(), state),
    ),
    GoRoute(
      path: '/science',
      name: 'science',
      pageBuilder: (_, state) => _slidePage(const ScienceScreen(), state),
    ),
    GoRoute(
      path: '/result',
      name: 'result',
      pageBuilder: (_, state) {
        final extra = state.extra is Map ? state.extra as Map : <String, dynamic>{};
        return _slidePage(ResultScreen(
          result: extra['result'],
          mode: extra['mode'],
          level: extra['level'] as int? ?? 1,
          isDaily: extra['isDaily'] as bool? ?? false,
        ), state);
      },
    ),
    GoRoute(
      path: '/legal',
      name: 'legal',
      pageBuilder: (_, state) {
        final showTerms = state.uri.queryParameters['showTerms'] == 'true';
        return _slidePage(LegalScreen(showTerms: showTerms), state);
      },
    ),
  ],
);

/// Private navigator key for GoRouter.
final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

/// Ensures global error handlers are installed once.
bool _errorHandlersRegistered = false;

/// Scroll behavior without stretch/glow overscroll on Android.
class _NoStretchScrollBehavior extends MaterialScrollBehavior {
  const _NoStretchScrollBehavior();
  @override
  Widget buildOverscrollIndicator(
      BuildContext context, Widget child, ScrollableDetails details) {
    return child;
  }
}

/// Application-level error boundary widget.
class _ErrorBoundary extends StatelessWidget {
  final FlutterErrorDetails details;
  const _ErrorBoundary(this.details);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: AppColors.background,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('⚠️', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 16),
              Text(
                '出了点问题',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700, color: AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '应用遇到了意外错误，请重启应用。',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => _rootNavigatorKey.currentState?.popAndPushNamed('/'),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('重新启动'),
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Top-level app widget.
///
/// Phase 1: renders [SplashBody] instantly via [home] (no router overhead).
/// Phase 2: on ready, swaps to [MaterialApp.router] with full routing.
class AttentionForgeApp extends ConsumerWidget {
  const AttentionForgeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    AdServiceManager.registerNavigatorKey(_rootNavigatorKey);
    final currentLocale = ref.watch(localeProvider);

    // Initialize services once
    ref.listenManual(connectivityProvider, (prev, next) {
      next.whenData((online) {
        if (online) {
          OfflineQueue.instance.process();
          AnalyticsService.instance.flush();
        }
      });
    });

    return ValueListenableBuilder<bool>(
      valueListenable: AppLifecycle.readyListenable,
      builder: (context, ready, _) {
        if (!ready) {
          // Phase 1 — no router, first frame renders immediately
          return MaterialApp(
            title: 'Attention Forge',
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: ThemeMode.system,
            scrollBehavior: const _NoStretchScrollBehavior(),
            home: const SplashBody(),
            debugShowCheckedModeBanner: false,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: currentLocale,
          );
        }

        // Phase 2 — full app with routing
        final isOnline = ref.watch(connectivityProvider).valueOrNull ?? true;
        return MaterialApp.router(
          title: 'Attention Forge',
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.system,
          scrollBehavior: const _NoStretchScrollBehavior(),
          routerConfig: appRouter,
          debugShowCheckedModeBanner: false,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: currentLocale,
          builder: (context, child) {
            // Register global error handlers
            if (!_errorHandlersRegistered) {
              _errorHandlersRegistered = true;
              FlutterError.onError = reportFlutterError;
              PlatformDispatcher.instance.onError = reportPlatformError;
            }
            ErrorWidget.builder = (details) => _ErrorBoundary(details);
            return Stack(
              children: [
                child ?? const SizedBox.shrink(),
                if (!isOnline)
                  Positioned(
                    top: 0, left: 0, right: 0,
                    child: Material(
                      color: const Color(0xFFFEF3C7),
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          child: Row(
                            children: [
                              const Icon(Icons.wifi_off_rounded, size: 16, color: Color(0xFF92400E)),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '网络已断开，部分功能不可用',
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF92400E)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                const Positioned(
                  top: 0, left: 0, right: 0, bottom: 0,
                  child: MilestoneOverlay(),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
