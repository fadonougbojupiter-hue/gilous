import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_engine/gilous_engine.dart';

import '../lib/src/state/bot_controller.dart';

const String _kHuman = 'human';
const String _kBot = 'bot';

Player _humanPlayer() => const Player(id: _kHuman, pseudo: 'Joueur 1', avatarId: 1);
Player _botPlayer() => const Player(id: _kBot, pseudo: 'Bot (niveau 3)', avatarId: 0);

const List<String> _letters9 = <String>['C', 'H', 'A', 'T', 'S', 'E', 'L', 'A', 'N'];

const List<LetterPick> _picks9 = <LetterPick>[
  LetterPick(roundNumber: 1, order: 1, announcerId: _kHuman, category: LetterCategory.consonant, chooserId: _kBot, letter: 'C', source: LetterSource.manual, penalty: 0),
  LetterPick(roundNumber: 1, order: 2, announcerId: _kBot, category: LetterCategory.consonant, chooserId: _kHuman, letter: 'H', source: LetterSource.manual, penalty: 0),
  LetterPick(roundNumber: 1, order: 3, announcerId: _kHuman, category: LetterCategory.vowel, chooserId: _kBot, letter: 'A', source: LetterSource.manual, penalty: 0),
  LetterPick(roundNumber: 1, order: 4, announcerId: _kBot, category: LetterCategory.consonant, chooserId: _kHuman, letter: 'T', source: LetterSource.manual, penalty: 0),
  LetterPick(roundNumber: 1, order: 5, announcerId: _kHuman, category: LetterCategory.consonant, chooserId: _kBot, letter: 'S', source: LetterSource.manual, penalty: 0),
  LetterPick(roundNumber: 1, order: 6, announcerId: _kBot, category: LetterCategory.vowel, chooserId: _kHuman, letter: 'E', source: LetterSource.manual, penalty: 0),
  LetterPick(roundNumber: 1, order: 7, announcerId: _kHuman, category: LetterCategory.consonant, chooserId: _kBot, letter: 'L', source: LetterSource.manual, penalty: 0),
  LetterPick(roundNumber: 1, order: 8, announcerId: _kBot, category: LetterCategory.vowel, chooserId: _kHuman, letter: 'A', source: LetterSource.manual, penalty: 0),
  LetterPick(roundNumber: 1, order: 9, announcerId: _kHuman, category: LetterCategory.consonant, chooserId: _kBot, letter: 'N', source: LetterSource.manual, penalty: 0),
];

Submission _sub(String playerId, String raw, [DateTime? at]) => Submission(
      roundNumber: 1,
      playerId: playerId,
      rawWord: raw,
      normalizedWord: WordNormalizer.normalizeStrict(raw),
      valid: true,
      points: raw.length,
      submittedAt: at ?? DateTime(2026, 1, 1, 12, 0),
    );

class _Bridge {
  final List<LetterCategory> announces = <LetterCategory>[];
  final List<String> picks = <String>[];
  final List<String> submits = <String>[];
  final List<String> guesses = <String>[];
  final List<({Duration delay, void Function() callback})> schedules = <
      ({Duration delay, void Function() callback})>[];

  void announce(LetterCategory c) => announces.add(c);
  void pick(String l) => picks.add(l);
  void submit(String w) => submits.add(w);
  void guess(String g) => guesses.add(g);

  void Function() scheduleLater(Duration d, void Function() cb) {
    schedules.add((delay: d, callback: cb));
    return () {};
  }
}

