import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gilous_app/main.dart';
import 'package:gilous_app/src/state/app_state.dart';
import 'package:gilous_dict/gilous_dict.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Phase 10 - Nom officiel "A à Z Gilous" present sur les 5 plateformes',
      () async {
    final checks = <String, List<String>>{
      'android/app/src/main/AndroidManifest.xml': <String>[
        'android:label="A à Z Gilous"',
      ],
      'ios/Runner/Info.plist': <String>[
        '<string>A à Z Gilous</string>',
      ],
      'macos/Runner/Info.plist': <String>[
        '<string>A à Z Gilous</string>',
      ],
      'windows/runner/Runner.rc': <String>[
        'VALUE "ProductName", "A à Z Gilous"',
        'VALUE "FileDescription", "A à Z Gilous"',
      ],
      'windows/runner/main.cpp': <String>[
        'window.Create(L"A à Z Gilous"',
      ],
      'web/index.html': <String>[
        '<title>A à Z Gilous</title>',
        'content="A à Z Gilous"',
      ],
      'web/manifest.json': <String>[
        '"name": "A à Z Gilous"',
        '"short_name": "A à Z Gilous"',
      ],
    };

    for (final entry in checks.entries) {
      final file = File(entry.key);
      expect(await file.exists(), isTrue, reason: '${entry.key} manquant');
      final content = await file.readAsString();
      for (final needle in entry.value) {
        expect(
          content,
          contains(needle),
          reason: '${entry.key} doit contenir $needle',
        );
      }
    }
  });

  testWidgets('Phase 10 - GilousApp expose le titre "A à Z Gilous"',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final dict = FrenchDictionary.fromData(
      wordsWithDisplay: const <String, String>{'CHAT': 'chat'},
      tiebreakWords: const <String>['MAISON'],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          dictionaryProvider.overrideWith((ref) async => dict),
        ],
        child: const GilousApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('A à Z'), findsOneWidget);
    expect(find.text('Gilous'), findsOneWidget);
  });
}
