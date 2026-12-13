import 'dart:math';

import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_engine/gilous_engine.dart';
import 'package:test/test.dart';

const Set<String> _sampleDict = <String>{
  'A',
  'Y',
  'CHAT',
  'CHATS',
  'MAISON',
  'BONJOUR',
  'ELEPHANT',
  'ABCDEFGHI', // 9 lettres pour tester le bonus 18 pts
  'PARLER',
  'JOUER',
  'LETTRE',
  'TEMPS',
  'SOLEIL',
  'VOITURE',
  'CARTABLE',
  'ORDINATEU', // 9 lettres
  // Mots courts frequents (garde-fou de tirage departage v2 atteignable).
  'UNE',
  'EST',
  'LES',
  'DES',
  'SUR',
  'PAS',
  'PAR',
  'MER',
  'SOL',
  'RUE',
};

bool _lookup(String normalized) => _sampleDict.contains(normalized);

/// Dictionnaire mock pour les tests unitaires.
class _MockDictionary extends FrenchDictionary {
  _MockDictionary()
      : super.fromData(
          wordsWithDisplay: {
            for (final w in _sampleDict) w: w.toLowerCase(),
          },
          tiebreakWords: const <String>['BONJOUR', 'MAISON', 'SOLEIL', 'VOITURE'],
        );
}

void _completeNineLetters(
  GameEngine engine,
  List<String> letters,
  DateTime start,
) {
  var t = start;
  for (final letter in letters) {
    final round = engine.currentRound!;
    final cat = RulesConfig.isVowel(letter)
        ? LetterCategory.vowel
        : LetterCategory.consonant;
    expect(
      engine.announceCategory(round.currentAnnouncerId!, cat, t).accepted,
      isTrue,
    );
    t = t.add(const Duration(seconds: 1));
    expect(
      engine.pickLetter(round.currentChooserId!, letter, t).accepted,
      isTrue,
    );
    t = t.add(const Duration(seconds: 1));
  }
}

/// Regles de test v2 : garde-fou de tirage abaisse a 1 mot valide car le
/// dictionnaire mock est minuscule (le garde-fou >= 5 est teste separement
/// avec un dictionnaire combinatoire, Phase 13).
RulesConfig _testRules({int tiebreakMinValidWords = 1}) => RulesConfig(
      rulesVersion: 'test-v2',
      lettersPerRound: 9,
      letterPickDuration: const Duration(seconds: 20),
      wrongCategoryPenalty: -1,
      timeoutPenalty: -1,
      searchDuration: const Duration(minutes: 3),
      letterRevealDuration: const Duration(seconds: 5),
      pointsPerLetter: 1,
      nineLetterWordPoints: 18,
      allowedRoundCounts: const <int>[1, 3, 5, 7],
      tiebreakTrialDuration: const Duration(minutes: 3),
      tiebreakFinalTrialDuration: const Duration(seconds: 30),
      tiebreakMaxTrials: 3,
      tiebreakMinValidWords: tiebreakMinValidWords,
      tiebreakDrawMinWordLength: 3,
      tiebreakAttemptInterval: const Duration(seconds: 1),
      tiebreakMaxInactiveTrials: 3,
      reconnectGracePeriod: const Duration(seconds: 60),
      maxMissedRoundsForForfeit: 2,
    );

final DateTime _t0 = DateTime.utc(2026, 1, 1, 12, 0, 0);

/// Moteur en egalite 4-4 apres 1 manche : departage v2 demarre.
GameEngine _engineEgalite({
  int seed = 5,
  FrenchDictionary? dictionary,
  RulesConfig? rules,
  bool Function(String)? lookup,
}) {
  final engine = GameEngine(
    matchId: 'TBV2',
    mode: MatchMode.internet,
    totalRounds: 1,
    wordExists: lookup ?? _lookup,
    dictionary: dictionary ?? _MockDictionary(),
    rules: rules ?? _testRules(),
    seed: seed,
  );
  engine.addPlayer(const Player(id: 'p1', pseudo: 'Alice'));
  engine.addPlayer(const Player(id: 'p2', pseudo: 'Bob'));
  engine.startMatch(_t0);
  _completeNineLetters(
    engine,
    ['C', 'H', 'A', 'T', 'S', 'E', 'L', 'O', 'N'],
    _t0,
  );
  final searchStart = engine.currentRound!.phaseStartedAt;
  engine.submitWord('p1', 'CHAT', searchStart);
  engine.submitWord('p2', 'CHAT', searchStart);
  engine.advanceFromRoundSummary(searchStart);
  return engine;
}

