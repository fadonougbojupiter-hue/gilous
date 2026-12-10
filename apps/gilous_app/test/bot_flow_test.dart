import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gilous_app/main.dart';
import 'package:gilous_app/src/state/app_state.dart';
import 'package:gilous_dict/gilous_dict.dart';

void main() {
  testWidgets('Contre le bot: parcours complet, niveau 3', (
    WidgetTester tester,
  ) async {
    final testDict = FrenchDictionary.fromData(
      wordsWithDisplay: const <String, String>{
        'CHAT': 'chat',
        'CHATS': 'chats',
        'CHATSELAN': 'chatselan',
        'MAISON': 'maison',
        'A': 'a',
        'B': 'b',
        'AB': 'ab',
      },
      tiebreakWords: const <String>['MAISON'],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          dictionaryProvider.overrideWith((ref) async => testDict),
        ],
        child: const GilousApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('GILOUS'), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn_vs_bot')));
    await tester.pumpAndSettle();

    // Configuration contre le bot: 1 manche, niveau 3 (Moyen).
    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3 — Moyen'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('btn_start_local_match')));
    await tester.pumpAndSettle();

    // Tirage au sort.
    await tester.tap(find.byKey(const Key('btn_confirm_coin_toss')));
    await tester.pumpAndSettle();

    // Constitution des 9 lettres: humain et bot alternent annonce et choix.
    for (var step = 0; step < 30; step++) {
      if (find.textContaining('Passation').evaluate().isNotEmpty ||
          find.byKey(const Key('btn_submit_word')).evaluate().isNotEmpty) {
        break;
      }
      // Annonce: l'humain clique sa categorie, ou le bot reflechit (1-6 s).
      final announceConsonant = find.byKey(const Key('btn_announce_consonant'));
      final announceVowel = find.byKey(const Key('btn_announce_vowel'));
      if (announceConsonant.evaluate().isNotEmpty ||
          announceVowel.evaluate().isNotEmpty) {
        await tester.tap(announceConsonant);
        await tester.pumpAndSettle();
      } else if (find.textContaining('réfléchit').evaluate().isNotEmpty) {
        await tester.pump(const Duration(seconds: 7));
        await tester.pumpAndSettle();
      }

      if (find.textContaining('Passation').evaluate().isNotEmpty ||
          find.byKey(const Key('btn_submit_word')).evaluate().isNotEmpty) {
        break;
      }

      // Choix: l'humain clique sa lettre, ou le bot choisit (1-6 s).
      final botChoose =
          find.text('Bot (niveau 3) choisit une VOYELLE').evaluate().isNotEmpty ||
              find.text('Bot (niveau 3) choisit une CONSONNE').evaluate().isNotEmpty;
      if (botChoose) {
        await tester.pump(const Duration(seconds: 7));
        await tester.pumpAndSettle();
      } else if (find.textContaining('choisit une').evaluate().isNotEmpty) {
        // C'est au joueur de choisir: on prend A (voyelle) ou B (consonne).
        final isVowelCategory =
            find.textContaining('VOYELLE').evaluate().isNotEmpty;
        await tester.tap(find.byKey(Key(isVowelCategory ? 'key_A' : 'key_B')));
        await tester.pumpAndSettle();
      } else {
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();
      }
    }

    // Laisser le ticker (250 ms) basculer la phase en recherche et ouvrir la
    // passation de l'appareil.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    // Recherche: lire les lettres sur la grille et composer un mot valide.
    expect(find.textContaining('Passation'), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn_confirm_handoff')));
    await tester.pumpAndSettle();

    final available = <String, int>{};
    for (var code = 65; code <= 90; code++) {
      final l = String.fromCharCode(code);
      final count = find.text(l).evaluate().length;
      if (count > 0) available[l] = count;
    }

    String? chosen;
    if ((available['A'] ?? 0) > 0) {
      chosen = 'A';
    } else if ((available['B'] ?? 0) > 0) {
      chosen = 'B';
    }
    expect(chosen, isNotNull, reason: 'Aucune lettre A ou B sur la grille: $available');

    // Composer le mot en tapant les tuiles non utilisees.
    for (final c in chosen!.split('')) {
      await tester.tap(find.byKey(ValueKey('$c-false')).first);
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('btn_submit_word')));
    await tester.pumpAndSettle();

    // Le joueur a valide: passation au bot, qui valide aussitot (Section 8 bis).
    expect(find.textContaining('enregistr'), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn_confirm_handoff')));
    await tester.pumpAndSettle();
    // Declencher le ticker pour que le bot soumette son mot.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    expect(find.textContaining('Fin de la manche 1'), findsOneWidget);

    await tester.tap(find.byKey(const Key('btn_next_round')));
    await tester.pumpAndSettle();

    // Si egalite (ex. 1 pt chacun), resoudre le departage avant les resultats.
    if (find.text('Valider le départage').evaluate().isNotEmpty) {
      await tester.enterText(find.byType(TextField), 'MAISON');
      await tester.tap(find.text('Valider le départage'));
      await tester.pumpAndSettle();
    }

    // Resultat final (1 manche) puis retour a l'accueil.
    expect(find.byKey(const Key('btn_back_home')), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn_back_home')));
    await tester.pumpAndSettle();

    // Historique: contre le bot, niveau 3.
    await tester.tap(find.byKey(const Key('btn_history')));
    await tester.pumpAndSettle();
    expect(find.textContaining('contre le bot, niveau 3'), findsOneWidget);
  });
}
