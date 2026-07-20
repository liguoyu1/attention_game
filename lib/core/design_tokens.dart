import 'package:flutter/material.dart';
import 'constants.dart';
import '../models/game_mode.dart';

// ─── Animation Durations ───────────────────────────────────────
class DesignDurations {
  DesignDurations._();

  static const Duration fast = Duration(milliseconds: 200);
  static const Duration normal = Duration(milliseconds: 350);
  static const Duration slow = Duration(milliseconds: 500);
  static const Duration pageTransition = Duration(milliseconds: 300);
  static const Duration staggerItem = Duration(milliseconds: 60);
}

// ─── Shadows ───────────────────────────────────────────────────
class DesignShadows {
  DesignShadows._();

  static List<BoxShadow> get card => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.06),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> get elevated => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.10),
      blurRadius: 16,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> get modal => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.15),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];
}

// ─── Dark Color Palette (extension of AppColors) ───────────────
class AppColorsDark {
  AppColorsDark._();

  // Surfaces
  static const background = Color(0xFF0F172A);
  static const surface = Color(0xFF1E293B);
  static const surfaceVariant = Color(0xFF334155);

  // Text
  static const text = Color(0xFFF1F5F9);
  static const textSecondary = Color(0xFF94A3B8);

  // Border
  static const border = Color(0xFF334155);
  static const disabled = Color(0xFF475569);

  // Game mode colors (same as light but with dark-mode-optimized variants)
  static const modeQuickTap = AppColors.primary;
  static const modeColorClash = AppColors.secondary;
  static const modeDualNBack = Color(0xFF34D399); // emerald-400
  static const modeVisualSearch = Color(0xFFFBBF24); // amber-400
  static const modeFocusTrack = Color(0xFFF87171); // red-400
  static const modeSchulteGrid = Color(0xFF22D3EE); // cyan-400
}

// ─── Gradients ─────────────────────────────────────────────────
class DesignGradients {
  DesignGradients._();

  static LinearGradient get primary => LinearGradient(
    colors: [AppColors.primary, AppColors.primaryDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient get secondary => LinearGradient(
    colors: [AppColors.secondary, AppColors.primary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient get brainAge => LinearGradient(
    colors: [AppColors.secondaryLight, AppColors.primaryLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient get modeQuickTap => LinearGradient(
    colors: [AppColors.primary, AppColors.primaryDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient get modeColorClash => LinearGradient(
    colors: [AppColors.secondary, AppColors.primary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient get modeDualNBack => LinearGradient(
    colors: [AppColors.modeDualNBack, const Color(0xFF047857)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient get modeVisualSearch => LinearGradient(
    colors: [AppColors.modeVisualSearch, const Color(0xFFB45309)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient get modeFocusTrack => LinearGradient(
    colors: [AppColors.modeFocusTrack, const Color(0xFF991B1B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient get modeSchulteGrid => LinearGradient(
    colors: [AppColors.modeSchulteGrid, const Color(0xFF0E7490)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient gameMode(GameMode mode) {
    switch (mode) {
      case GameMode.quickTap:
        return modeQuickTap;
      case GameMode.colorClash:
        return modeColorClash;
      case GameMode.dualNBack:
        return modeDualNBack;
      case GameMode.visualSearch:
        return modeVisualSearch;
      case GameMode.focusTrack:
        return modeFocusTrack;
      case GameMode.schulteGrid:
        return modeSchulteGrid;
    }
  }
}

// ─── Theme Extension for custom tokens ─────────────────────────
class AppThemeColors extends ThemeExtension<AppThemeColors> {
  final Color surfaceVariant;
  final Color modeQuickTap;
  final Color modeColorClash;
  final Color modeDualNBack;
  final Color modeVisualSearch;
  final Color modeFocusTrack;
  final Color modeSchulteGrid;

  const AppThemeColors({
    required this.surfaceVariant,
    required this.modeQuickTap,
    required this.modeColorClash,
    required this.modeDualNBack,
    required this.modeVisualSearch,
    required this.modeFocusTrack,
    required this.modeSchulteGrid,
  });

  @override
  ThemeExtension<AppThemeColors> copyWith({
    Color? surfaceVariant,
    Color? modeQuickTap,
    Color? modeColorClash,
    Color? modeDualNBack,
    Color? modeVisualSearch,
    Color? modeFocusTrack,
    Color? modeSchulteGrid,
  }) {
    return AppThemeColors(
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      modeQuickTap: modeQuickTap ?? this.modeQuickTap,
      modeColorClash: modeColorClash ?? this.modeColorClash,
      modeDualNBack: modeDualNBack ?? this.modeDualNBack,
      modeVisualSearch: modeVisualSearch ?? this.modeVisualSearch,
      modeFocusTrack: modeFocusTrack ?? this.modeFocusTrack,
      modeSchulteGrid: modeSchulteGrid ?? this.modeSchulteGrid,
    );
  }

  @override
  ThemeExtension<AppThemeColors> lerp(
    covariant ThemeExtension<AppThemeColors>? other,
    double t,
  ) {
    if (other is! AppThemeColors) return this;
    return AppThemeColors(
      surfaceVariant: Color.lerp(surfaceVariant, other.surfaceVariant, t)!,
      modeQuickTap: Color.lerp(modeQuickTap, other.modeQuickTap, t)!,
      modeColorClash: Color.lerp(modeColorClash, other.modeColorClash, t)!,
      modeDualNBack: Color.lerp(modeDualNBack, other.modeDualNBack, t)!,
      modeVisualSearch: Color.lerp(
        modeVisualSearch,
        other.modeVisualSearch,
        t,
      )!,
      modeFocusTrack: Color.lerp(modeFocusTrack, other.modeFocusTrack, t)!,
      modeSchulteGrid: Color.lerp(modeSchulteGrid, other.modeSchulteGrid, t)!,
    );
  }

  static const light = AppThemeColors(
    surfaceVariant: Color(0xFFF1F5F9),
    modeQuickTap: AppColors.modeQuickTap,
    modeColorClash: AppColors.modeColorClash,
    modeDualNBack: AppColors.modeDualNBack,
    modeVisualSearch: AppColors.modeVisualSearch,
    modeFocusTrack: AppColors.modeFocusTrack,
    modeSchulteGrid: AppColors.modeSchulteGrid,
  );

  static const dark = AppThemeColors(
    surfaceVariant: AppColorsDark.surfaceVariant,
    modeQuickTap: AppColorsDark.modeQuickTap,
    modeColorClash: AppColorsDark.modeColorClash,
    modeDualNBack: AppColorsDark.modeDualNBack,
    modeVisualSearch: AppColorsDark.modeVisualSearch,
    modeFocusTrack: AppColorsDark.modeFocusTrack,
    modeSchulteGrid: AppColorsDark.modeSchulteGrid,
  );
}
