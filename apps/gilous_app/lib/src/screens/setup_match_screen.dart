import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gilous_engine/gilous_engine.dart';

import '../state/app_state.dart';
import '../state/online_match_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/responsive_scaffold.dart';
import 'game_flow_screen.dart';
import 'online_game_screen.dart';

class SetupMatchScreen extends ConsumerStatefulWidget {
  const SetupMatchScreen({super.key, this.initialJoinTab = false});

  final bool initialJoinTab;

  @override
  ConsumerState<SetupMatchScreen> createState() => _SetupMatchScreenState();
}

class _SetupMatchScreenState extends ConsumerState<SetupMatchScreen> {
  late TextEditingController _p1Controller;
  late TextEditingController _p2Controller;
  late TextEditingController _codeController;
  late TextEditingController _serverUrlController;
  int _selectedRounds = 3;
  bool _onlineMode = false;

  @override
  void initState() {
    super.initState();
    final p1 = ref.read(profileProvider).pseudo;
    _p1Controller = TextEditingController(text: p1);
    _p2Controller = TextEditingController(text: 'Joueur 2');
    _codeController = TextEditingController();
    _serverUrlController = TextEditingController(text: 'ws://localhost:8080/ws');
    _onlineMode = widget.initialJoinTab;
  }

  @override
  void dispose() {
    _p1Controller.dispose();
    _p2Controller.dispose();
    _codeController.dispose();
    _serverUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dict = ref.watch(dictionaryProvider).valueOrNull;
    final profile = ref.watch(profileProvider);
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
              if (!widget.initialJoinTab)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: SegmentedButton<bool>(
                    segments: const <ButtonSegment<bool>>[
                      ButtonSegment<bool>(
                        value: false,
                        icon: Icon(Icons.phonelink_ring_rounded),
                        label: Text('2 sur 1 appareil'),
                      ),
                      ButtonSegment<bool>(
                        value: true,
                        icon: Icon(Icons.public_rounded),
                        label: Text('Internet'),
                      ),
                    ],
                    selected: <bool>{_onlineMode},
                    onSelectionChanged: (s) =>
                        setState(() => _onlineMode = s.first),
                  ),
                ),
              if (widget.initialJoinTab || _onlineMode)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          widget.initialJoinTab
                              ? 'Rejoindre une salle Internet'
                              : 'Créer une salle Internet',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _serverUrlController,
                          decoration: InputDecoration(
                            labelText: 'Adresse serveur WebSocket (wss:// ou ws://)',
                            filled: true,
                            fillColor: GilousColors.indigoSurface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (widget.initialJoinTab) ...<Widget>[
                          TextField(
                            key: const Key('input_room_code'),
                            controller: _codeController,
                            maxLength: 6,
                            textCapitalization: TextCapitalization.characters,
                            decoration: InputDecoration(
                              labelText: 'Code de salle (6 caractères)',
                              hintText: 'Ex : A7K9P2',
                              filled: true,
                              fillColor: GilousColors.indigoSurface,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ] else ...<Widget>[
                          Text(
                            'Nombre de manches',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          _roundSelector(rules),
                        ],
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          key: const Key('btn_start_online_match'),
                          onPressed: () async {
                            final uri = Uri.tryParse(
                              _serverUrlController.text.trim(),
                            );
                            if (uri == null || !uri.hasScheme) return;
                            final onlineCtrl =
                                ref.read(onlineMatchProvider.notifier);
                            if (widget.initialJoinTab) {
                              await onlineCtrl.joinRoom(
                                serverUri: uri,
                                roomCode: _codeController.text,
                                pseudo: profile.pseudo,
                                avatarId: profile.avatarId,
                              );
                            } else {
                              await onlineCtrl.createRoom(
                                serverUri: uri,
                                pseudo: profile.pseudo,
                                avatarId: profile.avatarId,
                                totalRounds: _selectedRounds,
                              );
                            }
                            if (context.mounted) {
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute<void>(
                                  builder: (_) => const OnlineGameScreen(),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.public_rounded),
                          label: Text(
                            widget.initialJoinTab
                                ? 'Rejoindre la salle'
                                : 'Créer la salle en ligne',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (!widget.initialJoinTab && !_onlineMode)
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
                        _roundSelector(rules),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          key: const Key('btn_start_local_match'),
                          onPressed: dict == null
                              ? null
                              : () {
                                  final p1Name =
                                      _p1Controller.text.trim().isEmpty
                                          ? 'Joueur 1'
                                          : _p1Controller.text.trim();
                                  final p2Name =
                                      _p2Controller.text.trim().isEmpty
                                          ? 'Joueur 2'
                                          : _p2Controller.text.trim();
                                  final av1 =
                                      ref.read(profileProvider).avatarId;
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

  Widget _roundSelector(RulesConfig rules) {
    return Wrap(
      spacing: 8,
      children: rules.allowedRoundCounts.map((count) {
        final selected = count == _selectedRounds;
        return ChoiceChip(
          label: Text('$count'),
          selected: selected,
          selectedColor: GilousColors.lemonAccent,
          labelStyle: TextStyle(
            color: selected ? GilousColors.indigoDeep : GilousColors.textLight,
            fontWeight: FontWeight.w700,
          ),
          onSelected: (_) => setState(() => _selectedRounds = count),
        );
      }).toList(),
    );
  }
}
