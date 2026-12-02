import 'dart:async';
import 'dart:io';

import '../protocol.dart';

/// Prototype Phase 0 : serveur HTTP + WebSocket local sur l'appareil hote.
/// Permet aussi de servir un client web en HTTP sur le reseau local (Section 8.B).
class LocalWifiHost {
  LocalWifiHost({
    this.onClientMessage,
    this.webAssetProvider,
  });

  final FutureOr<ProtocolMessage?> Function(
    WebSocket socket,
    ProtocolMessage message,
  )? onClientMessage;

  /// Fournisseur optionnel de page web HTTP pour l'invite navigateur.
  final FutureOr<({int status, String contentType, List<int> body})> Function(
    Uri uri,
  )? webAssetProvider;

  HttpServer? _server;
  final Set<WebSocket> _clients = <WebSocket>{};

  int get port => _server?.port ?? 0;
  bool get isRunning => _server != null;
  int get clientCount => _clients.length;

  Future<int> start({InternetAddress? address, int port = 0}) async {
    if (_server != null) return _server!.port;
    final bindAddr = address ?? InternetAddress.anyIPv4;
    final server = await HttpServer.bind(bindAddr, port);
    _server = server;
    server.listen(_handleHttpRequest);
    return server.port;
  }

  Future<void> _handleHttpRequest(HttpRequest request) async {
    if (request.uri.path == '/ws' &&
        WebSocketTransformer.isUpgradeRequest(request)) {
      final socket = await WebSocketTransformer.upgrade(request);
      _clients.add(socket);
      socket.listen(
        (dynamic raw) async {
          if (raw is! String) return;
          try {
            final msg = ProtocolMessage.decode(raw);
            if (onClientMessage != null) {
              final reply = await onClientMessage!(socket, msg);
              if (reply != null) {
                socket.add(reply.encode());
              }
            }
          } catch (e) {
            socket.add(
              ProtocolMessage(
                type: MessageType.error,
                matchId: '',
                seq: 0,
                payload: <String, dynamic>{'message': e.toString()},
              ).encode(),
            );
          }
        },
        onDone: () => _clients.remove(socket),
        onError: (_) => _clients.remove(socket),
      );
      return;
    }

    if (webAssetProvider != null) {
      final asset = await webAssetProvider!(request.uri);
      request.response.statusCode = asset.status;
      request.response.headers.set('Content-Type', asset.contentType);
      request.response.add(asset.body);
      await request.response.close();
      return;
    }

    request.response.statusCode = HttpStatus.ok;
    request.response.headers.contentType = ContentType.html;
    request.response.write(
      '<!doctype html><html><head><meta charset="utf-8">'
      '<title>A A Z GILOUS - Hote local</title></head>'
      '<body><h1>Hote Wi-Fi local actif</h1>'
      '<p>WebSocket disponible sur /ws</p></body></html>',
    );
    await request.response.close();
  }

  void broadcast(ProtocolMessage message) {
    final encoded = message.encode();
    for (final client in List<WebSocket>.from(_clients)) {
      client.add(encoded);
    }
  }

  Future<void> stop() async {
    for (final client in List<WebSocket>.from(_clients)) {
      await client.close();
    }
    _clients.clear();
    await _server?.close(force: true);
    _server = null;
  }
}
