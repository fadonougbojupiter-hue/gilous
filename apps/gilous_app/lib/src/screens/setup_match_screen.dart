import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gilous_engine/gilous_engine.dart';

import '../services/ble_service.dart';
import '../services/wifi_local_service.dart';
import '../state/app_state.dart';
import '../state/online_match_state.dart';
import '../theme/gilous_theme.dart';
import '../widgets/responsive_scaffold.dart';
import 'game_flow_screen.dart';
import 'online_game_screen.dart';
import 'qr_scan_screen.dart';

enum _SetupTransportMode { localOneDevice, wifiLocal, bluetooth, internet }

class SetupMatchScreen extends ConsumerStatefulWidget {
  const SetupMatchScreen({
    super.key,
    this.initialJoinTab = false,
    this.vsBot = false,
  });

  final bool initialJoinTab;
  final bool vsBot;

  @override
  ConsumerState<SetupMatchScreen> createState() => _SetupMatchScreenState();
}

class _SetupMatchScreenState extends ConsumerState<SetupMatchScreen> {
  late TextEditingController _p1Controller;
  late TextEditingController _p2Controller;
  late TextEditingController _codeController;
  late TextEditingController _serverUrlController;
  late TextEditingController _wifiIpController;
  late TextEditingController _wifiPortController;
  String? _remoteError;
  int _selectedRounds = 3;
  int _botLevel = 3;
  _SetupTransportMode _mode = _SetupTransportMode.localOneDevice;
  Stream<List<DiscoveredWifiHost>>? _mdnsStream;
  Stream<List<DiscoveredBleHost>>? _bleScanStream;

  static const Map<int, String> _botLevels = <int, String>{
    1: 'Débutant',
    2: 'Facile',
    3: 'Moyen',
    4: 'Fort',
    5: 'Expert',
  };

  @override
  void initState() {
    super.initState();
    final p1 = ref.read(profileProvider).pseudo;
    _p1Controller = TextEditingController(text: p1);
    _p2Controller = TextEditingController(text: 'Joueur 2');
    _codeController = TextEditingController();
    _serverUrlController = TextEditingController(
      text: 'ws://localhost:8080/ws',
    );
    _wifiIpController = TextEditingController();
    _wifiPortController = TextEditingController(text: '8765');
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
    _wifiIpController.dispose();
    _wifiPortController.dispose();
    super.dispose();
  }

