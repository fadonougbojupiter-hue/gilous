import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gilous_app/src/screens/tester_mode_screen.dart';
import 'package:gilous_app/src/services/account_service.dart';
import 'package:gilous_app/src/services/auth_service.dart';
import 'package:gilous_app/src/state/app_state.dart';
import 'package:gilous_app/src/theme/gilous_theme.dart';
import 'package:gilous_progress/gilous_progress.dart';

class FakeAccountService extends AccountService {
  FakeAccountService(this.role) : super(AuthService());

  final AccountRole role;
  final List<String> simulations = <String>[];
  final Set<String> unlocks = <String>{};
  bool resetCalled = false;

  @override
  Future<AccountRole> fetchRole() async => role;

  @override
  Future<Set<String>> fetchTesterUnlocks() async => {...unlocks};

  @override
  Future<bool> setTesterUnlock(
    String kind,
    String itemId,
    bool unlocked,
  ) async {
    final key = '$kind:$itemId';
    if (unlocked) {
      unlocks.add(key);
    } else {
      unlocks.remove(key);
    }
    return true;
  }

  @override
  Future<bool> resetMyTestData() async {
    resetCalled = true;
    unlocks.clear();
    return true;
  }

  @override
  Future<bool> simulateTestMatch(String result, {int score = 0}) async {
    simulations.add(result);
    return true;
  }
}

Future<FakeAccountService> pumpTesterMode(
  WidgetTester tester,
  AccountRole role,
) async {
  final fake = FakeAccountService(role);
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        accountServiceProvider.overrideWithValue(fake),
        accountRoleProvider.overrideWith((ref) async => role),
      ],
      child: const MaterialApp(home: TesterModeScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return fake;
}

void main() {
  group('AccountRole', () {
    test('parsing des rôles serveur', () {
      expect(AccountRole.fromString('tester'), AccountRole.tester);
      expect(AccountRole.fromString('admin'), AccountRole.admin);
      expect(AccountRole.fromString('player'), AccountRole.player);
      expect(AccountRole.fromString(null), AccountRole.unknown);
      expect(AccountRole.fromString('bogus'), AccountRole.unknown);
    });

    test('accès virtuel réservé tester/admin', () {
      expect(AccountRole.tester.canUseTesterUnlocks, isTrue);
      expect(AccountRole.admin.canUseTesterUnlocks, isTrue);
      expect(AccountRole.player.canUseTesterUnlocks, isFalse);
      expect(AccountRole.unknown.canUseTesterUnlocks, isFalse);
    });
  });

  group('TesterUnlock', () {
    test('clé kind:itemId aller-retour', () {
      const unlock = TesterUnlock(kind: 'theme', itemId: '3');
      expect(unlock.key, 'theme:3');
      final parsed = TesterUnlock.parse('avatar:12');
      expect(parsed.kind, 'avatar');
      expect(parsed.itemId, '12');
      expect(TesterUnlock.parse('bogus').itemId, '');
    });

    test(
      'catalogue virtuel = thèmes + avatars réels + cadres/titres/effets',
      () {
        final catalog = catalogUnlocks();
        expect(
          catalog.length,
          ProgressionConfig.themes.length + gilousAvatars.length + 9,
        );
        expect(catalog.any((u) => u.key == 'theme:1'), isTrue);
        expect(catalog.any((u) => u.kind == 'avatar'), isTrue);
        expect(catalog.any((u) => u.key == 'frame:0'), isTrue);
        expect(catalog.any((u) => u.key == 'title:1'), isTrue);
        expect(catalog.any((u) => u.key == 'effect:2'), isTrue);
      },
    );

    test('payload de simulation : is_test, faits bornés', () {
      final payload = AccountService.buildTestMatchPayload(
        'win',
        score: 42,
        idClient: '123e4567-e89b-42d3-a456-426614174000',
      );
      expect(payload['is_test'], isTrue);
      expect(payload['result'], 'win');
      expect(payload['score'], 42);
      expect(payload['id_client'], '123e4567-e89b-42d3-a456-426614174000');
      final bogus = AccountService.buildTestMatchPayload('bogus', score: 99999);
      expect(bogus['result'], 'draw');
      expect(bogus['score'], 1000);
      expect(
        AccountService.buildTestMatchPayload('loss', score: -5)['score'],
        0,
      );
    });
  });

  group('TesterUnlocksNotifier', () {
    test('toggle écrit uniquement les déblocages virtuels', () async {
      final fake = FakeAccountService(AccountRole.tester);
      final notifier = TesterUnlocksNotifier(fake);
      expect(await notifier.toggle('theme', '2'), isTrue);
      expect(notifier.state, {'theme:2'});
      expect(fake.unlocks, {'theme:2'});
      expect(await notifier.toggle('theme', '2'), isTrue);
      expect(notifier.state, isEmpty);
      expect(fake.unlocks, isEmpty);
    });
  });

  group('TesterModeScreen', () {
    testWidgets('joueur : accès refusé, aucun bouton d\'action', (
      tester,
    ) async {
      await pumpTesterMode(tester, AccountRole.player);
      expect(find.byKey(const Key('txt_tester_restricted')), findsOneWidget);
      expect(find.byKey(const Key('btn_test_win')), findsNothing);
      expect(find.byKey(const Key('btn_test_reset')), findsNothing);
    });

    testWidgets('testeur : simulation victoire is_test', (tester) async {
      final fake = await pumpTesterMode(tester, AccountRole.tester);
      expect(find.byKey(const Key('btn_test_win')), findsOneWidget);
      expect(find.byKey(const Key('btn_test_loss')), findsOneWidget);
      expect(find.byKey(const Key('btn_test_draw')), findsOneWidget);
      await tester.tap(find.byKey(const Key('btn_test_win')));
      await tester.pumpAndSettle();
      expect(fake.simulations, ['win']);
      expect(find.byKey(const Key('txt_test_simulations')), findsOneWidget);
      expect(find.textContaining('win (is_test = true)'), findsOneWidget);
    });

    testWidgets('admin : panneau Mode test accessible', (tester) async {
      await pumpTesterMode(tester, AccountRole.admin);
      expect(find.byKey(const Key('btn_test_win')), findsOneWidget);
      expect(find.byKey(const Key('txt_tester_restricted')), findsNothing);
    });

    testWidgets('testeur : réinitialisation en 2 étapes', (tester) async {
      final fake = await pumpTesterMode(tester, AccountRole.tester);
      await tester.ensureVisible(find.byKey(const Key('btn_test_reset')));
      await tester.tap(find.byKey(const Key('btn_test_reset')));
      await tester.pumpAndSettle();
      expect(fake.resetCalled, isFalse);
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
      expect(fake.resetCalled, isFalse);
      await tester.tap(find.text('Réinitialiser'));
      await tester.pumpAndSettle();
      expect(fake.resetCalled, isTrue);
      expect(find.textContaining('réinitialisées'), findsOneWidget);
    });
  });
}
