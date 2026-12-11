import 'dart:async';

import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_engine/gilous_engine.dart';
import 'package:gilous_net/gilous_net.dart';

/// Arbitre local BLE (hote GATT) reliant GameEngine aux 2 clients (hote local + invite BLE).
/// Sans dependance dart:io, entierement testable avec BleGattTransport.
class BleLocalArbitrator {
  BleLocalArbitrator({
    required this.code,
    required FrenchDictionary dictionary,
    required int totalRounds,
    required GameTransport remoteGuestTransport,
    DateTime Function()? nowProvider,
    int? seed,
  })  : _now = nowProvider ?? DateTime.now,
        _remoteGuestTransport = remoteGuestTransport,
        engine = GameEngine(
          matchId: code,
          mode: MatchMode.bluetooth,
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
  final GameTransport _remoteGuestTransport;

  final _hostInController = StreamController<ProtocolMessage>.broadcast();
  final _hostStateController = StreamController<TransportState>.broadcast();
  StreamSubscription<ProtocolMessage>? _remoteSub;
  Timer? _tickTimer;

  final Set<String> _readyPlayers = <String>{};
  bool _hostJoined = false;
  bool _guestJoined = false;
  int _seq = 1;

  late final GameTransport hostLocalTransport = _HostLoopbackTransport(
    onSend: (msg) => _handlePlayerMessage('p1', msg),
    messages: _hostInController.stream,
    states: _hostStateController.stream,
  );

  Future<void> start() async {
    await _remoteGuestTransport.connect();
    _remoteSub = _remoteGuestTransport.messages.listen((msg) {
      _handlePlayerMessage('p2', msg);
    });
    _tickTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      final beforeStatus = engine.status;
      final beforePhase = engine.currentRound?.phase;
      final beforePicks = engine.currentRound?.picks.length ?? 0;
      final beforeAttempt = engine.tiebreak?.attemptNumber ?? 0;
      final beforeStage = engine.tiebreak?.stage;
      final beforeOutcome = engine.tiebreak?.outcome;

      engine.tick(_now().toUtc());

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
        _broadcastSnapshots();
      }
    });
  }

  Future<void> _handlePlayerMessage(
    String playerId,
    ProtocolMessage msg,
  ) async {
    final now = _now().toUtc();
    switch (msg.type) {
      case MessageType.join:
        final pseudo = msg.payload['pseudo'] as String? ?? 'Joueur';
        final avatarId = (msg.payload['avatarId'] as num?)?.toInt() ?? 1;
        final already =
            playerId == 'p1' ? _hostJoined : _guestJoined;
        if (!already) {
          final res = engine.addPlayer(
            Player(id: playerId, pseudo: pseudo, avatarId: avatarId),
          );
          if (!res.accepted) {
            await _sendError(playerId, res.message ?? 'Connexion refusée.');
            return;
          }
          if (playerId == 'p1') _hostJoined = true;
          if (playerId == 'p2') _guestJoined = true;
          if (_hostJoined &&
              _guestJoined &&
              engine.status == MatchStatus.waiting) {
            engine.startMatch(now);
          }
        }
        await _broadcastSnapshots();

      case MessageType.ping:
        await _sendTo(
          playerId,
          ProtocolMessage(
            type: MessageType.event,
            matchId: code,
            seq: _seq++,
            playerId: playerId,
            payload: <String, dynamic>{
              'event': 'pong',
              'serverTime': now.toIso8601String(),
            },
          ),
        );

      case MessageType.announce:
        final catName = msg.payload['category'] as String?;
        final cat =
            LetterCategory.values.where((c) => c.name == catName).firstOrNull;
        if (cat == null) {
          await _sendError(playerId, 'Catégorie invalide.');
          return;
        }
        final res = engine.announceCategory(playerId, cat, now);
        if (!res.accepted) {
          await _sendError(playerId, res.message ?? 'Annonce refusée.');
          return;
        }
        await _broadcastSnapshots();

      case MessageType.pick:
        final letter = msg.payload['letter'] as String? ?? '';
        final res = engine.pickLetter(playerId, letter, now);
        if (!res.accepted) {
          await _sendError(playerId, res.message ?? 'Choix refusé.');
          return;
        }
        if (res.penaltyApplied) {
          await _broadcastEvent('penalty', <String, dynamic>{
            'playerId': playerId,
            'points': res.penaltyPoints,
            'message': res.message,
          });
        }
        await _broadcastSnapshots();

      case MessageType.submit:
        final word = msg.payload['word'] as String? ?? '';
        final wasTiebreak = engine.status == MatchStatus.tiebreak;
        final beforeStatus = engine.status;
        final beforeTrialNumber = engine.tiebreak?.currentTrial?.number ?? 0;
        final beforeOutcome = engine.tiebreak?.outcome;
        final res = wasTiebreak
            ? engine.submitTiebreak(playerId, word, now)
            : engine.submitWord(playerId, word, now);
        if (!res.accepted) {
          await _sendError(playerId, res.message ?? 'Soumission refusée.');
          return;
        }
        if (wasTiebreak) {
          final lastAttempt =
              engine.tiebreak?.currentTrial?.attempts.lastOrNull;
          await _sendTo(
            playerId,
            ProtocolMessage(
              type: MessageType.tiebreak_attempt,
              matchId: code,
              seq: _seq++,
              playerId: playerId,
              payload: <String, dynamic>{
                'playerId': playerId,
                'accepted': true,
                'valid': lastAttempt?.valid ?? false,
                'message': res.message,
              },
            ),
          );
          await _notifyTiebreakTransitions(
            beforeStatus: beforeStatus,
            beforeTrialNumber: beforeTrialNumber,
            beforeOutcome: beforeOutcome,
          );
        }
        await _broadcastSnapshots();

      case MessageType.ready:
        if (engine.currentRound?.phase == RoundPhase.roundSummary) {
          _readyPlayers.add(playerId);
          if (_readyPlayers.contains('p1') && _readyPlayers.contains('p2')) {
            final beforeStatus = engine.status;
            final beforeTrialNumber =
                engine.tiebreak?.currentTrial?.number ?? 0;
            final beforeOutcome = engine.tiebreak?.outcome;
            _readyPlayers.clear();
            engine.advanceFromRoundSummary(now);
            await _notifyTiebreakTransitions(
              beforeStatus: beforeStatus,
              beforeTrialNumber: beforeTrialNumber,
              beforeOutcome: beforeOutcome,
            );
            await _broadcastSnapshots();
          } else {
            await _broadcastEvent('player_ready', <String, dynamic>{
              'playerId': playerId,
            });
          }
        }

      case MessageType.event:
        // Abandon explicite (§2 bis) : event 'abandon' -> match perdu.
        if (msg.payload['event'] == 'abandon' &&
            engine.forfeitMatch(playerId).accepted) {
          await _broadcastSnapshots();
        }
        return;

      case MessageType.snapshot:
      case MessageType.error:
      case MessageType.tiebreak_start:
      case MessageType.tiebreak_attempt:
      case MessageType.tiebreak_result:
        return;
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

  Future<void> _broadcastTiebreak(
    MessageType type,
    Map<String, dynamic> payload,
  ) async {
    final msg = ProtocolMessage(
      type: type,
      matchId: code,
      seq: _seq++,
      payload: payload,
    );
    if (_hostJoined) await _sendTo('p1', msg);
    if (_guestJoined) await _sendTo('p2', msg);
  }

  /// Notifications departage v2 (§2 bis) : nouvelle epreuve ->
  /// `tiebreak_start` ; resolution (victoire ou interruption) ->
  /// `tiebreak_result`.
  Future<void> _notifyTiebreakTransitions({
    required MatchStatus beforeStatus,
    required int beforeTrialNumber,
    required TiebreakOutcome? beforeOutcome,
  }) async {
    final tb = engine.tiebreak;
    if (tb == null) return;
    final trial = tb.currentTrial;
    if (engine.status == MatchStatus.tiebreak &&
        trial != null &&
        (beforeStatus != MatchStatus.tiebreak ||
            trial.number != beforeTrialNumber)) {
      await _broadcastTiebreak(MessageType.tiebreak_start, <String, dynamic>{
        'trialNumber': trial.number,
        'letters': trial.letters,
        'startedAt': trial.startedAt.toUtc().toIso8601String(),
        'durationMs': engine.rules.tiebreakTrialDuration.inMilliseconds,
      });
    }
    if (tb.outcome != null && beforeOutcome == null) {
      final winningWord = _winningWord(tb);
      await _broadcastTiebreak(MessageType.tiebreak_result, <String, dynamic>{
        'winnerId': tb.winnerId,
        'outcome': tb.outcome!.name,
        'trialNumber': trial?.number,
        if (winningWord != null) 'winningWord': winningWord,
      });
    }
  }

  Future<void> _broadcastSnapshots() async {
    if (_hostJoined) await _sendSnapshot('p1');
    if (_guestJoined) await _sendSnapshot('p2');
  }

  Future<void> _sendSnapshot(String playerId) async {
    final snapJson = engine.snapshot(viewerPlayerId: playerId).toJson(
          viewerPlayerId: playerId,
        );
    await _sendTo(
      playerId,
      ProtocolMessage(
        type: MessageType.snapshot,
        matchId: code,
        seq: _seq++,
        playerId: playerId,
        payload: <String, dynamic>{'snapshot': snapJson},
      ),
    );
  }

  Future<void> _broadcastEvent(
    String eventName,
    Map<String, dynamic> data,
  ) async {
    final msg = ProtocolMessage(
      type: MessageType.event,
      matchId: code,
      seq: _seq++,
      payload: <String, dynamic>{'event': eventName, ...data},
    );
    if (_hostJoined) await _sendTo('p1', msg);
    if (_guestJoined) await _sendTo('p2', msg);
  }

  Future<void> _sendError(String playerId, String message) {
    return _sendTo(
      playerId,
      ProtocolMessage(
        type: MessageType.error,
        matchId: code,
        seq: _seq++,
        playerId: playerId,
        payload: <String, dynamic>{'message': message},
      ),
    );
  }

  Future<void> _sendTo(String playerId, ProtocolMessage msg) async {
    if (playerId == 'p1') {
      if (!_hostInController.isClosed) _hostInController.add(msg);
    } else if (_remoteGuestTransport.currentState == TransportState.connected) {
      await _remoteGuestTransport.send(msg);
    }
  }

  Future<void> stop() async {
    _tickTimer?.cancel();
    _tickTimer = null;
    final sub = _remoteSub;
    _remoteSub = null;
    unawaited(sub?.cancel());
    await _remoteGuestTransport.close();
    await _hostInController.close();
    await _hostStateController.close();
  }
}

class _HostLoopbackTransport implements GameTransport {
  _HostLoopbackTransport({
    required Future<void> Function(ProtocolMessage msg) onSend,
    required this.messages,
    required this.states,
  }) : _onSend = onSend;

  final Future<void> Function(ProtocolMessage msg) _onSend;

  @override
  final Stream<ProtocolMessage> messages;

  final Stream<TransportState> states;

  @override
  Stream<TransportState> get state => states;

  TransportState _currentState = TransportState.disconnected;

  @override
  TransportState get currentState => _currentState;

  @override
  Future<void> connect() async {
    _currentState = TransportState.connected;
  }

  @override
  Future<void> send(ProtocolMessage message) => _onSend(message);

  @override
  Future<void> close() async {
    _currentState = TransportState.disconnected;
  }
}
