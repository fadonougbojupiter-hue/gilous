import 'package:gilous_engine/gilous_engine.dart';
import 'package:gilous_progress/gilous_progress.dart';

import 'local_storage_service.dart';
import 'sync_event.dart';

/// Résultat de l'application d'une progression de fin de match.
class ProgressionResult {
  const ProgressionResult({
    required this.xpGain,
    required this.profile,
    required this.unlockedAchievements,
    this.dailyCapReached = false,
  });

  final int xpGain;
  final PlayerProfile profile;
  final List<AchievementProgress> unlockedAchievements;

  /// True si le plafond journalier serveur (1500 XP / 24 h) tronquerait
  /// l'XP de ce match (miroir local hors ligne, voir _antiAbuseFor).
  final bool dailyCapReached;
}

/// Calcule et applique la progression (XP, rang, succès, défis) d'une partie finie.
class ProgressionService {
  ProgressionService(this._storage);

  final LocalStorageService _storage;

  Future<ProgressionResult> applyMatchResult(
    MatchSnapshot snapshot,
    String playerId,
  ) async {
    final computed = await _computeProfile(snapshot, playerId);
    await _storage.saveFullProfile(computed.profile);
    // Offline-first : l'evenement (faits uniquement) est enfile meme hors
    // ligne ; SyncService le poussera au retour du reseau. Un echec ici ne
    // doit jamais casser la progression locale deja sauvegardee.
    try {
      final event = SyncEventFactory.eventFor(
        snapshot,
        playerId,
        pseudo: computed.profile.pseudo,
        winStreak: computed.profile.currentWinStreak,
      );
      await _storage.enqueueSyncEvent(event);
    } catch (_) {}
    final unlocked = await _checkAchievements(snapshot, playerId);
    await _checkChallenges(snapshot, playerId);
    return ProgressionResult(
      xpGain: computed.xpGain,
      profile: computed.profile,
      unlockedAchievements: unlocked,
      dailyCapReached: computed.dailyCapReached,
    );
  }

  Future<({PlayerProfile profile, int xpGain, bool dailyCapReached})> _computeProfile(
    MatchSnapshot snapshot,
    String playerId,
  ) async {
    final totalScores = snapshot.totalScores;
    final winnerId = snapshot.winnerId;
    final isVictory = winnerId == playerId;
    final isAbandon = snapshot.status == MatchStatus.forfeited;

    int maxWordLength = 0;
    bool hasPenalty = false;
    bool isTiebreakVictory = false;
    int wordsFound = 0;

    for (final round in snapshot.completedRounds) {
      final sub = round.submissionsByPlayer[playerId];
      if (sub != null && sub.normalizedWord != null) {
        wordsFound++;
        maxWordLength = max(maxWordLength, sub.normalizedWord!.length);
        if ((round.penaltiesByPlayer[playerId] ?? 0) > 0) hasPenalty = true;
      }
    }

    if (snapshot.tiebreak != null && snapshot.tiebreak!.winnerId == playerId) {
      isTiebreakVictory = true;
    }

    final roundsCount = snapshot.completedRounds.length;
    final currentProfile = await _storage.loadProfile();
    final winStreak = isVictory
        ? (currentProfile?.currentWinStreak ?? 0) + 1
        : 0;

    final matchResult = MatchResult(
      matchType: _matchType(snapshot.mode),
      isVictory: isVictory,
      botLevel: _botLevel(snapshot),
      roundsPlayed: roundsCount,
      maxWordLength: maxWordLength,
      hasPenalty: hasPenalty,
      isTiebreakVictory: isTiebreakVictory,
      winStreak: winStreak,
      isAbandon: isAbandon,
      isAgainstHuman: _isAgainstHuman(snapshot.mode),
    );

    final xpGain = XpFormula.calculateXpFromMatch(matchResult);
    final antiAbuse = await _antiAbuseFor(xpGain);
    final profile = currentProfile ?? _emptyProfile;
    final newXp = profile.xp + xpGain;
    final newLevel = LevelManager.calculateLevelFromXp(newXp, profile.level);
    final newPr = isVictory
        ? profile.pr +
              RankManager.prFromVictory(matchResult.botLevel, profile.rank)
        : profile.pr;
    final calculatedRank = RankManager.calculateRankFromPr(newPr);
    // Aucune retrogradation : garder le rang le plus eleve (Option A).
    final newRank = calculatedRank.rankIndex >= profile.rank.rankIndex
        ? calculatedRank
        : profile.rank;

    final newMatchesPlayed = profile.matchesPlayed + 1;
    final newMatchesWon = profile.matchesWon + (isVictory ? 1 : 0);
    final newMatchesLost =
        profile.matchesLost + (!isVictory && !isAbandon ? 1 : 0);
    final newBestScore = max(profile.bestScore, totalScores[playerId] ?? 0);

    var newBestWord = profile.bestWord;
    if (maxWordLength > profile.bestWord.length &&
        snapshot.completedRounds.isNotEmpty) {
      for (final round in snapshot.completedRounds) {
        final sub = round.submissionsByPlayer[playerId];
        if (sub != null &&
            sub.normalizedWord != null &&
            sub.normalizedWord!.length == maxWordLength) {
          newBestWord = sub.normalizedWord!;
          break;
        }
      }
    }

    return (
      profile: profile.copyWith(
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
        totalWordsFound: profile.totalWordsFound + wordsFound,
        totalTiebreakVictories:
            profile.totalTiebreakVictories + (isTiebreakVictory ? 1 : 0),
      ),
      xpGain: xpGain,
      dailyCapReached: antiAbuse.capReached,
    );
  }

