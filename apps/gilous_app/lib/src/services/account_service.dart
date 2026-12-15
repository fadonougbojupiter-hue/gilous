import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_service.dart';

/// Rôle du compte (`profiles.role`), attribué uniquement côté serveur
/// (SQL Editor / dashboard). Le client ne peut jamais l'écrire : les
/// triggers `profiles_guard_role[_insert]` lèvent une erreur 42501.
enum AccountRole {
  player,
  tester,
  admin,
  unknown;

  static AccountRole fromString(Object? value) {
    switch (value?.toString()) {
      case 'tester':
        return AccountRole.tester;
      case 'admin':
        return AccountRole.admin;
      case 'player':
        return AccountRole.player;
      default:
        return AccountRole.unknown;
    }
  }

  bool get isTester => this == AccountRole.tester;
  bool get isAdmin => this == AccountRole.admin;

  /// Accès virtuel aux déblocages de test (table `tester_unlocks`,
  /// jamais les `unlocks` réels).
  bool get canUseTesterUnlocks =>
      this == AccountRole.tester || this == AccountRole.admin;
}

/// Clé d'un déblocage virtuel testeur : `kind:itemId`
/// (kind ∈ theme/avatar/frame/title/effect, itemId en texte).
class TesterUnlock {
  const TesterUnlock({required this.kind, required this.itemId});

  final String kind;
  final String itemId;

  String get key => '$kind:$itemId';

  static TesterUnlock parse(String key) {
    final idx = key.indexOf(':');
    if (idx < 0) return TesterUnlock(kind: key, itemId: '');
    return TesterUnlock(
      kind: key.substring(0, idx),
      itemId: key.substring(idx + 1),
    );
  }
}

/// Cle de plateforme pour `installations.platform` (contrainte SQL).
String platformKeyFor({required bool isWeb, required TargetPlatform platform}) {
  if (isWeb) return 'web';
  switch (platform) {
    case TargetPlatform.android:
      return 'android';
    case TargetPlatform.iOS:
      return 'ios';
    case TargetPlatform.macOS:
      return 'macos';
    case TargetPlatform.windows:
      return 'windows';
    default:
      return 'unknown';
  }
}

/// Plateforme courante (Web d'abord, sinon plateforme Flutter).
String currentPlatformKey() =>
    platformKeyFor(isWeb: kIsWeb, platform: defaultTargetPlatform);

/// Agregats du dashboard admin (RPC `admin_dashboard_stats`).
/// Aucune donnee personnelle : uniquement des compteurs, les parties
/// de test (`is_test = true`) sont exclues cote serveur.
class AdminDashboardStats {
  const AdminDashboardStats({
    required this.period,
    required this.accountsTotal,
    required this.accountsNewPeriod,
    required this.accountsNewToday,
    required this.accountsNew7d,
    required this.accountsNew30d,
    required this.activeToday,
    required this.active7d,
    required this.active30d,
    required this.lastKnownActivity,
    required this.installsTotal,
    required this.installsNewToday,
    required this.installsNew7d,
    required this.installsNew30d,
    required this.installsByPlatform,
    required this.matchesTotal,
    required this.matchesToday,
    required this.matchesWeek,
    required this.matchesMonth,
    required this.matchesByMode,
  });

  final String period;
  final int accountsTotal;
  final int accountsNewPeriod;
  final int accountsNewToday;
  final int accountsNew7d;
  final int accountsNew30d;
  final int activeToday;
  final int active7d;
  final int active30d;
  final String? lastKnownActivity;
  final int installsTotal;
  final int installsNewToday;
  final int installsNew7d;
  final int installsNew30d;
  final Map<String, int> installsByPlatform;
  final int matchesTotal;
  final int matchesToday;
  final int matchesWeek;
  final int matchesMonth;
  final Map<String, int> matchesByMode;

  static const AdminDashboardStats empty = AdminDashboardStats(
    period: '30d',
    accountsTotal: 0,
    accountsNewPeriod: 0,
    accountsNewToday: 0,
    accountsNew7d: 0,
    accountsNew30d: 0,
    activeToday: 0,
    active7d: 0,
    active30d: 0,
    lastKnownActivity: null,
    installsTotal: 0,
    installsNewToday: 0,
    installsNew7d: 0,
    installsNew30d: 0,
    installsByPlatform: <String, int>{},
    matchesTotal: 0,
    matchesToday: 0,
    matchesWeek: 0,
    matchesMonth: 0,
    matchesByMode: <String, int>{},
  );

  static int _asInt(Object? v) {
    if (v is num) return v.toInt();
    return int.tryParse('${v ?? ''}') ?? 0;
  }

