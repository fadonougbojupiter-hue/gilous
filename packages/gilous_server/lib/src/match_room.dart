import 'dart:math';

import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_engine/gilous_engine.dart';
import 'package:gilous_net/gilous_net.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class ConnectedPeer {
  ConnectedPeer({
    required this.playerId,
    required this.sessionToken,
    required this.channel,
  });

  final String playerId;
  final String sessionToken;
  WebSocketChannel? channel;
  bool ready = false;
}

/// Salle de jeu arbitree cote serveur (ou hote local).
class MatchRoom {
  MatchRoom({
    required this.code,
    required FrenchDictionary dictionary,
    required int totalRounds,
    MatchMode mode = MatchMode.internet,
    DateTime Function()? nowProvider,
    int? seed,
  })  : _now = nowProvider ?? DateTime.now,
        createdAt = (nowProvider ?? DateTime.now)().toUtc(),
        lastActivityAt = (nowProvider ?? DateTime.now)().toUtc(),
        engine = GameEngine(
          matchId: code,
          mode: mode,
          totalRounds: totalRounds,
          wordExists: dictionary.containsNormalized,
          pickTiebreakWord: dictionary.pickTiebreakWord,
          dictionary: dictionary,
          seed: seed,
          createdAt: (nowProvider ?? DateTime.now)().toUtc(),
        );

  final String code;
  final GameEngine engine;
  final DateTime Function() _now;
  final DateTime createdAt;
  DateTime lastActivityAt;

  final Map<String, ConnectedPeer> _peers = <String, ConnectedPeer>{};
  int _seq = 0;

  int get nextSeq => ++_seq;
  bool get isFull => _peers.length >= 2;
  int get connectedCount =>
      _peers.values.where((p) => p.channel != null).length;

  void touch() {
    lastActivityAt = _now().toUtc();
  }

  /// Ajoute un joueur ou le reconnecte via [playerId] + [sessionToken].
  ({String playerId, String sessionToken, String? error}) joinOrReconnect({
    required WebSocketChannel channel,
    required String pseudo,
    required int avatarId,
    String? requestedPlayerId,
    String? sessionToken,
  }) {
    touch();

    // Tentative de reconnexion.
    if (requestedPlayerId != null &&
        _peers.containsKey(requestedPlayerId)) {
      final peer = _peers[requestedPlayerId]!;
      if (sessionToken != peer.sessionToken) {
        return (
          playerId: '',
          sessionToken: '',
          error: 'Jeton de reconnexion invalide.',
        );
      }
      peer.channel = channel;
      engine.markReconnected(peer.playerId);
      _broadcastEvent(
        'player_reconnected',
        <String, dynamic>{'playerId': peer.playerId},
        excludePlayerId: peer.playerId,
      );
      sendSnapshotTo(peer.playerId);
      return (
        playerId: peer.playerId,
        sessionToken: peer.sessionToken,
        error: null,
      );
    }

    if (isFull) {
      return (playerId: '', sessionToken: '', error: 'La salle est complete.');
    }

    final pid = 'p${_peers.length + 1}';
    final token = _generateToken();
    final cleanPseudo = pseudo.trim().isEmpty ? 'Joueur ${_peers.length + 1}' : pseudo.trim();
    final res = engine.addPlayer(
      Player(id: pid, pseudo: cleanPseudo, avatarId: avatarId),
    );
    if (!res.accepted) {
      return (playerId: '', sessionToken: '', error: res.message);
    }
    _peers[pid] = ConnectedPeer(
      playerId: pid,
      sessionToken: token,
      channel: channel,
    );

    if (_peers.length == 2 && engine.status == MatchStatus.waiting) {
      engine.startMatch(_now().toUtc());
    }
    broadcastSnapshots();
    return (playerId: pid, sessionToken: token, error: null);
  }

  void handleDisconnect(String playerId, WebSocketChannel channel) {
    final peer = _peers[playerId];
    if (peer == null || peer.channel != channel) return;
    peer.channel = null;
    engine.markDisconnected(playerId, _now().toUtc());
    _broadcastEvent(
      'player_disconnected',
      <String, dynamic>{'playerId': playerId},
      excludePlayerId: playerId,
    );
  }

