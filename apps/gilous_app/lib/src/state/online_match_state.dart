import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_engine/gilous_engine.dart';
import 'package:gilous_net/gilous_net.dart';

import '../services/ble_service.dart';
import '../services/wifi_local_service.dart';
import 'app_state.dart';

final wifiBridgeProvider = Provider<WifiLocalPlatformBridge>((ref) {
  final bridge = createWifiLocalBridge();
  ref.onDispose(() {
    bridge.stopDiscovery();
    bridge.stopHost();
  });
  return bridge;
});

final bleBridgeProvider = Provider<BlePlatformBridge>((ref) {
  final bridge = createBlePlatformBridge();
  ref.onDispose(() {
    bridge.stopScan();
    bridge.stopHost();
  });
  return bridge;
});

class OnlineMatchUiState {
  const OnlineMatchUiState({
    required this.transportState,
    this.snapshot,
    this.playerId,
    this.roomCode,
    this.wifiHostInfo,
    this.isBleHost = false,
    this.errorMessage,
    this.infoMessage,
    this.readySent = false,
    this.now,
  });

  final TransportState transportState;
  final MatchSnapshot? snapshot;
  final String? playerId;
  final String? roomCode;
  final WifiHostInfo? wifiHostInfo;
  final bool isBleHost;
  final String? errorMessage;
  final String? infoMessage;
  final bool readySent;
  final DateTime? now;
}

class OnlineMatchController extends StateNotifier<OnlineMatchUiState?> {
  OnlineMatchController(this._ref) : super(null);

  final Ref _ref;
  GameTransport? _transport;
  StreamSubscription<ProtocolMessage>? _msgSub;
  StreamSubscription<TransportState>? _stateSub;
  Timer? _pingTimer;
  Timer? _clockTimer;

  Uri? _serverUri;
  WifiHostInfo? _wifiHostInfo;
  Future<void> Function()? _bleStopHost;
  String? _sessionToken;
  String? _pseudo;
  int _avatarId = 1;
  int _seq = 1;
  bool _historySaved = false;
  bool _manualClose = false;

  Future<void> hostBleMatch({
    required FrenchDictionary dictionary,
    required String pseudo,
    required int avatarId,
    required int totalRounds,
  }) async {
    await leave();
    final bridge = _ref.read(bleBridgeProvider);
    try {
      final session = await bridge.startHost(
        dictionary: dictionary,
        totalRounds: totalRounds,
        hostPseudo: pseudo,
      );
      _bleStopHost = session.stop;
      await _startSession(
        serverUri: Uri.parse('ble://local'),
        pseudo: pseudo,
        avatarId: avatarId,
        isBleHost: true,
        initialJoin: ProtocolMessage(
          type: MessageType.join,
          matchId: session.roomCode,
          seq: _seq++,
          payload: <String, dynamic>{
            'action': 'join',
            'pseudo': pseudo,
            'avatarId': avatarId,
          },
        ),
        transportFactory: (_) => session.localTransport,
      );
    } catch (e) {
      state = OnlineMatchUiState(
        transportState: TransportState.disconnected,
        errorMessage: e.toString(),
        now: DateTime.now().toUtc(),
      );
    }
  }

  Future<void> joinBleMatch({
    required DiscoveredBleHost device,
    required String pseudo,
    required int avatarId,
  }) async {
    await leave();
    final bridge = _ref.read(bleBridgeProvider);
    try {
      state = OnlineMatchUiState(
        transportState: TransportState.connecting,
        now: DateTime.now().toUtc(),
      );
      final transport = await bridge.connectToHost(device);
      await _startSession(
        serverUri: Uri.parse('ble://${device.id}'),
        pseudo: pseudo,
        avatarId: avatarId,
        initialJoin: ProtocolMessage(
          type: MessageType.join,
          matchId: 'BLE',
          seq: _seq++,
          payload: <String, dynamic>{
            'action': 'join',
            'pseudo': pseudo,
            'avatarId': avatarId,
          },
        ),
        transportFactory: (_) => transport,
      );
    } catch (e) {
      state = OnlineMatchUiState(
        transportState: TransportState.disconnected,
        errorMessage: 'Connexion Bluetooth impossible : $e',
        now: DateTime.now().toUtc(),
      );
    }
  }

