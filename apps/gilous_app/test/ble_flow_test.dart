import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gilous_app/src/screens/online_game_screen.dart';
import 'package:gilous_app/src/screens/setup_match_screen.dart';
import 'package:gilous_app/src/services/ble_service.dart';
import 'package:gilous_app/src/state/app_state.dart';
import 'package:gilous_app/src/state/online_match_state.dart';
import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_net/gilous_net.dart';
import 'package:gilous_server/gilous_arbitrator.dart';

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
      Stream<List<DiscoveredBleHost>>.value(const <DiscoveredBleHost>[]);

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
    final hostToGuest = StreamController<Uint8List>.broadcast();
    final guestToHost = StreamController<Uint8List>.broadcast();
    final guestLink = BleGattTransport(
      mtu: 23,
      writePacket: (pkt) async => hostToGuest.add(pkt),
      incomingPackets: guestToHost.stream,
    );
    final arb = BleLocalArbitrator(
      code: 'BL3456',
      dictionary: dictionary,
      totalRounds: totalRounds,
      remoteGuestTransport: guestLink,
    );
    await arb.start();
    return BleHostSession(
      roomCode: 'BL3456',
      localTransport: arb.hostLocalTransport,
      stop: () async {
        stopped = true;
        await arb.stop();
        await hostToGuest.close();
        await guestToHost.close();
      },
    );
  }

  @override
  Future<GameTransport> connectToHost(DiscoveredBleHost device) =>
      throw UnimplementedError();

  @override
  Stream<List<DiscoveredBleHost>> scanHosts() =>
      Stream<List<DiscoveredBleHost>>.value(const <DiscoveredBleHost>[]);

  @override
  Future<void> stopHost() async => stopped = true;

  @override
  Future<void> stopScan() async {}
}

void main() {
  testWidgets('SetupMatchScreen affiche fallback Wi-Fi/Internet si BLE refuse',
      (WidgetTester tester) async {
    final dict = FrenchDictionary.fromSets(
      words: const <String>{'CHAT'},
      tiebreakWords: const <String>['MAISON'],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          dictionaryProvider.overrideWith((ref) async => dict),
          bleBridgeProvider.overrideWithValue(_UnsupportedBleBridge()),
        ],
        child: const MaterialApp(home: SetupMatchScreen(initialJoinTab: false)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('BLE'));
    await tester.pumpAndSettle();

    expect(find.textContaining('non pris en charge'), findsOneWidget);
    expect(find.byKey(const Key('btn_fallback_wifi')), findsOneWidget);
    expect(find.byKey(const Key('btn_fallback_internet')), findsOneWidget);
  });

  testWidgets('Hote BLE lance OnlineGameScreen avec code de salle GATT',
      (WidgetTester tester) async {
    final bridge = _FakeBleHostBridge();
    final dict = FrenchDictionary.fromSets(
      words: const <String>{'CHAT'},
      tiebreakWords: const <String>['MAISON'],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          dictionaryProvider.overrideWith((ref) async => dict),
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
  });
}
