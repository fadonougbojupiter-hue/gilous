import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_engine/gilous_engine.dart';
import 'package:gilous_net/gilous_net.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'match_room.dart';
import 'web_guest_page.dart';

/// Serveur WebSocket & HTTP d'A A Z GILOUS (Section 8.A & 11).
class GilousServer {
  GilousServer({
    required this.dictionary,
    this.rules = const RulesConfig.provisional(),
    this.roomInactivityTimeout = const Duration(minutes: 10),
    this.tickInterval = const Duration(milliseconds: 500),
    this.enableWebGuest = false,
    DateTime Function()? nowProvider,
  }) : _now = nowProvider ?? DateTime.now;

  final FrenchDictionary dictionary;
  final RulesConfig rules;
  final Duration roomInactivityTimeout;
  final Duration tickInterval;
  final bool enableWebGuest;
  final DateTime Function() _now;

  final Map<String, MatchRoom> _rooms = <String, MatchRoom>{};
  final Map<String, List<DateTime>> _failedJoinAttempts =
      <String, List<DateTime>>{};

  HttpServer? _server;
  Timer? _tickTimer;

  int get port => _server?.port ?? 0;
  int get roomCount => _rooms.length;
  String? _defaultLocalRoomCode;

  /// Cree directement une salle locale Wi-Fi (Phase 5) et retourne son code.
  String createLocalHostRoom({int totalRounds = 3}) {
    String code;
    do {
      code = RoomCodeGenerator.generate();
    } while (_rooms.containsKey(code));
    _rooms[code] = MatchRoom(
      code: code,
      dictionary: dictionary,
      totalRounds: totalRounds,
      mode: MatchMode.wifiLocal,
      nowProvider: _now,
    );
    _defaultLocalRoomCode = code;
    return code;
  }

  Future<int> start({
    InternetAddress? address,
    int port = 8080,
  }) async {
    if (_server != null) return _server!.port;

    final wsHandler = webSocketHandler(
      (WebSocketChannel channel, String? protocol) {
        _handleWebSocket(channel);
      },
    );

    final handler = const Pipeline()
        .addMiddleware(_corsMiddleware())
        .addHandler((Request request) async {
      if (request.url.path == 'ws') {
        return wsHandler(request);
      }
      if (request.url.path == 'health') {
        return Response.ok(
          jsonEncode(<String, dynamic>{
            'ok': true,
            'rooms': _rooms.length,
            'dictWords': dictionary.wordCount,
          }),
          headers: const <String, String>{'content-type': 'application/json'},
        );
      }
      if (request.url.pathSegments.length == 2 &&
          request.url.pathSegments[0] == 'join') {
        final code = request.url.pathSegments[1].toUpperCase();
        final exists = _rooms.containsKey(code);
        if (enableWebGuest &&
            (request.headers['accept'] ?? '').contains('text/html')) {
          return Response.ok(
            buildWebGuestHtml(defaultRoomCode: code),
            headers: const <String, String>{
              'content-type': 'text/html; charset=utf-8',
            },
          );
        }
        return Response.ok(
          jsonEncode(<String, dynamic>{'code': code, 'exists': exists}),
          headers: const <String, String>{'content-type': 'application/json'},
        );
      }
      if (enableWebGuest &&
          (request.url.path.isEmpty ||
              request.url.path == 'index.html' ||
              request.url.path == 'join')) {
        final qCode = (request.url.queryParameters['c'] ??
                request.url.queryParameters['join'] ??
                _defaultLocalRoomCode)
            ?.toUpperCase();
        return Response.ok(
          buildWebGuestHtml(defaultRoomCode: qCode),
          headers: const <String, String>{
            'content-type': 'text/html; charset=utf-8',
          },
        );
      }
      return Response.notFound('Not found');
    });

    final server = await shelf_io.serve(
      handler,
      address ?? InternetAddress.anyIPv4,
      port,
    );
    _server = server;
    _tickTimer = Timer.periodic(tickInterval, (_) => _onTick());
    return server.port;
  }

  Middleware _corsMiddleware() {
    return (Handler inner) {
      return (Request request) async {
        if (request.method == 'OPTIONS') {
          return Response.ok('', headers: _corsHeaders);
        }
        final res = await inner(request);
        return res.change(headers: _corsHeaders);
      };
    };
  }

  static const Map<String, String> _corsHeaders = <String, String>{
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type',
  };

