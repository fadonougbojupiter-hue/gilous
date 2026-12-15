import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gilous_progress/gilous_progress.dart' as progress;

import '../state/app_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/gilous_design.dart';
import '../widgets/responsive_scaffold.dart';
import 'account_screen.dart';
import 'collection_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late TextEditingController _pseudoController;
  late int _selectedAvatarId;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileProvider);
    _pseudoController = TextEditingController(text: profile.pseudo);
    _selectedAvatarId = profile.avatarId;
  }

  @override
  void dispose() {
    _pseudoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final role = ref.watch(accountRoleProvider).valueOrNull;
    final testerUnlocks = ref.watch(testerUnlocksProvider);
    final isTester = role != null && role.canUseTesterUnlocks;
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ResponsiveBody(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _StatsHeader(profile: profile),
              const SizedBox(height: 16),
              TextField(
                controller: _pseudoController,
                maxLength: 20,
                decoration: const InputDecoration(labelText: 'Pseudonyme'),
              ),
              const SizedBox(height: 16),
              Text(
                'Avatar (12 icônes locales)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 200,
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                  ),
                  itemCount: gilousAvatars.length,
                  itemBuilder: (context, index) {
                    final av = gilousAvatars[index];
                    final selected = av.id == _selectedAvatarId;
                    return InkWell(
                      onTap: () {
                        setState(() => _selectedAvatarId = av.id);
                        if (isTester) {
                          unawaited(
                            ref
                                .read(testerUnlocksProvider.notifier)
                                .toggle('avatar', '${av.id}'),
                          );
                        }
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        decoration: BoxDecoration(
                          color: selected
                              ? av.color.withValues(alpha: 0.25)
                              : GilousColors.indigoCard,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? GilousColors.goldLight
                                : Colors.white.withValues(alpha: 0.12),
                            width: selected ? 2.5 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Icon(av.icon, color: av.color, size: 28),
                            const SizedBox(height: 4),
                            Text(
                              av.label,
                              style: const TextStyle(fontSize: 11),
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (isTester &&
                                testerUnlocks.contains('avatar:${av.id}') &&
                                !profile.unlockedAvatarIds.contains(av.id))
                              const Text(
                                'virtuel',
                                style: TextStyle(
                                  fontSize: 9,
                                  color: GilousColors.goldLight,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (isTester)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Mode test : toucher un avatar active/désactive '
                    'son déblocage virtuel (tester_unlocks).',
                    style: TextStyle(
                      color: GilousColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  ref
                      .read(profileProvider.notifier)
                      .update(
                        pseudo: _pseudoController.text,
                        avatarId: _selectedAvatarId,
                      );
                  Navigator.of(context).pop();
                },
                child: const Text('Enregistrer'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('btn_go_account'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: GilousColors.textLight,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.25)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AccountScreen(),
                  ),
                ),
                icon: const Icon(Icons.account_circle_rounded),
                label: const Text('Compte & synchronisation'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('btn_go_collection'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: GilousColors.textLight,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.25)),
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
                label: const Text('Collection & Thèmes'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsHeader extends StatelessWidget {
  const _StatsHeader({required this.profile});

  final PlayerProfile profile;

  @override
  Widget build(BuildContext context) {
    final winRate = profile.matchesPlayed > 0
        ? (profile.matchesWon / profile.matchesPlayed * 100).toStringAsFixed(1)
        : '0.0';
    final xpForNextLevel = progress.XpFormula.xpForNextLevel(profile.level);
    final xpCurrent =
        profile.xp - progress.LevelManager.xpAtLevel(profile.level);
    final xpProgress = xpForNextLevel > 0
        ? (xpCurrent / xpForNextLevel).clamp(0.0, 1.0)
        : 0.0;

    return GilousPanel(
      child: Column(
        children: [
          Row(
            children: [
              GilousAvatarCircle(
                avatar: avatarById(profile.avatarId),
                size: 72,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.pseudo,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700, fontSize: 20),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Niveau ${profile.level}',
                          style: const TextStyle(
                            color: GilousColors.goldLight,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        GilousRankBadge(
                          label: profile.rank.label,
                          color: gilousRankColor(profile.rank),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'XP : ${profile.xp}  •  PR : ${profile.pr}',
                      style: const TextStyle(
                        color: GilousColors.textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ],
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
                  Expanded(
                    child: Text(
                      'Progression niveau $xpCurrent / $xpForNextLevel XP',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: GilousColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${(xpProgress * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(
                      color: GilousColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              GilousXpBar(progress: xpProgress),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white12),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatItem(
                  label: 'Parties',
                  value: '${profile.matchesPlayed}',
                ),
              ),
              Expanded(
                child: _StatItem(
                  label: 'Victoires',
                  value: '${profile.matchesWon}',
                ),
              ),
              Expanded(
                child: _StatItem(
                  label: 'Défaites',
                  value: '${profile.matchesLost}',
                ),
              ),
              Expanded(
                child: _StatItem(label: 'Win rate', value: '$winRate%'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatItem(
                  label: 'Série en cours',
                  value: '${profile.currentWinStreak}',
                ),
              ),
              Expanded(
                child: _StatItem(
                  label: 'Meilleure série',
                  value: '${profile.bestWinStreak}',
                ),
              ),
              Expanded(
                child: _StatItem(
                  label: 'Meilleur score',
                  value: '${profile.bestScore}',
                ),
              ),
              Expanded(
                child: _StatItem(
                  label: 'Meilleur mot',
                  value: profile.bestWord.isEmpty ? '-' : profile.bestWord,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: GilousColors.textLight,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: GilousColors.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
