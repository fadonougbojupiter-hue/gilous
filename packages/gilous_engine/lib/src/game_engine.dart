import 'dart:math';

import 'models.dart';
import 'rules_config.dart';
import 'word_normalizer.dart';
import 'package:gilous_dict/gilous_dict.dart';

typedef WordLookup = bool Function(String normalizedWord);

class EngineResult {
  const EngineResult.ok({
    this.penaltyApplied = false,
    this.penaltyPoints = 0,
    this.message,
  }) : accepted = true;

  const EngineResult.rejected(this.message)
      : accepted = false,
        penaltyApplied = false,
        penaltyPoints = 0;

  final bool accepted;
  final bool penaltyApplied;
  final int penaltyPoints;
  final String? message;
}

/// Arbitre pur Dart detenant la source de verite d'une partie (Section 6).
class GameEngine {
  GameEngine({
    required this.matchId,
    required this.mode,
    required int totalRounds,
    required this.wordExists,
    required this.dictionary,
    this.rules = const RulesConfig.provisional(),
    int? seed,
    DateTime? createdAt,
  })  : totalRounds = _validateRounds(totalRounds, rules),
        seed = seed ?? Random.secure().nextInt(1 << 30),
        createdAt = (createdAt ?? DateTime.now()).toUtc(),
        _rng = Random(seed ?? 0) {
    // Reinitialise _rng avec le seed effectif si null etait passe.
    _rng = Random(this.seed);
  }

  /// Restaure un moteur depuis un instantane sauvegarde.
  GameEngine.fromSnapshot({
    required MatchSnapshot snapshot,
    required this.wordExists,
    required this.dictionary,
    this.rules = const RulesConfig.provisional(),
  })  : matchId = snapshot.matchId,
        mode = snapshot.mode,
        totalRounds = snapshot.totalRounds,
        seed = snapshot.seed,
        createdAt = snapshot.createdAt.toUtc(),
        _status = snapshot.status,
        _firstPlayerId = snapshot.firstPlayerId,
        _currentRound = snapshot.currentRound,
        _tiebreak = snapshot.tiebreak,
        _winnerId = snapshot.winnerId,
        _isDraw = snapshot.isDraw,
        _rng = Random(snapshot.seed ^ snapshot.completedRounds.length) {
    _players.addAll(snapshot.players);
    _completedRounds.addAll(snapshot.completedRounds);
    _totalScores.addAll(snapshot.totalScores);
    _missedRounds.addAll(snapshot.missedRoundsByPlayer);
    for (final r in _completedRounds) {
      // Nothing extra needed, scores already in _totalScores.
      assert(r.roundNumber > 0);
    }
  }

  static int _validateRounds(int rounds, RulesConfig rules) {
    if (!rules.allowedRoundCounts.contains(rounds)) {
      throw ArgumentError.value(
        rounds,
        'totalRounds',
        'Nombre de manches autorise : ${rules.allowedRoundCounts}',
      );
    }
    return rounds;
  }

  final String matchId;
  final MatchMode mode;
  final int totalRounds;
  final int seed;
  final DateTime createdAt;
  final RulesConfig rules;
  final WordLookup wordExists;
  final FrenchDictionary dictionary;

  late Random _rng;
  final List<Player> _players = <Player>[];
  final List<RoundState> _completedRounds = <RoundState>[];
  final Map<String, int> _totalScores = <String, int>{};
  final Map<String, int> _missedRounds = <String, int>{};
  final Map<String, DateTime> _disconnectedSince = <String, DateTime>{};
  final Map<String, DateTime> _tbLastAttemptAt = <String, DateTime>{};

  MatchStatus _status = MatchStatus.waiting;
  String? _firstPlayerId;
  RoundState? _currentRound;
  TiebreakState? _tiebreak;
  String? _winnerId;
  bool _isDraw = false;

  MatchStatus get status => _status;
  List<Player> get players => List<Player>.unmodifiable(_players);
  RoundState? get currentRound => _currentRound;
  TiebreakState? get tiebreak => _tiebreak;
  String? get winnerId => _winnerId;
  bool get isDraw => _isDraw;

