class ProgressionConfig {
  // XP
  static const int xpWinBase = 20;
  static const int xpWinVictory = 30;
  static const int xpWinAgainstBot = 10;
  static const int xpWinAgainstHuman = 40;
  static const int xpWinWord7 = 5;
  static const int xpWinWord8 = 10;
  static const int xpWinWord9 = 25;
  static const int xpWinStreak3 = 10;
  static const int xpWinStreak5 = 20;
  static const int xpWinStreak10 = 40;
  static const int xpLossAbandon = 0;
  static const int xpLevelUpBase = 100;
  static const int xpLevelUpIncrement = 25;

  // Anti-abus XP (miroir SQL : migration 20261216000000_xp_anti_abus.sql).
  // Plafond journalier sur fenetre glissante de 24 h, matchs hors test
  // uniquement (is_test exclus du plafond et du comptage).
  static const int dailyXpCap = 1500;
  // Rendement decroissant selon le numero du match dans la journee
  // (1-indexe) : matchs 1-5 = 100 %, 6-10 = 60 %, 11-20 = 30 %, au-dela 10 %.
  // Le coefficient s'applique AVANT le plafond journalier.
  static const int xpYieldFullMatches = 5;
  static const int xpYield60Matches = 10;
  static const int xpYield30Matches = 20;

  // Bareme PR/rang Option A (miroir SQL : compute_rank, migration
  // 20261217000000_bareme_pr_rang_option_a.sql).
  static const int rankBronzeMin = 0;
  static const int rankSilverMin = 500;
  static const int rankGoldMin = 2000;
  static const int rankPlatinumMin = 6000;
  static const int rankDiamondMin = 15000;
  static const int rankLegendMin = 35000;

  // Rangs Bronze à Légende. Les rangs ont un indice (1..6).
  static const List<RankConfig> ranks = [
    RankConfig(
      name: 'Bronze',
      rankIndex: 1,
      prThreshold: 0,
      prPerWinNivel1: 3,
      prPerWinNivel2: 5,
      prPerWinNivel3: 8,
      prPerWinNivel4: 12,
      prPerWinNivel5: 18,
      prDivideByBotLevelBelow: [],
      prThresholds: [500],
      prBotLevelRequiredForLegend: 10,
    ),
    RankConfig(
      name: 'Argent',
      rankIndex: 2,
      prThreshold: 500,
      prPerWinNivel1: 3,
      prPerWinNivel2: 5,
      prPerWinNivel3: 8,
      prPerWinNivel4: 12,
      prPerWinNivel5: 18,
      prDivideByBotLevelBelow: [1],
      prThresholds: [2000],
      prBotLevelRequiredForLegend: 10,
    ),
    RankConfig(
      name: 'Or',
      rankIndex: 3,
      prThreshold: 2000,
      prPerWinNivel1: 3,
      prPerWinNivel2: 5,
      prPerWinNivel3: 8,
      prPerWinNivel4: 12,
      prPerWinNivel5: 18,
      prDivideByBotLevelBelow: [1, 2],
      prThresholds: [6000],
      prBotLevelRequiredForLegend: 10,
    ),
    RankConfig(
      name: 'Platine',
      rankIndex: 4,
      prThreshold: 6000,
      prPerWinNivel1: 3,
      prPerWinNivel2: 5,
      prPerWinNivel3: 8,
      prPerWinNivel4: 12,
      prPerWinNivel5: 18,
      prDivideByBotLevelBelow: [1, 2, 3],
      prThresholds: [15000],
      prBotLevelRequiredForLegend: 10,
    ),
    RankConfig(
      name: 'Diamant',
      rankIndex: 5,
      prThreshold: 15000,
      prPerWinNivel1: 3,
      prPerWinNivel2: 5,
      prPerWinNivel3: 8,
      prPerWinNivel4: 12,
      prPerWinNivel5: 18,
      prDivideByBotLevelBelow: [1, 2, 3, 4],
      prThresholds: [35000],
      prBotLevelRequiredForLegend: 10,
    ),
    RankConfig(
      name: 'Légende',
      rankIndex: 6,
      prThreshold: 35000,
      prPerWinNivel1: 3,
      prPerWinNivel2: 5,
      prPerWinNivel3: 8,
      prPerWinNivel4: 12,
      prPerWinNivel5: 18,
      prDivideByBotLevelBelow: [1, 2, 3, 4, 5],
      prThresholds: [],
      prBotLevelRequiredForLegend: 10,
    ),
  ];

