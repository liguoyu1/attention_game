import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../i18n/app_localizations.dart';

/// A variant of a base game mode (e.g. Double Tap, Time Attack).
class GameVariant {
  final String id;
  final String displayName;
  final String description;
  final String icon;
  final GameMode gameMode;

  const GameVariant({
    required this.id,
    required this.displayName,
    required this.description,
    required this.icon,
    required this.gameMode,
  });

  String localizedDisplayName(AppLocalizations l10n) {
    switch (id) {
      case 'standard':
        return l10n.variantStandard;
      case 'doubleTap':
        return l10n.variantDoubleTap;
      case 'timeAttack':
        return l10n.variantTimed;
      case 'reverse':
        return l10n.variantReverse;
      case 'noise':
        return l10n.variantDistraction;
      default:
        return displayName;
    }
  }

  String localizedDescription(AppLocalizations l10n, {int seconds = 30}) {
    switch (id) {
      case 'standard':
        return l10n.variantStandardDesc;
      case 'doubleTap':
        return l10n.variantDoubleTapDesc;
      case 'timeAttack':
        return l10n.variantTimedDesc(seconds);
      case 'reverse':
        return l10n.variantReverseDesc;
      case 'noise':
        return l10n.variantDistractionDesc;
      default:
        return description;
    }
  }
}

/// All available game variants grouped by base mode.
class GameVariants {
  static const standard = GameVariant(
    id: 'standard',
    displayName: 'Standard',
    description: 'Standard mode',
    icon: 'play_arrow',
    gameMode: GameMode.quickTap,
  );

  static const all = <GameVariant>[
    standard,
    GameVariant(
      id: 'doubleTap',
      displayName: 'Double Tap',
      description: 'Double tap when target appears',
      icon: 'touch_app',
      gameMode: GameMode.quickTap,
    ),
    GameVariant(
      id: 'timeAttack',
      displayName: 'Timed',
      description: 'Tap as many as you can in 30s',
      icon: 'timer',
      gameMode: GameMode.quickTap,
    ),
    GameVariant(
      id: 'reverse',
      displayName: 'Reverse',
      description: 'Select non-matching when colors match',
      icon: 'swap_horiz',
      gameMode: GameMode.colorClash,
    ),
    GameVariant(
      id: 'noise',
      displayName: 'Distraction',
      description: 'Distracting text in background',
      icon: 'blur_on',
      gameMode: GameMode.colorClash,
    ),
    GameVariant(
      id: 'visualOnly',
      displayName: 'Visual',
      description: 'Visual-only N-Back',
      icon: 'visibility',
      gameMode: GameMode.dualNBack,
    ),
    GameVariant(
      id: 'audioOnly',
      displayName: 'Audio',
      description: 'Audio-only N-Back',
      icon: 'hearing',
      gameMode: GameMode.dualNBack,
    ),
    GameVariant(
      id: 'timedFind',
      displayName: 'Timed Find',
      description: 'Find as many as you can in 45s',
      icon: 'hourglass_bottom',
      gameMode: GameMode.visualSearch,
    ),
    GameVariant(
      id: 'memoryFind',
      displayName: 'Memory Find',
      description: 'Find from memory after hiding',
      icon: 'memory',
      gameMode: GameMode.visualSearch,
    ),
    GameVariant(
      id: 'dualTarget',
      displayName: 'Dual Target',
      description: 'Track two targets simultaneously',
      icon: 'looks_two',
      gameMode: GameMode.focusTrack,
    ),
    GameVariant(
      id: 'noiseTrack',
      displayName: 'Noise Track',
      description: 'Distractors move around',
      icon: 'grain',
      gameMode: GameMode.focusTrack,
    ),
  ];

  static GameVariant byId(String id) =>
      all.firstWhere((v) => v.id == id, orElse: () => standard);

  static List<GameVariant> forMode(GameMode mode) =>
      all.where((v) => v.gameMode == mode).toList();
}

enum GameMode {
  quickTap,
  colorClash,
  dualNBack,
  visualSearch,
  focusTrack,
  schulteGrid;

  String get displayName {
    switch (this) {
      case GameMode.quickTap:
        return 'Quick Tap';
      case GameMode.colorClash:
        return 'Color Clash';
      case GameMode.dualNBack:
        return 'Dual N-Back';
      case GameMode.visualSearch:
        return 'Visual Search';
      case GameMode.focusTrack:
        return 'Focus Track';
      case GameMode.schulteGrid:
        return 'Schulte Grid';
    }
  }

