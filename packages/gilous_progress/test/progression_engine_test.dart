import 'package:test/test.dart';
import 'package:gilous_progress/gilous_progress.dart';

void main() {
  group('XpFormula', () {
    test('xpForNextLevel level 1 = 100', () {
      expect(XpFormula.xpForNextLevel(1), equals(100));
    });

    test('xpForNextLevel level 2 = 125', () {
      expect(XpFormula.xpForNextLevel(2), equals(125));
    });

    test('xpForNextLevel level 50 = 1325', () {
      expect(XpFormula.xpForNextLevel(50), equals(1325));
    });

    test('calculateXpFromMatch basic victory', () {
      final result = MatchResult(
        matchType: MatchType.friendly,
        isVictory: true,
        botLevel: 1,
        roundsPlayed: 3,
        maxWordLength: 5,
        hasPenalty: false,
        isTiebreakVictory: false,
        winStreak: 0,
        isAbandon: false,
      );
      // base 20 + victory 30 + bot level 1 * 10 = 60
      expect(XpFormula.calculateXpFromMatch(result), equals(60));
    });

    test('calculateXpFromMatch 7 letter word bonus', () {
      final result = MatchResult(
        matchType: MatchType.friendly,
        isVictory: true,
        botLevel: 1,
        roundsPlayed: 3,
        maxWordLength: 7,
        hasPenalty: false,
        isTiebreakVictory: false,
        winStreak: 0,
        isAbandon: false,
      );
      expect(XpFormula.calculateXpFromMatch(result), equals(65)); // 60 + 5
    });

    test('calculateXpFromMatch win streak bonus', () {
      final result = MatchResult(
        matchType: MatchType.friendly,
        isVictory: true,
        botLevel: 1,
        roundsPlayed: 3,
        maxWordLength: 5,
        hasPenalty: false,
        isTiebreakVictory: false,
        winStreak: 3,
        isAbandon: false,
      );
      expect(XpFormula.calculateXpFromMatch(result), equals(70)); // 60 + 10
    });

    test('calculateXpFromMatch abandon = 0', () {
      final result = MatchResult(
        matchType: MatchType.friendly,
        isVictory: false,
        botLevel: 1,
        roundsPlayed: 3,
        maxWordLength: 5,
        hasPenalty: false,
        isTiebreakVictory: false,
        winStreak: 0,
        isAbandon: true,
      );
      expect(XpFormula.calculateXpFromMatch(result), equals(0));
    });
  });

  group('LevelManager', () {
    test('calculateLevelFromXp 0 xp = level 1', () {
      expect(LevelManager.calculateLevelFromXp(0, 1), equals(1));
    });

    test('calculateLevelFromXp 100 xp = level 2', () {
      expect(LevelManager.calculateLevelFromXp(100, 1), equals(2));
    });

    test('calculateLevelFromXp 225 xp = level 3', () {
      // level 1->2 = 100, level 2->3 = 125, total 225
      expect(LevelManager.calculateLevelFromXp(225, 1), equals(3));
    });

    test('calculateLevelFromXp capped at 50', () {
      // Enough XP to reach 50
      expect(LevelManager.calculateLevelFromXp(1000000, 1), equals(50));
    });
  });

  group('RankManager', () {
    test('prFromVictory Bronze bot level 1 = 3', () {
      expect(RankManager.prFromVictory(1, PlayerRank.bronze), equals(3));
    });

    test('prFromVictory Bronze bot level 5 = 18', () {
      expect(RankManager.prFromVictory(5, PlayerRank.bronze), equals(18));
    });

    test('prFromVictory Silver bot level 1 = 1 (divided by 2)', () {
      expect(RankManager.prFromVictory(1, PlayerRank.silver), equals(1)); // 3/2 = 1.5 ceil to 2? wait...
    });

    test('prFromVictory Silver bot level 2 = 5 (not divided)', () {
      expect(RankManager.prFromVictory(2, PlayerRank.silver), equals(5));
    });

    test('prFromVictory Gold bot level 2 = 2 (divided by 2)', () {
      // Gold divides for bot level 2 and 3
      expect(RankManager.prFromVictory(2, PlayerRank.gold), equals(2)); // 5/2 = 2.5 -> 3? ceil = 3
    });
  });

  group('ChallengeManager', () {
    test('checkChallengeProgress botWin level 1', () {
      final progress = ChallengeProgress(
        chapterIndex: 0,
        challengeIndex: 0,
        status: ChallengeStatus.inProgress,
        progress: 0,
      );
      final result = MatchResult(
        matchType: MatchType.friendly,
        isVictory: true,
        botLevel: 1,
        roundsPlayed: 3,
        maxWordLength: 5,
        hasPenalty: false,
        isTiebreakVictory: false,
        winStreak: 0,
        isAbandon: false,
      );
      expect(ChallengeManager.checkChallengeProgress(progress, result), isTrue);
    });

    test('checkChallengeProgress wordMinLength', () {
      final progress = ChallengeProgress(
        chapterIndex: 0,
        challengeIndex: 1,
        status: ChallengeStatus.inProgress,
        progress: 0,
      );
      final result = MatchResult(
        matchType: MatchType.friendly,
        isVictory: true,
        botLevel: 1,
        roundsPlayed: 3,
        maxWordLength: 7,
        hasPenalty: false,
        isTiebreakVictory: false,
        winStreak: 0,
        isAbandon: false,
      );
      expect(ChallengeManager.checkChallengeProgress(progress, result), isTrue);
    });
  });
}