  // Thèmes cosmétiques
  static const List<ThemeConfig> themes = [
    ThemeConfig(
        id: 0, name: 'Indigo (par défaut)', unlocked: true, condition: 'Début'),
    ThemeConfig(
        id: 1,
        name: 'Royal Gold',
        unlocked: false,
        condition: 'Terminer le chapitre I des défis'),
    ThemeConfig(
        id: 2,
        name: 'Cyberpunk',
        unlocked: false,
        condition: 'Terminer le chapitre II'),
    ThemeConfig(
        id: 3,
        name: 'Mystique',
        unlocked: false,
        condition: 'Trouver 3 mots de 8 lettres ou plus (cumulés)'),
    ThemeConfig(
        id: 4,
        name: 'Cosmos',
        unlocked: false,
        condition: 'Remporter un tournoi de difficulté 3 ou plus'),
    ThemeConfig(
        id: 5,
        name: 'Légendaire',
        unlocked: false,
        condition: 'Atteindre le rang Légende'),
  ];

  // Conditions de défis
  static const List<ChallengeConfig> challenges = [
    ChallengeConfig(
        chapterIndex: 0,
        challengeIndex: 0,
        label: 'Gagner contre le bot niveau 1',
        conditionType: ChallengeConditionType.botWin,
        conditionValue: 1),
    ChallengeConfig(
        chapterIndex: 0,
        challengeIndex: 1,
        label: 'Gagner une manche avec un mot de 5 lettres ou plus',
        conditionType: ChallengeConditionType.wordMinLength,
        conditionValue: 5),
    ChallengeConfig(
        chapterIndex: 0,
        challengeIndex: 2,
        label: 'Gagner un match sans pénalité',
        conditionType: ChallengeConditionType.matchWithoutPenalty),
    ChallengeConfig(
        chapterIndex: 0,
        challengeIndex: 3,
        label: 'Totaliser 30 points sur un match de 3 manches',
        conditionType: ChallengeConditionType.totalScore,
        conditionValue: 30),
    ChallengeConfig(
        chapterIndex: 0,
        challengeIndex: 4,
        label: 'Battre le bot niveau 2',
        conditionType: ChallengeConditionType.botWin,
        conditionValue: 2),
    ChallengeConfig(
        chapterIndex: 1,
        challengeIndex: 0,
        label: 'Battre le bot niveau 3',
        conditionType: ChallengeConditionType.botWin,
        conditionValue: 3),
    ChallengeConfig(
        chapterIndex: 1,
        challengeIndex: 1,
        label: 'Trouver un mot de 7 lettres',
        conditionType: ChallengeConditionType.wordLength,
        conditionValue: 7),
    ChallengeConfig(
        chapterIndex: 1,
        challengeIndex: 2,
        label: 'Remporter un match de 5 manches',
        conditionType: ChallengeConditionType.matchesWon,
        conditionValue: 5),
    ChallengeConfig(
        chapterIndex: 1,
        challengeIndex: 3,
        label: 'Gagner 3 matchs d\'abord',
        conditionType: ChallengeConditionType.consecutiveWins,
        conditionValue: 3),
    ChallengeConfig(
        chapterIndex: 1,
        challengeIndex: 4,
        label: 'Gagner avec 10 points d\'avance ou plus',
        conditionType: ChallengeConditionType.scoreMargin,
        conditionValue: 10),
    ChallengeConfig(
        chapterIndex: 2,
        challengeIndex: 0,
        label: 'Battre le bot niveau 4 puis niveau 5',
        conditionType: ChallengeConditionType.botWin,
        conditionValue: [4, 5]),
    ChallengeConfig(
        chapterIndex: 2,
        challengeIndex: 1,
        label: 'Trouver un mot de 8 lettres ou plus',
        conditionType: ChallengeConditionType.wordLength,
        conditionValue: 8),
    ChallengeConfig(
        chapterIndex: 2,
        challengeIndex: 2,
        label: 'Gagner un départage',
        conditionType: ChallengeConditionType.tiebreakVictory),
    ChallengeConfig(
        chapterIndex: 2,
        challengeIndex: 3,
        label: 'Gagner 5 matchs d\'abord',
        conditionType: ChallengeConditionType.consecutiveWins,
        conditionValue: 5),
  ];

