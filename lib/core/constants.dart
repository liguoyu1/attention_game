import 'package:flutter/material.dart';

// ─── Color Palette ────────────────────────────────────────────
class AppColors {
  AppColors._();

  // Primary
  static const primary = Color(0xFF3B82F6);
  static const primaryLight = Color(0xFF93C5FD);
  static const primaryDark = Color(0xFF1D4ED8);

  // Secondary
  static const secondary = Color(0xFF8B5CF6);
  static const secondaryLight = Color(0xFFC4B5FD);

  // Feedback
  static const success = Color(0xFF10B981);
  static const error = Color(0xFFEF4444);
  static const warning = Color(0xFFF59E0B);

  // Surfaces
  static const background = Color(0xFFF8FAFC);
  static const surface = Color(0xFFFFFFFF);
  static const text = Color(0xFF1E293B);
  static const textSecondary = Color(0xFF64748B);
  static const border = Color(0xFFE2E8F0);
  static const disabled = Color(0xFFCBD5E1);

  // Theme accent
  static const streakFire = Color(0xFFFF6B35);
  static const streakFireLight = Color(0xFFF7A05B);

  // Game mode colors
  static const modeQuickTap = primary;
  static const modeColorClash = secondary;
  static const modeDualNBack = Color(0xFF059669); // emerald
  static const modeVisualSearch = Color(0xFFD97706); // amber
  static const modeFocusTrack = Color(0xFFDC2626); // red
  static const modeSchulteGrid = Color(0xFF0891B2); // cyan
}

// ─── Layout ───────────────────────────────────────────────────
class AppLayout {
  AppLayout._();

  static const double paddingXs = 4.0;
  static const double paddingSm = 8.0;
  static const double paddingMd = 16.0;
  static const double paddingLg = 24.0;
  static const double paddingXl = 32.0;

  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const double radiusXl = 24.0;

  static const double cardElevation = 2.0;
  static const double buttonHeight = 48.0;
}

// ─── Quick Tap Difficulty ─────────────────────────────────────
class QuickTapConfig {
  QuickTapConfig._();

  // Per-level difficulty parameters
  static const int totalLevels = 20;

  static const List<int> targetCount = [
    10, 10, 11, 12, 12, // L1-5
    13, 14, 14, 15, 16, // L6-10
    17, 18, 18, 19, 20, // L11-15
    22, 24, 26, 28, 30, // L16-20
  ];

  static const List<int> lifetimeMs = [
    2000, 1950, 1900, 1850, 1800, // L1-5
    1750, 1700, 1650, 1600, 1500, // L6-10
    1400, 1300, 1250, 1200, 1100, // L11-15
    1000, 950, 900, 850, 800, // L16-20
  ];

  static const List<double> targetSize = [
    80, 78, 76, 74, 72, // L1-5
    68, 65, 62, 60, 58, // L6-10
    55, 52, 50, 48, 45, // L11-15
    42, 40, 38, 36, 35, // L16-20
  ];

  static const List<int> distractorCount = [
    0, 0, 0, 0, 1, // L1-5
    1, 2, 2, 3, 3, // L6-10
    4, 4, 5, 5, 6, // L11-15
    7, 7, 8, 8, 9, // L16-20
  ];

  static const List<int> intervalMs = [
    1500, 1450, 1400, 1350, 1300, // L1-5
    1250, 1200, 1150, 1100, 1000, // L6-10
    950, 900, 850, 800, 750, // L11-15
    700, 680, 650, 620, 600, // L16-20
  ];

  // Scoring
  static const int baseScore = 100;
  static const int penaltyScore = -50;
  static const int comboThreshold = 5;
  static const double comboMultiplier = 2.0;

  // Star thresholds (fraction of max possible score)
  static const double star1Threshold = 0.40;
  static const double star2Threshold = 0.65;
  static const double star3Threshold = 0.90;