  EngineResult addPlayer(Player player) {
    if (_status != MatchStatus.waiting) {
      return const EngineResult.rejected('La partie a deja commence.');
    }
    if (_players.any((p) => p.id == player.id)) {
      return const EngineResult.rejected('Joueur deja present.');
    }
    if (_players.length >= 2) {
      return const EngineResult.rejected('La salle est complete.');
    }
    _players.add(player);
    _totalScores[player.id] = 0;
    _missedRounds[player.id] = 0;
    return const EngineResult.ok();
  }

  EngineResult startMatch(DateTime now) {
    if (_status != MatchStatus.waiting) {
      return const EngineResult.rejected('La partie a deja demarre.');
    }
    if (_players.length != 2) {
      return const EngineResult.rejected('Deux joueurs sont requis.');
    }
    final utcNow = now.toUtc();
    _firstPlayerId = _players[_rng.nextInt(2)].id;
    _status = MatchStatus.playing;
    _startRound(roundNumber: 1, starterId: _firstPlayerId!, now: utcNow);
    return const EngineResult.ok();
  }

  String _otherPlayerId(String playerId) {
    return _players[0].id == playerId ? _players[1].id : _players[0].id;
  }

  void _startRound({
    required int roundNumber,
    required String starterId,
    required DateTime now,
  }) {
    final otherId = _otherPlayerId(starterId);
    _currentRound = RoundState(
      roundNumber: roundNumber,
      starterPlayerId: starterId,
      phase: RoundPhase.announcing,
      phaseStartedAt: now.toUtc(),
      picks: const <LetterPick>[],
      penaltiesByPlayer: <String, int>{
        _players[0].id: 0,
        _players[1].id: 0,
      },
      submissionsByPlayer: const <String, Submission>{},
      currentAnnouncerId: starterId,
      currentChooserId: otherId,
    );
  }

  EngineResult announceCategory(
    String playerId,
    LetterCategory category,
    DateTime now,
  ) {
    final round = _currentRound;
    if (_status != MatchStatus.playing || round == null) {
      return const EngineResult.rejected('Aucune manche active.');
    }
    if (round.phase != RoundPhase.announcing) {
      return const EngineResult.rejected('Phase invalide pour annoncer.');
    }
    if (round.currentAnnouncerId != playerId) {
      return const EngineResult.rejected('Ce n est pas votre tour d annoncer.');
    }
    _currentRound = RoundState(
      roundNumber: round.roundNumber,
      starterPlayerId: round.starterPlayerId,
      phase: RoundPhase.picking,
      phaseStartedAt: now.toUtc(),
      picks: round.picks,
      penaltiesByPlayer: round.penaltiesByPlayer,
      submissionsByPlayer: round.submissionsByPlayer,
      currentAnnouncerId: round.currentAnnouncerId,
      currentChooserId: round.currentChooserId,
      currentCategory: category,
    );
    return const EngineResult.ok();
  }

  EngineResult pickLetter(
    String playerId,
    String rawLetter,
    DateTime now,
  ) {
    final round = _currentRound;
    if (_status != MatchStatus.playing || round == null) {
      return const EngineResult.rejected('Aucune manche active.');
    }
    if (round.phase != RoundPhase.picking) {
      return const EngineResult.rejected('Phase invalide pour choisir une lettre.');
    }
    if (round.currentChooserId != playerId) {
      return const EngineResult.rejected('Ce n est pas votre tour de choisir.');
    }
    final letter = rawLetter.trim().toUpperCase();
    if (!RulesConfig.isAsciiLetter(letter)) {
      return const EngineResult.rejected('Lettre invalide (A-Z uniquement).');
    }

    final expectedCategory = round.currentCategory!;
    final isCorrectCategory = expectedCategory == LetterCategory.vowel
        ? RulesConfig.isVowel(letter)
        : RulesConfig.isConsonant(letter);

    if (!isCorrectCategory) {
      // Annexe A2 : lettre refusee, penalite de la config (-1 pt), le joueur rechoisit dans le temps restant.
      final penalties = Map<String, int>.from(round.penaltiesByPlayer);
      penalties[playerId] =
          (penalties[playerId] ?? 0) + rules.wrongCategoryPenalty;
      _totalScores[playerId] =
          (_totalScores[playerId] ?? 0) + rules.wrongCategoryPenalty;

      _currentRound = RoundState(
        roundNumber: round.roundNumber,
        starterPlayerId: round.starterPlayerId,
        phase: round.phase,
        phaseStartedAt: round.phaseStartedAt, // Conserve le temps restant !
        picks: round.picks,
        penaltiesByPlayer: penalties,
        submissionsByPlayer: round.submissionsByPlayer,
        currentAnnouncerId: round.currentAnnouncerId,
        currentChooserId: round.currentChooserId,
        currentCategory: round.currentCategory,
      );
      return EngineResult.ok(
        penaltyApplied: true,
        penaltyPoints: rules.wrongCategoryPenalty,
        message: 'Mauvaise categorie : ${rules.wrongCategoryPenalty} points.',
      );
    }

    return _acceptPickedLetter(
      round: round,
      letter: letter,
      source: LetterSource.manual,
      now: now.toUtc(),
    );
  }