  void _ensureDiscoveryStarted() {
    if (widget.initialJoinTab &&
        _mode == _SetupTransportMode.wifiLocal &&
        _mdnsStream == null) {
      _mdnsStream = ref.read(wifiBridgeProvider).discoverHosts();
    }
    if (widget.initialJoinTab &&
        _mode == _SetupTransportMode.bluetooth &&
        _bleScanStream == null) {
      final ble = ref.read(bleBridgeProvider);
      if (ble.checkGuestSupport().supported) {
        _bleScanStream = ble.scanHosts();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dict = ref.watch(dictionaryProvider).valueOrNull;
    final profile = ref.watch(profileProvider);
    final wifiBridge = ref.watch(wifiBridgeProvider);
    final bleBridge = ref.watch(bleBridgeProvider);
    const rules = RulesConfig.provisional();

    _ensureDiscoveryStarted();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.initialJoinTab ? 'Rejoindre une partie' : 'Nouvelle partie',
        ),
        actions: <Widget>[
          IconButton(
            key: const Key('btn_connection_help'),
            tooltip: 'Aide à la connexion',
            icon: const Icon(Icons.help_outline_rounded),
            onPressed: () => _showConnectionHelpDialog(context),
          ),
        ],
      ),
      body: ResponsiveBody(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (!widget.vsBot)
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
                              label: Text('Wi-Fi'),
                            ),
                            ButtonSegment<_SetupTransportMode>(
                              value: _SetupTransportMode.bluetooth,
                              icon: Icon(Icons.bluetooth_rounded),
                              label: Text('Bluetooth'),
                            ),
                          ]
                        : const <ButtonSegment<_SetupTransportMode>>[
                            ButtonSegment<_SetupTransportMode>(
                              value: _SetupTransportMode.localOneDevice,
                              icon: Icon(Icons.phonelink_ring_rounded),
                              label: Text('1 app.'),
                            ),
                            ButtonSegment<_SetupTransportMode>(
                              value: _SetupTransportMode.wifiLocal,
                              icon: Icon(Icons.wifi_rounded),
                              label: Text('Wi-Fi'),
                            ),
                            ButtonSegment<_SetupTransportMode>(
                              value: _SetupTransportMode.bluetooth,
                              icon: Icon(Icons.bluetooth_rounded),
                              label: Text('BLE'),
                            ),
                            ButtonSegment<_SetupTransportMode>(
                              value: _SetupTransportMode.internet,
                              icon: Icon(Icons.public_rounded),
                              label: Text('Web'),
                            ),
                          ],
                    selected: <_SetupTransportMode>{_mode},
                    onSelectionChanged: (s) {
                      setState(() {
                        _mode = s.first;
                        _remoteError = null;
                      });
                    },
                  ),
                ),
              if (widget.vsBot && !widget.initialJoinTab)
                _buildBotCard(context, dict, rules)
              else if (_mode == _SetupTransportMode.localOneDevice &&
                  !widget.initialJoinTab)
                _buildOneDeviceCard(context, dict, rules)
              else if (!widget.initialJoinTab &&
                  _mode == _SetupTransportMode.wifiLocal)
                _buildWifiHostCard(context, dict, profile, wifiBridge, rules)
              else if (_mode == _SetupTransportMode.bluetooth)
                _buildBluetoothCard(context, dict, profile, bleBridge, rules)
              else
                _buildRemoteCard(context, profile, wifiBridge, rules),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBluetoothCard(
    BuildContext context,
    dynamic dict,
    PlayerProfile profile,
    BlePlatformBridge bleBridge,
    RulesConfig rules,
  ) {
    final isHost = !widget.initialJoinTab;
    final check = isHost
        ? bleBridge.checkHostSupport()
        : bleBridge.checkGuestSupport();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.bluetooth_rounded,
                  color: GilousColors.goldLight,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isHost
                        ? 'Héberger en Bluetooth LE (sans Internet)'
                        : 'Rejoindre en Bluetooth LE',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  key: const Key('btn_help_ble'),
                  tooltip: 'Aide Bluetooth',
                  icon: const Icon(
                    Icons.help_outline_rounded,
                    color: GilousColors.goldLight,
                    size: 20,
                  ),
                  onPressed: () => _showConnectionHelpDialog(context),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const _ConnectionHelpBanner(
              text: 'Activez le Bluetooth sur les deux appareils et autorisez la détection. L\'hôte crée la partie, l\'invité cherche l\'appareil dans la liste.',
              limitation: 'Limitations : un navigateur (Chrome/Edge uniquement) peut seulement rejoindre ; Safari/iOS Web doivent utiliser Wi-Fi local ou Internet.',
            ),
            const SizedBox(height: 8),
            if (!check.supported) ...<Widget>[
              Text(
                check.reason ??
                    'Bluetooth LE non disponible sur cette plateforme.',
                style: const TextStyle(color: GilousColors.penaltyRed),
              ),
              const SizedBox(height: 12),
              _buildFallbackButtons(),
            ] else if (isHost) ...<Widget>[
              if (check.reason != null) ...<Widget>[
                Text(
                  check.reason!,
                  style: const TextStyle(
                    color: GilousColors.goldLight,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              const Text(
                'Annonce un service GATT GILOUS à proximité. Les messages sont automatiquement découpés selon le MTU.',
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
                key: const Key('btn_host_ble'),
                onPressed: dict == null
                    ? null
                    : () async {
                        await ref
                            .read(onlineMatchProvider.notifier)
                            .hostBleMatch(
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
                icon: const Icon(Icons.bluetooth_searching_rounded),
                label: const Text('Créer l\'hôte Bluetooth'),
              ),
            ] else ...<Widget>[
              StreamBuilder<List<DiscoveredBleHost>>(
                stream: _bleScanStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          '${snapshot.error}',
                          style: const TextStyle(
                            color: GilousColors.penaltyRed,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _buildFallbackButtons(),
                      ],
                    );
                  }
                  final devices = snapshot.data ?? const <DiscoveredBleHost>[];
                  if (devices.isEmpty) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        const Text(
                          'Recherche d\'hôtes GILOUS en Bluetooth LE...',
                          style: TextStyle(color: GilousColors.textMuted),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () {
                            setState(() {
                              _bleScanStream = bleBridge.scanHosts();
                            });
                          },
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Relancer le scan'),
                        ),
                      ],
                    );
                  }
                  return Column(
                    children: devices
                        .map(
                          (d) => ListTile(
                            leading: const Icon(
                              Icons.bluetooth_connected_rounded,
                              color: GilousColors.goldLight,
                            ),
                            title: Text(d.name),
                            subtitle: Text(d.id),
                            trailing: const Icon(Icons.login_rounded),
                            onTap: () async {
                              await ref
                                  .read(onlineMatchProvider.notifier)
                                  .joinBleMatch(
                                    device: d,
                                    pseudo: profile.pseudo,
                                    avatarId: profile.avatarId,
                                  );
                              if (context.mounted) {
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const OnlineGameScreen(),
                                  ),
                                );
                              }
                            },
                          ),
                        )
                        .toList(),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFallbackButtons() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        OutlinedButton.icon(
          key: const Key('btn_fallback_wifi'),
          onPressed: () =>
              setState(() => _mode = _SetupTransportMode.wifiLocal),
          icon: const Icon(Icons.wifi_rounded),
          label: const Text('Passer en Wi-Fi local'),
        ),
        OutlinedButton.icon(
          key: const Key('btn_fallback_internet'),
          onPressed: () => setState(() => _mode = _SetupTransportMode.internet),
          icon: const Icon(Icons.public_rounded),
          label: const Text('Passer en Internet'),
        ),
      ],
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
                const Icon(
                  Icons.wifi_tethering_rounded,
                  color: GilousColors.goldLight,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Héberger en Wi-Fi local (sans Internet)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  key: const Key('btn_help_wifi_host'),
                  tooltip: 'Aide Wi-Fi local',
                  icon: const Icon(
                    Icons.help_outline_rounded,
                    color: GilousColors.goldLight,
                    size: 20,
                  ),
                  onPressed: () => _showConnectionHelpDialog(context),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const _ConnectionHelpBanner(
              text: 'Assurez-vous que les deux appareils sont sur le même réseau Wi-Fi. L\'hôte lance la partie et affiche un QR code. L\'invité le scanne.',
              limitation: 'Sur iOS, le réseau local nécessite une autorisation système. Un navigateur web ne peut pas héberger.',
            ),
            const SizedBox(height: 8),
            if (!wifiBridge.canHost) ...<Widget>[
              const Text(
                'Un navigateur web ne peut pas héberger de serveur local (Section 8.B). '
                'Utilisez l\'application mobile/desktop pour héberger, ou rejoignez un hôte existant.',
                style: TextStyle(color: GilousColors.penaltyRed),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () =>
                    setState(() => _mode = _SetupTransportMode.internet),
                icon: const Icon(Icons.public_rounded),
                label: const Text('Passer en Internet'),
              ),
            ] else ...<Widget>[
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
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    isWifiJoin
                        ? 'Rejoindre une partie Wi-Fi locale'
                        : (widget.initialJoinTab
                              ? 'Rejoindre une salle Internet'
                              : 'Créer une salle Internet'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (isWifiJoin)
                  IconButton(
                    key: const Key('btn_help_wifi_join'),
                    tooltip: 'Aide Wi-Fi local',
                    icon: const Icon(
                      Icons.help_outline_rounded,
                      color: GilousColors.goldLight,
                      size: 20,
                    ),
                    onPressed: () => _showConnectionHelpDialog(context),
                  ),
              ],
            ),
            if (isWifiJoin) ...<Widget>[
              const SizedBox(height: 6),
              const _ConnectionHelpBanner(
                text: 'Assurez-vous que les deux appareils sont sur le même réseau Wi-Fi. L\'hôte lance la partie et affiche un QR code. L\'invité le scanne.',
                limitation: 'Sur iOS, le réseau local nécessite d\'accepter l\'autorisation « Réseau local ». Vous pouvez aussi sélectionner la partie détectée ci-dessous.',
              ),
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
                      _wifiIpController.text = res.wsUri.host;
                      _wifiPortController.text = '${res.wsUri.port}';
                      _serverUrlController.text = res.wsUri.toString();
                      _codeController.text = res.roomCode;
                      _remoteError = null;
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
                              leading: const Icon(
                                Icons.wifi_rounded,
                                color: GilousColors.goldLight,
                              ),
                              title: Text(h.name),
                              subtitle: Text(
                                '${h.host}:${h.port} · ${h.roomCode}',
                              ),
                              trailing: const Icon(Icons.login_rounded),
                              onTap: () {
                                setState(() {
                                  _wifiIpController.text = h.host;
                                  _wifiPortController.text = '${h.port}';
                                  _serverUrlController.text = h.wsUri
                                      .toString();
                                  _codeController.text = h.roomCode;
                                  _remoteError = null;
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
            if (isWifiJoin)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    flex: 2,
                    child: TextField(
                      key: const Key('input_wifi_ip'),
                      controller: _wifiIpController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Adresse IP de l\'hôte',
                        hintText: 'Ex : 192.168.1.15',
                        filled: true,
                        fillColor: GilousColors.indigoSurface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      key: const Key('input_wifi_port'),
                      controller: _wifiPortController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Port',
                        hintText: '8765',
                        filled: true,
                        fillColor: GilousColors.indigoSurface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              )
            else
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
            if (_remoteError != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                _remoteError!,
                style: const TextStyle(
                  color: GilousColors.penaltyRed,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 16),
            ElevatedButton.icon(
              key: const Key('btn_start_online_match'),
              onPressed: () async {
                late final Uri uri;
                late final String code;

                if (isWifiJoin) {
                  final check = validateWifiManualEntry(
                    ip: _wifiIpController.text,
                    portText: _wifiPortController.text,
                    roomCode: _codeController.text,
                  );
                  if (check.parsed == null) {
                    setState(() => _remoteError = check.error);
                    return;
                  }
                  setState(() => _remoteError = null);
                  uri = check.parsed!.wsUri;
                  code = check.parsed!.roomCode;
                } else {
                  final rawInput = _serverUrlController.text.trim();
                  final parsedQr = parseWifiQrPayload(rawInput);
                  final parsedUri = parsedQr?.wsUri ?? Uri.tryParse(rawInput);
                  if (parsedUri == null || !parsedUri.hasScheme) {
                    setState(
                      () => _remoteError = 'Adresse WebSocket invalide.',
                    );
                    return;
                  }
                  setState(() => _remoteError = null);
                  uri = parsedUri;
                  code = parsedQr?.roomCode ?? _codeController.text;
                }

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
                isWifiJoin ? Icons.wifi_rounded : Icons.public_rounded,
              ),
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
                  color: GilousColors.goldLight,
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
    );
  }

  Widget _buildBotCard(BuildContext context, dynamic dict, RulesConfig rules) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(Icons.smart_toy, color: GilousColors.goldLight),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Contre le bot',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              "Le joueur 2 est un bot integre a l'application (pas de second appareil, pas d'Internet).",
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
            const SizedBox(height: 12),
            Text(
              'Nombre de manches',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            _roundSelector(rules),
            const SizedBox(height: 18),
            Text(
              'Niveau du bot',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _botLevels.entries.map((entry) {
                final selected = _botLevel == entry.key;
                return ChoiceChip(
                  label: Text('${entry.key} — ${entry.value}'),
                  selected: selected,
                  selectedColor: GilousColors.goldLight,
                  labelStyle: TextStyle(
                    color: selected
                        ? GilousColors.indigoDeep
                        : GilousColors.textLight,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() => _botLevel = entry.key),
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
                              id: 'bot',
                              pseudo: 'Joueur 2',
                              avatarId: 0,
                            ),
                            totalRounds: _selectedRounds,
                            vsBot: true,
                            botLevel: _botLevel,
                          );
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                          builder: (_) => const GameFlowScreen(),
                        ),
                      );
                    },
              icon: const Icon(Icons.smart_toy),
              label: const Text('Lancer contre le bot'),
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
          selectedColor: GilousColors.goldLight,
          labelStyle: TextStyle(
            color: selected ? GilousColors.indigoDeep : GilousColors.textLight,
            fontWeight: FontWeight.w700,
          ),
          onSelected: (_) => setState(() => _selectedRounds = count),
        );
      }).toList(),
    );
  }

  void _showConnectionHelpDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: <Widget>[
            Icon(Icons.help_outline_rounded, color: GilousColors.goldLight),
            SizedBox(width: 8),
            Expanded(child: Text('Aide à la connexion')),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Wi-Fi local (sans Internet)',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: GilousColors.goldLight,
                ),
              ),
              SizedBox(height: 4),
              Text(
                '• Assurez-vous que les deux appareils sont sur le même réseau Wi-Fi. L\'hôte lance la partie et affiche un QR code. L\'invité le scanne (ou sélectionne l\'hôte détecté).\n'
                '• Limitations : sur iOS, le réseau local nécessite d\'accepter l\'autorisation « Réseau local ». Un navigateur web ne peut pas héberger mais peut rejoindre via l\'adresse locale.',
                style: TextStyle(fontSize: 13, height: 1.4),
              ),
              SizedBox(height: 12),
              Text(
                'Bluetooth LE (sans Internet)',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: GilousColors.goldLight,
                ),
              ),
              SizedBox(height: 4),
              Text(
                '• Activez le Bluetooth sur les deux appareils et autorisez la détection. L\'hôte crée la partie, l\'invité cherche l\'appareil dans la liste.\n'
                '• Limitations : un navigateur (Chrome/Edge uniquement) ne peut pas héberger ; Safari/iOS Web doivent passer par le Wi-Fi local ou Internet.',
                style: TextStyle(fontSize: 13, height: 1.4),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Compris'),
          ),
        ],
      ),
    );
  }
}

class _ConnectionHelpBanner extends StatelessWidget {
  const _ConnectionHelpBanner({required this.text, required this.limitation});

  final String text;
  final String limitation;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: GilousColors.indigoSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: GilousColors.goldLight.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.only(top: 2, right: 8),
            child: Icon(
              Icons.info_outline_rounded,
              size: 18,
              color: GilousColors.goldLight,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  text,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: GilousColors.textLight,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  limitation,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.3,
                    color: GilousColors.textMuted,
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
