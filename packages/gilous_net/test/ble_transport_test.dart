import 'dart:async';
import 'dart:typed_data';

import 'package:gilous_net/gilous_net.dart';
import 'package:test/test.dart';

void main() {
  group('Phase 6 - BleCompatibility (Section 8)', () {
    test('matrice hote et invite conforme au cahier des charges', () {
      expect(
        BleCompatibility.checkHost(isWeb: true, operatingSystem: 'web').supported,
        isFalse,
      );
      expect(
        BleCompatibility.checkHost(isWeb: false, operatingSystem: 'android')
            .supported,
        isTrue,
      );
      expect(
        BleCompatibility.checkHost(isWeb: false, operatingSystem: 'ios')
            .supported,
        isTrue,
      );
      expect(
        BleCompatibility.checkHost(isWeb: false, operatingSystem: 'macos')
            .supported,
        isTrue,
      );
      final winHost =
          BleCompatibility.checkHost(isWeb: false, operatingSystem: 'windows');
      expect(winHost.supported, isTrue);
      expect(winHost.reason, contains('expérimental'));

      expect(
        BleCompatibility.checkGuest(
          isWeb: true,
          operatingSystem: 'web',
          isSupportedWebBrowser: false,
        ).supported,
        isFalse,
      );
      expect(
        BleCompatibility.checkGuest(
          isWeb: true,
          operatingSystem: 'web',
          isSupportedWebBrowser: true,
        ).supported,
        isTrue,
      );
    });
  });

  group('Phase 6 - BleGattTransport bidirectionnel MTU 23', () {
    test('transmet un gros snapshot JSON fragmente en GATT MTU 23', () async {
      final hostToGuest = StreamController<Uint8List>.broadcast();
      final guestToHost = StreamController<Uint8List>.broadcast();
      addTearDown(hostToGuest.close);
      addTearDown(guestToHost.close);

      final hostTransport = BleGattTransport(
        mtu: 23,
        writePacket: (pkt) async => hostToGuest.add(pkt),
        incomingPackets: guestToHost.stream,
      );
      final guestTransport = BleGattTransport(
        mtu: 23,
        writePacket: (pkt) async => guestToHost.add(pkt),
        incomingPackets: hostToGuest.stream,
      );
      addTearDown(hostTransport.close);
      addTearDown(guestTransport.close);

      await hostTransport.connect();
      await guestTransport.connect();

      final guestFuture = guestTransport.messages.first;
      final bigSnapshot = ProtocolMessage(
        type: MessageType.snapshot,
        matchId: 'BLE999',
        seq: 15,
        playerId: 'p2',
        payload: <String, dynamic>{
          'letters': <String>['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I'],
          'longInfo': List<String>.filled(25, 'FRAGMENTATION').join('-'),
        },
      );

      await hostTransport.send(bigSnapshot);
      final received = await guestFuture;
      expect(received.type, MessageType.snapshot);
      expect(received.matchId, 'BLE999');
      expect(received.seq, 15);
      expect(received.payload['letters'], hasLength(9));

      final hostFuture = hostTransport.messages.first;
      await guestTransport.send(
        const ProtocolMessage(
          type: MessageType.pick,
          matchId: 'BLE999',
          seq: 16,
          playerId: 'p2',
          payload: <String, dynamic>{'letter': 'E'},
        ),
      );
      final fromGuest = await hostFuture;
      expect(fromGuest.type, MessageType.pick);
      expect(fromGuest.payload['letter'], 'E');
    });
  });
}
