import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'core/theme.dart';
import 'i18n/app_localizations.dart';
import 'models/game_mode.dart';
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
        final extra = state.extra as Map? ?? {};
        return ResultScreen(
          result: extra['result'],
          mode: extra['mode'],
          level: extra['level'] as int? ?? 1,
          isDaily: extra['isDaily'] as bool? ?? false,
        );
      },
    ),
  ],
);

/// Private navigator key for GoRouter.
final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

class AttentionForgeApp extends StatelessWidget {
  const AttentionForgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Attention Forge',
      theme: AppTheme.light,
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: _defaultLocale,
      localeResolutionCallback: (locale, supportedLocales) {
        // Honor device locale; fall back to English if unsupported.
        if (locale != null) {
          for (final sl in supportedLocales) {
            if (sl.languageCode == locale.languageCode) {
              return sl;
            }
          }
        }
        return supportedLocales.first;
      },
      builder: (context, child) {
        // Stack the global milestone overlay on top of the routed child
        // so celebrations survive navigation and tab switches.
        return Stack(
          children: [
            child ?? const SizedBox.shrink(),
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

/// Default locale based on device, with English as fallback.
Locale get _defaultLocale {
  final deviceLocale = WidgetsBinding.instance.platformDispatcher.locale;
  const supported = ['en', 'zh', 'ja', 'ko'];
  if (supported.contains(deviceLocale.languageCode)) {
    return deviceLocale;
  }
  return const Locale('en');
}
