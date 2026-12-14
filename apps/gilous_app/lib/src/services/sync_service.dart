import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:gilous_progress/gilous_progress.dart';

import 'auth_service.dart';
import 'local_storage_service.dart';
import 'sync_event.dart';

enum SyncStatus { unavailable, guest, pending, syncing, synced, error }

class SyncUiState {
  const SyncUiState({
    this.status = SyncStatus.guest,
    this.pendingCount = 0,
    this.lastSyncedAt,
    this.message = '',
  });

  final SyncStatus status;
  final int pendingCount;
  final DateTime? lastSyncedAt;
  final String message;

  String get label {
    switch (status) {
      case SyncStatus.unavailable:
        return 'Service indisponible';
      case SyncStatus.guest:
        return pendingCount > 0
            ? 'Invité — $pendingCount partie(s) en attente de rattachement'
            : 'Mode invité (hors ligne)';
      case SyncStatus.pending:
        return 'En attente de synchronisation ($pendingCount)';
      case SyncStatus.syncing:
        return 'Synchronisation en cours…';
      case SyncStatus.synced:
        return 'Synchronisé';
      case SyncStatus.error:
        return 'Erreur de synchronisation — nouvel essai possible';
    }
  }

  SyncUiState copyWith({
    SyncStatus? status,
    int? pendingCount,
    DateTime? lastSyncedAt,
    String? message,
  }) =>
      SyncUiState(
        status: status ?? this.status,
        pendingCount: pendingCount ?? this.pendingCount,
        lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
        message: message ?? this.message,
      );
}

/// Passerelle réseau vers Supabase (injectable pour les tests hors ligne).
abstract class SyncGateway {
  /// Appelle le RPC `apply_match_event` ; renvoie le profil serveur à jour.
  Future<Map<String, dynamic>?> applyEvent(Map<String, dynamic> payload);

  /// Relit la ligne `profiles` de l'utilisateur connecté.
  Future<Map<String, dynamic>?> fetchProfile();
}

class SupabaseSyncGateway implements SyncGateway {
  SupabaseSyncGateway(this._auth);
  final AuthService _auth;

  @override
  Future<Map<String, dynamic>?> applyEvent(
    Map<String, dynamic> payload,
  ) async {
    final client = _auth.client;
    if (client == null) throw StateError('Supabase indisponible');
    final res = await client.rpc(
      'apply_match_event',
      params: <String, dynamic>{'p_event': payload},
    );
    if (res is Map) return Map<String, dynamic>.from(res);
    return null;
  }

  @override
  Future<Map<String, dynamic>?> fetchProfile() async {
    final client = _auth.client;
    final uid = _auth.currentUserId;
    if (client == null || uid == null) return null;
    final row = await client
        .from('profiles')
        .select()
        .eq('id', uid)
        .maybeSingle();
    if (row == null) return null;
    return Map<String, dynamic>.from(row);
  }
}

/// Synchronisation offline-first : pousse les événements locaux non
/// synchronisés (Drift) vers `apply_match_event`, puis réconcilie le profil
/// serveur avec la base locale. Ne lève jamais : en cas d'échec réseau, les
/// événements restent en attente (`synced_at = null`) et seront renvoyés ;
/// le serveur refuse un `id_client` déjà appliqué (pas de double crédit).
class SyncService {
  SyncService({
    required LocalStorageService storage,
    required AuthService auth,
    required SyncGateway gateway,
    this.onReconciled,
  })  : _storage = storage,
        _auth = auth,
        _gateway = gateway {
    _authSub = _auth.onAuthStateChange.listen((_) {
      unawaited(syncNow());
    });
  }

  final LocalStorageService _storage;
  final AuthService _auth;
  final SyncGateway _gateway;

  /// Appelé après une réconciliation réussie (ex. rafraîchir l'UI profil).
  final Future<void> Function()? onReconciled;

  final ValueNotifier<SyncUiState> state =
      ValueNotifier<SyncUiState>(const SyncUiState());

  StreamSubscription<dynamic>? _authSub;
  bool _syncing = false;

  void dispose() {
    _authSub?.cancel();
    state.dispose();
  }

  void _set(SyncUiState next) => state.value = next;

  Future<void> refreshPendingCount() async {
    try {
      final pending = await _storage.loadPendingSyncEvents();
      if (!_auth.isConfigured) {
        _set(state.value.copyWith(
          status: SyncStatus.unavailable,
          pendingCount: pending.length,
        ));
      } else if (!_auth.isSignedIn) {
        _set(state.value.copyWith(
          status: SyncStatus.guest,
          pendingCount: pending.length,
        ));
      } else if (state.value.status != SyncStatus.syncing) {
        _set(state.value.copyWith(
          status: pending.isEmpty ? SyncStatus.synced : SyncStatus.pending,
          pendingCount: pending.length,
        ));
      }
    } catch (_) {}
  }

