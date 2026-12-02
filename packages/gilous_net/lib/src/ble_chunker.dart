import 'dart:typed_data';

/// Decoupage et reassemblage de messages pour Bluetooth LE (GATT) selon le MTU.
class BleChunker {
  /// En-tete de 6 octets: [msgId:2][chunkIndex:2][totalChunks:2] (big-endian).
  static const int headerSize = 6;

  /// Taille utile par paquet GATT (ATT overhead = 3 octets).
  static int maxChunkPayload(int mtu) {
    final usable = mtu - 3 - headerSize;
    if (usable < 1) {
      throw ArgumentError.value(mtu, 'mtu', 'Le MTU doit etre >= 10 octets.');
    }
    return usable;
  }

  static List<Uint8List> fragment(
    Uint8List data, {
    required int msgId,
    int mtu = 23,
  }) {
    final maxPayload = maxChunkPayload(mtu);
    final totalChunks = data.isEmpty ? 1 : (data.length / maxPayload).ceil();
    if (totalChunks > 0xFFFF) {
      throw ArgumentError('Message trop volumineux pour BLE ($totalChunks fragments).');
    }

    final chunks = <Uint8List>[];
    for (var index = 0; index < totalChunks; index++) {
      final start = index * maxPayload;
      final end = (start + maxPayload).clamp(0, data.length);
      final sliceLen = end - start;
      final packet = Uint8List(headerSize + sliceLen);
      final bd = ByteData.sublistView(packet);
      bd.setUint16(0, msgId & 0xFFFF, Endian.big);
      bd.setUint16(2, index, Endian.big);
      bd.setUint16(4, totalChunks, Endian.big);
      if (sliceLen > 0) {
        packet.setRange(headerSize, packet.length, data, start);
      }
      chunks.add(packet);
    }
    return chunks;
  }
}

class _PendingAssembly {
  _PendingAssembly(this.totalChunks);
  final int totalChunks;
  final Map<int, Uint8List> parts = <int, Uint8List>{};
}

/// Reassemble les fragments recus sur une caracteristique BLE.
class BleReassembler {
  BleReassembler({this.maxPendingMessages = 16});

  final int maxPendingMessages;
  final Map<int, _PendingAssembly> _pending = <int, _PendingAssembly>{};

  Uint8List? feed(Uint8List packet) {
    if (packet.length < BleChunker.headerSize) {
      throw const FormatException('Paquet BLE trop court.');
    }
    final bd = ByteData.sublistView(packet);
    final msgId = bd.getUint16(0, Endian.big);
    final chunkIndex = bd.getUint16(2, Endian.big);
    final totalChunks = bd.getUint16(4, Endian.big);
    if (totalChunks == 0 || chunkIndex >= totalChunks) {
      throw const FormatException('En-tete de fragment BLE invalide.');
    }

    final payload = packet.sublist(BleChunker.headerSize);
    if (totalChunks == 1) {
      return payload;
    }

    if (!_pending.containsKey(msgId) && _pending.length >= maxPendingMessages) {
      _pending.remove(_pending.keys.first);
    }
    final entry = _pending.putIfAbsent(msgId, () => _PendingAssembly(totalChunks));
    if (entry.totalChunks != totalChunks) {
      _pending.remove(msgId);
      throw const FormatException('Nombre total de fragments incoherent.');
    }
    entry.parts[chunkIndex] = payload;

    if (entry.parts.length < totalChunks) {
      return null;
    }

    _pending.remove(msgId);
    final builder = BytesBuilder(copy: false);
    for (var i = 0; i < totalChunks; i++) {
      builder.add(entry.parts[i]!);
    }
    return builder.takeBytes();
  }
}