  /// Safe getters with bounds clamping
  static int getTargetCount(int level) => targetCount[(level - 1).clamp(0, totalLevels - 1)];
  static int getLifetimeMs(int level) => lifetimeMs[(level - 1).clamp(0, totalLevels - 1)];
  static double getTargetSize(int level) => targetSize[(level - 1).clamp(0, totalLevels - 1)];
  static int getDistractorCount(int level) => distractorCount[(level - 1).clamp(0, totalLevels - 1)];
  static int getIntervalMs(int level) => intervalMs[(level - 1).clamp(0, totalLevels - 1)];
}

// ─── Schulte Grid Difficulty ────────────────────────────────
class SchulteGridConfig {
  SchulteGridConfig._();

  static const int totalLevels = 20;

  /// Grid sizes: 3×3(9) → 4×4(16) → 5×5(25) → 6×6(36) → 7×7(49)
  static const List<int> gridSize = [
    3, 3, 3, 4, 4, // L1-5
    4, 5, 5, 5, 5, // L6-10
    5, 5, 6, 6, 6, // L11-15
    6, 7, 7, 7, 7, // L16-20
  ];

  /// Number of rounds per level
  static const List<int> roundsPerLevel = [
    3, 3, 3, 3, 3, // L1-5
    3, 4, 4, 4, 4, // L6-10
    4, 5, 5, 5, 5, // L11-15
    5, 5, 5, 5, 5, // L16-20
  ];

  /// Cell gap fraction of cell size
  static const double cellGapFraction = 0.08;

  /// Show a wrong-tap penalty flash (ms)
  static const int wrongPenaltyMs = 400;

  /// Star thresholds (fraction of max possible score, where score = time-based)
  static const double star1Threshold = 0.30;
  static const double star2Threshold = 0.55;
  static const double star3Threshold = 0.80;

  static int getGridSize(int level) => gridSize[((level - 1).clamp(0, totalLevels - 1))];
  static int getRoundsPerLevel(int level) => roundsPerLevel[((level - 1).clamp(0, totalLevels - 1))];
  static int getCellCount(int level) {
    final g = getGridSize(level);
    return g * g;
  }
}

// ─── Color Clash Difficulty ───────────────────────────────────
class ColorClashConfig {
  ColorClashConfig._();

  static const int totalLevels = 20;

  static const List<int> colorCount = [
    3, 3, 3, 3, 4, // L1-5
    4, 4, 5, 5, 5, // L6-10
    5, 5, 6, 6, 6, // L11-15
    6, 6, 6, 6, 6, // L16-20
  ];

  static const List<int> displayTimeMs = [
    3000, 2900, 2800, 2700, 2600, // L1-5
    2500, 2400, 2300, 2200, 2000, // L6-10
    1900, 1850, 1800, 1750, 1700, // L11-15
    1650, 1600, 1550, 1500, 1500, // L16-20
  ];

  static const List<int> trialsPerLevel = [
    10, 10, 10, 12, 12, // L1-5
    14, 14, 16, 16, 18, // L6-10
    18, 20, 20, 22, 22, // L11-15
    24, 26, 28, 28, 30, // L16-20
  ];

  // L15+ use negative priming
  static const int negativePrimingStartLevel = 15;

  // Scoring
  static const int correctScore = 100;
  static const int wrongPenalty = -50;
  static const int speedBonusMs = 2000; // max bonus at < speedBonusMs

  static int getColorCount(int level) => colorCount[(level - 1).clamp(0, totalLevels - 1)];
  static int getDisplayTimeMs(int level) => displayTimeMs[(level - 1).clamp(0, totalLevels - 1)];
  static int getTrialsPerLevel(int level) => trialsPerLevel[(level - 1).clamp(0, totalLevels - 1)];
}

// ─── Dual N-Back Difficulty ───────────────────────────────────
class DualNBackConfig {
  DualNBackConfig._();

  static const int totalLevels = 20;

  static const List<int> nBack = [
    1, 1, 1, 1, 1, // L1-5
    1, 1, 2, 2, 2, // L6-10
    2, 2, 2, 2, 2, // L11-15
    2, 2, 3, 3, 3, // L16-20
  ];

