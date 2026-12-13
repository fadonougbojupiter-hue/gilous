import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gilous_progress/gilous_progress.dart' as progress;

import '../state/app_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/responsive_scaffold.dart';

class CollectionScreen extends ConsumerWidget {
  const CollectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Collection')),
      body: ResponsiveBody(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            ElevatedButton.icon(
              key: const Key('btn_unlock_all_dev'),
              onPressed: () async {
                await ref.read(profileProvider.notifier).unlockAllDev();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Mode Dev : tous les thèmes et avatars sont débloqués.',
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.lock_open_rounded),
              label: const Text('Tout débloquer (Mode Dev)'),
            ),
            const SizedBox(height: 16),
            for (final theme in progress.ProgressionConfig.themes)
              _ThemeCard(
                theme: theme,
                unlocked: theme.unlocked ||
                    profile.unlockedThemeIds.contains(theme.id),
              ),
          ],
        ),
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({required this.theme, required this.unlocked});

  final progress.ThemeConfig theme;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: GilousColors.indigoCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: unlocked
              ? GilousColors.lemonAccent.withValues(alpha: 0.5)
              : Colors.white.withValues(alpha: 0.08),
          width: unlocked ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            unlocked ? Icons.check_circle_rounded : Icons.lock_outline,
            color: unlocked
                ? GilousColors.successGreen
                : GilousColors.textMuted,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  theme.name,
                  style: const TextStyle(
                    color: GilousColors.textLight,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  unlocked ? 'Débloqué' : theme.condition,
                  style: TextStyle(
                    color: unlocked
                        ? GilousColors.successGreen
                        : GilousColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
