import 'dart:convert';

import 'package:gilous_engine/gilous_engine.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persistance locale multiplateforme (Android, iOS, Windows, macOS, Web).
class LocalStorageService {
  static const String _kSettingsKey = 'gilous_settings_v1';
  static const String _kProfileKey = 'gilous_profile_v1';
  static const String _kHistoryKey = 'gilous_history_v1';
  static const String _kActiveMatchKey = 'gilous_active_match_v1';

  Future<SharedPreferences?> _prefs() async {
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  Future<({bool sounds, bool music, double soundVolume, double musicVolume, bool vibrations, bool highContrast})> loadSettings() async {
    final p = await _prefs();
    final raw = p?.getString(_kSettingsKey);
    if (raw == null) {
      return (sounds: true, music: true, soundVolume: 1.0, musicVolume: 0.8, vibrations: true, highContrast: false);
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return (
        sounds: map['sounds'] as bool? ?? true,
        music: map['music'] as bool? ?? true,
        soundVolume: (map['soundVolume'] as num?)?.toDouble() ?? 1.0,
        musicVolume: (map['musicVolume'] as num?)?.toDouble() ?? 0.8,
        vibrations: map['vibrations'] as bool? ?? true,
        highContrast: map['highContrast'] as bool? ?? false,
      );
    } catch (_) {
      return (sounds: true, music: true, soundVolume: 1.0, musicVolume: 0.8, vibrations: true, highContrast: false);
    }
  }

  Future<void> saveSettings({
    required bool sounds,
    required bool music,
    required double soundVolume,
    required double musicVolume,
    required bool vibrations,
    required bool highContrast,
  }) async {
    final p = await _prefs();
    await p?.setString(
      _kSettingsKey,
      jsonEncode(<String, dynamic>{
        'sounds': sounds,
        'music': music,
        'soundVolume': soundVolume,
        'musicVolume': musicVolume,
        'vibrations': vibrations,
        'highContrast': highContrast,
      }),
    );
  }


  Future<({String pseudo, int avatarId})> loadProfile() async {
    final p = await _prefs();
    final raw = p?.getString(_kProfileKey);
    if (raw == null) return (pseudo: 'Joueur 1', avatarId: 1);
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return (
        pseudo: map['pseudo'] as String? ?? 'Joueur 1',
        avatarId: (map['avatarId'] as num?)?.toInt() ?? 1,
      );
    } catch (_) {
      return (pseudo: 'Joueur 1', avatarId: 1);
    }
  }

  Future<void> saveProfile({
    required String pseudo,
    required int avatarId,
  }) async {
    final p = await _prefs();
    await p?.setString(
      _kProfileKey,
      jsonEncode(<String, dynamic>{
        'pseudo': pseudo,
        'avatarId': avatarId,
      }),
    );
  }

  Future<List<MatchSnapshot>> loadHistory() async {
    final p = await _prefs();
    final raw = p?.getString(_kHistoryKey);
    if (raw == null) return const <MatchSnapshot>[];
    try {
      return parseHistoryJson(raw);
    } catch (_) {
      return const <MatchSnapshot>[];
    }
  }

  Future<void> saveHistory(List<MatchSnapshot> matches) async {
    final p = await _prefs();
    await p?.setString(_kHistoryKey, exportHistoryJson(matches));
  }

  Future<MatchSnapshot?> loadActiveMatch() async {
    final p = await _prefs();
    final raw = p?.getString(_kActiveMatchKey);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return MatchSnapshot.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveActiveMatch(MatchSnapshot? snapshot) async {
    final p = await _prefs();
    if (p == null) return;
    if (snapshot == null) {
      await p.remove(_kActiveMatchKey);
    } else {
      await p.setString(_kActiveMatchKey, jsonEncode(snapshot.toJson()));
    }
  }

  static String exportHistoryJson(List<MatchSnapshot> matches) {
    return const JsonEncoder.withIndent('  ').convert(<String, dynamic>{
      'format': 'gilous-history',
      'version': 1,
      'matches': matches.map((m) => m.toJson()).toList(),
    });
  }

  static List<MatchSnapshot> parseHistoryJson(String raw) {
    final decoded = jsonDecode(raw);
    final List<dynamic> list;
    if (decoded is List<dynamic>) {
      list = decoded;
    } else if (decoded is Map<String, dynamic> &&
        decoded['matches'] is List<dynamic>) {
      list = decoded['matches'] as List<dynamic>;
    } else {
      throw const FormatException('Format JSON historique invalide.');
    }
    return list
        .map((e) => MatchSnapshot.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}