  EngineResult _acceptPickedLetter({
    required RoundState round,
    required String letter,
    required LetterSource source,
    required DateTime now,
    int penalty = 0,
  }) {
    final chooserId = round.currentChooserId!;
    var penalties = round.penaltiesByPlayer;
    if (penalty != 0) {
      penalties = Map<String, int>.from(round.penaltiesByPlayer);
      penalties[chooserId] = (penalties[chooserId] ?? 0) + penalty;
      _totalScores[chooserId] = (_totalScores[chooserId] ?? 0) + penalty;
    }
    final nextOrder = round.picks.length + 1;
    final updatedPicks = List<LetterPick>.from(round.picks)
      ..add(
        LetterPick(
          roundNumber: round.roundNumber,
          order: nextOrder,
          announcerId: round.currentAnnouncerId!,
          category: round.currentCategory!,
          chooserId: round.currentChooserId!,
          letter: letter,
          source: source,
          penalty: penalty,
        ),
      );

    if (updatedPicks.length >= rules.lettersPerRound) {
      _currentRound = RoundState(
        roundNumber: round.roundNumber,
        starterPlayerId: round.starterPlayerId,
        phase: RoundPhase.searching,
        // Transition 5 s : phaseStartedAt decale apres la revelation des
        // lettres, tous les clients (hote, invite, web) la derivent.
        phaseStartedAt: now.add(rules.letterRevealDuration),
        picks: updatedPicks,
        penaltiesByPlayer: penalties,
        submissionsByPlayer: const <String, Submission>{},
      );
    } else {
      // Alternance des roles a chaque lettre (Section 2).
      final nextAnnouncer = round.currentChooserId!;
      final nextChooser = round.currentAnnouncerId!;
      _currentRound = RoundState(
        roundNumber: round.roundNumber,
        starterPlayerId: round.starterPlayerId,
        phase: RoundPhase.announcing,
        phaseStartedAt: now,
        picks: updatedPicks,
        penaltiesByPlayer: penalties,
        submissionsByPlayer: round.submissionsByPlayer,
        currentAnnouncerId: nextAnnouncer,
        currentChooserId: nextChooser,
      );
    }
    return const EngineResult.ok();
  }

  Submission _evaluateSubmission({
    required int roundNumber,
    required String playerId,
    required String rawWord,
    required List<String> availableLetters,
    required DateTime submittedAt,
  }) {
    final normalized = WordNormalizer.normalizeStrict(rawWord);
    final valid = normalized != null &&
        normalized.isNotEmpty &&
        normalized.length <= rules.lettersPerRound &&
        WordNormalizer.canFormWord(normalized, availableLetters) &&
        wordExists(normalized);

    final points = !valid
        ? 0
        : (normalized.length == rules.lettersPerRound
            ? rules.nineLetterWordPoints
            : normalized.length * rules.pointsPerLetter);

    return Submission(
      roundNumber: roundNumber,
      playerId: playerId,
      rawWord: rawWord.trim(),
      normalizedWord: normalized,
      valid: valid,
      points: points,
      submittedAt: submittedAt,
    );
  }

