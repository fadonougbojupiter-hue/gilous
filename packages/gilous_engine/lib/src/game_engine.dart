import 'dart:math';

import 'models.dart';
import 'rules_config.dart';
import 'word_normalizer.dart';
import 'package:gilous_dict/gilous_dict.dart';

typedef WordLookup = bool Function(String normalizedWord);
typedef TiebreakWordPicker = String? Function(
  Random rng, {
  required int minLength,
  required int maxLength,
  required Set<String> exclude,
});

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
    required this.pickTiebreakWord,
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
    required this.pickTiebreakWord,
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
    if (_tiebreak?.targetWord != null) {
      _usedTiebreakWords.add(_tiebreak!.targetWord!);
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
  final TiebreakWordPicker pickTiebreakWord;
  final FrenchDictionary dictionary;

  late Random _rng;
  final List<Player> _players = <Player>[];
  final List<RoundState> _completedRounds = <RoundState>[];
  final Map<String, int> _totalScores = <String, int>{};
  final Map<String, int> _missedRounds = <String, int>{};
  final Map<String, DateTime> _disconnectedSince = <String, DateTime>{};
  final Set<String> _usedTiebreakWords = <String>{};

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
      // Annexe A2 : lettre refusee, -3 points, le joueur rechoisit dans le temps restant.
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
  }) {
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
          penalty: 0,
        ),
      );

    if (updatedPicks.length >= rules.lettersPerRound) {
      _currentRound = RoundState(
        roundNumber: round.roundNumber,
        starterPlayerId: round.starterPlayerId,
        phase: RoundPhase.searching,
        phaseStartedAt: now,
        picks: updatedPicks,
        penaltiesByPlayer: round.penaltiesByPlayer,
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
        penaltiesByPlayer: round.penaltiesByPlayer,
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
      // Egalite en fin de match -> departage (Annexe A5).
      _status = MatchStatus.tiebreak;
      _startScrambledTiebreak(attemptNumber: 1, now: utcNow);
    }
    return const EngineResult.ok();
  }

  void _startScrambledTiebreak({
    required int attemptNumber,
    required DateTime now,
  }) {
    final target = pickTiebreakWord(
      _rng,
      minLength: rules.tiebreakWordMinLength,
      maxLength: rules.tiebreakWordMaxLength,
      exclude: _usedTiebreakWords,
    );
    if (target == null) {
      _startSuddenDeath(now);
      return;
    }
    _usedTiebreakWords.add(target);
    final letters = target.split('');
    // Melange garanti different du mot cible si possible.
    if (letters.toSet().length > 1) {
      for (var tries = 0; tries < 10; tries++) {
        letters.shuffle(_rng);
        if (letters.join() != target) break;
      }
    }
    _tiebreak = TiebreakState(
      stage: TiebreakStage.scrambledWord,
      attemptNumber: attemptNumber,
      scrambledLetters: letters,
      startedAt: now,
      targetWord: target,
    );
  }

  void _startSuddenDeath(DateTime now) {
    final letters = <String>[];
    for (var i = 0; i < rules.suddenDeathVowelCount; i++) {
      letters.add(
        RulesConfig.vowelList[_rng.nextInt(RulesConfig.vowelList.length)],
      );
    }
    while (letters.length < rules.lettersPerRound) {
      letters.add(
        RulesConfig
            .consonantList[_rng.nextInt(RulesConfig.consonantList.length)],
      );
    }
    letters.shuffle(_rng);
    _tiebreak = TiebreakState(
      stage: TiebreakStage.suddenDeath,
      attemptNumber: 1,
      scrambledLetters: letters,
      startedAt: now,
    );
  }

  EngineResult submitTiebreak(String playerId, String rawWord, DateTime now) {
    final tb = _tiebreak;
    if (_status != MatchStatus.tiebreak || tb == null) {
      return const EngineResult.rejected('Aucun departage en cours.');
    }
    if (!_players.any((p) => p.id == playerId)) {
      return const EngineResult.rejected('Joueur inconnu.');
    }
    final utcNow = now.toUtc();

    if (tb.stage == TiebreakStage.scrambledWord) {
      final normalized = WordNormalizer.normalizeStrict(rawWord);
      if (normalized != null && normalized == tb.targetWord) {
        _tiebreak = TiebreakState(
          stage: tb.stage,
          attemptNumber: tb.attemptNumber,
          scrambledLetters: tb.scrambledLetters,
          startedAt: tb.startedAt,
          targetWord: tb.targetWord,
          winnerId: playerId,
        );
        _winnerId = playerId;
        _status = MatchStatus.finished;
        return const EngineResult.ok(message: 'Mot de departage trouve.');
      }
      return const EngineResult.ok(message: 'Mot incorrect, continuez.');
    }

    // Mort subite (Annexe A6) : une soumission par joueur, plus long mot valide gagne.
    if (tb.suddenDeathSubmissions.containsKey(playerId)) {
      return const EngineResult.rejected('Soumission deja enregistree.');
    }
    final sub = _evaluateSubmission(
      roundNumber: totalRounds + 1,
      playerId: playerId,
      rawWord: rawWord,
      availableLetters: tb.scrambledLetters,
      submittedAt: utcNow,
    );
    final subs = Map<String, Submission>.from(tb.suddenDeathSubmissions)
      ..[playerId] = sub;
    _tiebreak = TiebreakState(
      stage: tb.stage,
      attemptNumber: tb.attemptNumber,
      scrambledLetters: tb.scrambledLetters,
      startedAt: tb.startedAt,
      suddenDeathSubmissions: subs,
    );
    if (subs.length == _players.length) {
      _resolveSuddenDeath();
    }
    return const EngineResult.ok();
  }

  void _resolveSuddenDeath() {
    final tb = _tiebreak;
    if (tb == null || tb.stage != TiebreakStage.suddenDeath) return;
    final p1 = _players[0].id;
    final p2 = _players[1].id;
    final s1 = tb.suddenDeathSubmissions[p1];
    final s2 = tb.suddenDeathSubmissions[p2];
    final len1 = (s1 != null && s1.valid) ? (s1.normalizedWord?.length ?? 0) : 0;
    final len2 = (s2 != null && s2.valid) ? (s2.normalizedWord?.length ?? 0) : 0;

    String? winner;
    bool draw = false;
    if (len1 > len2) {
      winner = p1;
    } else if (len2 > len1) {
      winner = p2;
    } else {
      draw = true;
    }

    _tiebreak = TiebreakState(
      stage: tb.stage,
      attemptNumber: tb.attemptNumber,
      scrambledLetters: tb.scrambledLetters,
      startedAt: tb.startedAt,
      suddenDeathSubmissions: tb.suddenDeathSubmissions,
      winnerId: winner,
    );
    _winnerId = winner;
    _isDraw = draw;
    _status = MatchStatus.finished;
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
        // Annexe A3 : lettre tiree au hasard dans la categorie annoncee, sans penalite.
        final pool = round.currentCategory == LetterCategory.vowel
            ? RulesConfig.vowelList
            : RulesConfig.consonantList;
        final randomLetter = pool[_rng.nextInt(pool.length)];
        _acceptPickedLetter(
          round: round,
          letter: randomLetter,
          source: LetterSource.timeout,
          now: utcNow,
        );
      } else if (round.phase == RoundPhase.searching &&
          elapsed >= rules.searchDuration) {
        _finalizeRound(utcNow);
      }
    }

    // 3. Chronometres de departage (Annexe A6).
    final tb = _tiebreak;
    if (_status == MatchStatus.tiebreak && tb != null) {
      final elapsed = utcNow.difference(tb.startedAt);
      if (tb.stage == TiebreakStage.scrambledWord &&
          elapsed >= rules.tiebreakDuration) {
        if (tb.attemptNumber < rules.maxTiebreakScrambledWords) {
          _startScrambledTiebreak(
            attemptNumber: tb.attemptNumber + 1,
            now: utcNow,
          );
        } else {
          _startSuddenDeath(utcNow);
        }
      } else if (tb.stage == TiebreakStage.suddenDeath &&
          elapsed >= rules.suddenDeathDuration) {
        _resolveSuddenDeath();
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

    TiebreakState? visibleTiebreak = _tiebreak;
    if (viewerPlayerId != null &&
        visibleTiebreak != null &&
        _status == MatchStatus.tiebreak &&
        visibleTiebreak.winnerId == null) {
      visibleTiebreak = TiebreakState(
        stage: visibleTiebreak.stage,
        attemptNumber: visibleTiebreak.attemptNumber,
        scrambledLetters: visibleTiebreak.scrambledLetters,
        startedAt: visibleTiebreak.startedAt,
        targetWord: null,
        suddenDeathSubmissions: visibleTiebreak.suddenDeathSubmissions.map(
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
      );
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
