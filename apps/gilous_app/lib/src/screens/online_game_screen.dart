import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gilous_engine/gilous_engine.dart';
import 'package:gilous_net/gilous_net.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../services/sound_service.dart';
import '../state/app_state.dart';
import '../state/online_match_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/gilous_design.dart';
import '../widgets/countdown_badge.dart';
import '../widgets/letter_tile.dart';
import '../widgets/match_views.dart';
import '../widgets/responsive_scaffold.dart';

class OnlineGameScreen extends ConsumerStatefulWidget {
  const OnlineGameScreen({super.key});

  @override
  ConsumerState<OnlineGameScreen> createState() => _OnlineGameScreenState();
}

class _OnlineGameScreenState extends ConsumerState<OnlineGameScreen> {
  SoundService? _soundService;
  String? _searchCacheKey;
  Widget? _searchCacheView;

  @override
  void dispose() {
    _soundService?.stopMusic();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ui = ref.watch(onlineMatchProvider);
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(onlineMatchProvider.notifier);
    _soundService = ref.read(soundServiceProvider);

    ref.listen(onlineMatchProvider, (_, next) {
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
        ref.read(onlineMatchProvider)?.snapshot,
        musicEnabled: s.musicEnabled,
        musicVolume: s.musicVolume,
      );
    });

