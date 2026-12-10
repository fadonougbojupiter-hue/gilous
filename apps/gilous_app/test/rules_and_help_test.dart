import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gilous_app/main.dart';
import 'package:gilous_app/src/screens/rules_screen.dart';
import 'package:gilous_app/src/screens/setup_match_screen.dart';
import 'package:gilous_app/src/services/ble_service.dart';
import 'package:gilous_app/src/services/wifi_local_service.dart';
import 'package:gilous_app/src/state/app_state.dart';
import 'package:gilous_app/src/state/online_match_state.dart';
import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_net/gilous_net.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestWifiBridge implements WifiLocalPlatformBridge {
  @override
  bool get canHost => true;

  @override
  bool get supportsMdns => true;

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

class _TestBleBridge implements BlePlatformBridge {
  @override
  ({bool supported, String? reason}) checkGuestSupport() =>
      (supported: true, reason: null);

  @override
  ({bool supported, String? reason}) checkHostSupport() =>
      (supported: true, reason: null);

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
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  FrenchDictionary makeDict() => FrenchDictionary.fromData(
        wordsWithDisplay: const <String, String>{'CHAT': 'chat'},
        tiebreakWords: const <String>['MAISON'],
      );

  testWidgets('Ecran Regles du jeu s ouvre depuis l accueil sans erreur',
      (WidgetTester tester) async {
    final dict = makeDict();

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          dictionaryProvider.overrideWith((ref) async => dict),
        ],
        child: const GilousApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('btn_rules')));
    await tester.pumpAndSettle();

    expect(find.byType(RulesScreen), findsOneWidget);
    expect(find.text('Règles du jeu'), findsOneWidget);
    expect(find.textContaining('Constitution des 9 lettres'), findsOneWidget);
    expect(find.textContaining('Recherche du mot (3 minutes)'), findsOneWidget);
    expect(find.textContaining('Calcul des points'), findsOneWidget);
    expect(find.textContaining('Égalité, départage'), findsOneWidget);
  });

  testWidgets('Aide Wi-Fi et Bluetooth visible sur Creer et Rejoindre + modale info',
      (WidgetTester tester) async {
    final dict = makeDict();

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          dictionaryProvider.overrideWith((ref) async => dict),
          wifiBridgeProvider.overrideWithValue(_TestWifiBridge()),
          bleBridgeProvider.overrideWithValue(_TestBleBridge()),
        ],
        child: const MaterialApp(
          home: SetupMatchScreen(initialJoinTab: false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Onglet Wi-Fi local (Creer)
    await tester.tap(find.text('Wi-Fi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('même réseau Wi-Fi'), findsOneWidget);
    expect(find.textContaining('Sur iOS, le réseau local'), findsOneWidget);

    // Onglet Bluetooth (Creer)
    await tester.tap(find.text('BLE'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Activez le Bluetooth sur les deux appareils'),
        findsOneWidget);

    // Modale d'aide via icone (?)
    await tester.tap(find.byKey(const Key('btn_connection_help')));
    await tester.pumpAndSettle();
    expect(find.text('Aide à la connexion'), findsOneWidget);
    await tester.tap(find.text('Compris'));
    await tester.pumpAndSettle();

    // Ecran Rejoindre (Wi-Fi + Bluetooth)
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          dictionaryProvider.overrideWith((ref) async => dict),
          wifiBridgeProvider.overrideWithValue(_TestWifiBridge()),
          bleBridgeProvider.overrideWithValue(_TestBleBridge()),
        ],
        child: const MaterialApp(
          home: SetupMatchScreen(initialJoinTab: true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Wi-Fi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('même réseau Wi-Fi'), findsOneWidget);

    await tester.tap(find.text('Bluetooth'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Activez le Bluetooth sur les deux appareils'),
        findsOneWidget);
  });
}
