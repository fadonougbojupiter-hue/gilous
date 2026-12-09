import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gilous_app/src/widgets/letter_tile.dart';
import 'package:gilous_app/src/widgets/match_views.dart';
import 'package:gilous_engine/gilous_engine.dart';

Future<void> _dragTo(
  WidgetTester tester,
  Finder from,
  Finder to, {
  PointerDeviceKind kind = PointerDeviceKind.touch,
  Offset toOffset = Offset.zero,
}) async {
  final start = tester.getCenter(from);
  final end = tester.getCenter(to) + toOffset;
  final gesture = await tester.startGesture(start, kind: kind);
  await tester.pump();
  await gesture.moveBy((end - start) * 0.5);
  await tester.pump();
  await gesture.moveTo(end);
  await tester.pump();
  await gesture.up();
  await tester.pumpAndSettle();
}

void main() {
  const letters = <String>['C', 'H', 'A', 'T', 'S', 'E', 'L', 'O', 'N'];
  const player = Player(id: 'p1', pseudo: 'Alice');

  Widget buildHarness({
    required ValueChanged<String> onSubmit,
    VoidCallback? onTileTap,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 480,
          height: 820,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: TactileWordSearchView(
              letters: letters,
              activePlayer: player,
              remaining: const Duration(minutes: 3),
              vibrationsEnabled: false,
              onTileTap: onTileTap,
              onSubmit: onSubmit,
            ),
          ),
        ),
      ),
    );
  }

  List<String> poolVisualOrder(WidgetTester tester) {
    final entries = <({double dx, double dy, String letter})>[];
    for (var i = 0; i < letters.length; i++) {
      final finder = find.byKey(Key('pool_tile_$i'));
      expect(finder, findsOneWidget);
      final center = tester.getCenter(finder);
      entries.add((dx: center.dx, dy: center.dy, letter: letters[i]));
    }
    entries.sort((a, b) {
      final rowCmp = (a.dy - b.dy).abs() < 10 ? 0 : a.dy.compareTo(b.dy);
      return rowCmp != 0 ? rowCmp : a.dx.compareTo(b.dx);
    });
    return entries.map((e) => e.letter).toList();
  }

  testWidgets(
      'Section 12 - Glisser-deposer complet (souris et toucher), appui simple et invariante des 9 tuiles',
      (WidgetTester tester) async {
    String? submittedWord;
    var tapCount = 0;

    await tester.pumpWidget(
      buildHarness(
        onSubmit: (word) => submittedWord = word,
        onTileTap: () => tapCount++,
      ),
    );
    await tester.pumpAndSettle();

    // Etat initial : 9 tuiles en rangee dans l'ordre du tirage, aucune perdue/dupliquee.
    expect(poolVisualOrder(tester), letters);

    // 1. Reorganiser la rangee de tuiles au toucher (glisser pool_tile_0 'C' sur pool_tile_3 'T').
    await _dragTo(
      tester,
      find.byKey(const Key('pool_tile_0')),
      find.byKey(const Key('pool_tile_3')),
      kind: PointerDeviceKind.touch,
    );
    expect(
      poolVisualOrder(tester),
      const <String>['H', 'A', 'T', 'C', 'S', 'E', 'L', 'O', 'N'],
    );
    expect(find.byType(LetterTile), findsNWidgets(9));

    // 2. Appui simple continue d'ajouter une tuile au mot ('H' = pool_tile_1).
    await tester.tap(find.byKey(const Key('pool_tile_1')));
    await tester.pumpAndSettle();
    expect(find.text('Valider « H »'), findsOneWidget);

    // 3. Glisser a la souris 'C' (pool_tile_0) avant 'H' (sur word_tile_1) -> 'CH'.
    await _dragTo(
      tester,
      find.byKey(const Key('pool_tile_0')),
      find.byKey(const Key('word_tile_1')),
      kind: PointerDeviceKind.mouse,
    );
    expect(find.text('Valider « CH »'), findsOneWidget);

    // 4. Glisser 'A' (pool_tile_2) et 'T' (pool_tile_3) vers la zone du mot vide a droite -> 'CHAT'.
    final wordZoneBox = tester.getRect(find.byKey(const Key('word_zone')));
    await _dragTo(
      tester,
      find.byKey(const Key('pool_tile_2')),
      find.byKey(const Key('word_zone')),
      kind: PointerDeviceKind.touch,
      toOffset: Offset(wordZoneBox.width * 0.4, 0),
    );
    await _dragTo(
      tester,
      find.byKey(const Key('pool_tile_3')),
      find.byKey(const Key('word_zone')),
      kind: PointerDeviceKind.mouse,
      toOffset: Offset(wordZoneBox.width * 0.4, 0),
    );
    expect(find.text('Valider « CHAT »'), findsOneWidget);

    // Verifier que la tuile deja utilisee ('C') ne peut pas etre utilisee deux fois.
    await tester.tap(find.byKey(const Key('pool_tile_0')));
    await tester.pumpAndSettle();
    expect(find.text('Valider « CHAT »'), findsOneWidget);

    // 5. Reordonner dans la zone du mot : glisser 'T' (word_tile_3) sur 'C' (word_tile_0) -> 'TCHA'.
    await _dragTo(
      tester,
      find.byKey(const Key('word_tile_3')),
      find.byKey(const Key('word_tile_0')),
      kind: PointerDeviceKind.mouse,
    );
    expect(find.text('Valider « TCHA »'), findsOneWidget);

    // Remettre en ordre 'CHAT' en glissant 'T' (word_tile_3) a la fin de word_zone.
    await _dragTo(
      tester,
      find.byKey(const Key('word_tile_3')),
      find.byKey(const Key('word_zone')),
      kind: PointerDeviceKind.touch,
      toOffset: Offset(wordZoneBox.width * 0.4, 0),
    );
    expect(find.text('Valider « CHAT »'), findsOneWidget);

    // 6. Remettre une tuile du mot dans la rangee ('C' -> pool_zone), puis la rajouter en queue ('HATC').
    final poolZoneBox = tester.getRect(find.byKey(const Key('pool_zone')));
    await _dragTo(
      tester,
      find.byKey(const Key('word_tile_0')),
      find.byKey(const Key('pool_zone')),
      kind: PointerDeviceKind.mouse,
      toOffset: Offset(-poolZoneBox.width * 0.42, 0),
    );
    expect(find.text('Valider « HAT »'), findsOneWidget);

    // Toujours exactement 9 tuiles dans la rangee (aucune perdue ni dupliquee).
    for (var i = 0; i < letters.length; i++) {
      expect(find.byKey(Key('pool_tile_$i')), findsOneWidget);
    }

    // Reprendre 'C' par simple appui -> 'HATC', puis validation finale.
    await tester.tap(find.byKey(const Key('pool_tile_0')));
    await tester.pumpAndSettle();
    expect(find.text('Valider « HATC »'), findsOneWidget);

    await tester.tap(find.byKey(const Key('btn_submit_word')));
    await tester.pump();
    expect(submittedWord, 'HATC');
    expect(tapCount, greaterThan(0));
  }, timeout: const Timeout(Duration(seconds: 30)));
}
