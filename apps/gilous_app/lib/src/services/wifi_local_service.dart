import 'package:gilous_dict/gilous_dict.dart';

import 'wifi_local_service_stub.dart'
    if (dart.library.io) 'wifi_local_service_io.dart' as impl;

/// Interface réseau candidate pour sélection de l'adresse IPv4 locale.
class NetworkInterfaceCandidate {
  const NetworkInterfaceCandidate({
    required this.interfaceName,
    required this.address,
  });

  final String interfaceName;
  final String address;
}

/// Résultat de sélection de l'IPv4 LAN : adresse principale et alternatives.
class WifiIpSelectionResult {
  const WifiIpSelectionResult({
    required this.primaryIp,
    this.alternativeIps = const <String>[],
  });

  final String? primaryIp;
  final List<String> alternativeIps;
}

/// Parse une adresse IPv4 stricte (4 octets 0..255) ou retourne null.
List<int>? parseIpv4Octets(String host) {
  final parts = host.trim().split('.');
  if (parts.length != 4) return null;
  final octets = <int>[];
  for (final p in parts) {
    final v = int.tryParse(p);
    if (v == null || v < 0 || v > 255) return null;
    octets.add(v);
  }
  return octets;
}

/// Indique si [host] est une adresse IPv4 privée RFC1918 (10.x, 172.16-31.x, 192.168.x).
bool isPrivateLanIpv4(String host) {
  final octets = parseIpv4Octets(host);
  if (octets == null) return false;
  final a = octets[0];
  final b = octets[1];
  if (a == 10) return true;
  if (a == 172 && b >= 16 && b <= 31) return true;
  if (a == 192 && b == 168) return true;
  return false;
}

/// Refuse localhost, 127.x, 0.0.0.0, 169.254.x et les adresses non privées (Section 8.B).
bool isValidLocalLanHost(String host) {
  final normalized = host.trim().toLowerCase();
  if (normalized.isEmpty) return false;
  if (normalized == 'localhost' || normalized == '0.0.0.0') return false;
  final octets = parseIpv4Octets(normalized);
  if (octets == null) return false;
  if (octets[0] == 127) return false;
  if (octets[0] == 169 && octets[1] == 254) return false;
  return isPrivateLanIpv4(normalized);
}

/// Sélectionne la meilleure adresse IPv4 LAN parmi les interfaces disponibles (Section 8.B).
class WifiIpSelector {
  static const List<String> _excludedNameTokens = <String>[
    'docker',
    'vethernet',
    'utun',
    'tun',
    'vmnet',
    'rmnet',
    'virbr',
    'vbox',
    'vpn',
    'tailscale',
    'hamachi',
    'loopback',
    'bridge',
    'br-',
  ];

  static bool isExcludedInterface(String interfaceName) {
    final lower = interfaceName.trim().toLowerCase();
    for (final token in _excludedNameTokens) {
      if (lower.contains(token)) return true;
    }
    return false;
  }

  /// Priorité : 0 = Wi-Fi, 1 = Point d'accès, 2 = Ethernet, 3 = Autre LAN privé.
  static int interfacePriority(NetworkInterfaceCandidate candidate) {
    final name = candidate.interfaceName.trim().toLowerCase();
    final ip = candidate.address.trim();

    if (name.contains('softap') ||
        name.contains('hotspot') ||
        name.contains('tether') ||
        name.contains('swlan') ||
        RegExp(r'(^|[^a-z])ap[0-9]*($|[^a-z])').hasMatch(name) ||
        ip == '192.168.43.1' ||
        ip == '172.20.10.1') {
      return 1;
    }
    if (name.contains('wlan') ||
        name.contains('wifi') ||
        name.contains('wi-fi') ||
        name.contains('wlp') ||
        name == 'en0') {
      return 0;
    }
    if (name.contains('eth') ||
        name.contains('lan') ||
        RegExp(r'^en[0-9]+$').hasMatch(name)) {
      return 2;
    }
    return 3;
  }

