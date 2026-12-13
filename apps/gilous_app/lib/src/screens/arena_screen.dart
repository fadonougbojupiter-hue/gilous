import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gilous_progress/gilous_progress.dart' as progress;

import '../state/app_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/responsive_scaffold.dart';

class ArenaScreen extends ConsumerWidget {
  const ArenaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final challenges = ref.watch(challengeProgressProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Arena - Défis')),
      body: ResponsiveBody(
        child: challenges.when(
          data: (challenges) =>
              _ChallengesList(challenges: challenges, profile: profile),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(child: Text('Erreur: $err')),
        ),
      ),
    );
  }
}

class _ChallengesList extends StatelessWidget {
  const _ChallengesList({required this.challenges, required this.profile});

  final List<progress.ChallengeProgress> challenges;
  final PlayerProfile profile;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: challenges.length,
      itemBuilder: (context, index) {
        final c = challenges[index];
        final config = progress.ProgressionConfig.challenges.firstWhere(
          (ch) =>
              ch.chapterIndex == c.chapterIndex &&
              ch.challengeIndex == c.challengeIndex,
        );

        final unlocked = c.status == progress.ChallengeStatus.completed;
        final progressPercent = c.progress > 0
            ? (c.progress / _neededProgress(config) * 100).clamp(0.0, 100.0)
            : 0.0;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: GilousColors.indigoCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: unlocked
                  ? GilousColors.successGreen
                  : Colors.white.withValues(alpha: 0.08),
              width: unlocked ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    config.label,
                    style: const TextStyle(
                      color: GilousColors.textLight,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: unlocked
                          ? GilousColors.successGreen.withValues(alpha: 0.2)
                          : Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      unlocked ? 'Terminé' : '${progressPercent.toInt()}%',
                      style: TextStyle(
                        color: unlocked
                            ? GilousColors.successGreen
                            : GilousColors.lemonAccent,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: progressPercent / 100,
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
                backgroundColor: Colors.white.withValues(alpha: 0.1),
                valueColor: AlwaysStoppedAnimation<Color>(
                  GilousColors.lemonAccent,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  int _neededProgress(progress.ChallengeConfig config) {
    return switch (config.conditionType) {
      progress.ChallengeConditionType.botWin => 1,
      progress.ChallengeConditionType.wordMinLength =>
        9 - (config.conditionValue as int),
      progress.ChallengeConditionType.matchWithoutPenalty => 1,
      progress.ChallengeConditionType.totalScore =>
        config.conditionValue as int,
      progress.ChallengeConditionType.wordLength =>
        config.conditionValue as int,
      progress.ChallengeConditionType.matchesWon =>
        config.conditionValue as int,
      progress.ChallengeConditionType.scoreMargin =>
        config.conditionValue as int,
      progress.ChallengeConditionType.consecutiveWins =>
        config.conditionValue as int,
      progress.ChallengeConditionType.tiebreakVictory => 1,
    };
  }
}
