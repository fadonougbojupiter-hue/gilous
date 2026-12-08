import 'dart:math';

import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_engine/gilous_engine.dart';

typedef ScheduleLater = void Function() Function(
    Duration delay, void Function() callback);

/// Pilote le second joueur contre le bot (Section 8 bis, A11).
/// Le bot ne lit jamais le mot du joueur : son mot est calcule a partir
/// des 9 lettres seulement, via gilous_dict. Resultat reproductible a graine.
class BotController {
  BotController({
    required this.dict,
    required this.level,
    required this.rng,
    required this.rules,
    required this.botId,
    required this.humanId,
    required this.snapshot,
    required this.now,
    required this.announceCategory,
    required this.pickLetter,
    required this.submitWord,
    required this.submitTiebreak,
    required this.scheduleLater,
  });

  final FrenchDictionary dict;
  final int level;
  final Random rng;
  final RulesConfig rules;
  final String botId;
  final String humanId;
  final MatchSnapshot Function() snapshot;
  final DateTime Function() now;
  final void Function(LetterCategory) announceCategory;
  final void Function(String) pickLetter;
  final void Function(String) submitWord;
  final void Function(String) submitTiebreak;
  final ScheduleLater scheduleLater;

  static const Map<int, ({int min, int max})> _searchWindows = <int, ({
    int min,
    int max
  })>{
    1: (min: 120, max: 165),
    2: (min: 110, max: 150),
    3: (min: 90, max: 135),
    4: (min: 60, max: 105),
    5: (min: 40, max: 80),
  };
  static const Map<int, int> _tiebreakDelaySeconds = <int, int>{
    1: 25,
    2: 20,
    3: 15,
    4: 10,
    5: 5,
  };
  static const Map<int, int> _tiebreakSuccessPercent = <int, int>{
    1: 25,
    2: 50,
    3: 75,
    4: 90,
    5: 100,
  };
  static const Map<int, int> _categoryErrorPercent = <int, int>{
    1: 15,
    2: 8,
    3: 3,
    4: 0,
    5: 0,
  };

  void Function()? _pending;
  bool _cancelled = false;
  int _lastTiebreakAttempt = -1;
  int _lastSuddenDeathAttempt = -1;

  /// Appele par le propriétaire a chaque changement d'etat de la partie.
  void onStateChanged() {
    final snap = snapshot();
    if (snap.status == MatchStatus.finished ||
        snap.status == MatchStatus.forfeited) {
      _pending?.call();
      _pending = null;
      return;
    }
    final round = snap.currentRound;
    if (snap.status == MatchStatus.playing && round != null) {
      _pumpConstitution(round);
      _pumpSearch(round);
    }
    _pumpTiebreak(snap);
  }

  void _pumpConstitution(RoundState round) {
    if (round.phase == RoundPhase.announcing &&
        round.currentAnnouncerId == botId &&
        _pending == null) {
      final v = round.picks.where((p) => RulesConfig.isVowel(p.letter)).length;
      final category = v > 4
          ? LetterCategory.consonant
          : (v < 3
              ? LetterCategory.vowel
              : (rng.nextBool()
                  ? LetterCategory.vowel
                  : LetterCategory.consonant));
      final delay = Duration(seconds: 1 + rng.nextInt(6));
      _pending = scheduleLater(delay, () {
        if (_cancelled) return;
        _pending = null;
        announceCategory(category);
      });
      return;
    }
    if (round.phase == RoundPhase.picking &&
        round.currentChooserId == botId &&
        _pending == null) {
      final category = round.currentCategory!;
      final wrong = rng.nextInt(100) < _categoryErrorPercent[level]!;
      final pool = wrong
          ? (category == LetterCategory.vowel
              ? RulesConfig.consonantList
              : RulesConfig.vowelList)
          : (category == LetterCategory.vowel
              ? RulesConfig.vowelList
              : RulesConfig.consonantList);
      final letter = pool[rng.nextInt(pool.length)];
      final delay = Duration(seconds: 1 + rng.nextInt(6));
      _pending = scheduleLater(delay, () {
        if (_cancelled) return;
        _pending = null;
        pickLetter(letter);
      });
    }
  }

  void _pumpSearch(RoundState round) {
    if (round.phase != RoundPhase.searching) return;
    if (round.submissionsByPlayer.containsKey(botId)) return;
    final word = dict.pickBotWord(
      letters: round.letters,
      level: level,
      rng: rng,
      nineLetterBonusPoints: rules.nineLetterWordPoints,
      pointsPerLetter: rules.pointsPerLetter,
    )?.normalizedWord ??
        '';
    if (round.submissionsByPlayer.containsKey(humanId)) {
      // Le joueur a valide avant le moment prevu : le bot valide aussitot.
      _pending?.call();
      _pending = null;
      submitWord(word);
      return;
    }
    // Le bot souvite au moment prevu dans sa fenetre de niveau, si le joueur
    // tarde a valider.
    final window = _searchWindows[level]!;
    final delaySec = window.min + rng.nextInt(window.max - window.min + 1);
    final at = round.phaseStartedAt.add(Duration(seconds: delaySec));
    final remaining = at.difference(now());
    if (_pending != null) return;
    if (remaining <= Duration.zero) {
      submitWord(word);
    } else {
      _pending = scheduleLater(remaining, () {
        if (_cancelled) return;
        _pending = null;
        submitWord(word);
      });
    }
  }

  void _pumpTiebreak(MatchSnapshot snap) {
    final tb = snap.tiebreak;
    if (tb == null || tb.winnerId != null) return;
    if (tb.stage == TiebreakStage.scrambledWord) {
      if (_lastTiebreakAttempt != tb.attemptNumber) {
        _lastTiebreakAttempt = tb.attemptNumber;
        final delaySec = _tiebreakDelaySeconds[level]!;
        final at = tb.startedAt.add(Duration(seconds: delaySec));
        final remaining = at.difference(now());
        if (remaining <= Duration.zero) {
          if (_cancelled) return;
          _submitTiebreakGuess(tb);
        } else {
          _pending = scheduleLater(remaining, () {
            if (_cancelled) return;
            _pending = null;
            _submitTiebreakGuess(tb);
          });
        }
      }
    } else if (_lastSuddenDeathAttempt != tb.attemptNumber) {
      _lastSuddenDeathAttempt = tb.attemptNumber;
      final botSubmitted = tb.suddenDeathSubmissions.containsKey(botId);
      final humanSubmitted = tb.suddenDeathSubmissions.containsKey(humanId);
      if (!botSubmitted && humanSubmitted && _pending == null) {
        final candidates = dict.findBestWords(
          tb.scrambledLetters,
          nineLetterBonusPoints: rules.nineLetterWordPoints,
          pointsPerLetter: rules.pointsPerLetter,
        );
        final word = candidates.isNotEmpty ? candidates.first.normalizedWord : '';
        _pending = scheduleLater(const Duration(seconds: 3), () {
            if (_cancelled) return;
            _pending = null;
            submitWord(word);
          });
        }
    }
  }

  void _submitTiebreakGuess(TiebreakState tb) {
    final success =
        rng.nextInt(100) < _tiebreakSuccessPercent[level]!;
    final guess = success
        ? (tb.targetWord ?? tb.scrambledLetters.join())
        : tb.scrambledLetters.join();
    submitTiebreak(guess);
  }

  void dispose() {
    _cancelled = true;
    _pending?.call();
    _pending = null;
  }
}
