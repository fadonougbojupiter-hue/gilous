library gilous_progress.database_web;

import 'progression_models.dart';

/// Stub Web de ProgressDatabase : Drift natif (dart:ffi) est indisponible
/// sur le Web. Meme API publique, stockage en memoire de session.
/// Sur natif (dart.library.io), la vraie base Drift est utilisee.
class StatRow {
  const StatRow({
    required this.key,
    required this.matches,
    required this.victories,
    required this.defeats,
    required this.bestScore,
  });

  final String key;
  final int matches;
  final int victories;
  final int defeats;
  final int bestScore;
}

class SyncEventRow {
  const SyncEventRow({
    required this.idClient,
    required this.payloadJson,
    required this.createdAt,
    this.syncedAt,
    this.attempts = 0,
  });

  final String idClient;
  final String payloadJson;
  final DateTime createdAt;
  final DateTime? syncedAt;
  final int attempts;
}

class ProgressDatabase {
  ProgressDatabase();

  ProgressDatabase.withExecutor(dynamic executor);

  int get schemaVersion => 2;

  final List<SyncEventRow> _syncEvents = [];

  PlayerProfile? _profile;
  final Map<String, AchievementProgress> _achievements = {};
  final Map<String, ChallengeProgress> _challenges = {};
  final Set<String> _unlocks = {};
  final List<StatRow> _stats = [];

  Future<PlayerProfile?> loadProfile() async => _profile;

  Future<void> saveProfile(PlayerProfile profile) async {
    _profile = profile;
  }

  Future<void> saveStat({
    required String key,
    required int matches,
    required int victories,
    required int defeats,
    required int bestScore,
  }) async {
    _stats.removeWhere((s) => s.key == key);
    _stats.add(StatRow(
      key: key,
      matches: matches,
      victories: victories,
      defeats: defeats,
      bestScore: bestScore,
    ));
  }

  Future<List<StatRow>> loadStats() async => List.of(_stats);

  Future<List<AchievementProgress>> loadAchievements() async {
    return _achievements.values.toList();
  }

  Future<void> saveAchievement(AchievementProgress achievement) async {
    _achievements[achievement.id] = achievement;
  }

  Future<Set<String>> loadUnlockIds(int kind) async {
    return _unlocks.where((u) => u.startsWith('$kind:')).toSet();
  }

  Future<void> saveUnlock({
    required int kind,
    required int rewardId,
    required DateTime unlockedAt,
  }) async {
    _unlocks.add('$kind:$rewardId');
  }

  Future<List<ChallengeProgress>> loadChallenges() async {
    final list = _challenges.values.toList();
    list.sort((a, b) {
      final c = a.chapterIndex.compareTo(b.chapterIndex);
      return c != 0 ? c : a.challengeIndex.compareTo(b.challengeIndex);
    });
    return list;
  }

  Future<void> saveChallenge(ChallengeProgress challenge) async {
    _challenges['${challenge.chapterIndex}:${challenge.challengeIndex}'] =
        challenge;
  }

  Future<void> enqueueSyncEvent({
    required String idClient,
    required String payloadJson,
    required DateTime createdAt,
  }) async {
    _syncEvents.removeWhere((e) => e.idClient == idClient);
    _syncEvents.add(SyncEventRow(
      idClient: idClient,
      payloadJson: payloadJson,
      createdAt: createdAt,
    ));
  }

  Future<List<SyncEventRow>> loadSyncEventRows() async =>
      List.of(_syncEvents);

  Future<void> markSyncEventSynced(String idClient, DateTime at) async {
    final i = _syncEvents.indexWhere((e) => e.idClient == idClient);
    if (i < 0) return;
    final e = _syncEvents[i];
    _syncEvents[i] = SyncEventRow(
      idClient: e.idClient,
      payloadJson: e.payloadJson,
      createdAt: e.createdAt,
      syncedAt: at,
      attempts: e.attempts,
    );
  }

  Future<void> incrementSyncEventAttempts(String idClient) async {
    final i = _syncEvents.indexWhere((e) => e.idClient == idClient);
    if (i < 0) return;
    final e = _syncEvents[i];
    _syncEvents[i] = SyncEventRow(
      idClient: e.idClient,
      payloadJson: e.payloadJson,
      createdAt: e.createdAt,
      syncedAt: e.syncedAt,
      attempts: e.attempts + 1,
    );
  }

  Future<void> migrateFromSharedPrefs({
    String? profileJson,
    String? settingsJson,
    String? historyJson,
    String? activeMatchJson,
  }) async {}

  Future<void> close() async {}
}