  static const List<int> gridSize = [
    3, 3, 3, 3, 3, // L1-5
    3, 3, 3, 3, 3, // L6-10
    3, 3, 3, 3, 3, // L11-15
    3, 3, 4, 4, 4, // L16-20
  ];

  static const List<int> trialCount = [
    20, 20, 20, 22, 22, // L1-5
    24, 24, 26, 26, 28, // L6-10
    28, 30, 30, 30, 30, // L11-15
    30, 30, 35, 35, 35, // L16-20
  ];

  static const List<int> displayTimeMs = [
    3000, 2800, 2600, 2500, 2500, // L1-5
    2400, 2300, 2200, 2100, 2000, // L6-10
    1900, 1800, 1700, 1600, 1500, // L11-15
    1500, 1400, 1400, 1300, 1200, // L16-20
  ];

  static const List<int> isiMs = [
    2000, 2000, 1900, 1800, 1700, // L1-5
    1600, 1500, 1500, 1400, 1400, // L6-10
    1300, 1200, 1200, 1100, 1000, // L11-15
    1000, 1000, 900, 900, 800, // L16-20
  ];

  static const int correctScore = 100;
  static const int wrongPenalty = -50;
  static const int missPenalty = -30;

  static const double star1Threshold = 0.30;
  static const double star2Threshold = 0.55;
  static const double star3Threshold = 0.80;

  static int getNBack(int level) => nBack[(level - 1).clamp(0, totalLevels - 1)];
  static int getGridSize(int level) => gridSize[(level - 1).clamp(0, totalLevels - 1)];
  static int getTrialCount(int level) => trialCount[(level - 1).clamp(0, totalLevels - 1)];
  static int getDisplayTimeMs(int level) => displayTimeMs[(level - 1).clamp(0, totalLevels - 1)];
  static int getIsiMs(int level) => isiMs[(level - 1).clamp(0, totalLevels - 1)];
}

// ─── Visual Search Difficulty ─────────────────────────────────

/// Difficulty type for Visual Search game.
enum VisualSearchDiffType { color, shape, rotation, combo }

class VisualSearchConfig {
  VisualSearchConfig._();

  static const int totalLevels = 20;

  static const List<int> gridSize = [
    3, 3, 3, 3, 4, // L1-5
    4, 4, 5, 5, 5, // L6-10
    5, 5, 6, 6, 6, // L11-15
    6, 6, 6, 7, 7, // L16-20
  ];

  /// Difficulty type per level: 0=color, 1=shape, 2=rotation, 3=combo
  static const List<int> diffType = [
    0, 0, 0, 0, 0, // L1-5
    0, 0, 1, 1, 1, // L6-10
    1, 1, 1, 3, 3, // L11-15
    3, 3, 3, 3, 3, // L16-20
  ];

  static VisualSearchDiffType getDiffType(int level) {
    final idx = (level - 1).clamp(0, totalLevels - 1);
    return VisualSearchDiffType.values[diffType[idx]];
  }

  static const List<double> diffAmount = [
    2.0, 1.8, 1.5, 1.2, 1.0, // L1-5
    0.9, 0.8, 0.7, 0.6, 0.5, // L6-10
    0.45, 0.4, 0.35, 0.3, 0.25, // L11-15
    0.22, 0.2, 0.18, 0.16, 0.14, // L16-20
  ];

  static const List<int> timeLimitMs = [
    10000, 9000, 8500, 8000, 8000, // L1-5
    7500, 7000, 6500, 6000, 5500, // L6-10
    5000, 4800, 4500, 4200, 4000, // L11-15
    3800, 3600, 3500, 3500, 3500, // L16-20
  ];

  static const List<int> trials = [
    10, 10, 10, 12, 12, // L1-5
    12, 14, 14, 14, 16, // L6-10
    16, 18, 18, 20, 20, // L11-15
    22, 24, 26, 28, 30, // L16-20
  ];

