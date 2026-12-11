import 'dart:async';
import 'dart:io';

import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_engine/gilous_engine.dart';
import 'package:gilous_net/gilous_net.dart';
import 'package:gilous_server/gilous_server.dart';
import 'package:test/test.dart';

class _TestClient {
  _TestClient(this.transport) {
    _sub = transport.messages.listen((msg) {
      inbox.add(msg);
      if (msg.type == MessageType.snapshot) {
        lastSnapshot = MatchSnapshot.fromJson(
          Map<String, dynamic>.from(msg.payload['snapshot'] as Map),
        );
        if (msg.payload['sessionToken'] != null) {
          sessionToken = msg.payload['sessionToken'] as String;
        }
        if (msg.playerId != null) {
          playerId = msg.playerId;
        }
      }
      _notifyWaiters();
    });
  }

  final WsGameTransport transport;
  late final StreamSubscription<ProtocolMessage> _sub;
  final List<ProtocolMessage> inbox = <ProtocolMessage>[];
  final List<Completer<void>> _waiters = <Completer<void>>[];

  MatchSnapshot? lastSnapshot;
  String? playerId;
  String? sessionToken;
  int _seq = 1;

  void _notifyWaiters() {
    for (final w in List<Completer<void>>.from(_waiters)) {
      if (!w.isCompleted) w.complete();
    }
    _waiters.clear();
  }

  Future<void> waitUntil(bool Function() predicate) async {
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    while (!predicate()) {
      if (DateTime.now().isAfter(deadline)) {
        throw TimeoutException('Condition non atteinte dans _TestClient');
      }
      final c = Completer<void>();
      _waiters.add(c);
      await c.future.timeout(const Duration(seconds: 5));
    }
  }

  Future<void> send(
    MessageType type, {
    String matchId = '',
    Map<String, dynamic> payload = const <String, dynamic>{},
  }) {
    return transport.send(
      ProtocolMessage(
        type: type,
        matchId: matchId,
        seq: _seq++,
        playerId: playerId,
        payload: payload,
      ),
    );
  }

  Future<void> dispose() async {
    await _sub.cancel();
    await transport.close();
  }
}

