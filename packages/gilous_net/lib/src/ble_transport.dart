import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'ble_chunker.dart';
import 'game_transport.dart';
import 'protocol.dart';

/// UUIDs GATT personnalises d'A A Z GILOUS (Section 8.C).
const String gilousBleServiceUuid = 'a7a20001-6769-6c6f-7573-000000000001';
const String gilousBleRxCharUuid = 'a7a20002-6769-6c6f-7573-000000000001';
const String gilousBleTxCharUuid = 'a7a20003-6769-6c6f-7573-000000000001';

/// Matrice de compatibilite Bluetooth LE (Section 8).
class BleCompatibility {
  static ({bool supported, String? reason}) checkHost({
    required bool isWeb,
    required String operatingSystem,
  }) {
    if (isWeb) {
      return (
        supported: false,
        reason:
            'Un navigateur ne peut pas héberger en Bluetooth LE. Utilisez le Wi-Fi local ou Internet.',
      );
    }
    if (operatingSystem == 'android' ||
        operatingSystem == 'ios' ||
        operatingSystem == 'macos' ||
        operatingSystem == 'windows') {
      return (
        supported: true,
        reason: operatingSystem == 'windows'
            ? 'Mode hôte BLE expérimental sous Windows : en cas d\'échec, utilisez le Wi-Fi local.'
            : null,
      );
    }
    return (
      supported: false,
      reason: 'Hôte Bluetooth LE non pris en charge sur $operatingSystem.',
    );
  }

  static ({bool supported, String? reason}) checkGuest({
    required bool isWeb,
    required String operatingSystem,
    required bool isSupportedWebBrowser,
  }) {
    if (isWeb) {
      if (!isSupportedWebBrowser) {
        return (
          supported: false,
          reason:
              'Web Bluetooth est uniquement pris en charge sur Chrome et Edge (pas Safari ni iOS). Utilisez le Wi-Fi local ou Internet.',
        );
      }
      return (supported: true, reason: null);
    }
    if (operatingSystem == 'android' ||
        operatingSystem == 'ios' ||
        operatingSystem == 'macos' ||
        operatingSystem == 'windows') {
      return (supported: true, reason: null);
    }
    return (
      supported: false,
      reason: 'Invité Bluetooth LE non pris en charge sur $operatingSystem.',
    );
  }
}

/// Transport GameTransport sur Bluetooth LE avec fragmentation/reassemblage GATT.
class BleGattTransport implements GameTransport {
  BleGattTransport({
    required Future<void> Function(Uint8List packet) writePacket,
    required Stream<Uint8List> incomingPackets,
    Future<void> Function()? onConnect,
    Future<void> Function()? onClose,
    int mtu = 23,
  })  : _writePacket = writePacket,
        _incomingPackets = incomingPackets,
        _onConnect = onConnect,
        _onClose = onClose,
        _mtu = mtu;

  final Future<void> Function(Uint8List packet) _writePacket;
  final Stream<Uint8List> _incomingPackets;
  final Future<void> Function()? _onConnect;
  final Future<void> Function()? _onClose;
  int _mtu;
  int _nextMsgId = 1;

  final BleReassembler _reassembler = BleReassembler();
  final _messagesController = StreamController<ProtocolMessage>.broadcast();
  final _stateController = StreamController<TransportState>.broadcast();
  StreamSubscription<Uint8List>? _packetSub;
  TransportState _currentState = TransportState.disconnected;

  int get mtu => _mtu;
  set mtu(int value) {
    if (value >= 10) _mtu = value;
  }

  @override
  Stream<ProtocolMessage> get messages => _messagesController.stream;

  @override
  Stream<TransportState> get state => _stateController.stream;

  @override
  TransportState get currentState => _currentState;

  void _setState(TransportState next) {
    _currentState = next;
    if (!_stateController.isClosed) {
      _stateController.add(next);
    }
  }

  @override
  Future<void> connect() async {
    if (_currentState == TransportState.connected) return;
    _setState(TransportState.connecting);
    try {
      await _onConnect?.call();
      _packetSub = _incomingPackets.listen(
        (packet) {
          try {
            final full = _reassembler.feed(packet);
            if (full == null) return;
            final decoded = ProtocolMessage.decode(utf8.decode(full));
            if (!_messagesController.isClosed) {
              _messagesController.add(decoded);
            }
          } catch (e) {
            if (!_messagesController.isClosed) {
              _messagesController.addError(e);
            }
          }
        },
        onError: (Object err, StackTrace st) {
          if (!_messagesController.isClosed) {
            _messagesController.addError(err, st);
          }
          _setState(TransportState.disconnected);
        },
        onDone: () => _setState(TransportState.disconnected),
      );
      _setState(TransportState.connected);
    } catch (e) {
      _setState(TransportState.disconnected);
      rethrow;
    }
  }

  @override
  Future<void> send(ProtocolMessage message) async {
    if (_currentState != TransportState.connected) {
      throw StateError('Transport BLE non connecte.');
    }
    final bytes = Uint8List.fromList(utf8.encode(message.encode()));
    final msgId = _nextMsgId++;
    final packets = BleChunker.fragment(bytes, msgId: msgId, mtu: _mtu);
    for (final packet in packets) {
      await _writePacket(packet);
    }
  }

  @override
  Future<void> close() async {
    final sub = _packetSub;
    _packetSub = null;
    unawaited(sub?.cancel());
    await _onClose?.call();
    _setState(TransportState.disconnected);
  }
}
