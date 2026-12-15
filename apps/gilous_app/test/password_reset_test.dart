import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gilous_app/src/screens/new_password_screen.dart';
import 'package:gilous_app/src/services/auth_service.dart';
import 'package:gilous_app/src/state/app_state.dart';

class FakeAuthService extends AuthService {
  FakeAuthService() : super(configuredOverride: false);

  String? lastPassword;
  bool nextOk = true;
  String nextMessage =
      'Mot de passe mis à jour. Vous pouvez continuer à jouer.';

  @override
  Future<AuthResult> updatePassword(String newPassword) async {
    lastPassword = newPassword;
    return AuthResult(ok: nextOk, message: nextMessage);
  }
}

Future<FakeAuthService> pumpSetNewPassword(WidgetTester tester) async {
  final fake = FakeAuthService();
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[authServiceProvider.overrideWithValue(fake)],
      child: const MaterialApp(home: SetNewPasswordScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return fake;
}

void main() {
  group('isPasswordRecoveryUri', () {
    test('detecte type=recovery dans le fragment et la query', () {
      expect(
        isPasswordRecoveryUri(
          Uri.parse('https://example.com/gilous/#access_token=x&type=recovery'),
        ),
        isTrue,
      );
      expect(
        isPasswordRecoveryUri(
          Uri.parse('https://example.com/gilous/?type=recovery'),
        ),
        isTrue,
      );
      expect(
        isPasswordRecoveryUri(Uri.parse('https://example.com/gilous/')),
        isFalse,
      );
      expect(
        isPasswordRecoveryUri(
          Uri.parse('https://example.com/gilous/#type=signup'),
        ),
        isFalse,
      );
    });
  });

  group('AuthService reinitialisation', () {
    test('redirectTo absolu vers la racine GitHub Pages', () {
      // Racine et non /auth/callback : GitHub Pages repond 404 sur ce
      // sous-chemin (verifie le 15/12/2026), la racine repond 200 et
      // Supabase ajoute ses parametres en fragment/query sur l'URL.
      expect(
        AuthService.passwordResetRedirectTo,
        'https://fadonougbojupiter-hue.github.io/gilous/',
      );
    });

    test('message generique sans revelation d existence', () {
      expect(AuthService.genericResetMessage, contains('Si un compte existe'));
    });

    test('updatePassword refuse un mot de passe trop court', () async {
      final service = AuthService(configuredOverride: false);
      final result = await service.updatePassword('123');
      expect(result.ok, isFalse);
      expect(result.message, contains('trop faible'));
    });

    test('updatePassword sans service configure : indisponible', () async {
      final service = AuthService(configuredOverride: false);
      final result = await service.updatePassword('longenough');
      expect(result.ok, isFalse);
      expect(result.message, AuthService.unavailableMessage);
    });

    test('resetPassword sans service configure : indisponible', () async {
      final service = AuthService(configuredOverride: false);
      final result = await service.resetPassword('joueur@example.com');
      expect(result.ok, isFalse);
      expect(result.message, AuthService.unavailableMessage);
    });
  });

  group('SetNewPasswordScreen', () {
    testWidgets('confirmation differente : refuse sans appel', (tester) async {
      final fake = await pumpSetNewPassword(tester);
      await tester.enterText(
        find.byKey(const Key('txt_new_password')),
        'abcdef',
      );
      await tester.enterText(
        find.byKey(const Key('txt_confirm_password')),
        'abcdeg',
      );
      await tester.tap(find.byKey(const Key('btn_set_new_password')));
      await tester.pumpAndSettle();
      expect(fake.lastPassword, isNull);
      final message = tester.widget<Text>(
        find.byKey(const Key('txt_new_password_message')),
      );
      expect(message.data, contains('ne correspondent pas'));
    });

    testWidgets('mot de passe trop court : refuse sans appel', (tester) async {
      final fake = await pumpSetNewPassword(tester);
      await tester.enterText(find.byKey(const Key('txt_new_password')), '123');
      await tester.enterText(
        find.byKey(const Key('txt_confirm_password')),
        '123',
      );
      await tester.tap(find.byKey(const Key('btn_set_new_password')));
      await tester.pumpAndSettle();
      expect(fake.lastPassword, isNull);
      final message = tester.widget<Text>(
        find.byKey(const Key('txt_new_password_message')),
      );
      expect(message.data, contains('trop faible'));
    });

    testWidgets('confirmation identique : mot de passe envoye', (tester) async {
      final fake = await pumpSetNewPassword(tester);
      await tester.enterText(
        find.byKey(const Key('txt_new_password')),
        'nouveau-mot-de-passe',
      );
      await tester.enterText(
        find.byKey(const Key('txt_confirm_password')),
        'nouveau-mot-de-passe',
      );
      await tester.tap(find.byKey(const Key('btn_set_new_password')));
      await tester.pumpAndSettle();
      expect(fake.lastPassword, 'nouveau-mot-de-passe');
      expect(
        find.byKey(const Key('btn_new_password_continue')),
        findsOneWidget,
      );
    });

    testWidgets('lien expire : message affiche, pas de bouton continuer', (
      tester,
    ) async {
      final fake = await pumpSetNewPassword(tester);
      fake.nextOk = false;
      fake.nextMessage =
          'Lien expiré ou invalide : refaites une demande de '
          'réinitialisation depuis l’écran Compte.';
      await tester.enterText(
        find.byKey(const Key('txt_new_password')),
        'nouveau-mot-de-passe',
      );
      await tester.enterText(
        find.byKey(const Key('txt_confirm_password')),
        'nouveau-mot-de-passe',
      );
      await tester.tap(find.byKey(const Key('btn_set_new_password')));
      await tester.pumpAndSettle();
      final message = tester.widget<Text>(
        find.byKey(const Key('txt_new_password_message')),
      );
      expect(message.data, contains('expiré'));
      expect(find.byKey(const Key('btn_new_password_continue')), findsNothing);
    });
  });
}