  String get englishName {
    switch (this) {
      case GameMode.quickTap:
        return 'Quick Tap';
      case GameMode.colorClash:
        return 'Color Clash';
      case GameMode.dualNBack:
        return 'Dual N-Back';
      case GameMode.visualSearch:
        return 'Visual Search';
      case GameMode.focusTrack:
        return 'Focus Track';
      case GameMode.schulteGrid:
        return 'Schulte Grid';
    }
  }

  String get description {
    switch (this) {
      case GameMode.quickTap:
        return 'Quick tap shapes\nTrain reaction & sustained attention';
      case GameMode.colorClash:
        return 'Pick the color, ignore the word\nTrain inhibition control';
      case GameMode.dualNBack:
        return 'Remember positions & letters\nTrain working memory';
      case GameMode.visualSearch:
        return 'Find the odd one out\nTrain visual attention & search';
      case GameMode.focusTrack:
        return 'Detect subtle dot changes\nTrain sustained attention & vigilance';
      case GameMode.schulteGrid:
        return 'Tap numbers in order\nTrain visual attention & processing speed';
    }
  }

  IconData get icon {
    switch (this) {
      case GameMode.quickTap:
        return Icons.touch_app;
      case GameMode.colorClash:
        return Icons.palette;
      case GameMode.dualNBack:
        return Icons.grid_view_rounded;
      case GameMode.visualSearch:
        return Icons.visibility_rounded;
      case GameMode.focusTrack:
        return Icons.my_location_rounded;
      case GameMode.schulteGrid:
        return Icons.grid_4x4;
    }
  }

  Color get color {
    switch (this) {
      case GameMode.quickTap:
        return AppColors.modeQuickTap;
      case GameMode.colorClash:
        return AppColors.modeColorClash;
      case GameMode.dualNBack:
        return AppColors.modeDualNBack;
      case GameMode.visualSearch:
        return AppColors.modeVisualSearch;
      case GameMode.focusTrack:
        return AppColors.modeFocusTrack;
      case GameMode.schulteGrid:
        return AppColors.modeSchulteGrid;
    }
  }

  int get difficulty {
    switch (this) {
      case GameMode.quickTap:
        return 1;
      case GameMode.colorClash:
        return 2;
      case GameMode.dualNBack:
        return 3;
      case GameMode.visualSearch:
        return 2;
      case GameMode.focusTrack:
        return 2;
      case GameMode.schulteGrid:
        return 2;
    }
  }

  int get totalLevels {
    switch (this) {
      case GameMode.quickTap:
        return 20;
      case GameMode.colorClash:
        return 20;
      case GameMode.dualNBack:
        return 20;
      case GameMode.visualSearch:
        return 20;
      case GameMode.focusTrack:
        return 20;
      case GameMode.schulteGrid:
        return 20;
    }
  }

  bool get isFree {
    return false;
  }

  int get freeLevelCount {
    switch (this) {
      case GameMode.quickTap:
        return 10;
      case GameMode.colorClash:
        return 3;
      case GameMode.dualNBack:
        return 3;
      case GameMode.visualSearch:
        return 3;
      case GameMode.focusTrack:
        return 3;
      case GameMode.schulteGrid:
        return 3;
    }
  }

  String localizedDisplayName(AppLocalizations l10n) {
    switch (this) {
      case GameMode.quickTap:
        return l10n.gameQuickTap;
      case GameMode.colorClash:
        return l10n.gameColorClash;
      case GameMode.dualNBack:
        return l10n.gameDualNBack;
      case GameMode.visualSearch:
        return l10n.gameVisualSearch;
      case GameMode.focusTrack:
        return l10n.gameFocusTrack;
      case GameMode.schulteGrid:
        return l10n.gameSchulteGrid;
    }
  }

  String localizedDescription(AppLocalizations l10n) {
    switch (this) {
      case GameMode.quickTap:
        return l10n.gameQuickTapDesc;
      case GameMode.colorClash:
        return l10n.gameColorClashDesc;
      case GameMode.dualNBack:
        return l10n.gameDualNBackDesc;
      case GameMode.visualSearch:
        return l10n.gameVisualSearchDesc;
      case GameMode.focusTrack:
        return l10n.gameFocusTrackDesc;
      case GameMode.schulteGrid:
        return l10n.gameSchulteGridDesc;
    }
  }
}
