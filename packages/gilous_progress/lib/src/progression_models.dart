library gilous_progress.models;

enum PlayerRank {
  bronze(1, 'Bronze', 0),
  silver(2, 'Argent', 500),
  gold(3, 'Or', 2000),
  platinum(4, 'Platine', 6000),
  diamond(5, 'Diamant', 15000),
  legend(6, 'Légende', 35000);

  const PlayerRank(this.rankIndex, this.label, this.prThreshold);
  final int rankIndex;
  final String label;
  final int prThreshold;
}

enum MatchType {
  friendly,
  ranked,
  challenge,
  friendlyHuman,
  tournament,
}

enum ChallengeStatus {
  locked,
  inProgress,
  completed,
}

enum AchievementStatus {
  locked,
  unlocked,
}

class MatchResult {
  const MatchResult({
    required this.matchType,
    required this.isVictory,
    required this.botLevel,
    required this.roundsPlayed,
    required this.maxWordLength,
    required this.hasPenalty,
    required this.isTiebreakVictory,
    required this.winStreak,
    required this.isAbandon,
    this.isAgainstHuman = false,
    this.isTournament = false,
    this.tournamentDifficulty = 1,
    this.tournamentWon = false,
  });

  final MatchType matchType;
  final bool isVictory;
  final int botLevel;
  final int roundsPlayed;
  final int maxWordLength;
  final bool hasPenalty;
  final bool isTiebreakVictory;
  final int winStreak;
  final bool isAbandon;
  final bool isAgainstHuman;
  final bool isTournament;
  final int tournamentDifficulty;
  final bool tournamentWon;
}

class ChallengeProgress {
  const ChallengeProgress({
    required this.chapterIndex,
    required this.challengeIndex,
    required this.status,
    required this.progress,
  });

  final int chapterIndex;
  final int challengeIndex;
  final ChallengeStatus status;
  final int progress;

  ChallengeProgress copyWith({
    int? chapterIndex,
    int? challengeIndex,
    ChallengeStatus? status,
    int? progress,
  }) {
    return ChallengeProgress(
      chapterIndex: chapterIndex ?? this.chapterIndex,
      challengeIndex: challengeIndex ?? this.challengeIndex,
      status: status ?? this.status,
      progress: progress ?? this.progress,
    );
  }
}

class AchievementProgress {
  const AchievementProgress({
    required this.id,
    required this.status,
    required this.progress,
    this.unlockedAt,
  });

  final String id;
  final AchievementStatus status;
  final int progress;
  final DateTime? unlockedAt;

  AchievementProgress copyWith({
    String? id,
    AchievementStatus? status,
    int? progress,
    DateTime? unlockedAt,
  }) {
    return AchievementProgress(
      id: id ?? this.id,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      unlockedAt: unlockedAt ?? this.unlockedAt,
    );
  }
}

class PlayerProfile {
  const PlayerProfile({
    required this.pseudo,
    required this.avatarId,
    required this.frameId,
    required this.titleId,
    required this.themeId,
    required this.xp,
    required this.level,
    required this.pr,
    required this.rank,
    required this.currentWinStreak,
    required this.bestWinStreak,
    required this.matchesPlayed,
    required this.matchesWon,
    required this.matchesLost,
    required this.bestScore,
    required this.bestWord,
    required this.totalWordsFound,
    required this.totalTiebreakVictories,
    required this.unlockedThemeIds,
    required this.unlockedAvatarIds,
    required this.unlockedFrameIds,
    required this.unlockedTitleIds,
    required this.unlockedEffectIds,
  });

  final String pseudo;
  final int avatarId;
  final int frameId;
  final int titleId;
  final int themeId;
  final int xp;
  final int level;
  final int pr;
  final PlayerRank rank;
  final int currentWinStreak;
  final int bestWinStreak;
  final int matchesPlayed;
  final int matchesWon;
  final int matchesLost;
  final int bestScore;
  final String bestWord;
  final int totalWordsFound;
  final int totalTiebreakVictories;
  final Set<int> unlockedThemeIds;
  final Set<int> unlockedAvatarIds;
  final Set<int> unlockedFrameIds;
  final Set<int> unlockedTitleIds;
  final Set<int> unlockedEffectIds;

  double get winRate => matchesPlayed > 0 ? matchesWon / matchesPlayed : 0.0;

  PlayerProfile copyWith({
    String? pseudo,
    int? avatarId,
    int? frameId,
    int? titleId,
    int? themeId,
    int? xp,
    int? level,
    int? pr,
    PlayerRank? rank,
    int? currentWinStreak,
    int? bestWinStreak,
    int? matchesPlayed,
    int? matchesWon,
    int? matchesLost,
    int? bestScore,
    String? bestWord,
    int? totalWordsFound,
    int? totalTiebreakVictories,
    Set<int>? unlockedThemeIds,
    Set<int>? unlockedAvatarIds,
    Set<int>? unlockedFrameIds,
    Set<int>? unlockedTitleIds,
    Set<int>? unlockedEffectIds,
  }) {
    return PlayerProfile(
      pseudo: pseudo ?? this.pseudo,
      avatarId: avatarId ?? this.avatarId,
      frameId: frameId ?? this.frameId,
      titleId: titleId ?? this.titleId,
      themeId: themeId ?? this.themeId,
      xp: xp ?? this.xp,
      level: level ?? this.level,
      pr: pr ?? this.pr,
      rank: rank ?? this.rank,
      currentWinStreak: currentWinStreak ?? this.currentWinStreak,
      bestWinStreak: bestWinStreak ?? this.bestWinStreak,
      matchesPlayed: matchesPlayed ?? this.matchesPlayed,
      matchesWon: matchesWon ?? this.matchesWon,
      matchesLost: matchesLost ?? this.matchesLost,
      bestScore: bestScore ?? this.bestScore,
      bestWord: bestWord ?? this.bestWord,
      totalWordsFound: totalWordsFound ?? this.totalWordsFound,
      totalTiebreakVictories:
          totalTiebreakVictories ?? this.totalTiebreakVictories,
      unlockedThemeIds: unlockedThemeIds ?? this.unlockedThemeIds,
      unlockedAvatarIds: unlockedAvatarIds ?? this.unlockedAvatarIds,
      unlockedFrameIds: unlockedFrameIds ?? this.unlockedFrameIds,
      unlockedTitleIds: unlockedTitleIds ?? this.unlockedTitleIds,
      unlockedEffectIds: unlockedEffectIds ?? this.unlockedEffectIds,
    );
  }
}

class PlayerStats {
  const PlayerStats({
    required this.byMode,
    required this.byBotLevel,
  });

  final Map<MatchType, ModeStats> byMode;
  final Map<int, BotLevelStats> byBotLevel;
}

class ModeStats {
  const ModeStats({
    required this.matches,
    required this.victories,
    required this.bestScore,
  });

  final int matches;
  final int victories;
  final int bestScore;
}

class BotLevelStats {
  const BotLevelStats({
    required this.matches,
    required this.victories,
    required this.defeats,
    required this.bestScore,
  });

  final int matches;
  final int victories;
  final int defeats;
  final int bestScore;
}