  EngineResult submitWord(String playerId, String rawWord, DateTime now) {
    final round = _currentRound;
    if (_status != MatchStatus.playing || round == null) {
      return const EngineResult.rejected('Aucune manche active.');
    }
    if (round.phase != RoundPhase.searching) {
      return const EngineResult.rejected('La phase de recherche est terminee.');
    }
    if (!_players.any((p) => p.id == playerId)) {
      return const EngineResult.rejected('Joueur inconnu.');
    }
    if (round.submissionsByPlayer.containsKey(playerId)) {
      return const EngineResult.rejected('Soumission deja enregistree (unique).');
    }

    final utcNow = now.toUtc();
    final sub = _evaluateSubmission(
      roundNumber: round.roundNumber,
      playerId: playerId,
      rawWord: rawWord,
      availableLetters: round.letters,
      submittedAt: utcNow,
    );

    final updatedSubs = Map<String, Submission>.from(round.submissionsByPlayer)
      ..[playerId] = sub;

    _currentRound = RoundState(
      roundNumber: round.roundNumber,
      starterPlayerId: round.starterPlayerId,
      phase: round.phase,
      phaseStartedAt: round.phaseStartedAt,
      picks: round.picks,
      penaltiesByPlayer: round.penaltiesByPlayer,
      submissionsByPlayer: updatedSubs,
    );

    if (updatedSubs.length == _players.length) {
      _finalizeRound(utcNow);
    }
    return const EngineResult.ok();
  }

  void _finalizeRound(DateTime now) {
    final round = _currentRound;
    if (round == null || round.phase == RoundPhase.roundSummary) return;

    final subs = Map<String, Submission>.from(round.submissionsByPlayer);
    for (final p in _players) {
      subs.putIfAbsent(
        p.id,
        () => Submission(
          roundNumber: round.roundNumber,
          playerId: p.id,
          rawWord: '',
          normalizedWord: null,
          valid: false,
          points: 0,
          submittedAt: now,
        ),
      );
      _totalScores[p.id] = (_totalScores[p.id] ?? 0) + subs[p.id]!.points;
    }

    // Calculer les 5 meilleurs mots possibles (Section 9, A10).
    // Le resultat n'est jamais envoye avant la fin de la manche.
    final letters = round.letters;
    final bestWords = dictionary.findBestWords(
      letters,
      nineLetterBonusPoints: rules.nineLetterWordPoints,
      pointsPerLetter: rules.pointsPerLetter,
      maxResults: 5,
    );

    _currentRound = RoundState(
      roundNumber: round.roundNumber,
      starterPlayerId: round.starterPlayerId,
      phase: RoundPhase.roundSummary,
      phaseStartedAt: now,
      picks: round.picks,
      penaltiesByPlayer: round.penaltiesByPlayer,
      submissionsByPlayer: subs,
      bestWords: bestWords,
    );
  }

  EngineResult advanceFromRoundSummary(DateTime now) {
    final round = _currentRound;
    if (_status != MatchStatus.playing || round == null) {
      return const EngineResult.rejected('Aucune manche active.');
    }
    if (round.phase != RoundPhase.roundSummary) {
      return const EngineResult.rejected('La manche n est pas terminee.');
    }

    final utcNow = now.toUtc();
    _completedRounds.add(round);

    if (round.roundNumber < totalRounds) {
      final nextStarter = _otherPlayerId(round.starterPlayerId);
      _startRound(
        roundNumber: round.roundNumber + 1,
        starterId: nextStarter,
        now: utcNow,
      );
      return const EngineResult.ok();
    }

    _currentRound = null;
    final p1 = _players[0].id;
    final p2 = _players[1].id;
    final s1 = _totalScores[p1] ?? 0;
    final s2 = _totalScores[p2] ?? 0;

    if (s1 > s2) {
      _status = MatchStatus.finished;
      _winnerId = p1;
    } else if (s2 > s1) {
      _status = MatchStatus.finished;
      _winnerId = p2;
    } else {
      // Egalite en fin de match -> departage v2 (§2, A5).
      _status = MatchStatus.tiebreak;
      _startTiebreak(utcNow);
    }
    return const EngineResult.ok();
  }

