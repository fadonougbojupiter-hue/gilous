import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_engine/gilous_engine.dart';
import 'package:gilous_progress/gilous_progress.dart';

import '../services/account_service.dart';
import '../services/auth_service.dart';
import '../services/local_storage_service.dart';
import '../services/sync_service.dart';
import '../theme/gilous_theme.dart';
import '../services/progression_service.dart';
import '../services/sound_service.dart';
import 'bot_controller.dart';

final progressionServiceProvider = Provider<ProgressionService>((ref) {
  return ProgressionService(ref.read(localStorageProvider));
});

final localStorageProvider = Provider<LocalStorageService>((ref) {
  return LocalStorageService();
});

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService.instance;
});

final accountServiceProvider = Provider<AccountService>((ref) {
  return AccountService(ref.read(authServiceProvider));
});

/// Rôle du compte connecté (`profiles.role`), lu côté serveur.
/// `unknown` si invité, hors ligne ou service indisponible.
final accountRoleProvider = FutureProvider<AccountRole>((ref) async {
  return ref.read(accountServiceProvider).fetchRole();
});

/// Catalogue réel (thèmes + avatars) pour les déblocages virtuels testeur.
/// Les cadres/titres/effets n'ont pas encore de catalogue UI dédié dans
/// l'app : leurs identifiants 0..2 (ceux du panneau Mode test) sont inclus
/// pour que « Tout débloquer (virtuel) » couvre les 5 kinds.
List<TesterUnlock> catalogUnlocks() => [
  for (final t in ProgressionConfig.themes)
    TesterUnlock(kind: 'theme', itemId: '${t.id}'),
  for (final a in gilousAvatars)
    TesterUnlock(kind: 'avatar', itemId: '${a.id}'),
  for (final kind in const <String>['frame', 'title', 'effect'])
    for (var i = 0; i < 3; i++) TesterUnlock(kind: kind, itemId: '$i'),
];

/// Déblocages virtuels testeur (`tester_unlocks`) : clés `kind:itemId`.
/// N'écrit jamais dans les déblocages réels locaux/serveur.
class TesterUnlocksNotifier extends StateNotifier<Set<String>> {
  TesterUnlocksNotifier(this._service) : super(const <String>{}) {
    // Chargement initial : les écrans Collection/Profil affichent les
    // déblocages virtuels sans devoir visiter le panneau Mode test.
    unawaited(load());
  }

  final AccountService _service;

  Future<void> load() async {
    state = await _service.fetchTesterUnlocks();
  }

  Future<bool> toggle(String kind, String itemId) async {
    final key = TesterUnlock(kind: kind, itemId: itemId).key;
    final unlocked = !state.contains(key);
    final ok = await _service.setTesterUnlock(kind, itemId, unlocked);
    if (!ok) return false;
    if (unlocked) {
      state = {...state, key};
    } else {
      state = {...state}..remove(key);
    }
    return true;
  }

  Future<void> grantAllCatalog() async {
    for (final item in catalogUnlocks()) {
      if (state.contains(item.key)) continue;
      final ok = await _service.setTesterUnlock(item.kind, item.itemId, true);
      if (ok) state = {...state, item.key};
    }
  }

  Future<void> revokeAllCatalog() async {
    for (final item in catalogUnlocks()) {
      if (!state.contains(item.key)) continue;
      final ok = await _service.setTesterUnlock(item.kind, item.itemId, false);
      if (ok) state = {...state}..remove(item.key);
    }
  }

  void clear() => state = const <String>{};
}

final testerUnlocksProvider =
    StateNotifierProvider<TesterUnlocksNotifier, Set<String>>((ref) {
      return TesterUnlocksNotifier(ref.read(accountServiceProvider));
    });

final syncServiceProvider = Provider<SyncService>((ref) {
  final auth = ref.read(authServiceProvider);
  final sync = SyncService(
    storage: ref.read(localStorageProvider),
    auth: auth,
    gateway: SupabaseSyncGateway(auth),
    onReconciled: () async {
      await ref.read(profileProvider.notifier).refresh();
    },
  );
  ref.onDispose(sync.dispose);
  unawaited(sync.refreshPendingCount());
  return sync;
});

final soundServiceProvider = Provider<SoundService>((ref) {
  final s = SoundService();
  ref.onDispose(s.dispose);
  return s;
});

