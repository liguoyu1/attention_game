import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/theme.dart';
import 'i18n/app_localizations.dart';
import 'models/game_mode.dart';
import 'providers/locale_provider.dart';
import 'providers/connectivity_provider.dart';
import 'widgets/milestone_overlay.dart';
import 'screens/home_screen.dart';
import 'screens/level_select_screen.dart';
import 'screens/game_screen.dart';
import 'screens/store_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/assessment_screen.dart';
import 'screens/assessment_play_screen.dart';
import 'screens/ability_test_play_screen.dart';
import 'screens/ability_test_result_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/tournament_screen.dart';
import 'screens/challenge_screen.dart';
import 'screens/challenge_detail_screen.dart';
import 'screens/pro_screen.dart';
import 'screens/login_screen.dart';
import 'screens/achievement_screen.dart';
import 'screens/science_screen.dart';
import 'screens/result_screen.dart';
import 'screens/mode_tutorial_screen.dart';
import 'screens/daily_tutorial_screen.dart';
import 'screens/legal_screen.dart';

/// Resolves a GameMode from a route parameter string safely.
GameMode _resolveMode(String? modeName) {
  return GameMode.values.firstWhere(
    (m) => m.name == modeName,
    orElse: () => GameMode.quickTap,
  );
}

final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      name: 'home',
      builder: (_, _) => const HomeScreen(),
    ),
    GoRoute(
      path: '/tutorial/daily',
      name: 'dailyTutorial',
      builder: (_, _) => const DailyTutorialScreen(),
    ),
    GoRoute(
      path: '/tutorial/:mode',
      name: 'modeTutorial',
      builder: (_, state) {
        final mode = _resolveMode(state.pathParameters['mode']);
        return ModeTutorialScreen(mode: mode);
      },
    ),
    GoRoute(
      path: '/level-select/:mode',
      name: 'levelSelect',
      builder: (_, state) {
        final mode = _resolveMode(state.pathParameters['mode']);
        return LevelSelectScreen(mode: mode);
      },
    ),
    GoRoute(
      path: '/game/:mode/:level',
      name: 'game',
      builder: (_, state) {
        final mode = _resolveMode(state.pathParameters['mode']);
        final level = int.tryParse(state.pathParameters['level'] ?? '1') ?? 1;
        final extra = state.extra is Map ? state.extra as Map : <String, dynamic>{};
        final isDaily = extra['isDaily'] as bool? ?? false;
        final isAssessment = extra['isAssessment'] as bool? ?? false;
        final variantId = extra['variant'] as String? ?? 'standard';
        final variant = GameVariants.byId(variantId);
        return GameScreen(mode: mode, level: level, isDaily: isDaily, isAssessment: isAssessment, variant: variant);
      },
    ),
    GoRoute(
      path: '/store',
      name: 'store',
      builder: (_, _) => const StoreScreen(),
    ),
    GoRoute(
      path: '/settings',
      name: 'settings',
      builder: (_, _) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/profile',
      name: 'profile',
      builder: (_, _) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/tournament',
      name: 'tournament',
      builder: (_, _) => const TournamentScreen(),
    ),
    GoRoute(
      path: '/challenge',
      name: 'challenge',
      builder: (_, _) => const ChallengeScreen(),
    ),
    GoRoute(
      path: '/challenge/:code',
      name: 'challengeDetail',
      builder: (_, state) {
        final code = state.pathParameters['code'] ?? '';
        return ChallengeDetailScreen(code: code);
      },
    ),
    GoRoute(
      path: '/pro',
      name: 'pro',
      builder: (_, _) => const ProScreen(),
    ),
    GoRoute(
      path: '/assessment',
      name: 'assessment',
      builder: (_, _) => const AssessmentScreen(),
    ),
    GoRoute(
      path: '/assessment-play',
      name: 'assessmentPlay',
      builder: (_, _) => const AssessmentPlayScreen(),
    ),
    GoRoute(
      path: '/ability-test',
      name: 'abilityTest',
      builder: (_, _) => const AbilityTestPlayScreen(),
    ),
    GoRoute(
      path: '/ability-test-result',
      name: 'abilityTestResult',
      builder: (_, _) => const AbilityTestResultScreen(),
    ),
    GoRoute(
      path: '/login',
      name: 'login',
      builder: (_, _) => const LoginScreen(),
    ),
    GoRoute(
      path: '/achievements',
      name: 'achievements',
      builder: (_, _) => const AchievementScreen(),
    ),
    GoRoute(
      path: '/science',
      name: 'science',
      builder: (_, _) => const ScienceScreen(),
    ),
    GoRoute(
      path: '/result',
      name: 'result',
      builder: (_, state) {
        final extra = state.extra is Map ? state.extra as Map : <String, dynamic>{};
        return ResultScreen(
          result: extra['result'],
          mode: extra['mode'],
          level: extra['level'] as int? ?? 1,
          isDaily: extra['isDaily'] as bool? ?? false,
        );
      },
    ),
    GoRoute(
      path: '/legal',
      name: 'legal',
      builder: (_, state) {
        final showTerms = state.uri.queryParameters['showTerms'] == 'true';
        return LegalScreen(showTerms: showTerms);
      },
    ),
  ],
);

/// Private navigator key for GoRouter.
final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

/// Application-level error boundary widget.
/// Catches unhandled Flutter errors and shows a graceful recovery screen
/// instead of a white screen of death.
class _ErrorBoundary extends StatelessWidget {
  final FlutterErrorDetails details;
  const _ErrorBoundary(this.details);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF8FAFC),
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
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700, color: const Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '应用遇到了意外错误，请重启应用。',
                textAlign: TextAlign.center,
                style: TextStyle(color: const Color(0xFF64748B), fontSize: 14),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => _rootNavigatorKey.currentState?.popAndPushNamed('/'),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('重新启动'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF6C63FF),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AttentionForgeApp extends ConsumerWidget {
  const AttentionForgeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentLocale = ref.watch(localeProvider);
    final isOnline = ref.watch(connectivityProvider).valueOrNull ?? true;

    return MaterialApp.router(
      title: 'Attention Forge',
      theme: AppTheme.light,
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: currentLocale,
      builder: (context, child) {
        // Global error boundary — catches unhandled flutter errors
        ErrorWidget.builder = (details) => _ErrorBoundary(details);

        return Stack(
          children: [
            child ?? const SizedBox.shrink(),
            // Offline banner at top
            if (!isOnline)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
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
            // Global milestone overlay on top
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              bottom: 0,
              child: MilestoneOverlay(),
            ),
          ],
        );
      },
    );
  }
}
