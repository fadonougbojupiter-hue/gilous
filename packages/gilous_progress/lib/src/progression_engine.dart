import '../gilous_progress.dart';

class XpFormula {
  static int xpForNextLevel(int currentLevel) {
    return ProgressionConfig.xpLevelUpBase +
        ProgressionConfig.xpLevelUpIncrement * (currentLevel - 1);
  }

  static int xpNeededForLevel(int targetLevel, int currentLevel) {
    int total = 0;
    for (int n = currentLevel; n < targetLevel; n++) {
      total += xpForNextLevel(n);
    }
    return total;
  }

  static int calculateXpFromMatch(MatchResult result) {
    int xp = ProgressionConfig.xpWinBase;

    if (result.isVictory) {
      xp += ProgressionConfig.xpWinVictory;
      if (result.isAgainstHuman) {
        xp += ProgressionConfig.xpWinAgainstHuman;
      } else if (result.botLevel > 0) {
        xp += ProgressionConfig.xpWinAgainstBot * result.botLevel;
      }
      if (result.maxWordLength == 7) {
        xp += ProgressionConfig.xpWinWord7;
      } else if (result.maxWordLength == 8) {
        xp += ProgressionConfig.xpWinWord8;
      } else if (result.maxWordLength == 9) {
        xp += ProgressionConfig.xpWinWord9;
      }
    }

    // Série de victoires
    if (result.winStreak >= 10) {
      xp += ProgressionConfig.xpWinStreak10;
    } else if (result.winStreak >= 5) {
      xp += ProgressionConfig.xpWinStreak5;
    } else if (result.winStreak >= 3) {
      xp += ProgressionConfig.xpWinStreak3;
    }

    if (result.isAbandon) {
      xp = ProgressionConfig.xpLossAbandon;
    }

    return xp;
  }
}

/// Anti-abus XP : miroir Dart pur de la regle appliquee cote serveur dans
/// apply_match_event (migration 20261216000000_xp_anti_abus.sql). Le serveur
/// fait foi pour le stockage ; ce miroir sert aux tests et au message
/// « plafond journalier atteint » de l'ecran Resultat (hors ligne).
class XpAntiAbuse {
  /// Pourcentage de rendement du match numero [matchNumberToday] (1-indexe).
  static int yieldPercentForMatch(int matchNumberToday) {
    if (matchNumberToday <= ProgressionConfig.xpYieldFullMatches) return 100;
    if (matchNumberToday <= ProgressionConfig.xpYield60Matches) return 60;
    if (matchNumberToday <= ProgressionConfig.xpYield30Matches) return 30;
    return 10;
  }

  /// XP creditee pour un match : rendement decroissant d'abord
  /// (division entiere), puis troncature au plafond journalier restant.
  /// Aucune penalite : le match reste valide, seule la recompense est bornee.
  static ({int creditedXp, int yieldPercent, bool capReached}) creditFor({
    required int rawXp,
    required int priorMatchesToday,
    required int xpCreditedToday,
  }) {
    final percent = yieldPercentForMatch(priorMatchesToday + 1);
    final afterYield = rawXp * percent ~/ 100;
    final remaining = ProgressionConfig.dailyXpCap - xpCreditedToday;
    final room = remaining > 0 ? remaining : 0;
    final credited = afterYield < room ? afterYield : room;
    return (
      creditedXp: credited,
      yieldPercent: percent,
      capReached: credited < afterYield,
    );
  }
}
class RankManager {
  static PlayerRank calculateRankFromPr(int pr) {
    PlayerRank current = PlayerRank.bronze;
    for (final rank in PlayerRank.values) {
      if (rank.prThreshold <= pr) {
        current = rank;
      } else {
        break;
      }
    }
    return current;
  }

  static int prFromVictory(int botLevel, PlayerRank currentRank) {
    final rankIdx = _getRankIndex(currentRank);
    if (rankIdx < 0) return 0;
    return _prForWin(ProgressionConfig.ranks[rankIdx], botLevel);
  }

  static int _getRankIndex(PlayerRank rank) {
    return PlayerRank.values.indexOf(rank);
  }

