import 'dart:async';
import 'dart:io';

import 'package:ble_peripheral/ble_peripheral.dart' as bp;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_net/gilous_net.dart';
import 'package:gilous_server/gilous_arbitrator.dart';

import 'ble_service.dart';

class _IoBleBridge implements BlePlatformBridge {
  BleLocalArbitrator? _arbitrator;
  StreamController<Uint8List>? _rxCtrl;
  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamController<List<DiscoveredBleHost>>? _hostsCtrl;
  String? _connectedGuestDeviceId;
  int _hostMtu = 23;

  @override
  ({bool supported, String? reason}) checkHostSupport() =>
      BleCompatibility.checkHost(
        isWeb: kIsWeb,
        operatingSystem: Platform.operatingSystem,
      );

  @override
  ({bool supported, String? reason}) checkGuestSupport() =>
      BleCompatibility.checkGuest(
        isWeb: kIsWeb,
        operatingSystem: Platform.operatingSystem,
        isSupportedWebBrowser: false,
      );

  @override
  Future<BleHostSession> startHost({
    required FrenchDictionary dictionary,
    required int totalRounds,
    required String hostPseudo,
  }) async {
    await stopHost();

    // ble_peripheral exige initialize() AVANT tout autre appel : sans cela,
    // isSupported() retourne toujours false sur Android (adaptateur non
    // initialise cote natif) et l'hote Bluetooth semble non supporte.
    try {
      await bp.BlePeripheral.initialize();
    } on PlatformException catch (e) {
      throw UnsupportedError(
        'Bluetooth LE indisponible sur cet appareil (${e.message ?? e.code}). Utilisez le Wi-Fi local ou Internet.',
      );
    }
    // ignore: deprecated_member_use
    await bp.BlePeripheral.askBlePermission();
    final bool supported;
    try {
      supported = await bp.BlePeripheral.isSupported();
    } on PlatformException catch (e) {
      throw UnsupportedError(
        'Le mode hôte Bluetooth LE n\'est pas pris en charge sur cet appareil (${e.message ?? e.code}). Utilisez le Wi-Fi local ou Internet.',
      );
    }
    if (!supported) {
      throw UnsupportedError(
        'Le mode hôte Bluetooth LE n\'est pas pris en charge sur cet appareil. Utilisez le Wi-Fi local ou Internet.',
      );
    }
    final rxCtrl = StreamController<Uint8List>.broadcast();
    _rxCtrl = rxCtrl;
    _hostMtu = 23;
    _connectedGuestDeviceId = null;

    bp.BlePeripheral.setMtuChangeCallback((_, mtu) {
      if (mtu >= 23) _hostMtu = mtu;
    });
    bp.BlePeripheral.setConnectionStateChangeCallback((deviceId, connected) {
      if (connected) {
        _connectedGuestDeviceId = deviceId;
      } else if (_connectedGuestDeviceId == deviceId) {
        _connectedGuestDeviceId = null;
      }
    });
    bp.BlePeripheral.setCharacteristicSubscriptionChangeCallback(
      (deviceId, charId, isSubscribed, _) {
        if (isSubscribed) {
          _connectedGuestDeviceId = deviceId;
        }
      },
    );
    bp.BlePeripheral.setWriteRequestCallback((deviceId, charId, offset, value) {
      _connectedGuestDeviceId ??= deviceId;
      if (charId.toLowerCase() == gilousBleRxCharUuid && value != null) {
        if (!rxCtrl.isClosed) {
          rxCtrl.add(Uint8List.fromList(value));
        }
      }
      return bp.WriteRequestResult(status: 0);
    });

    await bp.BlePeripheral.clearServices();
    await bp.BlePeripheral.addService(
      bp.BleService(
        uuid: gilousBleServiceUuid,
        primary: true,
        characteristics: <bp.BleCharacteristic>[
          bp.BleCharacteristic(
            uuid: gilousBleRxCharUuid,
            properties: <int>[
              bp.CharacteristicProperties.write.index,
              bp.CharacteristicProperties.writeWithoutResponse.index,
            ],
            permissions: <int>[bp.AttributePermissions.writeable.index],
          ),
          bp.BleCharacteristic(
            uuid: gilousBleTxCharUuid,
            properties: <int>[
              bp.CharacteristicProperties.notify.index,
              bp.CharacteristicProperties.read.index,
            ],
            permissions: <int>[bp.AttributePermissions.readable.index],
          ),
        ],
      ),
    );

    final code = RoomCodeGenerator.generate();
    await bp.BlePeripheral.startAdvertising(
      services: <String>[gilousBleServiceUuid],
      localName: 'GILOUS-$code',
    );

    late BleGattTransport guestLink;
    guestLink = BleGattTransport(
      mtu: _hostMtu,
      writePacket: (pkt) async {
        guestLink.mtu = _hostMtu;
        await bp.BlePeripheral.updateCharacteristic(
          characteristicId: gilousBleTxCharUuid,
          value: pkt,
          deviceId: _connectedGuestDeviceId,
        );
      },
      incomingPackets: rxCtrl.stream,
    );

    final arbitrator = BleLocalArbitrator(
      code: code,
      dictionary: dictionary,
      totalRounds: totalRounds,
      remoteGuestTransport: guestLink,
    );
    _arbitrator = arbitrator;
    await arbitrator.start();

    return BleHostSession(
      roomCode: code,
      localTransport: arbitrator.hostLocalTransport,
      stop: stopHost,
    );
  }

  @override
  Future<void> stopHost() async {
    await _arbitrator?.stop();
    _arbitrator = null;
    try {
      await bp.BlePeripheral.stopAdvertising();
      await bp.BlePeripheral.clearServices();
    } catch (_) {}
    await _rxCtrl?.close();
    _rxCtrl = null;
    _connectedGuestDeviceId = null;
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
                'Bluetooth LE indisponible sur cet appareil. Utilisez le Wi-Fi local ou Internet.',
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
                        : (r.advertisementData.advName.isNotEmpty
                            ? r.advertisementData.advName
                            : 'Partie GILOUS'),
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
      timeout: const Duration(seconds: 12),
    );
    var mtu = 23;
    if (Platform.isAndroid) {
      try {
        mtu = await btDevice.requestMtu(185);
      } catch (_) {}
    }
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
      mtu: mtu,
      writePacket: (pkt) => rxChar.write(pkt, withoutResponse: false),
      incomingPackets: txChar.onValueReceived.map(Uint8List.fromList),
      onClose: () => btDevice.disconnect(),
    );
  }
}

BlePlatformBridge createBleBridge() => _IoBleBridge();
