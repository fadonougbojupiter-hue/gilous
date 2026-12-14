import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gilous_app/main.dart';
import 'package:gilous_app/src/screens/rules_screen.dart';
import 'package:gilous_app/src/state/app_state.dart';
import 'package:gilous_dict/gilous_dict.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets(
    'Accueil royal responsive : 360x640, 412x915, tablette sans debordement',
    (WidgetTester tester) async {
      final dict = FrenchDictionary.fromData(
        wordsWithDisplay: const <String, String>{'CHAT': 'chat'},
        tiebreakWords: const <String>['MAISON'],
      );

      for (final size in const <Size>[
        Size(360, 640),
        Size(412, 915),
        Size(800, 1280),
      ]) {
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
        expect(tester.takeException(), isNull, reason: 'size $size');
        expect(find.text('Gilous'), findsOneWidget);
        expect(find.text('A à Z'), findsOneWidget);

        // Bouton Règles du jeu : visible après défilement, jamais coupé.
        await tester.ensureVisible(find.byKey(const Key('btn_rules')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'size $size rules');
        await tester.tap(find.byKey(const Key('btn_rules')));
        await tester.pumpAndSettle();
        expect(find.byType(RulesScreen), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'size $size screen');

        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox.shrink());
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
    timeout: const Timeout(Duration(seconds: 60)),
  );
}
