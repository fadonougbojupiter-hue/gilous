import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/app_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/gilous_design.dart';
import '../widgets/responsive_scaffold.dart';

/// Panneau « Mode test » (rôles `tester`/`admin`, vérifié côté client
/// ici et côté serveur par RLS/RPC) : parties simulées `is_test = true`
/// (aucun XP réel), déblocages virtuels (`tester_unlocks`, jamais les
/// `unlocks` réels) et réinitialisation des données de test en 2 étapes.
class TesterModeScreen extends ConsumerStatefulWidget {
  const TesterModeScreen({super.key});

  @override
  ConsumerState<TesterModeScreen> createState() => _TesterModeScreenState();
}

class _TesterModeScreenState extends ConsumerState<TesterModeScreen> {
  bool _busy = false;
  String? _message;
  final List<String> _simulations = <String>[];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(ref.read(testerUnlocksProvider.notifier).load());
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;
    setState(() => _message = message);
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _simulate(String result) async {
    final score = result == 'win'
        ? 42
        : result == 'loss'
        ? 12
        : 25;
    await _run(() async {
      final ok = await ref
          .read(accountServiceProvider)
          .simulateTestMatch(result, score: score);
      if (ok) {
        setState(() => _simulations.add('$result (is_test = true)'));
        _showMessage(
          'Simulation enregistrée (is_test = true) : '
          'aucun XP réel crédité.',
        );
      } else {
        _showMessage('Simulation impossible (hors ligne ou rôle insuffisant).');
      }
    });
  }

  Future<void> _resetTestData() async {
    final step1 = await showGilousConfirmDialog(
      context,
      title: 'Réinitialiser les données de test ?',
      message:
          'Vos déblocages virtuels et parties simulées seront effacés. '
          'Votre progression réelle ne sera pas touchée.',
      confirmLabel: 'Continuer',
    );
    if (step1 != true || !mounted) return;
    final step2 = await showGilousConfirmDialog(
      context,
      title: 'Confirmer la réinitialisation ?',
      message:
          'Étape 2/2 : cette action est définitive pour les données '
          'de test uniquement (déblocages virtuels, simulations, '
          'événements is_test).',
      confirmLabel: 'Réinitialiser',
    );
    if (step2 != true || !mounted) return;
    await _run(() async {
      final ok = await ref.read(accountServiceProvider).resetMyTestData();
      if (ok) {
        ref.read(testerUnlocksProvider.notifier).clear();
        setState(_simulations.clear);
        _showMessage('Données de test réinitialisées.');
      } else {
        _showMessage(
          'Réinitialisation impossible (hors ligne ou rôle insuffisant).',
        );
      }
    });
  }

  Widget _buildRestricted() {
    return const GilousPanel(
      child: Text(
        'Accès réservé aux rôles tester et admin. Si vous testez l\'application, '
        'demandez à l\'administrateur d\'attribuer le rôle tester à '
        'votre compte (côté serveur uniquement).',
        key: Key('txt_tester_restricted'),
      ),
    );
  }

  Widget _buildPanel(Set<String> unlocks) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const GilousPanel(
          child: Text(
            'Mode test : les déblocages ci-dessous sont virtuels '
            '(tester_unlocks). Ils n\'écrivent jamais dans vos '
            'déblocages réels. Les parties simulées portent '
            'is_test = true et ne créditent aucun XP.',
          ),
        ),
        const SizedBox(height: 16),
        GilousPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const GilousSectionTitle(
                icon: Icons.sports_esports_rounded,
                title: 'Parties simulées',
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: ElevatedButton(
                      key: const Key('btn_test_win'),
                      onPressed: _busy ? null : () => _simulate('win'),
                      child: const Text('Victoire'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      key: const Key('btn_test_loss'),
                      onPressed: _busy ? null : () => _simulate('loss'),
                      child: const Text('Défaite'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      key: const Key('btn_test_draw'),
                      onPressed: _busy ? null : () => _simulate('draw'),
                      child: const Text('Égalité'),
                    ),
                  ),
                ],
              ),
              if (_simulations.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  _simulations.join('\n'),
                  key: const Key('txt_test_simulations'),
                  style: const TextStyle(color: GilousColors.textMuted),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        GilousPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const GilousSectionTitle(
                icon: Icons.lock_open_rounded,
                title: 'Déblocages virtuels',
              ),
              const SizedBox(height: 8),
              Text(
                '${unlocks.length} déblocage(s) virtuel(s) actif(s)',
                key: const Key('txt_test_unlock_count'),
                style: const TextStyle(color: GilousColors.goldLight),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                key: const Key('btn_test_grant_all'),
                onPressed: _busy
                    ? null
                    : () => _run(
                        () => ref
                            .read(testerUnlocksProvider.notifier)
                            .grantAllCatalog(),
                      ),
                icon: const Icon(Icons.lock_open_rounded),
                label: const Text('Tout débloquer (virtuel)'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const Key('btn_test_revoke_all'),
                onPressed: _busy
                    ? null
                    : () => _run(
                        () => ref
                            .read(testerUnlocksProvider.notifier)
                            .revokeAllCatalog(),
                      ),
                icon: const Icon(Icons.lock_outline_rounded),
                label: const Text('Tout verrouiller (virtuel)'),
              ),
              const SizedBox(height: 12),
              for (final entry in const <String, String>{
                'frame': 'Cadres',
                'title': 'Titres',
                'effect': 'Effets',
              }.entries) ...<Widget>[
                Text(
                  entry.value,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: <Widget>[
                    for (var i = 0; i < 3; i++)
                      FilterChip(
                        label: Text('${entry.key}_$i'),
                        selected: unlocks.contains('${entry.key}:$i'),
                        onSelected: _busy
                            ? null
                            : (_) => _run(
                                () => ref
                                    .read(testerUnlocksProvider.notifier)
                                    .toggle(entry.key, '$i'),
                              ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        GilousPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const GilousSectionTitle(
                icon: Icons.delete_forever_rounded,
                title: 'Zone de test',
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('btn_test_reset'),
                onPressed: _busy ? null : _resetTestData,
                icon: const Icon(Icons.delete_forever_rounded),
                label: const Text('Réinitialiser les données de test'),
              ),
              const SizedBox(height: 8),
              const Text(
                'Confirmation en 2 étapes. Efface uniquement les '
                'déblocages virtuels, les simulations et les '
                'événements is_test. XP, niveau, thèmes réels, '
                'trophées et statistiques sont intacts.',
                style: TextStyle(color: GilousColors.textMuted, fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final roleAsync = ref.watch(accountRoleProvider);
    final unlocks = ref.watch(testerUnlocksProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Mode test')),
      body: ResponsiveBody(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              roleAsync.when(
                data: (role) => role.canUseTesterUnlocks
                    ? _buildPanel(unlocks)
                    : _buildRestricted(),
                loading: () =>
                    const GilousLoading(message: 'Vérification du rôle…'),
                error: (e, st) => _buildRestricted(),
              ),
              if (_message != null) ...<Widget>[
                const SizedBox(height: 16),
                Text(
                  _message!,
                  key: const Key('txt_test_message'),
                  style: const TextStyle(color: GilousColors.goldLight),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
