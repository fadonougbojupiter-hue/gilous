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
};

const List<String> _tiebreakPool = <String>[
  'BONJOUR',
  'MAISON',
  'SOLEIL',
  'VOITURE',
];

bool _lookup(String normalized) => _sampleDict.contains(normalized);

String? _pickTiebreak(
  Random rng, {
  required int minLength,
  required int maxLength,
  required Set<String> exclude,
}) {
  final candidates = _tiebreakPool
      .where(
        (w) =>
            w.length >= minLength &&
            w.length <= maxLength &&
            !exclude.contains(w),
      )
      .toList();
  if (candidates.isEmpty) return null;
  return candidates[rng.nextInt(candidates.length)];
}

/// Dictionnaire mock pour les tests unitaires.
class _MockDictionary extends FrenchDictionary {
  _MockDictionary()
      : super.fromData(
          wordsWithDisplay: {
            for (final w in _sampleDict) w: w.toLowerCase(),
          },
          tiebreakWords: _tiebreakPool,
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
            pickTiebreakWord: _pickTiebreak,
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
          pickTiebreakWord: _pickTiebreak,
          dictionary: _MockDictionary(),
        ),
        throwsArgumentError,
      );
    });

    test('alternance des roles a chaque lettre et penalite -3 (A2)', () {
      final engine = GameEngine(
        matchId: 'ALT1',
        mode: MatchMode.localPassAndPlay,
        totalRounds: 1,
        wordExists: _lookup,
        pickTiebreakWord: _pickTiebreak,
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

      // Mauvaise categorie (consonne B au lieu d'une voyelle) -> -3 pts, lettre refusee, meme tour.
      final wrongRes = engine.pickLetter(other, 'B', t0.add(const Duration(seconds: 5)));
      expect(wrongRes.accepted, isTrue);
      expect(wrongRes.penaltyApplied, isTrue);
      expect(wrongRes.penaltyPoints, -3);
      expect(engine.currentRound!.picks, isEmpty);
      expect(engine.currentRound!.phase, RoundPhase.picking);
      expect(engine.snapshot().totalScores[other], -3);

      // Rechoix valide (A).
      final okRes = engine.pickLetter(other, 'A', t0.add(const Duration(seconds: 7)));
      expect(okRes.accepted, isTrue);
      expect(okRes.penaltyApplied, isFalse);
      expect(engine.currentRound!.picks.length, 1);

      // Etape 2 : les roles ont alterne !
      expect(engine.currentRound!.currentAnnouncerId, other);
      expect(engine.currentRound!.currentChooserId, starter);
    });

    test('timeout 20s sans penalite (A3) et masque mot adverse en recherche (A7)', () {
      String? dynamicNineLetterWord;
      final engine = GameEngine(
        matchId: 'TO1',
        mode: MatchMode.internet,
        totalRounds: 1,
        wordExists: (w) => w == dynamicNineLetterWord || _lookup(w),
        pickTiebreakWord: _pickTiebreak,
        dictionary: _MockDictionary(),
        seed: 12,
      );
      engine.addPlayer(const Player(id: 'p1', pseudo: 'Alice'));
      engine.addPlayer(const Player(id: 'p2', pseudo: 'Bob'));
      engine.startMatch(t0);

      final round = engine.currentRound!;
      engine.announceCategory(round.currentAnnouncerId!, LetterCategory.vowel, t0);
      // 20s s'ecoulent sans choix.
      engine.tick(t0.add(const Duration(seconds: 20)));
      expect(engine.currentRound!.picks.length, 1);
      expect(engine.currentRound!.picks.first.source, LetterSource.timeout);
      expect(
        RulesConfig.isVowel(engine.currentRound!.picks.first.letter),
        isTrue,
      );
      expect(engine.snapshot().totalScores['p1'], 0);
      expect(engine.snapshot().totalScores['p2'], 0);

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
      engine.tick(cur.add(const Duration(minutes: 3)));
      expect(engine.currentRound!.phase, RoundPhase.roundSummary);
      expect(engine.snapshot().totalScores['p1'], 18);
      expect(engine.snapshot().totalScores['p2'], 0);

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

    test('departage egalite : mot melange puis mort subite (A5, A6)', () {
      final engine = GameEngine(
        matchId: 'TB1',
        mode: MatchMode.internet,
        totalRounds: 1,
        wordExists: _lookup,
        pickTiebreakWord: _pickTiebreak,
        dictionary: _MockDictionary(),
        seed: 5,
      );
      engine.addPlayer(const Player(id: 'p1', pseudo: 'Alice'));
      engine.addPlayer(const Player(id: 'p2', pseudo: 'Bob'));
      engine.startMatch(t0);

      _completeNineLetters(
        engine,
        ['C', 'H', 'A', 'T', 'S', 'E', 'L', 'O', 'N'],
        t0,
      );
      final searchStart = engine.currentRound!.phaseStartedAt;
      engine.submitWord('p1', 'CHAT', searchStart); // 4 pts
      engine.submitWord('p2', 'CHAT', searchStart); // 4 pts
      engine.advanceFromRoundSummary(searchStart);

      expect(engine.status, MatchStatus.tiebreak);
      expect(engine.tiebreak!.stage, TiebreakStage.scrambledWord);
      expect(engine.tiebreak!.attemptNumber, 1);

      // Vue client masque targetWord.
      expect(
        engine.snapshot(viewerPlayerId: 'p1').tiebreak!.targetWord,
        isNull,
      );

      // 3 mots de 30s sans reponse -> passage en mort subite (60s).
      var tbTime = engine.tiebreak!.startedAt;
      tbTime = tbTime.add(const Duration(seconds: 30));
      engine.tick(tbTime);
      expect(engine.tiebreak!.attemptNumber, 2);

      tbTime = tbTime.add(const Duration(seconds: 30));
      engine.tick(tbTime);
      expect(engine.tiebreak!.attemptNumber, 3);

      tbTime = tbTime.add(const Duration(seconds: 30));
      engine.tick(tbTime);
      expect(engine.tiebreak!.stage, TiebreakStage.suddenDeath);
      expect(engine.tiebreak!.scrambledLetters.length, 9);

      // En mort subite, test d'egalite (aucun mot valide) -> match nul.
      tbTime = tbTime.add(const Duration(seconds: 60));
      engine.tick(tbTime);
      expect(engine.status, MatchStatus.finished);
      expect(engine.isDraw, isTrue);
      expect(engine.winnerId, isNull);
    });

    test('departage : le premier qui trouve le mot melange gagne', () {
      final engine = GameEngine(
        matchId: 'TB2',
        mode: MatchMode.internet,
        totalRounds: 1,
        wordExists: _lookup,
        pickTiebreakWord: _pickTiebreak,
        dictionary: _MockDictionary(),
        seed: 9,
      );
      engine.addPlayer(const Player(id: 'p1', pseudo: 'Alice'));
      engine.addPlayer(const Player(id: 'p2', pseudo: 'Bob'));
      engine.startMatch(t0);
      _completeNineLetters(
        engine,
        ['C', 'H', 'A', 'T', 'S', 'E', 'L', 'O', 'N'],
        t0,
      );
      final s = engine.currentRound!.phaseStartedAt;
      engine.submitWord('p1', 'INEXISTANT', s); // 0 pt
      engine.submitWord('p2', '', s); // 0 pt
      engine.advanceFromRoundSummary(s);

      expect(engine.status, MatchStatus.tiebreak);
      final answer = engine.tiebreak!.targetWord!;
      engine.submitTiebreak('p2', answer.toLowerCase(), s.add(const Duration(seconds: 4)));
      expect(engine.status, MatchStatus.finished);
      expect(engine.winnerId, 'p2');
    });

    test('deconnexion > 60s : manche perdue puis match forfait apres 2 manches (A9)', () {
      final engine = GameEngine(
        matchId: 'DC1',
        mode: MatchMode.internet,
        totalRounds: 3,
        wordExists: _lookup,
        pickTiebreakWord: _pickTiebreak,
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
        pickTiebreakWord: _pickTiebreak,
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
        pickTiebreakWord: _pickTiebreak,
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
          pickTiebreakWord: _pickTiebreak,
          dictionary: _MockDictionary(),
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
          expect(guard, lessThan(500), reason: 'Boucle infinie detectee match $m');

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
                  now = now.add(const Duration(minutes: 3, seconds: 1));
                  engine.tick(now);
                }
              case RoundPhase.roundSummary:
                expect(r.submissionsByPlayer.length, 2);
                expect(engine.advanceFromRoundSummary(now).accepted, isTrue);
            }
          } else if (engine.status == MatchStatus.tiebreak) {
            final tb = engine.tiebreak!;
            if (tb.stage == TiebreakStage.scrambledWord) {
              if (rng.nextInt(3) == 0 && tb.targetWord != null) {
                final solver = rng.nextBool() ? 'p1' : 'p2';
                engine.submitTiebreak(solver, tb.targetWord!, now);
              } else {
                now = now.add(const Duration(seconds: 31));
                engine.tick(now);
              }
            } else {
              for (final pid in ['p1', 'p2']) {
                if (!tb.suddenDeathSubmissions.containsKey(pid) &&
                    rng.nextBool()) {
                  engine.submitTiebreak(
                    pid,
                    dictWords[rng.nextInt(dictWords.length)],
                    now,
                  );
                }
              }
              if (engine.status == MatchStatus.tiebreak) {
                now = now.add(const Duration(seconds: 61));
                engine.tick(now);
              }
            }
          }
        }

        expect(engine.status, MatchStatus.finished);
        expect(engine.isDraw || engine.winnerId != null, isTrue);
        if (engine.isDraw) {
          expect(engine.winnerId, isNull);
        }
      }
    });
  });
}
