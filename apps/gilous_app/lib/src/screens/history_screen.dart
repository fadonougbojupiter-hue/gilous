import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/app_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/responsive_scaffold.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(localHistoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Historique')),
      body: ResponsiveBody(
        child: history.isEmpty
            ? const Center(
                child: Text(
                  'Aucune partie terminée dans cette session.\n(La sauvegarde persistante et l\'export JSON arrivent en Phase 7.)',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: GilousColors.textMuted),
                ),
              )
            : ListView.separated(
                itemCount: history.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final m = history[index];
                  final p1 = m.players[0];
                  final p2 = m.players[1];
                  final s1 = m.totalScores[p1.id] ?? 0;
                  final s2 = m.totalScores[p2.id] ?? 0;
                  final winnerName = m.isDraw
                      ? 'Match nul'
                      : m.players
                          .firstWhere((p) => p.id == m.winnerId)
                          .pseudo;
                  return Card(
                    child: ListTile(
                      title: Text('${p1.pseudo} ($s1) vs ${p2.pseudo} ($s2)'),
                      subtitle: Text(
                        '${m.totalRounds} manche(s) · Vainqueur : $winnerName',
                      ),
                      trailing: const Icon(
                        Icons.emoji_events_rounded,
                        color: GilousColors.lemonAccent,
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
