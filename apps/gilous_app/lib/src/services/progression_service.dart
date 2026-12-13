import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gilous_engine/gilous_engine.dart';
import 'package:gilous_progress/gilous_progress.dart';

/// Calcule et applique la progression (XP, rang, succès, défis) d'une partie finie.
class ProgressionService {
  ProgressionService(this._storage);

  final LocalStorageService _storage;

  Future<void> applyMatchResult(
    MatchSnapshot snapshot,
    String playerId,
  ) async {
    await _storage.saveFullProfile(await _computeProfile(snapshot, playerId));
    await _checkAchievements(snapshot, playerId);
    await _checkChallenges(snapshot, playerId);
  }

  Future<PlayerProfile> _computeProfile(
    MatchSnapshot snapshot,
    String playerId,
  ) async {
    final totalScores = snapshot.totalScores;
    final winnerId = snapshot.winnerId;
    final isVictory = winnerId == playerId;
    final isDraw = snapshot.isDraw;
    final isAbandon = snapshot.status == MatchStatus.forfeited;

    int maxWordLength = 0;
    bool hasPenalty = false;
    bool isTiebreakVictory = false;

    for (final round in snapshot.completedRounds) {
      final sub = round.submissionsByPlayer[playerId];
      if (sub != null && sub.normalizedWord != null) {
        maxWordLength = max(maxWordLength, sub.normalizedWord!.length);
        if (round.penaltiesByPlayer[playerId] ?? 0 > 0) hasPenalty = true;
      }
    }

    if (snapshot.tiebreak != null &&
        snapshot.tiebreak!.winnerId == playerId) {
      isTiebreakVictory = true;
    }

    final roundsCount = snapshot.completedRounds.length;
    final currentProfile = await _storage.loadProfile();
    final winStreak =
        (currentProfile?.currentWinStreak ?? 0) + (isVictory ? 1 : 0);

    final matchResult = MatchResult(
      matchType: _matchType(snapshot.mode),
      isVictory: isVictory,
      botLevel: _botLevel(snapshot.mode),
      roundsPlayed: roundsCount,
      maxWordLength: maxWordLength,
      hasPenalty: hasPenalty,
      isTiebreakVictory: isTiebreakVictory,
      winStreak: winStreak,
      isAbandon: isAbandon,
      isAgainstHuman: _isAgainstHuman(snapshot.mode),
    );

    final xpGain = XpFormula.calculateXpFromMatch(matchResult);
    final profile = currentProfile ?? _emptyProfile;
    final newXp = profile.xp + xpGain;
    final newLevel = LevelManager.calculateLevelFromXp(newXp, profile.level);
    final newPr = isVictory
        ? profile.pr +
            RankManager.prFromVictory(matchResult.botLevel, profile.rank)
        : profile.pr;
    final newRank = RankManager.calculateRankFromPr(newPr);

    final newMatchesPlayed = profile.matchesPlayed + 1;
    final newMatchesWon = profile.matchesWon + (isVictory ? 1 : 0);
    final newMatchesLost =
        profile.matchesLost + (!isVictory && !isAbandon ? 1 : 0);
    final newBestScore = max(profile.bestScore, totalScores[playerId] ?? 0);

    final newBestWord = profile.bestWord;
    if (maxWordLength > profile.bestWord.length &&
        snapshot.completedRounds.isNotEmpty) {
      final sub = snapshot.completedRounds.last.submissionsByPlayer[playerId];
      if (sub != null &&
          sub.normalizedWord != null &&
          sub.normalizedWord!.length == maxWordLength) {
        newBestWord = sub.normalizedWord!;
      }
    }

    return profile.copyWith(
      xp: newXp,
      level: newLevel,
      pr: newPr,
      rank: newRank,
      currentWinStreak: winStreak,
      bestWinStreak: max(profile.bestWinStreak, winStreak),
      matchesPlayed: newMatchesPlayed,
      matchesWon: newMatchesWon,
      matchesLost: newMatchesLost,
      bestScore: newBestScore,
      bestWord: newBestWord,
      totalWordsFound: profile.totalWordsFound + 1,
      totalTiebreakVictories:
          profile.totalTiebreakVictories + (isTiebreakVictory ? 1 : 0),
    );
  }

