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

  /// Enregistre un match simulé du panneau Mode test dans
  /// `tester_simulations` avec `is_test = true`. Aucun crédit XP réel :
  /// la ligne ne passe pas par `apply_match_event`.
  Future<bool> simulateTestMatch(String result, {int score = 0}) async {
    final c = _auth.client;
    final uid = _auth.currentUserId;
    if (c == null || uid == null) return false;
    final safeResult = (result == 'win' || result == 'loss' || result == 'draw')
        ? result
        : 'draw';
    try {
      await c.from('tester_simulations').insert(<String, dynamic>{
        'account_id': uid,
        'payload_json': <String, dynamic>{
          'is_test': true,
          'result': safeResult,
          'mode': 'test',
          'score': score,
          'played_at': DateTime.now().toUtc().toIso8601String(),
        },
      });
      return true;
    } catch (_) {
      return false;
    }
  }
}