  Future<void> hostWifiMatch({
    required FrenchDictionary dictionary,
    required String pseudo,
    required int avatarId,
    required int totalRounds,
    GameTransport Function(Uri)? transportFactory,
  }) async {
    await leave();
    final bridge = _ref.read(wifiBridgeProvider);
    try {
      final info = await bridge.startHost(
        dictionary: dictionary,
        totalRounds: totalRounds,
        hostPseudo: pseudo,
      );
      _wifiHostInfo = info;
      final localUri = Uri.parse('ws://127.0.0.1:${info.port}/ws');
      await _startSession(
        serverUri: localUri,
        pseudo: pseudo,
        avatarId: avatarId,
        wifiHostInfo: info,
        initialJoin: ProtocolMessage(
          type: MessageType.join,
          matchId: info.roomCode,
          seq: _seq++,
          payload: <String, dynamic>{
            'action': 'join',
            'pseudo': pseudo,
            'avatarId': avatarId,
          },
        ),
        transportFactory: transportFactory,
      );
    } catch (e) {
      state = OnlineMatchUiState(
        transportState: TransportState.disconnected,
        errorMessage: e.toString(),
        now: DateTime.now().toUtc(),
      );
    }
  }

  Future<void> createRoom({
    required Uri serverUri,
    required String pseudo,
    required int avatarId,
    required int totalRounds,
    GameTransport Function(Uri)? transportFactory,
  }) async {
    await _startSession(
      serverUri: serverUri,
      pseudo: pseudo,
      avatarId: avatarId,
      initialJoin: ProtocolMessage(
        type: MessageType.join,
        matchId: '',
        seq: _seq++,
        payload: <String, dynamic>{
          'action': 'create',
          'pseudo': pseudo,
          'avatarId': avatarId,
          'totalRounds': totalRounds,
        },
      ),
      transportFactory: transportFactory,
    );
  }

  Future<void> joinRoom({
    required Uri serverUri,
    required String roomCode,
    required String pseudo,
    required int avatarId,
    GameTransport Function(Uri)? transportFactory,
  }) async {
    final cleanCode = roomCode.trim().toUpperCase();
    await _startSession(
      serverUri: serverUri,
      pseudo: pseudo,
      avatarId: avatarId,
      initialJoin: ProtocolMessage(
        type: MessageType.join,
        matchId: cleanCode,
        seq: _seq++,
        payload: <String, dynamic>{
          'action': 'join',
          'pseudo': pseudo,
          'avatarId': avatarId,
        },
      ),
      transportFactory: transportFactory,
    );
  }

  Future<void> _startSession({
    required Uri serverUri,
    required String pseudo,
    required int avatarId,
    required ProtocolMessage initialJoin,
    WifiHostInfo? wifiHostInfo,
    bool isBleHost = false,
    GameTransport Function(Uri)? transportFactory,
  }) async {
    await leave(keepHost: wifiHostInfo != null || isBleHost);
    _manualClose = false;
    _historySaved = false;
    _serverUri = serverUri;
    _wifiHostInfo = wifiHostInfo;
    _pseudo = pseudo;
    _avatarId = avatarId;

    final transport =
        (transportFactory ?? (u) => WsGameTransport(u))(serverUri);
    _transport = transport;
    state = OnlineMatchUiState(
      transportState: TransportState.connecting,
      roomCode: initialJoin.matchId.isEmpty ? null : initialJoin.matchId,
      wifiHostInfo: wifiHostInfo,
      isBleHost: isBleHost,
      now: DateTime.now().toUtc(),
    );

    _stateSub = transport.state.listen((ts) {
      final cur = state;
      if (cur == null) return;
      state = OnlineMatchUiState(
        transportState: ts,
        snapshot: cur.snapshot,
        playerId: cur.playerId,
        roomCode: cur.roomCode,
        wifiHostInfo: cur.wifiHostInfo,
        isBleHost: cur.isBleHost,
        errorMessage: cur.errorMessage,
        infoMessage: cur.infoMessage,
        readySent: cur.readySent,
        now: cur.now,
      );
      if (ts == TransportState.disconnected &&
          !_manualClose &&
          serverUri.scheme != 'ble') {
        _scheduleReconnect(transportFactory);
      }
    });

    _msgSub = transport.messages.listen(_onMessage);

    try {
      await transport.connect();
      await transport.send(initialJoin);
      _startTimers();
    } catch (e) {
      state = OnlineMatchUiState(
        transportState: TransportState.disconnected,
        errorMessage: 'Connexion impossible : $e',
        now: DateTime.now().toUtc(),
      );
    }
  }

