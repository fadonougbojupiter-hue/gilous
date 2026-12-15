import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gilous_app/main.dart';
import 'package:gilous_app/src/screens/collection_screen.dart';
import 'package:gilous_app/src/state/app_state.dart';
import 'package:gilous_dict/gilous_dict.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets(
    'Collection : taper Royal Gold verrouillé ne change rien, débloqué équipe le thème',
    (WidgetTester tester) async {
      final dict = FrenchDictionary.fromData(
        wordsWithDisplay: const <String, String>{'CHAT': 'chat'},
        tiebreakWords: const <String>['MAISON'],
      );
      final container = ProviderContainer(
        overrides: <Override>[
          dictionaryProvider.overrideWith((ref) async => dict),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const GilousApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(container.read(profileProvider).themeId, 0);

      await tester.ensureVisible(find.byKey(const Key('btn_collection')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('btn_collection')));
      await tester.pumpAndSettle();
      expect(find.byType(CollectionScreen), findsOneWidget);

      // Royal Gold verrouillé : le tap ne doit pas équiper.
      await tester.ensureVisible(find.byKey(const Key('theme_card_1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('theme_card_1')));
      await tester.pumpAndSettle();
      expect(container.read(profileProvider).themeId, 0);

      // Mode Dev : débloque tout, puis le tap équipe Royal Gold.
      await container.read(profileProvider.notifier).unlockAllDev();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('theme_card_1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('theme_card_1')));
      await tester.pumpAndSettle();

      expect(container.read(profileProvider).themeId, 1);
      expect(find.text('Équipé'), findsOneWidget);
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.theme!.colorScheme.primary, const Color(0xFFFFD700));
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(seconds: 60)),
  );
}
