import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/app_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/responsive_scaffold.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(localHistoryProvider);
    final notifier = ref.read(localHistoryProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique'),
        actions: <Widget>[
          IconButton(
            key: const Key('btn_export_history'),
            tooltip: 'Exporter JSON',
            icon: const Icon(Icons.upload_file_rounded),
            onPressed: history.isEmpty
                ? null
                : () async {
                    final jsonStr = notifier.exportJson();
                    await Clipboard.setData(ClipboardData(text: jsonStr));
                    if (!context.mounted) return;
                    showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Export JSON copié'),
                        content: SizedBox(
                          width: 420,
                          child: SingleChildScrollView(
                            child: SelectableText(
                              jsonStr,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                        actions: <Widget>[
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: const Text('Fermer'),
                          ),
                        ],
                      ),
                    );
                  },
          ),
          IconButton(
            key: const Key('btn_import_history'),
            tooltip: 'Importer JSON',
            icon: const Icon(Icons.download_rounded),
            onPressed: () => _showImportDialog(context, notifier),
          ),
        ],
      ),
      body: ResponsiveBody(
        child: history.isEmpty
            ? const Center(
                child: Text(
                  'Aucune partie enregistrée.\nUtilisez le bouton d\'import en haut à droite si vous avez une sauvegarde JSON.',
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
                  final bot = m.players.firstWhere(
                      (p) => p.pseudo.startsWith('Bot ('),
                      orElse: () => m.players.first);
                  final botLevel = bot.pseudo.startsWith('Bot (')
                      ? RegExp(r'niveau (\d+)').firstMatch(bot.pseudo)?.group(1)
                      : null;
                  return Card(
                    child: ListTile(
                      title: Text('${p1.pseudo} ($s1) vs ${p2.pseudo} ($s2)'),
                      subtitle: Text(
                        '${m.totalRounds} manche(s)${botLevel != null ? ' · contre le bot, niveau $botLevel' : ''} · Vainqueur : $winnerName',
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

  Future<void> _showImportDialog(
    BuildContext context,
    LocalHistoryNotifier notifier,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _ImportHistoryDialog(
        notifier: notifier,
        parentContext: context,
      ),
    );
  }
}

class _ImportHistoryDialog extends StatefulWidget {
  const _ImportHistoryDialog({
    required this.notifier,
    required this.parentContext,
  });

  final LocalHistoryNotifier notifier;
  final BuildContext parentContext;

  @override
  State<_ImportHistoryDialog> createState() => _ImportHistoryDialogState();
}

class _ImportHistoryDialogState extends State<_ImportHistoryDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Importer un historique JSON'),
      content: SizedBox(
        width: 420,
        child: TextField(
          key: const Key('input_import_json'),
          controller: _controller,
          maxLines: 8,
          decoration: const InputDecoration(
            hintText: 'Collez ici le JSON exporté...',
            border: OutlineInputBorder(),
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          key: const Key('btn_confirm_import_json'),
          onPressed: () {
            try {
              final added = widget.notifier.importJson(_controller.text);
              Navigator.of(context).pop();
              if (widget.parentContext.mounted) {
                ScaffoldMessenger.of(widget.parentContext).showSnackBar(
                  SnackBar(content: Text('$added partie(s) importée(s).')),
                );
              }
            } catch (e) {
              if (widget.parentContext.mounted) {
                ScaffoldMessenger.of(widget.parentContext).showSnackBar(
                  SnackBar(content: Text('JSON invalide : $e')),
                );
              }
            }
          },
          child: const Text('Importer'),
        ),
      ],
    );
  }
}