  static Map<String, int> _asIntMap(Object? v) {
    if (v is Map) {
      return v.map((k, val) => MapEntry<String, int>('$k', _asInt(val)));
    }
    return const <String, int>{};
  }

  static Map<String, dynamic> _asMap(Object? v) {
    if (v is Map) return Map<String, dynamic>.from(v);
    return const <String, dynamic>{};
  }

  factory AdminDashboardStats.fromJson(Map<String, dynamic> json) {
    final accounts = _asMap(json['accounts']);
    final activity = _asMap(json['activity']);
    final installs = _asMap(json['installations']);
    final matches = _asMap(json['matches']);
    return AdminDashboardStats(
      period: '${json['period'] ?? '30d'}',
      accountsTotal: _asInt(accounts['total']),
      accountsNewPeriod: _asInt(accounts['new_period']),
      accountsNewToday: _asInt(accounts['new_today']),
      accountsNew7d: _asInt(accounts['new_7d']),
      accountsNew30d: _asInt(accounts['new_30d']),
      activeToday: _asInt(activity['active_today']),
      active7d: _asInt(activity['active_7d']),
      active30d: _asInt(activity['active_30d']),
      lastKnownActivity: activity['last_known_activity']?.toString(),
      installsTotal: _asInt(installs['total']),
      installsNewToday: _asInt(installs['new_today']),
      installsNew7d: _asInt(installs['new_7d']),
      installsNew30d: _asInt(installs['new_30d']),
      installsByPlatform: _asIntMap(installs['by_platform']),
      matchesTotal: _asInt(matches['total']),
      matchesToday: _asInt(matches['today']),
      matchesWeek: _asInt(matches['week']),
      matchesMonth: _asInt(matches['month']),
      matchesByMode: _asIntMap(matches['by_mode']),
    );
  }
}

/// Accès comptes/rôles/testeur/admin au-dessus de [AuthService].
/// Ne lève jamais : en cas d'échec réseau ou de service indisponible,
/// renvoie une valeur sûre (rôle inconnu, ensemble vide, false).
/// N'écrit jamais `profiles.role` ni la table `unlocks` réelle.
class AccountService {
  AccountService(this._auth);

  final AuthService _auth;

  /// Rôle du compte connecté, lu depuis `profiles.role` (lecture seule).
  Future<AccountRole> fetchRole() async {
    final c = _auth.client;
    final uid = _auth.currentUserId;
    if (c == null || uid == null) return AccountRole.unknown;
    try {
      final row = await c
          .from('profiles')
          .select('role')
          .eq('id', uid)
          .maybeSingle();
      return AccountRole.fromString(row?['role']);
    } catch (_) {
      return AccountRole.unknown;
    }
  }

  /// Déblocages virtuels du testeur connecté (clés `kind:itemId`).
  Future<Set<String>> fetchTesterUnlocks() async {
    final c = _auth.client;
    final uid = _auth.currentUserId;
    if (c == null || uid == null) return const <String>{};
    try {
      final rows = await c
          .from('tester_unlocks')
          .select('kind,item_id')
          .eq('account_id', uid);
      return rows
          .map(
            (r) => TesterUnlock(
              kind: r['kind'].toString(),
              itemId: r['item_id'].toString(),
            ).key,
          )
          .toSet();
    } catch (_) {
      return const <String>{};
    }
  }

