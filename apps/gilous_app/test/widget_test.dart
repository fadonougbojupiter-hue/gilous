import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gilous_app/main.dart';
import 'package:gilous_app/src/state/app_state.dart';
import 'package:gilous_dict/gilous_dict.dart';

void main() {
  testWidgets('Parcours complet 2 joueurs sur un appareil (accueil -> resultats)',
      (WidgetTester tester) async {
    final testDict = FrenchDictionary.fromData(
      wordsWithDisplay: const <String, String>{
        'CHAT': 'chat',
        'CHATS': 'chats',
        'MAT': 'mat',
        'MAISON': 'maison',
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

    // Accueil : bouton Creer une partie actif.
    expect(find.text('Gilous'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('btn_create_match')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('btn_create_match')));
    await tester.pumpAndSettle();

    // Configuration : selectionner 1 manche et lancer le tirage au sort.
    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('btn_start_local_match')));
    await tester.pumpAndSettle();

    // Tirage au sort.
    expect(find.text('Tirage au sort'), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn_confirm_coin_toss')));
    await tester.pumpAndSettle();

    // Constitution des 9 lettres (C, H, A, T, S, M, E, L, O) avec une penalite volontaire sur la 1re.
    const letters = <String>['C', 'H', 'A', 'T', 'S', 'M', 'E', 'L', 'O'];
    const vowels = <String>{'A', 'E', 'I', 'O', 'U', 'Y'};
    for (var i = 0; i < letters.length; i++) {
      final l = letters[i];
      final isVowel = vowels.contains(l);
      await tester.tap(
        find.byKey(
          Key(isVowel ? 'btn_announce_vowel' : 'btn_announce_consonant'),
        ),
      );
      await tester.pump();

      if (i == 0) {
        // Erreur volontaire de categorie ('A' au lieu d'une consonne 'C').
        final wrongKey = isVowel ? 'key_B' : 'key_A';
        await tester.ensureVisible(find.byKey(Key(wrongKey)));
        await tester.tap(find.byKey(Key(wrongKey)));
        await tester.pump();
        expect(find.textContaining('-1 points'), findsOneWidget);
      }

      await tester.ensureVisible(find.byKey(Key('key_$l')));
      await tester.tap(find.byKey(Key('key_$l')));
      await tester.pump();
    }

    // Ecran de passation J1 (mot masque).
    expect(find.textContaining('Passation'), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn_confirm_handoff')));
    await tester.pump();
    // Transition Chantier 2 : les 9 lettres en grand pendant 5 s.
    await tester.pump(const Duration(seconds: 6));
    await tester.pump();

    // J1 tape les tuiles C, H, A, T, S et valide. CHATS (5 pts) garantit
    // la victoire meme si la penalite -1 du tirage au sort tombe sur J1
    // (sinon egalite 3-3 et departage, test non deterministe).
    for (final l in <String>['C', 'H', 'A', 'T', 'S']) {
      await tester.tap(find.text(l).first);
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('btn_submit_word')));
    await tester.pump();

    // Ecran de passation J2 (le mot de J1 reste masque).
    expect(find.textContaining('Mot enregistré et masqué'), findsOneWidget);
    expect(find.text('CHATS'), findsNothing);
    await tester.tap(find.byKey(const Key('btn_confirm_handoff')));
    await tester.pump();
    // Transition Chantier 2 : les 9 lettres en grand pendant 5 s.
    await tester.pump(const Duration(seconds: 6));
    await tester.pump();

    // J2 tape les tuiles M, A, T et valide.
    for (final l in <String>['M', 'A', 'T']) {
      await tester.tap(find.text(l).first);
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('btn_submit_word')));
    await tester.pump();

    // Resume de manche : les deux mots sont reveles.
    expect(find.text('Fin de la manche 1'), findsOneWidget);
    expect(find.textContaining('CHATS'), findsOneWidget);
    expect(find.textContaining('MAT'), findsOneWidget);

    // Verifier l'affichage de tous les mots possibles avec definitions (Section 9, A10, Phase 14).
    
    // Verifier l'affichage du nombre de mots possibles.
    await tester.pumpAndSettle();
    expect(find.textContaining('mots possibles'), findsOneWidget);
    // Scroller pour rendre les elements de la liste visibles.
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    // Au moins CHAT et MAT doivent apparaitre dans la liste.
    expect(find.textContaining('chat'), findsAtLeast(1));
    expect(find.textContaining('mat'), findsAtLeast(1));

    await tester.tap(find.byKey(const Key('btn_next_round')));
    await tester.pump();

    // Resultat final et retour a l'accueil (pas de revanche).
    expect(find.byKey(const Key('btn_back_home')), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn_back_home')));
    await tester.pumpAndSettle();

    // Verification dans l'historique.
    await tester.ensureVisible(find.byKey(const Key('btn_history')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('btn_history')));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 manche(s)'), findsOneWidget);
  });
}
