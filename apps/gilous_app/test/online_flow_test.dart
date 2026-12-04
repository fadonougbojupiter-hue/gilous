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
    debugPrint('STEP 1');
    final transport = _LoopbackTransport();
    final dict = FrenchDictionary.fromSets(
      words: const <String>{'CHAT'},
      tiebreakWords: const <String>['MAISON'],
    );
    final engine = GameEngine(
      matchId: 'ABC234',
      mode: MatchMode.internet,
      totalRounds: 1,
      wordExists: dict.containsNormalized,
      pickTiebreakWord: dict.pickTiebreakWord,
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
    debugPrint('STEP 2');

    final element = tester.element(find.byType(OnlineGameScreen));
    final container = ProviderScope.containerOf(element);

    await container.read(onlineMatchProvider.notifier).createRoom(
          serverUri: Uri.parse('ws://localhost:8080/ws'),
          pseudo: 'Alice',
          avatarId: 1,
          totalRounds: 1,
          transportFactory: (_) => transport,
        );
    debugPrint('STEP 3');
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
    debugPrint('STEP 4');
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
    debugPrint('STEP 5');
    expect(find.text('Manche 1/1'), findsOneWidget);

    debugPrint('STEP 6');
    await container.read(onlineMatchProvider.notifier).leave();
    debugPrint('STEP 7');
    await tester.pumpWidget(const SizedBox.shrink());
    debugPrint('STEP 8');
  }, timeout: const Timeout(Duration(seconds: 15)));
}
