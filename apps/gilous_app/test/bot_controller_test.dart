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
  DateTime _now = DateTime(2026, 1, 1, 12, 0);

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
    _now = DateTime(2026, 1, 1, 12, 0);
  });

  MatchSnapshot _snap({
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

  BotController _ctrl({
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
        now: () => _now,
        announceCategory: bridge.announce,
        pickLetter: bridge.pick,
        submitWord: bridge.submit,
        submitTiebreak: bridge.guess,
        scheduleLater: (delay, callback) => bridge.scheduleLater(delay, callback),
      );

  group('BotController - constitution (Section 8 bis)', () {
    test('annonce voyelle si trop peu de voyelles, delai 400-1200 ms', () {
      final bridge = _Bridge();
      final snap = _snap(
        phase: RoundPhase.announcing,
        announcerId: _kBot,
        chooserId: _kHuman,
        picks: const <LetterPick>[],
        phaseStartedAt: _now,
      );
      _ctrl(level: 4, seed: 1, bridge: bridge, snap: snap).onStateChanged();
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
      final snap = _snap(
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
        phaseStartedAt: _now,
      );
      _ctrl(level: 4, seed: 2, bridge: bridge, snap: snap).onStateChanged();
      bridge.schedules.single.callback();
      expect(bridge.announces, <LetterCategory>[LetterCategory.consonant]);
    });

    test('choisit une lettre de la categorie annoncee (niveau 4, sans erreur)', () {
      for (var seed = 1; seed <= 50; seed++) {
        final bridge = _Bridge();
        final snap = _snap(
          phase: RoundPhase.picking,
          announcerId: _kHuman,
          chooserId: _kBot,
          picks: _picks9.sublist(0, 3),
          phaseStartedAt: _now,
          category: LetterCategory.vowel,
        );
        _ctrl(level: 4, seed: seed, bridge: bridge, snap: snap).onStateChanged();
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
        final snap = _snap(
          phase: RoundPhase.picking,
          announcerId: _kHuman,
          chooserId: _kBot,
          picks: _picks9.sublist(0, 3),
          phaseStartedAt: _now,
          category: LetterCategory.vowel,
        );
        _ctrl(level: 1, seed: seed, bridge: bridge, snap: snap).onStateChanged();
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
      final snap = _snap(
        phase: RoundPhase.searching,
        phaseStartedAt: _now,
        picks: _picks9,
        subs: <String, Submission>{_kHuman: _sub(_kHuman, 'CHAT')},
      );
      _ctrl(seed: 1, bridge: bridge, snap: snap).onStateChanged();
      expect(bridge.submits.length, 1);
      expect(bridge.submits.single, isNotEmpty);
      expect(bridge.schedules, isEmpty);
      expect(dict.containsNormalized(bridge.submits.single), isTrue);
      expect(
          WordNormalizer.canFormWord(bridge.submits.single, _letters9), isTrue);
    });

    test('soumet en silence immediatement au debut de la recherche (sans attente)', () {
      final bridge = _Bridge();
      final snap = _snap(
        phase: RoundPhase.searching,
        phaseStartedAt: _now,
        picks: _picks9,
      );
      final sw = Stopwatch()..start();
      _ctrl(level: 2, seed: 5, bridge: bridge, snap: snap).onStateChanged();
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
        final snap = _snap(
          phase: RoundPhase.searching,
          phaseStartedAt: _now,
          picks: _picks9,
        );
        _ctrl(level: 3, seed: 42, bridge: bridge, snap: snap).onStateChanged();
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
        final snap = _snap(
          phase: RoundPhase.searching,
          phaseStartedAt: _now,
          picks: _picks9,
          subs: <String, Submission>{_kHuman: _sub(_kHuman, humain)},
        );
        _ctrl(level: 2, seed: 7, bridge: bridge, snap: snap).onStateChanged();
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
      final snap = _snap(
        phase: RoundPhase.searching,
        phaseStartedAt: _now,
        picks: _picks9,
        subs: <String, Submission>{_kHuman: _sub(_kHuman, 'CHAT')},
        status: MatchStatus.finished,
      );
      _ctrl(seed: 1, bridge: bridge, snap: snap).onStateChanged();
      expect(bridge.submits, isEmpty);
      expect(bridge.schedules, isEmpty);
    });

    test('dispose empeche le rappel du timer en attente', () {
      final bridge = _Bridge();
      final snap = _snap(
        phase: RoundPhase.announcing,
        announcerId: _kBot,
        chooserId: _kHuman,
        phaseStartedAt: _now,
        picks: const <LetterPick>[],
      );
      final c = _ctrl(level: 2, seed: 5, bridge: bridge, snap: snap);
      c.onStateChanged();
      expect(bridge.schedules.length, 1);
      c.dispose();
      bridge.schedules.single.callback();
      expect(bridge.announces, isEmpty);
    });
  });

  group('BotController - departage (A6, A11)', () {
    test('niveau 5 trouve le mot melange a l heure prevue', () {
      final bridge = _Bridge();
      final snap = _snap(
        phase: RoundPhase.searching,
        phaseStartedAt: _now,
        subs: <String, Submission>{},
        status: MatchStatus.tiebreak,
        tiebreak: TiebreakState(
          stage: TiebreakStage.scrambledWord,
          attemptNumber: 1,
          scrambledLetters: <String>['A', 'M', 'I', 'S', 'O', 'N'],
          startedAt: _now,
          targetWord: 'MAISON',
        ),
      );
      _ctrl(level: 5, seed: 1, bridge: bridge, snap: snap).onStateChanged();
      expect(bridge.schedules.length, 1);
      expect(bridge.schedules.single.delay.inSeconds, 5);
      bridge.schedules.single.callback();
      expect(bridge.guesses, <String>['MAISON']);
    });

    test('niveau 1 reussit ou echoue selon le tirage, jamais de mot inexistant', () {
      var found = 0;
      for (var seed = 1; seed <= 200; seed++) {
        final bridge = _Bridge();
        final snap = _snap(
          phase: RoundPhase.searching,
          phaseStartedAt: _now,
          subs: <String, Submission>{},
          status: MatchStatus.tiebreak,
          tiebreak: TiebreakState(
            stage: TiebreakStage.scrambledWord,
            attemptNumber: 1,
            scrambledLetters: <String>['A', 'M', 'I', 'S', 'O', 'N'],
            startedAt: _now,
            targetWord: 'MAISON',
          ),
        );
        _ctrl(level: 1, seed: seed, bridge: bridge, snap: snap).onStateChanged();
        bridge.schedules.single.callback();
        expect(<String>['MAISON', 'AMISON'], contains(bridge.guesses.last));
        if (bridge.guesses.last == 'MAISON') found++;
      }
      expect(found, greaterThan(0));
      expect(found, lessThan(200));
    });

    test('mort subite: le bot soumet son mot le plus long formable', () {
      final bridge = _Bridge();
      final snap = _snap(
        phase: RoundPhase.searching,
        phaseStartedAt: _now,
        subs: <String, Submission>{},
        status: MatchStatus.tiebreak,
        tiebreak: TiebreakState(
          stage: TiebreakStage.suddenDeath,
          attemptNumber: 1,
          scrambledLetters: _letters9,
          startedAt: _now,
          suddenDeathSubmissions: <String, Submission>{
            _kHuman: _sub(_kHuman, 'CHAT'),
          },
        ),
      );
      _ctrl(seed: 1, bridge: bridge, snap: snap).onStateChanged();
      expect(bridge.schedules, isEmpty);
      expect(bridge.submits, <String>['CHATSELAN']);
    });
  });
}