  // Succès
  static const List<AchievementConfig> achievements = [
    AchievementConfig(
        id: 'first_victory',
        title: 'Première victoire',
        description: 'Gagner un match',
        xpReward: 50,
        rewardType: AchievementRewardType.avatar,
        rewardId: 'avatar_0'),
    AchievementConfig(
        id: 'nine_at_once',
        title: 'Neuf d\'un coup',
        description: 'Trouver un mot de 9 lettres',
        xpReward: 100,
        rewardType: AchievementRewardType.title),
    AchievementConfig(
        id: 'sharp pen',
        title: 'Plume affûtée',
        description: '10 mots de 7 lettres ou plus',
        xpReward: 80,
        rewardType: AchievementRewardType.avatar,
        rewardId: 'avatar_1'),
    AchievementConfig(
        id: 'no_fault',
        title: 'Sans faute',
        description: 'Gagner un match sans pénalité',
        xpReward: 60,
        rewardType: AchievementRewardType.title),
    AchievementConfig(
        id: 'bot_1_to_5',
        title: 'Dompteur de bot 1 à 5',
        description: 'Battre le bot du niveau correspondant',
        xpReward: 40,
        rewardType: AchievementRewardType.avatar,
        rewardId: 'avatar_2'),
    AchievementConfig(
        id: 'streak_3',
        title: 'Série de 3',
        description: 'Victoires consécutives (tous modes)',
        xpReward: 40,
        rewardType: AchievementRewardType.title),
    AchievementConfig(
        id: 'streak_5',
        title: 'Série de 5',
        description: 'Victoires consécutives (tous modes)',
        xpReward: 80,
        rewardType: AchievementRewardType.title),
    AchievementConfig(
        id: 'streak_10',
        title: 'Série de 10',
        description: 'Victoires consécutives (tous modes)',
        xpReward: 150,
        rewardType: AchievementRewardType.title),
    AchievementConfig(
        id: 'cool_head',
        title: 'Sang-froid',
        description: 'Gagner un départage',
        xpReward: 100,
        rewardType: AchievementRewardType.effect),
    AchievementConfig(
        id: 'two_players',
        title: 'Jeu à deux',
        description: '5 matchs contre un humain en local',
        xpReward: 60,
        rewardType: AchievementRewardType.frame,
        rewardId: 'frame_0'),
    AchievementConfig(
        id: 'collector',
        title: 'Collectionneur',
        description: 'Débloquer 3 thèmes',
        xpReward: 100,
        rewardType: AchievementRewardType.title),
  ];
}

class RankConfig {
  const RankConfig({
    required this.name,
    required this.rankIndex,
    required this.prThreshold,
    required this.prPerWinNivel1,
    required this.prPerWinNivel2,
    required this.prPerWinNivel3,
    required this.prPerWinNivel4,
    required this.prPerWinNivel5,
    required this.prDivideByBotLevelBelow,
    required this.prThresholds,
    required this.prBotLevelRequiredForLegend,
  });

  final String name;
  final int rankIndex;
  final int prThreshold;
  final int prPerWinNivel1;
  final int prPerWinNivel2;
  final int prPerWinNivel3;
  final int prPerWinNivel4;
  final int prPerWinNivel5;
  final List<int> prDivideByBotLevelBelow;
  final List<int> prThresholds;
  final int prBotLevelRequiredForLegend;
}

class ThemeConfig {
  const ThemeConfig({
    required this.id,
    required this.name,
    required this.unlocked,
    required this.condition,
  });

  final int id;
  final String name;
  final bool unlocked;
  final String condition;
}

enum ChallengeConditionType {
  botWin,
  wordMinLength,
  matchWithoutPenalty,
  totalScore,
  wordLength,
  matchesWon,
  scoreMargin,
  consecutiveWins,
  tiebreakVictory,
}

class ChallengeConfig {
  const ChallengeConfig({
    required this.chapterIndex,
    required this.challengeIndex,
    required this.label,
    required this.conditionType,
    this.conditionValue,
  });

  final int chapterIndex;
  final int challengeIndex;
  final String label;
  final ChallengeConditionType conditionType;
  final dynamic conditionValue;
}

class AchievementConfig {
  const AchievementConfig({
    required this.id,
    required this.title,
    required this.description,
    required this.xpReward,
    required this.rewardType,
    this.rewardId,
  });

  final String id;
  final String title;
  final String description;
  final int xpReward;
  final AchievementRewardType rewardType;
  final String? rewardId;
}

enum AchievementRewardType {
  avatar,
  title,
  frame,
  effect,
}