  /// Tente de pousser tous les événements en attente puis de réconcilier.
  /// Sûr à appeler hors ligne : échoue proprement, rien n'est perdu.
  Future<void> syncNow() async {
    if (_syncing) return;
    if (!_auth.isConfigured) {
      await refreshPendingCount();
      return;
    }
    if (!_auth.isSignedIn) {
      await refreshPendingCount();
      return;
    }
    _syncing = true;
    try {
      final pending = await _storage.loadPendingSyncEvents();
      _set(state.value.copyWith(
        status: SyncStatus.syncing,
        pendingCount: pending.length,
      ));
      for (final event in pending) {
        try {
          await _gateway.applyEvent(event.payload);
          await _storage.markSyncEventSynced(
            event.idClient,
            DateTime.now(),
          );
        } catch (_) {
          await _storage.incrementSyncEventAttempts(event.idClient);
          final remaining = await _storage.loadPendingSyncEvents();
          _set(state.value.copyWith(
            status: SyncStatus.error,
            pendingCount: remaining.length,
            message: 'Réseau indisponible, nouvel essai possible.',
          ));
          return;
        }
      }
      // Lot poussé : le profil serveur fait foi (réconciliation max).
      Map<String, dynamic>? serverProfile;
      try {
        serverProfile = await _gateway.fetchProfile();
      } catch (_) {
        serverProfile = null;
      }
      if (serverProfile != null) {
        await reconcileWithServer(serverProfile);
      }
      _set(state.value.copyWith(
        status: SyncStatus.synced,
        pendingCount: 0,
        lastSyncedAt: DateTime.now(),
        message: '',
      ));
    } catch (_) {
      _set(state.value.copyWith(status: SyncStatus.error));
    } finally {
      _syncing = false;
    }
  }

  /// Fusionne le profil serveur dans le profil local sans jamais écraser
  /// une progression supérieure par une inférieure (max élément par élément).
  Future<void> reconcileWithServer(Map<String, dynamic> server) async {
    final local = await _storage.loadProfile();
    if (local == null) return;
    final merged = mergeProfiles(local, server);
    await _storage.saveFullProfile(merged);
    await onReconciled?.call();
  }

  static PlayerProfile mergeProfiles(
    PlayerProfile local,
    Map<String, dynamic> server,
  ) {
    int sInt(String key, int fallback) =>
        (server[key] as num?)?.toInt() ?? fallback;
    final xp = local.xp > sInt('xp', 0) ? local.xp : sInt('xp', 0);
    final pr = local.pr > sInt('pr', 0) ? local.pr : sInt('pr', 0);
    final level =
        local.level > sInt('level', 1) ? local.level : sInt('level', 1);
    final serverBestWord = server['best_word'] as String? ?? '';
    final bestWord = serverBestWord.length > local.bestWord.length
        ? serverBestWord
        : local.bestWord;
    final serverPseudo = server['pseudo'] as String?;
    final serverStreak = sInt('current_win_streak', 0);
    return local.copyWith(
      pseudo: (serverPseudo != null && serverPseudo.isNotEmpty)
          ? serverPseudo
          : local.pseudo,
      xp: xp,
      level: level,
      pr: pr,
      rank: RankManager.calculateRankFromPr(pr),
      currentWinStreak: sInt('xp', 0) >= local.xp
          ? serverStreak
          : local.currentWinStreak,
      bestWinStreak: local.bestWinStreak > sInt('best_win_streak', 0)
          ? local.bestWinStreak
          : sInt('best_win_streak', 0),
      matchesPlayed: local.matchesPlayed > sInt('matches', 0)
          ? local.matchesPlayed
          : sInt('matches', 0),
      matchesWon: local.matchesWon > sInt('wins', 0)
          ? local.matchesWon
          : sInt('wins', 0),
      matchesLost: local.matchesLost > sInt('losses', 0)
          ? local.matchesLost
          : sInt('losses', 0),
      bestScore: local.bestScore > sInt('best_score', 0)
          ? local.bestScore
          : sInt('best_score', 0),
      bestWord: bestWord,
    );
  }

  /// Rattachement d'un profil invité à un compte connecté (confirmation
  /// faite par l'UI avant l'appel). Pour les profils antérieurs à la synchro
  /// (aucun événement local), rejoue l'historique local : un événement par
  /// match, plafonné à 200. Idempotent côté serveur via `id_client`.
  Future<bool> linkGuestProgress() async {
    if (!_auth.isSignedIn) return false;
    try {
      final existing = await _storage.loadSyncEvents();
      final profile = await _storage.loadProfile();
      if (existing.isEmpty &&
          profile != null &&
          profile.matchesPlayed > 0) {
        final history = await _storage.loadHistory();
        var streak = 0;
        var count = 0;
        for (final snapshot in history) {
          if (count >= 200) break;
          final human = snapshot.players.firstWhere(
            (p) => !p.pseudo.startsWith('Bot ('),
            orElse: () => snapshot.players.first,
          );
          final won = snapshot.winnerId == human.id;
          streak = won ? streak + 1 : 0;
          final event = SyncEventFactory.eventFor(
            snapshot,
            human.id,
            pseudo: profile.pseudo,
            winStreak: streak,
          );
          await _storage.enqueueSyncEvent(event);
          count++;
        }
        if (count == 0) {
          // Profil sans historique exploitable : un événement synthétique
          // portant les faits connus (crédit partiel, jamais de perte locale
          // grâce à la réconciliation max).
          final payload = <String, dynamic>{
            'id_client': newClientId(),
            'kind': 'match',
            'pseudo': profile.pseudo,
            'mode': 'local',
            'result': profile.matchesWon > 0 ? 'win' : 'draw',
            'score': profile.bestScore,
            'rounds': 1,
            'max_word_length': profile.bestWord.length,
            'best_word': profile.bestWord,
            'has_penalty': false,
            'penalties': 0,
            'bot_level': 0,
            'is_against_human': false,
            'win_streak': profile.currentWinStreak,
            'is_tiebreak_victory': false,
            'played_at': DateTime.now().toUtc().toIso8601String(),
          };
          await _storage.enqueueSyncEvent(SyncEvent(
            idClient: payload['id_client'] as String,
            payload: payload,
            createdAt: DateTime.now(),
          ));
        }
      }
    } catch (_) {
      // La synchro ci-dessous signalera l'état réel.
    }
    await syncNow();
    return true;
  }
}