  static WifiIpSelectionResult selectLanIpv4(
    List<NetworkInterfaceCandidate> candidates,
  ) {
    final valid = <({int priority, String address})>[];
    final seen = <String>{};

    for (final c in candidates) {
      final ip = c.address.trim();
      if (isExcludedInterface(c.interfaceName)) continue;
      if (!isValidLocalLanHost(ip)) continue;
      if (seen.add(ip)) {
        valid.add((priority: interfacePriority(c), address: ip));
      }
    }

    if (valid.isEmpty) {
      return const WifiIpSelectionResult(primaryIp: null);
    }

    valid.sort((a, b) => a.priority.compareTo(b.priority));
    final primary = valid.first.address;
    final alts = valid.skip(1).map((e) => e.address).toList(growable: false);
    return WifiIpSelectionResult(primaryIp: primary, alternativeIps: alts);
  }
}

/// Valide une saisie manuelle IP + Port + Code pour le Wi-Fi local (Section 8.B).
({({Uri wsUri, String roomCode})? parsed, String? error})
    validateWifiManualEntry({
  required String ip,
  required String portText,
  required String roomCode,
}) {
  final cleanIp = ip.trim();
  if (cleanIp.isEmpty) {
    return (parsed: null, error: 'Saisissez l\'adresse IP de l\'hôte.');
  }
  if (!isValidLocalLanHost(cleanIp)) {
    return (
      parsed: null,
      error:
          'Adresse IP invalide pour le Wi-Fi local (localhost, 127.x, 0.0.0.0 et adresses publiques refusés).',
    );
  }
  final port = int.tryParse(portText.trim());
  if (port == null || port < 1 || port > 65535) {
    return (
      parsed: null,
      error: 'Port invalide (entrez un entier entre 1 et 65535).',
    );
  }
  final code = roomCode.trim().toUpperCase();
  if (code.length != 6 || !RegExp(r'^[A-Z0-9]{6}$').hasMatch(code)) {
    return (
      parsed: null,
      error: 'Le code de salle doit contenir 6 caractères alphanumériques.',
    );
  }
  return (
    parsed: (
      wsUri: Uri(scheme: 'ws', host: cleanIp, port: port, path: '/ws'),
      roomCode: code,
    ),
    error: null,
  );
}

class WifiHostInfo {
  const WifiHostInfo({
    required this.wsUri,
    required this.httpGuestUri,
    required this.roomCode,
    required this.ipAddress,
    required this.port,
    this.alternativeIps = const <String>[],
  });

  final Uri wsUri;
  final Uri httpGuestUri;
  final String roomCode;
  final String ipAddress;
  final int port;
  final List<String> alternativeIps;

  /// QR code universel HTTP (Section 8.B) — refuse localhost / 127.x / 0.0.0.0.
  String get qrPayload {
    if (!isValidLocalLanHost(ipAddress) || port < 1 || port > 65535) {
      throw StateError(
        'Impossible de générer un QR code Wi-Fi local avec l\'adresse "$ipAddress".',
      );
    }
    return 'http://$ipAddress:$port/join?c=$roomCode';
  }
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

/// Analyse un QR code ou lien d'invitation Wi-Fi local (Section 8.B).
/// Accepte http://<IPv4>:<port>/join?c=<CODE>, http(s)://.../?join=<CODE> et gilous://wifi?...
/// Refuse localhost, 127.x, 0.0.0.0 et adresses non privées pour les liens locaux.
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
      if (wsUri != null &&
          wsUri.hasScheme &&
          isValidLocalLanHost(wsUri.host)) {
        return (wsUri: wsUri, roomCode: code);
      }
    }
  }

  if ((uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isNotEmpty) {
    final code =
        (uri.queryParameters['c'] ?? uri.queryParameters['join'])?.toUpperCase();
    if (code != null && code.length == 6 && isValidLocalLanHost(uri.host)) {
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
