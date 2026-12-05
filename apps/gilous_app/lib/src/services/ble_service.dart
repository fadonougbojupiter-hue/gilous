import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_net/gilous_net.dart';

import 'ble_service_web.dart'
    if (dart.library.io) 'ble_service_io.dart' as impl;

class DiscoveredBleHost {
  const DiscoveredBleHost({
    required this.id,
    required this.name,
    this.nativeHandle,
  });

  final String id;
  final String name;
  final Object? nativeHandle;
}

class BleHostSession {
  const BleHostSession({
    required this.roomCode,
    required this.localTransport,
    required this.stop,
  });

  final String roomCode;
  final GameTransport localTransport;
  final Future<void> Function() stop;
}

abstract class BlePlatformBridge {
  ({bool supported, String? reason}) checkHostSupport();
  ({bool supported, String? reason}) checkGuestSupport();

  Future<BleHostSession> startHost({
    required FrenchDictionary dictionary,
    required int totalRounds,
    required String hostPseudo,
  });

  Stream<List<DiscoveredBleHost>> scanHosts();
  Future<void> stopScan();
  Future<GameTransport> connectToHost(DiscoveredBleHost device);
  Future<void> stopHost();
}

BlePlatformBridge createBlePlatformBridge() => impl.createBleBridge();
