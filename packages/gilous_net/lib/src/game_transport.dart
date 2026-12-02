import 'protocol.dart';

enum TransportState {
  disconnected,
  connecting,
  connected,
  reconnecting,
}

/// Interface commune des 3 transports multijoueurs (Internet, Wi-Fi local, BLE).
abstract interface class GameTransport {
  Stream<ProtocolMessage> get messages;
  Stream<TransportState> get state;
  TransportState get currentState;

  Future<void> connect();
  Future<void> send(ProtocolMessage message);
  Future<void> close();
}
