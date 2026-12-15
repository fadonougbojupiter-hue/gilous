import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_config.dart';

/// Résultat d'une opération d'authentification (jamais d'exception vers l'UI).
class AuthResult {
  const AuthResult({required this.ok, this.message = '', this.email});
  final bool ok;
  final String message;
  final String? email;
}

/// Vrai si l'URI (fragment ou query) contient `type=recovery` :
/// retour du lien de reinitialisation Supabase sur le Web.
bool isPasswordRecoveryUri(Uri uri) {
  final haystack = '${uri.fragment} ${uri.query}'.toLowerCase();
  return haystack.contains('type=recovery');
}

/// Authentification Supabase (email + mot de passe). Sans configuration
/// (`--dart-define` absents) ou si l'initialisation échoue, le service est
/// « indisponible » : l'app reste 100 % jouable en mode invité.
class AuthService {
  AuthService({bool? configuredOverride})
    : _configuredOverride = configuredOverride;

  final bool? _configuredOverride;
  bool _initialized = false;

  static Future<void> init() async {
    if (!SupabaseConfig.isConfigured) return;
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.anonKey,
      );
      _instance._initialized = true;
    } catch (_) {
      // Repli invité : ne jamais empêcher le démarrage du jeu.
    }
  }

  static final AuthService _instance = AuthService();

  /// Instance partagée initialisée par [init] (utilisée par les providers).
  static AuthService get instance => _instance;

  bool get isConfigured => _configuredOverride ?? _initialized;

  bool get isAvailable => isConfigured;

  SupabaseClient? get client {
    if (!isConfigured) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  String? get currentUserId => client?.auth.currentUser?.id;
  String? get currentEmail => client?.auth.currentUser?.email;
  bool get isSignedIn => currentUserId != null;

  Stream<AuthState> get onAuthStateChange {
    final c = client;
    if (c == null) return const Stream<AuthState>.empty();
    return c.auth.onAuthStateChange;
  }

  static const String unavailableMessage =
      'Service de compte indisponible pour l’instant. '
      'Vous pouvez continuer à jouer en invité, hors ligne.';

  Future<AuthResult> signUp({
    required String email,
    required String password,
    required String pseudo,
  }) async {
    final c = client;
    if (c == null)
      return const AuthResult(ok: false, message: unavailableMessage);
    try {
      final res = await c.auth.signUp(
        email: email.trim(),
        password: password,
        data: <String, dynamic>{'pseudo': pseudo.trim()},
      );
      final user = res.user;
      if (user == null) {
        return const AuthResult(
          ok: false,
          message:
              'Inscription impossible pour l’instant. Réessayez plus tard.',
        );
      }
      // Le trigger SQL cree la ligne profiles ; si une session est deja
      // ouverte (confirmation e-mail desactivee), on aligne le pseudo.
      if (res.session != null) {
        try {
          await c
              .from('profiles')
              .update(<String, dynamic>{'pseudo': pseudo.trim()})
              .eq('id', user.id);
        } catch (_) {}
      }
      return AuthResult(
        ok: true,
        email: user.email,
        message: res.session == null
            ? 'Compte créé. Vérifiez votre e-mail pour confirmer, puis connectez-vous.'
            : 'Compte créé et connecté.',
      );
    } on AuthException catch (e) {
      return AuthResult(ok: false, message: _mapError(e.message));
    } catch (_) {
      return const AuthResult(
        ok: false,
        message: 'Connexion réseau impossible. Réessayez plus tard.',
      );
    }
  }

  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    final c = client;
    if (c == null)
      return const AuthResult(ok: false, message: unavailableMessage);
    try {
      final res = await c.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      return AuthResult(
        ok: res.user != null,
        email: res.user?.email,
        message: res.user != null
            ? 'Connecté.'
            : 'Identifiants refusés. Vérifiez l’e-mail et le mot de passe.',
      );
    } on AuthException catch (e) {
      return AuthResult(ok: false, message: _mapError(e.message));
    } catch (_) {
      return const AuthResult(
        ok: false,
        message: 'Connexion réseau impossible. Réessayez plus tard.',
      );
    }
  }

  Future<void> signOut() async {
    try {
      await client?.auth.signOut();
    } catch (_) {}
  }

  /// Supprime le compte (RPC `delete_my_account`) puis ferme la session.
  Future<AuthResult> deleteAccount() async {
    final c = client;
    if (c == null)
      return const AuthResult(ok: false, message: unavailableMessage);
    try {
      await c.rpc('delete_my_account');
      await signOut();
      return const AuthResult(ok: true, message: 'Compte supprimé.');
    } catch (_) {
      return const AuthResult(
        ok: false,
        message: 'Suppression impossible pour l’instant. Réessayez plus tard.',
      );
    }
  }

  String _mapError(String message) {
    final m = message.toLowerCase();
    if (m.contains('already registered') || m.contains('already exists')) {
      return 'Un compte existe déjà avec cet e-mail. Connectez-vous.';
    }
    if (m.contains('invalid login')) {
      return 'E-mail ou mot de passe incorrect.';
    }
    if (m.contains('email not confirmed')) {
      return 'E-mail non confirmé : vérifiez votre boîte mail.';
    }
    if (m.contains('password')) {
      return 'Mot de passe trop faible (6 caractères minimum).';
    }
    if (m.contains('rate limit') || m.contains('too many')) {
      return 'Trop de tentatives. Réessayez dans quelques minutes.';
    }
    return 'Opération refusée : $message';
  }

  /// URL de retour du lien de reinitialisation (GitHub Pages, absolue).
  /// A ajouter aux Redirect URLs du dashboard Supabase (Authentication).
  /// Racine du site et NON /auth/callback : GitHub Pages repond 404 sur
  /// ce sous-chemin (verifie le 15/12/2026 : racine 200, callback 404),
  /// alors que Supabase ajoute ses parametres en fragment/query sur
  /// l'URL de retour : sur la racine, l'app demarre et detecte
  /// `type=recovery` (isPasswordRecoveryUri / evenement passwordRecovery).
  /// Repli Web documente : aucun plugin deep-link dans l'app, le lien
  /// s'ouvre donc dans le navigateur (version Web) sur APK comme sur Web.
  static const String passwordResetRedirectTo =
      'https://fadonougbojupiter-hue.github.io/gilous/';

  /// Message generique : ne revele jamais si l'e-mail existe.
  static const String genericResetMessage =
      'Si un compte existe avec cet e-mail, un lien de réinitialisation '
      'vient d’être envoyé. Vérifiez votre boîte e-mail (et vos spams).';

  Future<AuthResult> resetPassword(String email) async {
    final c = client;
    if (c == null) {
      return const AuthResult(ok: false, message: unavailableMessage);
    }
    final clean = email.trim();
    if (clean.isEmpty) {
      return const AuthResult(
        ok: false,
        message:
            'Saisissez votre adresse e-mail, puis touchez « Envoyer le lien ».',
      );
    }
    try {
      await c.auth.resetPasswordForEmail(
        clean,
        redirectTo: passwordResetRedirectTo,
      );
      return const AuthResult(ok: true, message: genericResetMessage);
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      if (m.contains('rate limit') || m.contains('too many')) {
        return const AuthResult(
          ok: false,
          message: 'Trop de tentatives. Réessayez dans quelques minutes.',
        );
      }
      // Ne jamais reveler si l'e-mail existe : meme message generique.
      return const AuthResult(ok: true, message: genericResetMessage);
    } catch (_) {
      return const AuthResult(
        ok: false,
        message: 'Erreur réseau. Réessayez plus tard.',
      );
    }
  }

  /// Definit le nouveau mot de passe (session de recuperation requise,
  /// etablie par Supabase au retour du lien e-mail). Ne touche jamais
  /// au compte, a l'XP, au niveau, aux themes, aux trophees ou aux stats.
  Future<AuthResult> updatePassword(String newPassword) async {
    if (newPassword.length < 6) {
      return const AuthResult(
        ok: false,
        message: 'Mot de passe trop faible (6 caractères minimum).',
      );
    }
    final c = client;
    if (c == null) {
      return const AuthResult(ok: false, message: unavailableMessage);
    }
    try {
      await c.auth.updateUser(UserAttributes(password: newPassword));
      return const AuthResult(
        ok: true,
        message: 'Mot de passe mis à jour. Vous pouvez continuer à jouer.',
      );
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      if (m.contains('password')) {
        return const AuthResult(
          ok: false,
          message: 'Mot de passe trop faible (6 caractères minimum).',
        );
      }
      if (m.contains('session') ||
          m.contains('expired') ||
          m.contains('invalid') ||
          m.contains('token')) {
        return const AuthResult(
          ok: false,
          message:
              'Lien expiré ou invalide : refaites une demande de '
              'réinitialisation depuis l’écran Compte.',
        );
      }
      return const AuthResult(
        ok: false,
        message: 'Mise à jour impossible pour l’instant. Réessayez plus tard.',
      );
    } catch (_) {
      return const AuthResult(
        ok: false,
        message: 'Erreur réseau. Réessayez plus tard.',
      );
    }
  }
}
