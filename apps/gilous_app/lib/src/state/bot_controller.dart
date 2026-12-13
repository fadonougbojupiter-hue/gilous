import 'dart:math';

import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_engine/gilous_engine.dart';

typedef ScheduleLater = void Function() Function(
    Duration delay, void Function() callback);

/// Pilote le second joueur contre le bot (Section 8 bis, C2, A11).
/// Le bot calcule son mot en quelques millisecondes via l'index par signature
/// et valide en silence dès le début de la recherche sans attente artificielle.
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

  /// Departage v2 (§8 bis) : intervalle (min, max) en secondes de l'instant
  /// de la trouvaille eventuelle, par niveau.
  static const Map<int, (int, int)> _tiebreakWindowSeconds =
      <int, (int, int)>{
    1: (120, 170),
    2: (90, 160),
    3: (60, 140),
    4: (40, 110),
    5: (25, 80),
  };
  static const Map<int, int> _tiebreakSuccessPercent = <int, int>{
    1: 35,
    2: 50,
    3: 70,
    4: 85,
    5: 95,
  };
  static const Map<int, int> _categoryErrorPercent = <int, int>{
    1: 15,
    2: 8,
    3: 3,
    4: 0,
    5: 0,
  };

  /// Fréquences indicatives des lettres en français (Section 8 bis).
  static const Map<String, int> _vowelWeights = <String, int>{
    'A': 8,
    'E': 15,
    'I': 8,
    'O': 5,
    'U': 6,
    'Y': 1,
  };
  static const Map<String, int> _consonantWeights = <String, int>{
    'B': 1,
    'C': 3,
    'D': 4,
    'F': 1,
    'G': 1,
    'H': 1,
    'J': 1,
    'K': 1,
    'L': 5,
    'M': 3,
    'N': 7,
    'P': 3,
    'Q': 1,
    'R': 7,
    'S': 8,
    'T': 7,
    'V': 2,
    'W': 1,
    'X': 1,
    'Z': 1,
  };

  void Function()? _pending;
  bool _cancelled = false;
  int _lastTiebreakAttempt = -1;

  Duration _letterDelay() => Duration(milliseconds: 400 + rng.nextInt(801));

  String _weightedPick(List<String> pool, Map<String, int> weights) {
    var total = 0;
    for (final l in pool) {
      total += weights[l] ?? 1;
    }
    var roll = rng.nextInt(total);
    for (final l in pool) {
      final w = weights[l] ?? 1;
      if (roll < w) return l;
      roll -= w;
    }
    return pool.last;
  }

  /// Appelé par le propriétaire à chaque changement d'état de la partie.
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
      _pending = scheduleLater(_letterDelay(), () {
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
      final pickVowel =
          wrong ? category != LetterCategory.vowel : category == LetterCategory.vowel;
      final pool =
          pickVowel ? RulesConfig.vowelList : RulesConfig.consonantList;
      final weights = pickVowel ? _vowelWeights : _consonantWeights;
      final letter = _weightedPick(pool, weights);
      _pending = scheduleLater(_letterDelay(), () {
        if (_cancelled) return;
        _pending = null;
        pickLetter(letter);
      });
    }
  }

  void _pumpSearch(RoundState round) {
    if (round.phase != RoundPhase.searching) return;
    if (round.submissionsByPlayer.containsKey(botId)) return;
    // Calcul immédiat via l'index par signature (Section 8 bis, C2) et validation silencieuse.
    final word = dict
            .motPourNiveau(
              letters: round.letters,
              level: level,
              rng: rng,
              nineLetterBonusPoints: rules.nineLetterWordPoints,
              pointsPerLetter: rules.pointsPerLetter,
            )
            ?.normalizedWord ??
        '';
    submitWord(word);
  }

  /// Departage v3 (§8 bis) : epreuves 1-2, le bot soumet le mot cible
  /// melange (targetWord) avec la probabilite de son niveau ; epreuve 3
  /// (30 s), il soumet son meilleur mot, le plus long gagne a la fin.
  void _pumpTiebreak(MatchSnapshot snap) {
    final tb = snap.tiebreak;
    if (tb == null || tb.isResolved) return;
    final trial = tb.currentTrial;
    if (trial == null) return;
    if (_lastTiebreakAttempt == trial.number) return;
    _lastTiebreakAttempt = trial.number;

    final finds = rng.nextInt(100) < _tiebreakSuccessPercent[level]!;
    if (!finds) return;
    final isFinal = trial.duration.inSeconds <= 30;
    final window = _tiebreakWindowSeconds[level]!;
    var offsetSec = window.$1 + rng.nextInt(window.$2 - window.$1 + 1);
    if (isFinal) {
      final minSec = (6 - level).clamp(1, 5).toInt();
      offsetSec = minSec + rng.nextInt(26 - minSec);
    }
    final maxOffset = trial.duration.inSeconds - 1;
    if (offsetSec > maxOffset) offsetSec = maxOffset < 0 ? 0 : maxOffset;
    final at = trial.startedAt.add(Duration(seconds: offsetSec));
    final remaining = at.difference(now());

    void fire() {
      if (_cancelled) return;
      _pending = null;
      final String? word;
      if (isFinal) {
        word = dict
            .motPourNiveau(
              letters: trial.letters,
              level: 5,
              rng: rng,
              nineLetterBonusPoints: rules.nineLetterWordPoints,
              pointsPerLetter: rules.pointsPerLetter,
            )
            ?.normalizedWord;
      } else {
        word =
            trial.targetWord ??
            dict
                .motPourNiveau(
                  letters: trial.letters,
                  level: level,
                  rng: rng,
                  nineLetterBonusPoints: rules.nineLetterWordPoints,
                  pointsPerLetter: rules.pointsPerLetter,
                )
                ?.normalizedWord;
      }
      if (word != null && word.isNotEmpty) {
        submitTiebreak(word);
      }
    }

    if (remaining <= Duration.zero) {
      fire();
    } else {
      _pending = scheduleLater(remaining, fire);
    }
  }

  void dispose() {
    _cancelled = true;
    _pending?.call();
    _pending = null;
  }
}