  static int _prForWin(RankConfig rank, int botLevel) {
    int base;
    switch (botLevel) {
      case 1:
        base = rank.prPerWinNivel1;
        break;
      case 2:
        base = rank.prPerWinNivel2;
        break;
      case 3:
        base = rank.prPerWinNivel3;
        break;
      case 4:
        base = rank.prPerWinNivel4;
        break;
      case 5:
        base = rank.prPerWinNivel5;
        break;
      default:
        base = 0;
    }

    // Vérifier si le bot est trop faible pour le rang actuel
    if (rank.prDivideByBotLevelBelow.contains(botLevel)) {
      return base ~/ 2;
    }

    return base;
  }
}

class LevelManager {
  static int calculateLevelFromXp(int xp, int currentLevel) {
    if (xp <= 0) return currentLevel;

    int level = currentLevel;
    while (true) {
      final needed = XpFormula.xpNeededForLevel(level + 1, level);
      if (xp >= needed) {
        xp -= needed;
        level++;
        if (level >= 50) break;
      } else {
        break;
      }
    }
    return level;
  }

  static int xpAtLevel(int level) {
    int total = 0;
    for (int n = 1; n < level; n++) {
      total += XpFormula.xpForNextLevel(n);
    }
    return total;
  }
}

class ChallengeManager {
  static bool checkChallengeProgress(
      ChallengeProgress progress, MatchResult result) {
    final config = ProgressionConfig.challenges.firstWhere((c) =>
        c.chapterIndex == progress.chapterIndex &&
        c.challengeIndex == progress.challengeIndex);

    if (config.conditionType == ChallengeConditionType.botWin) {
      if (config.conditionValue is List) {
        return (config.conditionValue as List).contains(result.botLevel);
      }
      return result.botLevel == config.conditionValue as int;
    } else if (config.conditionType == ChallengeConditionType.wordMinLength) {
      final minLen = config.conditionValue as int;
      return result.maxWordLength >= minLen;
    } else if (config.conditionType ==
        ChallengeConditionType.matchWithoutPenalty) {
      return !result.hasPenalty;
    } else if (config.conditionType == ChallengeConditionType.totalScore) {
      final score = config.conditionValue as int;
      return result.roundsPlayed >= score;
    } else if (config.conditionType == ChallengeConditionType.wordLength) {
      final length = config.conditionValue as int;
      return result.maxWordLength == length;
    } else if (config.conditionType == ChallengeConditionType.matchesWon) {
      final needed = config.conditionValue as int;
      return result.isVictory && result.roundsPlayed >= needed;
    } else if (config.conditionType == ChallengeConditionType.scoreMargin) {
      final margin = config.conditionValue as int;
      return result.isVictory && result.roundsPlayed > margin;
    } else if (config.conditionType == ChallengeConditionType.consecutiveWins) {
      final streak = config.conditionValue as int;
      return result.winStreak >= streak;
    } else if (config.conditionType == ChallengeConditionType.tiebreakVictory) {
      return result.isTiebreakVictory;
    }

    return false;
  }
}

class AchievementManager {
  static bool checkAchievementProgress(AchievementProgress progress,
      {int? currentXp,
      PlayerRank? currentRank,
      int? winStreak,
      bool? tiebreakVictory,
      Set<MatchType>? matchTypes,
      int? matchesLocalCount}) {
    final config =
        ProgressionConfig.achievements.firstWhere((a) => a.id == progress.id);

    if (progress.status == AchievementStatus.unlocked) return true;

    if (config.id == 'first_victory') {
      return winStreak != null && winStreak >= 1;
    } else if (config.id == 'nine_at_once') {
      return false;
    } else if (config.id == 'sharp pen') {
      return false;
    } else if (config.id == 'no_fault') {
      return tiebreakVictory != null && tiebreakVictory;
    } else if (config.id == 'bot_1_to_5') {
      return false;
    } else if (config.id == 'streak_3') {
      return winStreak != null && winStreak >= 3;
    } else if (config.id == 'streak_5') {
      return winStreak != null && winStreak >= 5;
    } else if (config.id == 'streak_10') {
      return winStreak != null && winStreak >= 10;
    } else if (config.id == 'cool_head') {
      return tiebreakVictory != null && tiebreakVictory;
    } else if (config.id == 'two_players') {
      return matchesLocalCount != null && matchesLocalCount >= 5;
    } else if (config.id == 'collector') {
      return false;
    }

    return false;
  }
}