  // --- Departage v2 (CdC §2, §2 bis, A13) ---

  /// Frequences relatives des lettres en francais (tirage pondere, §2 bis).
  static const Map<String, int> _letterFrequencies = <String, int>{
    'E': 12, 'A': 8, 'I': 7, 'S': 7, 'N': 7, 'R': 7, 'T': 6, 'O': 6,
    'L': 5, 'U': 5, 'D': 4, 'C': 3, 'M': 3, 'P': 3, 'V': 2,
    'F': 1, 'G': 1, 'H': 1, 'B': 1, 'W': 1, 'Y': 1, 'K': 1, 'X': 1,
    'J': 1, 'Q': 1, 'Z': 1,
  };

  String _drawWeightedLetter(List<String> pool) {
    var total = 0;
    for (final l in pool) {
      total += _letterFrequencies[l] ?? 1;
    }
    var roll = _rng.nextInt(total);
    for (final l in pool) {
      roll -= _letterFrequencies[l] ?? 1;
      if (roll < 0) return l;
    }
    return pool.last;
  }

  /// Nouveau tirage automatique (§2 bis) : 9 lettres ponderées par la
  /// frequence francaise, 3 a 5 voyelles, garde-fou A13 (au moins
  /// [RulesConfig.tiebreakMinValidWords] mots valides d'au moins
  /// [RulesConfig.tiebreakDrawMinWordLength] lettres). Borne anti-boucle
  /// infinie avec un dictionnaire de test minuscule (DECISIONS Phase 13).
  List<String> _drawTiebreakLetters() {
    const alphabet = <String>[
      ...RulesConfig.vowelList,
      ...RulesConfig.consonantList,
    ];
    var letters = <String>[];
    for (var guard = 0; guard < 10000; guard++) {
      letters = <String>[
        for (var i = 0; i < rules.lettersPerRound; i++)
          _drawWeightedLetter(alphabet),
      ];
      var vowelCount2 = letters.where(RulesConfig.isVowel).length;
      while (vowelCount2 < 3) {
        final idx = letters.indexWhere(RulesConfig.isConsonant);
        letters[idx] = _drawWeightedLetter(RulesConfig.vowelList);
        vowelCount2++;
      }
      while (vowelCount2 > 5) {
        final idx = letters.indexWhere(RulesConfig.isVowel);
        letters[idx] = _drawWeightedLetter(RulesConfig.consonantList);
        vowelCount2--;
      }
      letters.shuffle(_rng);
      if (dictionary.countFormableWords(
            letters,
            minLength: rules.tiebreakDrawMinWordLength,
          ) >=
          rules.tiebreakMinValidWords) {
        return letters;
      }
    }
    return letters;
  }

  /// Epreuve v3 (Chantier 2) : mot de 9 lettres du dictionnaire melange.
  /// Repli : ancien tirage pondere si aucun mot de 9 lettres (dictionnaire de test).
  TiebreakTrial _drawTiebreakTrial(int number, DateTime now) {
    final isFinal = number >= rules.tiebreakMaxTrials;
    final duration = isFinal
        ? rules.tiebreakFinalTrialDuration
        : rules.tiebreakTrialDuration;
    var pool = dictionary.tiebreakWordsOfLength(rules.lettersPerRound);
    if (pool.isEmpty) {
      pool = dictionary.wordsOfLength(rules.lettersPerRound);
    }
    if (pool.isNotEmpty) {
      final target = pool[_rng.nextInt(pool.length)];
      final letters = target.split('');
      letters.shuffle(_rng);
      var guard = 0;
      while (letters.join() == target && guard < 10) {
        letters.shuffle(_rng);
        guard++;
      }
      return TiebreakTrial(
        number: number,
        letters: letters,
        targetWord: target,
        duration: duration,
        startedAt: now,
      );
    }
    return TiebreakTrial(
      number: number,
      letters: _drawTiebreakLetters(),
      duration: duration,
      startedAt: now,
    );
  }

  void _startTiebreak(DateTime now) {
    _tiebreak = TiebreakState(
      trials: <TiebreakTrial>[_drawTiebreakTrial(1, now)],
    );
  }

