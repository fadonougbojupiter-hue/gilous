import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gilous_app/src/screens/online_game_screen.dart';
import 'package:gilous_app/src/state/app_state.dart';
import 'package:gilous_app/src/state/online_match_state.dart';
import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_engine/gilous_engine.dart';
import 'package:gilous_net/gilous_net.dart';

class _LoopbackTransport implements GameTransport {
  final _inController = StreamController<ProtocolMessage>.broadcast();
  final _stateController = StreamController<TransportState>.broadcast();
  TransportState _state = TransportState.disconnected;

  @override
  TransportState get currentState => _state;

  @override
  Stream<ProtocolMessage> get messages => _inController.stream;

  @override
  Stream<TransportState> get state => _stateController.stream;

  @override
  Future<void> connect() async {
    _state = TransportState.connected;
    _stateController.add(_state);
  }

  @override
  Future<void> send(ProtocolMessage message) async {}

  void pushServerMessage(ProtocolMessage msg) {
    _inController.add(msg);
  }

  @override
  Future<void> close() async {
    _state = TransportState.disconnected;
  }
}

void main() {
  testWidgets('OnlineGameScreen affiche salle attente puis partie en cours',
      (WidgetTester tester) async {
    final transport = _LoopbackTransport();
    final dict = FrenchDictionary.fromData(
      wordsWithDisplay: const <String, String>{'CHAT': 'chat'},
      tiebreakWords: const <String>['MAISON'],
    );
    final engine = GameEngine(
      matchId: 'ABC234',
      mode: MatchMode.internet,
      totalRounds: 1,
      wordExists: dict.containsNormalized,
      pickTiebreakWord: dict.pickTiebreakWord,
      dictionary: dict,
      seed: 1,
    );
    engine.addPlayer(const Player(id: 'p1', pseudo: 'Alice'));

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          dictionaryProvider.overrideWith((ref) async => dict),
        ],
        child: const MaterialApp(home: OnlineGameScreen()),
      ),
    );

    final element = tester.element(find.byType(OnlineGameScreen));
    final container = ProviderScope.containerOf(element);

    await container.read(onlineMatchProvider.notifier).createRoom(
          serverUri: Uri.parse('ws://localhost:8080/ws'),
          pseudo: 'Alice',
          avatarId: 1,
          totalRounds: 1,
          transportFactory: (_) => transport,
        );
    await tester.pump();

    transport.pushServerMessage(
      ProtocolMessage(
        type: MessageType.snapshot,
        matchId: 'ABC234',
        seq: 1,
        playerId: 'p1',
        payload: <String, dynamic>{
          'snapshot': engine.snapshot(viewerPlayerId: 'p1').toJson(
                viewerPlayerId: 'p1',
              ),
          'sessionToken': 'tok1',
        },
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('ABC234'), findsOneWidget);
    expect(find.textContaining('attente'), findsOneWidget);

    engine.addPlayer(const Player(id: 'p2', pseudo: 'Bob'));
    engine.startMatch(DateTime.now().toUtc());
    transport.pushServerMessage(
      ProtocolMessage(
        type: MessageType.snapshot,
        matchId: 'ABC234',
        seq: 2,
        playerId: 'p1',
        payload: <String, dynamic>{
          'snapshot': engine.snapshot(viewerPlayerId: 'p1').toJson(
                viewerPlayerId: 'p1',
              ),
        },
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Manche 1/1'), findsOneWidget);

    await container.read(onlineMatchProvider.notifier).leave();
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
