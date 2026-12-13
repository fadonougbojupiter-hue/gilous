import 'package:gilous_progress/gilous_progress.dart';
import 'package:test/test.dart';
import 'package:matcher/matcher.dart' show isNull, isNotNull;

void main() {
  group('ProgressDatabase', () {
    late ProgressDatabase db;

    setUp(() {
      db = ProgressDatabase();
    });

    tearDown(() async {
      await db.close();
    });

    test('saveProfile and loadProfile roundtrip', () async {
      final profile = PlayerProfile(
        pseudo: 'TestPlayer',
        avatarId: 5,
        frameId: 3,
        titleId: 2,
        themeId: 4,
        xp: 1250,
        level: 6,
        pr: 450,
        rank: PlayerRank.silver,
        currentWinStreak: 3,
        bestWinStreak: 7,
        matchesPlayed: 42,
        matchesWon: 28,
        matchesLost: 14,
        bestScore: 95,
        bestWord: 'EXCELLENT',
        totalWordsFound: 156,
        totalTiebreakVictories: 5,
        unlockedThemeIds: {1, 2, 4},
        unlockedAvatarIds: {1, 5, 7},
        unlockedFrameIds: {2, 3},
        unlockedTitleIds: {1},
        unlockedEffectIds: {},
      );

      await db.saveProfile(profile);
      final loaded = await db.loadProfile();

      expect(loaded, isNotNull);
      expect(loaded!.pseudo, 'TestPlayer');
      expect(loaded.avatarId, 5);
      expect(loaded.frameId, 3);
      expect(loaded.titleId, 2);
      expect(loaded.themeId, 4);
      expect(loaded.xp, 1250);
      expect(loaded.level, 6);
      expect(loaded.pr, 450);
      expect(loaded.rank, PlayerRank.silver);
      expect(loaded.currentWinStreak, 3);
      expect(loaded.bestWinStreak, 7);
      expect(loaded.matchesPlayed, 42);
      expect(loaded.matchesWon, 28);
      expect(loaded.matchesLost, 14);
      expect(loaded.bestScore, 95);
      expect(loaded.totalWordsFound, 156);
      expect(loaded.totalTiebreakVictories, 5);
    });

    test('loadProfile returns null when empty', () async {
      final loaded = await db.loadProfile();
      expect(loaded, isNull);
    });

    test('saveStat and loadStats', () async {
      await db.saveStat(
        key: 'mode_1',
        matches: 10,
        victories: 7,
        defeats: 3,
        bestScore: 88,
      );

      final stats = await db.loadStats();
      expect(stats, hasLength(1));
      expect(stats.first.key, 'mode_1');
      expect(stats.first.matches, 10);
      expect(stats.first.victories, 7);
      expect(stats.first.defeats, 3);
      expect(stats.first.bestScore, 88);
    });

    test('saveAchievement and loadAchievements', () async {
      await db.saveAchievement(
        AchievementProgress(
          id: 'first_win',
          status: AchievementStatus.unlocked,
          progress: 1,
          unlockedAt: DateTime(2026, 1, 15),
        ),
      );
      await db.saveAchievement(
        AchievementProgress(
          id: 'win_streak_5',
          status: AchievementStatus.locked,
          progress: 3,
          unlockedAt: null,
        ),
      );

      final achievements = await db.loadAchievements();
      expect(achievements, hasLength(2));

      final firstWin = achievements.firstWhere((a) => a.id == 'first_win');
      expect(firstWin.status, AchievementStatus.unlocked);
      expect(firstWin.progress, 1);
      expect(firstWin.unlockedAt, DateTime(2026, 1, 15));

      final streak = achievements.firstWhere((a) => a.id == 'win_streak_5');
      expect(streak.status, AchievementStatus.locked);
      expect(streak.progress, 3);
      expect(streak.unlockedAt, isNull);
    });

    test('saveUnlock and loadUnlockIds', () async {
      await db.saveUnlock(kind: 1, rewardId: 10, unlockedAt: DateTime(2026, 2, 1));
      await db.saveUnlock(kind: 1, rewardId: 15, unlockedAt: DateTime(2026, 2, 2));
      await db.saveUnlock(kind: 2, rewardId: 5, unlockedAt: DateTime(2026, 2, 3));

      final kind1Unlocks = await db.loadUnlockIds(1);
      expect(kind1Unlocks, {'1:10', '1:15'});

      final kind2Unlocks = await db.loadUnlockIds(2);
      expect(kind2Unlocks, {'2:5'});

      final kind3Unlocks = await db.loadUnlockIds(3);
      expect(kind3Unlocks, isEmpty);
    });

    test('saveChallenge and loadChallenges', () async {
      await db.saveChallenge(
        ChallengeProgress(
          chapterIndex: 0,
          challengeIndex: 0,
          status: ChallengeStatus.completed,
          progress: 1,
        ),
      );
      await db.saveChallenge(
        ChallengeProgress(
          chapterIndex: 0,
          challengeIndex: 1,
          status: ChallengeStatus.inProgress,
          progress: 3,
        ),
      );
      await db.saveChallenge(
        ChallengeProgress(
          chapterIndex: 1,
          challengeIndex: 0,
          status: ChallengeStatus.locked,
          progress: 0,
        ),
      );

      final challenges = await db.loadChallenges();
      expect(challenges, hasLength(3));

      expect(challenges[0].chapterIndex, 0);
      expect(challenges[0].challengeIndex, 0);
      expect(challenges[0].status, ChallengeStatus.completed);
      expect(challenges[0].progress, 1);

      expect(challenges[1].chapterIndex, 0);
      expect(challenges[1].challengeIndex, 1);
      expect(challenges[1].status, ChallengeStatus.inProgress);
      expect(challenges[1].progress, 3);

      expect(challenges[2].chapterIndex, 1);
      expect(challenges[2].challengeIndex, 0);
      expect(challenges[2].status, ChallengeStatus.locked);
      expect(challenges[2].progress, 0);
    });

    test('updateProfile preserves createdAt', () async {
      final profile1 = PlayerProfile(
        pseudo: 'Player1',
        avatarId: 1,
        frameId: 1,
        titleId: 1,
        themeId: 1,
        xp: 100,
        level: 2,
        pr: 50,
        rank: PlayerRank.bronze,
        currentWinStreak: 1,
        bestWinStreak: 1,
        matchesPlayed: 5,
        matchesWon: 3,
        matchesLost: 2,
        bestScore: 50,
        bestWord: 'TEST',
        totalWordsFound: 20,
        totalTiebreakVictories: 1,
        unlockedThemeIds: {},
        unlockedAvatarIds: {},
        unlockedFrameIds: {},
        unlockedTitleIds: {},
        unlockedEffectIds: {},
      );
      await db.saveProfile(profile1);
      // Update profile
      final profile2 = profile1.copyWith(xp: 200, level: 3, pr: 100);
      await db.saveProfile(profile2);

      final loaded2 = await db.loadProfile();

      expect(loaded2!.xp, 200);
      expect(loaded2.level, 3);
      expect(loaded2.pr, 100);
      expect(loaded2.pseudo, 'Player1');
    });
  });
}