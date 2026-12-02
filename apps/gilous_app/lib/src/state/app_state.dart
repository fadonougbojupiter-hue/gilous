import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_engine/gilous_engine.dart';

class AppSettings {
  const AppSettings({
    this.soundsEnabled = true,
    this.vibrationsEnabled = true,
    this.highContrastTheme = false,
  });

  final bool soundsEnabled;
  final bool vibrationsEnabled;
  final bool highContrastTheme;

  AppSettings copyWith({
    bool? soundsEnabled,
    bool? vibrationsEnabled,
    bool? highContrastTheme,
  }) =>
      AppSettings(
        soundsEnabled: soundsEnabled ?? this.soundsEnabled,
        vibrationsEnabled: vibrationsEnabled ?? this.vibrationsEnabled,
        highContrastTheme: highContrastTheme ?? this.highContrastTheme,
      );
}

class SettingsNotifier extends StateNotifier<AppSettings> {
  SettingsNotifier() : super(const AppSettings());

  void toggleSounds(bool v) => state = state.copyWith(soundsEnabled: v);
  void toggleVibrations(bool v) => state = state.copyWith(vibrationsEnabled: v);
  void toggleHighContrast(bool v) =>
      state = state.copyWith(highContrastTheme: v);
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, AppSettings>((ref) {
  return SettingsNotifier();
});

class PlayerProfile {
  const PlayerProfile({
    this.pseudo = 'Joueur 1',
    this.avatarId = 1,
  });

  final String pseudo;
  final int avatarId;

  PlayerProfile copyWith({String? pseudo, int? avatarId}) => PlayerProfile(
        pseudo: pseudo ?? this.pseudo,
        avatarId: avatarId ?? this.avatarId,
      );
}

class ProfileNotifier extends StateNotifier<PlayerProfile> {
  ProfileNotifier() : super(const PlayerProfile());

  void update({required String pseudo, required int avatarId}) {
    final clean = pseudo.trim().isEmpty ? 'Joueur 1' : pseudo.trim();
    state = PlayerProfile(pseudo: clean, avatarId: avatarId);
  }
}

final profileProvider =
    StateNotifierProvider<ProfileNotifier, PlayerProfile>((ref) {
  return ProfileNotifier();
});

/// Charge le dictionnaire hors ligne embarque dans l'application (Section 9).
final dictionaryProvider = FutureProvider<FrenchDictionary>((ref) async {
  final dictData = await rootBundle
      .load('packages/gilous_dict/assets/fr_words_1_9.txt.gz');
  final tbData = await rootBundle
      .load('packages/gilous_dict/assets/fr_tiebreak.txt.gz');
  return FrenchDictionary.fromGzipBytes(
    dictData.buffer.asUint8List(),
    tiebreakGzipBytes: tbData.buffer.asUint8List(),
  );
});

final localHistoryProvider =
    StateNotifierProvider<LocalHistoryNotifier, List<MatchSnapshot>>((ref) {
  return LocalHistoryNotifier();
});

class LocalHistoryNotifier extends StateNotifier<List<MatchSnapshot>> {
  LocalHistoryNotifier() : super(const <MatchSnapshot>[]);

  void addMatch(MatchSnapshot snapshot) {
    state = <MatchSnapshot>[snapshot, ...state];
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
  bool _recordedInHistory = false;

  void startLocalMatch({
    required FrenchDictionary dict,
    required Player player1,
    required Player player2,
    required int totalRounds,
    int? seed,
  }) {
    _timer?.cancel();
    _recordedInHistory = false;
    _dict = dict;
    final now = DateTime.now().toUtc();
    final engine = GameEngine(
      matchId: 'LOCAL-${now.millisecondsSinceEpoch}',
      mode: MatchMode.localPassAndPlay,
      totalRounds: totalRounds,
      wordExists: dict.containsNormalized,
      pickTiebreakWord: dict.pickTiebreakWord,
      seed: seed ?? Random().nextInt(1 << 24),
      createdAt: now,
    );
    engine.addPlayer(player1);
    engine.addPlayer(player2);
    engine.startMatch(now);
    _engine = engine;
    _searchPhaseStartOverride = null;

    state = LocalMatchUiState(
      snapshot: engine.snapshot(),
      showingCoinToss: true,
      now: now,
    );
  }

  void confirmCoinToss() {
    final engine = _engine;
    final cur = state;
    if (engine == null || cur == null) return;
    // Reinitialise le debut de phase apres l'ecran de tirage au sort.
    final now = DateTime.now().toUtc();
    final round = engine.currentRound;
    if (round != null && round.phase == RoundPhase.announcing) {
      _resetCurrentPhaseStart(now);
    }
    state = LocalMatchUiState(
      snapshot: engine.snapshot(),
      showingCoinToss: false,
      now: now,
    );
    _startTicker();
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
      pickTiebreakWord: dict.pickTiebreakWord,
    );
  }

