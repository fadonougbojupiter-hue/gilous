import 'dart:async';
import 'dart:typed_data';

import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_engine/gilous_engine.dart';
import 'package:gilous_net/gilous_net.dart';
import 'package:gilous_server/gilous_arbitrator.dart';
import 'package:test/test.dart';

void main() {
  test('Phase 6 - Partie complete sur BleLocalArbitrator + BleGattTransport MTU 23',
      () async {
    final dict = FrenchDictionary.fromData(
      wordsWithDisplay: const <String, String>{'CHAT': 'chat', 'MAT': 'mat'},
      tiebreakWords: const <String>['MAISON'],
    );

    final hostToGuest = StreamController<Uint8List>.broadcast();
    final guestToHost = StreamController<Uint8List>.broadcast();
    addTearDown(hostToGuest.close);
    addTearDown(guestToHost.close);

    final hostSideTransport = BleGattTransport(
      mtu: 23,
      writePacket: (pkt) async => hostToGuest.add(pkt),
      incomingPackets: guestToHost.stream,
    );
    final guestTransport = BleGattTransport(
      mtu: 23,
      writePacket: (pkt) async => guestToHost.add(pkt),
      incomingPackets: hostToGuest.stream,
    );

    final arbitrator = BleLocalArbitrator(
      code: 'BLE123',
      dictionary: dict,
      totalRounds: 1,
      remoteGuestTransport: hostSideTransport,
      seed: 1,
    );
    addTearDown(arbitrator.stop);
    await arbitrator.start();

    final p1 = arbitrator.hostLocalTransport;
    await p1.connect();
    await guestTransport.connect();

    MatchSnapshot? snap1;
    MatchSnapshot? snap2;
    p1.messages.listen((m) {
      if (m.type == MessageType.snapshot) {
        snap1 = MatchSnapshot.fromJson(
          Map<String, dynamic>.from(m.payload['snapshot'] as Map),
        );
      }
    });
    guestTransport.messages.listen((m) {
      if (m.type == MessageType.snapshot) {
        snap2 = MatchSnapshot.fromJson(
          Map<String, dynamic>.from(m.payload['snapshot'] as Map),
        );
      }
    });

    await p1.send(
      const ProtocolMessage(
        type: MessageType.join,
        matchId: 'BLE123',
        seq: 1,
        payload: <String, dynamic>{'pseudo': 'HoteBle', 'avatarId': 1},
      ),
    );
    await guestTransport.send(
      const ProtocolMessage(
        type: MessageType.join,
        matchId: 'BLE123',
        seq: 1,
        payload: <String, dynamic>{'pseudo': 'InviteBle', 'avatarId': 2},
      ),
    );

    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(snap1?.status, MatchStatus.playing);
    expect(snap2?.status, MatchStatus.playing);
    expect(snap2?.mode, MatchMode.bluetooth);

    const letters = <String>['C', 'H', 'A', 'T', 'S', 'M', 'E', 'L', 'O'];
    for (var i = 0; i < letters.length; i++) {
      final round = snap1!.currentRound!;
      final announcer = round.currentAnnouncerId == 'p1' ? p1 : guestTransport;
      final chooser = round.currentChooserId == 'p1' ? p1 : guestTransport;
      final cat = RulesConfig.isVowel(letters[i])
          ? LetterCategory.vowel
          : LetterCategory.consonant;
      await announcer.send(
        ProtocolMessage(
          type: MessageType.announce,
          matchId: 'BLE123',
          seq: 10 + i * 2,
          payload: <String, dynamic>{'category': cat.name},
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await chooser.send(
        ProtocolMessage(
          type: MessageType.pick,
          matchId: 'BLE123',
          seq: 11 + i * 2,
          payload: <String, dynamic>{'letter': letters[i]},
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }

    expect(snap1!.currentRound!.phase, RoundPhase.searching);
    expect(snap2!.currentRound!.phase, RoundPhase.searching);

    await p1.send(
      const ProtocolMessage(
        type: MessageType.submit,
        matchId: 'BLE123',
        seq: 50,
        payload: <String, dynamic>{'word': 'CHAT'},
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    // Mot de p1 masque pour l'invite BLE tant que p2 n'a pas valide !
    expect(snap2!.currentRound!.submissionsByPlayer['p1']!.rawWord, isEmpty);

    await guestTransport.send(
      const ProtocolMessage(
        type: MessageType.submit,
        matchId: 'BLE123',
        seq: 51,
        payload: <String, dynamic>{'word': 'MAT'},
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(snap1!.currentRound!.phase, RoundPhase.roundSummary);

    await p1.send(const ProtocolMessage(type: MessageType.ready, matchId: 'BLE123', seq: 60));
    await guestTransport.send(
      const ProtocolMessage(type: MessageType.ready, matchId: 'BLE123', seq: 61),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(snap1!.status, MatchStatus.finished);
    expect(snap2!.status, MatchStatus.finished);
    expect(snap1!.winnerId, 'p1');
  });
}