  /// Tentative de departage v2 (§2 bis) : vérifiée aussitôt par l'arbitre,
  /// retour visible, aucune pénalité si invalide, cadence d'1/s/joueur
  /// (A13). Le premier mot valide reçu remporte le départage donc le match.
  EngineResult submitTiebreak(String playerId, String rawWord, DateTime now) {
    final tb = _tiebreak;
    if (_status != MatchStatus.tiebreak || tb == null) {
      return const EngineResult.rejected('Aucun departage en cours.');
    }
    if (!_players.any((p) => p.id == playerId)) {
      return const EngineResult.rejected('Joueur inconnu.');
    }
    final trial = tb.currentTrial;
    if (trial == null) {
      return const EngineResult.rejected('Aucune epreuve en cours.');
    }
    final utcNow = now.toUtc();
    final lastAttempt = _tbLastAttemptAt[playerId];
    if (lastAttempt != null &&
        utcNow.difference(lastAttempt) < rules.tiebreakAttemptInterval) {
      return const EngineResult.rejected(
          'Trop rapide : une tentative par seconde maximum.');
    }
    _tbLastAttemptAt[playerId] = utcNow;

    final sub = _evaluateSubmission(
      roundNumber: totalRounds + 1,
      playerId: playerId,
      rawWord: rawWord,
      availableLetters: trial.letters,
      submittedAt: utcNow,
    );
    final attempts = List<TiebreakAttempt>.from(trial.attempts)
      ..add(TiebreakAttempt(
        playerId: playerId,
        rawWord: sub.rawWord,
        normalizedWord: sub.normalizedWord,
        valid: sub.valid,
        submittedAt: utcNow,
      ));
    final trials = List<TiebreakTrial>.from(tb.trials);
    final isFinalTrial = trial.number >= rules.tiebreakMaxTrials;
    final isExactTarget = trial.targetWord != null &&
        sub.normalizedWord == trial.targetWord;
    if (!sub.valid) {
      trials[trials.length - 1] = trial.copyWith(attempts: attempts);
      _tiebreak = TiebreakState(trials: trials);
      return const EngineResult.ok(message: 'Mot non valide, continuez.');
    }
    if (isFinalTrial) {
      // Epreuve 3 : le plus long mot valide gagne a la fin du chrono (30 s).
      trials[trials.length - 1] = trial.copyWith(attempts: attempts);
      _tiebreak = TiebreakState(trials: trials);
      return const EngineResult.ok(
          message: 'Mot valide enregistre. Le plus long mot gagne a la fin du chrono.');
    }
    if (trial.targetWord != null && !isExactTarget) {
      trials[trials.length - 1] = trial.copyWith(attempts: attempts);
      _tiebreak = TiebreakState(trials: trials);
      return const EngineResult.ok(
          message: 'Mot valide, mais retrouvez le mot de 9 lettres melange.');
    }
    trials[trials.length - 1] = trial.copyWith(
      attempts: attempts,
      endedAt: utcNow,
      winnerId: playerId,
    );
    _tiebreak = TiebreakState(
      trials: trials,
      winnerId: playerId,
      outcome: TiebreakOutcome.winner,
    );
    _winnerId = playerId;
    _status = MatchStatus.finished;
    return const EngineResult.ok(
        message: 'Mot valide : departage remporte.');
  }

  /// Abandon explicite (§2 bis) : le joueur qui abandonne perd le match.
  EngineResult forfeitMatch(String playerId) {
    if (_status != MatchStatus.playing && _status != MatchStatus.tiebreak) {
      return const EngineResult.rejected('Aucun match en cours.');
    }
    if (!_players.any((p) => p.id == playerId)) {
      return const EngineResult.rejected('Joueur inconnu.');
    }
    _winnerId = _otherPlayerId(playerId);
    _status = MatchStatus.forfeited;
    return const EngineResult.ok(message: 'Match perdu par abandon.');
  }

  void markDisconnected(String playerId, DateTime now) {
    if (!_players.any((p) => p.id == playerId)) return;
    _disconnectedSince.putIfAbsent(playerId, () => now.toUtc());
  }

  void markReconnected(String playerId) {
    _disconnectedSince.remove(playerId);
  }