  static const int correctScore = 100;
  static const int wrongPenalty = -50;
  static const int timePenalty = -30;

  // Star thresholds (fraction of max possible score)
  static const double star1Threshold = 0.35;
  static const double star2Threshold = 0.55;
  static const double star3Threshold = 0.80;

  static int getGridSize(int level) => gridSize[(level - 1).clamp(0, totalLevels - 1)];
  static int getTimeLimitMs(int level) => timeLimitMs[(level - 1).clamp(0, totalLevels - 1)];
  static int getTrials(int level) => trials[(level - 1).clamp(0, totalLevels - 1)];
  static double getDiffAmount(int level) => diffAmount[(level - 1).clamp(0, totalLevels - 1)];
}

// ─── Focus Track Difficulty ──────────────────────────────────
class FocusTrackConfig {
  FocusTrackConfig._();

  static const int totalLevels = 20;

  static const List<int> durationMs = [
    30000, 35000, 40000, 45000, 45000, // L1-5
    50000, 55000, 60000, 60000, 60000, // L6-10
    65000, 70000, 75000, 80000, 85000, // L11-15
    90000, 90000, 90000, 90000, 90000, // L16-20
  ];

  /// Change subtlety: fraction of total change (1.0 = very obvious)
  static const List<double> subtlety = [
    0.35, 0.32, 0.30, 0.28, 0.26,
    0.24, 0.22, 0.20, 0.18, 0.17,
    0.16, 0.15, 0.14, 0.13, 0.12,
    0.11, 0.10, 0.09, 0.08, 0.08,
  ];

  static const List<int> changeCount = [
    8, 8, 9, 9, 10, // L1-5
    10, 11, 11, 12, 12, // L6-10
    13, 13, 14, 14, 15, // L11-15
    15, 15, 16, 16, 16, // L16-20
  ];

  /// Min ISI between changes (ms)
  static const List<int> isiMin = [
    2000, 2500, 2500, 3000, 3000,
    3000, 3500, 3500, 4000, 4000,
    4000, 4500, 4500, 5000, 5000,
    5000, 5000, 5500, 5500, 6000,
  ];

  /// Max ISI between changes (ms)
  static const List<int> isiMax = [
    5000, 5500, 6000, 6500, 7000,
    7500, 8000, 8500, 9000, 10000,
    10000, 11000, 11000, 12000, 12000,
    13000, 13000, 14000, 15000, 15000,
  ];

  static const List<int> falseAlarmCount = [
    0, 0, 0, 0, 1, // L1-5
    1, 1, 2, 2, 2, // L6-10
    2, 3, 3, 3, 3, // L11-15
    3, 3, 4, 4, 4, // L16-20
  ];

  static const int hitScore = 100;
  static const int falseAlarmPenalty = -50;
  static const int missPenalty = -30;
  static const int correctRejection = 10; // small reward for not false alarming

  // Star thresholds
  static const double star1Threshold = 0.35;
  static const double star2Threshold = 0.55;
  static const double star3Threshold = 0.80;

  static int getDurationMs(int level) => durationMs[(level - 1).clamp(0, totalLevels - 1)];
  static double getSubtlety(int level) => subtlety[(level - 1).clamp(0, totalLevels - 1)];
  static int getChangeCount(int level) => changeCount[(level - 1).clamp(0, totalLevels - 1)];
  static int getIsiMin(int level) => isiMin[(level - 1).clamp(0, totalLevels - 1)];
  static int getIsiMax(int level) => isiMax[(level - 1).clamp(0, totalLevels - 1)];
  static int getFalseAlarmCount(int level) => falseAlarmCount[(level - 1).clamp(0, totalLevels - 1)];
}

// ─── Game Flow ────────────────────────────────────────────────
class GameFlow {
  GameFlow._();

  // Result screen delay before navigation
  static const Duration resultDelay = Duration(milliseconds: 1500);
  static const Duration transitionDuration = Duration(milliseconds: 300);
}
