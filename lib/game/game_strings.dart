import '../i18n/app_localizations.dart';

/// Pre-resolved localized strings for Canvas game engines.
///
/// Created from [AppLocalizations] in the widget build phase and
/// injected into game engines via [BaseGame.setStrings].
///
/// Engines are instantiated in [State.initState] (no [BuildContext]),
/// so this class bridges the gap between Flutter's widget-localization
/// layer and the imperative Canvas rendering layer.
class GameStrings {
  // ── Shell (pause / restart / exit) ──
  final String pause;
  final String resume;
  final String restart;
  final String exit;

  // ── Tutorial overlay ──
  final String tapAppearingShape;
  final String tapHint;
  final String tapToClose;

  // ── Quick Tap ──
  final String tapOneMore;
  final String Function(int count) comboDisplay;

  // ── Color Clash ──
  final String tapColorInstruction;
  final List<String> colorNames;

  // ── Dual N-Back ──
  final String position;
  final String letter;
  final String positionMatch;
  final String letterMatch;
  final String Function(int current, int total) trialProgress;
  final String Function(int n) matchPrevious;
  final String Function(int score) bonusPosition;
  final String Function(int score) bonusLetter;

  // ── Visual Search ──
  final String findDifferentOne;
  final String correctAnswer;

  // ── Focus Track ──
  final String tapWhenDotChanges;
  final String Function(int hits, int misses, int falseAlarms) hitRate;
  final String hits;
  final String misses;
  final String falseAlarms;

  const GameStrings({
    required this.pause,
    required this.resume,
    required this.restart,
    required this.exit,
    required this.tapAppearingShape,
    required this.tapHint,
    required this.tapToClose,
    required this.tapOneMore,
    required this.comboDisplay,
    required this.tapColorInstruction,
    required this.colorNames,
    required this.position,
    required this.letter,
    required this.positionMatch,
    required this.letterMatch,
    required this.trialProgress,
    required this.matchPrevious,
    required this.bonusPosition,
    required this.bonusLetter,
    required this.findDifferentOne,
    required this.correctAnswer,
    required this.tapWhenDotChanges,
    required this.hitRate,
    required this.hits,
    required this.misses,
    required this.falseAlarms,
  });

  factory GameStrings.from(AppLocalizations l10n) {
    return GameStrings(
      pause: l10n.pause,
      resume: l10n.resume,
      restart: l10n.restart,
      exit: l10n.exit,
      tapAppearingShape: l10n.tapAppearingShape,
      tapHint: l10n.tapHint,
      tapToClose: l10n.tapToClose,
      tapOneMore: l10n.tapOneMore,
      comboDisplay: (c) => l10n.comboDisplay(c),
      tapColorInstruction: l10n.tapColorInstruction,
      colorNames: [
        l10n.colorRed,
        l10n.colorBlue,
        l10n.colorGreen,
        l10n.colorYellow,
        l10n.colorPurple,
        l10n.colorOrange,
      ],
      position: l10n.position,
      letter: l10n.letter,
      positionMatch: l10n.positionMatch,
      letterMatch: l10n.letterMatch,
      trialProgress: (c, t) => l10n.trialProgress(c, t),
      matchPrevious: (n) => l10n.matchPrevious(n),
      bonusPosition: (s) => l10n.bonusPosition(s),
      bonusLetter: (s) => l10n.bonusLetter(s),
      findDifferentOne: l10n.findDifferentOne,
      correctAnswer: l10n.correctAnswer,
      tapWhenDotChanges: l10n.tapWhenDotChanges,
      hitRate: (h, m, f) => l10n.hitRate(h, m, f),
      hits: l10n.hits,
      misses: l10n.misses,
      falseAlarms: l10n.falseAlarms,
    );
  }

  /// Placeholder factory for initial/default values before
  /// real localized strings are injected.
  factory GameStrings.dummy() {
    return GameStrings(
      pause: '',
      resume: '',
      restart: '',
      exit: '',
      tapAppearingShape: '',
      tapHint: '',
      tapToClose: '',
      tapOneMore: '',
      comboDisplay: (c) => '',
      tapColorInstruction: '',
      colorNames: ['', '', '', '', '', ''],
      position: '',
      letter: '',
      positionMatch: '',
      letterMatch: '',
      trialProgress: (c, t) => '',
      matchPrevious: (n) => '',
      bonusPosition: (s) => '',
      bonusLetter: (s) => '',
      findDifferentOne: '',
      correctAnswer: '',
      tapWhenDotChanges: '',
      hitRate: (h, m, f) => '',
      hits: '',
      misses: '',
      falseAlarms: '',
    );
  }
}