  /// Met a jour les chronometres et applique les delais expires.
  void tick(DateTime now) {
    final utcNow = now.toUtc();

    // 1. Delai de reconnexion (Annexe A9 : 60 s -> manche perdue, 2 manches -> forfait match).
    // Departage v2 (§2 bis) : si les DEUX joueurs sont absents plus de 60 s,
    // le match est interrompu (ni victoire ni nul) plutôt que forfait.
    if (_status == MatchStatus.tiebreak &&
        _tiebreak != null &&
        _players.length == 2 &&
        _players.every((p) {
          final since = _disconnectedSince[p.id];
          return since != null &&
              utcNow.difference(since) >= rules.reconnectGracePeriod;
        })) {
      _tiebreak = TiebreakState(
        trials: _tiebreak!.trials,
        outcome: TiebreakOutcome.interruptedDisconnect,
      );
      _status = MatchStatus.finished;
      return;
    }
    if (_status == MatchStatus.playing || _status == MatchStatus.tiebreak) {
      for (final p in _players) {
        final since = _disconnectedSince[p.id];
        if (since != null &&
            utcNow.difference(since) >= rules.reconnectGracePeriod) {
          _disconnectedSince.remove(p.id);
          _handleDisconnectTimeout(p.id, utcNow);
          if (_status == MatchStatus.forfeited) return;
        }
      }
    }

    // 2. Chronometres de manche.
    final round = _currentRound;
    if (_status == MatchStatus.playing && round != null) {
      final elapsed = utcNow.difference(round.phaseStartedAt);
      if (round.phase == RoundPhase.announcing &&
          elapsed >= rules.letterPickDuration) {
        final autoCat =
            _rng.nextBool() ? LetterCategory.vowel : LetterCategory.consonant;
        announceCategory(round.currentAnnouncerId!, autoCat, utcNow);
      } else if (round.phase == RoundPhase.picking &&
          elapsed >= rules.letterPickDuration) {
        // A3 + Chantier 2 : lettre tiree au hasard dans la categorie annoncee, penalite timeout (-1 pt).
        final pool = round.currentCategory == LetterCategory.vowel
            ? RulesConfig.vowelList
            : RulesConfig.consonantList;
        final randomLetter = pool[_rng.nextInt(pool.length)];
        _acceptPickedLetter(
          round: round,
          letter: randomLetter,
          source: LetterSource.timeout,
          penalty: rules.timeoutPenalty,
          now: utcNow,
        );
      } else if (round.phase == RoundPhase.searching &&
          elapsed >= rules.searchDuration) {
        _finalizeRound(utcNow);
      }
    }

    // 3. Epreuves de departage v3 (Chantier 2) : 3 epreuves maximum.
    // Epreuves 1-2 : retrouver le mot de 9 lettres melange ; a l'expiration,
    // la solution est revelee (targetWord de l'epreuve terminee) et l'epreuve
    // suivante demarre. Epreuve 3 : 30 s, le plus long mot valide gagne et
    // le mot de 9 lettres est aussi revele a la fin.
    final tb = _tiebreak;
    if (_status == MatchStatus.tiebreak && tb != null) {
      final trial = tb.currentTrial;
      if (trial != null &&
          utcNow.difference(trial.startedAt) >= trial.duration) {
        final trials = List<TiebreakTrial>.from(tb.trials);
        if (trial.number >= rules.tiebreakMaxTrials) {
          TiebreakAttempt? best;
          for (final a in trial.attempts) {
            if (!a.valid) continue;
            final len = (a.normalizedWord ?? a.rawWord).length;
            final bestLen = best == null
                ? -1
                : (best.normalizedWord ?? best.rawWord).length;
            if (len > bestLen) best = a;
          }
          trials[trials.length - 1] = trial.copyWith(
            endedAt: utcNow,
            winnerId: best?.playerId,
          );
          if (best == null) {
            _tiebreak = TiebreakState(
              trials: trials,
              outcome: TiebreakOutcome.interruptedInactivity,
            );
          } else {
            _tiebreak = TiebreakState(
              trials: trials,
              winnerId: best.playerId,
              outcome: TiebreakOutcome.winner,
            );
            _winnerId = best.playerId;
          }
          _status = MatchStatus.finished;
        } else {
          trials[trials.length - 1] = trial.copyWith(endedAt: utcNow);
          trials.add(_drawTiebreakTrial(trial.number + 1, utcNow));
          _tiebreak = TiebreakState(trials: trials);
        }
      }
    }
  }

