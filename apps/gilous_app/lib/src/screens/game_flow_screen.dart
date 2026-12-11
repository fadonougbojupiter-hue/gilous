import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gilous_engine/gilous_engine.dart';

import '../services/sound_service.dart';
import '../state/app_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/countdown_badge.dart';
import '../widgets/letter_tile.dart';
import '../widgets/match_views.dart';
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
      canPop: snap.status == MatchStatus.finished ||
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
      final starter = snap.players.firstWhere((p) => p.id == snap.firstPlayerId);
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
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: GilousColors.lemonAccent,
                        ),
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
      final target =
          snap.players.firstWhere((p) => p.id == ui.handoffTargetPlayerId);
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
                    color: GilousColors.lemonAccent,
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
                    ui.handoffReason ?? 'Passez l\'appareil à ${target.pseudo}.',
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

    if (snap.status == MatchStatus.tiebreak && snap.tiebreak != null) {
      final tb = snap.tiebreak!;
      if (tb.stage == TiebreakStage.suddenDeath) {
        final active = snap.players
            .firstWhere((p) => p.id == (ui.activeSearchPlayerId ?? snap.players[0].id));
        final rem = controller.activeSearchRemaining(now) ??
            const RulesConfig.provisional().suddenDeathDuration;
        return TactileWordSearchView(
          letters: tb.scrambledLetters,
          activePlayer: active,
          remaining: rem,
          vibrationsEnabled: settings.vibrationsEnabled,
          isBot: active.pseudo.startsWith('Bot ('),
          subtitle: 'Mort subite : trouvez le mot le plus long en 60 s !',
          onTileTap: () => ref
              .read(soundServiceProvider)
              .play(GilousSound.tile, enabled: settings.soundsEnabled, volume: settings.soundVolume),
          onSubmit: controller.submitLocalWord,
        );
      }
      final rem = const RulesConfig.provisional().tiebreakDuration -
          now.difference(tb.startedAt);
      return _ScrambledTiebreakView(
        snapshot: snap,
        tiebreak: tb,
        remaining: rem.isNegative ? Duration.zero : rem,
        feedback: ui.feedbackMessage,
        onGuess: controller.submitScrambledTiebreak,
      );
    }

    final round = snap.currentRound;
    if (round == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (round.phase == RoundPhase.searching) {
      final active = snap.players
          .firstWhere((p) => p.id == (ui.activeSearchPlayerId ?? snap.players[0].id));
      final rem = controller.activeSearchRemaining(now) ??
          const RulesConfig.provisional().searchDuration;
      return TactileWordSearchView(
        letters: round.letters,
        activePlayer: active,
        remaining: rem,
        vibrationsEnabled: settings.vibrationsEnabled,
        isBot: active.pseudo.startsWith('Bot ('),
        onTileTap: () => ref
            .read(soundServiceProvider)
            .play(GilousSound.tile, enabled: settings.soundsEnabled, volume: settings.soundVolume),
        onSubmit: controller.submitLocalWord,
      );
    }

    if (round.phase == RoundPhase.roundSummary) {
      return _RoundSummaryView(
        snapshot: snap,
        round: round,
        onNext: controller.nextRoundOrFinish,
      );
    }

    // Phase de constitution des 9 lettres (announcing / picking).
    const rules = RulesConfig.provisional();
    final rem = rules.letterPickDuration - now.difference(round.phaseStartedAt);
    final safeRem = rem.isNegative ? Duration.zero : rem;
    final announcer =
        snap.players.firstWhere((p) => p.id == round.currentAnnouncerId);
    final chooser =
        snap.players.firstWhere((p) => p.id == round.currentChooserId);
    Player? bot;
    for (final p in snap.players) {
      if (p.pseudo.startsWith('Bot (')) {
        bot = p;
        break;
      }
    }
    final isBotAnnouncing =
        bot != null && round.currentAnnouncerId == bot.id;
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
            final letter = i < round.picks.length ? round.picks[i].letter : null;
            return LetterTile(letter: letter, size: 42);
          }),
        ),
        const SizedBox(height: 14),
        if (ui.feedbackMessage != null)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: (ui.isPenaltyFeedback
                      ? GilousColors.penaltyRed
                      : GilousColors.lemonAccent)
                  .withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: ui.isPenaltyFeedback
                    ? GilousColors.penaltyRed
                    : GilousColors.lemonAccent,
              ),
            ),
            child: Text(
              ui.feedbackMessage!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: ui.isPenaltyFeedback
                    ? GilousColors.penaltyRed
                    : GilousColors.lemonAccent,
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
                      '${bot!.pseudo} réfléchit...',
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
                    onPressed: () => controller.announce(LetterCategory.consonant),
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
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: GilousColors.lemonAccent,
                    ),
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
  });

  final MatchSnapshot snapshot;
  final RoundState round;
  final VoidCallback onNext;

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
                        color: GilousColors.lemonAccent,
                      ),
                    ),
                  ),
                );
              }),
              if (round.bestWords.isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                Text(
                  '5 meilleurs mots possibles',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: GilousColors.lemonAccent,
                        fontWeight: FontWeight.w700,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                ...round.bestWords.map((bw) {
                  final isPlayerWord = playerWords.values.any(
                    (w) => w == bw.normalizedWord,
                  );
                  return Card(
                    margin: const EdgeInsets.only(bottom: 6),
                    color: isPlayerWord
                        ? GilousColors.lemonAccent.withValues(alpha: 0.15)
                        : null,
                    child: ListTile(
                      dense: true,
                      leading: isPlayerWord
                          ? const Icon(Icons.star_rounded,
                              color: GilousColors.lemonAccent, size: 20)
                          : null,
                      title: Text(
                        bw.displayWord,
                        style: TextStyle(
                          fontWeight: isPlayerWord
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isPlayerWord
                              ? GilousColors.lemonAccent
                              : GilousColors.textLight,
                        ),
                      ),
                      trailing: Text(
                        '+${bw.points} pts',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: GilousColors.lemonAccent,
                        ),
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
}

class _ScrambledTiebreakView extends StatefulWidget {
  const _ScrambledTiebreakView({
    required this.snapshot,
    required this.tiebreak,
    required this.remaining,
    required this.onGuess,
    this.feedback,
  });

  final MatchSnapshot snapshot;
  final TiebreakState tiebreak;
  final Duration remaining;
  final String? feedback;
  final void Function(String playerId, String guess) onGuess;

  @override
  State<_ScrambledTiebreakView> createState() => _ScrambledTiebreakViewState();
}

class _ScrambledTiebreakViewState extends State<_ScrambledTiebreakView> {
  final TextEditingController _guessController = TextEditingController();
  late String _selectedPlayerId;

  @override
  void initState() {
    super.initState();
    _selectedPlayerId = widget.snapshot.players.first.id;
  }

  @override
  void dispose() {
    _guessController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  'Départage (${widget.tiebreak.attemptNumber}/3)',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: GilousColors.lemonAccent,
                      ),
                ),
                CountdownBadge(remaining: widget.remaining),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: widget.tiebreak.scrambledLetters
              .map((l) => LetterTile(letter: l, size: 46))
              .toList(),
        ),
        const SizedBox(height: 18),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          children: widget.snapshot.players.map((p) {
            return ChoiceChip(
              label: Text(p.pseudo),
              selected: _selectedPlayerId == p.id,
              onSelected: (_) => setState(() => _selectedPlayerId = p.id),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _guessController,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(
            labelText: 'Mot retrouvé',
            filled: true,
            fillColor: GilousColors.indigoCard,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        if (widget.feedback != null) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            widget.feedback!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: GilousColors.lemonAccent),
          ),
        ],
        const Spacer(),
        ElevatedButton(
          onPressed: () {
            widget.onGuess(_selectedPlayerId, _guessController.text);
            _guessController.clear();
          },
          child: const Text('Valider le départage'),
        ),
      ],
    );
  }
}

class _FinalResultsView extends StatelessWidget {
  const _FinalResultsView({
    required this.snapshot,
    required this.onBackHome,
  });

  final MatchSnapshot snapshot;
  final VoidCallback onBackHome;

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
                const Icon(
                  Icons.emoji_events_rounded,
                  size: 48,
                  color: GilousColors.lemonAccent,
                ),
                const SizedBox(height: 10),
                Text(
                  winner == null ? 'Match nul !' : '${winner.pseudo} gagne !',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: GilousColors.lemonAccent,
                      ),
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
        ElevatedButton.icon(
          key: const Key('btn_back_home'),
          onPressed: onBackHome,
          icon: const Icon(Icons.home_rounded),
          label: const Text('Retour à l\'accueil'),
        ),
      ],
    );
  }
}
