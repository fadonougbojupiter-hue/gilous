library gilous_progress.database;


import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:gilous_progress/gilous_progress.dart';

part 'database.g.dart';

class ProfileRows extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get pseudo => text().withDefault(const Constant('Joueur 1'))();
  IntColumn get avatarId => integer().withDefault(const Constant(1))();
  IntColumn get frameId => integer().withDefault(const Constant(1))();
  IntColumn get titleId => integer().withDefault(const Constant(1))();
  IntColumn get themeId => integer().withDefault(const Constant(1))();
  IntColumn get xp => integer().withDefault(const Constant(0))();
  IntColumn get level => integer().withDefault(const Constant(1))();
  IntColumn get pr => integer().withDefault(const Constant(0))();
  TextColumn get rank => text().withDefault(const Constant('Bronze'))();
  IntColumn get currentWinStreak => integer().withDefault(const Constant(0))();
  IntColumn get bestWinStreak => integer().withDefault(const Constant(0))();
  IntColumn get matchesPlayed => integer().withDefault(const Constant(0))();
  IntColumn get matchesWon => integer().withDefault(const Constant(0))();
  IntColumn get matchesLost => integer().withDefault(const Constant(0))();
  IntColumn get bestScore => integer().withDefault(const Constant(0))();
  IntColumn get bestWordLength => integer().withDefault(const Constant(0))();
  IntColumn get totalWordsFound => integer().withDefault(const Constant(0))();
  IntColumn get totalTiebreakVictories => integer().withDefault(const Constant(0))();
  RealColumn get winRate => real().withDefault(const Constant(0.0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class StatRows extends Table {
  TextColumn get key => text()();
  IntColumn get matches => integer().withDefault(const Constant(0))();
  IntColumn get victories => integer().withDefault(const Constant(0))();
  IntColumn get defeats => integer().withDefault(const Constant(0))();
  IntColumn get bestScore => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>>? get primaryKey => {key};
}

class AchievementRows extends Table {
  TextColumn get id => text()();
  IntColumn get status => integer().withDefault(const Constant(0))();
  IntColumn get progress => integer().withDefault(const Constant(0))();
  DateTimeColumn get unlockedAt => dateTime().nullable()();

  @override
  Set<Column<Object>>? get primaryKey => {id};
}

class UnlockRows extends Table {
  TextColumn get id => text()();
  IntColumn get kind => integer()();
  IntColumn get rewardId => integer()();
  BoolColumn get unlocked => boolean().withDefault(const Constant(false))();
  DateTimeColumn get unlockedAt => dateTime().nullable()();

  @override
  Set<Column<Object>>? get primaryKey => {id};
}

class ChallengeRows extends Table {
  IntColumn get chapterIndex => integer()();
  IntColumn get challengeIndex => integer()();
  IntColumn get status => integer().withDefault(const Constant(0))();
  IntColumn get progress => integer().withDefault(const Constant(0))();
  DateTimeColumn get completedAt => dateTime().nullable()();

  @override
  Set<Column<Object>>? get primaryKey => {chapterIndex, challengeIndex};
}

class SyncEventRows extends Table {
  TextColumn get idClient => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get syncedAt => dateTime().nullable()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>>? get primaryKey => {idClient};
}

@DriftDatabase(tables: [
  ProfileRows,
  StatRows,
  AchievementRows,
  UnlockRows,
  ChallengeRows,
  SyncEventRows,
])
class ProgressDatabase extends _$ProgressDatabase {
  ProgressDatabase() : super(_open());

  ProgressDatabase.withExecutor(super.e);

  static QueryExecutor _open() => NativeDatabase.memory();

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(syncEventRows);
          }
        },
      );

  // --- Profile ---

  Future<PlayerProfile?> loadProfile() async {
    final rows = await select(profileRows).get();
    if (rows.isEmpty) return null;
    final row = rows.first;
    return _rowToProfile(row);
  }

  Future<void> saveProfile(PlayerProfile profile) async {
    final companion = ProfileRowsCompanion(
      pseudo: Value(profile.pseudo),
      avatarId: Value(profile.avatarId),
      frameId: Value(profile.frameId),
      titleId: Value(profile.titleId),
      themeId: Value(profile.themeId),
      xp: Value(profile.xp),
      level: Value(profile.level),
      pr: Value(profile.pr),
      rank: Value(profile.rank.label),
      currentWinStreak: Value(profile.currentWinStreak),
      bestWinStreak: Value(profile.bestWinStreak),
      matchesPlayed: Value(profile.matchesPlayed),
      matchesWon: Value(profile.matchesWon),
      matchesLost: Value(profile.matchesLost),
      bestScore: Value(profile.bestScore),
      bestWordLength: Value(profile.bestWord.length),
      totalWordsFound: Value(profile.totalWordsFound),
      totalTiebreakVictories: Value(profile.totalTiebreakVictories),
      winRate: Value(profile.winRate),
      updatedAt: Value(DateTime.now()),
    );

    final existing = await select(profileRows).getSingleOrNull();
    if (existing != null) {
      await (update(profileRows)..where((t) => t.id.equals(existing.id)))
          .write(companion.copyWith(id: const Value.absent(), createdAt: const Value.absent()));
    } else {
      await into(profileRows).insert(companion);
    }
  }

  PlayerProfile _rowToProfile(ProfileRow row) {
    final rank = PlayerRank.values.firstWhere(
      (r) => r.label == row.rank,
      orElse: () => PlayerRank.bronze,
    );
    return PlayerProfile(
      pseudo: row.pseudo,
      avatarId: row.avatarId,
      frameId: row.frameId,
      titleId: row.titleId,
      themeId: row.themeId,
      xp: row.xp,
      level: row.level,
      pr: row.pr,
      rank: rank,
      currentWinStreak: row.currentWinStreak,
      bestWinStreak: row.bestWinStreak,
      matchesPlayed: row.matchesPlayed,
      matchesWon: row.matchesWon,
      matchesLost: row.matchesLost,
      bestScore: row.bestScore,
      bestWord: '',
      totalWordsFound: row.totalWordsFound,
      totalTiebreakVictories: row.totalTiebreakVictories,
      unlockedThemeIds: const {},
      unlockedAvatarIds: const {},
      unlockedFrameIds: const {},
      unlockedTitleIds: const {},
      unlockedEffectIds: const {},
    );
  }

  // --- Stats ---

  Future<void> saveStat({
    required String key,
    required int matches,
    required int victories,
    required int defeats,
    required int bestScore,
  }) async {
    await into(statRows).insertOnConflictUpdate(
      StatRowsCompanion(
        key: Value(key),
        matches: Value(matches),
        victories: Value(victories),
        defeats: Value(defeats),
        bestScore: Value(bestScore),
      ),
    );
  }

  Future<List<StatRow>> loadStats() => select(statRows).get();

  // --- Achievements ---

  Future<List<AchievementProgress>> loadAchievements() async {
    final rows = await select(achievementRows).get();
    return rows
        .map(
          (r) => AchievementProgress(
            id: r.id,
            status: r.status == 1
                ? AchievementStatus.unlocked
                : AchievementStatus.locked,
            progress: r.progress,
            unlockedAt: r.unlockedAt,
          ),
        )
        .toList();
  }

  Future<void> saveAchievement(AchievementProgress achievement) async {
    await into(achievementRows).insertOnConflictUpdate(
      AchievementRowsCompanion(
        id: Value(achievement.id),
        status: Value(achievement.status == AchievementStatus.unlocked ? 1 : 0),
        progress: Value(achievement.progress),
        unlockedAt: Value(achievement.unlockedAt),
      ),
    );
  }

  // --- Unlocks ---

  Future<Set<String>> loadUnlockIds(int kind) async {
    final rows = await (select(unlockRows)
          ..where((t) => t.kind.equals(kind) & t.unlocked.equals(true)))
        .get();
    return rows.map((r) => '${r.kind}:${r.rewardId}').toSet();
  }

  Future<void> saveUnlock({
    required int kind,
    required int rewardId,
    required DateTime unlockedAt,
  }) async {
    final id = '$kind:$rewardId';
    await into(unlockRows).insertOnConflictUpdate(
      UnlockRowsCompanion(
        id: Value(id),
        kind: Value(kind),
        rewardId: Value(rewardId),
        unlocked: const Value(true),
        unlockedAt: Value(unlockedAt),
      ),
    );
  }

  // --- Challenges ---

  Future<List<ChallengeProgress>> loadChallenges() async {
    final rows = await (select(challengeRows)
          ..orderBy([
            (t) => OrderingTerm.asc(t.chapterIndex),
            (t) => OrderingTerm.asc(t.challengeIndex),
          ]))
        .get();
    return rows
        .map(
          (r) => ChallengeProgress(
            chapterIndex: r.chapterIndex,
            challengeIndex: r.challengeIndex,
            status: switch (r.status) {
              2 => ChallengeStatus.completed,
              1 => ChallengeStatus.inProgress,
              _ => ChallengeStatus.locked,
            },
            progress: r.progress,
          ),
        )
        .toList();
  }

  Future<void> saveChallenge(ChallengeProgress challenge) async {
    final statusInt = switch (challenge.status) {
      ChallengeStatus.completed => 2,
      ChallengeStatus.inProgress => 1,
      ChallengeStatus.locked => 0,
    };
    await into(challengeRows).insertOnConflictUpdate(
      ChallengeRowsCompanion(
        chapterIndex: Value(challenge.chapterIndex),
        challengeIndex: Value(challenge.challengeIndex),
        status: Value(statusInt),
        progress: Value(challenge.progress),
        completedAt: Value(
          challenge.status == ChallengeStatus.completed
              ? DateTime.now()
              : null,
        ),
      ),
    );
  }

  // --- Sync events (offline-first) ---

  Future<void> enqueueSyncEvent({
    required String idClient,
    required String payloadJson,
    required DateTime createdAt,
  }) async {
    await into(syncEventRows).insertOnConflictUpdate(
      SyncEventRowsCompanion(
        idClient: Value(idClient),
        payloadJson: Value(payloadJson),
        createdAt: Value(createdAt),
      ),
    );
  }

  Future<List<SyncEventRow>> loadSyncEventRows() =>
      select(syncEventRows).get();

  Future<void> markSyncEventSynced(String idClient, DateTime at) async {
    await (update(syncEventRows)..where((t) => t.idClient.equals(idClient)))
        .write(SyncEventRowsCompanion(syncedAt: Value(at)));
  }

  Future<void> incrementSyncEventAttempts(String idClient) async {
    final row = await (select(syncEventRows)
          ..where((t) => t.idClient.equals(idClient)))
        .getSingleOrNull();
    if (row == null) return;
    await (update(syncEventRows)..where((t) => t.idClient.equals(idClient)))
        .write(SyncEventRowsCompanion(attempts: Value(row.attempts + 1)));
  }

  // --- Migration from SharedPreferences ---

  Future<void> migrateFromSharedPrefs({
    String? profileJson,
    String? settingsJson,
    String? historyJson,
    String? activeMatchJson,
  }) async {}
}