  void _handleDisconnectTimeout(String absentPlayerId, DateTime now) {
    final missed = (_missedRounds[absentPlayerId] ?? 0) + 1;
    _missedRounds[absentPlayerId] = missed;
    if (missed >= rules.maxMissedRoundsForForfeit) {
      _status = MatchStatus.forfeited;
      _winnerId = _otherPlayerId(absentPlayerId);
      return;
    }
    if (_status == MatchStatus.playing && _currentRound != null) {
      if (_currentRound!.phase != RoundPhase.roundSummary) {
        _finalizeRound(now);
      }
      advanceFromRoundSummary(now);
    } else if (_status == MatchStatus.tiebreak) {
      _status = MatchStatus.forfeited;
      _winnerId = _otherPlayerId(absentPlayerId);
    }
  }

  MatchSnapshot snapshot({String? viewerPlayerId}) {
    RoundState? visibleRound = _currentRound;
    if (viewerPlayerId != null &&
        visibleRound != null &&
        visibleRound.phase == RoundPhase.searching) {
      visibleRound = RoundState(
        roundNumber: visibleRound.roundNumber,
        starterPlayerId: visibleRound.starterPlayerId,
        phase: visibleRound.phase,
        phaseStartedAt: visibleRound.phaseStartedAt,
        picks: visibleRound.picks,
        penaltiesByPlayer: visibleRound.penaltiesByPlayer,
        submissionsByPlayer: visibleRound.submissionsByPlayer.map(
          (pid, sub) => MapEntry(
            pid,
            pid == viewerPlayerId
                ? sub
                : Submission(
                    roundNumber: sub.roundNumber,
                    playerId: sub.playerId,
                    rawWord: '',
                    normalizedWord: null,
                    valid: false,
                    points: 0,
                    submittedAt: sub.submittedAt,
                  ),
          ),
        ),
        currentAnnouncerId: visibleRound.currentAnnouncerId,
        currentChooserId: visibleRound.currentChooserId,
        currentCategory: visibleRound.currentCategory,
      );
    }

    // Departage v2 : pendant l'epreuve courante, les tentatives adverses
    // sont masquees pour le spectateur ; les epreuves terminees restent
    // visibles (historique, §2 bis) et les lettres sont publiques.
    TiebreakState? visibleTiebreak = _tiebreak;
    if (viewerPlayerId != null &&
        visibleTiebreak != null &&
        _status == MatchStatus.tiebreak &&
        !visibleTiebreak.isResolved &&
        visibleTiebreak.trials.isNotEmpty) {
      final maskedTrials = <TiebreakTrial>[];
      for (var i = 0; i < visibleTiebreak.trials.length; i++) {
        final t = visibleTiebreak.trials[i];
        final isCurrent = i == visibleTiebreak.trials.length - 1;
        maskedTrials.add(isCurrent
            ? t.copyWith(
                attempts: t.attempts
                    .map((a) =>
                        a.playerId == viewerPlayerId ? a : a.masked())
                    .toList(),
              )
            : t);
      }
      visibleTiebreak = TiebreakState(trials: maskedTrials);
    }

    return MatchSnapshot(
      matchId: matchId,
      mode: mode,
      totalRounds: totalRounds,
      status: _status,
      seed: seed,
      createdAt: createdAt,
      rulesVersion: rules.rulesVersion,
      players: List<Player>.from(_players),
      firstPlayerId: _firstPlayerId,
      completedRounds: List<RoundState>.from(_completedRounds),
      currentRound: visibleRound,
      totalScores: Map<String, int>.from(_totalScores),
      missedRoundsByPlayer: Map<String, int>.from(_missedRounds),
      tiebreak: visibleTiebreak,
      winnerId: _winnerId,
      isDraw: _isDraw,
    );
  }
}