  void _onMessage(ProtocolMessage msg) {
    final cur = state;
    if (cur == null) return;
    final now = DateTime.now().toUtc();

    switch (msg.type) {
      case MessageType.snapshot:
        final snap = MatchSnapshot.fromJson(
          Map<String, dynamic>.from(msg.payload['snapshot'] as Map),
        );
        if (msg.payload['sessionToken'] is String) {
          _sessionToken = msg.payload['sessionToken'] as String;
        }
        if (!_historySaved &&
            (snap.status == MatchStatus.finished ||
                snap.status == MatchStatus.forfeited)) {
          _historySaved = true;
          _ref.read(localHistoryProvider.notifier).addMatch(snap);
        }
        state = OnlineMatchUiState(
          transportState: _transport?.currentState ?? cur.transportState,
          snapshot: snap,
          playerId: msg.playerId ?? cur.playerId,
          roomCode: snap.matchId,
          wifiHostInfo: cur.wifiHostInfo,
          isBleHost: cur.isBleHost,
          readySent: false,
          now: now,
        );
      case MessageType.event:
        final ev = msg.payload['event'] as String?;
        if (ev == 'pong') return;
        String? info;
        if (ev == 'penalty') {
          info = msg.payload['message'] as String?;
        } else if (ev == 'player_disconnected') {
          info = 'Adversaire déconnecté (délai de reconnexion : 60 s).';
        } else if (ev == 'player_reconnected') {
          info = 'Adversaire reconnecté.';
        } else if (ev == 'player_ready') {
          info = 'Un joueur est prêt pour la suite.';
        }
        state = OnlineMatchUiState(
          transportState: cur.transportState,
          snapshot: cur.snapshot,
          playerId: cur.playerId,
          roomCode: cur.roomCode,
          wifiHostInfo: cur.wifiHostInfo,
          isBleHost: cur.isBleHost,
          infoMessage: info ?? cur.infoMessage,
          readySent: cur.readySent,
          now: now,
        );
      case MessageType.error:
        state = OnlineMatchUiState(
          transportState: cur.transportState,
          snapshot: cur.snapshot,
          playerId: cur.playerId,
          roomCode: cur.roomCode,
          wifiHostInfo: cur.wifiHostInfo,
          isBleHost: cur.isBleHost,
          errorMessage: msg.payload['message'] as String? ?? 'Erreur serveur.',
          readySent: cur.readySent,
          now: now,
        );
      case MessageType.tiebreak_attempt:
        // Verdict immediat de la tentative de departage (§2 bis).
        final valid = msg.payload['valid'] == true;
        final verdict = (msg.payload['message'] as String?) ??
            (valid
                ? 'Mot valide : departage remporte.'
                : 'Mot non valide, continuez.');
        state = OnlineMatchUiState(
          transportState: cur.transportState,
          snapshot: cur.snapshot,
          playerId: cur.playerId,
          roomCode: cur.roomCode,
          wifiHostInfo: cur.wifiHostInfo,
          isBleHost: cur.isBleHost,
          infoMessage: verdict,
          readySent: cur.readySent,
          now: now,
        );
      case MessageType.tiebreak_start:
      case MessageType.tiebreak_result:
        // Le snapshot qui suit porte l'etat complet ; rien a afficher ici.
        return;
      case MessageType.join:
      case MessageType.ready:
      case MessageType.announce:
      case MessageType.pick:
      case MessageType.submit:
      case MessageType.ping:
        return;
    }
  }

