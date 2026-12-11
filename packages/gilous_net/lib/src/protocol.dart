import 'dart:convert';
import 'dart:math';

/// Types de messages du protocole (Section 10).
/// Departage v2 (CdC §2/§2 bis, Phase 13) : `tiebreak_start` annonce chaque
/// epreuve, `tiebreak_attempt` donne le verdict d'une tentative au seul
/// soumetteur, `tiebreak_result` clot le departage pour les deux joueurs.
enum MessageType {
  join,
  ready,
  announce,
  pick,
  submit,
  snapshot,
  event,
  ping,
  error,
  tiebreak_start,
  tiebreak_attempt,
  tiebreak_result,
}

/// Message JSON standard echange sur les 3 transports (Internet, Wi-Fi, BLE).
class ProtocolMessage {
  const ProtocolMessage({
    required this.type,
    required this.matchId,
    required this.seq,
    this.playerId,
    this.payload = const <String, dynamic>{},
  });

  final MessageType type;
  final String matchId;
  final int seq;
  final String? playerId;
  final Map<String, dynamic> payload;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'type': type.name,
        'matchId': matchId,
        'seq': seq,
        if (playerId != null) 'playerId': playerId,
        'payload': payload,
      };

  String encode() => jsonEncode(toJson());

  factory ProtocolMessage.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String?;
    final parsedType = MessageType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => throw FormatException('Type de message inconnu: $typeName'),
    );
    final rawPayload = json['payload'];
    return ProtocolMessage(
      type: parsedType,
      matchId: json['matchId'] as String? ?? '',
      seq: (json['seq'] as num?)?.toInt() ?? 0,
      playerId: json['playerId'] as String?,
      payload: rawPayload is Map
          ? Map<String, dynamic>.from(rawPayload)
          : const <String, dynamic>{},
    );
  }

  factory ProtocolMessage.decode(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Le message JSON doit etre un objet.');
    }
    return ProtocolMessage.fromJson(decoded);
  }
}

/// Generateur de codes de salle a 6 caracteres sans O, 0, I, 1 (Section 8.A).
class RoomCodeGenerator {
  static const String alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  static String generate([Random? random]) {
    final rng = random ?? Random.secure();
    return List<String>.generate(
      6,
      (_) => alphabet[rng.nextInt(alphabet.length)],
    ).join();
  }

  static bool isValid(String code) {
    if (code.length != 6) return false;
    for (var i = 0; i < code.length; i++) {
      if (!alphabet.contains(code[i])) return false;
    }
    return true;
  }
}