class AppSettings {
  const AppSettings({
    this.soundsEnabled = true,
    this.musicEnabled = true,
    this.soundVolume = 1.0,
    this.musicVolume = 0.8,
    this.vibrationsEnabled = true,
    this.highContrastTheme = false,
  });

  final bool soundsEnabled;
  final bool musicEnabled;
  final double soundVolume;
  final double musicVolume;
  final bool vibrationsEnabled;
  final bool highContrastTheme;

  AppSettings copyWith({
    bool? soundsEnabled,
    bool? musicEnabled,
    double? soundVolume,
    double? musicVolume,
    bool? vibrationsEnabled,
    bool? highContrastTheme,
  }) => AppSettings(
    soundsEnabled: soundsEnabled ?? this.soundsEnabled,
    musicEnabled: musicEnabled ?? this.musicEnabled,
    soundVolume: soundVolume ?? this.soundVolume,
    musicVolume: musicVolume ?? this.musicVolume,
    vibrationsEnabled: vibrationsEnabled ?? this.vibrationsEnabled,
    highContrastTheme: highContrastTheme ?? this.highContrastTheme,
  );
}

class SettingsNotifier extends StateNotifier<AppSettings> {
  SettingsNotifier(this._storage) : super(const AppSettings()) {
    _restore();
  }

  final LocalStorageService _storage;

  Future<void> _restore() async {
    final loaded = await _storage.loadSettings();
    state = AppSettings(
      soundsEnabled: loaded.sounds,
      musicEnabled: loaded.music,
      soundVolume: loaded.soundVolume,
      musicVolume: loaded.musicVolume,
      vibrationsEnabled: loaded.vibrations,
      highContrastTheme: loaded.highContrast,
    );
  }

  void toggleSounds(bool v) {
    state = state.copyWith(soundsEnabled: v);
    _save();
  }

  void toggleMusic(bool v) {
    state = state.copyWith(musicEnabled: v);
    _save();
  }

  void setSoundVolume(double v) {
    state = state.copyWith(soundVolume: v.clamp(0.0, 1.0));
    _save();
  }

  void setMusicVolume(double v) {
    state = state.copyWith(musicVolume: v.clamp(0.0, 1.0));
    _save();
  }

  void toggleVibrations(bool v) {
    state = state.copyWith(vibrationsEnabled: v);
    _save();
  }

  void toggleHighContrast(bool v) {
    state = state.copyWith(highContrastTheme: v);
    _save();
  }

