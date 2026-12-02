import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:gilous_net/gilous_net_io.dart';
import 'package:test/test.dart';

void main() {
  group('Phase 0 - Protocole & codes de salle', () {
    test('RoomCodeGenerator evite O, 0, I, 1 et produit 6 caracteres', () {
      for (var i = 0; i < 200; i++) {
        final code = RoomCodeGenerator.generate();
        expect(code.length, 6);
        expect(RoomCodeGenerator.isValid(code), isTrue);
        expect(code.contains('O'), isFalse);
        expect(code.contains('0'), isFalse);
        expect(code.contains('I'), isFalse);
        expect(code.contains('1'), isFalse);
      }
      expect(RoomCodeGenerator.isValid('ABCDE'), isFalse);
      expect(RoomCodeGenerator.isValid('ABCDO1'), isFalse);
    });

    test('ProtocolMessage serialise et deserialise tous les types', () {
      for (final type in MessageType.values) {
        final msg = ProtocolMessage(
          type: type,
          matchId: 'M123',
          seq: 7,
          playerId: 'p1',
          payload: const <String, dynamic>{'letter': 'A', 'ok': true},
        );
        final decoded = ProtocolMessage.decode(msg.encode());
        expect(decoded.type, type);
        expect(decoded.matchId, 'M123');
        expect(decoded.seq, 7);
        expect(decoded.playerId, 'p1');
        expect(decoded.payload['letter'], 'A');
        expect(decoded.payload['ok'], isTrue);
      }
    });
  });

  group('Phase 0 - Prototype fragmentation BLE GATT', () {
    test('fragmentation et reassemblage dans le desordre avec MTU 23', () {
      final original = Uint8List.fromList(
        utf8.encode(
          '{"type":"snapshot","matchId":"ROOM42","seq":12,"letters":["A","B","C","D","E","F","G","H","I"]}',
        ),
      );
      final chunks = BleChunker.fragment(original, msgId: 42, mtu: 23);
      expect(chunks.length, greaterThan(5));
      for (final c in chunks) {
        expect(c.length, lessThanOrEqualTo(20)); // MTU 23 - 3 ATT
      }

      final reassembler = BleReassembler();
      Uint8List? assembled;
      // Envoi dans le desordre (ordre inverse).
      for (final packet in chunks.reversed) {
        assembled = reassembler.feed(packet);
      }
      expect(assembled, isNotNull);
      expect(assembled, equals(original));
    });
  });

  group('Phase 0 - Prototype hote Wi-Fi local (HTTP + WebSocket)', () {
    test('sert la page web HTTP et echange des messages WebSocket', () async {
      final host = LocalWifiHost(
        onClientMessage: (socket, msg) {
          if (msg.type == MessageType.ping) {
            return ProtocolMessage(
              type: MessageType.event,
              matchId: msg.matchId,
              seq: msg.seq + 1,
              payload: const <String, dynamic>{'pong': true},
            );
          }
          if (msg.type == MessageType.join) {
            return ProtocolMessage(
              type: MessageType.snapshot,
              matchId: msg.matchId,
              seq: 1,
              payload: <String, dynamic>{'joinedBy': msg.playerId},
            );
          }
          return null;
        },
      );

      final port = await host.start(address: InternetAddress.loopbackIPv4);
      addTearDown(host.stop);

      // 1. Verification de la page HTTP pour invite navigateur (Section 8.B).
      final httpClient = HttpClient();
      addTearDown(httpClient.close);
      final req = await httpClient.getUrl(Uri.parse('http://127.0.0.1:$port/'));
      final resp = await req.close();
      expect(resp.statusCode, HttpStatus.ok);
      final html = await utf8.decoder.bind(resp).join();
      expect(html, contains('Hote Wi-Fi local actif'));

      // 2. Verification WebSocket via WsGameTransport.
      final transport = WsGameTransport(Uri.parse('ws://127.0.0.1:$port/ws'));
      addTearDown(transport.close);
      await transport.connect();
      expect(transport.currentState, TransportState.connected);

      final received = <ProtocolMessage>[];
      final sub = transport.messages.listen(received.add);
      addTearDown(sub.cancel);

      await transport.send(
        const ProtocolMessage(
          type: MessageType.join,
          matchId: 'TEST99',
          seq: 1,
          playerId: 'Alice',
        ),
      );
      await transport.send(
        const ProtocolMessage(
          type: MessageType.ping,
          matchId: 'TEST99',
          seq: 2,
          playerId: 'Alice',
        ),
      );

      await expectLater(
        transport.messages.take(2).toList(),
        completion(hasLength(2)),
      );
      expect(received[0].type, MessageType.snapshot);
      expect(received[0].payload['joinedBy'], 'Alice');
      expect(received[1].type, MessageType.event);
      expect(received[1].payload['pong'], isTrue);
    });
  });
}