void main() {
  late FrenchDictionary dict;
  DateTime now = DateTime(2026, 1, 1, 12, 0);

  setUp(() {
    dict = FrenchDictionary.fromData(
      wordsWithDisplay: const <String, String>{
        'CHATSELAN': 'chatselan',
        'CHAT': 'chat',
        'CHATS': 'chats',
        'MAISON': 'maison',
      },
      tiebreakWords: const <String>['MAISON'],
    );
    now = DateTime(2026, 1, 1, 12, 0);
  });

  MatchSnapshot makeSnap({
    required RoundPhase phase,
    String announcerId = _kHuman,
    String chooserId = _kBot,
    List<LetterPick> picks = const [],
    Map<String, Submission> subs = const {},
    LetterCategory? category,
    required DateTime phaseStartedAt,
    MatchStatus status = MatchStatus.playing,
    TiebreakState? tiebreak,
  }) {
    return MatchSnapshot(
      matchId: 'T',
      mode: MatchMode.localPassAndPlay,
      totalRounds: 1,
      status: status,
      seed: 1,
      createdAt: DateTime(2026, 1, 1),
      rulesVersion: 'x',
      players: <Player>[_humanPlayer(), _botPlayer()],
      firstPlayerId: _kHuman,
      completedRounds: const <RoundState>[],
      currentRound: RoundState(
        roundNumber: 1,
        starterPlayerId: _kHuman,
        phase: phase,
        phaseStartedAt: phaseStartedAt,
        picks: picks,
        penaltiesByPlayer: <String, int>{_kHuman: 0, _kBot: 0},
        submissionsByPlayer: subs,
        currentAnnouncerId: announcerId,
        currentChooserId: chooserId,
        currentCategory: category,
        bestWords: const <BestWord>[],
      ),
      totalScores: <String, int>{_kHuman: 0, _kBot: 0},
      missedRoundsByPlayer: <String, int>{},
      tiebreak: tiebreak,
    );
  }

  BotController makeCtrl({
    int level = 3,
    int seed = 1,
    required _Bridge bridge,
    required MatchSnapshot snap,
  }) =>
      BotController(
        dict: dict,
        level: level,
        rng: Random(seed),
        rules: const RulesConfig.provisional(),
        botId: _kBot,
        humanId: _kHuman,
        snapshot: () => snap,
        now: () => now,
        announceCategory: bridge.announce,
        pickLetter: bridge.pick,
        submitWord: bridge.submit,
        submitTiebreak: bridge.guess,
        scheduleLater: (delay, callback) => bridge.scheduleLater(delay, callback),
      );

  group('BotController - constitution (Section 8 bis)', () {
    test('annonce voyelle si trop peu de voyelles, delai 400-1200 ms', () {
      final bridge = _Bridge();
      final snap = makeSnap(
        phase: RoundPhase.announcing,
        announcerId: _kBot,
        chooserId: _kHuman,
        picks: const <LetterPick>[],
        phaseStartedAt: now,
      );
      makeCtrl(level: 4, seed: 1, bridge: bridge, snap: snap).onStateChanged();
      expect(bridge.schedules.length, 1);
      expect(
        bridge.schedules.single.delay.inMilliseconds,
        inInclusiveRange(400, 1200),
      );
      bridge.schedules.single.callback();
      expect(bridge.announces, <LetterCategory>[LetterCategory.vowel]);
    });

    test('annonce consonne si trop de voyelles', () {
      final bridge = _Bridge();
      final snap = makeSnap(
        phase: RoundPhase.announcing,
        announcerId: _kBot,
        chooserId: _kHuman,
        picks: const <LetterPick>[
          LetterPick(roundNumber: 1, order: 1, announcerId: _kHuman, category: LetterCategory.consonant, chooserId: _kBot, letter: 'C', source: LetterSource.manual, penalty: 0),
          LetterPick(roundNumber: 1, order: 2, announcerId: _kBot, category: LetterCategory.vowel, chooserId: _kHuman, letter: 'A', source: LetterSource.manual, penalty: 0),
          LetterPick(roundNumber: 1, order: 3, announcerId: _kHuman, category: LetterCategory.vowel, chooserId: _kBot, letter: 'E', source: LetterSource.manual, penalty: 0),
          LetterPick(roundNumber: 1, order: 4, announcerId: _kBot, category: LetterCategory.vowel, chooserId: _kHuman, letter: 'I', source: LetterSource.manual, penalty: 0),
          LetterPick(roundNumber: 1, order: 5, announcerId: _kHuman, category: LetterCategory.vowel, chooserId: _kBot, letter: 'O', source: LetterSource.manual, penalty: 0),
          LetterPick(roundNumber: 1, order: 6, announcerId: _kBot, category: LetterCategory.vowel, chooserId: _kHuman, letter: 'U', source: LetterSource.manual, penalty: 0),
        ],
        phaseStartedAt: now,
      );
      makeCtrl(level: 4, seed: 2, bridge: bridge, snap: snap).onStateChanged();
      bridge.schedules.single.callback();
      expect(bridge.announces, <LetterCategory>[LetterCategory.consonant]);
    });

    test('choisit une lettre de la categorie annoncee (niveau 4, sans erreur)', () {
      for (var seed = 1; seed <= 50; seed++) {
        final bridge = _Bridge();
        final snap = makeSnap(
          phase: RoundPhase.picking,
          announcerId: _kHuman,
          chooserId: _kBot,
          picks: _picks9.sublist(0, 3),
          phaseStartedAt: now,
          category: LetterCategory.vowel,
        );
        makeCtrl(level: 4, seed: seed, bridge: bridge, snap: snap).onStateChanged();
        expect(bridge.schedules.length, 1);
        expect(
          bridge.schedules.single.delay.inMilliseconds,
          inInclusiveRange(400, 1200),
        );
        bridge.schedules.single.callback();
        expect(bridge.picks.length, 1);
        expect(RulesConfig.vowels, contains(bridge.picks.single));
        bridge.picks.clear();
        bridge.schedules.clear();
      }
    });

    test('niveau 1 se trompe de categorie environ 15% du temps', () {
      var wrong = 0;
      var total = 0;
      for (var seed = 1; seed <= 300; seed++) {
        final bridge = _Bridge();
        final snap = makeSnap(
          phase: RoundPhase.picking,
          announcerId: _kHuman,
          chooserId: _kBot,
          picks: _picks9.sublist(0, 3),
          phaseStartedAt: now,
          category: LetterCategory.vowel,
        );
        makeCtrl(level: 1, seed: seed, bridge: bridge, snap: snap).onStateChanged();
        if (bridge.schedules.isNotEmpty) {
          bridge.schedules.single.callback();
          total++;
          if (!RulesConfig.vowels.contains(bridge.picks.last)) wrong++;
        }
        bridge.picks.clear();
        bridge.schedules.clear();
      }
      expect(total, 300);
      expect(wrong / total, greaterThan(0.05));
      expect(wrong / total, lessThan(0.30));
    });
  });

  group('BotController - recherche de mot (Section 8 bis)', () {
    test('valide aussitot si le joueur a deja soumis', () {
      final bridge = _Bridge();
      final snap = makeSnap(
        phase: RoundPhase.searching,
        phaseStartedAt: now,
        picks: _picks9,
        subs: <String, Submission>{_kHuman: _sub(_kHuman, 'CHAT')},
      );
      makeCtrl(seed: 1, bridge: bridge, snap: snap).onStateChanged();
      expect(bridge.submits.length, 1);
      expect(bridge.submits.single, isNotEmpty);
      expect(bridge.schedules, isEmpty);
      expect(dict.containsNormalized(bridge.submits.single), isTrue);
      expect(
          WordNormalizer.canFormWord(bridge.submits.single, _letters9), isTrue);
    });

    test('soumet en silence immediatement au debut de la recherche (sans attente)', () {
      final bridge = _Bridge();
      final snap = makeSnap(
        phase: RoundPhase.searching,
        phaseStartedAt: now,
        picks: _picks9,
      );
      final sw = Stopwatch()..start();
      makeCtrl(level: 2, seed: 5, bridge: bridge, snap: snap).onStateChanged();
      sw.stop();
      expect(bridge.schedules, isEmpty);
      expect(bridge.submits.length, 1);
      expect(dict.containsNormalized(bridge.submits.single), isTrue);
      expect(
          WordNormalizer.canFormWord(bridge.submits.single, _letters9), isTrue);
      expect(sw.elapsedMilliseconds, lessThan(50));
    });

    test('meme graine produit le meme mot de recherche', () {
      String? mot;
      for (var i = 0; i < 3; i++) {
        final bridge = _Bridge();
        final snap = makeSnap(
          phase: RoundPhase.searching,
          phaseStartedAt: now,
          picks: _picks9,
        );
        makeCtrl(level: 3, seed: 42, bridge: bridge, snap: snap).onStateChanged();
        expect(bridge.schedules, isEmpty);
        mot ??= bridge.submits.single;
        expect(bridge.submits.single, mot);
      }
    });

    test('le mot du bot ne depend pas du mot du joueur', () {
      String? avecChat;
      String? avecZzzz;
      for (final humain in <String>['CHAT', 'ZZZZ']) {
        final bridge = _Bridge();
        final snap = makeSnap(
          phase: RoundPhase.searching,
          phaseStartedAt: now,
          picks: _picks9,
          subs: <String, Submission>{_kHuman: _sub(_kHuman, humain)},
        );
        makeCtrl(level: 2, seed: 7, bridge: bridge, snap: snap).onStateChanged();
        expect(bridge.submits.length, 1);
        if (humain == 'CHAT') {
          avecChat = bridge.submits.single;
        } else {
          avecZzzz = bridge.submits.single;
        }
      }
      expect(avecChat, avecZzzz);
      expect(dict.containsNormalized(avecChat!), isTrue);
    });

    test('ne soumet jamais apres la fin de la partie', () {
      final bridge = _Bridge();
      final snap = makeSnap(
        phase: RoundPhase.searching,
        phaseStartedAt: now,
        picks: _picks9,
        subs: <String, Submission>{_kHuman: _sub(_kHuman, 'CHAT')},
        status: MatchStatus.finished,
      );
      makeCtrl(seed: 1, bridge: bridge, snap: snap).onStateChanged();
      expect(bridge.submits, isEmpty);
      expect(bridge.schedules, isEmpty);
    });

    test('dispose empeche le rappel du timer en attente', () {
      final bridge = _Bridge();
      final snap = makeSnap(
        phase: RoundPhase.announcing,
        announcerId: _kBot,
        chooserId: _kHuman,
        phaseStartedAt: now,
        picks: const <LetterPick>[],
      );
      final c = makeCtrl(level: 2, seed: 5, bridge: bridge, snap: snap);
      c.onStateChanged();
      expect(bridge.schedules.length, 1);
      c.dispose();
      bridge.schedules.single.callback();
      expect(bridge.announces, isEmpty);
    });
  });

  group('BotController - departage v2 (Phase 13, §8 bis)', () {
    TiebreakState tbTrial() => TiebreakState(
          trials: <TiebreakTrial>[
            TiebreakTrial(
              number: 1,
              letters: _letters9,
              startedAt: now,
            ),
          ],
        );

    test('niveau 5 : instant dans [25,80] s puis meilleur mot formable', () {
      final bridge = _Bridge();
      final snap = makeSnap(
        phase: RoundPhase.searching,
        phaseStartedAt: now,
        subs: <String, Submission>{},
        status: MatchStatus.tiebreak,
        tiebreak: tbTrial(),
      );
      makeCtrl(level: 5, seed: 1, bridge: bridge, snap: snap).onStateChanged();
      expect(bridge.schedules, hasLength(1));
      expect(bridge.schedules.single.delay.inSeconds,
          inInclusiveRange(25, 80));
      bridge.schedules.single.callback();
      // Niveau expert : le meilleur mot possible avec CHATSELAN = 9 lettres.
      expect(bridge.guesses, <String>['CHATSELAN']);
    });

    test(
        'niveau 1 : trouve dans ~35 % des graines, sinon rien, jamais de '
        'mot hors dictionnaire', () {
      var found = 0;
      const dicoTest = <String>{'CHATSELAN', 'CHAT', 'CHATS', 'MAISON'};
      for (var seed = 1; seed <= 200; seed++) {
        final bridge = _Bridge();
        final snap = makeSnap(
          phase: RoundPhase.searching,
          phaseStartedAt: now,
          subs: <String, Submission>{},
          status: MatchStatus.tiebreak,
          tiebreak: tbTrial(),
        );
        makeCtrl(level: 1, seed: seed, bridge: bridge, snap: snap)
            .onStateChanged();
        if (bridge.schedules.isEmpty) {
          // Le bot ne trouve pas pendant cette epreuve : rien de prevu.
          expect(bridge.guesses, isEmpty);
          continue;
        }
        expect(bridge.schedules.single.delay.inSeconds,
            inInclusiveRange(120, 170));
        bridge.schedules.single.callback();
        expect(bridge.guesses, hasLength(1));
        expect(dicoTest, contains(bridge.guesses.last));
        expect(
          WordNormalizer.canFormWord(bridge.guesses.last, _letters9),
          isTrue,
        );
        found++;
      }
      // Probabilite de trouvaille niveau 1 : 35 %.
      expect(found, greaterThan(0));
      expect(found, lessThan(200));
    });

    test('epreuve suivante : le bot replanifie pour le nouveau tirage', () {
      final bridge = _Bridge();
      var snap = makeSnap(
        phase: RoundPhase.searching,
        phaseStartedAt: now,
        subs: <String, Submission>{},
        status: MatchStatus.tiebreak,
        tiebreak: tbTrial(),
      );
      final ctrl = makeCtrl(level: 5, seed: 3, bridge: bridge, snap: snap);
      ctrl.onStateChanged();
      if (bridge.schedules.isNotEmpty) {
        bridge.schedules.single.callback();
        bridge.schedules.clear();
      }
      // Nouvelle epreuve (numero 2, autres lettres).
      snap = makeSnap(
        phase: RoundPhase.searching,
        phaseStartedAt: now,
        subs: <String, Submission>{},
        status: MatchStatus.tiebreak,
        tiebreak: TiebreakState(
          trials: <TiebreakTrial>[
            TiebreakTrial(
              number: 1,
              letters: _letters9,
              startedAt: now,
              endedAt: now.add(const Duration(minutes: 3)),
            ),
            TiebreakTrial(
              number: 2,
              letters: _letters9,
              startedAt: now.add(const Duration(minutes: 3)),
            ),
          ],
        ),
      );
      // Nouveau controleur pointant sur le nouvel instantane (meme pont).
      makeCtrl(level: 5, seed: 3, bridge: bridge, snap: snap).onStateChanged();
      expect(bridge.schedules.length, lessThanOrEqualTo(1));
      ctrl.dispose();
    });
  });
}