  void _save() {
    _storage.saveSettings(
      sounds: state.soundsEnabled,
      music: state.musicEnabled,
      soundVolume: state.soundVolume,
      musicVolume: state.musicVolume,
      vibrations: state.vibrationsEnabled,
      highContrast: state.highContrastTheme,
    );
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, AppSettings>((
  ref,
) {
  return SettingsNotifier(ref.read(localStorageProvider));
});

class PlayerProfile {
  const PlayerProfile({
    this.pseudo = 'Joueur 1',
    this.avatarId = 1,
    this.themeId = 0,
    this.xp = 0,
    this.level = 1,
    this.pr = 0,
    this.rank = PlayerRank.bronze,
    this.currentWinStreak = 0,
    this.bestWinStreak = 0,
    this.matchesPlayed = 0,
    this.matchesWon = 0,
    this.matchesLost = 0,
    this.bestScore = 0,
    this.bestWord = '',
    this.totalWordsFound = 0,
    this.totalTiebreakVictories = 0,
    this.unlockedThemeIds = const {},
    this.unlockedAvatarIds = const {},
    this.unlockedFrameIds = const {},
    this.unlockedTitleIds = const {},
    this.unlockedEffectIds = const {},
  });

  final String pseudo;
  final int avatarId;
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

  PlayerProfile copyWith({
    String? pseudo,
    int? avatarId,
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

class ProfileNotifier extends StateNotifier<PlayerProfile> {
  ProfileNotifier(this._storage) : super(const PlayerProfile()) {
    _restore();
  }

  final LocalStorageService _storage;

  Future<void> _restore() async {
    final loaded = await _storage.loadProfile();
    if (loaded == null) return;
    final restoredThemeId =
        ProgressionConfig.themes.any(
          (th) =>
              th.id == loaded.themeId &&
              (th.unlocked || loaded.unlockedThemeIds.contains(th.id)),
        )
        ? loaded.themeId
        : 0;
    state = PlayerProfile(
      pseudo: loaded.pseudo,
      avatarId: loaded.avatarId,
      themeId: restoredThemeId,
      xp: loaded.xp,
      level: loaded.level,
      pr: loaded.pr,
      rank: loaded.rank,
      currentWinStreak: loaded.currentWinStreak,
      bestWinStreak: loaded.bestWinStreak,
      matchesPlayed: loaded.matchesPlayed,
      matchesWon: loaded.matchesWon,
      matchesLost: loaded.matchesLost,
      bestScore: loaded.bestScore,
      bestWord: loaded.bestWord,
      totalWordsFound: loaded.totalWordsFound,
      totalTiebreakVictories: loaded.totalTiebreakVictories,
      unlockedThemeIds: loaded.unlockedThemeIds,
      unlockedAvatarIds: loaded.unlockedAvatarIds,
      unlockedFrameIds: loaded.unlockedFrameIds,
      unlockedTitleIds: loaded.unlockedTitleIds,
      unlockedEffectIds: loaded.unlockedEffectIds,
    );
  }

  void update({required String pseudo, required int avatarId}) {
    final clean = pseudo.trim().isEmpty ? 'Joueur 1' : pseudo.trim();
    state = state.copyWith(pseudo: clean, avatarId: avatarId);
    _storage.saveProfile(
      pseudo: clean,
      avatarId: avatarId,
      themeId: state.themeId,
    );
  }

  /// Équipe un thème débloqué (réel, par défaut ou virtuel testeur).
  /// Retourne true si le thème est devenu actif, false sinon.
  Future<bool> equipTheme(int themeId, {bool virtualUnlocked = false}) async {
    final exists = ProgressionConfig.themes.any((th) => th.id == themeId);
    if (!exists) return false;
    final theme = ProgressionConfig.themes.firstWhere((th) => th.id == themeId);
    final allowed =
        theme.unlocked ||
        virtualUnlocked ||
        state.unlockedThemeIds.contains(themeId);
    if (!allowed) return false;
    state = state.copyWith(themeId: themeId);
    await _storage.saveProfile(
      pseudo: state.pseudo,
      avatarId: state.avatarId,
      themeId: themeId,
    );
    return true;
  }

  /// Mode Dev : debloque tous les themes et avatars, persistance Drift.
  /// Permet de tester l'apparence de chaque theme sans jouer.
  Future<void> unlockAllDev() async {
    await _storage.saveProfile(
      pseudo: state.pseudo,
      avatarId: state.avatarId,
      themeId: state.themeId,
    );
    final now = DateTime.now();
    final themeIds = ProgressionConfig.themes.map((t) => t.id).toSet();
    final avatarIds = gilousAvatars.map((a) => a.id).toSet();
    for (final id in themeIds) {
      await _storage.saveUnlock(
        kind: LocalStorageService.unlockKindTheme,
        rewardId: id,
        unlockedAt: now,
      );
    }
    for (final id in avatarIds) {
      await _storage.saveUnlock(
        kind: LocalStorageService.unlockKindAvatar,
        rewardId: id,
        unlockedAt: now,
      );
    }
    state = state.copyWith(
      unlockedThemeIds: {...state.unlockedThemeIds, ...themeIds},
      unlockedAvatarIds: {...state.unlockedAvatarIds, ...avatarIds},
    );
  }

  /// Recharge le profil depuis Drift (après progression de fin de match).
  Future<void> refresh() => _restore();
}

final profileProvider = StateNotifierProvider<ProfileNotifier, PlayerProfile>((
  ref,
) {
  return ProfileNotifier(ref.read(localStorageProvider));
});

final challengeProgressProvider = FutureProvider<List<ChallengeProgress>>((
  ref,
) async {
  final storage = ref.read(localStorageProvider);
  final challenges = await storage.loadChallenges();
  if (challenges.isNotEmpty) return challenges;

  // Initial state: all challenges in progress at 0%
  return ProgressionConfig.challenges
      .map(
        (c) => ChallengeProgress(
          chapterIndex: c.chapterIndex,
          challengeIndex: c.challengeIndex,
          status: ChallengeStatus.inProgress,
          progress: 0,
        ),
      )
      .toList();
});

FrenchDictionary _buildAndWarmDictionary(
  ({
    Uint8List dictBytes,
    Uint8List tiebreakBytes,
    Uint8List displayBytes,
    Uint8List definitionsBytes,
  })
  raw,
) {
  final dict = FrenchDictionary.fromGzipBytes(
    raw.dictBytes,
    tiebreakGzipBytes: raw.tiebreakBytes,
    displayWordsGzipBytes: raw.displayBytes,
    definitionsGzipBytes: raw.definitionsBytes,
  );
  dict.warmUp();
  return dict;
}

/// Charge le dictionnaire hors ligne embarque dans l'application (Section 9)
/// et pre-construit l'index par signature en isolat pour garder l'UI fluide.
final dictionaryProvider = FutureProvider<FrenchDictionary>((ref) async {
  final dictData = await rootBundle.load(
    'packages/gilous_dict/assets/fr_words_1_9.txt.gz',
  );
  final tbData = await rootBundle.load(
    'packages/gilous_dict/assets/fr_tiebreak.txt.gz',
  );
  final displayData = await rootBundle.load(
    'packages/gilous_dict/assets/fr_display_words.txt.gz',
  );
  final defsData = await rootBundle.load(
    'packages/gilous_dict/assets/fr_definitions.txt.gz',
  );
  return compute(_buildAndWarmDictionary, (
    dictBytes: dictData.buffer.asUint8List(),
    tiebreakBytes: tbData.buffer.asUint8List(),
    displayBytes: displayData.buffer.asUint8List(),
    definitionsBytes: defsData.buffer.asUint8List(),
  ));
});

final savedActiveMatchProvider = StateProvider<MatchSnapshot?>((ref) => null);

final localHistoryProvider =
    StateNotifierProvider<LocalHistoryNotifier, List<MatchSnapshot>>((ref) {
      return LocalHistoryNotifier(ref, ref.read(localStorageProvider));
    });

class LocalHistoryNotifier extends StateNotifier<List<MatchSnapshot>> {
  LocalHistoryNotifier(this._ref, this._storage)
    : super(const <MatchSnapshot>[]) {
    _restore();
  }

  final Ref _ref;
  final LocalStorageService _storage;

  Future<void> _restore() async {
    final list = await _storage.loadHistory();
    if (list.isNotEmpty) state = list;
    final active = await _storage.loadActiveMatch();
    if (active != null &&
        active.status != MatchStatus.finished &&
        active.status != MatchStatus.forfeited) {
      _ref.read(savedActiveMatchProvider.notifier).state = active;
    }
  }

  void addMatch(MatchSnapshot snapshot) {
    if (state.any((m) => m.matchId == snapshot.matchId)) return;
    state = <MatchSnapshot>[snapshot, ...state];
    _storage.saveHistory(state);
  }

  String exportJson() => LocalStorageService.exportHistoryJson(state);

  int importJson(String raw) {
    final parsed = LocalStorageService.parseHistoryJson(raw);
    final existingIds = state.map((m) => m.matchId).toSet();
    final added = parsed
        .where((m) => !existingIds.contains(m.matchId))
        .toList();
    if (added.isNotEmpty) {
      state = <MatchSnapshot>[...added, ...state];
      _storage.saveHistory(state);
    }
    return added.length;
  }
}

class LocalMatchUiState {
  const LocalMatchUiState({
    required this.snapshot,
    this.showingCoinToss = false,
    this.handoffTargetPlayerId,
    this.handoffReason,
    this.activeSearchPlayerId,
    this.feedbackMessage,
    this.isPenaltyFeedback = false,
    this.now,
  });

  final MatchSnapshot snapshot;
  final bool showingCoinToss;
  final String? handoffTargetPlayerId;
  final String? handoffReason;
  final String? activeSearchPlayerId;
  final String? feedbackMessage;
  final bool isPenaltyFeedback;
  final DateTime? now;
}

class LocalMatchController extends StateNotifier<LocalMatchUiState?> {
  LocalMatchController(this._ref) : super(null);

  final Ref _ref;
  GameEngine? _engine;
  FrenchDictionary? _dict;
  Timer? _timer;
  DateTime? _searchPhaseStartOverride;
  // Ticks de 250 ms restants pour la transition d'affichage des 9 lettres
  // en grand (Chantier 2 : 5 s = 20 ticks), pilote par le minuteur.
  int _revealTicks = 0;
  bool _recordedInHistory = false;
  String? _lastSavedPhaseKey;
  BotController? _bot;
  bool _vsBot = false;

  void _playSound(GilousSound sound) {
    final settings = _ref.read(settingsProvider);
    _ref
        .read(soundServiceProvider)
        .play(
          sound,
          enabled: settings.soundsEnabled,
          volume: settings.soundVolume,
        );
  }

  void startLocalMatch({
    required FrenchDictionary dict,
    required Player player1,
    required Player player2,
    required int totalRounds,
    int? seed,
    bool vsBot = false,
    int botLevel = 1,
  }) {
    _timer?.cancel();
    _bot?.dispose();
    _bot = null;
    _vsBot = vsBot;
    _recordedInHistory = false;
    _lastSavedPhaseKey = null;
    _dict = dict;
    final now = DateTime.now().toUtc();
    final effectiveBotLevel = botLevel.clamp(1, 5);
    final p2 = vsBot
        ? Player(
            id: player2.id,
            pseudo: 'Bot (niveau $effectiveBotLevel)',
            avatarId: 0,
          )
        : player2;
    final engine = GameEngine(
      matchId: 'LOCAL-${now.millisecondsSinceEpoch}',
      mode: MatchMode.localPassAndPlay,
      totalRounds: totalRounds,
      wordExists: dict.containsNormalized,
      dictionary: dict,
      seed: seed ?? Random.secure().nextInt(1 << 30),
      createdAt: now,
    );
    engine.addPlayer(player1);
    engine.addPlayer(p2);
    engine.startMatch(now);
    _engine = engine;
    _searchPhaseStartOverride = null;
    _revealTicks = 0;
    if (vsBot) {
      _bot = BotController(
        dict: dict,
        level: effectiveBotLevel,
        rng: Random(engine.seed),
        rules: engine.rules,
        botId: p2.id,
        humanId: player1.id,
        snapshot: () => _engine!.snapshot(),
        now: () => DateTime.now().toUtc(),
        announceCategory: announce,
        pickLetter: pickLetter,
        submitWord: _submitBotWord,
        submitTiebreak: (word) => submitTiebreakAttempt(p2.id, word),
        scheduleLater: (delay, callback) {
          final t = Timer(delay, callback);
          return () => t.cancel();
        },
      );
    }

    final snap = engine.snapshot();
    _persistOnPhaseChange(snap);
    state = LocalMatchUiState(snapshot: snap, showingCoinToss: true, now: now);
    _pumpBot();
  }

  void resumeSavedMatch({
    required FrenchDictionary dict,
    required MatchSnapshot saved,
  }) {
    _timer?.cancel();
    _bot?.dispose();
    _bot = null;
    _vsBot = false;
    _recordedInHistory = false;
    _lastSavedPhaseKey = null;
    _dict = dict;
    final engine = GameEngine.fromSnapshot(
      snapshot: saved,
      wordExists: dict.containsNormalized,
      dictionary: dict,
    );
    _engine = engine;
    final now = DateTime.now().toUtc();
    _searchPhaseStartOverride = null;

    final snap = engine.snapshot();
    if (snap.currentRound?.phase == RoundPhase.searching) {
      final pendingPlayer = snap.players.firstWhere(
        (p) => !snap.currentRound!.submissionsByPlayer.containsKey(p.id),
        orElse: () => snap.players.first,
      );
      state = LocalMatchUiState(
        snapshot: snap,
        handoffTargetPlayerId: pendingPlayer.id,
        handoffReason:
            'Reprise de la partie : passez l\'appareil à ${pendingPlayer.pseudo}.',
        now: now,
      );
    } else {
      state = LocalMatchUiState(snapshot: snap, now: now);
    }
    _startTicker();
    _pumpBot();
  }

  void confirmCoinToss() {
    final engine = _engine;
    final cur = state;
    if (engine == null || cur == null) return;
    final now = DateTime.now().toUtc();
    final round = engine.currentRound;
    if (round != null && round.phase == RoundPhase.announcing) {
      _resetCurrentPhaseStart(now);
    }
    _playSound(GilousSound.tile);
    state = LocalMatchUiState(
      snapshot: engine.snapshot(),
      showingCoinToss: false,
      now: now,
    );
    _startTicker();
    _pumpBot();
  }

  void _resetCurrentPhaseStart(DateTime now) {
    final engine = _engine;
    if (engine == null) return;
    final snap = engine.snapshot();
    final round = snap.currentRound;
    if (round == null) return;
    final updatedRound = RoundState(
      roundNumber: round.roundNumber,
      starterPlayerId: round.starterPlayerId,
      phase: round.phase,
      phaseStartedAt: now,
      picks: round.picks,
      penaltiesByPlayer: round.penaltiesByPlayer,
      submissionsByPlayer: round.submissionsByPlayer,
      currentAnnouncerId: round.currentAnnouncerId,
      currentChooserId: round.currentChooserId,
      currentCategory: round.currentCategory,
    );
    final dict = _dict;
    if (dict == null) return;
    _engine = GameEngine.fromSnapshot(
      snapshot: MatchSnapshot(
        matchId: snap.matchId,
        mode: snap.mode,
        totalRounds: snap.totalRounds,
        status: snap.status,
        seed: snap.seed,
        createdAt: snap.createdAt,
        rulesVersion: snap.rulesVersion,
        players: snap.players,
        firstPlayerId: snap.firstPlayerId,
        completedRounds: snap.completedRounds,
        currentRound: updatedRound,
        totalScores: snap.totalScores,
        missedRoundsByPlayer: snap.missedRoundsByPlayer,
        tiebreak: snap.tiebreak,
        winnerId: snap.winnerId,
        isDraw: snap.isDraw,
      ),
      wordExists: dict.containsNormalized,
      dictionary: dict,
    );
  }

  void _startTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final engine = _engine;
      final cur = state;
      if (engine == null || cur == null || cur.showingCoinToss) return;
      if (cur.handoffTargetPlayerId != null) return;

      final now = DateTime.now().toUtc();
      final round = engine.currentRound;
      final isLocalSearching =
          engine.status == MatchStatus.playing &&
          round != null &&
          round.phase == RoundPhase.searching;
      if (isLocalSearching &&
          cur.activeSearchPlayerId != null &&
          _searchPhaseStartOverride != null) {
        if (_revealTicks > 0) _revealTicks--;
        final limit = engine.rules.searchDuration;
        final elapsed = now.difference(_searchPhaseStartOverride!);
        if (elapsed >= limit) {
          submitLocalWord('');
          _pumpBot();
          return;
        }
        state = LocalMatchUiState(
          snapshot: engine.snapshot(),
          activeSearchPlayerId: cur.activeSearchPlayerId,
          feedbackMessage: cur.feedbackMessage,
          isPenaltyFeedback: cur.isPenaltyFeedback,
          now: now,
        );
        _pumpBot();
        return;
      }

      final prevPicks = round?.picks.length ?? 0;
      engine.tick(now);
      final afterSnap = engine.snapshot();
      final afterRound = afterSnap.currentRound;
      _persistOnPhaseChange(afterSnap);
      if (afterRound != null &&
          afterRound.phase == RoundPhase.searching &&
          prevPicks < 9) {
        _enterSearchPhase(afterSnap, now);
        _pumpBot();
        return;
      }
      _checkHistory(afterSnap);
      state = LocalMatchUiState(
        snapshot: afterSnap,
        activeSearchPlayerId: cur.activeSearchPlayerId,
        feedbackMessage: cur.feedbackMessage,
        isPenaltyFeedback: cur.isPenaltyFeedback,
        now: now,
      );
      _pumpBot();
    });
  }

  void _enterSearchPhase(MatchSnapshot snap, DateTime now) {
    if (_vsBot) {
      _searchPhaseStartOverride = now.add(const Duration(seconds: 5));
      _revealTicks = 20;
      state = LocalMatchUiState(
        snapshot: snap,
        activeSearchPlayerId: snap.players.first.id,
        now: now,
      );
      return;
    }
    _enterSearchHandoff(snap, now);
  }

  void _enterSearchHandoff(MatchSnapshot snap, DateTime now) {
    final firstSearcher = snap.players.first.id;
    final pseudo = snap.players.first.pseudo;
    state = LocalMatchUiState(
      snapshot: snap,
      handoffTargetPlayerId: firstSearcher,
      handoffReason:
          'Les 9 lettres sont prêtes. Passez l\'appareil à $pseudo pour sa recherche de 3:00.',
      now: now,
    );
  }

  void announce(LetterCategory category) {
    final engine = _engine;
    final cur = state;
    if (engine == null || cur == null) return;
    final announcerId = engine.currentRound?.currentAnnouncerId;
    if (announcerId == null) return;
    final now = DateTime.now().toUtc();
    final res = engine.announceCategory(announcerId, category, now);
    if (res.accepted) _playSound(GilousSound.tile);
    final snap = engine.snapshot();
    _persistOnPhaseChange(snap);
    state = LocalMatchUiState(
      snapshot: snap,
      feedbackMessage: res.accepted ? null : res.message,
      now: now,
    );
    _pumpBot();
  }

  void pickLetter(String letter) {
    final engine = _engine;
    final cur = state;
    if (engine == null || cur == null) return;
    final chooserId = engine.currentRound?.currentChooserId;
    if (chooserId == null) return;
    final now = DateTime.now().toUtc();
    final res = engine.pickLetter(chooserId, letter, now);
    if (res.penaltyApplied) {
      _playSound(GilousSound.penalty);
    } else if (res.accepted) {
      _playSound(GilousSound.tile);
    }
    final snap = engine.snapshot();
    _persistOnPhaseChange(snap);
    if (snap.currentRound?.phase == RoundPhase.searching) {
      _enterSearchPhase(snap, now);
      _pumpBot();
      return;
    }
    state = LocalMatchUiState(
      snapshot: snap,
      feedbackMessage: res.message,
      isPenaltyFeedback: res.penaltyApplied,
      now: now,
    );
    _pumpBot();
  }

  void confirmHandoff() {
    final engine = _engine;
    final cur = state;
    if (engine == null || cur == null || cur.handoffTargetPlayerId == null) {
      return;
    }
    final now = DateTime.now().toUtc();
    _searchPhaseStartOverride = now.add(const Duration(seconds: 5));
    _revealTicks = 20;
    _playSound(GilousSound.tile);
    state = LocalMatchUiState(
      snapshot: engine.snapshot(),
      activeSearchPlayerId: cur.handoffTargetPlayerId,
      now: now,
    );
    _pumpBot();
  }

  Duration? activeSearchRemaining(DateTime now) {
    final engine = _engine;
    if (engine == null || _searchPhaseStartOverride == null) return null;
    final rem =
        engine.rules.searchDuration -
        now.difference(_searchPhaseStartOverride!);
    if (rem.isNegative) return Duration.zero;
    if (rem > engine.rules.searchDuration) {
      return engine.rules.searchDuration;
    }
    return rem;
  }

  /// Temps restant d'affichage des 9 lettres en grand avant le chrono
  /// de recherche (Chantier 2 : 5 s). Null quand le chrono a demarre.
  Duration? searchRevealRemaining() {
    if (_revealTicks <= 0) return null;
    return Duration(milliseconds: _revealTicks * 250);
  }

  void submitLocalWord(String rawWord) {
    final engine = _engine;
    final cur = state;
    if (engine == null || cur == null) return;
    final activePid = cur.activeSearchPlayerId;
    if (activePid == null) return;
    final now = DateTime.now().toUtc();

    engine.submitWord(activePid, rawWord, now);
    _playSound(GilousSound.valid);
    final snap = engine.snapshot();
    _persistOnPhaseChange(snap);
    if (snap.currentRound?.phase == RoundPhase.searching) {
      final nextPlayer = snap.players.firstWhere((p) => p.id != activePid);
      _searchPhaseStartOverride = null;
      state = LocalMatchUiState(
        snapshot: snap,
        handoffTargetPlayerId: nextPlayer.id,
        handoffReason:
            'Mot enregistré et masqué. Passez l\'appareil à ${nextPlayer.pseudo}.',
        now: now,
      );
      _pumpBot();
      return;
    }
    _searchPhaseStartOverride = null;
    state = LocalMatchUiState(snapshot: snap, now: now);
    _pumpBot();
  }

  /// Tentative de departage v2 (§2 bis) : verdict immediat affiche via
  /// `feedbackMessage`, aucune penalite si invalide (le moteur decide).
  void submitTiebreakAttempt(String playerId, String word) {
    final engine = _engine;
    final cur = state;
    if (engine == null || cur == null) return;
    final now = DateTime.now().toUtc();
    final res = engine.submitTiebreak(playerId, word, now);
    final snap = engine.snapshot();
    final lastAttempt = res.accepted
        ? engine.tiebreak?.currentTrial?.attempts.lastOrNull
        : null;
    if (lastAttempt?.valid ?? false) {
      _playSound(GilousSound.valid);
    }
    _persistOnPhaseChange(snap);
    _checkHistory(snap);
    state = LocalMatchUiState(
      snapshot: snap,
      feedbackMessage:
          snap.status == MatchStatus.finished ||
              snap.status == MatchStatus.forfeited
          ? null
          : res.message,
      now: now,
    );
    _pumpBot();
  }

  /// Abandon explicite (§2 bis) : le joueur donne le match perdu.
  void forfeitLocalMatch(String playerId) {
    final engine = _engine;
    final cur = state;
    if (engine == null || cur == null) return;
    if (!engine.forfeitMatch(playerId).accepted) return;
    final now = DateTime.now().toUtc();
    final snap = engine.snapshot();
    _persistOnPhaseChange(snap);
    _checkHistory(snap);
    state = LocalMatchUiState(snapshot: snap, now: now);
    _pumpBot();
  }

  void nextRoundOrFinish() {
    final engine = _engine;
    final cur = state;
    if (engine == null || cur == null) return;
    final now = DateTime.now().toUtc();
    engine.advanceFromRoundSummary(now);
    final snap = engine.snapshot();
    _persistOnPhaseChange(snap);
    _checkHistory(snap);
    state = LocalMatchUiState(snapshot: snap, now: now);
    _pumpBot();
  }

  void _submitBotWord(String rawWord) {
    final engine = _engine;
    final cur = state;
    final bot = _bot;
    if (engine == null || cur == null || bot == null) return;
    final now = DateTime.now().toUtc();
    if (engine.currentRound?.phase != RoundPhase.searching) {
      return;
    }
    engine.submitWord(bot.botId, rawWord, now);
    final snap = engine.snapshot();
    _persistOnPhaseChange(snap);
    _checkHistory(snap);
    final stillSearching =
        snap.status == MatchStatus.playing &&
        snap.currentRound?.phase == RoundPhase.searching;
    state = LocalMatchUiState(
      snapshot: snap,
      activeSearchPlayerId: stillSearching ? cur.activeSearchPlayerId : null,
      now: now,
    );
  }

  void _pumpBot() {
    final cur = state;
    if (cur == null || _engine == null) return;
    if (cur.showingCoinToss || cur.handoffTargetPlayerId != null) return;
    _bot?.onStateChanged();
  }

  void _persistOnPhaseChange(MatchSnapshot snap) {
    final isDone =
        snap.status == MatchStatus.finished ||
        snap.status == MatchStatus.forfeited;
    if (isDone) {
      _lastSavedPhaseKey = null;
      _ref.read(savedActiveMatchProvider.notifier).state = null;
      _ref.read(localStorageProvider).saveActiveMatch(null);
      return;
    }
    final key =
        '${snap.status.name}:${snap.currentRound?.roundNumber}:${snap.currentRound?.phase.name}:${snap.currentRound?.picks.length}:${snap.currentRound?.submissionsByPlayer.length}:${snap.tiebreak?.currentTrial?.number ?? 0}';
    if (key == _lastSavedPhaseKey) return;
    _lastSavedPhaseKey = key;
    _ref.read(savedActiveMatchProvider.notifier).state = snap;
    _ref.read(localStorageProvider).saveActiveMatch(snap);
  }

  void _checkHistory(MatchSnapshot snap) {
    if (!_recordedInHistory &&
        (snap.status == MatchStatus.finished ||
            snap.status == MatchStatus.forfeited)) {
      _recordedInHistory = true;
      _playSound(GilousSound.victory);
      _ref.read(localHistoryProvider.notifier).addMatch(snap);
    }
  }

  void endMatchSession() {
    _timer?.cancel();
    _timer = null;
    _bot?.dispose();
    _bot = null;
    _vsBot = false;
    _engine = null;
    _searchPhaseStartOverride = null;
    state = null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _bot?.dispose();
    _bot = null;
    super.dispose();
  }
}

final localMatchProvider =
    StateNotifierProvider<LocalMatchController, LocalMatchUiState?>((ref) {
      return LocalMatchController(ref);
    });