  void handleMessage(String playerId, ProtocolMessage msg) {
    touch();
    final now = _now().toUtc();
    switch (msg.type) {
      case MessageType.ping:
        _sendTo(
          playerId,
          ProtocolMessage(
            type: MessageType.event,
            matchId: code,
            seq: nextSeq,
            playerId: playerId,
            payload: <String, dynamic>{
              'event': 'pong',
              'serverTime': now.toIso8601String(),
            },
          ),
        );
        return;

      case MessageType.announce:
        final catName = msg.payload['category'] as String?;
        final cat = LetterCategory.values.where((c) => c.name == catName).firstOrNull;
        if (cat == null) {
          _sendError(playerId, 'Categorie invalide.');
          return;
        }
        final res = engine.announceCategory(playerId, cat, now);
        if (!res.accepted) {
          _sendError(playerId, res.message ?? 'Annonce refusee.');
          return;
        }
        broadcastSnapshots();
        return;

      case MessageType.pick:
        final letter = msg.payload['letter'] as String? ?? '';
        final res = engine.pickLetter(playerId, letter, now);
        if (!res.accepted) {
          _sendError(playerId, res.message ?? 'Choix refuse.');
          return;
        }
        if (res.penaltyApplied) {
          _broadcastEvent('penalty', <String, dynamic>{
            'playerId': playerId,
            'points': res.penaltyPoints,
            'message': res.message,
          });
        }
        broadcastSnapshots();
        return;

      case MessageType.submit:
        final word = msg.payload['word'] as String? ?? '';
        final wasTiebreak = engine.status == MatchStatus.tiebreak;
        final beforeStatus = engine.status;
        final beforeTrialNumber = engine.tiebreak?.currentTrial?.number ?? 0;
        final beforeOutcome = engine.tiebreak?.outcome;
        final EngineResult res;
        if (wasTiebreak) {
          res = engine.submitTiebreak(playerId, word, now);
        } else {
          res = engine.submitWord(playerId, word, now);
        }
        if (!res.accepted) {
          _sendError(playerId, res.message ?? 'Soumission refusee.');
          return;
        }
        if (wasTiebreak) {
          // Verdict de la tentative au seul soumetteur (§2 bis) : le mot
          // adverse n'est jamais diffuse pendant l'epreuve en cours.
          final lastAttempt =
              engine.tiebreak?.currentTrial?.attempts.lastOrNull;
          _sendTo(
            playerId,
            ProtocolMessage(
              type: MessageType.tiebreak_attempt,
              matchId: code,
              seq: nextSeq,
              playerId: playerId,
              payload: <String, dynamic>{
                'playerId': playerId,
                'accepted': true,
                'valid': lastAttempt?.valid ?? false,
                'message': res.message,
              },
            ),
          );
          _notifyTiebreakTransitions(
            beforeStatus: beforeStatus,
            beforeTrialNumber: beforeTrialNumber,
            beforeOutcome: beforeOutcome,
          );
        }
        broadcastSnapshots();
        return;

      case MessageType.ready:
        if (engine.currentRound?.phase == RoundPhase.roundSummary) {
          final peer = _peers[playerId];
          if (peer != null) peer.ready = true;
          if (_peers.values.every((p) => p.ready)) {
            final beforeStatus = engine.status;
            final beforeTrialNumber =
                engine.tiebreak?.currentTrial?.number ?? 0;
            final beforeOutcome = engine.tiebreak?.outcome;
            for (final p in _peers.values) {
              p.ready = false;
            }
            engine.advanceFromRoundSummary(now);
            _notifyTiebreakTransitions(
              beforeStatus: beforeStatus,
              beforeTrialNumber: beforeTrialNumber,
              beforeOutcome: beforeOutcome,
            );
            broadcastSnapshots();
          } else {
            _broadcastEvent('player_ready', <String, dynamic>{'playerId': playerId});
          }
        }
        return;

      case MessageType.event:
        // Abandon explicite (§2 bis) : event 'abandon' -> match perdu.
        if (msg.payload['event'] == 'abandon' &&
            engine.forfeitMatch(playerId).accepted) {
          broadcastSnapshots();
        }
        return;

      case MessageType.join:
      case MessageType.snapshot:
      case MessageType.error:
      case MessageType.tiebreak_start:
      case MessageType.tiebreak_attempt:
      case MessageType.tiebreak_result:
        return;
    }
  }

  bool tick() {
    final now = _now().toUtc();
    final beforeStatus = engine.status;
    final beforePhase = engine.currentRound?.phase;
    final beforePicks = engine.currentRound?.picks.length ?? 0;
    final beforeAttempt = engine.tiebreak?.attemptNumber ?? 0;
    final beforeStage = engine.tiebreak?.stage;
    final beforeOutcome = engine.tiebreak?.outcome;

    engine.tick(now);

    _notifyTiebreakTransitions(
      beforeStatus: beforeStatus,
      beforeTrialNumber: beforeAttempt,
      beforeOutcome: beforeOutcome,
    );

    final changed = beforeStatus != engine.status ||
        beforePhase != engine.currentRound?.phase ||
        beforePicks != (engine.currentRound?.picks.length ?? 0) ||
        beforeAttempt != (engine.tiebreak?.attemptNumber ?? 0) ||
        beforeStage != engine.tiebreak?.stage;

    if (changed) {
      touch();
      broadcastSnapshots();
    }
    return changed;
  }

