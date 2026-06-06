import '../i18n/app_localizations.dart';

/// Achievement type categories.
enum AchievementType {
  totalGames,
  totalScore,
  levelComplete,
  streak,
  accuracy,
  combo,
  modeMaster,
  dailyChallenge,
}

/// Achievement definition (template).
class AchievementDef {
  final String id;
  final String title;
  final String description;
  final String icon;
  final AchievementType type;
  final int threshold;
  final String? gameMode;

  const AchievementDef({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.type,
    required this.threshold,
    this.gameMode,
  });

  String localizedTitle(AppLocalizations l10n) {
    switch (id) {
      case 'first_game': return l10n.achieveFirstGame;
      case 'ten_games': return l10n.achieveTenGames;
      case 'hundred_games': return l10n.achieveHundredGames;
      case 'first_star': return l10n.achieveFirstStar;
      case 'level_5': return l10n.achieveLevel5;
      case 'level_10': return l10n.achieveLevel10;
      case 'level_20': return l10n.achieveLevel20;
      case 'streak_3': return l10n.achieveStreak3;
      case 'streak_7': return l10n.achieveStreak7;
      case 'streak_30': return l10n.achieveStreak30;
      case 'accuracy_100': return l10n.achieveAccuracy100;
      case 'combo_10': return l10n.achieveCombo10;
      case 'combo_30': return l10n.achieveCombo30;
      case 'quick_tap_master': return l10n.achieveQuickTapMaster;
      case 'color_clash_master': return l10n.achieveColorClashMaster;
      case 'daily_5': return l10n.achieveDaily5;
      case 'daily_30': return l10n.achieveDaily30;
      default: return title;
    }
  }

  String localizedDescription(AppLocalizations l10n) {
    switch (id) {
      case 'first_game': return l10n.achieveFirstGameDesc;
      case 'ten_games': return l10n.achieveTenGamesDesc;
      case 'hundred_games': return l10n.achieveHundredGamesDesc;
      case 'first_star': return l10n.achieveFirstStarDesc;
      case 'level_5': return l10n.achieveLevel5Desc;
      case 'level_10': return l10n.achieveLevel10Desc;
      case 'level_20': return l10n.achieveLevel20Desc;
      case 'streak_3': return l10n.achieveStreak3Desc;
      case 'streak_7': return l10n.achieveStreak7Desc;
      case 'streak_30': return l10n.achieveStreak30Desc;
      case 'accuracy_100': return l10n.achieveAccuracy100Desc;
      case 'combo_10': return l10n.achieveCombo10Desc;
      case 'combo_30': return l10n.achieveCombo30Desc;
      case 'quick_tap_master': return l10n.achieveQuickTapMasterDesc;
      case 'color_clash_master': return l10n.achieveColorClashMasterDesc;
      case 'daily_5': return l10n.achieveDaily5Desc;
      case 'daily_30': return l10n.achieveDaily30Desc;
      default: return description;
    }
  }
}

/// Runtime state of a single achievement (locked/unlocked).
class AchievementState {
  final String id;
  final bool unlocked;
  final DateTime? unlockedAt;

  const AchievementState({required this.id, this.unlocked = false, this.unlockedAt});

  Map<String, dynamic> toJson() => {'id': id, 'unlocked': unlocked, 'unlockedAt': unlockedAt?.toIso8601String()};

  factory AchievementState.fromJson(Map<String, dynamic> json) => AchievementState(
    id: json['id'] as String,
    unlocked: json['unlocked'] as bool? ?? false,
    unlockedAt: json['unlockedAt'] != null ? DateTime.tryParse(json['unlockedAt'] as String) : null,
  );
}

/// All achievement definitions (17 total).
const allAchievements = <AchievementDef>[
  AchievementDef(id: 'first_game', title: 'First Step', description: 'Complete your first game', icon: 'play_circle', type: AchievementType.totalGames, threshold: 1),
  AchievementDef(id: 'ten_games', title: 'Beginner Training', description: 'Complete 10 games', icon: 'looks_one', type: AchievementType.totalGames, threshold: 10),
  AchievementDef(id: 'hundred_games', title: 'Loyal Player', description: 'Complete 100 games', icon: 'looks_two', type: AchievementType.totalGames, threshold: 100),
  AchievementDef(id: 'first_star', title: 'First Shine', description: 'Earn 3 stars for the first time', icon: 'star', type: AchievementType.accuracy, threshold: 100),
  AchievementDef(id: 'level_5', title: 'Small Achievement', description: 'Reach level 5 in any mode', icon: 'trending_up', type: AchievementType.levelComplete, threshold: 5),
  AchievementDef(id: 'level_10', title: 'Intermediate Training', description: 'Reach level 10 in any mode', icon: 'trending_up', type: AchievementType.levelComplete, threshold: 10),
  AchievementDef(id: 'level_20', title: 'Master Realm', description: 'Reach level 20 in any mode', icon: 'auto_awesome', type: AchievementType.levelComplete, threshold: 20),
  AchievementDef(id: 'streak_3', title: '3-Day Persistence', description: 'Log in for 3 consecutive days', icon: 'calendar_view_day', type: AchievementType.streak, threshold: 3),
  AchievementDef(id: 'streak_7', title: 'Weekly Expert', description: 'Log in for 7 consecutive days', icon: 'calendar_view_week', type: AchievementType.streak, threshold: 7),
  AchievementDef(id: 'streak_30', title: 'Monthly Star', description: 'Log in for 30 consecutive days', icon: 'calendar_month', type: AchievementType.streak, threshold: 30),
  AchievementDef(id: 'accuracy_100', title: 'Perfect Hit', description: '100% accuracy in one game', icon: 'gps_fixed', type: AchievementType.accuracy, threshold: 100),
  AchievementDef(id: 'combo_10', title: 'Combo Master', description: '10-hit combo in one game', icon: 'whatshot', type: AchievementType.combo, threshold: 10),
  AchievementDef(id: 'combo_30', title: 'Lightning Speed', description: '30-hit combo in one game', icon: 'bolt', type: AchievementType.combo, threshold: 30),
  AchievementDef(id: 'quick_tap_master', title: 'Quick Hands', description: 'Clear all 20 levels in Quick Tap', icon: 'touch_app', type: AchievementType.modeMaster, threshold: 20, gameMode: 'quickTap'),
  AchievementDef(id: 'color_clash_master', title: 'Calm Mind', description: 'Clear all 20 levels in Color Clash', icon: 'palette', type: AchievementType.modeMaster, threshold: 20, gameMode: 'colorClash'),
  AchievementDef(id: 'daily_5', title: 'Daily Challenger', description: 'Complete 5 daily challenges', icon: 'emoji_events', type: AchievementType.dailyChallenge, threshold: 5),
  AchievementDef(id: 'daily_30', title: 'Daily Champion', description: 'Complete 30 daily challenges', icon: 'military_tech', type: AchievementType.dailyChallenge, threshold: 30),
];
