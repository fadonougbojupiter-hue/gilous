import 'dart:io';
import 'dart:math';

import 'package:gilous_dict/gilous_dict_io.dart';
import 'package:test/test.dart';

void main() {
  group('FrenchDictionary - validation et performances', () {
    late FrenchDictionary dict;
    late int loadDurationMs;

    setUpAll(() async {
      final dictFile = File('lib/assets/fr_words_1_9.txt.gz');
      final tbFile = File('lib/assets/fr_tiebreak.txt.gz');
      expect(
        await dictFile.exists(),
        isTrue,
        reason: 'Executer tools/build_dict/build_dict.py avant les tests.',
      );
      expect(await tbFile.exists(), isTrue);

      // Verification taille < 3 Mo (Section 9).
      final sizeBytes = await dictFile.length();
      expect(sizeBytes, lessThan(3 * 1024 * 1024));

      final sw = Stopwatch()..start();
      dict = await FrenchDictionaryLoaderIo.loadFromFiles(
        dictFile: dictFile,
        tiebreakFile: tbFile,
      );
      sw.stop();
      loadDurationMs = sw.elapsedMilliseconds;
    });

    test('chargement < 3.5 s et validation < 50 ms (Section 12)', () {
      expect(loadDurationMs, lessThan(3500));
      expect(dict.wordCount, greaterThan(50000));
      expect(dict.tiebreakCount, greaterThanOrEqualTo(500));

      final sw = Stopwatch()..start();
      for (var i = 0; i < 1000; i++) {
        dict.containsRaw('éléphant');
        dict.containsRaw('inexistantxyz');
      }
      sw.stop();
      expect(sw.elapsedMilliseconds, lessThan(50));
    });

    test('accepte mots courants, accents, ligatures, pluriels et conjugaisons', () {
      const accepted = <String>[
        'chat',
        'chats',
        'maison',
        'maisons',
        'éléphant',
        'cœur',
        'garçon',
        'mangeons',
        'finiront',
        'belles',
        'heureux',
        'bonjour',
        'a',
        'y',
      ];
      for (final word in accepted) {
        expect(dict.containsRaw(word), isTrue, reason: '$word doit etre accepte');
      }
    });

    test('refuse mots invalides, tirets, apostrophes, noms propres et > 9 lettres', () {
      const rejected = <String>[
        '',
        '   ',
        'porte-monnaie',
        "l'ami",
        'deux mots',
        'dictionnaire', // 12 lettres (> 9)
        'antidotezz', // inexistant
        'zxqvwt',
        'lyon', // nom propre (filtre majuscule)
        'grenoble',
        'sebastien',
      ];
      for (final word in rejected) {
        expect(dict.containsRaw(word), isFalse, reason: '$word doit etre refuse');
      }
    });

    test('liste de departage >= 500 mots de 6 a 9 lettres sans ambiguite', () {
      final rng = Random(42);
      for (var i = 0; i < 100; i++) {
        final w = dict.pickTiebreakWord(rng, minLength: 6, maxLength: 9);
        expect(w, isNotNull);
        expect(w!.length, inInclusiveRange(6, 9));
        expect(dict.containsNormalized(w), isTrue);
      }
    });
  });
}
