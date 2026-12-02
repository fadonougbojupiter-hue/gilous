import 'dart:async';

import 'package:web_socket_channel/web_socket_channel.dart';

import 'game_transport.dart';
import 'protocol.dart';

/// Implementation WebSocket (Internet & Wi-Fi local) compatible Web et Natif.
class WsGameTransport implements GameTransport {
  WsGameTransport(this.uri);

  final Uri uri;
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;

  final _messagesController = StreamController<ProtocolMessage>.broadcast();
  final _stateController = StreamController<TransportState>.broadcast();
  TransportState _currentState = TransportState.disconnected;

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
    if (_currentState == TransportState.connected ||
        _currentState == TransportState.connecting) {
      return;
    }
    _setState(TransportState.connecting);
    try {
      final channel = WebSocketChannel.connect(uri);
      await channel.ready;
      _channel = channel;
      _setState(TransportState.connected);
      _sub = channel.stream.listen(
        (dynamic data) {
          if (data is String && !_messagesController.isClosed) {
            try {
              _messagesController.add(ProtocolMessage.decode(data));
            } catch (e) {
              _messagesController.addError(e);
            }
          }
        },
        onError: (Object error, StackTrace st) {
          if (!_messagesController.isClosed) {
            _messagesController.addError(error, st);
          }
          _setState(TransportState.disconnected);
        },
        onDone: () {
          _setState(TransportState.disconnected);
        },
      );
    } catch (e) {
      _setState(TransportState.disconnected);
      rethrow;
    }
  }

  @override
  Future<void> send(ProtocolMessage message) async {
    final channel = _channel;
    if (channel == null || _currentState != TransportState.connected) {
      throw StateError('Transport WebSocket non connecte.');
    }
    channel.sink.add(message.encode());
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    _sub = null;
    await _channel?.sink.close();
    _channel = null;
    _setState(TransportState.disconnected);
  }
}
