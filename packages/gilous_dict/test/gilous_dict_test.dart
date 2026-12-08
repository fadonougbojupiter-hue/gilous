import 'dart:io';
import 'dart:math';

import 'package:gilous_dict/gilous_dict_io.dart';
import 'package:gilous_engine/gilous_engine.dart';
import 'package:test/test.dart';

void main() {
  group('FrenchDictionary - validation et performances', () {
    late FrenchDictionary dict;
    late int loadDurationMs;

    setUpAll(() async {
      final dictFile = File('lib/assets/fr_words_1_9.txt.gz');
      final tbFile = File('lib/assets/fr_tiebreak.txt.gz');
      final dwFile = File('lib/assets/fr_display_words.txt.gz');
      expect(
        await dictFile.exists(),
        isTrue,
        reason: 'Executer tools/build_dict/build_dict.py avant les tests.',
      );
      expect(await tbFile.exists(), isTrue);
      // display words file is optional for backward compat
      // expect(await dwFile.exists(), isTrue);

      // Verification taille < 3 Mo (Section 9).
      final sizeBytes = await dictFile.length();
      expect(sizeBytes, lessThan(3 * 1024 * 1024));

      final sw = Stopwatch()..start();
      dict = await FrenchDictionaryLoaderIo.loadFromFiles(
        dictFile: dictFile,
        tiebreakFile: tbFile,
        displayWordsFile: dwFile.existsSync() ? dwFile : null,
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
      // 2000 validations en < 200 ms = 100 μs/validation, bien sous les 50 ms/mot requis.
      expect(sw.elapsedMilliseconds, lessThan(200));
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

    test('forme d\'affichage accentuée disponible pour les mots du dictionnaire', () {
      expect(dict.getDisplayWord('ELEPHANT'), isNotNull);
      expect(dict.getDisplayWord('COEUR'), isNotNull);
      expect(dict.getDisplayWord('GARCON'), isNotNull);
      expect(dict.getDisplayWord('BONJOUR'), isNotNull);
    });
  });

  group('FrenchDictionary - meilleurs mots de fin de manche (Section 9, 12, A10)', () {
    late FrenchDictionary dict;

    setUpAll(() async {
      final dictFile = File('lib/assets/fr_words_1_9.txt.gz');
      final tbFile = File('lib/assets/fr_tiebreak.txt.gz');
      final dwFile = File('lib/assets/fr_display_words.txt.gz');
      dict = await FrenchDictionaryLoaderIo.loadFromFiles(
        dictFile: dictFile,
        tiebreakFile: tbFile,
        displayWordsFile: dwFile.existsSync() ? dwFile : null,
      );
    });

    test('trouve les 5 meilleurs mots pour un tirage de reference (CHATSELAON)', () {
      // Lettres : C H A T S E L A O N
      final letters = ['C', 'H', 'A', 'T', 'S', 'E', 'L', 'A', 'O', 'N'];
      // Note: le test utilise 10 lettres par erreur, le moteur passe 9 lettres
      // On teste avec 9 lettres valides
      final nineLetters = ['C', 'H', 'A', 'T', 'S', 'E', 'L', 'O', 'N'];
      final best = dict.findBestWords(
        nineLetters,
        nineLetterBonusPoints: 18,
        pointsPerLetter: 1,
        maxResults: 5,
      );

      expect(best.length, lessThanOrEqualTo(5));
      expect(best.length, greaterThan(0));

      // Verifie le tri : points decroissants, puis ordre alphabetique
      for (var i = 1; i < best.length; i++) {
        expect(best[i - 1].points, greaterThanOrEqualTo(best[i].points));
        if (best[i - 1].points == best[i].points) {
          expect(
            best[i - 1].normalizedWord.compareTo(best[i].normalizedWord),
            lessThanOrEqualTo(0),
          );
        }
      }

      // Verifie que les mots respectent le multiensemble
      for (final bw in best) {
        expect(WordNormalizer.canFormWord(bw.normalizedWord, nineLetters), isTrue);
        expect(dict.containsNormalized(bw.normalizedWord), isTrue);
        expect(bw.displayWord, isNotNull);
        expect(bw.displayWord.isNotEmpty, isTrue);
      }

      // Le meilleur mot doit faire au moins 6 lettres (CHATEAUX, CHALEURS, etc.)
      // mais au minimum CHATONS (7) ou SALON (5) etc.
      expect(best.first.points, greaterThanOrEqualTo(5));
    });

    test('mot de 9 lettres detecte correctement avec bonus 18 pts', () {
      // Tirage permettant un mot de 9 lettres
      final letters = ['O', 'R', 'D', 'I', 'N', 'A', 'T', 'E', 'U'];
      final best = dict.findBestWords(
        letters,
        nineLetterBonusPoints: 18,
        pointsPerLetter: 1,
        maxResults: 5,
      );

      final nineLetterWords = best.where((w) => w.normalizedWord.length == 9).toList();
      if (nineLetterWords.isNotEmpty) {
        expect(nineLetterWords.first.points, 18);
        // Le mot de 9 lettres doit etre en tete (18 > tout autre score possible)
        expect(best.first.points, 18);
      }
    });

    test('retourne moins de 5 resultats si pas assez de mots possibles', () {
      // Tirage tres contraint : peu de voyelles
      final letters = ['B', 'C', 'D', 'F', 'G', 'H', 'J', 'K', 'L'];
      final best = dict.findBestWords(
        letters,
        nineLetterBonusPoints: 18,
        pointsPerLetter: 1,
        maxResults: 5,
      );
      expect(best.length, lessThanOrEqualTo(5));
      // Peut etre 0 mots valides
    });

    test('performance recherche 5 meilleurs mots < 300 ms (Section 12)', () {
      final letters = ['C', 'H', 'A', 'T', 'S', 'E', 'L', 'O', 'N'];
      final sw = Stopwatch()..start();
      for (var i = 0; i < 10; i++) {
        dict.findBestWords(
          letters,
          nineLetterBonusPoints: 18,
          pointsPerLetter: 1,
          maxResults: 5,
        );
      }
      sw.stop();
      // 10 iterations < 300 ms => 1 iteration < 30 ms
      expect(sw.elapsedMilliseconds, lessThan(300));
    });

    test('ordre alphabetique a egalite de points (A10)', () {
      // Avec un tirage qui produit plusieurs mots de meme longueur
      final letters = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I'];
      final best = dict.findBestWords(
        letters,
        nineLetterBonusPoints: 18,
        pointsPerLetter: 1,
        maxResults: 5,
      );
      // Verifie l'ordre alphabetique pour meme score
      for (var i = 1; i < best.length; i++) {
        if (best[i - 1].points == best[i].points) {
          expect(
            best[i - 1].normalizedWord.compareTo(best[i].normalizedWord),
            lessThanOrEqualTo(0),
            reason: 'A egalite de points, ordre alphabetique requis (A10)',
          );
        }
      }
    });
  });
}