  void _handleWebSocket(WebSocketChannel channel) {
    MatchRoom? joinedRoom;
    String? boundPlayerId;
    const rateKey = 'ws-client';

    channel.stream.listen(
      (dynamic raw) {
        if (raw is! String) return;
        ProtocolMessage msg;
        try {
          msg = ProtocolMessage.decode(raw);
        } catch (e) {
          channel.sink.add(
            ProtocolMessage(
              type: MessageType.error,
              matchId: '',
              seq: 0,
              payload: <String, dynamic>{'message': 'JSON invalide: $e'},
            ).encode(),
          );
          return;
        }

        if (msg.type == MessageType.join) {
          final action = msg.payload['action'] as String? ?? 'join';
          final pseudo = msg.payload['pseudo'] as String? ?? 'Joueur';
          final avatarId = (msg.payload['avatarId'] as num?)?.toInt() ?? 1;

          if (action == 'create') {
            final totalRounds =
                (msg.payload['totalRounds'] as num?)?.toInt() ?? 3;
            if (!rules.allowedRoundCounts.contains(totalRounds)) {
              _sendImmediateError(
                channel,
                '',
                'Nombre de manches non autorise.',
              );
              return;
            }
            String code;
            do {
              code = RoomCodeGenerator.generate();
            } while (_rooms.containsKey(code));

            final room = MatchRoom(
              code: code,
              dictionary: dictionary,
              totalRounds: totalRounds,
              nowProvider: _now,
            );
            _rooms[code] = room;
            final res = room.joinOrReconnect(
              channel: channel,
              pseudo: pseudo,
              avatarId: avatarId,
            );
            joinedRoom = room;
            boundPlayerId = res.playerId;
            room.sendSnapshotTo(
              res.playerId,
              sessionToken: res.sessionToken,
            );
            return;
          }

          // Rejoindre ou se reconnecter.
          final code = msg.matchId.trim().toUpperCase();
          final room = _rooms[code];
          if (room == null) {
            if (_isRateLimited(rateKey)) {
              _sendImmediateError(
                channel,
                code,
                'Trop de tentatives. Reessayez dans une minute.',
              );
              return;
            }
            _recordFailedJoin(rateKey);
            _sendImmediateError(channel, code, 'Salle introuvable ($code).');
            return;
          }

          final res = room.joinOrReconnect(
            channel: channel,
            pseudo: pseudo,
            avatarId: avatarId,
            requestedPlayerId: msg.playerId,
            sessionToken: msg.payload['sessionToken'] as String?,
          );
          if (res.error != null) {
            _sendImmediateError(channel, code, res.error!);
            return;
          }
          joinedRoom = room;
          boundPlayerId = res.playerId;
          room.sendSnapshotTo(res.playerId, sessionToken: res.sessionToken);
          return;
        }

        if (joinedRoom == null || boundPlayerId == null) {
          _sendImmediateError(
            channel,
            msg.matchId,
            'Vous devez rejoindre une salle avant d agir.',
          );
          return;
        }
        joinedRoom!.handleMessage(boundPlayerId!, msg);
      },
      onDone: () {
        if (joinedRoom != null && boundPlayerId != null) {
          joinedRoom!.handleDisconnect(boundPlayerId!, channel);
        }
      },
      onError: (_) {
        if (joinedRoom != null && boundPlayerId != null) {
          joinedRoom!.handleDisconnect(boundPlayerId!, channel);
        }
      },
    );
  }

  void _sendImmediateError(
    WebSocketChannel channel,
    String matchId,
    String message,
  ) {
    channel.sink.add(
      ProtocolMessage(
        type: MessageType.error,
        matchId: matchId,
        seq: 0,
        payload: <String, dynamic>{'message': message},
      ).encode(),
    );
  }

  bool _isRateLimited(String key) {
    final now = _now().toUtc();
    final list = _failedJoinAttempts[key];
    if (list == null) return false;
    list.removeWhere((t) => now.difference(t) > const Duration(minutes: 1));
    return list.length >= 10;
  }

  void _recordFailedJoin(String key) {
    final now = _now().toUtc();
    _failedJoinAttempts.putIfAbsent(key, () => <DateTime>[]).add(now);
  }

  void _onTick() {
    final now = _now().toUtc();
    final expiredCodes = <String>[];
    for (final entry in _rooms.entries) {
      entry.value.tick();
      if (now.difference(entry.value.lastActivityAt) >= roomInactivityTimeout) {
        expiredCodes.add(entry.key);
      }
    }
    for (final code in expiredCodes) {
      _rooms.remove(code)?.closeAll();
    }
  }

  Future<void> stop() async {
    _tickTimer?.cancel();
    _tickTimer = null;
    for (final room in _rooms.values) {
      room.closeAll();
    }
    _rooms.clear();
    await _server?.close(force: true);
    _server = null;
  }
}
