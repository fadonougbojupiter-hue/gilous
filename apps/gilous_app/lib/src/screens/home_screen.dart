import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gilous_progress/gilous_progress.dart' as progress;

import '../state/app_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/responsive_scaffold.dart';
import 'arena_screen.dart';
import 'collection_screen.dart';
import 'game_flow_screen.dart';
import 'history_screen.dart';
import 'profile_screen.dart';
import 'rules_screen.dart';
import 'settings_screen.dart';
import 'setup_match_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final dictAsync = ref.watch(dictionaryProvider);
    final savedMatch = ref.watch(savedActiveMatchProvider);
    final avatar = avatarById(profile.avatarId);

    return Scaffold(
      body: ResponsiveBody(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(child: _StatusBadge(dictAsync: dictAsync)),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ProfileScreen(),
                          ),
                        ),
                        borderRadius: BorderRadius.circular(24),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: GilousColors.indigoCard,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.14),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              CircleAvatar(
                                radius: 12,
                                backgroundColor: avatar.color.withValues(
                                  alpha: 0.22,
                                ),
                                child: Icon(
                                  avatar.icon,
                                  size: 14,
                                  color: avatar.color,
                                ),
                              ),
                              const SizedBox(width: 6),
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 80),
                                child: Text(
                                  profile.pseudo,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _ProgressionHeader(profile: profile),
                  const SizedBox(height: 24),
                  Center(
                    child: Column(
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: GilousColors.creamTile,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: GilousColors.creamBorder,
                              width: 2,
                            ),
                          ),
                          child: const Text(
                            'A à Z',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w700,
                              fontSize: 28,
                              color: GilousColors.indigoDeep,
                              letterSpacing: 3,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Gilous',
                          style: Theme.of(context).textTheme.headlineLarge
                              ?.copyWith(
                                fontSize: 40,
                                letterSpacing: 4,
                                color: GilousColors.lemonAccent,
                              ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          '9 lettres · 3 minutes · 2 joueurs',
                          style: TextStyle(
                            color: GilousColors.textMuted,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (savedMatch != null && dictAsync.hasValue) ...<Widget>[
                    OutlinedButton.icon(
                      key: const Key('btn_resume_match'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: GilousColors.lemonAccent,
                        side: const BorderSide(color: GilousColors.lemonAccent),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        ref
                            .read(localMatchProvider.notifier)
                            .resumeSavedMatch(
                              dict: dictAsync.requireValue,
                              saved: savedMatch,
                            );
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const GameFlowScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.restore_rounded),
                      label: const Text('Reprendre la partie sauvegardée'),
                    ),
                    const SizedBox(height: 10),
                  ],
                  ElevatedButton.icon(
                    key: const Key('btn_create_match'),
                    onPressed: dictAsync.hasValue
                        ? () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  const SetupMatchScreen(initialJoinTab: false),
                            ),
                          )
                        : null,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Créer une partie'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    key: const Key('btn_join_match'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: GilousColors.textLight,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            const SetupMatchScreen(initialJoinTab: true),
                      ),
                    ),
                    icon: const Icon(Icons.group_add_rounded),
                    label: const Text('Rejoindre'),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    key: const Key('btn_vs_bot'),
                    onPressed: dictAsync.hasValue
                        ? () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  const SetupMatchScreen(vsBot: true),
                            ),
                          )
                        : null,
                    icon: const Icon(Icons.extension_rounded),
                    label: const Text('Contre le bot'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const Key('btn_history'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: GilousColors.textLight,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const HistoryScreen(),
                            ),
                          ),
                          icon: const Icon(Icons.history_rounded),
                          label: const Text('Historique'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const Key('btn_settings'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: GilousColors.textLight,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const SettingsScreen(),
                            ),
                          ),
                          icon: const Icon(Icons.settings_rounded),
                          label: const Text('Paramètres'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const Key('btn_collection'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: GilousColors.textLight,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const CollectionScreen(),
                            ),
                          ),
                          icon: const Icon(Icons.palette_rounded),
                          label: const Text('Collection'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          key: const Key('btn_arena'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: GilousColors.textLight,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const ArenaScreen(),
                            ),
                          ),
                          icon: const Icon(Icons.sports_esports_rounded),
                          label: const Text('Arena'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    key: const Key('btn_rules'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: GilousColors.lemonAccent,
                      side: BorderSide(
                        color: GilousColors.lemonAccent.withValues(alpha: 0.45),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const RulesScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.menu_book_rounded),
                    label: const Text('Règles du jeu'),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.dictAsync});

  final AsyncValue<Object> dictAsync;

  @override
  Widget build(BuildContext context) {
    final ready = dictAsync.hasValue;
    final hasError = dictAsync.hasError;
    final color = hasError
        ? GilousColors.penaltyRed
        : (ready ? GilousColors.successGreen : GilousColors.lemonAccent);
    final label = hasError ? 'Erreur' : (ready ? 'Prêt' : 'Chargement...');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            ready ? Icons.check_circle_rounded : Icons.sync_rounded,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressionHeader extends StatelessWidget {
  const _ProgressionHeader({required this.profile});

  final PlayerProfile profile;

  @override
  Widget build(BuildContext context) {
    final xpForNextLevel = progress.XpFormula.xpForNextLevel(profile.level);
    final xpCurrent =
        profile.xp - progress.LevelManager.xpAtLevel(profile.level);
    final xpProgress = xpForNextLevel > 0
        ? (xpCurrent / xpForNextLevel).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: GilousColors.indigoCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: avatarById(profile.avatarId).color
                    .withValues(alpha: 0.22),
                child: Icon(
                  avatarById(profile.avatarId).icon,
                  size: 24,
                  color: avatarById(profile.avatarId).color,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.pseudo,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700, fontSize: 18),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Niv. ${profile.level}',
                          style: const TextStyle(
                            color: GilousColors.lemonAccent,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _rankColor(profile.rank)
                                .withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            profile.rank.label,
                            style: TextStyle(
                              color: _rankColor(profile.rank),
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                key: const Key('btn_profile'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ProfileScreen(),
                  ),
                ),
                icon: const Icon(Icons.person_outline_rounded, size: 18),
                label: const Text('Profil'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'XP : $xpCurrent / $xpForNextLevel',
                    style: const TextStyle(
                      color: GilousColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'PR : ${profile.pr}',
                    style: const TextStyle(
                      color: GilousColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: xpProgress,
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
                backgroundColor: Colors.white.withValues(alpha: 0.1),
                valueColor: AlwaysStoppedAnimation<Color>(
                  GilousColors.lemonAccent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Color _rankColor(progress.PlayerRank rank) {
    switch (rank) {
      case progress.PlayerRank.bronze:
        return const Color(0xFFCD7F32);
      case progress.PlayerRank.silver:
        return const Color(0xFFC0C0C0);
      case progress.PlayerRank.gold:
        return const Color(0xFFFFD700);
      case progress.PlayerRank.platinum:
        return const Color(0xFFE5E4E2);
      case progress.PlayerRank.diamond:
        return const Color(0xFFB9F2FF);
      case progress.PlayerRank.legend:
        return const Color(0xFFF7E03C);
    }
  }
}
