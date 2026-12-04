import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gilous_engine/gilous_engine.dart';

import '../services/wifi_local_service.dart';
import '../state/app_state.dart';
import '../state/online_match_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/responsive_scaffold.dart';
import 'game_flow_screen.dart';
import 'online_game_screen.dart';
import 'qr_scan_screen.dart';

enum _SetupTransportMode { localOneDevice, wifiLocal, internet }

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
  _SetupTransportMode _mode = _SetupTransportMode.localOneDevice;
  Stream<List<DiscoveredWifiHost>>? _mdnsStream;

  @override
  void initState() {
    super.initState();
    final p1 = ref.read(profileProvider).pseudo;
    _p1Controller = TextEditingController(text: p1);
    _p2Controller = TextEditingController(text: 'Joueur 2');
    _codeController = TextEditingController();
    _serverUrlController = TextEditingController(text: 'ws://localhost:8080/ws');
    _mode = widget.initialJoinTab
        ? _SetupTransportMode.internet
        : _SetupTransportMode.localOneDevice;
  }

  @override
  void dispose() {
    _p1Controller.dispose();
    _p2Controller.dispose();
    _codeController.dispose();
    _serverUrlController.dispose();
    super.dispose();
  }

  void _ensureDiscoveryStarted() {
    if (_mdnsStream == null &&
        widget.initialJoinTab &&
        _mode == _SetupTransportMode.wifiLocal) {
      _mdnsStream = ref.read(wifiBridgeProvider).discoverHosts();
    }
  }

  @override
  Widget build(BuildContext context) {
    final dict = ref.watch(dictionaryProvider).valueOrNull;
    final profile = ref.watch(profileProvider);
    final wifiBridge = ref.watch(wifiBridgeProvider);
    const rules = RulesConfig.provisional();

    _ensureDiscoveryStarted();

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
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: SegmentedButton<_SetupTransportMode>(
                  segments: widget.initialJoinTab
                      ? const <ButtonSegment<_SetupTransportMode>>[
                          ButtonSegment<_SetupTransportMode>(
                            value: _SetupTransportMode.internet,
                            icon: Icon(Icons.public_rounded),
                            label: Text('Internet'),
                          ),
                          ButtonSegment<_SetupTransportMode>(
                            value: _SetupTransportMode.wifiLocal,
                            icon: Icon(Icons.wifi_rounded),
                            label: Text('Wi-Fi local'),
                          ),
                        ]
                      : const <ButtonSegment<_SetupTransportMode>>[
                          ButtonSegment<_SetupTransportMode>(
                            value: _SetupTransportMode.localOneDevice,
                            icon: Icon(Icons.phonelink_ring_rounded),
                            label: Text('1 appareil'),
                          ),
                          ButtonSegment<_SetupTransportMode>(
                            value: _SetupTransportMode.wifiLocal,
                            icon: Icon(Icons.wifi_rounded),
                            label: Text('Wi-Fi local'),
                          ),
                          ButtonSegment<_SetupTransportMode>(
                            value: _SetupTransportMode.internet,
                            icon: Icon(Icons.public_rounded),
                            label: Text('Internet'),
                          ),
                        ],
                  selected: <_SetupTransportMode>{_mode},
                  onSelectionChanged: (s) {
                    setState(() {
                      _mode = s.first;
                      if (widget.initialJoinTab &&
                          _mode == _SetupTransportMode.wifiLocal) {
                        _serverUrlController.text = 'ws://192.168.1.10:8080/ws';
                      } else if (_mode == _SetupTransportMode.internet) {
                        _serverUrlController.text = 'ws://localhost:8080/ws';
                      }
                    });
                  },
                ),
              ),
              if (_mode == _SetupTransportMode.localOneDevice &&
                  !widget.initialJoinTab)
                _buildOneDeviceCard(context, dict, rules)
              else if (!widget.initialJoinTab &&
                  _mode == _SetupTransportMode.wifiLocal)
                _buildWifiHostCard(context, dict, profile, wifiBridge, rules)
              else
                _buildRemoteCard(context, profile, wifiBridge, rules),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWifiHostCard(
    BuildContext context,
    dynamic dict,
    PlayerProfile profile,
    WifiLocalPlatformBridge wifiBridge,
    RulesConfig rules,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(Icons.wifi_tethering_rounded,
                    color: GilousColors.lemonAccent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Héberger en Wi-Fi local (sans Internet)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (!wifiBridge.canHost)
              const Text(
                'Un navigateur web ne peut pas héberger de serveur local (Section 8.B). '
                'Utilisez l\'application mobile/desktop pour héberger, ou rejoignez un hôte existant.',
                style: TextStyle(color: GilousColors.penaltyRed),
              )
            else ...<Widget>[
              const Text(
                'Lance un serveur WebSocket + HTTP local, annonce la partie via mDNS et affiche un QR code pour votre adversaire (application ou navigateur).',
                style: TextStyle(color: GilousColors.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 14),
              Text(
                'Nombre de manches',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              _roundSelector(rules),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                key: const Key('btn_host_wifi'),
                onPressed: dict == null
                    ? null
                    : () async {
                        await ref
                            .read(onlineMatchProvider.notifier)
                            .hostWifiMatch(
                              dictionary: dict,
                              pseudo: profile.pseudo,
                              avatarId: profile.avatarId,
                              totalRounds: _selectedRounds,
                            );
                        if (context.mounted) {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute<void>(
                              builder: (_) => const OnlineGameScreen(),
                            ),
                          );
                        }
                      },
                icon: const Icon(Icons.qr_code_2_rounded),
                label: const Text('Créer l\'hôte Wi-Fi local'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRemoteCard(
    BuildContext context,
    PlayerProfile profile,
    WifiLocalPlatformBridge wifiBridge,
    RulesConfig rules,
  ) {
    final isWifiJoin =
        widget.initialJoinTab && _mode == _SetupTransportMode.wifiLocal;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              isWifiJoin
                  ? 'Rejoindre une partie Wi-Fi locale'
                  : (widget.initialJoinTab
                      ? 'Rejoindre une salle Internet'
                      : 'Créer une salle Internet'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (isWifiJoin) ...<Widget>[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const Key('btn_scan_qr'),
                onPressed: () async {
                  final res = await Navigator.of(context)
                      .push<({Uri wsUri, String roomCode})>(
                    MaterialPageRoute<({Uri wsUri, String roomCode})>(
                      builder: (_) => const QrScanScreen(),
                    ),
                  );
                  if (res != null && mounted) {
                    setState(() {
                      _serverUrlController.text = res.wsUri.toString();
                      _codeController.text = res.roomCode;
                    });
                  }
                },
                icon: const Icon(Icons.qr_code_scanner_rounded),
                label: const Text('Scanner un QR code'),
              ),
              if (_mdnsStream != null) ...<Widget>[
                const SizedBox(height: 10),
                StreamBuilder<List<DiscoveredWifiHost>>(
                  stream: _mdnsStream,
                  builder: (context, snapshot) {
                    final hosts = snapshot.data ?? const <DiscoveredWifiHost>[];
                    if (hosts.isEmpty) {
                      return Text(
                        wifiBridge.supportsMdns
                            ? 'Recherche mDNS (_gilous._tcp) en cours...'
                            : 'Découverte mDNS non disponible sur navigateur : scannez ou saisissez l\'adresse.',
                        style: const TextStyle(
                          color: GilousColors.textMuted,
                          fontSize: 12,
                        ),
                      );
                    }
                    return Column(
                      children: hosts
                          .map(
                            (h) => ListTile(
                              dense: true,
                              leading: const Icon(Icons.wifi_rounded,
                                  color: GilousColors.lemonAccent),
                              title: Text(h.name),
                              subtitle: Text('${h.host}:${h.port} · ${h.roomCode}'),
                              trailing: const Icon(Icons.login_rounded),
                              onTap: () {
                                setState(() {
                                  _serverUrlController.text = h.wsUri.toString();
                                  _codeController.text = h.roomCode;
                                });
                              },
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
              ],
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _serverUrlController,
              decoration: InputDecoration(
                labelText: 'Adresse WebSocket (wss:// ou ws://)',
                filled: true,
                fillColor: GilousColors.indigoSurface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (widget.initialJoinTab)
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
              )
            else ...<Widget>[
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
                final rawInput = _serverUrlController.text.trim();
                final parsedQr = parseWifiQrPayload(rawInput);
                final uri = parsedQr?.wsUri ?? Uri.tryParse(rawInput);
                if (uri == null || !uri.hasScheme) return;
                final code = parsedQr?.roomCode ?? _codeController.text;

                final onlineCtrl = ref.read(onlineMatchProvider.notifier);
                if (widget.initialJoinTab) {
                  await onlineCtrl.joinRoom(
                    serverUri: uri,
                    roomCode: code,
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
              icon: Icon(
                  isWifiJoin ? Icons.wifi_rounded : Icons.public_rounded),
              label: Text(
                widget.initialJoinTab
                    ? 'Rejoindre la salle'
                    : 'Créer la salle en ligne',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOneDeviceCard(
    BuildContext context,
    dynamic dict,
    RulesConfig rules,
  ) {
    return Card(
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
              style: TextStyle(color: GilousColors.textMuted, fontSize: 13),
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
                      final p1Name = _p1Controller.text.trim().isEmpty
                          ? 'Joueur 1'
                          : _p1Controller.text.trim();
                      final p2Name = _p2Controller.text.trim().isEmpty
                          ? 'Joueur 2'
                          : _p2Controller.text.trim();
                      final av1 = ref.read(profileProvider).avatarId;
                      ref.read(localMatchProvider.notifier).startLocalMatch(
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