/// Premier mot du mock (>= 3 lettres) formable avec les lettres donnees.
String? _motValidePour(List<String> letters) {
  for (final w in _sampleDict) {
    if (w.length >= 3 && WordNormalizer.canFormWord(w, letters)) return w;
  }
  return null;
}

void main() {
  final t0 = DateTime.utc(2026, 1, 1, 12, 0, 0);

  group('WordNormalizer', () {
    test('normalise accents, ligatures oe/ae et rejette tirets/apostrophes', () {
      expect(WordNormalizer.normalizeStrict('Éléphant'), 'ELEPHANT');
      expect(WordNormalizer.normalizeStrict('cœur'), 'COEUR');
      expect(WordNormalizer.normalizeStrict('æquo'), 'AEQUO');
      expect(WordNormalizer.normalizeStrict('à'), 'A');
      expect(WordNormalizer.normalizeStrict('garçon'), 'GARCON');
      expect(WordNormalizer.normalizeStrict('porte-monnaie'), isNull);
      expect(WordNormalizer.normalizeStrict("l'ami"), isNull);
      expect(WordNormalizer.normalizeStrict('deux mots'), isNull);
      expect(WordNormalizer.normalizeStrict('   '), isNull);
    });

    test('verifie le multiensemble exact des 9 lettres', () {
      final letters = ['C', 'H', 'A', 'T', 'S', 'E', 'L', 'A', 'M'];
      expect(WordNormalizer.canFormWord('CHAT', letters), isTrue);
      expect(WordNormalizer.canFormWord('CHATS', letters), isTrue);
      expect(WordNormalizer.canFormWord('LAMA', letters), isTrue); // 2 A dispo
      expect(WordNormalizer.canFormWord('AA', letters), isTrue);
      expect(WordNormalizer.canFormWord('AAA', letters), isFalse); // 3 A absents
      expect(WordNormalizer.canFormWord('ZEBRE', letters), isFalse);
    });
  });

  group('GameEngine - Regles officielles & Annexe A', () {
    test('valide les nombres de manches autorises (1, 3, 5, 7)', () {
      for (final n in [1, 3, 5, 7]) {
        expect(
          () => GameEngine(
            matchId: 'M$n',
            mode: MatchMode.localPassAndPlay,
            totalRounds: n,
            wordExists: _lookup,
            dictionary: _MockDictionary(),
          ),
          returnsNormally,
        );
      }
      expect(
        () => GameEngine(
          matchId: 'BAD',
          mode: MatchMode.localPassAndPlay,
          totalRounds: 2,
          wordExists: _lookup,
          dictionary: _MockDictionary(),
        ),
        throwsArgumentError,
      );
    });

    test('alternance des roles a chaque lettre et penalite -1 (A2)', () {
      final engine = GameEngine(
        matchId: 'ALT1',
        mode: MatchMode.localPassAndPlay,
        totalRounds: 1,
        wordExists: _lookup,
        dictionary: _MockDictionary(),
        seed: 7,
      );
      engine.addPlayer(const Player(id: 'p1', pseudo: 'Alice'));
      engine.addPlayer(const Player(id: 'p2', pseudo: 'Bob'));
      expect(engine.startMatch(t0).accepted, isTrue);

      final starter = engine.currentRound!.starterPlayerId;
      final other = starter == 'p1' ? 'p2' : 'p1';

      // Etape 1 : starter annonce VOYELLE.
      expect(
        engine.announceCategory(other, LetterCategory.vowel, t0).accepted,
        isFalse,
      );
      expect(
        engine.announceCategory(starter, LetterCategory.vowel, t0).accepted,
        isTrue,
      );

      // Mauvaise categorie (consonne B au lieu d'une voyelle) -> -1 pt, lettre refusee, meme tour.
      final wrongRes = engine.pickLetter(other, 'B', t0.add(const Duration(seconds: 5)));
      expect(wrongRes.accepted, isTrue);
      expect(wrongRes.penaltyApplied, isTrue);
      expect(wrongRes.penaltyPoints, -1);
      expect(engine.currentRound!.picks, isEmpty);
      expect(engine.currentRound!.phase, RoundPhase.picking);
      expect(engine.snapshot().totalScores[other], -1);

      // Rechoix valide (A).
      final okRes = engine.pickLetter(other, 'A', t0.add(const Duration(seconds: 7)));
      expect(okRes.accepted, isTrue);
      expect(okRes.penaltyApplied, isFalse);
      expect(engine.currentRound!.picks.length, 1);

      // Etape 2 : les roles ont alterne !
      expect(engine.currentRound!.currentAnnouncerId, other);
      expect(engine.currentRound!.currentChooserId, starter);
    });

    test('timeout 15s penalite -1 (A3 + Chantier 2) et masque mot adverse en recherche (A7)', () {
      String? dynamicNineLetterWord;
      final engine = GameEngine(
        matchId: 'TO1',
        mode: MatchMode.internet,
        totalRounds: 1,
        wordExists: (w) => w == dynamicNineLetterWord || _lookup(w),
        dictionary: _MockDictionary(),
        seed: 12,
      );
      engine.addPlayer(const Player(id: 'p1', pseudo: 'Alice'));
      engine.addPlayer(const Player(id: 'p2', pseudo: 'Bob'));
      engine.startMatch(t0);

      final round = engine.currentRound!;
      final chooserId = round.currentChooserId!;
      final otherId = chooserId == 'p1' ? 'p2' : 'p1';
      engine.announceCategory(round.currentAnnouncerId!, LetterCategory.vowel, t0);
      // 15s s'ecoulent sans choix : lettre au hasard + penalite timeout -1.
      engine.tick(t0.add(const Duration(seconds: 15)));
      expect(engine.currentRound!.picks.length, 1);
      expect(engine.currentRound!.picks.first.source, LetterSource.timeout);
      expect(engine.currentRound!.picks.first.penalty, -1);
      expect(
        RulesConfig.isVowel(engine.currentRound!.picks.first.letter),
        isTrue,
      );
      expect(engine.snapshot().totalScores[chooserId], -1);
      expect(engine.snapshot().totalScores[otherId], 0);

      // Complete les 8 lettres restantes.
      final rem = ['B', 'C', 'D', 'E', 'F', 'G', 'H', 'I'];
      var cur = t0.add(const Duration(seconds: 21));
      for (final l in rem) {
        final r = engine.currentRound!;
        final cat = RulesConfig.isVowel(l)
            ? LetterCategory.vowel
            : LetterCategory.consonant;
        engine.announceCategory(r.currentAnnouncerId!, cat, cur);
        engine.pickLetter(r.currentChooserId!, l, cur);
        cur = cur.add(const Duration(seconds: 1));
      }
      expect(engine.currentRound!.phase, RoundPhase.searching);

      // p1 soumet un mot de 9 lettres forme avec les 9 lettres tirees (18 pts, A1).
      dynamicNineLetterWord = engine.currentRound!.letters.join();
      // p2 ne doit pas voir le mot de p1 avant la fin de manche.
      expect(engine.submitWord('p1', dynamicNineLetterWord, cur).accepted, isTrue);
      // Soumission unique (A7).
      expect(engine.submitWord('p1', 'CHAT', cur).accepted, isFalse);

      final p2View = engine.snapshot(viewerPlayerId: 'p2');
      final p1SubSeenByP2 = p2View.currentRound!.submissionsByPlayer['p1']!;
      expect(p1SubSeenByP2.rawWord, isEmpty);
      expect(p1SubSeenByP2.normalizedWord, isNull);

      // Fin de manche apres 3 minutes si p2 ne soumet pas.
      engine.tick(cur.add(const Duration(minutes: 3, seconds: 6)));
      expect(engine.currentRound!.phase, RoundPhase.roundSummary);
      expect(engine.snapshot().totalScores['p1'], chooserId == 'p1' ? 17 : 18);
      expect(engine.snapshot().totalScores['p2'], chooserId == 'p2' ? -1 : 0);

      // En roundSummary, le mot est revele.
      final p2SummaryView = engine.snapshot(viewerPlayerId: 'p2');
      expect(
        p2SummaryView.currentRound!.submissionsByPlayer['p1']!.normalizedWord,
        dynamicNineLetterWord,
      );

      engine.advanceFromRoundSummary(cur.add(const Duration(minutes: 3, seconds: 1)));
      expect(engine.status, MatchStatus.finished);
      expect(engine.winnerId, 'p1');
    });

    test('departage v2 : epreuves de 3 min enchainees, nouveau tirage (§2)', () {
      final engine = _engineEgalite(seed: 5);
      expect(engine.status, MatchStatus.tiebreak);
      final tb1 = engine.tiebreak!;
      expect(tb1.trials, hasLength(1));
      expect(tb1.currentTrial!.number, 1);
      expect(tb1.currentTrial!.letters, hasLength(9));
      final vowelCount = tb1.currentTrial!.letters
          .where(RulesConfig.isVowel)
          .length;
      expect(vowelCount, inInclusiveRange(3, 5));

      final start = tb1.currentTrial!.startedAt;
      engine.tick(start.add(const Duration(minutes: 3, seconds: 1)));
      final tb2 = engine.tiebreak!;
      expect(tb2.trials, hasLength(2));
      expect(tb2.currentTrial!.number, 2);
      expect(tb2.trials[0].endedAt, isNotNull);
      expect(tb2.currentTrial!.letters, hasLength(9));

      // Une tentative invalide dans l'epreuve 2 garde le departage actif.
      final t2 = tb2.currentTrial!.startedAt;
      expect(engine.submitTiebreak('p1', 'ZZZZZ', t2).accepted, isTrue);
      engine.tick(t2.add(const Duration(minutes: 3, seconds: 1)));
      expect(engine.tiebreak!.currentTrial!.number, 3);
      expect(engine.status, MatchStatus.tiebreak);
    });

    test('departage v3 : mot cible exact gagne en epreuve 1, cadence 1/s (A13)', () {
      final engine = _engineEgalite(seed: 9);
      expect(engine.status, MatchStatus.tiebreak);
      final start = engine.tiebreak!.currentTrial!.startedAt;
      final trial = engine.tiebreak!.currentTrial!;
      final target = trial.targetWord!;
      expect(target.length, 9);
      final sortedLetters = trial.letters.toList()..sort();
      final sortedTarget = target.split('')..sort();
      expect(sortedLetters, sortedTarget);

      // Tentative invalide : acceptee, aucune penalite, match continue.
      final invalide = engine.submitTiebreak('p1', 'ZZZZZ', start);
      expect(invalide.accepted, isTrue);
      expect(engine.status, MatchStatus.tiebreak);
      expect(engine.tiebreak!.winnerId, isNull);

      // Cadence : 2e tentative du meme joueur < 1 s plus tard -> rejetee.
      final tropRapide = engine.submitTiebreak(
        'p1',
        target,
        start.add(const Duration(milliseconds: 500)),
      );
      expect(tropRapide.accepted, isFalse);
      expect(engine.status, MatchStatus.tiebreak);

      // Mot valide mais different du mot cible : pas de victoire en epreuve 1.
      bool formable(String w) {
        final pool = trial.letters.toList();
        for (final ch in w.split('')) {
          if (!pool.remove(ch)) return false;
        }
        return true;
      }

      String? autreMot;
      for (final w in _sampleDict) {
        if (w != target && w.length >= 3 && formable(w)) {
          autreMot = w;
          break;
        }
      }
      if (autreMot != null) {
        final pasCible = engine.submitTiebreak(
          'p2',
          autreMot,
          start.add(const Duration(seconds: 1)),
        );
        expect(pasCible.accepted, isTrue);
        expect(engine.status, MatchStatus.tiebreak);
        expect(engine.tiebreak!.winnerId, isNull);
      }

      // Mot cible exact apres la cadence : p1 remporte le departage donc le match.
      final gagne = engine.submitTiebreak(
        'p1',
        target.toLowerCase(),
        start.add(const Duration(seconds: 2)),
      );
      expect(gagne.accepted, isTrue);
      expect(engine.status, MatchStatus.finished);
      expect(engine.winnerId, 'p1');
      expect(engine.isDraw, isFalse);
      expect(engine.tiebreak!.outcome, TiebreakOutcome.winner);
      expect(engine.tiebreak!.currentTrial!.winnerId, 'p1');
    });

    test('departage v3 : epreuve 3 en 30 s, plus long mot gagne, solution revelee', () {
      final engine = _engineEgalite(seed: 23);
      expect(engine.status, MatchStatus.tiebreak);
      // Epuiser les epreuves 1 et 2 par expiration (3 min chacune).
      var debut = engine.tiebreak!.currentTrial!.startedAt;
      engine.tick(debut.add(const Duration(minutes: 3, seconds: 1)));
      expect(engine.tiebreak!.currentTrial!.number, 2);
      // Solution de l'epreuve 1 revelee apres expiration.
      expect(engine.tiebreak!.trials[0].targetWord, isNotNull);
      debut = engine.tiebreak!.currentTrial!.startedAt;
      engine.tick(debut.add(const Duration(minutes: 3, seconds: 1)));
      final t3 = engine.tiebreak!.currentTrial!;
      expect(t3.number, 3);
      expect(t3.duration, const Duration(seconds: 30));
      final start3 = t3.startedAt;

      bool formable(String w) {
        final pool = t3.letters.toList();
        for (final ch in w.split('')) {
          if (!pool.remove(ch)) return false;
        }
        return true;
      }

      final mots = _sampleDict
          .where((w) => w.length >= 3 && formable(w))
          .toList()
        ..sort((a, b) => b.length.compareTo(a.length));
      expect(mots, isNotEmpty);
      final longMot = mots.first;
      final courtMot = mots.last;
      if (courtMot != longMot) {
        expect(
          engine.submitTiebreak('p2', courtMot, start3).accepted,
          isTrue,
        );
      }
      expect(
        engine
            .submitTiebreak('p1', longMot, start3.add(const Duration(seconds: 1)))
            .accepted,
        isTrue,
      );
      // Pas de victoire immediate en epreuve 3 : decision a la fin du chrono.
      expect(engine.status, MatchStatus.tiebreak);
      engine.tick(start3.add(const Duration(seconds: 31)));
      expect(engine.status, MatchStatus.finished);
      expect(engine.winnerId, 'p1');
      expect(engine.tiebreak!.outcome, TiebreakOutcome.winner);
      // Le mot de 9 lettres de l'epreuve 3 est aussi revele a la fin.
      expect(engine.tiebreak!.currentTrial!.targetWord, isNotNull);
      expect(engine.tiebreak!.currentTrial!.winnerId, 'p1');
    });

    test('tirage au sort : distribution equilibree sur 400 graines (Chantier 2)', () {
      var p1Starts = 0;
      const total = 400;
      for (var i = 0; i < total; i++) {
        final engine = GameEngine(
          matchId: 'RNG$i',
          mode: MatchMode.localPassAndPlay,
          totalRounds: 1,
          wordExists: _lookup,
          dictionary: _MockDictionary(),
          seed: (i * 7919 + 13) % (1 << 24),
        );
        engine.addPlayer(const Player(id: 'p1', pseudo: 'Alice'));
        engine.addPlayer(const Player(id: 'p2', pseudo: 'Bob'));
        engine.startMatch(t0);
        if (engine.snapshot().firstPlayerId == 'p1') p1Starts++;
      }
      expect(p1Starts, inInclusiveRange(160, 240));
    });


    test('departage v2 : inactivite 3 epreuves -> interrompu (A13)', () {
      final engine = _engineEgalite(seed: 11);
      var debut = engine.tiebreak!.currentTrial!.startedAt;
      for (var i = 0; i < 3; i++) {
        debut = debut.add(const Duration(minutes: 3, seconds: 1));
        engine.tick(debut);
      }
      expect(engine.status, MatchStatus.finished);
      expect(engine.winnerId, isNull);
      expect(engine.isDraw, isFalse);
      expect(engine.tiebreak!.outcome,
          TiebreakOutcome.interruptedInactivity);
      expect(engine.tiebreak!.trials, hasLength(3));
    });

    test('departage v2 : deux absents > 60 s -> interrompu (§2 bis)', () {
      final engine = _engineEgalite(seed: 13);
      final start = engine.tiebreak!.currentTrial!.startedAt;
      engine.markDisconnected('p1', start);
      engine.markDisconnected('p2', start);
      engine.tick(start.add(const Duration(seconds: 60)));
      expect(engine.status, MatchStatus.finished);
      expect(engine.winnerId, isNull);
      expect(engine.isDraw, isFalse);
      expect(engine.tiebreak!.outcome,
          TiebreakOutcome.interruptedDisconnect);
    });

    test('departage v2 : un seul absent > 60 s -> forfait, autre gagne', () {
      final engine = _engineEgalite(seed: 15);
      final start = engine.tiebreak!.currentTrial!.startedAt;
      engine.markDisconnected('p2', start);
      engine.tick(start.add(const Duration(seconds: 60)));
      expect(engine.status, MatchStatus.forfeited);
      expect(engine.winnerId, 'p1');
    });

    test('departage v2 : tentatives adverses masquees dans le snapshot', () {
      final engine = _engineEgalite(seed: 17);
      final start = engine.tiebreak!.currentTrial!.startedAt;
      engine.submitTiebreak('p2', 'ZZZZZ', start);
      engine.submitTiebreak('p1', 'YYYYY', start);

      final vueP1 = engine.snapshot(viewerPlayerId: 'p1').tiebreak!;
      final attemptsP1 = vueP1.currentTrial!.attempts;
      final attemptP2 = attemptsP1.firstWhere((a) => a.playerId == 'p2');
      expect(attemptP2.rawWord, '');
      expect(attemptP2.normalizedWord, isNull);
      final attemptP1 = attemptsP1.firstWhere((a) => a.playerId == 'p1');
      expect(attemptP1.rawWord, 'YYYYY');

      // Les lettres restent visibles des deux cotes.
      expect(vueP1.currentTrial!.letters,
          engine.snapshot(viewerPlayerId: 'p2').tiebreak!.currentTrial!.letters);
    });

    test('departage v2 : abandon explicite, l autre joueur gagne (§2 bis)', () {
      final engine = _engineEgalite(seed: 21);
      expect(engine.status, MatchStatus.tiebreak);
      expect(engine.forfeitMatch('p1').accepted, isTrue);
      expect(engine.status, MatchStatus.forfeited);
      expect(engine.winnerId, 'p2');
      // Un second abandon est refuse (match termine).
      expect(engine.forfeitMatch('p2').accepted, isFalse);
    });

    test('departage v2 : garde-fou A13 au moins 5 mots valides au tirage', () {
      const alphabetTest = ['A', 'E', 'I', 'L', 'O', 'S', 'T'];
      final mots = <String>{
        for (final a in alphabetTest)
          for (final b in alphabetTest)
            for (final c in alphabetTest) '$a$b$c',
      };
      final dict = FrenchDictionary.fromData(
        wordsWithDisplay: {for (final w in mots) w: w},
        tiebreakWords: const <String>[],
      );
      final engine = _engineEgalite(
        seed: 19,
        dictionary: dict,
        rules: _testRules(tiebreakMinValidWords: 5),
        lookup: mots.contains,
      );
      expect(engine.status, MatchStatus.tiebreak);
      final letters = engine.tiebreak!.currentTrial!.letters;
      expect(dict.countFormableWords(letters, minLength: 3),
          greaterThanOrEqualTo(5));
    });

    test('deconnexion > 60s : manche perdue puis match forfait apres 2 manches (A9)', () {
      final engine = GameEngine(
        matchId: 'DC1',
        mode: MatchMode.internet,
        totalRounds: 3,
        wordExists: _lookup,
        dictionary: _MockDictionary(),
        seed: 3,
      );
      engine.addPlayer(const Player(id: 'p1', pseudo: 'Alice'));
      engine.addPlayer(const Player(id: 'p2', pseudo: 'Bob'));
      engine.startMatch(t0);

      // Manche 1 : p2 deconnecte 60s -> manche 1 perdue, passe a manche 2.
      engine.markDisconnected('p2', t0);
      engine.tick(t0.add(const Duration(seconds: 60)));
      expect(engine.status, MatchStatus.playing);
      expect(engine.currentRound!.roundNumber, 2);
      expect(engine.snapshot().missedRoundsByPlayer['p2'], 1);

      // Manche 2 : p2 deconnecte encore 60s -> 2e manche manquee -> forfait match.
      final t2 = t0.add(const Duration(seconds: 61));
      engine.markDisconnected('p2', t2);
      engine.tick(t2.add(const Duration(seconds: 60)));
      expect(engine.status, MatchStatus.forfeited);
      expect(engine.winnerId, 'p1');
    });

    test('serialisation snapshot JSON et restauration GameEngine.fromSnapshot', () {
      final engine = GameEngine(
        matchId: 'SNAP1',
        mode: MatchMode.internet,
        totalRounds: 3,
        wordExists: _lookup,
        dictionary: _MockDictionary(),
        seed: 21,
      );
      engine.addPlayer(const Player(id: 'p1', pseudo: 'Alice', avatarId: 3));
      engine.addPlayer(const Player(id: 'p2', pseudo: 'Bob', avatarId: 8));
      engine.startMatch(t0);
      _completeNineLetters(
        engine,
        ['M', 'A', 'I', 'S', 'O', 'N', 'C', 'H', 'T'],
        t0,
      );

      final rawJson = engine.snapshot().toJson();
      final decoded = MatchSnapshot.fromJson(rawJson);
      final restored = GameEngine.fromSnapshot(
        snapshot: decoded,
        wordExists: _lookup,
        dictionary: _MockDictionary(),
      );

      expect(restored.status, MatchStatus.playing);
      expect(restored.currentRound!.letters.join(), 'MAISONCHT');
      restored.submitWord('p1', 'MAISON', t0.add(const Duration(minutes: 1)));
      restored.submitWord('p2', 'CHAT', t0.add(const Duration(minutes: 1)));
      expect(restored.snapshot().totalScores['p1'], 6);
      expect(restored.snapshot().totalScores['p2'], 4);
    });
  });

  group('Tests aleatoires (simulation de 2000 parties)', () {
    test('aucun etat incoherent sur 2000 parties simulees', () {
      final rng = Random(20261202);
      final dictWords = _sampleDict.toList();
      final roundsOptions = const RulesConfig.provisional().allowedRoundCounts;

      for (var m = 0; m < 2000; m++) {
        var now = t0;
        final totalRounds = roundsOptions[rng.nextInt(roundsOptions.length)];
        final engine = GameEngine(
          matchId: 'SIM$m',
          mode: MatchMode.values[rng.nextInt(MatchMode.values.length)],
          totalRounds: totalRounds,
          wordExists: _lookup,
          dictionary: _MockDictionary(),
          rules: _testRules(),
          seed: rng.nextInt(1 << 20),
          createdAt: now,
        );
        engine.addPlayer(const Player(id: 'p1', pseudo: 'J1'));
        engine.addPlayer(const Player(id: 'p2', pseudo: 'J2'));
        expect(engine.startMatch(now).accepted, isTrue);

        var guard = 0;
        while (engine.status == MatchStatus.playing ||
            engine.status == MatchStatus.tiebreak) {
          guard++;
          expect(guard, lessThan(5000), reason: 'Boucle infinie detectee match $m');

          if (engine.status == MatchStatus.playing) {
            final r = engine.currentRound!;
            expect(r.picks.length, lessThanOrEqualTo(9));
            switch (r.phase) {
              case RoundPhase.announcing:
                if (rng.nextInt(10) == 0) {
                  now = now.add(const Duration(seconds: 21));
                  engine.tick(now);
                } else {
                  final cat = rng.nextBool()
                      ? LetterCategory.vowel
                      : LetterCategory.consonant;
                  expect(
                    engine.announceCategory(r.currentAnnouncerId!, cat, now).accepted,
                    isTrue,
                  );
                }
              case RoundPhase.picking:
                final roll = rng.nextInt(12);
                if (roll == 0) {
                  now = now.add(const Duration(seconds: 21));
                  engine.tick(now);
                } else if (roll == 1) {
                  // Mauvaise categorie volontaire.
                  final wrong = r.currentCategory == LetterCategory.vowel
                      ? 'B'
                      : 'A';
                  final res = engine.pickLetter(r.currentChooserId!, wrong, now);
                  expect(res.penaltyApplied, isTrue);
                } else {
                  final pool = r.currentCategory == LetterCategory.vowel
                      ? RulesConfig.vowelList
                      : RulesConfig.consonantList;
                  final ch = pool[rng.nextInt(pool.length)];
                  expect(
                    engine.pickLetter(r.currentChooserId!, ch, now).accepted,
                    isTrue,
                  );
                }
              case RoundPhase.searching:
                expect(r.picks.length, 9);
                for (final pid in ['p1', 'p2']) {
                  if (!r.submissionsByPlayer.containsKey(pid) && rng.nextBool()) {
                    final word = rng.nextBool()
                        ? dictWords[rng.nextInt(dictWords.length)]
                        : 'XYZ';
                    engine.submitWord(pid, word, now);
                  }
                }
                if (engine.currentRound?.phase == RoundPhase.searching) {
                  now = now.add(const Duration(minutes: 3, seconds: 6));
                  engine.tick(now);
                }
              case RoundPhase.roundSummary:
                expect(r.submissionsByPlayer.length, 2);
                expect(engine.advanceFromRoundSummary(now).accepted, isTrue);
            }
          } else if (engine.status == MatchStatus.tiebreak) {
            // Departage v2 : tentatives verifiees une a une (cadence 1/s),
            // epreuves de 3 min enchainees, premier mot valide gagne.
            final tb = engine.tiebreak!;
            final mot = _motValidePour(tb.currentTrial!.letters);
            final roll = rng.nextInt(10);
            if (roll < 7 && mot != null) {
              final solver = rng.nextBool() ? 'p1' : 'p2';
              engine.submitTiebreak(solver, mot, now);
              if (engine.status == MatchStatus.tiebreak) {
                now = now.add(const Duration(seconds: 2));
              }
            } else if (roll < 9) {
              engine.submitTiebreak(
                rng.nextBool() ? 'p1' : 'p2',
                'XYZ',
                now,
              );
              if (engine.status == MatchStatus.tiebreak) {
                now = now.add(const Duration(seconds: 2));
              }
            } else {
              now = now.add(const Duration(minutes: 3, seconds: 6));
              engine.tick(now);
            }
          }
        }

        expect(engine.status, MatchStatus.finished);
        // v2.0 (§2) : aucun match nul, meme en cas d'interruption.
        expect(engine.isDraw, isFalse,
            reason: 'Match nul interdit en v2.0 (match $m)');
        final outcome = engine.tiebreak?.outcome;
        if (outcome == null || outcome == TiebreakOutcome.winner) {
          expect(engine.winnerId, isNotNull,
              reason: 'Gagnant requis hors interruption (match $m)');
        } else {
          expect(engine.winnerId, isNull,
              reason: 'Interrompu sans gagnant (match $m)');
        }
      }
    });
  });
}