  void _startTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final engine = _engine;
      final cur = state;
      if (engine == null || cur == null || cur.showingCoinToss) return;
      // Pause pendant les ecrans de passation d'appareil.
      if (cur.handoffTargetPlayerId != null) return;

      final now = DateTime.now().toUtc();
      // En recherche locale ou mort subite 2 joueurs sur 1 appareil, on gere le chrono par joueur actif.
      final round = engine.currentRound;
      final isLocalSearching = (engine.status == MatchStatus.playing &&
              round != null &&
              round.phase == RoundPhase.searching) ||
          (engine.status == MatchStatus.tiebreak &&
              engine.tiebreak?.stage == TiebreakStage.suddenDeath);
      if (isLocalSearching &&
          cur.activeSearchPlayerId != null &&
          _searchPhaseStartOverride != null) {
        final limit = engine.status == MatchStatus.tiebreak
            ? engine.rules.suddenDeathDuration
            : engine.rules.searchDuration;
        final elapsed = now.difference(_searchPhaseStartOverride!);
        if (elapsed >= limit) {
          submitLocalWord('');
          return;
        }
        state = LocalMatchUiState(
          snapshot: engine.snapshot(),
          activeSearchPlayerId: cur.activeSearchPlayerId,
          feedbackMessage: cur.feedbackMessage,
          isPenaltyFeedback: cur.isPenaltyFeedback,
          now: now,
        );
        return;
      }

