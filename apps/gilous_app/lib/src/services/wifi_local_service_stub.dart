import 'package:gilous_dict/gilous_dict.dart';

import 'wifi_local_service.dart';

class _WebWifiBridge implements WifiLocalPlatformBridge {
  @override
  bool get canHost => false;

  @override
  bool get supportsMdns => false;

  @override
  Future<WifiHostInfo> startHost({
    required FrenchDictionary dictionary,
    required int totalRounds,
    required String hostPseudo,
  }) {
    throw UnsupportedError(
      'Un navigateur web ne peut pas héberger une partie Wi-Fi locale. '
      'Rejoignez un hôte local ou jouez via Internet.',
    );
  }

  @override
  Future<void> stopHost() async {}

  @override
  Stream<List<DiscoveredWifiHost>> discoverHosts() =>
      Stream<List<DiscoveredWifiHost>>.value(const <DiscoveredWifiHost>[]);

  @override
  Future<void> stopDiscovery() async {}
}

WifiLocalPlatformBridge createPlatformBridge() => _WebWifiBridge();
