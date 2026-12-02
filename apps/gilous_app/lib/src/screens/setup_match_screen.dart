import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gilous_engine/gilous_engine.dart';

import '../state/app_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/responsive_scaffold.dart';
import 'game_flow_screen.dart';

class SetupMatchScreen extends ConsumerStatefulWidget {
  const SetupMatchScreen({super.key, this.initialJoinTab = false});

  final bool initialJoinTab;

  @override
  ConsumerState<SetupMatchScreen> createState() => _SetupMatchScreenState();
}

class _SetupMatchScreenState extends ConsumerState<SetupMatchScreen> {
  late TextEditingController _p1Controller;
  late TextEditingController _p2Controller;
  int _selectedRounds = 3;
  final TextEditingController _codeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final p1 = ref.read(profileProvider).pseudo;
    _p1Controller = TextEditingController(text: p1);
    _p2Controller = TextEditingController(text: 'Joueur 2');
  }

  @override
  void dispose() {
    _p1Controller.dispose();
    _p2Controller.dispose();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dict = ref.watch(dictionaryProvider).valueOrNull;
    const rules = RulesConfig.provisional();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.initialJoinTab ? 'Rejoindre une partie' : 'Nouvelle partie',
        ),
      ),
      body: ResponsiveBody(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (widget.initialJoinTab) ...<Widget>[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          'Code de salle (Internet / Wi-Fi local)',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _codeController,
                          maxLength: 6,
                          textCapitalization: TextCapitalization.characters,
                          decoration: InputDecoration(
                            hintText: 'Ex : A7K9P2',
                            filled: true,
                            fillColor: GilousColors.indigoSurface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Les modes Internet, Wi-Fi local et Bluetooth LE sont connectés aux phases 4 à 6. En attendant, utilisez le mode 2 joueurs sur un appareil ci-dessous.',
                          style: TextStyle(
                            color: GilousColors.textMuted,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          const Icon(
                            Icons.phonelink_ring_rounded,
                            color: GilousColors.lemonAccent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '2 joueurs sur le même appareil',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Écran de passation automatique avant et après la saisie pour masquer le mot à l\'adversaire.',
                        style: TextStyle(
                          color: GilousColors.textMuted,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        key: const Key('input_p1'),
                        controller: _p1Controller,
                        maxLength: 20,
                        decoration: InputDecoration(
                          labelText: 'Joueur 1',
                          filled: true,
                          fillColor: GilousColors.indigoSurface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        key: const Key('input_p2'),
                        controller: _p2Controller,
                        maxLength: 20,
                        decoration: InputDecoration(
                          labelText: 'Joueur 2',
                          filled: true,
                          fillColor: GilousColors.indigoSurface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Nombre de manches',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: rules.allowedRoundCounts.map((count) {
                          final selected = count == _selectedRounds;
                          return ChoiceChip(
                            label: Text('$count'),
                            selected: selected,
                            selectedColor: GilousColors.lemonAccent,
                            labelStyle: TextStyle(
                              color: selected
                                  ? GilousColors.indigoDeep
                                  : GilousColors.textLight,
                              fontWeight: FontWeight.w700,
                            ),
                            onSelected: (_) =>
                                setState(() => _selectedRounds = count),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        key: const Key('btn_start_local_match'),
                        onPressed: dict == null
                            ? null
                            : () {
                                final p1Name = _p1Controller.text.trim().isEmpty
                                    ? 'Joueur 1'
                                    : _p1Controller.text.trim();
                                final p2Name = _p2Controller.text.trim().isEmpty
                                    ? 'Joueur 2'
                                    : _p2Controller.text.trim();
                                final av1 = ref.read(profileProvider).avatarId;
                                ref
                                    .read(localMatchProvider.notifier)
                                    .startLocalMatch(
                                      dict: dict,
                                      player1: Player(
                                        id: 'p1',
                                        pseudo: p1Name,
                                        avatarId: av1,
                                      ),
                                      player2: Player(
                                        id: 'p2',
                                        pseudo: p2Name,
                                        avatarId: av1 == 1 ? 2 : 1,
                                      ),
                                      totalRounds: _selectedRounds,
                                    );
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const GameFlowScreen(),
                                  ),
                                );
                              },
                        icon: const Icon(Icons.casino_rounded),
                        label: const Text('Lancer le tirage au sort'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
