import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_net/gilous_net.dart';

import 'ble_service.dart';

class _WebBleBridge implements BlePlatformBridge {
  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamController<List<DiscoveredBleHost>>? _hostsCtrl;

  @override
  ({bool supported, String? reason}) checkHostSupport() =>
      BleCompatibility.checkHost(isWeb: true, operatingSystem: 'web');

  @override
  ({bool supported, String? reason}) checkGuestSupport() {
    // Sur Flutter Web, Safari et iOS Web n'exposent pas navigator.bluetooth ;
    // flutter_blue_plus_web verifie la disponibilite a l'execution.
    final isIosWeb = defaultTargetPlatform == TargetPlatform.iOS;
    return BleCompatibility.checkGuest(
      isWeb: true,
      operatingSystem: 'web',
      isSupportedWebBrowser: !isIosWeb,
    );
  }

  @override
  Future<BleHostSession> startHost({
    required FrenchDictionary dictionary,
    required int totalRounds,
    required String hostPseudo,
  }) {
    throw UnsupportedError(
      checkHostSupport().reason ??
          'Un navigateur ne peut pas héberger en Bluetooth LE.',
    );
  }

  @override
  Stream<List<DiscoveredBleHost>> scanHosts() {
    _hostsCtrl?.close();
    final ctrl = StreamController<List<DiscoveredBleHost>>.broadcast();
    _hostsCtrl = ctrl;

    () async {
      try {
        final supported = await FlutterBluePlus.isSupported;
        if (!supported) {
          if (!ctrl.isClosed) {
            ctrl.addError(
              UnsupportedError(
                'Web Bluetooth indisponible dans ce navigateur (utilisez Chrome ou Edge, sinon Wi-Fi local / Internet).',
              ),
            );
          }
          return;
        }
        _scanSub = FlutterBluePlus.scanResults.listen((results) {
          if (ctrl.isClosed) return;
          ctrl.add(
            results
                .map(
                  (r) => DiscoveredBleHost(
                    id: r.device.remoteId.str,
                    name: r.device.platformName.isNotEmpty
                        ? r.device.platformName
                        : 'Hôte GILOUS',
                    nativeHandle: r.device,
                  ),
                )
                .toList(growable: false),
          );
        });
        await FlutterBluePlus.startScan(
          withServices: <Guid>[Guid(gilousBleServiceUuid)],
          timeout: const Duration(seconds: 15),
        );
      } catch (e) {
        if (!ctrl.isClosed) ctrl.addError(e);
      }
    }();

    return ctrl.stream;
  }

  @override
  Future<void> stopScan() async {
    await _scanSub?.cancel();
    _scanSub = null;
    try {
      await FlutterBluePlus.stopScan();
    } catch (_) {}
    await _hostsCtrl?.close();
    _hostsCtrl = null;
  }

  @override
  Future<GameTransport> connectToHost(DiscoveredBleHost device) async {
    final btDevice = device.nativeHandle as BluetoothDevice;
    await btDevice.connect(
      license: License.nonprofit,
      timeout: const Duration(seconds: 10),
    );
    final services = await btDevice.discoverServices();
    final service = services.firstWhere(
      (s) => s.uuid.str.toLowerCase() == gilousBleServiceUuid,
    );
    final rxChar = service.characteristics.firstWhere(
      (c) => c.uuid.str.toLowerCase() == gilousBleRxCharUuid,
    );
    final txChar = service.characteristics.firstWhere(
      (c) => c.uuid.str.toLowerCase() == gilousBleTxCharUuid,
    );
    await txChar.setNotifyValue(true);

    return BleGattTransport(
      mtu: 23,
      writePacket: (pkt) => rxChar.write(pkt, withoutResponse: false),
      incomingPackets: txChar.onValueReceived.map(Uint8List.fromList),
      onClose: () => btDevice.disconnect(),
    );
  }

  @override
  Future<void> stopHost() async {}
}

BlePlatformBridge createBleBridge() => _WebBleBridge();
