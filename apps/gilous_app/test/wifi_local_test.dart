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
      wsUri: Uri.parse('ws://192.168.1.42:8765/ws'),
      httpGuestUri: Uri.parse('http://192.168.1.42:8765/join?c=K7M2P4'),
      roomCode: 'K7M2P4',
      ipAddress: '192.168.1.42',
      port: 8765,
      alternativeIps: const <String>['192.168.43.1'],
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

class _DummyBleBridge implements BlePlatformBridge {
  @override
  ({bool supported, String? reason}) checkGuestSupport() =>
      (supported: false, reason: 'BLE desactive pour ce test.');

  @override
  ({bool supported, String? reason}) checkHostSupport() =>
      (supported: false, reason: 'BLE desactive pour ce test.');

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

void main() {
  test('Phase 11 - Filtrage IPv4 exclut 127.x, VPN, Docker, APIPA et priorise Wi-Fi',
      () {
    final res = WifiIpSelector.selectLanIpv4(const <NetworkInterfaceCandidate>[
      NetworkInterfaceCandidate(interfaceName: 'lo', address: '127.0.0.1'),
      NetworkInterfaceCandidate(
          interfaceName: 'docker0', address: '172.17.0.1'),
      NetworkInterfaceCandidate(
          interfaceName: 'vEthernet (WSL)', address: '172.24.0.1'),
      NetworkInterfaceCandidate(interfaceName: 'tun0', address: '10.8.0.1'),
      NetworkInterfaceCandidate(interfaceName: 'utun3', address: '10.9.0.2'),
      NetworkInterfaceCandidate(interfaceName: 'vmnet8', address: '192.168.56.1'),
      NetworkInterfaceCandidate(
          interfaceName: 'rmnet_data0', address: '10.120.5.3'),
      NetworkInterfaceCandidate(
          interfaceName: 'eth0', address: '192.168.0.25'),
      NetworkInterfaceCandidate(
          interfaceName: 'ap0', address: '192.168.43.1'),
      NetworkInterfaceCandidate(
          interfaceName: 'wlan0', address: '169.254.12.34'),
      NetworkInterfaceCandidate(
          interfaceName: 'wlan0', address: '192.168.1.42'),
      NetworkInterfaceCandidate(interfaceName: 'eth1', address: '8.8.8.8'),
    ]);

    expect(res.primaryIp, '192.168.1.42');
    expect(res.alternativeIps, const <String>['192.168.43.1', '192.168.0.25']);

    // Hotspot seul retenu si pas de Wi-Fi client.
    final hotspotOnly =
        WifiIpSelector.selectLanIpv4(const <NetworkInterfaceCandidate>[
      NetworkInterfaceCandidate(interfaceName: 'ap0', address: '192.168.43.1'),
      NetworkInterfaceCandidate(interfaceName: 'docker0', address: '172.17.0.1'),
    ]);
    expect(hotspotOnly.primaryIp, '192.168.43.1');

    // Aucune interface privee valide -> null (jamais 127.0.0.1).
    final none = WifiIpSelector.selectLanIpv4(const <NetworkInterfaceCandidate>[
      NetworkInterfaceCandidate(interfaceName: 'lo', address: '127.0.0.1'),
      NetworkInterfaceCandidate(interfaceName: 'tun0', address: '10.8.0.1'),
      NetworkInterfaceCandidate(interfaceName: 'eth0', address: '169.254.1.5'),
      NetworkInterfaceCandidate(interfaceName: 'eth0', address: '0.0.0.0'),
    ]);
    expect(none.primaryIp, isNull);
  });

  test('Phase 11 - QR code format /join?c=, validation et refus localhost/127.x',
      () {
    final validHost = WifiHostInfo(
      wsUri: Uri.parse('ws://192.168.1.42:8765/ws'),
      httpGuestUri: Uri.parse('http://192.168.1.42:8765/join?c=K7M2P4'),
      roomCode: 'K7M2P4',
      ipAddress: '192.168.1.42',
      port: 8765,
    );
    expect(validHost.qrPayload, 'http://192.168.1.42:8765/join?c=K7M2P4');
    expect(validHost.qrPayload.contains('localhost'), isFalse);

    final invalidHost = WifiHostInfo(
      wsUri: Uri.parse('ws://localhost:8765/ws'),
      httpGuestUri: Uri.parse('http://localhost:8765/join?c=K7M2P4'),
      roomCode: 'K7M2P4',
      ipAddress: 'localhost',
      port: 8765,
    );
    expect(() => invalidHost.qrPayload, throwsStateError);

    final invalidLoopback = WifiHostInfo(
      wsUri: Uri.parse('ws://127.0.0.1:8765/ws'),
      httpGuestUri: Uri.parse('http://127.0.0.1:8765/join?c=K7M2P4'),
      roomCode: 'K7M2P4',
      ipAddress: '127.0.0.1',
      port: 8765,
    );
    expect(() => invalidLoopback.qrPayload, throwsStateError);

    // Parse nouveau format et formats historiques, refuse localhost/127.x/0.0.0.0.
    final pNew = parseWifiQrPayload('http://192.168.1.42:8765/join?c=k7m2p4');
    expect(pNew, isNotNull);
    expect(pNew!.wsUri.toString(), 'ws://192.168.1.42:8765/ws');
    expect(pNew.roomCode, 'K7M2P4');

    final pLegacy = parseWifiQrPayload('http://192.168.1.15:9000/?join=xyz789');
    expect(pLegacy, isNotNull);
    expect(pLegacy!.wsUri.toString(), 'ws://192.168.1.15:9000/ws');
    expect(pLegacy.roomCode, 'XYZ789');

    final pCustom = parseWifiQrPayload(
      'gilous://wifi?ws=ws%3A%2F%2F192.168.1.15%3A8080%2Fws&code=ab23cd',
    );
    expect(pCustom, isNotNull);
    expect(pCustom!.wsUri.toString(), 'ws://192.168.1.15:8080/ws');
    expect(pCustom.roomCode, 'AB23CD');

    expect(parseWifiQrPayload('http://localhost:8765/join?c=K7M2P4'), isNull);
    expect(parseWifiQrPayload('http://127.0.0.1:8765/join?c=K7M2P4'), isNull);
    expect(parseWifiQrPayload('http://0.0.0.0:8765/join?c=K7M2P4'), isNull);
    expect(parseWifiQrPayload('http://8.8.8.8:8765/join?c=K7M2P4'), isNull);
    expect(parseWifiQrPayload('invalide'), isNull);

    // Saisie manuelle IP + Port + Code.
    final manualOk = validateWifiManualEntry(
      ip: '192.168.1.42',
      portText: '8765',
      roomCode: 'k7m2p4',
    );
    expect(manualOk.error, isNull);
    expect(manualOk.parsed!.wsUri.toString(), 'ws://192.168.1.42:8765/ws');
    expect(manualOk.parsed!.roomCode, 'K7M2P4');

    expect(
      validateWifiManualEntry(
        ip: 'localhost',
        portText: '8765',
        roomCode: 'K7M2P4',
      ).error,
      isNotNull,
    );
    expect(
      validateWifiManualEntry(
        ip: '127.0.0.1',
        portText: '8765',
        roomCode: 'K7M2P4',
      ).error,
      isNotNull,
    );
  });

  testWidgets('Phase 11 - Ecran Rejoindre Wi-Fi valide la saisie manuelle IP + Port',
      (WidgetTester tester) async {
    final dict = FrenchDictionary.fromData(
      wordsWithDisplay: const <String, String>{'CHAT': 'chat'},
      tiebreakWords: const <String>['MAISON'],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          dictionaryProvider.overrideWith((ref) async => dict),
          wifiBridgeProvider.overrideWithValue(_TestWifiBridge()),
          bleBridgeProvider.overrideWithValue(_DummyBleBridge()),
        ],
        child: const MaterialApp(
          home: SetupMatchScreen(initialJoinTab: true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Wi-Fi'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('input_wifi_ip')), findsOneWidget);
    expect(find.byKey(const Key('input_wifi_port')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('input_wifi_ip')), 'localhost');
    await tester.enterText(find.byKey(const Key('input_room_code')), 'K7M2P4');
    final joinBtn = find.byKey(const Key('btn_start_online_match'));
    await tester.ensureVisible(joinBtn);
    await tester.pumpAndSettle();
    await tester.tap(joinBtn);
    await tester.pump();

    expect(find.textContaining('localhost, 127.x'), findsOneWidget);
  });

  testWidgets('OnlineGameScreen affiche QR code, IP:Port et alternatives en hote Wi-Fi',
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
    expect(find.textContaining('IP : 192.168.1.42 · Port : 8765'), findsOneWidget);
    expect(find.textContaining('Autres adresses : 192.168.43.1'), findsOneWidget);
    expect(find.textContaining('http://192.168.1.42:8765/join?c=K7M2P4'),
        findsOneWidget);

    await container.read(onlineMatchProvider.notifier).leave();
    expect(bridge.stopped, isTrue);
  });
}