void main() {
  group('Phase 4 - Integration serveur Internet (2 clients simules)', () {
    late FrenchDictionary dict;
    late GilousServer server;
    late int port;

    setUp(() async {
      dict = FrenchDictionary.fromData(
        wordsWithDisplay: const <String, String>{
          'CHAT': 'chat',
          'CHATS': 'chats',
          'MAISON': 'maison',
          'MAT': 'mat',
        },
        tiebreakWords: const <String>['MAISON'],
      );
      server = GilousServer(
        dictionary: dict,
        tickInterval: const Duration(milliseconds: 100),
      );
      port = await server.start(address: InternetAddress.loopbackIPv4, port: 0);
    });

    tearDown(() async {
      await server.stop();
    });

    test('partie complete + coupure + reconnexion avec instantane complet',
        () async {
      final wsUri = Uri.parse('ws://127.0.0.1:$port/ws');
      final c1 = _TestClient(WsGameTransport(wsUri));
      final c2 = _TestClient(WsGameTransport(wsUri));
      addTearDown(c1.dispose);
      addTearDown(c2.dispose);

      await c1.transport.connect();
      await c2.transport.connect();

      // 1. Creation de salle par c1.
      await c1.send(
        MessageType.join,
        payload: const <String, dynamic>{
          'action': 'create',
          'pseudo': 'Alice',
          'avatarId': 2,
          'totalRounds': 1,
        },
      );
      await c1.waitUntil(() => c1.lastSnapshot != null);
      final roomCode = c1.lastSnapshot!.matchId;
      expect(RoomCodeGenerator.isValid(roomCode), isTrue);

      // 2. c2 rejoint la salle -> partie demarre automatiquement.
      await c2.send(
        MessageType.join,
        matchId: roomCode,
        payload: const <String, dynamic>{
          'pseudo': 'Bob',
          'avatarId': 5,
        },
      );
      await c1.waitUntil(() => c1.lastSnapshot?.status == MatchStatus.playing);
      await c2.waitUntil(() => c2.lastSnapshot?.status == MatchStatus.playing);

      // 3. Ping / pong (battement de coeur 5s).
      await c1.send(MessageType.ping, matchId: roomCode);
      await c1.waitUntil(
        () => c1.inbox.any(
          (m) => m.type == MessageType.event && m.payload['event'] == 'pong',
        ),
      );

      // 4. Constitution des 9 lettres avec une coupure reseau de c2 en cours de manche !
      const letters = <String>['C', 'H', 'A', 'T', 'S', 'M', 'E', 'L', 'O'];
      var reconnectedClient2 = c2;
      _TestClient clientById(String pid) =>
          c1.playerId == pid ? c1 : reconnectedClient2;
      for (var i = 0; i < letters.length; i++) {
        if (i == 4) {
          // Simule une coupure reseau de c2 puis reconnexion avec token.
          final savedPid = reconnectedClient2.playerId!;
          final savedToken = reconnectedClient2.sessionToken!;
          await reconnectedClient2.dispose();

          // c1 recoit la notification de deconnexion.
          await c1.waitUntil(
            () => c1.inbox.any(
              (m) =>
                  m.type == MessageType.event &&
                  m.payload['event'] == 'player_disconnected',
            ),
          );

          reconnectedClient2 = _TestClient(WsGameTransport(wsUri));
          addTearDown(reconnectedClient2.dispose);
          reconnectedClient2.playerId = savedPid;
          await reconnectedClient2.transport.connect();
          await reconnectedClient2.send(
            MessageType.join,
            matchId: roomCode,
            payload: <String, dynamic>{
              'pseudo': 'Bob',
              'sessionToken': savedToken,
            },
          );
          await reconnectedClient2.waitUntil(
            () => reconnectedClient2.lastSnapshot?.currentRound?.picks.length == 4,
          );
        }

        final round = c1.lastSnapshot!.currentRound!;
        final announcer = clientById(round.currentAnnouncerId!);
        final chooser = clientById(round.currentChooserId!);
        final letter = letters[i];
        final cat = RulesConfig.isVowel(letter)
            ? LetterCategory.vowel
            : LetterCategory.consonant;

        await announcer.send(
          MessageType.announce,
          matchId: roomCode,
          payload: <String, dynamic>{'category': cat.name},
        );
        await chooser.waitUntil(
          () => chooser.lastSnapshot?.currentRound?.phase == RoundPhase.picking,
        );
        await chooser.send(
          MessageType.pick,
          matchId: roomCode,
          payload: <String, dynamic>{'letter': letter},
        );
        await c1.waitUntil(
          () =>
              (c1.lastSnapshot?.currentRound?.picks.length ?? 0) == i + 1,
        );
        await reconnectedClient2.waitUntil(
          () =>
              (reconnectedClient2.lastSnapshot?.currentRound?.picks.length ?? 0) ==
              i + 1,
        );
      }

      // 5. Recherche : c1 soumet CHATS (5 pts), c2 ne doit pas voir le mot de c1 !
      await c1.send(
        MessageType.submit,
        matchId: roomCode,
        payload: const <String, dynamic>{'word': 'CHATS'},
      );
      await reconnectedClient2.waitUntil(
        () =>
            reconnectedClient2
                .lastSnapshot
                ?.currentRound
                ?.submissionsByPlayer
                .containsKey(c1.playerId) ??
            false,
      );
      final maskedSub = reconnectedClient2
          .lastSnapshot!
          .currentRound!
          .submissionsByPlayer[c1.playerId]!;
      expect(maskedSub.rawWord, isEmpty);

      // c2 soumet un mot invalide (revalide cote serveur -> 0 pt).
      await reconnectedClient2.send(
        MessageType.submit,
        matchId: roomCode,
        payload: const <String, dynamic>{'word': 'ZZZZZ'},
      );
      await c1.waitUntil(
        () =>
            c1.lastSnapshot?.currentRound?.phase == RoundPhase.roundSummary,
      );

      // 6. Les deux clients envoient ready -> fin de match !
      await c1.send(MessageType.ready, matchId: roomCode);
      await reconnectedClient2.send(MessageType.ready, matchId: roomCode);

      await c1.waitUntil(() => c1.lastSnapshot?.status == MatchStatus.finished);
      await reconnectedClient2.waitUntil(
        () => reconnectedClient2.lastSnapshot?.status == MatchStatus.finished,
      );

      expect(c1.lastSnapshot!.winnerId, c1.playerId);
      expect(c1.lastSnapshot!.totalScores[c1.playerId], 5);
      expect(c1.lastSnapshot!.totalScores[reconnectedClient2.playerId], 0);
    });

    test('coupure 30 s (horloge controlee) + reconnexion avec instantane complet',
        () async {
      var fakeNow = DateTime.now().toUtc();
      final clockServer = GilousServer(
        dictionary: dict,
        tickInterval: const Duration(milliseconds: 100),
        nowProvider: () => fakeNow,
      );
      final clockPort = await clockServer.start(
        address: InternetAddress.loopbackIPv4,
        port: 0,
      );
      addTearDown(clockServer.stop);
      final wsUri = Uri.parse('ws://127.0.0.1:$clockPort/ws');

      final c1 = _TestClient(WsGameTransport(wsUri));
      final c2 = _TestClient(WsGameTransport(wsUri));
      addTearDown(c1.dispose);
      addTearDown(c2.dispose);
      await c1.transport.connect();
      await c2.transport.connect();

      await c1.send(
        MessageType.join,
        payload: const <String, dynamic>{
          'action': 'create',
          'pseudo': 'Alice',
          'avatarId': 2,
          'totalRounds': 1,
        },
      );
      await c1.waitUntil(() => c1.lastSnapshot != null);
      final roomCode = c1.lastSnapshot!.matchId;
      expect(RoomCodeGenerator.isValid(roomCode), isTrue);

      await c2.send(
        MessageType.join,
        matchId: roomCode,
        payload: const <String, dynamic>{
          'pseudo': 'Bob',
          'avatarId': 5,
        },
      );
      await c1.waitUntil(() => c1.lastSnapshot?.status == MatchStatus.playing);
      await c2.waitUntil(() => c2.lastSnapshot?.status == MatchStatus.playing);

      const letters = <String>['C', 'H', 'A', 'T', 'S', 'M', 'E', 'L', 'O'];
      _TestClient clientById(String pid) => c1.playerId == pid ? c1 : c2;
      for (var i = 0; i < letters.length; i++) {
        final round = c1.lastSnapshot!.currentRound!;
        final announcer = clientById(round.currentAnnouncerId!);
        final chooser = clientById(round.currentChooserId!);
        final letter = letters[i];
        final cat = RulesConfig.isVowel(letter)
            ? LetterCategory.vowel
            : LetterCategory.consonant;
        await announcer.send(
          MessageType.announce,
          matchId: roomCode,
          payload: <String, dynamic>{'category': cat.name},
        );
        await chooser.waitUntil(
          () => chooser.lastSnapshot?.currentRound?.phase == RoundPhase.picking,
        );
        await chooser.send(
          MessageType.pick,
          matchId: roomCode,
          payload: <String, dynamic>{'letter': letter},
        );
        await c1.waitUntil(
          () => (c1.lastSnapshot?.currentRound?.picks.length ?? 0) == i + 1,
        );
        await c2.waitUntil(
          () => (c2.lastSnapshot?.currentRound?.picks.length ?? 0) == i + 1,
        );
      }
      await c1.waitUntil(
        () => c1.lastSnapshot?.currentRound?.phase == RoundPhase.searching,
      );

      // Recherche : c1 soumet CHATS (5 pts), visible mais masque pour c2.
      await c1.send(
        MessageType.submit,
        matchId: roomCode,
        payload: const <String, dynamic>{'word': 'CHATS'},
      );
      await c2.waitUntil(
        () =>
            c2.lastSnapshot?.currentRound?.submissionsByPlayer
                .containsKey(c1.playerId) ??
            false,
      );

      // Coupure reseau de c2, puis avancee d'horloge de 30 s (grace A9 : 60 s).
      final savedPid = c2.playerId!;
      final savedToken = c2.sessionToken!;
      await c2.dispose();
      await c1.waitUntil(
        () => c1.inbox.any(
          (m) =>
              m.type == MessageType.event &&
              m.payload['event'] == 'player_disconnected',
        ),
      );
      fakeNow = fakeNow.add(const Duration(seconds: 30));
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(c1.lastSnapshot!.status, MatchStatus.playing);
      expect(c1.lastSnapshot!.missedRoundsByPlayer[savedPid] ?? 0, 0);

      // Reconnexion de c2 avec son jeton : instantane complet attendu.
      final c2reco = _TestClient(WsGameTransport(wsUri));
      addTearDown(c2reco.dispose);
      c2reco.playerId = savedPid;
      await c2reco.transport.connect();
      await c2reco.send(
        MessageType.join,
        matchId: roomCode,
        payload: <String, dynamic>{
          'pseudo': 'Bob',
          'sessionToken': savedToken,
        },
      );
      await c2reco.waitUntil(() => c2reco.lastSnapshot != null);
      final snap = c2reco.lastSnapshot!;
      expect(snap.matchId, roomCode);
      expect(snap.mode, MatchMode.internet);
      expect(snap.status, MatchStatus.playing);
      expect(
        snap.players.map((p) => p.pseudo),
        containsAll(<String>['Alice', 'Bob']),
      );
      expect(snap.currentRound, isNotNull);
      expect(snap.currentRound!.phase, RoundPhase.searching);
      expect(snap.currentRound!.letters, letters);
      expect(snap.totalScores[c1.playerId], 0);
      expect(snap.totalScores[savedPid], 0);
      expect(snap.missedRoundsByPlayer[savedPid] ?? 0, 0);
      final masked = snap.currentRound!.submissionsByPlayer[c1.playerId]!;
      expect(masked.rawWord, isEmpty);

      await c1.waitUntil(
        () => c1.inbox.any(
          (m) =>
              m.type == MessageType.event &&
              m.payload['event'] == 'player_reconnected',
        ),
      );

      // La partie continue normalement apres reconnexion.
      await c2reco.send(
        MessageType.submit,
        matchId: roomCode,
        payload: const <String, dynamic>{'word': 'CHAT'},
      );
      await c1.waitUntil(
        () => c1.lastSnapshot?.currentRound?.phase == RoundPhase.roundSummary,
      );
      final best = c1.lastSnapshot!.currentRound!.bestWords;
      expect(best, isNotEmpty);
      expect(best.length, lessThanOrEqualTo(5));
      expect(best.first.points, 5);
      for (var i = 1; i < best.length; i++) {
        expect(best[i - 1].points, greaterThanOrEqualTo(best[i].points));
      }

      await c1.send(MessageType.ready, matchId: roomCode);
      await c2reco.send(MessageType.ready, matchId: roomCode);
      await c1.waitUntil(() => c1.lastSnapshot?.status == MatchStatus.finished);
      await c2reco.waitUntil(
        () => c2reco.lastSnapshot?.status == MatchStatus.finished,
      );
      expect(c1.lastSnapshot!.winnerId, c1.playerId);
      expect(c1.lastSnapshot!.totalScores[c1.playerId], 5);
      expect(c1.lastSnapshot!.totalScores[savedPid], 4);
    });

    test('limitation de tentatives sur codes invalides et endpoint /health', () async {
      final httpClient = HttpClient();
      addTearDown(httpClient.close);
      final req = await httpClient.getUrl(Uri.parse('http://127.0.0.1:$port/health'));
      final res = await req.close();
      expect(res.statusCode, HttpStatus.ok);

      final c = _TestClient(WsGameTransport(Uri.parse('ws://127.0.0.1:$port/ws')));
      addTearDown(c.dispose);
      await c.transport.connect();
      for (var i = 0; i < 11; i++) {
        await c.send(
          MessageType.join,
          matchId: 'ZZZZZ$i',
          payload: const <String, dynamic>{'pseudo': 'Intrus'},
        );
      }
      await c.waitUntil(
        () => c.inbox.any(
          (m) =>
              m.type == MessageType.error &&
              (m.payload['message'] as String).contains('Trop de tentatives'),
        ),
      );
    });

    test('mode hote Wi-Fi local sert page invite web HTTP et salle locale',
        () async {
      final localServer = GilousServer(
        dictionary: dict,
        enableWebGuest: true,
      );
      final localPort = await localServer.start(
        address: InternetAddress.loopbackIPv4,
        port: 0,
      );
      addTearDown(localServer.stop);

      final code = localServer.createLocalHostRoom(totalRounds: 1);
      expect(RoomCodeGenerator.isValid(code), isTrue);

      final httpClient = HttpClient();
      addTearDown(httpClient.close);
      final req =
          await httpClient.getUrl(Uri.parse('http://127.0.0.1:$localPort/'));
      final res = await req.close();
      expect(res.statusCode, HttpStatus.ok);
      final body = await res.transform(const SystemEncoding().decoder).join();
      expect(body, contains(code));
      expect(body, contains('/ws'));

      final c = _TestClient(
        WsGameTransport(Uri.parse('ws://127.0.0.1:$localPort/ws')),
      );
      addTearDown(c.dispose);
      await c.transport.connect();
      await c.send(
        MessageType.join,
        matchId: code,
        payload: const <String, dynamic>{'pseudo': 'HoteLocal', 'avatarId': 1},
      );
      await c.waitUntil(() => c.lastSnapshot != null);
      expect(c.lastSnapshot!.mode, MatchMode.wifiLocal);
      expect(c.lastSnapshot!.matchId, code);
    });

    test(
        'departage v2 : tiebreak_start / attempt / result bout en bout (§2 bis)',
        () async {
      // Dictionnaire riche en mots de 3 lettres : le garde-fou de tirage
      // (>= 5 mots valides, A13) est satisfait en quelques tirages.
      const alphabetTest = ['A', 'E', 'I', 'L', 'O', 'S', 'T'];
      final mots = <String>{
        'CHAT',
        'CHATS',
        for (final a in alphabetTest)
          for (final b in alphabetTest)
            for (final c in alphabetTest) '$a$b$c',
      };
      final tbDict = FrenchDictionary.fromData(
        wordsWithDisplay: {for (final w in mots) w: w.toLowerCase()},
        tiebreakWords: const <String>[],
      );
      final tbServer = GilousServer(
        dictionary: tbDict,
        tickInterval: const Duration(milliseconds: 100),
      );
      final tbPort =
          await tbServer.start(address: InternetAddress.loopbackIPv4, port: 0);
      addTearDown(tbServer.stop);
      final wsUri = Uri.parse('ws://127.0.0.1:$tbPort/ws');

      final c1 = _TestClient(WsGameTransport(wsUri));
      final c2 = _TestClient(WsGameTransport(wsUri));
      addTearDown(c1.dispose);
      addTearDown(c2.dispose);
      await c1.transport.connect();
      await c2.transport.connect();

      await c1.send(
        MessageType.join,
        payload: const <String, dynamic>{
          'action': 'create',
          'pseudo': 'Alice',
          'avatarId': 2,
          'totalRounds': 1,
        },
      );
      await c1.waitUntil(() => c1.lastSnapshot != null);
      final roomCode = c1.lastSnapshot!.matchId;
      await c2.send(
        MessageType.join,
        matchId: roomCode,
        payload: const <String, dynamic>{
          'pseudo': 'Bob',
          'avatarId': 5,
        },
      );
      await c1.waitUntil(() => c1.lastSnapshot?.status == MatchStatus.playing);
      await c2.waitUntil(() => c2.lastSnapshot?.status == MatchStatus.playing);

      const letters = <String>['C', 'H', 'A', 'T', 'S', 'E', 'L', 'O', 'N'];
      _TestClient clientById(String pid) => c1.playerId == pid ? c1 : c2;
      for (var i = 0; i < letters.length; i++) {
        final round = c1.lastSnapshot!.currentRound!;
        final announcer = clientById(round.currentAnnouncerId!);
        final chooser = clientById(round.currentChooserId!);
        final letter = letters[i];
        final cat = RulesConfig.isVowel(letter)
            ? LetterCategory.vowel
            : LetterCategory.consonant;
        await announcer.send(
          MessageType.announce,
          matchId: roomCode,
          payload: <String, dynamic>{'category': cat.name},
        );
        await chooser.waitUntil(
          () => chooser.lastSnapshot?.currentRound?.phase == RoundPhase.picking,
        );
        await chooser.send(
          MessageType.pick,
          matchId: roomCode,
          payload: <String, dynamic>{'letter': letter},
        );
        await c1.waitUntil(
          () => (c1.lastSnapshot?.currentRound?.picks.length ?? 0) == i + 1,
        );
        await c2.waitUntil(
          () => (c2.lastSnapshot?.currentRound?.picks.length ?? 0) == i + 1,
        );
      }

      // Egalite 4-4 : les deux soumettent CHAT.
      await c1.send(
        MessageType.submit,
        matchId: roomCode,
        payload: const <String, dynamic>{'word': 'CHAT'},
      );
      await c2.send(
        MessageType.submit,
        matchId: roomCode,
        payload: const <String, dynamic>{'word': 'CHAT'},
      );
      await c1.waitUntil(
        () => c1.lastSnapshot?.currentRound?.phase == RoundPhase.roundSummary,
      );

      // Ready des deux -> departage v2 : tiebreak_start recu des deux cotes.
      await c1.send(MessageType.ready, matchId: roomCode);
      await c2.send(MessageType.ready, matchId: roomCode);
      await c1.waitUntil(
        () => c1.inbox.any((m) => m.type == MessageType.tiebreak_start),
      );
      await c2.waitUntil(
        () => c2.inbox.any((m) => m.type == MessageType.tiebreak_start),
      );
      final startMsg =
          c1.inbox.firstWhere((m) => m.type == MessageType.tiebreak_start);
      expect(startMsg.payload['trialNumber'], 1);
      expect((startMsg.payload['letters'] as List), hasLength(9));
      await c1.waitUntil(
        () => c1.lastSnapshot?.status == MatchStatus.tiebreak,
      );

      // Tentative invalide de c1 : verdict recu par c1 seul.
      final c2AttemptsBefore =
          c2.inbox.where((m) => m.type == MessageType.tiebreak_attempt).length;
      await c1.send(
        MessageType.submit,
        matchId: roomCode,
        payload: const <String, dynamic>{'word': 'ZZZZZ'},
      );
      await c1.waitUntil(
        () => c1.inbox.any((m) => m.type == MessageType.tiebreak_attempt),
      );
      final attemptMsg =
          c1.inbox.firstWhere((m) => m.type == MessageType.tiebreak_attempt);
      expect(attemptMsg.payload['valid'], isFalse);
      expect(
        c2.inbox.where((m) => m.type == MessageType.tiebreak_attempt).length,
        c2AttemptsBefore,
      );

      // c2 trouve un mot valide parmi les lettres de l'epreuve.
      final trialLetters = c2.lastSnapshot!.tiebreak!.currentTrial!.letters;
      final winningWord = mots.firstWhere(
        (w) => WordNormalizer.canFormWord(w, trialLetters),
      );
      await c2.send(
        MessageType.submit,
        matchId: roomCode,
        payload: <String, dynamic>{'word': winningWord},
      );
      await c2.waitUntil(
        () => c2.inbox.any((m) => m.type == MessageType.tiebreak_result),
      );
      final resultMsg =
          c2.inbox.firstWhere((m) => m.type == MessageType.tiebreak_result);
      expect(resultMsg.payload['winnerId'], c2.playerId);
      expect(resultMsg.payload['outcome'], 'winner');
      expect(resultMsg.payload['winningWord'], winningWord);

      await c1.waitUntil(() => c1.lastSnapshot?.status == MatchStatus.finished);
      await c2.waitUntil(() => c2.lastSnapshot?.status == MatchStatus.finished);
      expect(c1.lastSnapshot!.winnerId, c2.playerId);
      expect(c1.lastSnapshot!.isDraw, isFalse);
    });
  });
}
