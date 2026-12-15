import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_engine/gilous_engine.dart';
import 'package:gilous_progress/gilous_progress.dart' as progress;

import '../services/sound_service.dart';
import '../state/app_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/countdown_badge.dart';
import '../widgets/letter_tile.dart';
import '../widgets/match_views.dart';
import '../widgets/gilous_design.dart';
import '../widgets/responsive_scaffold.dart';

class GameFlowScreen extends ConsumerWidget {
  const GameFlowScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = ref.watch(localMatchProvider);
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(localMatchProvider.notifier);

    ref.listen(localMatchProvider, (_, next) {
      final s = ref.read(settingsProvider);
      syncMusicForSnapshot(
        ref.read(soundServiceProvider),
        next?.snapshot,
        musicEnabled: s.musicEnabled,
        musicVolume: s.musicVolume,
      );
    });
    ref.listen(settingsProvider, (_, s) {
      syncMusicForSnapshot(
        ref.read(soundServiceProvider),
        ref.read(localMatchProvider)?.snapshot,
        musicEnabled: s.musicEnabled,
        musicVolume: s.musicVolume,
      );
    });

    if (ui == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Partie')),
        body: const Center(child: Text('Aucune partie active.')),
      );
    }

    final snap = ui.snapshot;
    final now = ui.now ?? DateTime.now().toUtc();

    return PopScope(
      canPop:
          snap.status == MatchStatus.finished ||
          snap.status == MatchStatus.forfeited,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) controller.endMatchSession();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('A à Z Gilous'),
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: () {
              controller.endMatchSession();
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
        ),
        body: ResponsiveBody(
          child: _buildBody(context, ref, ui, snap, now, settings),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    WidgetRef ref,
    LocalMatchUiState ui,
    MatchSnapshot snap,
    DateTime now,
    AppSettings settings,
  ) {
    final controller = ref.read(localMatchProvider.notifier);

    if (ui.showingCoinToss) {
      final starter = snap.players.firstWhere(
        (p) => p.id == snap.firstPlayerId,
      );
      final av = avatarById(starter.avatarId);
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: <Widget>[
                  const Text(
                    'Tirage au sort',
                    style: TextStyle(
                      color: GilousColors.textMuted,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 16),
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: av.color.withValues(alpha: 0.2),
                    child: Icon(av.icon, size: 40, color: av.color),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '${starter.pseudo} commence !',
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(color: GilousColors.goldLight),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Il annoncera Consonne ou Voyelle pour la 1re lettre.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: GilousColors.textMuted),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            key: const Key('btn_confirm_coin_toss'),
            onPressed: controller.confirmCoinToss,
            child: const Text('Commencer la manche 1'),
          ),
        ],
      );
    }

    if (ui.handoffTargetPlayerId != null) {
      final target = snap.players.firstWhere(
        (p) => p.id == ui.handoffTargetPlayerId,
      );
      final av = avatarById(target.avatarId);
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: <Widget>[
                  const Icon(
                    Icons.visibility_off_rounded,
                    size: 48,
                    color: GilousColors.goldLight,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Passation de l\'appareil',
                    style: Theme.of(context).textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: av.color.withValues(alpha: 0.2),
                    child: Icon(av.icon, size: 32, color: av.color),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    ui.handoffReason ??
                        'Passez l\'appareil à ${target.pseudo}.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            key: const Key('btn_confirm_handoff'),
            onPressed: controller.confirmHandoff,
            child: Text('Je suis ${target.pseudo}, prêt !'),
          ),
        ],
      );
    }

    if (snap.status == MatchStatus.finished ||
        snap.status == MatchStatus.forfeited) {
      return _FinalResultsView(
        snapshot: snap,
        onBackHome: () {
          controller.endMatchSession();
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
      );
    }

    if (snap.status == MatchStatus.tiebreak &&
        snap.tiebreak != null &&
        snap.tiebreak!.currentTrial != null) {
      final trial = snap.tiebreak!.currentTrial!;
      final rem = trial.startedAt.add(trial.duration).difference(now);
      return _LocalTiebreakView(
        snapshot: snap,
        trial: trial,
        remaining: rem.isNegative ? Duration.zero : rem,
        feedback: ui.feedbackMessage,
      );
    }

    final round = snap.currentRound;
    if (round == null) {
      return const GilousLoading();
    }

    if (round.phase == RoundPhase.searching) {
      final active = snap.players.firstWhere(
        (p) => p.id == (ui.activeSearchPlayerId ?? snap.players[0].id),
      );
      final rem =
          controller.activeSearchRemaining(now) ??
          const RulesConfig.provisional().searchDuration;
      final reveal = controller.searchRevealRemaining();
      if (reveal != null) {
        return _SearchRevealView(letters: round.letters, remaining: reveal);
      }
      return TactileWordSearchView(
        letters: round.letters,
        activePlayer: active,
        remaining: rem,
        vibrationsEnabled: settings.vibrationsEnabled,
        isBot: active.pseudo.startsWith('Bot ('),
        onTileTap: () => ref
            .read(soundServiceProvider)
            .play(
              GilousSound.tile,
              enabled: settings.soundsEnabled,
              volume: settings.soundVolume,
            ),
        onSubmit: controller.submitLocalWord,
      );
    }

    if (round.phase == RoundPhase.roundSummary) {
      final dictionaryAsync = ref.watch(dictionaryProvider);
      return _RoundSummaryView(
        snapshot: snap,
        round: round,
        onNext: controller.nextRoundOrFinish,
        dictionary: dictionaryAsync.when(
          data: (dict) => dict,
          loading: () => FrenchDictionary.fromData(
            wordsWithDisplay: {},
            tiebreakWords: [],
          ),
          error: (e, s) => FrenchDictionary.fromData(
            wordsWithDisplay: {},
            tiebreakWords: [],
          ),
        ),
      );
    }

    // Phase de constitution des 9 lettres (announcing / picking).
    const rules = RulesConfig.provisional();
    final rem = rules.letterPickDuration - now.difference(round.phaseStartedAt);
    final safeRem = rem.isNegative ? Duration.zero : rem;
    final announcer = snap.players.firstWhere(
      (p) => p.id == round.currentAnnouncerId,
    );
    final chooser = snap.players.firstWhere(
      (p) => p.id == round.currentChooserId,
    );
    Player? bot;
    for (final p in snap.players) {
      if (p.pseudo.startsWith('Bot (')) {
        bot = p;
        break;
      }
    }
    final isBotAnnouncing = bot != null && round.currentAnnouncerId == bot.id;
    final isBotChoosing = bot != null && round.currentChooserId == bot.id;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        MatchScoreHeader(
          snapshot: snap,
          title: 'Manche ${round.roundNumber}/${snap.totalRounds}',
          remaining: safeRem,
        ),
        const SizedBox(height: 14),
        // Grille de 9 cases
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: List<Widget>.generate(rules.lettersPerRound, (i) {
            final letter = i < round.picks.length
                ? round.picks[i].letter
                : null;
            return LetterTile(letter: letter, size: 42);
          }),
        ),
        const SizedBox(height: 14),
        if (ui.feedbackMessage != null)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color:
                  (ui.isPenaltyFeedback
                          ? GilousColors.penaltyRed
                          : GilousColors.goldLight)
                      .withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: ui.isPenaltyFeedback
                    ? GilousColors.penaltyRed
                    : GilousColors.goldLight,
              ),
            ),
            child: Text(
              ui.feedbackMessage!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: ui.isPenaltyFeedback
                    ? GilousColors.penaltyRed
                    : GilousColors.goldLight,
              ),
            ),
          ),
        if (round.phase == RoundPhase.announcing) ...<Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: <Widget>[
                  Text(
                    'Lettre ${round.picks.length + 1} / ${rules.lettersPerRound}',
                    style: const TextStyle(color: GilousColors.textMuted),
                  ),
                  const SizedBox(height: 6),
                  if (isBotAnnouncing)
                    Text(
                      '${bot.pseudo} réfléchit...',
                      style: Theme.of(context).textTheme.titleLarge,
                    )
                  else
                    Text(
                      '${announcer.pseudo} annonce :',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (!isBotAnnouncing)
            Row(
              children: <Widget>[
                Expanded(
                  child: ElevatedButton(
                    key: const Key('btn_announce_consonant'),
                    onPressed: () =>
                        controller.announce(LetterCategory.consonant),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('Consonne'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    key: const Key('btn_announce_vowel'),
                    onPressed: () => controller.announce(LetterCategory.vowel),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('Voyelle'),
                    ),
                  ),
                ),
              ],
            ),
        ] else ...<Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                '${chooser.pseudo} choisit une ${round.currentCategory == LetterCategory.vowel ? 'VOYELLE' : 'CONSONNE'}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: GilousColors.goldLight),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: IgnorePointer(
              ignoring: isBotChoosing,
              child: SingleChildScrollView(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children: List<Widget>.generate(26, (i) {
                    final letter = String.fromCharCode(65 + i);
                    return SizedBox(
                      width: 46,
                      height: 46,
                      child: ElevatedButton(
                        key: Key('key_$letter'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: GilousColors.creamTile,
                          foregroundColor: GilousColors.indigoDeep,
                          padding: EdgeInsets.zero,
                        ),
                        onPressed: isBotChoosing
                            ? null
                            : () {
                                if (settings.vibrationsEnabled) {
                                  HapticFeedback.lightImpact();
                                }
                                controller.pickLetter(letter);
                              },
                        child: Text(
                          letter,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _RoundSummaryView extends StatelessWidget {
  const _RoundSummaryView({
    required this.snapshot,
    required this.round,
    required this.onNext,
    required this.dictionary,
  });

  final MatchSnapshot snapshot;
  final RoundState round;
  final VoidCallback onNext;
  final FrenchDictionary dictionary;

  @override
  Widget build(BuildContext context) {
    final isLast = round.roundNumber >= snapshot.totalRounds;
    final playerWords = <String, String>{};
    for (final p in snapshot.players) {
      final sub = round.submissionsByPlayer[p.id];
      if (sub != null && sub.rawWord.isNotEmpty) {
        playerWords[p.id] = sub.rawWord.toUpperCase();
      }
    }

    // Tous les mots formables avec les lettres du tirage
    final allWords = dictionary.findAllWords(
      round.letters,
      nineLetterBonusPoints: 18,
      pointsPerLetter: 1,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        MatchScoreHeader(
          snapshot: snapshot,
          title: 'Fin de la manche ${round.roundNumber}',
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          children: round.letters
              .map((l) => LetterTile(letter: l, size: 36))
              .toList(),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: ListView(
            children: <Widget>[
              ...snapshot.players.map((p) {
                final sub = round.submissionsByPlayer[p.id];
                final pen = round.penaltiesByPlayer[p.id] ?? 0;
                final wordLabel = (sub == null || sub.rawWord.isEmpty)
                    ? 'Aucun mot'
                    : sub.rawWord.toUpperCase();
                final statusColor = (sub != null && sub.valid)
                    ? GilousColors.successGreen
                    : GilousColors.textMuted;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text(
                      p.pseudo,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '$wordLabel · ${sub?.valid == true ? 'Valide (+${sub!.points} pts)' : 'Non valide (0 pt)'}'
                      '${pen < 0 ? ' · Pénalités : $pen pts' : ''}',
                      style: TextStyle(color: statusColor),
                    ),
                    trailing: Text(
                      '${round.scoreForPlayer(p.id)} pts',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                        color: GilousColors.goldLight,
                      ),
                    ),
                  ),
                );
              }),
              if (allWords.isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                Text(
                  '${allWords.length} mots possibles',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: GilousColors.goldLight,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                ...allWords.map((bw) {
                  final isPlayerWord = playerWords.values.any(
                    (w) => w == bw.normalizedWord,
                  );
                  final definition = dictionary.getDefinition(
                    bw.normalizedWord,
                  );
                  return Card(
                    margin: const EdgeInsets.only(bottom: 6),
                    color: isPlayerWord
                        ? GilousColors.goldLight.withValues(alpha: 0.15)
                        : null,
                    child: ListTile(
                      dense: true,
                      leading: isPlayerWord
                          ? const Icon(
                              Icons.star_rounded,
                              color: GilousColors.goldLight,
                              size: 20,
                            )
                          : null,
                      title: Text(
                        bw.displayWord,
                        style: TextStyle(
                          fontWeight: isPlayerWord
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isPlayerWord
                              ? GilousColors.goldLight
                              : GilousColors.textLight,
                        ),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Text(
                            '+${bw.points} pts',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: GilousColors.goldLight,
                            ),
                          ),
                          if (definition != null)
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Text(
                                '🔍 définition',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: GilousColors.textMuted,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                        ],
                      ),
                      onTap: () => _showWordDefinition(
                        context,
                        bw.displayWord,
                        definition,
                      ),
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
        ElevatedButton(
          key: const Key('btn_next_round'),
          onPressed: onNext,
          child: Text(
            isLast ? 'Continuer vers le résultat' : 'Manche suivante',
          ),
        ),
      ],
    );
  }

  void _showWordDefinition(
    BuildContext context,
    String word,
    String? definition,
  ) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(word),
        content: definition != null
            ? Text(definition)
            : const Text('Définition non disponible.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }
}

/// Transition Chantier 2 : les 9 lettres en grand pendant 5 s avant
/// le lancement du chrono de recherche de 3 minutes.
class _SearchRevealView extends StatelessWidget {
  const _SearchRevealView({required this.letters, required this.remaining});

  final List<String> letters;
  final Duration remaining;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text(
          'Mémorisez les lettres !',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 20),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: letters
              .map((l) => LetterTile(letter: l, size: 54))
              .toList(),
        ),
        const SizedBox(height: 20),
        Center(child: CountdownBadge(remaining: remaining)),
      ],
    );
  }
}

/// Departage v2 en local (§2 bis) : deux joueurs sur le meme appareil
/// (ou contre le bot) — selection du joueur humain qui soumet, historique
/// limite a ses tentatives, abandon confirme.
class _LocalTiebreakView extends ConsumerStatefulWidget {
  const _LocalTiebreakView({
    required this.snapshot,
    required this.trial,
    required this.remaining,
    this.feedback,
  });

  final MatchSnapshot snapshot;
  final TiebreakTrial trial;
  final Duration remaining;
  final String? feedback;

  @override
  ConsumerState<_LocalTiebreakView> createState() => _LocalTiebreakViewState();
}

class _LocalTiebreakViewState extends ConsumerState<_LocalTiebreakView> {
  late String _selectedPlayerId;

  List<Player> get _humans => widget.snapshot.players
      .where((p) => !p.pseudo.startsWith('Bot ('))
      .toList();

  @override
  void initState() {
    super.initState();
    final humans = _humans;
    _selectedPlayerId =
        (humans.isNotEmpty ? humans.first : widget.snapshot.players.first).id;
  }

  @override
  Widget build(BuildContext context) {
    final humans = _humans;
    final controller = ref.read(localMatchProvider.notifier);
    return TiebreakTrialView(
      trial: widget.trial,
      remaining: widget.remaining,
      previousSolutions:
          widget.snapshot.tiebreak?.trials
              .where(
                (t) =>
                    t.endedAt != null &&
                    t.targetWord != null &&
                    t.number != widget.trial.number,
              )
              .map(
                (t) => 'Épreuve ${t.number} : ${t.targetWord!.toUpperCase()}',
              )
              .toList() ??
          const <String>[],
      myAttempts: widget.trial.attempts
          .where((a) => a.playerId == _selectedPlayerId)
          .toList(),
      feedback: widget.feedback,
      playerSelector: humans.length > 1
          ? Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              children: humans.map((p) {
                return ChoiceChip(
                  label: Text(p.pseudo),
                  selected: _selectedPlayerId == p.id,
                  onSelected: (_) => setState(() => _selectedPlayerId = p.id),
                );
              }).toList(),
            )
          : null,
      onSubmit: (word) =>
          controller.submitTiebreakAttempt(_selectedPlayerId, word),
      onAbandon: () => controller.forfeitLocalMatch(_selectedPlayerId),
    );
  }
}

class _FinalResultsView extends ConsumerStatefulWidget {
  const _FinalResultsView({required this.snapshot, required this.onBackHome});

  final MatchSnapshot snapshot;
  final VoidCallback onBackHome;

  @override
  ConsumerState<_FinalResultsView> createState() => _FinalResultsViewState();
}

class _FinalResultsViewState extends ConsumerState<_FinalResultsView> {
  bool _applied = false;
  int? _xpGain;
  bool _dailyCapReached = false;
  bool _progressionError = false;

  MatchSnapshot get snapshot => widget.snapshot;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyProgression());
  }

  Future<void> _applyProgression() async {
    if (_applied) return;
    _applied = true;
    try {
      final snap = widget.snapshot;
      final human = snap.players.firstWhere(
        (p) => !p.pseudo.startsWith('Bot ('),
        orElse: () => snap.players.first,
      );
      final result = await ref
          .read(progressionServiceProvider)
          .applyMatchResult(snap, human.id);
      await ref.read(profileProvider.notifier).refresh();
      ref.invalidate(challengeProgressProvider);
      try {
        unawaited(ref.read(syncServiceProvider).syncNow());
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _xpGain = result.xpGain;
        _dailyCapReached = result.dailyCapReached;
      });
      if (result.unlockedAchievements.isNotEmpty) {
        await _showAchievementsDialog(result.unlockedAchievements);
      }
    } catch (_) {
      if (mounted) setState(() => _progressionError = true);
    }
  }

  Future<void> _showAchievementsDialog(
    List<progress.AchievementProgress> unlocked,
  ) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Succès débloqué !'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: unlocked.map((a) {
            final config = progress.ProgressionConfig.achievements.firstWhere(
              (c) => c.id == a.id,
              orElse: () => progress.AchievementConfig(
                id: a.id,
                title: a.id,
                description: '',
                xpReward: 0,
                rewardType: progress.AchievementRewardType.title,
              ),
            );
            return ListTile(
              leading: const Icon(
                Icons.emoji_events_rounded,
                color: GilousColors.goldLight,
              ),
              title: Text(config.title),
              subtitle: Text(config.description),
            );
          }).toList(),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Super !'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p1 = snapshot.players[0];
    final p2 = snapshot.players[1];
    final s1 = snapshot.totalScores[p1.id] ?? 0;
    final s2 = snapshot.totalScores[p2.id] ?? 0;
    final winner = snapshot.winnerId == null
        ? null
        : snapshot.players.firstWhere((p) => p.id == snapshot.winnerId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: GilousColors.gold.withValues(alpha: 0.18),
                    border: Border.all(
                      color: GilousColors.goldLight.withValues(alpha: 0.8),
                      width: 1.6,
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: GilousColors.gold.withValues(alpha: 0.35),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.emoji_events_rounded,
                    size: 44,
                    color: GilousColors.goldLight,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  winner == null ? 'Match nul !' : '${winner.pseudo} gagne !',
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(color: GilousColors.goldLight),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  '${p1.pseudo} $s1  —  $s2 ${p2.pseudo}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ListView.builder(
            itemCount: snapshot.completedRounds.length,
            itemBuilder: (context, index) {
              final r = snapshot.completedRounds[index];
              final w1 = r.submissionsByPlayer[p1.id]?.normalizedWord ?? '—';
              final w2 = r.submissionsByPlayer[p2.id]?.normalizedWord ?? '—';
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text('Manche ${r.roundNumber} · ${r.letters.join()}'),
                  subtitle: Text('${p1.pseudo}: $w1 | ${p2.pseudo}: $w2'),
                  trailing: Text(
                    '${r.scoreForPlayer(p1.id)} - ${r.scoreForPlayer(p2.id)}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              );
            },
          ),
        ),
        if (_xpGain != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              '+$_xpGain XP gagnés',
              key: const Key('xp_gain_label'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: GilousColors.goldLight,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
        if (_dailyCapReached)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text(
              'Plafond journalier atteint, reviens demain',
              key: Key('daily_xp_cap_label'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: GilousColors.goldLight,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        if (_progressionError)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text(
              'Progression non enregistrée.',
              textAlign: TextAlign.center,
              style: TextStyle(color: GilousColors.penaltyRed),
            ),
          ),
        ElevatedButton.icon(
          key: const Key('btn_back_home'),
          onPressed: widget.onBackHome,
          icon: const Icon(Icons.home_rounded),
          label: const Text('Retour à l\'accueil'),
        ),
      ],
    );
  }
}