  void _startTimers() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      final t = _transport;
      final cur = state;
      if (t != null &&
          t.currentState == TransportState.connected &&
          cur?.roomCode != null) {
        t.send(
          ProtocolMessage(
            type: MessageType.ping,
            matchId: cur!.roomCode!,
            seq: _seq++,
            playerId: cur.playerId,
          ),
        );
      }
    });

    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final cur = state;
      if (cur == null) return;
      state = OnlineMatchUiState(
        transportState: cur.transportState,
        snapshot: cur.snapshot,
        playerId: cur.playerId,
        roomCode: cur.roomCode,
        wifiHostInfo: cur.wifiHostInfo,
        isBleHost: cur.isBleHost,
        errorMessage: cur.errorMessage,
        infoMessage: cur.infoMessage,
        readySent: cur.readySent,
        now: DateTime.now().toUtc(),
      );
    });
  }

  Future<void> _scheduleReconnect(
    GameTransport Function(Uri)? transportFactory,
  ) async {
    final uri = _serverUri;
    final code = state?.roomCode;
    final pid = state?.playerId;
    final token = _sessionToken;
    if (uri == null || code == null || pid == null || token == null) return;

    await Future<void>.delayed(const Duration(seconds: 2));
    if (_manualClose) return;
    await _msgSub?.cancel();
    await _stateSub?.cancel();
    await _transport?.close();

    final nextTransport =
        (transportFactory ?? (u) => WsGameTransport(u))(uri);
    _transport = nextTransport;
    _msgSub = nextTransport.messages.listen(_onMessage);
    _stateSub = nextTransport.state.listen((ts) {
      final cur = state;
      if (cur == null) return;
      state = OnlineMatchUiState(
        transportState: ts,
        snapshot: cur.snapshot,
        playerId: cur.playerId,
        roomCode: cur.roomCode,
        wifiHostInfo: cur.wifiHostInfo,
        readySent: cur.readySent,
        now: DateTime.now().toUtc(),
      );
    });

    try {
      await nextTransport.connect();
      await nextTransport.send(
        ProtocolMessage(
          type: MessageType.join,
          matchId: code,
          seq: _seq++,
          playerId: pid,
          payload: <String, dynamic>{
            'pseudo': _pseudo ?? 'Joueur',
            'avatarId': _avatarId,
            'sessionToken': token,
          },
        ),
      );
    } catch (_) {
      // L'utilisateur peut reessayer manuellement ou revenir a l'accueil.
    }
  }

  Future<void> announce(LetterCategory category) async {
    await _sendAction(
      MessageType.announce,
      <String, dynamic>{'category': category.name},
    );
  }

  Future<void> pickLetter(String letter) async {
    await _sendAction(
      MessageType.pick,
      <String, dynamic>{'letter': letter},
    );
  }

  Future<void> submitWord(String word) async {
    await _sendAction(
      MessageType.submit,
      <String, dynamic>{'word': word},
    );
  }

  /// Abandon explicite (§2 bis) : le serveur applique le forfait du match.
  Future<void> forfeit() async {
    await _sendAction(
      MessageType.event,
      <String, dynamic>{'event': 'abandon'},
    );
  }

  Future<void> sendReady() async {
    final cur = state;
    if (cur == null) return;
    state = OnlineMatchUiState(
      transportState: cur.transportState,
      snapshot: cur.snapshot,
      playerId: cur.playerId,
      roomCode: cur.roomCode,
      readySent: true,
      now: cur.now,
    );
    await _sendAction(MessageType.ready, const <String, dynamic>{});
  }

  Future<void> _sendAction(
    MessageType type,
    Map<String, dynamic> payload,
  ) async {
    final t = _transport;
    final cur = state;
    if (t == null || cur?.roomCode == null) return;
    await t.send(
      ProtocolMessage(
        type: type,
        matchId: cur!.roomCode!,
        seq: _seq++,
        playerId: cur.playerId,
        payload: payload,
      ),
    );
  }

  Future<void> leave({bool keepHost = false}) async {
    _manualClose = true;
    _pingTimer?.cancel();
    _clockTimer?.cancel();
    _pingTimer = null;
    _clockTimer = null;
    final msgSub = _msgSub;
    final stateSub = _stateSub;
    final transport = _transport;
    _msgSub = null;
    _stateSub = null;
    _transport = null;
    _sessionToken = null;
    if (!keepHost && _wifiHostInfo != null) {
      _wifiHostInfo = null;
      await _ref.read(wifiBridgeProvider).stopHost();
    }
    if (!keepHost && _bleStopHost != null) {
      final stopBle = _bleStopHost;
      _bleStopHost = null;
      await stopBle?.call();
    }
    state = null;
    unawaited(msgSub?.cancel());
    unawaited(stateSub?.cancel());
    await transport?.close();
  }

  @override
  void dispose() {
    _manualClose = true;
    _pingTimer?.cancel();
    _clockTimer?.cancel();
    _msgSub?.cancel();
    _stateSub?.cancel();
    _transport?.close();
    super.dispose();
  }
}

final onlineMatchProvider =
    StateNotifierProvider<OnlineMatchController, OnlineMatchUiState?>((ref) {
  return OnlineMatchController(ref);
});
