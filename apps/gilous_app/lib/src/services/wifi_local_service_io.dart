import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:gilous_dict/gilous_dict.dart';
import 'package:gilous_server/gilous_server.dart';
import 'package:nsd/nsd.dart' as nsd;

import 'wifi_local_service.dart';

const String gilousMdnsServiceType = '_gilous._tcp';

class _IoWifiBridge implements WifiLocalPlatformBridge {
  GilousServer? _server;
  nsd.Registration? _registration;
  nsd.Discovery? _discovery;
  StreamController<List<DiscoveredWifiHost>>? _discoveryCtrl;
  final Map<String, DiscoveredWifiHost> _found = <String, DiscoveredWifiHost>{};

  @override
  bool get canHost => !kIsWeb;

  @override
  bool get supportsMdns =>
      !kIsWeb &&
      (Platform.isAndroid ||
          Platform.isIOS ||
          Platform.isMacOS ||
          Platform.isWindows);

  @override
  Future<WifiHostInfo> startHost({
    required FrenchDictionary dictionary,
    required int totalRounds,
    required String hostPseudo,
  }) async {
    await stopHost();

    final server = GilousServer(
      dictionary: dictionary,
      enableWebGuest: true,
    );
    final port = await server.start(
      address: InternetAddress.anyIPv4,
      port: 0,
    );
    final code = server.createLocalHostRoom(totalRounds: totalRounds);
    final ip = await _pickLanIpv4();
    _server = server;

    if (supportsMdns) {
      try {
        _registration = await nsd.register(
          nsd.Service(
            name: 'GILOUS-$code',
            type: gilousMdnsServiceType,
            port: port,
            txt: <String, Uint8List?>{
              'code': Uint8List.fromList(utf8.encode(code)),
              'host': Uint8List.fromList(utf8.encode(hostPseudo)),
            },
          ),
        );
      } catch (_) {
        // Fallback gracieux sur QR code et IP:port si mDNS refuse (pare-feu/simulateur).
      }
    }

    return WifiHostInfo(
      wsUri: Uri.parse('ws://$ip:$port/ws'),
      httpGuestUri: Uri.parse('http://$ip:$port/?join=$code'),
      roomCode: code,
      ipAddress: ip,
      port: port,
    );
  }

  Future<String> _pickLanIpv4() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback && !addr.isLinkLocal) {
            return addr.address;
          }
        }
      }
    } catch (_) {}
    return '127.0.0.1';
  }

  @override
  Future<void> stopHost() async {
    if (_registration != null) {
      try {
        await nsd.unregister(_registration!);
      } catch (_) {}
      _registration = null;
    }
    await _server?.stop();
    _server = null;
  }

  @override
  Stream<List<DiscoveredWifiHost>> discoverHosts() {
    _discoveryCtrl?.close();
    final ctrl = StreamController<List<DiscoveredWifiHost>>.broadcast();
    _discoveryCtrl = ctrl;
    _found.clear();

    if (!supportsMdns) {
      ctrl.add(const <DiscoveredWifiHost>[]);
      return ctrl.stream;
    }

    () async {
      try {
        final disc = await nsd.startDiscovery(gilousMdnsServiceType);
        _discovery = disc;
        disc.addServiceListener((service, status) {
          final host = service.host;
          final port = service.port;
          final codeBytes = service.txt?['code'];
          final code = codeBytes != null
              ? utf8.decode(codeBytes, allowMalformed: true).toUpperCase()
              : '';
          final key = service.name ?? '$host:$port';
          if (status == nsd.ServiceStatus.found &&
              host != null &&
              port != null &&
              code.length == 6) {
            _found[key] = DiscoveredWifiHost(
              name: service.name ?? 'Partie GILOUS',
              host: host,
              port: port,
              roomCode: code,
            );
          } else if (status == nsd.ServiceStatus.lost) {
            _found.remove(key);
          }
          if (!ctrl.isClosed) {
            ctrl.add(_found.values.toList(growable: false));
          }
        });
      } catch (_) {
        if (!ctrl.isClosed) ctrl.add(const <DiscoveredWifiHost>[]);
      }
    }();

    return ctrl.stream;
  }

  @override
  Future<void> stopDiscovery() async {
    if (_discovery != null) {
      try {
        await nsd.stopDiscovery(_discovery!);
      } catch (_) {}
      _discovery = null;
    }
    _found.clear();
    await _discoveryCtrl?.close();
    _discoveryCtrl = null;
  }
}

WifiLocalPlatformBridge createPlatformBridge() => _IoWifiBridge();
