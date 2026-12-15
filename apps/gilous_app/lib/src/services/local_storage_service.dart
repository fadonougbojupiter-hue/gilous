import 'dart:convert';

import 'package:gilous_engine/gilous_engine.dart';
import 'package:gilous_progress/gilous_progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sync_event.dart';

/// Persistance locale multiplateforme (Android, iOS, Windows, macOS, Web).
/// Utilise Drift/SQLite comme stockage principal, avec migration depuis SharedPreferences.
class LocalStorageService {
  static const String _kSettingsKey = 'gilous_settings_v1';
  static const String _kProfileKey = 'gilous_profile_v1';
  static const String _kHistoryKey = 'gilous_history_v1';
  static const String _kActiveMatchKey = 'gilous_active_match_v1';
  static const String _kMigrationDoneKey = 'gilous_migration_v1';
  static const String _kSyncEventsKey = 'gilous_sync_events_v1';

  /// Kinds de debloquage Drift (table unlocks) : theme / avatar.
  static const int unlockKindTheme = 1;
  static const int unlockKindAvatar = 2;

  static Set<int> _parseUnlockIds(Set<String> raw) {
    final out = <int>{};
    for (final entry in raw) {
      final parts = entry.split(':');
      if (parts.length == 2) {
        final id = int.tryParse(parts[1]);
        if (id != null) out.add(id);
      }
    }
    return out;
  }

  final ProgressDatabase _db = ProgressDatabase();
  SharedPreferences? _prefs;