  /// Miroir local (hors ligne) du plafond serveur : rejoue les evenements
  /// de la file des dernieres 24 h (hors is_test) pour savoir si le match
  /// courant serait tronque par le plafond. Le serveur fait foi au retour
  /// du reseau ; ce calcul ne sert qu'au message de l'ecran Resultat et ne
  /// modifie pas l'XP locale affichee.
  Future<({int creditedXp, int yieldPercent, bool capReached})> _antiAbuseFor(
    int rawXp,
  ) async {
    var priorMatches = 0;
    var xpToday = 0;
    try {
      final cutoff =
          DateTime.now().toUtc().subtract(const Duration(hours: 24));
      final events = (await _storage.loadSyncEvents())
          .where((e) =>
              e.payload['kind'] == 'match' &&
              e.payload['is_test'] != true &&
              e.createdAt.toUtc().isAfter(cutoff))
          .toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      for (final e in events) {
        final credit = XpAntiAbuse.creditFor(
          rawXp: _rawXpFromPayload(e.payload),
          priorMatchesToday: priorMatches,
          xpCreditedToday: xpToday,
        );
        priorMatches++;
        xpToday += credit.creditedXp;
      }
    } catch (_) {}
    return XpAntiAbuse.creditFor(
      rawXp: rawXp,
      priorMatchesToday: priorMatches,
      xpCreditedToday: xpToday,
    );
  }

  int _rawXpFromPayload(Map<String, dynamic> payload) {
    int asInt(Object? v) => v is num ? v.toInt() : 0;
    return XpFormula.calculateXpFromMatch(
      MatchResult(
        matchType: MatchType.friendly,
        isVictory: payload['result'] == 'win',
        botLevel: asInt(payload['bot_level']),
        roundsPlayed: asInt(payload['rounds']),
        maxWordLength: asInt(payload['max_word_length']),
        hasPenalty: payload['has_penalty'] == true,
        isTiebreakVictory: payload['is_tiebreak_victory'] == true,
        winStreak: asInt(payload['win_streak']),
        isAbandon: payload['result'] == 'abandon',
        isAgainstHuman: payload['is_against_human'] == true,
      ),
    );
  }

  Future<List<AchievementProgress>> _checkAchievements(
    MatchSnapshot snapshot,
    String playerId,
  ) async {
    final profile = await _storage.loadProfile();
    if (profile == null) return const <AchievementProgress>[];

    var achievements = await _storage.loadAchievements();
    if (achievements.isEmpty) {
      achievements = ProgressionConfig.achievements
          .map(
            (c) => AchievementProgress(
              id: c.id,
              status: AchievementStatus.locked,
              progress: 0,
            ),
          )
          .toList();
    }
    final winStreak = profile.currentWinStreak;
    final tiebreakVictory =
        snapshot.tiebreak != null && snapshot.tiebreak!.winnerId == playerId;

    final unlockedList = <AchievementProgress>[];
    for (final ach in achievements) {
      if (ach.status == AchievementStatus.unlocked) continue;
      if (!ProgressionConfig.achievements.any((c) => c.id == ach.id)) {
        continue;
      }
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
        final saved = ach.copyWith(
          status: AchievementStatus.unlocked,
          unlockedAt: DateTime.now(),
        );
        await _storage.saveAchievement(saved);
        unlockedList.add(saved);
      }
    }
    return unlockedList;
  }

  Future<void> _checkChallenges(MatchSnapshot snapshot, String playerId) async {
    final profile = await _storage.loadProfile();
    if (profile == null) return;

    final matchResult = MatchResult(
      matchType: _matchType(snapshot.mode),
      isVictory: snapshot.winnerId == playerId,
      botLevel: _botLevel(snapshot),
      roundsPlayed: snapshot.completedRounds.length,
      maxWordLength: _maxWordLength(snapshot, playerId),
      hasPenalty: _hasPenalty(snapshot, playerId),
      isTiebreakVictory:
          snapshot.tiebreak != null && snapshot.tiebreak!.winnerId == playerId,
      winStreak: profile.currentWinStreak,
      isAbandon: snapshot.status == MatchStatus.forfeited,
      isAgainstHuman: _isAgainstHuman(snapshot.mode),
    );

    final challenges = await _storage.loadChallenges();
    for (final ch in challenges) {
      if (!ProgressionConfig.challenges.any(
        (c) =>
            c.chapterIndex == ch.chapterIndex &&
            c.challengeIndex == ch.challengeIndex,
      )) {
        continue;
      }
      final config = ProgressionConfig.challenges.firstWhere(
        (c) =>
            c.chapterIndex == ch.chapterIndex &&
            c.challengeIndex == ch.challengeIndex,
      );
      if (ch.status == ChallengeStatus.completed) continue;
      final conditionMet = ChallengeManager.checkChallengeProgress(
        ch,
        matchResult,
      );
      if (conditionMet) {
        await _storage.saveChallenge(
          ch.copyWith(
            status: ChallengeStatus.completed,
            progress: config.challengeIndex + 1,
          ),
        );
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
      if ((round.penaltiesByPlayer[playerId] ?? 0) > 0) return true;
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

  /// Niveau reel du bot d'apres le snapshot (pseudo 'Bot (niveau N)') ;
  /// 0 hors mode bot (aucun bonus bot ni PR dans XpFormula/RankManager).
  int _botLevel(MatchSnapshot snapshot) =>
      SyncEventFactory.botLevelOf(snapshot) ?? 0;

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
