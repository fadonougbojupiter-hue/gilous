import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gilous_app/src/screens/online_game_screen.dart';
import 'package:gilous_app/src/screens/setup_match_screen.dart';
import 'package:gilous_app/src/services/ble_service.dart';
import 'package:gilous_app/src/services/wifi_local_service.dart';
import 'package:gilous_app/src/state/app_state.dart';
import 'package:gilous_app/src/state/online_match_state.dart';
import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_engine/gilous_engine.dart';
import 'package:gilous_net/gilous_net.dart';

class _NoopWifiBridge implements WifiLocalPlatformBridge {
  @override
  bool get canHost => false;

  @override
  bool get supportsMdns => false;

  @override
  Stream<List<DiscoveredWifiHost>> discoverHosts() =>
      const Stream<List<DiscoveredWifiHost>>.empty();

  @override
  Future<WifiHostInfo> startHost({
    required FrenchDictionary dictionary,
    required int totalRounds,
    required String hostPseudo,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> stopDiscovery() async {}

  @override
  Future<void> stopHost() async {}
}

class _UnsupportedBleBridge implements BlePlatformBridge {
  @override
  ({bool supported, String? reason}) checkHostSupport() => (
        supported: false,
        reason: 'Hôte BLE non pris en charge sur navigateur.',
      );

  @override
  ({bool supported, String? reason}) checkGuestSupport() => (
        supported: false,
        reason: 'Web Bluetooth indisponible sur Safari.',
      );

  @override
  Future<GameTransport> connectToHost(DiscoveredBleHost device) =>
      throw UnimplementedError();

  @override
  Stream<List<DiscoveredBleHost>> scanHosts() =>
      const Stream<List<DiscoveredBleHost>>.empty();

  @override
  Future<BleHostSession> startHost({
    required FrenchDictionary dictionary,
    required int totalRounds,
    required String hostPseudo,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> stopHost() async {}

  @override
  Future<void> stopScan() async {}
}

class _FakeBleTransport implements GameTransport {
  _FakeBleTransport({
    required this.roomCode,
    required this.dictionary,
    required this.totalRounds,
  });

  final String roomCode;
  final FrenchDictionary dictionary;
  final int totalRounds;

  final _msgs = StreamController<ProtocolMessage>.broadcast();
  final _states = StreamController<TransportState>.broadcast();
  TransportState _current = TransportState.disconnected;

  @override
  TransportState get currentState => _current;

  @override
  Stream<ProtocolMessage> get messages => _msgs.stream;

  @override
  Stream<TransportState> get state => _states.stream;

  @override
  Future<void> connect() async {
    _current = TransportState.connected;
    _states.add(_current);
  }

    @override
  Future<void> send(ProtocolMessage message) async {
    if (message.type == MessageType.join) {
      final engine = GameEngine(
        matchId: roomCode,
        mode: MatchMode.bluetooth,
        totalRounds: totalRounds,
        wordExists: dictionary.containsNormalized,
        pickTiebreakWord: dictionary.pickTiebreakWord,
        dictionary: dictionary,
        seed: 1,
      );
      engine.addPlayer(
        Player(
          id: 'p1',
          pseudo: message.payload['pseudo'] as String? ?? 'HoteBLE',
          avatarId: (message.payload['avatarId'] as num?)?.toInt() ?? 1,
        ),
      );
      _msgs.add(
        ProtocolMessage(
          type: MessageType.snapshot,
          matchId: roomCode,
          seq: 1,
          playerId: 'p1',
          payload: <String, dynamic>{
            'snapshot': engine.snapshot(viewerPlayerId: 'p1').toJson(
                  viewerPlayerId: 'p1',
                ),
          },
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    _current = TransportState.disconnected;
  }
}

class _FakeBleHostBridge implements BlePlatformBridge {
  bool stopped = false;

  @override
  ({bool supported, String? reason}) checkHostSupport() =>
      (supported: true, reason: null);

  @override
  ({bool supported, String? reason}) checkGuestSupport() =>
      (supported: true, reason: null);

  @override
  Future<BleHostSession> startHost({
    required FrenchDictionary dictionary,
    required int totalRounds,
    required String hostPseudo,
  }) async {
    final transport = _FakeBleTransport(
      roomCode: 'BL3456',
      dictionary: dictionary,
      totalRounds: totalRounds,
    );
    return BleHostSession(
      roomCode: 'BL3456',
      localTransport: transport,
      stop: () async {
        stopped = true;
      },
    );
  }

  @override
  Future<GameTransport> connectToHost(DiscoveredBleHost device) =>
      throw UnimplementedError();

  @override
  Stream<List<DiscoveredBleHost>> scanHosts() =>
      const Stream<List<DiscoveredBleHost>>.empty();

  @override
  Future<void> stopHost() async => stopped = true;

  @override
  Future<void> stopScan() async {}
}

void main() {
  testWidgets(
    'SetupMatchScreen affiche fallback Wi-Fi/Internet si BLE refuse',
    (WidgetTester tester) async {
      final dict = FrenchDictionary.fromData(
        wordsWithDisplay: const <String, String>{'CHAT': 'chat'},
        tiebreakWords: const <String>['MAISON'],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            dictionaryProvider.overrideWith((ref) async => dict),
            wifiBridgeProvider.overrideWithValue(_NoopWifiBridge()),
            bleBridgeProvider.overrideWithValue(_UnsupportedBleBridge()),
          ],
          child: const MaterialApp(
            home: SetupMatchScreen(initialJoinTab: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('BLE'));
      await tester.pumpAndSettle();

      expect(find.textContaining('non pris en charge'), findsOneWidget);
      expect(find.byKey(const Key('btn_fallback_wifi')), findsOneWidget);
      expect(find.byKey(const Key('btn_fallback_internet')), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
    },
    timeout: const Timeout(Duration(seconds: 20)),
  );

  testWidgets(
    'Hote BLE lance OnlineGameScreen avec code de salle GATT',
    (WidgetTester tester) async {
      final bridge = _FakeBleHostBridge();
      final dict = FrenchDictionary.fromData(
        wordsWithDisplay: const <String, String>{'CHAT': 'chat'},
        tiebreakWords: const <String>['MAISON'],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: <Override>[
            dictionaryProvider.overrideWith((ref) async => dict),
            wifiBridgeProvider.overrideWithValue(_NoopWifiBridge()),
            bleBridgeProvider.overrideWithValue(bridge),
          ],
          child: const MaterialApp(home: OnlineGameScreen()),
        ),
      );

      final el = tester.element(find.byType(OnlineGameScreen));
      final container = ProviderScope.containerOf(el);
      await container.read(onlineMatchProvider.notifier).hostBleMatch(
            dictionary: dict,
            pseudo: 'HoteBLE',
            avatarId: 1,
            totalRounds: 1,
          );
      await tester.pump();
      await tester.pump();

      expect(find.text('Hôte Bluetooth LE actif'), findsOneWidget);
      expect(find.text('BL3456'), findsOneWidget);

      await container.read(onlineMatchProvider.notifier).leave();
      expect(bridge.stopped, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
    },
    timeout: const Timeout(Duration(seconds: 20)),
  );
}
