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
    if (c == null) return const AuthResult(ok: false, message: unavailableMessage);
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
          message: 'Inscription impossible pour l’instant. Réessayez plus tard.',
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
    if (c == null) return const AuthResult(ok: false, message: unavailableMessage);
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
    if (c == null) return const AuthResult(ok: false, message: unavailableMessage);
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

  Future<AuthResult> resetPassword(String email) async {
    final c = client;
    if (c == null) return const AuthResult(ok: false, message: 'Service de compte indisponible');
    try {
      await c.auth.resetPasswordForEmail(
        email,
        redirectTo: '/auth/callback',
      );
      return AuthResult(
        ok: true,
        message: 'Un lien de réinitialisation a été envoyé. Vérifiez votre boîte e-mail.',
      );
    } on AuthException catch (e) {
      return AuthResult(ok: false, message: _mapError(e.message));
    } catch (_) {
      return const AuthResult(
        ok: false,
        message: 'Erreur réseau. Réessayez plus tard.',
      );
    }
  }
}