  Future<void> _checkAchievements(
    MatchSnapshot snapshot,
    String playerId,
  ) async {
    final profile = await _storage.loadProfile();
    if (profile == null) return;

    final achievements = await _storage.loadAchievements();
    final winnerId = snapshot.winnerId;
    final isVictory = winnerId == playerId;
    final winStreak = profile.currentWinStreak;
    final tiebreakVictory =
        snapshot.tiebreak != null &&
        snapshot.tiebreak!.winnerId == playerId;

    for (final ach in achievements) {
      if (ach.status == AchievementStatus.unlocked) continue;
      final unlocked = AchievementManager.checkAchievementProgress(
        ach,
        currentXp: profile.xp,
        currentRank: profile.rank,
        winStreak: winStreak,
        tiebreakVictory: tiebreakVictory,
        matchTypes: <MatchType>{_matchType(snapshot.mode)},
        matchesLocalCount: profile.matchesPlayed,
      );
      if (unlocked) {
        await _storage.saveAchievement(ach.copyWith(
          status: AchievementStatus.unlocked,
          unlockedAt: DateTime.now(),
        ));
      }
    }
  }

  Future<void> _checkChallenges(
    MatchSnapshot snapshot,
    String playerId,
  ) async {
    final profile = await _storage.loadProfile();
    if (profile == null) return;

    final matchResult = MatchResult(
      matchType: _matchType(snapshot.mode),
      isVictory: snapshot.winnerId == playerId,
      botLevel: _botLevel(snapshot.mode),
      roundsPlayed: snapshot.completedRounds.length,
      maxWordLength: _maxWordLength(snapshot, playerId),
      hasPenalty: _hasPenalty(snapshot, playerId),
      isTiebreakVictory:
          snapshot.tiebreak != null &&
          snapshot.tiebreak!.winnerId == playerId,
      winStreak: profile.currentWinStreak + (snapshot.winnerId == playerId ? 1 : 0),
      isAbandon: snapshot.status == MatchStatus.forfeited,
      isAgainstHuman: _isAgainstHuman(snapshot.mode),
    );

    final challenges = await _storage.loadChallenges();
    for (final ch in challenges) {
      final config = ProgressionConfig.challenges.firstWhere(
        (c) => c.chapterIndex == ch.chapterIndex && c.challengeIndex == ch.challengeIndex,
      );
      if (ch.status == ChallengeStatus.completed) continue;
      final conditionMet = ChallengeManager.checkChallengeProgress(ch, matchResult);
      if (conditionMet) {
        await _storage.saveChallenge(ch.copyWith(
          status: ChallengeStatus.completed,
          progress: config.challengeIndex + 1,
        ));
      } else {
        await _storage.saveChallenge(ch.copyWith(progress: 1));
      }
    }
  }

  int _maxWordLength(MatchSnapshot snapshot, String playerId) {
    int maxLen = 0;
    for (final round in snapshot.completedRounds) {
      final sub = round.submissionsByPlayer[playerId];
      if (sub != null && sub.normalizedWord != null) {
        maxLen = max(maxLen, sub.normalizedWord!.length);
      }
    }
    return maxLen;
  }

  bool _hasPenalty(MatchSnapshot snapshot, String playerId) {
    for (final round in snapshot.completedRounds) {
      if (round.penaltiesByPlayer[playerId] ?? 0 > 0) return true;
    }
    return false;
  }

  int max(int a, int b) => a > b ? a : b;

  MatchType _matchType(MatchMode mode) {
    switch (mode) {
      case MatchMode.localPassAndPlay:
        return MatchType.friendlyHuman;
      case MatchMode.internet:
        return MatchType.tournament;
      case MatchMode.wifiLocal:
        return MatchType.friendlyHuman;
      case MatchMode.bluetooth:
        return MatchType.friendlyHuman;
    }
  }

  int _botLevel(MatchMode mode) => 1;

  bool _isAgainstHuman(MatchMode mode) =>
      mode != MatchMode.localPassAndPlay &&
      mode != MatchMode.wifiLocal &&
      mode != MatchMode.bluetooth;

  static final PlayerProfile _emptyProfile = PlayerProfile(
    pseudo: 'Joueur 1',
    avatarId: 1,
    frameId: 1,
    titleId: 1,
    themeId: 1,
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
