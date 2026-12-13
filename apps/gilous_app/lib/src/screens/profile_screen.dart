import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gilous_progress/gilous_progress.dart' as progress;

import '../state/app_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/responsive_scaffold.dart';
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
                decoration: InputDecoration(
                  labelText: 'Pseudonyme',
                  filled: true,
                  fillColor: GilousColors.indigoCard,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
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
                      onTap: () => setState(() => _selectedAvatarId = av.id),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        decoration: BoxDecoration(
                          color: selected
                              ? av.color.withValues(alpha: 0.25)
                              : GilousColors.indigoCard,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? GilousColors.lemonAccent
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
                          ],
                        ),
                      ),
                    );
                  },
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

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: GilousColors.indigoCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: avatarById(profile.avatarId).color
                    .withValues(alpha: 0.22),
                child: Icon(
                  avatarById(profile.avatarId).icon,
                  size: 36,
                  color: avatarById(profile.avatarId).color,
                ),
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
                            color: GilousColors.lemonAccent,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _rankColor(profile.rank)
                                .withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            profile.rank.label,
                            style: TextStyle(
                              color: _rankColor(profile.rank),
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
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
              LinearProgressIndicator(
                value: xpProgress,
                minHeight: 10,
                borderRadius: BorderRadius.circular(5),
                backgroundColor: Colors.white.withValues(alpha: 0.1),
                valueColor: AlwaysStoppedAnimation<Color>(
                  GilousColors.lemonAccent,
                ),
              ),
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
