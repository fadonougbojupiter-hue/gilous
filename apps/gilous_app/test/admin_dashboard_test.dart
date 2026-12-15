import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gilous_app/src/screens/admin_dashboard_screen.dart';
import 'package:gilous_app/src/services/account_service.dart';
import 'package:gilous_app/src/services/auth_service.dart';
import 'package:gilous_app/src/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeAdminService extends AccountService {
  FakeAdminService(this.role) : super(AuthService());

  final AccountRole role;
  final List<String> requestedPeriods = <String>[];
  bool statsUnavailable = false;

  @override
  Future<AccountRole> fetchRole() async => role;

  @override
  Future<AdminDashboardStats?> fetchAdminStats(String period) async {
    requestedPeriods.add(period);
    if (statsUnavailable) return null;
    final total = period == '7d' ? 7 : 42;
    return AdminDashboardStats.fromJson(<String, dynamic>{
      'period': period,
      'accounts': <String, dynamic>{
        'total': total,
        'new_period': 3,
        'new_today': 1,
        'new_7d': 2,
        'new_30d': 3,
      },
      'activity': <String, dynamic>{
        'active_today': 5,
        'active_7d': 9,
        'active_30d': 11,
        'last_known_activity': '2026-12-15T00:00:00Z',
      },
      'installations': <String, dynamic>{
        'total': 13,
        'new_today': 1,
        'new_7d': 4,
        'new_30d': 13,
        'by_platform': <String, dynamic>{'android': 8, 'web': 5},
      },
      'matches': <String, dynamic>{
        'total': 21,
        'today': 2,
        'week': 6,
        'month': 21,
        'by_mode': <String, dynamic>{'local': 10, 'internet': 11},
      },
    });
  }
}

Future<FakeAdminService> pumpAdmin(
  WidgetTester tester,
  AccountRole role, {
  bool statsUnavailable = false,
}) async {
  final fake = FakeAdminService(role)..statsUnavailable = statsUnavailable;
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        accountServiceProvider.overrideWithValue(fake),
        accountRoleProvider.overrideWith((ref) async => role),
      ],
      child: const MaterialApp(home: AdminDashboardScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return fake;
}

void main() {
  group('AdminDashboardStats.fromJson', () {
    test('parse les agregats imbriques', () {
      final stats = AdminDashboardStats.fromJson(<String, dynamic>{
        'period': '7d',
        'accounts': <String, dynamic>{'total': 42, 'new_period': 3},
        'activity': <String, dynamic>{'active_7d': 9},
        'installations': <String, dynamic>{
          'total': 13,
          'by_platform': <String, dynamic>{'android': 8},
        },
        'matches': <String, dynamic>{
          'total': 21,
          'by_mode': <String, dynamic>{'ble': 4},
        },
      });
      expect(stats.period, '7d');
      expect(stats.accountsTotal, 42);
      expect(stats.accountsNewPeriod, 3);
      expect(stats.active7d, 9);
      expect(stats.installsTotal, 13);
      expect(stats.installsByPlatform['android'], 8);
      expect(stats.matchesTotal, 21);
      expect(stats.matchesByMode['ble'], 4);
    });

    test('tolerant aux cles manquantes', () {
      final stats = AdminDashboardStats.fromJson(<String, dynamic>{});
      expect(stats.accountsTotal, 0);
      expect(stats.matchesTotal, 0);
      expect(stats.installsByPlatform, isEmpty);
      expect(stats.lastKnownActivity, isNull);
    });
  });

  group('platformKeyFor', () {
    test('web prioritaire, sinon plateforme native', () {
      expect(
        platformKeyFor(isWeb: true, platform: TargetPlatform.android),
        'web',
      );
      expect(
        platformKeyFor(isWeb: false, platform: TargetPlatform.android),
        'android',
      );
      expect(platformKeyFor(isWeb: false, platform: TargetPlatform.iOS), 'ios');
      expect(
        platformKeyFor(isWeb: false, platform: TargetPlatform.macOS),
        'macos',
      );
      expect(
        platformKeyFor(isWeb: false, platform: TargetPlatform.windows),
        'windows',
      );
      expect(
        platformKeyFor(isWeb: false, platform: TargetPlatform.linux),
        'unknown',
      );
    });
  });

  group('ensureInstallId', () {
    test('identifiant persistant et stable', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final service = AccountService(AuthService());
      final first = await service.ensureInstallId();
      final second = await service.ensureInstallId();
      expect(second, first);
      expect(
        RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
        ).hasMatch(first),
        isTrue,
      );
    });
  });

  group('AdminDashboardScreen', () {
    testWidgets('joueur : acces refuse, aucune statistique', (tester) async {
      await pumpAdmin(tester, AccountRole.player);
      expect(find.byKey(const Key('txt_admin_restricted')), findsOneWidget);
      expect(find.byKey(const Key('txt_admin_accounts_total')), findsNothing);
    });

    testWidgets('testeur : acces refuse (admin uniquement)', (tester) async {
      await pumpAdmin(tester, AccountRole.tester);
      expect(find.byKey(const Key('txt_admin_restricted')), findsOneWidget);
      expect(find.byKey(const Key('txt_admin_accounts_total')), findsNothing);
    });

    testWidgets('admin : cartes de statistiques affichees', (tester) async {
      await pumpAdmin(tester, AccountRole.admin);
      expect(find.byKey(const Key('txt_admin_restricted')), findsNothing);
      final total = tester.widget<Text>(
        find.byKey(const Key('txt_admin_accounts_total')),
      );
      expect(total.data, '42');
      final installs = tester.widget<Text>(
        find.byKey(const Key('txt_admin_installs_total')),
      );
      expect(installs.data, '13');
      final matches = tester.widget<Text>(
        find.byKey(const Key('txt_admin_matches_total')),
      );
      expect(matches.data, '21');
      // Limites explicites : hors ligne non compté avant première
      // connexion, installations ≠ comptes ≠ joueurs actifs.
      expect(find.byKey(const Key('txt_admin_limits')), findsOneWidget);
      expect(find.textContaining('première connexion'), findsOneWidget);
      expect(find.textContaining('≠'), findsWidgets);
    });

    testWidgets('admin : changement de periode recharge les stats', (
      tester,
    ) async {
      final fake = await pumpAdmin(tester, AccountRole.admin);
      await tester.tap(find.byKey(const Key('period_7d')));
      await tester.pumpAndSettle();
      expect(fake.requestedPeriods, contains('7d'));
      final total = tester.widget<Text>(
        find.byKey(const Key('txt_admin_accounts_total')),
      );
      expect(total.data, '7');
    });

    testWidgets('admin : stats indisponibles affiche un etat erreur', (
      tester,
    ) async {
      await pumpAdmin(tester, AccountRole.admin, statsUnavailable: true);
      expect(find.byKey(const Key('txt_admin_error')), findsOneWidget);
      expect(find.byKey(const Key('btn_admin_retry')), findsOneWidget);
    });
  });
}
