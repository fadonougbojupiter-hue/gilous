import 'package:gilous_dict/gilous_dict.dart';

import 'wifi_local_service_stub.dart'
    if (dart.library.io) 'wifi_local_service_io.dart' as impl;

class WifiHostInfo {
  const WifiHostInfo({
    required this.wsUri,
    required this.httpGuestUri,
    required this.roomCode,
    required this.ipAddress,
    required this.port,
  });

  final Uri wsUri;
  final Uri httpGuestUri;
  final String roomCode;
  final String ipAddress;
  final int port;

  String get qrPayload =>
      'gilous://wifi?ws=${Uri.encodeComponent(wsUri.toString())}&code=$roomCode';
}

class DiscoveredWifiHost {
  const DiscoveredWifiHost({
    required this.name,
    required this.host,
    required this.port,
    required this.roomCode,
  });

  final String name;
  final String host;
  final int port;
  final String roomCode;

  Uri get wsUri => Uri.parse('ws://$host:$port/ws');
}

/// Analyse un QR code ou lien d'invitation Wi-Fi local (gilous://wifi?... ou http://...?join=...).
({Uri wsUri, String roomCode})? parseWifiQrPayload(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final uri = Uri.tryParse(trimmed);
  if (uri == null) return null;

  if (uri.scheme == 'gilous' && uri.host == 'wifi') {
    final wsRaw = uri.queryParameters['ws'];
    final code = uri.queryParameters['code']?.toUpperCase();
    if (wsRaw != null && code != null && code.length == 6) {
      final wsUri = Uri.tryParse(wsRaw);
      if (wsUri != null && wsUri.hasScheme) {
        return (wsUri: wsUri, roomCode: code);
      }
    }
  }

  if ((uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isNotEmpty) {
    final code = uri.queryParameters['join']?.toUpperCase();
    if (code != null && code.length == 6) {
      final wsScheme = uri.scheme == 'https' ? 'wss' : 'ws';
      final wsUri = Uri(
        scheme: wsScheme,
        host: uri.host,
        port: uri.hasPort ? uri.port : (uri.scheme == 'https' ? 443 : 80),
        path: '/ws',
      );
      return (wsUri: wsUri, roomCode: code);
    }
  }

  return null;
}

abstract class WifiLocalPlatformBridge {
  bool get canHost;
  bool get supportsMdns;
  Future<WifiHostInfo> startHost({
    required FrenchDictionary dictionary,
    required int totalRounds,
    required String hostPseudo,
  });
  Future<void> stopHost();
  Stream<List<DiscoveredWifiHost>> discoverHosts();
  Future<void> stopDiscovery();
}

WifiLocalPlatformBridge createWifiLocalBridge() => impl.createPlatformBridge();