      final prevPicks = round?.picks.length ?? 0;
      engine.tick(now);
      final afterSnap = engine.snapshot();
      final afterRound = afterSnap.currentRound;
      if (afterRound != null &&
          afterRound.phase == RoundPhase.searching &&
          prevPicks < 9) {
        // Transition automatique apres 9e lettre par timeout -> passation J1 !
        _enterSearchHandoff(afterSnap, now);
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
    });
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
    state = LocalMatchUiState(
      snapshot: engine.snapshot(),
      feedbackMessage: res.accepted ? null : res.message,
      now: now,
    );
  }

  void pickLetter(String letter) {
    final engine = _engine;
    final cur = state;
    if (engine == null || cur == null) return;
    final chooserId = engine.currentRound?.currentChooserId;
    if (chooserId == null) return;
    final now = DateTime.now().toUtc();
    final res = engine.pickLetter(chooserId, letter, now);
    final snap = engine.snapshot();
    if (snap.currentRound?.phase == RoundPhase.searching) {
      _enterSearchHandoff(snap, now);
      return;
    }
    state = LocalMatchUiState(
      snapshot: snap,
      feedbackMessage: res.message,
      isPenaltyFeedback: res.penaltyApplied,
      now: now,
    );
  }

  void confirmHandoff() {
    final engine = _engine;
    final cur = state;
    if (engine == null || cur == null || cur.handoffTargetPlayerId == null) {
      return;
    }
    final now = DateTime.now().toUtc();
    _searchPhaseStartOverride = now;
    state = LocalMatchUiState(
      snapshot: engine.snapshot(),
      activeSearchPlayerId: cur.handoffTargetPlayerId,
      now: now,
    );
  }

  Duration? activeSearchRemaining(DateTime now) {
    final engine = _engine;
    if (engine == null || _searchPhaseStartOverride == null) return null;
    final limit = engine.status == MatchStatus.tiebreak
        ? engine.rules.suddenDeathDuration
        : engine.rules.searchDuration;
    final rem = limit - now.difference(_searchPhaseStartOverride!);
    return rem.isNegative ? Duration.zero : rem;
  }

  void submitLocalWord(String rawWord) {
    final engine = _engine;
    final cur = state;
    if (engine == null || cur == null) return;
    final activePid = cur.activeSearchPlayerId;
    if (activePid == null) return;
    final now = DateTime.now().toUtc();

    if (engine.status == MatchStatus.tiebreak &&
        engine.tiebreak?.stage == TiebreakStage.suddenDeath) {
      engine.submitTiebreak(activePid, rawWord, now);
      final snap = engine.snapshot();
      if (snap.status == MatchStatus.tiebreak &&
          snap.tiebreak!.suddenDeathSubmissions.length == 1) {
        final nextPlayer = snap.players.firstWhere((p) => p.id != activePid);
        _searchPhaseStartOverride = null;
        state = LocalMatchUiState(
          snapshot: snap,
          handoffTargetPlayerId: nextPlayer.id,
          handoffReason:
              'Mot enregistré et masqué. Passez l\'appareil à ${nextPlayer.pseudo}.',
          now: now,
        );
        return;
      }
      _checkHistory(snap);
      state = LocalMatchUiState(snapshot: snap, now: now);
      return;
    }

    engine.submitWord(activePid, rawWord, now);
    final snap = engine.snapshot();
    if (snap.currentRound?.phase == RoundPhase.searching) {
      // Le premier joueur a valide -> passation au second joueur (Section 3.1).
      final nextPlayer = snap.players.firstWhere((p) => p.id != activePid);
      _searchPhaseStartOverride = null;
      state = LocalMatchUiState(
        snapshot: snap,
        handoffTargetPlayerId: nextPlayer.id,
        handoffReason:
            'Mot enregistré et masqué. Passez l\'appareil à ${nextPlayer.pseudo}.',
        now: now,
      );
      return;
    }
    _searchPhaseStartOverride = null;
    state = LocalMatchUiState(snapshot: snap, now: now);
  }

  void submitScrambledTiebreak(String playerId, String guess) {
    final engine = _engine;
    final cur = state;
    if (engine == null || cur == null) return;
    final now = DateTime.now().toUtc();
    final res = engine.submitTiebreak(playerId, guess, now);
    final snap = engine.snapshot();
    _checkHistory(snap);
    state = LocalMatchUiState(
      snapshot: snap,
      feedbackMessage: snap.status == MatchStatus.finished ? null : res.message,
      now: now,
    );
  }

  void nextRoundOrFinish() {
    final engine = _engine;
    final cur = state;
    if (engine == null || cur == null) return;
    final now = DateTime.now().toUtc();
    engine.advanceFromRoundSummary(now);
    final snap = engine.snapshot();
    _checkHistory(snap);
    if (snap.status == MatchStatus.tiebreak &&
        snap.tiebreak?.stage == TiebreakStage.suddenDeath) {
      final first = snap.players.first;
      state = LocalMatchUiState(
        snapshot: snap,
        handoffTargetPlayerId: first.id,
        handoffReason:
            'Mort subite : passez l\'appareil à ${first.pseudo} (60 s).',
        now: now,
      );
      return;
    }
    state = LocalMatchUiState(snapshot: snap, now: now);
  }

  void _checkHistory(MatchSnapshot snap) {
    if (!_recordedInHistory &&
        (snap.status == MatchStatus.finished ||
            snap.status == MatchStatus.forfeited)) {
      _recordedInHistory = true;
      _ref.read(localHistoryProvider.notifier).addMatch(snap);
    }
  }

  void endMatchSession() {
    _timer?.cancel();
    _timer = null;
    _engine = null;
    _searchPhaseStartOverride = null;
    state = null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final localMatchProvider =
    StateNotifierProvider<LocalMatchController, LocalMatchUiState?>((ref) {
  return LocalMatchController(ref);
});
