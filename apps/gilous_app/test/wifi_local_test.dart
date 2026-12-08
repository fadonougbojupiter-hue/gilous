import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gilous_app/src/screens/online_game_screen.dart';
import 'package:gilous_app/src/services/wifi_local_service.dart';
import 'package:gilous_app/src/state/app_state.dart';
import 'package:gilous_app/src/state/online_match_state.dart';
import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_net/gilous_net.dart';
import 'package:qr_flutter/qr_flutter.dart';

class _NoopTransport implements GameTransport {
  final _msgs = StreamController<ProtocolMessage>.broadcast();
  final _states = StreamController<TransportState>.broadcast();
  TransportState _cur = TransportState.disconnected;

  @override
  TransportState get currentState => _cur;

  @override
  Stream<ProtocolMessage> get messages => _msgs.stream;

  @override
  Stream<TransportState> get state => _states.stream;

  @override
  Future<void> connect() async {
    _cur = TransportState.connected;
    _states.add(_cur);
  }

  @override
  Future<void> send(ProtocolMessage message) async {}

  @override
  Future<void> close() async {
    _cur = TransportState.disconnected;
  }
}

class _TestWifiBridge implements WifiLocalPlatformBridge {
  bool stopped = false;

  @override
  bool get canHost => true;

  @override
  bool get supportsMdns => false;

  @override
  Future<WifiHostInfo> startHost({
    required FrenchDictionary dictionary,
    required int totalRounds,
    required String hostPseudo,
  }) async {
    return WifiHostInfo(
      wsUri: Uri.parse('ws://192.168.1.42:9123/ws'),
      httpGuestUri: Uri.parse('http://192.168.1.42:9123/?join=K7M2P4'),
      roomCode: 'K7M2P4',
      ipAddress: '192.168.1.42',
      port: 9123,
    );
  }

  @override
  Future<void> stopHost() async {
    stopped = true;
  }

  @override
  Stream<List<DiscoveredWifiHost>> discoverHosts() =>
      Stream<List<DiscoveredWifiHost>>.value(const <DiscoveredWifiHost>[]);

  @override
  Future<void> stopDiscovery() async {}
}

void main() {
  test('parseWifiQrPayload reconnait liens gilous:// et http://', () {
    final p1 = parseWifiQrPayload(
      'gilous://wifi?ws=ws%3A%2F%2F192.168.1.15%3A8080%2Fws&code=ab23cd',
    );
    expect(p1, isNotNull);
    expect(p1!.wsUri.toString(), 'ws://192.168.1.15:8080/ws');
    expect(p1.roomCode, 'AB23CD');

    final p2 = parseWifiQrPayload('http://192.168.1.15:9000/?join=xyz789');
    expect(p2, isNotNull);
    expect(p2!.wsUri.toString(), 'ws://192.168.1.15:9000/ws');
    expect(p2.roomCode, 'XYZ789');

    expect(parseWifiQrPayload('invalide'), isNull);
  });

  testWidgets('OnlineGameScreen affiche QR code et lien invite en hote Wi-Fi',
      (WidgetTester tester) async {
    final bridge = _TestWifiBridge();
    final dict = FrenchDictionary.fromData(
      wordsWithDisplay: const <String, String>{'CHAT': 'chat'},
      tiebreakWords: const <String>['MAISON'],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          dictionaryProvider.overrideWith((ref) async => dict),
          wifiBridgeProvider.overrideWithValue(bridge),
        ],
        child: const MaterialApp(home: OnlineGameScreen()),
      ),
    );

    final el = tester.element(find.byType(OnlineGameScreen));
    final container = ProviderScope.containerOf(el);

    await container.read(onlineMatchProvider.notifier).hostWifiMatch(
          dictionary: dict,
          pseudo: 'Hote',
          avatarId: 1,
          totalRounds: 1,
          transportFactory: (_) => _NoopTransport(),
        );
    await tester.pump();
    await tester.pump();

    expect(find.text('Hôte Wi-Fi local actif'), findsOneWidget);
    expect(find.text('K7M2P4'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.textContaining('http://192.168.1.42:9123/?join=K7M2P4'),
        findsOneWidget);

    await container.read(onlineMatchProvider.notifier).leave();
    expect(bridge.stopped, isTrue);
  });
}