    if (ui == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('En ligne')),
        body: const Center(child: Text('Session terminée.')),
      );
    }

    final snap = ui.snapshot;
    final myPid = ui.playerId;
    final now = ui.now ?? DateTime.now().toUtc();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          ui.roomCode != null ? 'Salle ${ui.roomCode}' : 'Connexion...',
        ),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () async {
            await controller.leave();
            if (context.mounted) {
              Navigator.of(context).popUntil((r) => r.isFirst);
            }
          },
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Icon(
              ui.transportState == TransportState.connected
                  ? Icons.cloud_done_rounded
                  : Icons.cloud_off_rounded,
              color: ui.transportState == TransportState.connected
                  ? GilousColors.successGreen
                  : GilousColors.penaltyRed,
            ),
          ),
        ],
      ),
      body: ResponsiveBody(
        child: _buildBody(context, ui, snap, myPid, now, settings, controller),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    OnlineMatchUiState ui,
    MatchSnapshot? snap,
    String? myPid,
    DateTime now,
    AppSettings settings,
    OnlineMatchController controller,
  ) {
    if (ui.errorMessage != null && snap == null) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                ui.errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: GilousColors.penaltyRed),
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () async {
              await controller.leave();
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('Retour'),
          ),
        ],
      );
    }

    if (snap == null || snap.status == MatchStatus.waiting) {
      final hostInfo = ui.wifiHostInfo;
      return SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: <Widget>[
                    Text(
                      hostInfo != null
                          ? 'Hôte Wi-Fi local actif'
                          : (ui.isBleHost
                                ? 'Hôte Bluetooth LE actif'
                                : 'Salle d\'attente'),
                      style: const TextStyle(color: GilousColors.textMuted),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      ui.roomCode ?? '...',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w700,
                        fontSize: 36,
                        letterSpacing: 6,
                        color: GilousColors.goldLight,
                      ),
                    ),
                    if (hostInfo != null) ...<Widget>[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: QrImageView(
                          data: hostInfo.qrPayload,
                          size: 180,
                          backgroundColor: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SelectableText(
                        'IP : ${hostInfo.ipAddress} · Port : ${hostInfo.port}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (hostInfo.alternativeIps.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 4),
                        SelectableText(
                          'Autres adresses : ${hostInfo.alternativeIps.join(', ')}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            color: GilousColors.textMuted,
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      SelectableText(
                        'Invité navigateur : ${hostInfo.httpGuestUri}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          color: GilousColors.goldLight,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(
                              text: hostInfo.httpGuestUri.toString(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: const Text('Copier le lien invité'),
                      ),
                    ],
                    const SizedBox(height: 10),
                    const Text(
                      'Partagez ce code ou QR code à votre adversaire.\nLa partie démarre dès qu\'il rejoint.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (snap.status == MatchStatus.finished ||
        snap.status == MatchStatus.forfeited) {
      final p1 = snap.players[0];
      final p2 = snap.players[1];
      final s1 = snap.totalScores[p1.id] ?? 0;
      final s2 = snap.totalScores[p2.id] ?? 0;
      final winner = snap.winnerId == null
          ? null
          : snap.players.firstWhere((p) => p.id == snap.winnerId);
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
                    Icons.emoji_events_rounded,
                    size: 52,
                    color: GilousColors.goldLight,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    winner == null ? 'Match nul !' : '${winner.pseudo} gagne !',
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(color: GilousColors.goldLight),
                  ),
                  const SizedBox(height: 8),
                  Text('${p1.pseudo} $s1 — $s2 ${p2.pseudo}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () async {
              await controller.leave();
              if (context.mounted) {
                Navigator.of(context).popUntil((r) => r.isFirst);
              }
            },
            child: const Text('Retour à l\'accueil'),
          ),
        ],
      );
    }

    if (snap.status == MatchStatus.tiebreak &&
        snap.tiebreak != null &&
        snap.tiebreak!.currentTrial != null) {
      final trial = snap.tiebreak!.currentTrial!;
      final rem = trial.startedAt.add(trial.duration).difference(now);
      final me = myPid;
      return TiebreakTrialView(
        trial: trial,
        remaining: rem.isNegative ? Duration.zero : rem,
        previousSolutions: snap.tiebreak!.trials
            .where(
              (t) =>
                  t.endedAt != null &&
                  t.targetWord != null &&
                  t.number != trial.number,
            )
            .map((t) => 'Épreuve ${t.number} : ${t.targetWord!.toUpperCase()}')
            .toList(),
        myAttempts: trial.attempts.where((a) => a.playerId == me).toList(),
        feedback: ui.infoMessage,
        onSubmit: controller.submitWord,
        onAbandon: controller.forfeit,
      );
    }

    final round = snap.currentRound;
    if (round == null) return const GilousLoading();

    const rules = RulesConfig.provisional();

    if (round.phase == RoundPhase.searching) {
      final me = snap.players.firstWhere((p) => p.id == myPid);
      final alreadySubmitted = round.submissionsByPlayer.containsKey(myPid);
      final rem = rules.searchDuration - now.difference(round.phaseStartedAt);
      final safeRem = rem.isNegative ? Duration.zero : rem;

      // Transition 5 s : phaseStartedAt est decale apres la revelation
      // des lettres par le moteur ; hote et invite la voient ici.
      final revealRem = round.phaseStartedAt.difference(now);
      if (!alreadySubmitted && revealRem > Duration.zero) {
        return _OnlineSearchRevealView(
          letters: round.letters,
          remaining: revealRem,
        );
      }

      if (alreadySubmitted) {
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            MatchScoreHeader(
              snapshot: snap,
              title: 'Manche ${round.roundNumber}/${snap.totalRounds}',
              remaining: safeRem,
            ),
            const SizedBox(height: 24),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  children: <Widget>[
                    Icon(
                      Icons.hourglass_top_rounded,
                      size: 40,
                      color: GilousColors.goldLight,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Mot envoyé ! En attente de l\'adversaire...',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }

      // Cache 1 s : les rebuilds reseau/horloge (250 ms) ne recreent pas
      // la vue tactile pendant un glisser-deposer en cours.
      final cacheKey =
          '${round.roundNumber}|${round.letters.join()}|${safeRem.inSeconds}|${settings.vibrationsEnabled}';
      if (_searchCacheKey == cacheKey && _searchCacheView != null) {
        return _searchCacheView!;
      }
      final view = TactileWordSearchView(
        key: Key('search_${round.roundNumber}_${round.letters.join()}'),
        letters: round.letters,
        activePlayer: me,
        remaining: safeRem,
        vibrationsEnabled: settings.vibrationsEnabled,
        onSubmit: controller.submitWord,
      );
      _searchCacheKey = cacheKey;
      _searchCacheView = view;
      return view;
    }

    if (round.phase == RoundPhase.roundSummary) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          MatchScoreHeader(
            snapshot: snap,
            title: 'Fin de manche ${round.roundNumber}',
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView(
              children: snap.players.map((p) {
                final sub = round.submissionsByPlayer[p.id];
                return Card(
                  child: ListTile(
                    title: Text(p.pseudo),
                    subtitle: Text(
                      '${sub?.rawWord.isNotEmpty == true ? sub!.rawWord.toUpperCase() : 'Aucun mot'} · ${sub?.valid == true ? '+${sub!.points} pts' : '0 pt'}',
                    ),
                    trailing: Text('${round.scoreForPlayer(p.id)} pts'),
                  ),
                );
              }).toList(),
            ),
          ),
          ElevatedButton(
            onPressed: ui.readySent ? null : controller.sendReady,
            child: Text(
              ui.readySent ? 'En attente de l\'adversaire...' : 'Continuer',
            ),
          ),
        ],
      );
    }

    final rem = rules.letterPickDuration - now.difference(round.phaseStartedAt);
    final safeRem = rem.isNegative ? Duration.zero : rem;
    final isMyTurn =
        (round.phase == RoundPhase.announcing &&
            round.currentAnnouncerId == myPid) ||
        (round.phase == RoundPhase.picking && round.currentChooserId == myPid);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        MatchScoreHeader(
          snapshot: snap,
          title: 'Manche ${round.roundNumber}/${snap.totalRounds}',
          remaining: safeRem,
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: List<Widget>.generate(rules.lettersPerRound, (i) {
            final l = i < round.picks.length ? round.picks[i].letter : null;
            return LetterTile(letter: l, size: 42);
          }),
        ),
        const SizedBox(height: 12),
        if (ui.infoMessage != null || ui.errorMessage != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              ui.errorMessage ?? ui.infoMessage!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: ui.errorMessage != null
                    ? GilousColors.penaltyRed
                    : GilousColors.goldLight,
              ),
            ),
          ),
        if (!isMyTurn)
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    round.phase == RoundPhase.picking &&
                            round.currentCategory != null
                        ? 'L\'adversaire a annoncé : ${round.currentCategory == LetterCategory.vowel ? 'voyelle' : 'consonne'}'
                        : 'Tour de l\'adversaire...',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: GilousColors.goldLight,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    round.phase == RoundPhase.picking
                        ? 'L\'adversaire choisit une lettre...'
                        : 'L\'adversaire annonce la catégorie...',
                    style: const TextStyle(
                      color: GilousColors.textMuted,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          )
        else if (round.phase == RoundPhase.announcing)
          Row(
            children: <Widget>[
              Expanded(
                child: ElevatedButton(
                  onPressed: () =>
                      controller.announce(LetterCategory.consonant),
                  child: const Text('Consonne'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => controller.announce(LetterCategory.vowel),
                  child: const Text('Voyelle'),
                ),
              ),
            ],
          )
        else
          Expanded(
            child: SingleChildScrollView(
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: List<Widget>.generate(26, (i) {
                  final l = String.fromCharCode(65 + i);
                  return SizedBox(
                    width: 46,
                    height: 46,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: GilousColors.creamTile,
                        foregroundColor: GilousColors.indigoDeep,
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () => controller.pickLetter(l),
                      child: Text(l),
                    ),
                  );
                }),
              ),
            ),
          ),
      ],
    );
  }
}

/// Transition 5 s en ligne : les 9 lettres en grand avant le chrono
/// de recherche (phaseStartedAt decale par le moteur).
class _OnlineSearchRevealView extends StatelessWidget {
  const _OnlineSearchRevealView({
    required this.letters,
    required this.remaining,
  });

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
