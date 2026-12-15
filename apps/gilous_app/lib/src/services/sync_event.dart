import 'dart:math';

import 'package:gilous_engine/gilous_engine.dart';

/// Événement de fin de partie destiné à la synchro Supabase (offline-first).
/// Ne contient que des FAITS (mode, score, résultat...) : jamais d'XP brute,
/// le serveur recalcule XP/niveau/rang via `apply_match_event`.
class SyncEvent {
  const SyncEvent({
    required this.idClient,
    required this.payload,
    required this.createdAt,
    this.syncedAt,
    this.attempts = 0,
  });

  final String idClient;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final DateTime? syncedAt;
  final int attempts;

  bool get isSynced => syncedAt != null;

  SyncEvent copyWith({DateTime? syncedAt, int? attempts}) => SyncEvent(
        idClient: idClient,
        payload: payload,
        createdAt: createdAt,
        syncedAt: syncedAt ?? this.syncedAt,
        attempts: attempts ?? this.attempts,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id_client': idClient,
        'payload': payload,
        'created_at': createdAt.toIso8601String(),
        'synced_at': syncedAt?.toIso8601String(),
        'attempts': attempts,
      };

  factory SyncEvent.fromJson(Map<String, dynamic> json) => SyncEvent(
        idClient: json['id_client'] as String,
        payload: Map<String, dynamic>.from(json['payload'] as Map),
        createdAt: DateTime.parse(json['created_at'] as String),
        syncedAt: json['synced_at'] == null
            ? null
            : DateTime.parse(json['synced_at'] as String),
        attempts: (json['attempts'] as num?)?.toInt() ?? 0,
      );
}

/// Génère un UUID v4 aléatoire (sans dépendance supplémentaire).
String newClientId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
  bytes[8] = (bytes[8] & 0x3f) | 0x80; // variante RFC 4122
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
      '${hex.substring(20, 32)}';
}

/// Construit le payload d'événement d'une partie terminée.
class SyncEventFactory {
  const SyncEventFactory._();

  static String modeLabel(MatchSnapshot snapshot) {
    final hasBot =
        snapshot.players.any((p) => p.pseudo.startsWith('Bot ('));
    if (hasBot) return 'bot';
    switch (snapshot.mode) {
      case MatchMode.localPassAndPlay:
        return 'local';
      case MatchMode.wifiLocal:
        return 'wifi';
      case MatchMode.bluetooth:
        return 'ble';
      case MatchMode.internet:
        return 'internet';
    }
  }

  /// Niveau reel du bot (1-5) encode dans le pseudo du joueur bot
  /// ('Bot (niveau N)', cree dans app_state.startLocalMatch a partir du
  /// niveau selectionne dans setup_match_screen). Retourne null hors mode
  /// bot. L'ancien format 'Bot (N)' est accepte pour les snapshots legacy.
  static int? botLevelOf(MatchSnapshot snapshot) {
    for (final player in snapshot.players) {
      if (!player.pseudo.startsWith('Bot (')) continue;
      final m = RegExp(r'niveau (\d+)').firstMatch(player.pseudo) ??
          RegExp(r'Bot \((\d+)\)').firstMatch(player.pseudo);
      final level = int.tryParse(m?.group(1) ?? '');
      if (level != null) return level.clamp(1, 5);
      return 1;
    }
    return null;
  }

  /// Faits extraits d'un snapshot pour [playerId]. [winStreak] est la série
  /// de victoires APRÈS ce match (même valeur que celle utilisée en local).
  static Map<String, dynamic> payloadFor(
    MatchSnapshot snapshot,
    String playerId, {
    required String pseudo,
    required int winStreak,
    int? botLevel,
    String? idClient,
  }) {
    var maxWordLength = 0;
    var bestWord = '';
    var penalties = 0;
    for (final round in snapshot.completedRounds) {
      final sub = round.submissionsByPlayer[playerId];
      final word = sub?.normalizedWord;
      if (word != null && word.length > maxWordLength) {
        maxWordLength = word.length;
        bestWord = word;
      }
      penalties += round.penaltiesByPlayer[playerId] ?? 0;
    }
    final isAbandon = snapshot.status == MatchStatus.forfeited;
    final String result;
    if (isAbandon) {
      result = 'abandon';
    } else if (snapshot.winnerId == playerId) {
      result = 'win';
    } else if (snapshot.winnerId == null) {
      result = 'draw';
    } else {
      result = 'loss';
    }
    final mode = modeLabel(snapshot);
    return <String, dynamic>{
      'id_client': idClient ?? newClientId(),
      'kind': 'match',
      'pseudo': pseudo,
      'mode': mode,
      'result': result,
      'score': snapshot.totalScores[playerId] ?? 0,
      'rounds': snapshot.completedRounds.length,
      'max_word_length': maxWordLength,
      'best_word': bestWord,
      'has_penalty': penalties > 0,
      'penalties': penalties,
      'bot_level': mode == 'bot' ? (botLevel ?? botLevelOf(snapshot) ?? 1) : null,
      'is_against_human': mode == 'internet',
      'win_streak': winStreak,
      'is_tiebreak_victory':
          snapshot.tiebreak?.winnerId == playerId,
      'played_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  static SyncEvent eventFor(
    MatchSnapshot snapshot,
    String playerId, {
    required String pseudo,
    required int winStreak,
    int? botLevel,
  }) {
    final payload = payloadFor(
      snapshot,
      playerId,
      pseudo: pseudo,
      winStreak: winStreak,
      botLevel: botLevel,
    );
    return SyncEvent(
      idClient: payload['id_client'] as String,
      payload: payload,
      createdAt: DateTime.now(),
    );
  }
}
