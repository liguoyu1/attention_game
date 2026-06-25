import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'i18n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ja'),
    Locale('ko'),
    Locale('zh')
  ];

  /// App name
  ///
  /// In en, this message translates to:
  /// **'Attention Forge'**
  String get appName;

  /// 通用确认按钮
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// 通用取消按钮
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// 加载中
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// 首页标题
  ///
  /// In en, this message translates to:
  /// **'Attention Forge'**
  String get homeTitle;

  /// 大脑年龄卡片
  ///
  /// In en, this message translates to:
  /// **'Brain Age Card'**
  String get brainAgeCard;

  /// 大脑年龄
  ///
  /// In en, this message translates to:
  /// **'Brain Age'**
  String get brainAge;

  /// 岁
  ///
  /// In en, this message translates to:
  /// **'yrs'**
  String get brainAgeUnit;

  /// 训练模式
  ///
  /// In en, this message translates to:
  /// **'Training Modes'**
  String get trainingModes;

  /// 总星数
  ///
  /// In en, this message translates to:
  /// **'Total Stars'**
  String get totalStars;

  /// 完成关卡
  ///
  /// In en, this message translates to:
  /// **'Levels Done'**
  String get completedLevels;

  /// 总局数
  ///
  /// In en, this message translates to:
  /// **'Total Games'**
  String get totalGames;

  /// 推荐标签
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get recommended;

  /// 已解锁
  ///
  /// In en, this message translates to:
  /// **'Unlocked'**
  String get unlocked;

  /// 未解锁
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get locked;

  /// 关卡通过
  ///
  /// In en, this message translates to:
  /// **'Level Passed!'**
  String get levelPassed;

  /// 未通过
  ///
  /// In en, this message translates to:
  /// **'Level Failed'**
  String get levelFailed;

  /// 最高分
  ///
  /// In en, this message translates to:
  /// **'High Score'**
  String get highScore;

  /// 准确率
  ///
  /// In en, this message translates to:
  /// **'Accuracy'**
  String get accuracy;

  /// 正确
  ///
  /// In en, this message translates to:
  /// **'Correct'**
  String get correct;

  /// 错误
  ///
  /// In en, this message translates to:
  /// **'Wrong'**
  String get incorrect;

  /// 最大连击
  ///
  /// In en, this message translates to:
  /// **'Max Combo'**
  String get maxCombo;

  /// 得分
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get score;

  /// 下一关
  ///
  /// In en, this message translates to:
  /// **'Next Level'**
  String get nextLevel;

  /// 重新开始
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// 返回/退出
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get exit;

  /// 选关
  ///
  /// In en, this message translates to:
  /// **'Levels'**
  String get selectLevel;

  /// 设置
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// 用户
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get userSection;

  /// 登录账号
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get loginAccount;

  /// 绑定邮箱
  ///
  /// In en, this message translates to:
  /// **'Bind Email'**
  String get bindEmail;

  /// 同步数据
  ///
  /// In en, this message translates to:
  /// **'Sync Data'**
  String get syncData;

  /// 音效
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get sound;

  /// 游戏音效和反馈音
  ///
  /// In en, this message translates to:
  /// **'Game sounds & feedback'**
  String get soundDesc;

  /// 震动反馈
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get vibration;

  /// 触觉反馈
  ///
  /// In en, this message translates to:
  /// **'Haptic feedback'**
  String get vibrationDesc;

  /// 会员
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get member;

  /// 解锁全部功能
  ///
  /// In en, this message translates to:
  /// **'Unlock all features'**
  String get memberDesc;

  /// 语言
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// 关于
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// 每日提醒
  ///
  /// In en, this message translates to:
  /// **'Daily Reminder'**
  String get dailyReminder;

  /// 每天提醒训练
  ///
  /// In en, this message translates to:
  /// **'Daily training reminder'**
  String get reminderDesc;

  /// 商店
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get store;

  /// 解锁全部模式
  ///
  /// In en, this message translates to:
  /// **'Unlock All Modes'**
  String get unlockAllModes;

  /// 获取完整训练体验
  ///
  /// In en, this message translates to:
  /// **'Get the full training experience'**
  String get fullExperience;

  /// 详细训练数据统计
  ///
  /// In en, this message translates to:
  /// **'Detailed training statistics'**
  String get detailedStats;

  /// 未来模式免费更新
  ///
  /// In en, this message translates to:
  /// **'Free updates for future modes'**
  String get freeFutureUpdates;

  /// 完全解锁
  ///
  /// In en, this message translates to:
  /// **'Full Unlock'**
  String get proLifetime;

  /// 恢复购买
  ///
  /// In en, this message translates to:
  /// **'Restore Purchases'**
  String get restorePurchases;

  /// 已解锁
  ///
  /// In en, this message translates to:
  /// **'Already Unlocked'**
  String get alreadyUnlocked;

  /// 升级
  ///
  /// In en, this message translates to:
  /// **'Upgrade'**
  String get upgrade;

  /// 随时取消
  ///
  /// In en, this message translates to:
  /// **'Cancel anytime'**
  String get cancelAnytime;

  /// 完整训练计划
  ///
  /// In en, this message translates to:
  /// **'Complete training plan'**
  String get completeTraining;

  /// 无限锦标赛
  ///
  /// In en, this message translates to:
  /// **'Unlimited tournaments'**
  String get unlimitedTournament;

  /// 无限好友挑战
  ///
  /// In en, this message translates to:
  /// **'Unlimited friend challenges'**
  String get unlimitedChallenge;

  /// 全部历史数据
  ///
  /// In en, this message translates to:
  /// **'Full history & charts'**
  String get fullHistory;

  /// 去广告
  ///
  /// In en, this message translates to:
  /// **'Ad-free experience'**
  String get adFree;

  /// 徽章
  ///
  /// In en, this message translates to:
  /// **'Exclusive badge'**
  String get badge;

  /// 已经是xx会员
  ///
  /// In en, this message translates to:
  /// **'You\'re already {plan} Pro'**
  String alreadyPro(Object plan);

  /// 周
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get weekly;

  /// 月
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get monthly;

  /// 年
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get yearly;

  /// /月
  ///
  /// In en, this message translates to:
  /// **'/mo'**
  String get perMonth;

  /// /周
  ///
  /// In en, this message translates to:
  /// **'/wk'**
  String get perWeek;

  /// /年
  ///
  /// In en, this message translates to:
  /// **'/yr'**
  String get perYear;

  /// 个人资料
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// 注意力
  ///
  /// In en, this message translates to:
  /// **'Attention'**
  String get attention;

  /// 记忆力
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get memory;

  /// 反应力
  ///
  /// In en, this message translates to:
  /// **'Reaction'**
  String get reaction;

  /// 抑制力
  ///
  /// In en, this message translates to:
  /// **'Inhibition'**
  String get inhibition;

  /// 专注力
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get focus;

  /// 脑力评分
  ///
  /// In en, this message translates to:
  /// **'Brain Score'**
  String get brainScore;

  /// 最近更新
  ///
  /// In en, this message translates to:
  /// **'Recent Update'**
  String get recentUpdate;

  /// 科学研究支持
  ///
  /// In en, this message translates to:
  /// **'Science Behind It'**
  String get scienceTitle;

  /// 科学页面描述
  ///
  /// In en, this message translates to:
  /// **'Every game in Attention Forge is based on classic cognitive science paradigms with proven benefits.'**
  String get scienceDescription;

  /// 每周锦标赛
  ///
  /// In en, this message translates to:
  /// **'Weekly Tournament'**
  String get weeklyTournament;

  /// 排行榜
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get leaderboard;

  /// 还没有人参与
  ///
  /// In en, this message translates to:
  /// **'No participants yet. Be the first!'**
  String get noParticipants;

  /// 当前赛季
  ///
  /// In en, this message translates to:
  /// **'Current Season'**
  String get currentSeason;

  /// 剩余天数
  ///
  /// In en, this message translates to:
  /// **'{days} days left'**
  String daysLeft(Object days);

  /// 我的成绩
  ///
  /// In en, this message translates to:
  /// **'My Score'**
  String get myScore;

  /// 分
  ///
  /// In en, this message translates to:
  /// **'pts'**
  String get scoreUnit;

  /// 我
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get me;

  /// 玩家
  ///
  /// In en, this message translates to:
  /// **'Player'**
  String get player;

  /// 好友挑战
  ///
  /// In en, this message translates to:
  /// **'Friend Challenge'**
  String get friendChallenge;

  /// 我的挑战
  ///
  /// In en, this message translates to:
  /// **'My Challenges'**
  String get myChallenges;

  /// 还没有挑战记录
  ///
  /// In en, this message translates to:
  /// **'No challenges yet'**
  String get noChallenges;

  /// 输入分享码
  ///
  /// In en, this message translates to:
  /// **'Enter share code'**
  String get enterShareCode;

  /// 分享码示例
  ///
  /// In en, this message translates to:
  /// **'e.g. ABC123'**
  String get codeExample;

  /// 查看
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get view;

  /// 待应战
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pendingAccept;

  /// 已结束
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get ended;

  /// 等待应战
  ///
  /// In en, this message translates to:
  /// **'Waiting for opponent'**
  String get waitingOpponent;

  /// 已有对手
  ///
  /// In en, this message translates to:
  /// **'Opponent found'**
  String get hasOpponent;

  /// 挑战详情
  ///
  /// In en, this message translates to:
  /// **'Challenge Detail'**
  String get challengeDetail;

  /// 未找到挑战
  ///
  /// In en, this message translates to:
  /// **'Challenge not found'**
  String get challengeNotFound;

  /// 发起者
  ///
  /// In en, this message translates to:
  /// **'Initiator'**
  String get initiator;

  /// 应战者
  ///
  /// In en, this message translates to:
  /// **'Responder'**
  String get responder;

  /// 进行中
  ///
  /// In en, this message translates to:
  /// **'In Progress'**
  String get inProgress;

  /// 等待好友应战
  ///
  /// In en, this message translates to:
  /// **'Waiting for friend to accept'**
  String get waitingResponse;

  /// 分享码
  ///
  /// In en, this message translates to:
  /// **'Share Code'**
  String get shareCode;

  /// 复制
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// 成就
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get achievements;

  /// 每日挑战
  ///
  /// In en, this message translates to:
  /// **'Daily Challenge'**
  String get dailyChallenge;

  /// 已完成
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// 得分
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get dailyScore;

  /// 评价
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get dailyRating;

  /// 等级
  ///
  /// In en, this message translates to:
  /// **'Grade'**
  String get dailyGrade;

  /// 训练计划
  ///
  /// In en, this message translates to:
  /// **'Training Plan'**
  String get trainingPlan;

  /// 本周训练计划
  ///
  /// In en, this message translates to:
  /// **'This Week\'s Plan'**
  String get thisWeekPlan;

  /// 周一
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get monday;

  /// 周二
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get tuesday;

  /// 周三
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get wednesday;

  /// 周四
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get thursday;

  /// 周五
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get friday;

  /// 周六
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get saturday;

  /// 周日
  ///
  /// In en, this message translates to:
  /// **'Sun'**
  String get sunday;

  /// 第N天
  ///
  /// In en, this message translates to:
  /// **'Day {day}'**
  String dayN(Object day);

  /// 完整计划仅限会员
  ///
  /// In en, this message translates to:
  /// **'Full plan for {plan} members only'**
  String fullPlanOnly(Object plan);

  /// 升级后可查看全部训练计划
  ///
  /// In en, this message translates to:
  /// **'Upgrade to see full {days}-day plan'**
  String upgradeToView(Object days);

  /// 今日推荐
  ///
  /// In en, this message translates to:
  /// **'Today\'s Pick'**
  String get todayRecommendation;

  /// 开始训练
  ///
  /// In en, this message translates to:
  /// **'Start Training'**
  String get startTraining;

  /// 下一步
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextStep;

  /// 此功能为Pro
  ///
  /// In en, this message translates to:
  /// **'Pro Feature'**
  String get proFeature;

  /// Cognitive radar visualization on profile screen
  ///
  /// In en, this message translates to:
  /// **'Radar Chart'**
  String get radarChart;

  /// Label shown on Pro gate when free user has only 1 dimension visible
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more dimension} other{{count} more dimensions}}'**
  String moreDimensions(int count);

  /// Weekly history chart on profile screen
  ///
  /// In en, this message translates to:
  /// **'Trend Chart'**
  String get trendChart;

  /// No description provided for @milestoneFirstGame.
  ///
  /// In en, this message translates to:
  /// **'First game complete!'**
  String get milestoneFirstGame;

  /// No description provided for @milestoneFirstGameSub.
  ///
  /// In en, this message translates to:
  /// **'Your brain-age profile is being built.'**
  String get milestoneFirstGameSub;

  /// No description provided for @milestoneTenGames.
  ///
  /// In en, this message translates to:
  /// **'10 games played'**
  String get milestoneTenGames;

  /// No description provided for @milestoneKeepStreak.
  ///
  /// In en, this message translates to:
  /// **'Keep the streak going.'**
  String get milestoneKeepStreak;

  /// No description provided for @milestoneAgeBracket.
  ///
  /// In en, this message translates to:
  /// **'Brain age: {prev} → {curr}'**
  String milestoneAgeBracket(int prev, int curr);

  /// No description provided for @milestoneAgeBracketSub.
  ///
  /// In en, this message translates to:
  /// **'You crossed a 5-year threshold.'**
  String get milestoneAgeBracketSub;

  /// No description provided for @milestoneWeekStreak7.
  ///
  /// In en, this message translates to:
  /// **'7-day streak!'**
  String get milestoneWeekStreak7;

  /// No description provided for @milestoneWeekStreak7Sub.
  ///
  /// In en, this message translates to:
  /// **'Consistency unlocks the deepest gains.'**
  String get milestoneWeekStreak7Sub;

  /// No description provided for @trialActiveBanner.
  ///
  /// In en, this message translates to:
  /// **'✨ Free trial active — {days} {days, plural, =1{day} other{days}} remaining'**
  String trialActiveBanner(int days);

  /// No description provided for @trialActiveSubtext.
  ///
  /// In en, this message translates to:
  /// **'Enjoy full Pro access. Upgrade anytime before it ends to keep it.'**
  String get trialActiveSubtext;

  /// No description provided for @trialExpiredBanner.
  ///
  /// In en, this message translates to:
  /// **'⏰ Your 3-day free trial has ended'**
  String get trialExpiredBanner;

  /// No description provided for @trialExpiredSubtext.
  ///
  /// In en, this message translates to:
  /// **'Subscribe now to continue accessing detailed analytics, history, and Pro-only insights.'**
  String get trialExpiredSubtext;

  /// No description provided for @abilityAssessment.
  ///
  /// In en, this message translates to:
  /// **'Ability Check'**
  String get abilityAssessment;

  /// No description provided for @abilityAssessmentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'5-min cognitive profile'**
  String get abilityAssessmentSubtitle;

  /// No description provided for @abilityAssessmentCta.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get abilityAssessmentCta;

  /// No description provided for @repairYesterday.
  ///
  /// In en, this message translates to:
  /// **'Ad: back-fill'**
  String get repairYesterday;

  /// No description provided for @repairSuccess.
  ///
  /// In en, this message translates to:
  /// **'Yesterday back-filled — streak preserved!'**
  String get repairSuccess;

  /// No description provided for @repairFailed.
  ///
  /// In en, this message translates to:
  /// **'No missed day to back-fill.'**
  String get repairFailed;

  /// No description provided for @repairDesc.
  ///
  /// In en, this message translates to:
  /// **'You missed yesterday. Watch an ad to back-fill and keep your streak!'**
  String get repairDesc;

  /// No description provided for @repairSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip — reset streak'**
  String get repairSkip;

  /// 仅限xx会员
  ///
  /// In en, this message translates to:
  /// **'{plan} members only'**
  String proOnly(Object plan);

  /// 升级
  ///
  /// In en, this message translates to:
  /// **'Upgrade Now'**
  String get upgradeNow;

  /// 巅峰
  ///
  /// In en, this message translates to:
  /// **'Peak'**
  String get peak;

  /// 优秀
  ///
  /// In en, this message translates to:
  /// **'Excellent'**
  String get excellent;

  /// 良好
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get good;

  /// 需要锻炼
  ///
  /// In en, this message translates to:
  /// **'Needs Work'**
  String get needsExercise;

  /// 需要关注
  ///
  /// In en, this message translates to:
  /// **'Needs Attention'**
  String get needsAttention;

  /// 比上次年轻了
  ///
  /// In en, this message translates to:
  /// **'{years} yrs younger than last time'**
  String youngerThanLast(Object years);

  /// 比上次增加了
  ///
  /// In en, this message translates to:
  /// **'{years} yrs older than last time, need more training'**
  String olderThanLast(Object years);

  /// 和上次持平
  ///
  /// In en, this message translates to:
  /// **'Same as last time'**
  String get sameAsLast;

  /// Quick Tap 游戏名
  ///
  /// In en, this message translates to:
  /// **'Quick Tap'**
  String get gameQuickTap;

  /// Quick Tap 描述
  ///
  /// In en, this message translates to:
  /// **'Tap targets to test your reaction speed'**
  String get gameQuickTapDesc;

  /// Color Clash 游戏名
  ///
  /// In en, this message translates to:
  /// **'Color Clash'**
  String get gameColorClash;

  /// Color Clash 描述
  ///
  /// In en, this message translates to:
  /// **'Identify the ink color, not the word'**
  String get gameColorClashDesc;

  /// Dual N-Back 游戏名
  ///
  /// In en, this message translates to:
  /// **'Dual N-Back'**
  String get gameDualNBack;

  /// Dual N-Back 描述
  ///
  /// In en, this message translates to:
  /// **'Dual-task training for working memory'**
  String get gameDualNBackDesc;

  /// Visual Search 游戏名
  ///
  /// In en, this message translates to:
  /// **'Visual Search'**
  String get gameVisualSearch;

  /// Visual Search 描述
  ///
  /// In en, this message translates to:
  /// **'Find the odd one out'**
  String get gameVisualSearchDesc;

  /// Focus Track 游戏名
  ///
  /// In en, this message translates to:
  /// **'Focus Track'**
  String get gameFocusTrack;

  /// Focus Track 描述
  ///
  /// In en, this message translates to:
  /// **'Sustained attention training'**
  String get gameFocusTrackDesc;

  /// 标准
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get variantStandard;

  /// 标准模式
  ///
  /// In en, this message translates to:
  /// **'Standard mode'**
  String get variantStandardDesc;

  /// 双击
  ///
  /// In en, this message translates to:
  /// **'Double Tap'**
  String get variantDoubleTap;

  /// 目标出现后双击
  ///
  /// In en, this message translates to:
  /// **'Double tap when target appears'**
  String get variantDoubleTapDesc;

  /// 限时
  ///
  /// In en, this message translates to:
  /// **'Timed'**
  String get variantTimed;

  /// 秒内尽可能多点击
  ///
  /// In en, this message translates to:
  /// **'Tap as many as you can in {seconds}s'**
  String variantTimedDesc(Object seconds);

  /// 反向
  ///
  /// In en, this message translates to:
  /// **'Reverse'**
  String get variantReverse;

  /// 文字颜色匹配时选不匹配
  ///
  /// In en, this message translates to:
  /// **'Select non-matching when colors match'**
  String get variantReverseDesc;

  /// 干扰
  ///
  /// In en, this message translates to:
  /// **'Distraction'**
  String get variantDistraction;

  /// 背景有干扰文字
  ///
  /// In en, this message translates to:
  /// **'Distracting text in background'**
  String get variantDistractionDesc;

  /// 点击出现的图形
  ///
  /// In en, this message translates to:
  /// **'Tap the shape'**
  String get tapAppearingShape;

  /// 游戏提示
  ///
  /// In en, this message translates to:
  /// **'Tap shapes before they disappear. Don\'t tap empty space.'**
  String get tapHint;

  /// 点击任意位置关闭
  ///
  /// In en, this message translates to:
  /// **'Tap anywhere to close'**
  String get tapToClose;

  /// 连击
  ///
  /// In en, this message translates to:
  /// **'Combo'**
  String get combo;

  /// N连击
  ///
  /// In en, this message translates to:
  /// **'{count}x Combo!'**
  String comboDisplay(Object count);

  /// 再点一次
  ///
  /// In en, this message translates to:
  /// **'Tap one more!'**
  String get tapOneMore;

  /// 选择文字显示的颜色
  ///
  /// In en, this message translates to:
  /// **'Tap the color of the text'**
  String get tapColorInstruction;

  /// 红
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get colorRed;

  /// 蓝
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get colorBlue;

  /// 绿
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get colorGreen;

  /// 黄
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get colorYellow;

  /// 紫
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get colorPurple;

  /// 橙
  ///
  /// In en, this message translates to:
  /// **'Orange'**
  String get colorOrange;

  /// 位置
  ///
  /// In en, this message translates to:
  /// **'Position'**
  String get position;

  /// 字母
  ///
  /// In en, this message translates to:
  /// **'Letter'**
  String get letter;

  /// 位置匹配
  ///
  /// In en, this message translates to:
  /// **'Position Match'**
  String get positionMatch;

  /// 字母匹配
  ///
  /// In en, this message translates to:
  /// **'Letter Match'**
  String get letterMatch;

  /// 第X/Y次
  ///
  /// In en, this message translates to:
  /// **'Trial {current}/{total}'**
  String trialProgress(Object current, Object total);

  /// 当前跟N步前匹配吗
  ///
  /// In en, this message translates to:
  /// **'Match {n} steps back?'**
  String matchPrevious(Object n);

  /// 找出不同的那个
  ///
  /// In en, this message translates to:
  /// **'Find the different one'**
  String get findDifferentOne;

  /// 光点变化时点击屏幕
  ///
  /// In en, this message translates to:
  /// **'Tap when the dot changes'**
  String get tapWhenDotChanges;

  /// 命中/遗漏/误报
  ///
  /// In en, this message translates to:
  /// **'Hits: {hits}  Misses: {misses}  False: {falseAlarms}'**
  String hitRate(Object falseAlarms, Object hits, Object misses);

  /// 命中
  ///
  /// In en, this message translates to:
  /// **'Hits'**
  String get hits;

  /// 遗漏
  ///
  /// In en, this message translates to:
  /// **'Misses'**
  String get misses;

  /// 误报
  ///
  /// In en, this message translates to:
  /// **'False'**
  String get falseAlarms;

  /// 暂停
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// 继续
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// 重新开始
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get restart;

  /// 注册失败
  ///
  /// In en, this message translates to:
  /// **'Registration failed'**
  String get registerFailed;

  /// 登录失败
  ///
  /// In en, this message translates to:
  /// **'Login failed'**
  String get loginFailed;

  /// 绑定邮箱失败
  ///
  /// In en, this message translates to:
  /// **'Failed to bind email'**
  String get bindEmailFailed;

  /// 无法加载挑战
  ///
  /// In en, this message translates to:
  /// **'Failed to load challenge'**
  String get challengeLoadFailed;

  /// 无法获取订阅状态
  ///
  /// In en, this message translates to:
  /// **'Failed to get subscription status'**
  String get subscriptionStatusFailed;

  /// 无法加载锦标赛数据
  ///
  /// In en, this message translates to:
  /// **'Failed to load tournament'**
  String get tournamentLoadFailed;

  /// 综合训练
  ///
  /// In en, this message translates to:
  /// **'Comprehensive'**
  String get comprehensiveTraining;

  /// 保持状态
  ///
  /// In en, this message translates to:
  /// **'Stay sharp'**
  String get keepFit;

  /// 提升xx
  ///
  /// In en, this message translates to:
  /// **'Boost {area}'**
  String improveArea(Object area);

  /// 当前xx分
  ///
  /// In en, this message translates to:
  /// **'Current: {score} pts'**
  String currentScore(Object score);

  /// 起步训练
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get beginnerTraining;

  /// 强化
  ///
  /// In en, this message translates to:
  /// **'Strengthen'**
  String get strengthen;

  /// 综合
  ///
  /// In en, this message translates to:
  /// **'Comprehensive'**
  String get comprehensive;

  /// 注册
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get register;

  /// 登录
  ///
  /// In en, this message translates to:
  /// **'Log In'**
  String get login;

  /// 昵称
  ///
  /// In en, this message translates to:
  /// **'Nickname (optional)'**
  String get nickname;

  /// 邮箱
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// 密码
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// 先不登录
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get skipLogin;

  /// 匿名使用
  ///
  /// In en, this message translates to:
  /// **'Use anonymously'**
  String get anonymous;

  /// 连续打卡（简写）
  ///
  /// In en, this message translates to:
  /// **'Streak'**
  String get streakShort;

  /// 打卡
  ///
  /// In en, this message translates to:
  /// **'Check In'**
  String get checkIn;

  /// 打卡成功
  ///
  /// In en, this message translates to:
  /// **'Checked in! Keep going!'**
  String get checkInSuccess;

  /// 每日挑战新标签
  ///
  /// In en, this message translates to:
  /// **'NEW'**
  String get dailyNew;

  /// 推荐标签
  ///
  /// In en, this message translates to:
  /// **'REC'**
  String get recommendedTag;

  /// No description provided for @weekdayMon.
  ///
  /// In en, this message translates to:
  /// **'M'**
  String get weekdayMon;

  /// No description provided for @weekdayTue.
  ///
  /// In en, this message translates to:
  /// **'T'**
  String get weekdayTue;

  /// No description provided for @weekdayWed.
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get weekdayWed;

  /// No description provided for @weekdayThu.
  ///
  /// In en, this message translates to:
  /// **'T'**
  String get weekdayThu;

  /// No description provided for @weekdayFri.
  ///
  /// In en, this message translates to:
  /// **'F'**
  String get weekdayFri;

  /// No description provided for @weekdaySat.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get weekdaySat;

  /// No description provided for @weekdaySun.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get weekdaySun;

  /// 天
  ///
  /// In en, this message translates to:
  /// **'d'**
  String get dayUnit;

  /// 最长N天
  ///
  /// In en, this message translates to:
  /// **'Best: {days}d'**
  String longestStreak(Object days);

  /// 今日已打卡
  ///
  /// In en, this message translates to:
  /// **'Done today!'**
  String get completedToday;

  /// 传奇级
  ///
  /// In en, this message translates to:
  /// **'Legendary'**
  String get legendary;

  /// 大师级
  ///
  /// In en, this message translates to:
  /// **'Master'**
  String get master;

  /// 坚持达人
  ///
  /// In en, this message translates to:
  /// **'Persister'**
  String get persister;

  /// 初现端倪
  ///
  /// In en, this message translates to:
  /// **'Starter'**
  String get beginnerStreak;

  /// 开始挑战
  ///
  /// In en, this message translates to:
  /// **'Start Challenge'**
  String get startChallenge;

  /// 冻结
  ///
  /// In en, this message translates to:
  /// **'Freeze'**
  String get freeze;

  /// 看广告冻结
  ///
  /// In en, this message translates to:
  /// **'Freeze via ad'**
  String get adFreeze;

  /// Shown when user skipped ad without completing
  ///
  /// In en, this message translates to:
  /// **'Ad not completed'**
  String get adNotCompleted;

  /// CTA in check-in celebration sheet when yesterday was missed
  ///
  /// In en, this message translates to:
  /// **'Watch ad to recover yesterday'**
  String get adRepairYesterday;

  /// 成就解锁
  ///
  /// In en, this message translates to:
  /// **'Achievement Unlocked!'**
  String get achievementUnlocked;

  /// +N 位置
  ///
  /// In en, this message translates to:
  /// **'+{score} Position'**
  String bonusPosition(Object score);

  /// +N 字母
  ///
  /// In en, this message translates to:
  /// **'+{score} Letter'**
  String bonusLetter(Object score);

  /// No description provided for @scienceAttention.
  ///
  /// In en, this message translates to:
  /// **'Attention — Posner Cueing Paradigm'**
  String get scienceAttention;

  /// No description provided for @scienceAttentionDesc.
  ///
  /// In en, this message translates to:
  /// **'Train selective and orienting attention through spatial cueing.'**
  String get scienceAttentionDesc;

  /// No description provided for @scienceMemory.
  ///
  /// In en, this message translates to:
  /// **'Memory — Dual N-Back'**
  String get scienceMemory;

  /// No description provided for @scienceMemoryDesc.
  ///
  /// In en, this message translates to:
  /// **'Classic working memory training. Research shows N-Back improves fluid intelligence.'**
  String get scienceMemoryDesc;

  /// No description provided for @scienceInhibition.
  ///
  /// In en, this message translates to:
  /// **'Inhibition — Stroop Effect'**
  String get scienceInhibition;

  /// No description provided for @scienceInhibitionDesc.
  ///
  /// In en, this message translates to:
  /// **'When color and word conflict, your brain must suppress automatic responses.'**
  String get scienceInhibitionDesc;

  /// No description provided for @scienceReaction.
  ///
  /// In en, this message translates to:
  /// **'Reaction — Choice Reaction Time'**
  String get scienceReaction;

  /// No description provided for @scienceReactionDesc.
  ///
  /// In en, this message translates to:
  /// **'Hick\'s Law: more choices = slower reactions. Train rapid decision-making.'**
  String get scienceReactionDesc;

  /// No description provided for @scienceFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus — Sustained Attention'**
  String get scienceFocus;

  /// No description provided for @scienceFocusDesc.
  ///
  /// In en, this message translates to:
  /// **'Sustained attention is the foundation of cognition. Train stable focus through tracking tasks.'**
  String get scienceFocusDesc;

  /// No description provided for @abilityTracking.
  ///
  /// In en, this message translates to:
  /// **'Ability Tracking'**
  String get abilityTracking;

  /// No description provided for @tutorialDesc1.
  ///
  /// In en, this message translates to:
  /// **'Science-based brain training\n5 core games × 20 levels\n10 min daily to sharpen your mind'**
  String get tutorialDesc1;

  /// No description provided for @tutorialDesc2.
  ///
  /// In en, this message translates to:
  /// **'Quick Tap — Reaction\nColor Clash — Inhibition\nDual N-Back — Working Memory\nVisual Search — Visual Search\nFocus Track — Sustained Attention'**
  String get tutorialDesc2;

  /// No description provided for @tutorialDesc3.
  ///
  /// In en, this message translates to:
  /// **'Track your cognitive profile after each session\nRadar chart with 5 dimensions\nKeep your streak for consistent training'**
  String get tutorialDesc3;

  /// No description provided for @tutorialDesc4.
  ///
  /// In en, this message translates to:
  /// **'Pick a mode and start from Level 1\nComplete daily challenges for bonus rewards\nUpgrade to Pro for full access'**
  String get tutorialDesc4;

  /// No description provided for @recentTrend.
  ///
  /// In en, this message translates to:
  /// **'Recent Trend'**
  String get recentTrend;

  /// No description provided for @benefitTrainingPlan.
  ///
  /// In en, this message translates to:
  /// **'Complete AI Training Plan'**
  String get benefitTrainingPlan;

  /// No description provided for @benefitUnlimitedTournament.
  ///
  /// In en, this message translates to:
  /// **'Unlimited Tournaments'**
  String get benefitUnlimitedTournament;

  /// No description provided for @benefitUnlimitedChallenge.
  ///
  /// In en, this message translates to:
  /// **'Unlimited Friend Challenges'**
  String get benefitUnlimitedChallenge;

  /// No description provided for @benefitFullHistory.
  ///
  /// In en, this message translates to:
  /// **'Full History & Charts'**
  String get benefitFullHistory;

  /// No description provided for @benefitAdFree.
  ///
  /// In en, this message translates to:
  /// **'Ad-Free Experience'**
  String get benefitAdFree;

  /// No description provided for @benefitBadge.
  ///
  /// In en, this message translates to:
  /// **'Exclusive Pro Badge'**
  String get benefitBadge;

  /// No description provided for @scorePoints.
  ///
  /// In en, this message translates to:
  /// **'pts'**
  String get scorePoints;

  /// No description provided for @storeUnlockColorClash.
  ///
  /// In en, this message translates to:
  /// **'Color Clash - All 20 Levels'**
  String get storeUnlockColorClash;

  /// No description provided for @achieveFirstGame.
  ///
  /// In en, this message translates to:
  /// **'First Step'**
  String get achieveFirstGame;

  /// No description provided for @achieveFirstGameDesc.
  ///
  /// In en, this message translates to:
  /// **'Complete your first game'**
  String get achieveFirstGameDesc;

  /// No description provided for @achieveTenGames.
  ///
  /// In en, this message translates to:
  /// **'Beginner Training'**
  String get achieveTenGames;

  /// No description provided for @achieveTenGamesDesc.
  ///
  /// In en, this message translates to:
  /// **'Complete 10 games'**
  String get achieveTenGamesDesc;

  /// No description provided for @achieveHundredGames.
  ///
  /// In en, this message translates to:
  /// **'Dedicated Player'**
  String get achieveHundredGames;

  /// No description provided for @achieveHundredGamesDesc.
  ///
  /// In en, this message translates to:
  /// **'Complete 100 games'**
  String get achieveHundredGamesDesc;

  /// No description provided for @achieveFirstStar.
  ///
  /// In en, this message translates to:
  /// **'First Sparkle'**
  String get achieveFirstStar;

  /// No description provided for @achieveFirstStarDesc.
  ///
  /// In en, this message translates to:
  /// **'Earn 3 stars for the first time'**
  String get achieveFirstStarDesc;

  /// No description provided for @achieveLevel5.
  ///
  /// In en, this message translates to:
  /// **'Getting Somewhere'**
  String get achieveLevel5;

  /// No description provided for @achieveLevel5Desc.
  ///
  /// In en, this message translates to:
  /// **'Reach level 5 in any mode'**
  String get achieveLevel5Desc;

  /// No description provided for @achieveLevel10.
  ///
  /// In en, this message translates to:
  /// **'Intermediate Training'**
  String get achieveLevel10;

  /// No description provided for @achieveLevel10Desc.
  ///
  /// In en, this message translates to:
  /// **'Reach level 10 in any mode'**
  String get achieveLevel10Desc;

  /// No description provided for @achieveLevel20.
  ///
  /// In en, this message translates to:
  /// **'Master Level'**
  String get achieveLevel20;

  /// No description provided for @achieveLevel20Desc.
  ///
  /// In en, this message translates to:
  /// **'Reach level 20 in any mode'**
  String get achieveLevel20Desc;

  /// No description provided for @achieveStreak3.
  ///
  /// In en, this message translates to:
  /// **'Three Days Strong'**
  String get achieveStreak3;

  /// No description provided for @achieveStreak3Desc.
  ///
  /// In en, this message translates to:
  /// **'Login for 3 consecutive days'**
  String get achieveStreak3Desc;

  /// No description provided for @achieveStreak7.
  ///
  /// In en, this message translates to:
  /// **'Week Warrior'**
  String get achieveStreak7;

  /// No description provided for @achieveStreak7Desc.
  ///
  /// In en, this message translates to:
  /// **'Login for 7 consecutive days'**
  String get achieveStreak7Desc;

  /// No description provided for @achieveStreak30.
  ///
  /// In en, this message translates to:
  /// **'Monthly Star'**
  String get achieveStreak30;

  /// No description provided for @achieveStreak30Desc.
  ///
  /// In en, this message translates to:
  /// **'Login for 30 consecutive days'**
  String get achieveStreak30Desc;

  /// No description provided for @achieveAccuracy100.
  ///
  /// In en, this message translates to:
  /// **'Perfect Hit'**
  String get achieveAccuracy100;

  /// No description provided for @achieveAccuracy100Desc.
  ///
  /// In en, this message translates to:
  /// **'100% accuracy in a single game'**
  String get achieveAccuracy100Desc;

  /// No description provided for @achieveCombo10.
  ///
  /// In en, this message translates to:
  /// **'Combo Master'**
  String get achieveCombo10;

  /// No description provided for @achieveCombo10Desc.
  ///
  /// In en, this message translates to:
  /// **'10-combo streak in a single game'**
  String get achieveCombo10Desc;

  /// No description provided for @achieveCombo30.
  ///
  /// In en, this message translates to:
  /// **'Lightning Fast'**
  String get achieveCombo30;

  /// No description provided for @achieveCombo30Desc.
  ///
  /// In en, this message translates to:
  /// **'30-combo streak in a single game'**
  String get achieveCombo30Desc;

  /// No description provided for @achieveQuickTapMaster.
  ///
  /// In en, this message translates to:
  /// **'Quick Hands'**
  String get achieveQuickTapMaster;

  /// No description provided for @achieveQuickTapMasterDesc.
  ///
  /// In en, this message translates to:
  /// **'Clear all 20 Quick Tap levels'**
  String get achieveQuickTapMasterDesc;

  /// No description provided for @achieveColorClashMaster.
  ///
  /// In en, this message translates to:
  /// **'Cool Head'**
  String get achieveColorClashMaster;

  /// No description provided for @achieveColorClashMasterDesc.
  ///
  /// In en, this message translates to:
  /// **'Clear all 20 Color Clash levels'**
  String get achieveColorClashMasterDesc;

  /// No description provided for @achieveDaily5.
  ///
  /// In en, this message translates to:
  /// **'Daily Challenger'**
  String get achieveDaily5;

  /// No description provided for @achieveDaily5Desc.
  ///
  /// In en, this message translates to:
  /// **'Complete 5 daily challenges'**
  String get achieveDaily5Desc;

  /// No description provided for @achieveDaily30.
  ///
  /// In en, this message translates to:
  /// **'Daily Champion'**
  String get achieveDaily30;

  /// No description provided for @achieveDaily30Desc.
  ///
  /// In en, this message translates to:
  /// **'Complete 30 daily challenges'**
  String get achieveDaily30Desc;

  /// No description provided for @scienceFooter.
  ///
  /// In en, this message translates to:
  /// **'Regular training significantly improves cognition (Ball et al., 2002).\n10-15 min daily for best results.'**
  String get scienceFooter;

  /// No description provided for @currentAbility.
  ///
  /// In en, this message translates to:
  /// **'Current Ability'**
  String get currentAbility;

  /// No description provided for @benefitDescTrainingPlan.
  ///
  /// In en, this message translates to:
  /// **'Full 5-day AI training plan'**
  String get benefitDescTrainingPlan;

  /// No description provided for @benefitDescUnlimitedTournament.
  ///
  /// In en, this message translates to:
  /// **'Unlimited tournament participation'**
  String get benefitDescUnlimitedTournament;

  /// No description provided for @benefitDescUnlimitedChallenge.
  ///
  /// In en, this message translates to:
  /// **'Unlimited friend challenges'**
  String get benefitDescUnlimitedChallenge;

  /// No description provided for @benefitDescFullHistory.
  ///
  /// In en, this message translates to:
  /// **'Full history & trend charts'**
  String get benefitDescFullHistory;

  /// No description provided for @benefitDescAdFree.
  ///
  /// In en, this message translates to:
  /// **'Ad-free training experience'**
  String get benefitDescAdFree;

  /// No description provided for @benefitDescBadge.
  ///
  /// In en, this message translates to:
  /// **'Exclusive profile badge'**
  String get benefitDescBadge;

  /// No description provided for @redirectingToPayment.
  ///
  /// In en, this message translates to:
  /// **'Redirecting to payment...'**
  String get redirectingToPayment;

  /// No description provided for @freeTrial.
  ///
  /// In en, this message translates to:
  /// **'Start 7-day Free Trial'**
  String get freeTrial;

  /// 3天免费体验全部 Pro 功能
  String get freeTrialDesc;

  /// No description provided for @autoRenew.
  ///
  /// In en, this message translates to:
  /// **'Auto-renews at {price} · Cancel anytime'**
  String autoRenew(Object price);

  /// No description provided for @emailRequired.
  ///
  /// In en, this message translates to:
  /// **'Email is required'**
  String get emailRequired;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email'**
  String get emailInvalid;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Password is required'**
  String get passwordRequired;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get passwordTooShort;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get copied;

  /// 跳过
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// 下一步
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// 玩法说明
  ///
  /// In en, this message translates to:
  /// **'How to Play'**
  String get howToPlay;

  /// 难度
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get difficulty;

  /// 训练反应力
  ///
  /// In en, this message translates to:
  /// **'Trains: Reaction & Attention'**
  String get trainsReaction;

  /// 训练抑制控制
  ///
  /// In en, this message translates to:
  /// **'Trains: Inhibition Control'**
  String get trainsInhibition;

  /// 训练工作记忆
  ///
  /// In en, this message translates to:
  /// **'Trains: Working Memory'**
  String get trainsWorkingMemory;

  /// 训练视觉注意力
  ///
  /// In en, this message translates to:
  /// **'Trains: Visual Attention'**
  String get trainsVisualAttention;

  /// 训练持续注意力
  ///
  /// In en, this message translates to:
  /// **'Trains: Sustained Attention'**
  String get trainsSustainedAttention;

  /// No description provided for @tutorialQuickTapDesc.
  ///
  /// In en, this message translates to:
  /// **'Tap targets as they appear on screen.\nThe faster and more accurately you respond, the higher your score.'**
  String get tutorialQuickTapDesc;

  /// No description provided for @tutorialQuickTapStep1.
  ///
  /// In en, this message translates to:
  /// **'Target shapes will appear at random positions'**
  String get tutorialQuickTapStep1;

  /// No description provided for @tutorialQuickTapStep2.
  ///
  /// In en, this message translates to:
  /// **'Tap each target before it disappears'**
  String get tutorialQuickTapStep2;

  /// No description provided for @tutorialQuickTapStep3.
  ///
  /// In en, this message translates to:
  /// **'Higher levels add more targets and distractions'**
  String get tutorialQuickTapStep3;

  /// No description provided for @tutorialQuickTapTip.
  ///
  /// In en, this message translates to:
  /// **'Use two hands for faster tapping when targets appear on both sides!'**
  String get tutorialQuickTapTip;

  /// No description provided for @tutorialColorClashDesc.
  ///
  /// In en, this message translates to:
  /// **'Select the color of the text, ignoring the word itself.\nYour brain must suppress the automatic reading response.'**
  String get tutorialColorClashDesc;

  /// No description provided for @tutorialColorClashStep1.
  ///
  /// In en, this message translates to:
  /// **'A colored word appears on screen'**
  String get tutorialColorClashStep1;

  /// No description provided for @tutorialColorClashStep2.
  ///
  /// In en, this message translates to:
  /// **'Tap the button matching the text COLOR (not the word)'**
  String get tutorialColorClashStep2;

  /// No description provided for @tutorialColorClashStep3.
  ///
  /// In en, this message translates to:
  /// **'Higher levels increase color options and reduce time'**
  String get tutorialColorClashStep3;

  /// No description provided for @tutorialColorClashTip.
  ///
  /// In en, this message translates to:
  /// **'Focus on the color, not the word. It helps to squint slightly!'**
  String get tutorialColorClashTip;

  /// No description provided for @tutorialDualNBackDesc.
  ///
  /// In en, this message translates to:
  /// **'Remember both position and letter from N steps ago.\nA classic working memory training paradigm.'**
  String get tutorialDualNBackDesc;

  /// No description provided for @tutorialDualNBackStep1.
  ///
  /// In en, this message translates to:
  /// **'Watch the grid — a square lights up and a letter is spoken'**
  String get tutorialDualNBackStep1;

  /// No description provided for @tutorialDualNBackStep2.
  ///
  /// In en, this message translates to:
  /// **'Tap if current position matches N steps back'**
  String get tutorialDualNBackStep2;

  /// No description provided for @tutorialDualNBackStep3.
  ///
  /// In en, this message translates to:
  /// **'Also indicate if current letter matches N steps back'**
  String get tutorialDualNBackStep3;

  /// No description provided for @tutorialDualNBackTip.
  ///
  /// In en, this message translates to:
  /// **'Start with N=1. Once you reach 80% accuracy, the game automatically increases N.'**
  String get tutorialDualNBackTip;

  /// No description provided for @tutorialVisualSearchDesc.
  ///
  /// In en, this message translates to:
  /// **'Find the item that is different from all others.\nTrain your visual scanning and discrimination skills.'**
  String get tutorialVisualSearchDesc;

  /// No description provided for @tutorialVisualSearchStep1.
  ///
  /// In en, this message translates to:
  /// **'A grid of similar items appears'**
  String get tutorialVisualSearchStep1;

  /// No description provided for @tutorialVisualSearchStep2.
  ///
  /// In en, this message translates to:
  /// **'One item differs in color, shape, or rotation'**
  String get tutorialVisualSearchStep2;

  /// No description provided for @tutorialVisualSearchStep3.
  ///
  /// In en, this message translates to:
  /// **'Tap the odd one out as quickly as possible'**
  String get tutorialVisualSearchStep3;

  /// No description provided for @tutorialVisualSearchTip.
  ///
  /// In en, this message translates to:
  /// **'Scan systematically — left to right, top to bottom — rather than randomly.'**
  String get tutorialVisualSearchTip;

  /// No description provided for @tutorialFocusTrackDesc.
  ///
  /// In en, this message translates to:
  /// **'Track moving dots and detect when one changes subtly.\nThis trains sustained attention and vigilance.'**
  String get tutorialFocusTrackDesc;

  /// No description provided for @tutorialFocusTrackStep1.
  ///
  /// In en, this message translates to:
  /// **'Several dots move randomly on screen'**
  String get tutorialFocusTrackStep1;

  /// No description provided for @tutorialFocusTrackStep2.
  ///
  /// In en, this message translates to:
  /// **'One dot will briefly change in size or color'**
  String get tutorialFocusTrackStep2;

  /// No description provided for @tutorialFocusTrackStep3.
  ///
  /// In en, this message translates to:
  /// **'Tap the dot that changed before the time runs out'**
  String get tutorialFocusTrackStep3;

  /// No description provided for @tutorialFocusTrackTip.
  ///
  /// In en, this message translates to:
  /// **'Don\'t chase every dot. Keep a wide gaze and let your peripheral vision detect changes.'**
  String get tutorialFocusTrackTip;

  /// 知道了
  ///
  /// In en, this message translates to:
  /// **'Got It'**
  String get gotIt;

  /// No description provided for @dailyTutorialDesc.
  ///
  /// In en, this message translates to:
  /// **'A new challenge every day! Complete the daily challenge to earn bonus rewards and keep your streak going.'**
  String get dailyTutorialDesc;

  /// No description provided for @dailyTutorialBenefit.
  ///
  /// In en, this message translates to:
  /// **'Bonus rewards & streak progress'**
  String get dailyTutorialBenefit;

  /// No description provided for @dailyTutorialRule1.
  ///
  /// In en, this message translates to:
  /// **'Each day you get a random game mode and level to play'**
  String get dailyTutorialRule1;

  /// No description provided for @dailyTutorialRule2.
  ///
  /// In en, this message translates to:
  /// **'Complete the challenge to earn bonus points and stars'**
  String get dailyTutorialRule2;

  /// No description provided for @dailyTutorialRule3.
  ///
  /// In en, this message translates to:
  /// **'Daily challenges reset at midnight — don\'t miss them!'**
  String get dailyTutorialRule3;

  /// No description provided for @dailyTutorialTip.
  ///
  /// In en, this message translates to:
  /// **'Daily challenges are the best way to maintain your training consistency and streak!'**
  String get dailyTutorialTip;

  /// No description provided for @expiryWarningTomorrow.
  ///
  /// In en, this message translates to:
  /// **'⚠️ Your Pro membership expires tomorrow. Renew to keep full access.'**
  String get expiryWarningTomorrow;

  /// No description provided for @expiryWarningDays.
  ///
  /// In en, this message translates to:
  /// **'⚠️ Your Pro membership expires in {days} days. Renew to keep full access.'**
  String expiryWarningDays(int days);

  /// No description provided for @renewNow.
  ///
  /// In en, this message translates to:
  /// **'Renew Now →'**
  String get renewNow;

  /// No description provided for @milestoneReached.
  ///
  /// In en, this message translates to:
  /// **'🎉 Milestone Reached!'**
  String get milestoneReached;

  /// No description provided for @checkInDone.
  ///
  /// In en, this message translates to:
  /// **'Checked In!'**
  String get checkInDone;

  /// No description provided for @streakDaysRow.
  ///
  /// In en, this message translates to:
  /// **'Trained {count} days in a row'**
  String streakDaysRow(int count);

  /// No description provided for @continueTrainingBtn.
  ///
  /// In en, this message translates to:
  /// **'Continue Training'**
  String get continueTrainingBtn;

  /// No description provided for @thisWeekCheckIn.
  ///
  /// In en, this message translates to:
  /// **'Check-in This Week'**
  String get thisWeekCheckIn;

  /// No description provided for @longestRecord.
  ///
  /// In en, this message translates to:
  /// **'🏅 Longest: {days} days'**
  String longestRecord(int days);

  /// No description provided for @debugStreakTitle.
  ///
  /// In en, this message translates to:
  /// **'Debug: Set Streak Days'**
  String get debugStreakTitle;

  /// No description provided for @debugStreakSet.
  ///
  /// In en, this message translates to:
  /// **'Streak set to {days} days'**
  String debugStreakSet(int days);

  /// No description provided for @logoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get logoutTitle;

  /// No description provided for @logoutConfirmMsg.
  ///
  /// In en, this message translates to:
  /// **'Your data won\'t be lost. You can log back in anytime. Are you sure?'**
  String get logoutConfirmMsg;

  /// No description provided for @logoutBtn.
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get logoutBtn;

  /// No description provided for @selectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Select Language'**
  String get selectLanguage;

  /// No description provided for @abilityTest.
  ///
  /// In en, this message translates to:
  /// **'Ability Test'**
  String get abilityTest;

  /// No description provided for @abilityTestSubtitle.
  ///
  /// In en, this message translates to:
  /// **'5 modes · Assess your skills'**
  String get abilityTestSubtitle;

  /// No description provided for @abilityTestSubtitleFull.
  ///
  /// In en, this message translates to:
  /// **'5 modes randomized · Assess each ability'**
  String get abilityTestSubtitleFull;

  /// No description provided for @startTest.
  ///
  /// In en, this message translates to:
  /// **'Start Test'**
  String get startTest;

  /// No description provided for @abilityLevelExcellent.
  ///
  /// In en, this message translates to:
  /// **'Excellent'**
  String get abilityLevelExcellent;

  /// No description provided for @abilityLevelGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get abilityLevelGood;

  /// No description provided for @abilityLevelAverage.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get abilityLevelAverage;

  /// No description provided for @abilityLevelNeedsWork.
  ///
  /// In en, this message translates to:
  /// **'Needs Work'**
  String get abilityLevelNeedsWork;

  /// No description provided for @abilityLevelBeginner.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get abilityLevelBeginner;

  /// No description provided for @trainingReasonKeepFit.
  ///
  /// In en, this message translates to:
  /// **'Comprehensive · Stay sharp'**
  String get trainingReasonKeepFit;

  /// No description provided for @trainingReasonImprove.
  ///
  /// In en, this message translates to:
  /// **'Boost {dim}'**
  String trainingReasonImprove(Object dim);

  /// No description provided for @trainingReasonCurrentScore.
  ///
  /// In en, this message translates to:
  /// **'Current {score} pts'**
  String trainingReasonCurrentScore(Object score);

  /// No description provided for @trainingReasonBeginner.
  ///
  /// In en, this message translates to:
  /// **'Beginner Training'**
  String get trainingReasonBeginner;

  /// No description provided for @trainingReasonStrengthen.
  ///
  /// In en, this message translates to:
  /// **'Strengthen {dim}'**
  String trainingReasonStrengthen(Object dim);

  /// No description provided for @trainingReasonComprehensive.
  ///
  /// In en, this message translates to:
  /// **'Comprehensive'**
  String get trainingReasonComprehensive;

  /// No description provided for @dailyAdButton.
  ///
  /// In en, this message translates to:
  /// **'Watch Ad+'**
  String get dailyAdButton;

  /// No description provided for @dailyAdButtonFull.
  ///
  /// In en, this message translates to:
  /// **'Watch ad to retry'**
  String get dailyAdButtonFull;

  /// No description provided for @adRewardDaily.
  ///
  /// In en, this message translates to:
  /// **'✅ Got one extra challenge attempt!'**
  String get adRewardDaily;

  /// No description provided for @adFailed.
  ///
  /// In en, this message translates to:
  /// **'Ad not completed, please try again later'**
  String get adFailed;

  /// No description provided for @abilityTestAdButton.
  ///
  /// In en, this message translates to:
  /// **'Watch Ad+'**
  String get abilityTestAdButton;

  /// No description provided for @abilityTestAdButtonFull.
  ///
  /// In en, this message translates to:
  /// **'Watch ad to test again'**
  String get abilityTestAdButtonFull;

  /// No description provided for @adRewardAbilityTest.
  ///
  /// In en, this message translates to:
  /// **'✅ Got one extra test attempt!'**
  String get adRewardAbilityTest;

  /// No description provided for @dailyTestLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Daily free tests used up. Upgrade to Pro for unlimited tests.'**
  String get dailyTestLimitReached;

  /// No description provided for @abilityTestWelcome.
  ///
  /// In en, this message translates to:
  /// **'Ability Test'**
  String get abilityTestWelcome;

  /// No description provided for @abilityTestWelcomeSub.
  ///
  /// In en, this message translates to:
  /// **'5 modes randomized · Test your abilities'**
  String get abilityTestWelcomeSub;

  /// No description provided for @infoCardRandom.
  ///
  /// In en, this message translates to:
  /// **'Random Order'**
  String get infoCardRandom;

  /// No description provided for @infoCardRandomDesc.
  ///
  /// In en, this message translates to:
  /// **'5 modes appear randomly in one session, assessing your cognitive abilities comprehensively'**
  String get infoCardRandomDesc;

  /// No description provided for @infoCardAssessment.
  ///
  /// In en, this message translates to:
  /// **'Ability Assessment'**
  String get infoCardAssessment;

  /// No description provided for @infoCardAssessmentDesc.
  ///
  /// In en, this message translates to:
  /// **'Evaluates reaction, inhibition control, working memory, visual attention, and sustained focus based on results'**
  String get infoCardAssessmentDesc;

  /// No description provided for @infoCardReport.
  ///
  /// In en, this message translates to:
  /// **'Ability Report'**
  String get infoCardReport;

  /// No description provided for @infoCardReportDesc.
  ///
  /// In en, this message translates to:
  /// **'View ability scores and levels, understand your strengths and areas to improve'**
  String get infoCardReportDesc;

  /// No description provided for @testOrder.
  ///
  /// In en, this message translates to:
  /// **'Test Order'**
  String get testOrder;

  /// No description provided for @roundNOf5.
  ///
  /// In en, this message translates to:
  /// **'Round {n} / 5'**
  String roundNOf5(Object n);

  /// No description provided for @ready.
  ///
  /// In en, this message translates to:
  /// **'Get Ready'**
  String get ready;

  /// No description provided for @roundComplete.
  ///
  /// In en, this message translates to:
  /// **'{n}/5 Complete'**
  String roundComplete(Object n);

  /// No description provided for @scoreLabel.
  ///
  /// In en, this message translates to:
  /// **'Score: {score}'**
  String scoreLabel(Object score);

  /// No description provided for @accuracyLabel.
  ///
  /// In en, this message translates to:
  /// **'Accuracy: {pct}%'**
  String accuracyLabel(Object pct);

  /// No description provided for @preparingNextRound.
  ///
  /// In en, this message translates to:
  /// **'Preparing next round...'**
  String get preparingNextRound;

  /// No description provided for @testComplete.
  ///
  /// In en, this message translates to:
  /// **'Test Complete!'**
  String get testComplete;

  /// No description provided for @generatingReport.
  ///
  /// In en, this message translates to:
  /// **'Generating ability report...'**
  String get generatingReport;

  /// No description provided for @viewReport.
  ///
  /// In en, this message translates to:
  /// **'View Report'**
  String get viewReport;

  /// No description provided for @confirmQuit.
  ///
  /// In en, this message translates to:
  /// **'Confirm Quit'**
  String get confirmQuit;

  /// No description provided for @confirmQuitMsg.
  ///
  /// In en, this message translates to:
  /// **'Progress will be lost if you quit. Are you sure?'**
  String get confirmQuitMsg;

  /// No description provided for @continueTest.
  ///
  /// In en, this message translates to:
  /// **'Continue Test'**
  String get continueTest;

  /// No description provided for @abilityReport.
  ///
  /// In en, this message translates to:
  /// **'Ability Report'**
  String get abilityReport;

  /// No description provided for @noTestData.
  ///
  /// In en, this message translates to:
  /// **'No test data'**
  String get noTestData;

  /// No description provided for @backToHome.
  ///
  /// In en, this message translates to:
  /// **'Back to Home'**
  String get backToHome;

  /// No description provided for @overallAbilityScore.
  ///
  /// In en, this message translates to:
  /// **'Overall Ability Score'**
  String get overallAbilityScore;

  /// No description provided for @estimatedBrainAge.
  ///
  /// In en, this message translates to:
  /// **'🧠 Est. Brain Age: ~{age} yrs'**
  String estimatedBrainAge(Object age);

  /// No description provided for @dimensionScores.
  ///
  /// In en, this message translates to:
  /// **'Dimension Scores'**
  String get dimensionScores;

  /// No description provided for @reactionDim.
  ///
  /// In en, this message translates to:
  /// **'Reaction'**
  String get reactionDim;

  /// No description provided for @inhibitionDim.
  ///
  /// In en, this message translates to:
  /// **'Inhibition Control'**
  String get inhibitionDim;

  /// No description provided for @workingMemoryDim.
  ///
  /// In en, this message translates to:
  /// **'Working Memory'**
  String get workingMemoryDim;

  /// No description provided for @visualAttentionDim.
  ///
  /// In en, this message translates to:
  /// **'Visual Attention'**
  String get visualAttentionDim;

  /// No description provided for @sustainedFocusDim.
  ///
  /// In en, this message translates to:
  /// **'Sustained Focus'**
  String get sustainedFocusDim;

  /// No description provided for @dimReactionDesc.
  ///
  /// In en, this message translates to:
  /// **'Quick Tap tests reaction speed & processing'**
  String get dimReactionDesc;

  /// No description provided for @dimInhibitionDesc.
  ///
  /// In en, this message translates to:
  /// **'Color Clash tests interference inhibition'**
  String get dimInhibitionDesc;

  /// No description provided for @dimMemoryDesc.
  ///
  /// In en, this message translates to:
  /// **'Dual N-Back tests working memory'**
  String get dimMemoryDesc;

  /// No description provided for @dimVisualDesc.
  ///
  /// In en, this message translates to:
  /// **'Visual Search tests visual search & attention'**
  String get dimVisualDesc;

  /// No description provided for @dimFocusDesc.
  ///
  /// In en, this message translates to:
  /// **'Focus Track tests sustained attention'**
  String get dimFocusDesc;

  /// No description provided for @modePerformance.
  ///
  /// In en, this message translates to:
  /// **'Performance by Mode'**
  String get modePerformance;

  /// No description provided for @scoreRow.
  ///
  /// In en, this message translates to:
  /// **'Score {score} · Accuracy {pct}% · ⭐{stars}'**
  String scoreRow(Object pct, Object score, Object stars);

  /// No description provided for @improvementTips.
  ///
  /// In en, this message translates to:
  /// **'Improvement Tips'**
  String get improvementTips;

  /// No description provided for @tipReaction.
  ///
  /// In en, this message translates to:
  /// **'Practice Quick Tap to improve reaction speed and processing. We recommend 10-15 minutes of reaction training daily.'**
  String get tipReaction;

  /// No description provided for @tipInhibition.
  ///
  /// In en, this message translates to:
  /// **'Color Clash is the best way to train inhibition control. Try to stay focused under interference.'**
  String get tipInhibition;

  /// No description provided for @tipMemory.
  ///
  /// In en, this message translates to:
  /// **'Dual N-Back has been proven to improve working memory. Keep training daily and gradually increase N.'**
  String get tipMemory;

  /// No description provided for @tipVisual.
  ///
  /// In en, this message translates to:
  /// **'Visual Search helps improve visual scanning efficiency. Try to quickly locate targets in complex scenes.'**
  String get tipVisual;

  /// No description provided for @tipFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus Track trains sustained attention. We recommend practicing in a quiet environment and gradually extending focus time.'**
  String get tipFocus;

  /// No description provided for @tipDefault.
  ///
  /// In en, this message translates to:
  /// **'Keep practicing all training modes to improve overall cognitive ability.'**
  String get tipDefault;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @saveReport.
  ///
  /// In en, this message translates to:
  /// **'Save Report'**
  String get saveReport;

  /// No description provided for @retest.
  ///
  /// In en, this message translates to:
  /// **'Retest'**
  String get retest;

  /// No description provided for @reportSaved.
  ///
  /// In en, this message translates to:
  /// **'Ability report saved'**
  String get reportSaved;

  /// No description provided for @dailyOnce.
  ///
  /// In en, this message translates to:
  /// **'Once Daily'**
  String get dailyOnce;

  /// No description provided for @todayTestLimit.
  ///
  /// In en, this message translates to:
  /// **'Daily free tests used up. Upgrade to Pro for unlimited tests.'**
  String get todayTestLimit;

  /// No description provided for @todayFreeAdAvailable.
  ///
  /// In en, this message translates to:
  /// **'Daily free attempts used. Watch an ad for one more (valid today).'**
  String get todayFreeAdAvailable;

  /// No description provided for @freeUserDailyLimit.
  ///
  /// In en, this message translates to:
  /// **'Free users get 1 test per day. Upgrade to Pro for unlimited tests.'**
  String get freeUserDailyLimit;

  /// No description provided for @watchAdForTest.
  ///
  /// In en, this message translates to:
  /// **'Watch ad for one test attempt (valid today)'**
  String get watchAdForTest;

  /// No description provided for @assessBullet1.
  ///
  /// In en, this message translates to:
  /// **'5 modes · Random order · Bisection method'**
  String get assessBullet1;

  /// No description provided for @assessBullet2.
  ///
  /// In en, this message translates to:
  /// **'Up to 7 rounds per mode to locate ability'**
  String get assessBullet2;

  /// No description provided for @assessBullet3.
  ///
  /// In en, this message translates to:
  /// **'Pass → shrink high / Fail → shrink low'**
  String get assessBullet3;

  /// No description provided for @assessBullet4.
  ///
  /// In en, this message translates to:
  /// **'Ability score = midpoint of convergence interval'**
  String get assessBullet4;

  /// No description provided for @assessBullet5.
  ///
  /// In en, this message translates to:
  /// **'Composite = geometric mean · Trend = EMA momentum'**
  String get assessBullet5;

  /// No description provided for @abstractLevel.
  ///
  /// In en, this message translates to:
  /// **'Abstract Lv.{level} · Range {low}–{high}'**
  String abstractLevel(Object high, Object level, Object low);

  /// No description provided for @compositeHud.
  ///
  /// In en, this message translates to:
  /// **'Composite {score}'**
  String compositeHud(Object score);

  /// No description provided for @abilityHud.
  ///
  /// In en, this message translates to:
  /// **'Ability {score}'**
  String abilityHud(Object score);

  /// No description provided for @adUnlockLevels.
  ///
  /// In en, this message translates to:
  /// **'Watch ad to unlock {count} levels'**
  String adUnlockLevels(Object count);

  /// No description provided for @unlockedNLevels.
  ///
  /// In en, this message translates to:
  /// **'Unlocked {count} levels!'**
  String unlockedNLevels(Object count);

  /// No description provided for @assessmentStart.
  ///
  /// In en, this message translates to:
  /// **'Start Test'**
  String get assessmentStart;

  /// No description provided for @assessmentCompleted.
  ///
  /// In en, this message translates to:
  /// **'Assessment Complete!'**
  String get assessmentCompleted;

  /// No description provided for @assessmentOverallLabel.
  ///
  /// In en, this message translates to:
  /// **'Overall Ability'**
  String get assessmentOverallLabel;

  /// No description provided for @assessmentTrendBetter.
  ///
  /// In en, this message translates to:
  /// **'↑ {diff} pts better than last time'**
  String assessmentTrendBetter(Object diff);

  /// No description provided for @assessmentTrendWorse.
  ///
  /// In en, this message translates to:
  /// **'↓ {diff} pts vs last time'**
  String assessmentTrendWorse(Object diff);

  /// No description provided for @returnString.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get returnString;

  /// No description provided for @assessmentConfirmQuit.
  ///
  /// In en, this message translates to:
  /// **'Quit assessment? Progress will be lost.'**
  String get assessmentConfirmQuit;

  /// No description provided for @starsShort.
  ///
  /// In en, this message translates to:
  /// **'Stars'**
  String get starsShort;

  /// No description provided for @difficultyLabel.
  ///
  /// In en, this message translates to:
  /// **'Difficulty: {level}'**
  String difficultyLabel(Object level);

  /// No description provided for @detailBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Detail Breakdown'**
  String get detailBreakdown;

  /// No description provided for @averageLabel.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get averageLabel;

  /// No description provided for @assessmentStageIntro.
  ///
  /// In en, this message translates to:
  /// **'Stage {stage}/{total}: {mode}'**
  String assessmentStageIntro(Object mode, Object stage, Object total);

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @termsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get termsOfService;

  /// No description provided for @legalDataCollection.
  ///
  /// In en, this message translates to:
  /// **'Data Collection'**
  String get legalDataCollection;

  /// No description provided for @legalDataCollectionBody.
  ///
  /// In en, this message translates to:
  /// **'We collect minimal data required for app functionality: game progress, achievement data, and anonymous usage statistics.'**
  String get legalDataCollectionBody;

  /// No description provided for @legalDataUsage.
  ///
  /// In en, this message translates to:
  /// **'Data Usage'**
  String get legalDataUsage;

  /// No description provided for @legalDataUsageBody.
  ///
  /// In en, this message translates to:
  /// **'Your data is used solely to provide and improve the app experience.'**
  String get legalDataUsageBody;

  /// No description provided for @legalDataSharing.
  ///
  /// In en, this message translates to:
  /// **'Data Sharing'**
  String get legalDataSharing;

  /// No description provided for @legalDataSharingBody.
  ///
  /// In en, this message translates to:
  /// **'We do not sell or share your personal data with third parties.'**
  String get legalDataSharingBody;

  /// No description provided for @legalContact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get legalContact;

  /// No description provided for @legalContactBody.
  ///
  /// In en, this message translates to:
  /// **'For privacy inquiries: support@attentionforge.app'**
  String get legalContactBody;

  /// No description provided for @legalLastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last updated: 2024-06-01'**
  String get legalLastUpdated;

  /// No description provided for @legalAcceptance.
  ///
  /// In en, this message translates to:
  /// **'Acceptance'**
  String get legalAcceptance;

  /// No description provided for @legalAcceptanceBody.
  ///
  /// In en, this message translates to:
  /// **'By using Attention Forge, you agree to these terms.'**
  String get legalAcceptanceBody;

  /// No description provided for @legalSubscriptionTerms.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions'**
  String get legalSubscriptionTerms;

  /// No description provided for @legalSubscriptionTermsBody.
  ///
  /// In en, this message translates to:
  /// **'Pro subscription: auto-renews unless cancelled 24 hours before renewal.'**
  String get legalSubscriptionTermsBody;

  /// No description provided for @legalUserConduct.
  ///
  /// In en, this message translates to:
  /// **'User Conduct'**
  String get legalUserConduct;

  /// No description provided for @legalUserConductBody.
  ///
  /// In en, this message translates to:
  /// **'You agree not to abuse, reverse engineer, or disrupt the app.'**
  String get legalUserConductBody;

  /// No description provided for @legalLimitation.
  ///
  /// In en, this message translates to:
  /// **'Limitation of Liability'**
  String get legalLimitation;

  /// No description provided for @legalLimitationBody.
  ///
  /// In en, this message translates to:
  /// **'Attention Forge is provided as is without warranty.'**
  String get legalLimitationBody;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountWarning.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone. All your data will be permanently deleted.'**
  String get deleteAccountWarning;

  /// No description provided for @deleteAccountConfirmMsg.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete your account? All your data will be permanently removed.'**
  String get deleteAccountConfirmMsg;

  /// No description provided for @deleteAccountBtn.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get deleteAccountBtn;

  /// No description provided for @deleteAccountSuccess.
  ///
  /// In en, this message translates to:
  /// **'Account deleted successfully'**
  String get deleteAccountSuccess;

  /// No description provided for @deleteAccountFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete account'**
  String get deleteAccountFailed;

  /// No description provided for @correctAnswer.
  ///
  /// In en, this message translates to:
  /// **'← Correct Answer'**
  String get correctAnswer;

  /// No description provided for @challengeCodeCreated.
  ///
  /// In en, this message translates to:
  /// **'Challenge code: {code}'**
  String challengeCodeCreated(Object code);

  /// No description provided for @createChallengeFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to create challenge, please retry'**
  String get createChallengeFailed;

  /// No description provided for @testLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Daily test limit reached, come back tomorrow'**
  String get testLimitReached;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'ja', 'ko', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en': return AppLocalizationsEn();
    case 'ja': return AppLocalizationsJa();
    case 'ko': return AppLocalizationsKo();
    case 'zh': return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}
