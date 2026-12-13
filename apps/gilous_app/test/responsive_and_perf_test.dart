import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gilous_app/main.dart';
import 'package:gilous_app/src/screens/history_screen.dart';
import 'package:gilous_app/src/screens/profile_screen.dart';
import 'package:gilous_app/src/screens/settings_screen.dart';
import 'package:gilous_app/src/screens/setup_match_screen.dart';
import 'package:gilous_app/src/state/app_state.dart';
import 'package:gilous_dict/gilous_dict.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test(
    'Performance dictionnaire embarque : chargement < 2 s, validation < 50 ms',
    () async {
      final dictFile = File(
        '../../packages/gilous_dict/lib/assets/fr_words_1_9.txt.gz',
      );
      final tbFile = File(
        '../../packages/gilous_dict/lib/assets/fr_tiebreak.txt.gz',
      );
      expect(await dictFile.exists(), isTrue);

      final dictBytes = await dictFile.readAsBytes();
      final tbBytes = await tbFile.readAsBytes();

      final swLoad = Stopwatch()..start();
      final dict = FrenchDictionary.fromGzipBytes(
        dictBytes,
        tiebreakGzipBytes: tbBytes,
      );
      swLoad.stop();

      expect(swLoad.elapsedMilliseconds, lessThan(2000));
      expect(dict.wordCount, greaterThan(100000));

      final swLookup = Stopwatch()..start();
      for (var i = 0; i < 1000; i++) {
        dict.containsRaw('éléphant');
        dict.containsRaw('introuvablexyz');
      }
      swLookup.stop();
      // 2000 validations en moins de 300ms (soit < 0.15ms/mot),
      // largement en dessous des 50ms par mot requis en Section 12.
      expect(swLookup.elapsedMilliseconds, lessThan(300));
    },
  );

  testWidgets(
    'Mise en page responsive sans debordement mobile et grand ecran',
    (WidgetTester tester) async {
      final dict = FrenchDictionary.fromData(
        wordsWithDisplay: const <String, String>{'CHAT': 'chat'},
        tiebreakWords: const <String>['MAISON'],
      );

      for (final size in const <Size>[Size(390, 844), Size(1280, 800)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          ProviderScope(
            overrides: <Override>[
              dictionaryProvider.overrideWith((ref) async => dict),
            ],
            child: const GilousApp(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Gilous'), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const Key('btn_create_match')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_create_match')));
        await tester.pumpAndSettle();
        expect(find.byType(SetupMatchScreen), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byKey(const Key('btn_history')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_history')));
        await tester.pumpAndSettle();
        expect(find.byType(HistoryScreen), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byKey(const Key('btn_settings')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('btn_settings')));
        await tester.pumpAndSettle();
        expect(find.byType(SettingsScreen), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Joueur 1').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Joueur 1').first);
        await tester.pumpAndSettle();
        expect(find.byType(ProfileScreen), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
    timeout: const Timeout(Duration(seconds: 30)),
  );
}