  void sendSnapshotTo(String playerId, {String? sessionToken}) {
    final peer = _peers[playerId];
    if (peer?.channel == null) return;
    final snapJson = engine.snapshot(viewerPlayerId: playerId).toJson(
          viewerPlayerId: playerId,
        );
    _sendTo(
      playerId,
      ProtocolMessage(
        type: MessageType.snapshot,
        matchId: code,
        seq: nextSeq,
        playerId: playerId,
        payload: <String, dynamic>{
          'snapshot': snapJson,
          if (sessionToken != null) 'sessionToken': sessionToken,
        },
      ),
    );
  }

  void broadcastSnapshots() {
    for (final pid in _peers.keys) {
      sendSnapshotTo(pid);
    }
  }

  String? _winningWord(TiebreakState tb) {
    final trial = tb.currentTrial;
    if (trial == null) return null;
    for (final a in trial.attempts.reversed) {
      if (a.valid) return a.normalizedWord;
    }
    return null;
  }

  void _broadcastTiebreak(
    MessageType type,
    Map<String, dynamic> payload,
  ) {
    for (final pid in _peers.keys) {
      _sendTo(
        pid,
        ProtocolMessage(
          type: type,
          matchId: code,
          seq: nextSeq,
          payload: payload,
        ),
      );
    }
  }

  /// Notifications departage v2 (§2 bis) : nouvelle epreuve ->
  /// `tiebreak_start` ; resolution (victoire ou interruption) ->
  /// `tiebreak_result`. Appele apres chaque operation pouvant changer
  /// l'etat du departage (soumission, ready, tick).
  void _notifyTiebreakTransitions({
    required MatchStatus beforeStatus,
    required int beforeTrialNumber,
    required TiebreakOutcome? beforeOutcome,
  }) {
    final tb = engine.tiebreak;
    if (tb == null) return;
    final trial = tb.currentTrial;
    if (engine.status == MatchStatus.tiebreak &&
        trial != null &&
        (beforeStatus != MatchStatus.tiebreak ||
            trial.number != beforeTrialNumber)) {
      _broadcastTiebreak(MessageType.tiebreak_start, <String, dynamic>{
        'trialNumber': trial.number,
        'letters': trial.letters,
        'startedAt': trial.startedAt.toUtc().toIso8601String(),
        'durationMs': engine.rules.tiebreakTrialDuration.inMilliseconds,
      });
    }
    if (tb.outcome != null && beforeOutcome == null) {
      final winningWord = _winningWord(tb);
      _broadcastTiebreak(MessageType.tiebreak_result, <String, dynamic>{
        'winnerId': tb.winnerId,
        'outcome': tb.outcome!.name,
        'trialNumber': trial?.number,
        if (winningWord != null) 'winningWord': winningWord,
      });
    }
  }

  void _broadcastEvent(
    String eventName,
    Map<String, dynamic> data, {
    String? excludePlayerId,
  }) {
    for (final pid in _peers.keys) {
      if (pid == excludePlayerId) continue;
      _sendTo(
        pid,
        ProtocolMessage(
          type: MessageType.event,
          matchId: code,
          seq: nextSeq,
          payload: <String, dynamic>{'event': eventName, ...data},
        ),
      );
    }
  }

  void _sendError(String playerId, String message) {
    _sendTo(
      playerId,
      ProtocolMessage(
        type: MessageType.error,
        matchId: code,
        seq: nextSeq,
        playerId: playerId,
        payload: <String, dynamic>{'message': message},
      ),
    );
  }

  void _sendTo(String playerId, ProtocolMessage message) {
    final channel = _peers[playerId]?.channel;
    if (channel == null) return;
    try {
      channel.sink.add(message.encode());
    } catch (_) {
      // Le socket sera nettoye par onDone/onError.
    }
  }

  void closeAll() {
    for (final peer in _peers.values) {
      peer.channel?.sink.close();
      peer.channel = null;
    }
  }

  static String _generateToken() {
    final rng = Random.secure();
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List<String>.generate(24, (_) => chars[rng.nextInt(chars.length)])
        .join();
  }
}