  Future<SharedPreferences?> _getPrefs() async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      return _prefs;
    } catch (_) {
      return null;
    }
  }

  /// Effectue la migration SharedPreferences -> Drift une seule fois au premier lancement.
  Future<void> _maybeMigrate() async {
    final p = await _getPrefs();
    if (p == null) return;

    final done = p.getBool(_kMigrationDoneKey) ?? false;
    if (done) return;

    final profileJson = p.getString(_kProfileKey);
    final settingsJson = p.getString(_kSettingsKey);
    final historyJson = p.getString(_kHistoryKey);
    final activeMatchJson = p.getString(_kActiveMatchKey);

    await _db.migrateFromSharedPrefs(
      profileJson: profileJson,
      settingsJson: settingsJson,
      historyJson: historyJson,
      activeMatchJson: activeMatchJson,
    );

    await p.setBool(_kMigrationDoneKey, true);
  }

  Future<
    ({
      bool sounds,
      bool music,
      double soundVolume,
      double musicVolume,
      bool vibrations,
      bool highContrast,
    })
  >
  loadSettings() async {
    await _maybeMigrate();
    final p = await _getPrefs();
    final raw = p?.getString(_kSettingsKey);
    if (raw == null) {
      return (
        sounds: true,
        music: true,
        soundVolume: 1.0,
        musicVolume: 0.8,
        vibrations: true,
        highContrast: false,
      );
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return (
        sounds: map['sounds'] as bool? ?? true,
        music: map['music'] as bool? ?? true,
        soundVolume: (map['soundVolume'] as num?)?.toDouble() ?? 1.0,
        musicVolume: (map['musicVolume'] as num?)?.toDouble() ?? 0.8,
        vibrations: map['vibrations'] as bool? ?? true,
        highContrast: map['highContrast'] as bool? ?? false,
      );
    } catch (_) {
      return (
        sounds: true,
        music: true,
        soundVolume: 1.0,
        musicVolume: 0.8,
        vibrations: true,
        highContrast: false,
      );
    }
  }

  Future<void> saveSettings({
    required bool sounds,
    required bool music,
    required double soundVolume,
    required double musicVolume,
    required bool vibrations,
    required bool highContrast,
  }) async {
    await _maybeMigrate();
    final p = await _getPrefs();
    await p?.setString(
      _kSettingsKey,
      jsonEncode(<String, dynamic>{
        'sounds': sounds,
        'music': music,
        'soundVolume': soundVolume,
        'musicVolume': musicVolume,
        'vibrations': vibrations,
        'highContrast': highContrast,
      }),
    );
  }

  Future<PlayerProfile?> loadProfile() async {
    await _maybeMigrate();
    final profile = await _db.loadProfile();
    if (profile != null) {
      final themes = await _db.loadUnlockIds(unlockKindTheme);
      final avatars = await _db.loadUnlockIds(unlockKindAvatar);
      return profile.copyWith(
        unlockedThemeIds: _parseUnlockIds(themes),
        unlockedAvatarIds: _parseUnlockIds(avatars),
      );
    }
    // Fallback to shared_preferences if DB empty
    final p = await _getPrefs();
    final raw = p?.getString(_kProfileKey);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return PlayerProfile(
        pseudo: map['pseudo'] as String? ?? 'Joueur 1',
        avatarId: (map['avatarId'] as num?)?.toInt() ?? 1,
        frameId: 1,
        titleId: 1,
        themeId: (map['themeId'] as num?)?.toInt() ?? 0,
        xp: 0,
        level: 1,
        pr: 0,
        rank: PlayerRank.bronze,
        currentWinStreak: 0,
        bestWinStreak: 0,
        matchesPlayed: 0,
        matchesWon: 0,
        matchesLost: 0,
        bestScore: 0,
        bestWord: '',
        totalWordsFound: 0,
        totalTiebreakVictories: 0,
        unlockedThemeIds: const {},
        unlockedAvatarIds: const {},
        unlockedFrameIds: const {},
        unlockedTitleIds: const {},
        unlockedEffectIds: const {},
      );
    } catch (_) {
      return PlayerProfile(
        pseudo: 'Joueur 1',
        avatarId: 1,
        frameId: 1,
        titleId: 1,
        themeId: 0,
        xp: 0,
        level: 1,
        pr: 0,
        rank: PlayerRank.bronze,
        currentWinStreak: 0,
        bestWinStreak: 0,
        matchesPlayed: 0,
        matchesWon: 0,
        matchesLost: 0,
        bestScore: 0,
        bestWord: '',
        totalWordsFound: 0,
        totalTiebreakVictories: 0,
        unlockedThemeIds: const {},
        unlockedAvatarIds: const {},
        unlockedFrameIds: const {},
        unlockedTitleIds: const {},
        unlockedEffectIds: const {},
      );
    }
  }

  Future<void> saveProfile({
    required String pseudo,
    required int avatarId,
    int? themeId,
  }) async {
    await _maybeMigrate();
    final existing = await _db.loadProfile();
    final effectiveThemeId = themeId ?? existing?.themeId ?? 0;
    final p = await _getPrefs();
    await p?.setString(
      _kProfileKey,
      jsonEncode(<String, dynamic>{
        'pseudo': pseudo,
        'avatarId': avatarId,
        'themeId': effectiveThemeId,
      }),
    );
    if (existing != null) {
      await _db.saveProfile(
        existing.copyWith(
          pseudo: pseudo,
          avatarId: avatarId,
          themeId: effectiveThemeId,
        ),
      );
    } else {
      await _db.saveProfile(
        PlayerProfile(
          pseudo: pseudo,
          avatarId: avatarId,
          frameId: 1,
          titleId: 1,
          themeId: effectiveThemeId,
          xp: 0,
          level: 1,
          pr: 0,
          rank: PlayerRank.bronze,
          currentWinStreak: 0,
          bestWinStreak: 0,
          matchesPlayed: 0,
          matchesWon: 0,
          matchesLost: 0,
          bestScore: 0,
          bestWord: '',
          totalWordsFound: 0,
          totalTiebreakVictories: 0,
          unlockedThemeIds: const {},
          unlockedAvatarIds: const {},
          unlockedFrameIds: const {},
          unlockedTitleIds: const {},
          unlockedEffectIds: const {},
        ),
      );
    }
  }

  Future<List<MatchSnapshot>> loadHistory() async {
    await _maybeMigrate();
    final p = await _getPrefs();
    final raw = p?.getString(_kHistoryKey);
    if (raw == null) return const <MatchSnapshot>[];
    try {
      return parseHistoryJson(raw);
    } catch (_) {
      return const <MatchSnapshot>[];
    }
  }

  Future<void> saveHistory(List<MatchSnapshot> matches) async {
    await _maybeMigrate();
    final p = await _getPrefs();
    await p?.setString(_kHistoryKey, exportHistoryJson(matches));
  }

  Future<MatchSnapshot?> loadActiveMatch() async {
    await _maybeMigrate();
    final p = await _getPrefs();
    final raw = p?.getString(_kActiveMatchKey);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return MatchSnapshot.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveActiveMatch(MatchSnapshot? snapshot) async {
    await _maybeMigrate();
    final p = await _getPrefs();
    if (p == null) return;
    if (snapshot == null) {
      await p.remove(_kActiveMatchKey);
    } else {
      await p.setString(_kActiveMatchKey, jsonEncode(snapshot.toJson()));
    }
  }

  static String exportHistoryJson(List<MatchSnapshot> matches) {
    return const JsonEncoder.withIndent('  ').convert(<String, dynamic>{
      'format': 'gilous-history',
      'version': 1,
      'matches': matches.map((m) => m.toJson()).toList(),
    });
  }

  static List<MatchSnapshot> parseHistoryJson(String raw) {
    final decoded = jsonDecode(raw);
    final List<dynamic> list;
    if (decoded is List<dynamic>) {
      list = decoded;
    } else if (decoded is Map<String, dynamic> &&
        decoded['matches'] is List<dynamic>) {
      list = decoded['matches'] as List<dynamic>;
    } else {
      throw const FormatException('Format JSON historique invalide.');
    }
    return list
        .map((e) => MatchSnapshot.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<List<ChallengeProgress>> loadChallenges() async {
    await _maybeMigrate();
    return _db.loadChallenges();
  }

  Future<void> saveChallenge(ChallengeProgress challenge) async {
    await _maybeMigrate();
    await _db.saveChallenge(challenge);
  }

  Future<List<AchievementProgress>> loadAchievements() async {
    await _maybeMigrate();
    return _db.loadAchievements();
  }

  Future<void> saveAchievement(AchievementProgress achievement) async {
    await _maybeMigrate();
    await _db.saveAchievement(achievement);
  }

  Future<Set<String>> loadUnlockIds(int kind) async {
    await _maybeMigrate();
    return _db.loadUnlockIds(kind);
  }

  Future<void> saveUnlock({
    required int kind,
    required int rewardId,
    required DateTime unlockedAt,
  }) async {
    await _maybeMigrate();
    await _db.saveUnlock(
      kind: kind,
      rewardId: rewardId,
      unlockedAt: unlockedAt,
    );
  }

  Future<void> saveFullProfile(PlayerProfile profile) async {
    await _maybeMigrate();
    await _db.saveProfile(profile);
  }

  ProgressDatabase get db => _db;

  // --- File d'evenements de synchro (offline-first) ---
  // Source principale : Drift. Miroir SharedPreferences pour survivre au
  // redemarrage sur Web (stub memoire) : union par id_client a la lecture,
  // synced_at non nul l'emporte. Rien n'est supprime avant confirmation
  // serveur (markSyncEventSynced uniquement apres succes RPC).

  Future<void> enqueueSyncEvent(SyncEvent event) async {
    await _maybeMigrate();
    try {
      await _db.enqueueSyncEvent(
        idClient: event.idClient,
        payloadJson: jsonEncode(event.payload),
        createdAt: event.createdAt,
      );
    } catch (_) {}
    final mirror = await _loadSyncMirror();
    mirror.removeWhere((e) => e.idClient == event.idClient);
    mirror.add(event);
    await _saveSyncMirror(mirror);
  }

  Future<List<SyncEvent>> loadSyncEvents() async {
    await _maybeMigrate();
    final byId = <String, SyncEvent>{};
    try {
      for (final row in await _db.loadSyncEventRows()) {
        byId[row.idClient] = SyncEvent(
          idClient: row.idClient,
          payload: Map<String, dynamic>.from(
            jsonDecode(row.payloadJson) as Map,
          ),
          createdAt: row.createdAt,
          syncedAt: row.syncedAt,
          attempts: row.attempts,
        );
      }
    } catch (_) {}
    for (final e in await _loadSyncMirror()) {
      final existing = byId[e.idClient];
      if (existing == null) {
        byId[e.idClient] = e;
      } else if (existing.syncedAt == null && e.syncedAt != null) {
        byId[e.idClient] = existing.copyWith(
          syncedAt: e.syncedAt,
          attempts: e.attempts > existing.attempts
              ? e.attempts
              : existing.attempts,
        );
      }
    }
    final list = byId.values.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  Future<List<SyncEvent>> loadPendingSyncEvents() async {
    final all = await loadSyncEvents();
    return all.where((e) => !e.isSynced).toList();
  }

  Future<void> markSyncEventSynced(String idClient, DateTime at) async {
    await _maybeMigrate();
    try {
      await _db.markSyncEventSynced(idClient, at);
    } catch (_) {}
    final mirror = await _loadSyncMirror();
    for (var i = 0; i < mirror.length; i++) {
      if (mirror[i].idClient == idClient) {
        mirror[i] = mirror[i].copyWith(syncedAt: at);
      }
    }
    await _saveSyncMirror(mirror);
  }

  Future<void> incrementSyncEventAttempts(String idClient) async {
    await _maybeMigrate();
    try {
      await _db.incrementSyncEventAttempts(idClient);
    } catch (_) {}
    final mirror = await _loadSyncMirror();
    for (var i = 0; i < mirror.length; i++) {
      if (mirror[i].idClient == idClient) {
        mirror[i] = mirror[i].copyWith(attempts: mirror[i].attempts + 1);
      }
    }
    await _saveSyncMirror(mirror);
  }

  Future<List<SyncEvent>> _loadSyncMirror() async {
    final p = await _getPrefs();
    final raw = p?.getString(_kSyncEventsKey);
    if (raw == null) return <SyncEvent>[];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => SyncEvent.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return <SyncEvent>[];
    }
  }

  Future<void> _saveSyncMirror(List<SyncEvent> events) async {
    final p = await _getPrefs();
    await p?.setString(
      _kSyncEventsKey,
      jsonEncode(events.map((e) => e.toJson()).toList()),
    );
  }
}