  /// Active/désactive un déblocage virtuel dans `tester_unlocks`
  /// uniquement (jamais la table `unlocks` réelle).
  Future<bool> setTesterUnlock(
    String kind,
    String itemId,
    bool unlocked,
  ) async {
    final c = _auth.client;
    final uid = _auth.currentUserId;
    if (c == null || uid == null) return false;
    try {
      if (unlocked) {
        await c.from('tester_unlocks').upsert(<String, dynamic>{
          'account_id': uid,
          'kind': kind,
          'item_id': itemId,
        });
      } else {
        await c
            .from('tester_unlocks')
            .delete()
            .eq('account_id', uid)
            .eq('kind', kind)
            .eq('item_id', itemId);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Réinitialise les données de test (RPC `reset_my_test_data`,
  /// réservée au rôle tester côté serveur). Ne touche jamais à la
  /// progression réelle (XP, niveau, thèmes, trophées, stats).
  Future<bool> resetMyTestData() async {
    final c = _auth.client;
    if (c == null || _auth.currentUserId == null) return false;
    try {
      await c.rpc('reset_my_test_data');
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Payload d'un match simulé du panneau Mode test, destiné à
  /// `apply_match_event` avec `is_test = true` : le serveur enregistre
  /// l'événement dans `progress_events` SANS créditer XP/PR/stats
  /// (migrations 20261215/20261216) et l'exclut des stats admin.
  /// Faits bornés comme les vrais événements : résultat validé,
  /// score clampé 0..1000, `id_client` UUID pour l'idempotence.
  static Map<String, dynamic> buildTestMatchPayload(
    String result, {
    int score = 0,
    String? idClient,
  }) {
    final safeResult = (result == 'win' || result == 'loss' || result == 'draw')
        ? result
        : 'draw';
    final safeScore = score.clamp(0, 1000);
    return <String, dynamic>{
      'id_client': (idClient != null && _isUuidLike(idClient))
          ? idClient
          : _newUuidLike(),
      'kind': 'match',
      'pseudo': 'Joueur',
      'mode': 'test',
      'result': safeResult,
      'score': safeScore,
      'max_word_length': 0,
      'best_word': '',
      'bot_level': null,
      'is_against_human': false,
      'win_streak': 0,
      'is_test': true,
      'played_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  /// Enregistre un match simulé du panneau Mode test : événement
  /// `is_test = true` via `apply_match_event` (aucun crédit réel),
  /// plus une ligne de journal dans `tester_simulations` (best effort).
  Future<bool> simulateTestMatch(String result, {int score = 0}) async {
    final c = _auth.client;
    final uid = _auth.currentUserId;
    if (c == null || uid == null) return false;
    final payload = buildTestMatchPayload(result, score: score);
    try {
      await c.rpc(
        'apply_match_event',
        params: <String, dynamic>{'p_event': payload},
      );
    } catch (_) {
      return false;
    }
    try {
      await c.from('tester_simulations').insert(<String, dynamic>{
        'account_id': uid,
        'payload_json': payload,
      });
    } catch (_) {
      // Journal best effort : l'événement is_test est déjà enregistré.
    }
    return true;
  }

  /// Statistiques admin (RPC `admin_dashboard_stats`, role admin verifie
  /// cote serveur). Renvoie null si indisponible ou role insuffisant :
  /// aucune donnee n'est exposee dans ce cas.
  Future<AdminDashboardStats?> fetchAdminStats(String period) async {
    final c = _auth.client;
    if (c == null) return null;
    final safe =
        (period == '1d' || period == '7d' || period == '30d' || period == '90d')
        ? period
        : '30d';
    try {
      final res = await c.rpc(
        'admin_dashboard_stats',
        params: <String, dynamic>{'p_period': safe},
      );
      if (res is Map) {
        return AdminDashboardStats.fromJson(Map<String, dynamic>.from(res));
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Enregistre/met a jour une installation (RPC `register_installation`).
  /// Accessible aux invites (anon) : les installations Web/APK sans compte
  /// sont comptees. Ne leve jamais.
  Future<bool> registerInstallation({
    required String installId,
    required String platform,
    String? appVersion,
  }) async {
    final c = _auth.client;
    if (c == null) return false;
    try {
      await c.rpc(
        'register_installation',
        params: <String, dynamic>{
          'p_install_id': installId,
          'p_platform': platform,
          'p_app_version': appVersion,
        },
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Met a jour `profiles.last_active_at` (RPC `update_last_active`).
  /// Sans session, ne fait rien. Ne leve jamais.
  Future<bool> touchLastActive() async {
    final c = _auth.client;
    if (c == null || _auth.currentUserId == null) return false;
    try {
      await c.rpc('update_last_active');
      return true;
    } catch (_) {
      return false;
    }
  }

  static bool _isUuidLike(String v) {
    return RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(v);
  }

  static String _newUuidLike() {
    final r = Random.secure();
    String h(int n) =>
        List<String>.generate(n, (_) => r.nextInt(16).toRadixString(16)).join();
    return '${h(8)}-${h(4)}-4${h(3)}-a${h(3)}-${h(12)}';
  }

  /// Identifiant d'installation persistant (SharedPreferences).
  /// Genere une seule fois, reutilise ensuite (meme appareil/navigateur).
  Future<String> ensureInstallId() async {
    const key = 'gilous_install_id';
    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = prefs.getString(key);
      if (existing != null && _isUuidLike(existing)) return existing;
      final generated = _newUuidLike();
      await prefs.setString(key, generated);
      return generated;
    } catch (_) {
      return _newUuidLike();
    }
  }

  /// Enregistre l'installation courante (id persistant + plateforme).
  Future<bool> registerCurrentInstallation() async {
    final id = await ensureInstallId();
    return registerInstallation(
      installId: id,
      platform: currentPlatformKey(),
      appVersion: '1.0.0+1',
    );
  }
}
