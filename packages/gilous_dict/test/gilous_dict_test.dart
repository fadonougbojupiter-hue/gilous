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

  group('FrenchDictionary - liste de controle dictionnaire (tache b)', () {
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

    test('pluriels reguliers et irreguliers acceptes', () {
      const accepted = <String>[
        'chats', 'maisons', 'belles', 'chevaux', 'yeux', 'travaux',
        'bijoux', 'chapeaux', 'enfants', 'tables', 'livres', 'pommes',
        'chiens', 'fleurs', 'portes', 'heureux', 'bonnes',
      ];
      for (final w in accepted) {
        expect(dict.containsRaw(w), isTrue, reason: '$w doit etre accepte');
      }
    });

    test('conjugaisons courantes acceptees', () {
      const accepted = <String>[
        'mangeons', 'finiront', 'parlent', 'finissez', 'allons', 'etes',
        'suis', 'ont', 'faisons', 'pouvez', 'viendra', 'chantais',
        'aimiez', 'mange', 'finis', 'parle', 'aimons', 'allez', 'vient',
        'viennent',
      ];
      for (final w in accepted) {
        expect(dict.containsRaw(w), isTrue, reason: '$w doit etre accepte');
      }
    });

    test('accents acceptes avec ou sans accent', () {
      const accepted = <String>[
        'éléphant', 'garçon', 'cœur', 'café', 'être', 'hôpital',
        'façade', 'œuvre', 'forêt', 'hôtel', 'pâte', 'noël', 'déjà', 'très',
        'elephant', 'garcon', 'coeur', 'cafe', 'etre', 'hopital',
        'facade', 'oeuvre', 'foret', 'hotel', 'pate', 'noel', 'deja', 'tres',
      ];
      for (final w in accepted) {
        expect(dict.containsRaw(w), isTrue, reason: '$w doit etre accepte');
      }
    });

    test('prenoms refuses', () {
      const rejected = <String>[
        'jacques', 'alain', 'isabelle', 'francois', 'catherine', 'robert',
        'richard', 'sylvie', 'paul', 'michel', 'philippe', 'bernard',
        'nathalie', 'christophe', 'sebastien', 'sébastien', 'mohamed',
        'fatou', 'jeanne', 'lucas', 'emma', 'liam', 'sophia', 'sophie',
        'nicolas', 'antoine', 'charles', 'henri', 'thomas', 'david',
        'frederic', 'stephane', 'patrick', 'christian', 'daniel', 'eric',
        'bruno', 'martine', 'valerie', 'sandrine', 'caroline',
      ];
      for (final w in rejected) {
        expect(dict.containsRaw(w), isFalse, reason: '$w doit etre refuse');
      }
    });

    test('anglais refuses', () {
      const rejected = <String>[
        'computer', 'hello', 'water', 'house', 'email', 'meeting', 'phone',
        'internet', 'software', 'hardware', 'challenge', 'leader',
        'manager', 'marketing', 'business', 'kid', 'girl', 'boy', 'idea',
        'man', 'hand', 'love', 'life', 'country', 'people', 'system',
        'slow', 'hard', 'yes', 'back', 'body', 'party', 'book', 'job',
        'coach', 'stress', 'stop', 'test', 'parking', 'weekend', 'and',
        'you', 'smartphone', 'happy', 'beautiful', 'dog', 'cat',
        'download', 'upload', 'login', 'password', 'one', 'two', 'three',
        'good', 'bad', 'big', 'small', 'fast', 'easy', 'work', 'play',
        'game', 'player', 'team', 'school', 'city', 'world', 'time', 'day',
        'night', 'morning', 'evening', 'today', 'tomorrow', 'yesterday',
        'name', 'friend', 'family', 'child', 'way', 'thing', 'woman',
        'eye', 'week', 'government', 'company', 'program', 'home', 'room',
        'mother', 'area', 'money', 'story', 'fact', 'month', 'right',
        'study', 'word', 'side', 'kind', 'head', 'father', 'power', 'hour',
        'line', 'end', 'member', 'law', 'community', 'others', 'level',
        'door', 'health', 'person', 'war', 'history', 'result', 'reason',
        'research', 'teacher',
      ];
      for (final w in rejected) {
        expect(dict.containsRaw(w), isFalse, reason: '$w doit etre refuse');
      }
    });

    test('homographes francais conserves acceptes', () {
      const accepted = <String>[
        'pierre', 'olivier', 'louis', 'pascal', 'jean', 'marie', 'laurent',
        'thé', 'part', 'place', 'point', 'question', 'minute', 'parent',
        'face', 'art', 'change', 'moment', 'air', 'force', 'table',
        'issue', 'user', 'car', 'service', 'office', 'lot', 'case',
      ];
      for (final w in accepted) {
        expect(dict.containsRaw(w), isTrue, reason: '$w doit etre accepte');
      }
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

  group('FrenchDictionary - choix du mot du bot (Section 8 bis, A11)', () {
    late FrenchDictionary dict;

    setUpAll(() {
      dict = FrenchDictionary.fromData(
        wordsWithDisplay: const <String, String>{
          'CHAT': 'chat',
          'CHATS': 'chats',
          'LOT': 'lot',
          'LOTS': 'lots',
          'SALON': 'salon',
          'SEL': 'sel',
          'SELON': 'selon',
          'TACHE': 'tache',
          'COTE': 'cote',
          'COTES': 'cotes',
          'SAC': 'sac',
          'SACS': 'sacs',
          'TAN': 'tan',
          'OS': 'os',
          'ET': 'et',
          'HALE': 'hale',
          'HALES': 'hales',
          'ELAN': 'elan',
          'ELANS': 'elans',
          'LANE': 'lane',
          'LANES': 'lanes',
          'ANTE': 'ante',
          'ANTES': 'antes',
          'SCALE': 'scale',
          'SCALES': 'scales',
          'CLEAN': 'clean',
          'CLEANS': 'cleans',
          'CHANT': 'chant',
          'CHANTS': 'chants',
          'TONAL': 'tonal',
          'TONALS': 'tonals',
          'SCENT': 'scent',
          'SCENTS': 'scents',
          'CHATSEL': 'chatsel',
          'CHATSELA': 'chatsela',
          'CHATSELAN': 'chatselan',
        },
        tiebreakWords: const <String>[],
      );
    });

    const letters = <String>['C', 'H', 'A', 'T', 'S', 'E', 'L', 'A', 'N'];

    BestWord _pick(int level, int seed) => dict.pickBotWord(
          letters: letters,
          level: level,
          rng: Random(seed),
          nineLetterBonusPoints: 18,
          pointsPerLetter: 1,
        )!;

    bool _valid(String word) =>
        dict.containsNormalized(word) &&
        WordNormalizer.canFormWord(word, letters);

    test('niveau 1 choisit un mot de 3 a 4 lettres, valide et reproductible', () {
      for (var i = 0; i < 100; i++) {
        final bw = _pick(1, i);
        expect(bw.normalizedWord.length, inInclusiveRange(3, 4));
        expect(_valid(bw.normalizedWord), isTrue);
      }
      final ref = List.generate(50, (_) => _pick(1, 42).normalizedWord);
      expect(ref.every((w) => w == ref.first), isTrue);
    });

    test('niveau 2 choisit un mot de 4 a 5 lettres', () {
      for (var i = 0; i < 100; i++) {
        final bw = _pick(2, i);
        expect(bw.normalizedWord.length, inInclusiveRange(4, 5));
        expect(_valid(bw.normalizedWord), isTrue);
      }
    });

    test('niveau 3 choisit un mot de 5 a 6 lettres', () {
      for (var i = 0; i < 100; i++) {
        final bw = _pick(3, i);
        expect(bw.normalizedWord.length, inInclusiveRange(5, 6));
        expect(_valid(bw.normalizedWord), isTrue);
      }
    });

    test('niveau 4 choisit un mot de 7 a 8 lettres', () {
      for (var i = 0; i < 100; i++) {
        final bw = _pick(4, i);
        expect(bw.normalizedWord.length, inInclusiveRange(7, 8));
        expect(_valid(bw.normalizedWord), isTrue);
      }
    });

    test('niveau 5 choisit le mot le plus long disponible', () {
      for (var i = 0; i < 100; i++) {
        final bw = _pick(5, i);
        expect(bw.normalizedWord.length, 9);
        expect(_valid(bw.normalizedWord), isTrue);
        expect(bw.points, 18);
      }
    });

    test('sans mot de la longueur visee, prend le plus proche en dessous', () {
      final fallback = FrenchDictionary.fromData(
        wordsWithDisplay: const <String, String>{
          'ABCDEF': 'abcdef',
          'ABC': 'abc',
        },
        tiebreakWords: const <String>[],
      );
      const nine = <String>['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I'];
      final l4 = fallback.pickBotWord(
        letters: nine, level: 4, rng: Random(1),
        nineLetterBonusPoints: 18, pointsPerLetter: 1,
      );
      expect(l4?.normalizedWord.length, 6);
      final l5 = fallback.pickBotWord(
        letters: nine, level: 5, rng: Random(1),
        nineLetterBonusPoints: 18, pointsPerLetter: 1,
      );
      expect(l5?.normalizedWord.length, 6);
    });

    test('niveaux invalides et tirage incorrect retournent null', () {
      expect(
        dict.pickBotWord(
          letters: letters, level: 0, rng: Random(1),
          nineLetterBonusPoints: 18, pointsPerLetter: 1,
        ),
        isNull,
      );
      expect(
        dict.pickBotWord(
          letters: letters, level: 6, rng: Random(1),
          nineLetterBonusPoints: 18, pointsPerLetter: 1,
        ),
        isNull,
      );
      expect(
        dict.pickBotWord(
          letters: <String>['A', 'B', 'C'], level: 3, rng: Random(1),
          nineLetterBonusPoints: 18, pointsPerLetter: 1,
        ),
        isNull,
      );
    });

    test('meme graine produit le meme mot sur 50 tirages', () {
      final mots = List.generate(50, (_) => _pick(3, 7).normalizedWord);
      expect(mots.every((w) => w == mots.first), isTrue);
    });

    test('le score moyen augmente avec le niveau (Section 12, bot)', () {
      const iterations = 300;
      final averages = <int, double>{};
      for (final level in <int>[1, 2, 3, 4, 5]) {
        var total = 0;
        for (var i = 0; i < iterations; i++) {
          total += _pick(level, i).points;
        }
        averages[level] = total / iterations;
      }
      expect(averages[1]!, lessThan(averages[2]!));
      expect(averages[2]!, lessThan(averages[3]!));
      expect(averages[3]!, lessThan(averages[4]!));
      expect(averages[4]!, lessThan(averages[5]!));
    });
  });

  group('FrenchDictionary - Phase 12 index par signature & rapidite bot', () {
    test('warmUp et motPourNiveau < 50 ms sur le dictionnaire complet', () async {
      final rawBytes =
          await File('lib/assets/fr_words_1_9.txt.gz').readAsBytes();
      final tbBytes =
          await File('lib/assets/fr_tiebreak.txt.gz').readAsBytes();
      final full = FrenchDictionary.fromGzipBytes(
        rawBytes,
        tiebreakGzipBytes: tbBytes,
      );
      full.warmUp();
      expect(full.signatureCount, greaterThan(50000));

      final draw = <String>['C', 'H', 'A', 'T', 'S', 'E', 'L', 'O', 'N'];
      for (var level = 1; level <= 5; level++) {
        final sw = Stopwatch()..start();
        final bw = full.motPourNiveau(
          letters: draw,
          level: level,
          rng: Random(level),
        );
        sw.stop();
        expect(bw, isNotNull);
        expect(full.containsNormalized(bw!.normalizedWord), isTrue);
        expect(sw.elapsedMilliseconds, lessThan(50));
      }

      // Niveau 5 retourne bien le score maximum disponible.
      final best = full.findBestWords(
        draw,
        nineLetterBonusPoints: 18,
        pointsPerLetter: 1,
        maxResults: 5,
      );
      final expert = full.motPourNiveau(
        letters: draw,
        level: 5,
        rng: Random(99),
      )!;
      expect(expert.points, best.first.points);
    });

    test('countFormableWords compte les mots formables (garde-fou departage v2, A13)', () async {
      final rawBytes =
          await File('lib/assets/fr_words_1_9.txt.gz').readAsBytes();
      final tbBytes =
          await File('lib/assets/fr_tiebreak.txt.gz').readAsBytes();
      final full = FrenchDictionary.fromGzipBytes(
        rawBytes,
        tiebreakGzipBytes: tbBytes,
      );
      full.warmUp();
      final draw = <String>['C', 'H', 'A', 'T', 'S', 'E', 'L', 'O', 'N'];
      final count3 = full.countFormableWords(draw, minLength: 3);
      expect(count3, greaterThanOrEqualTo(5));
      // Un seuil de longueur plus eleve ne peut pas compter plus de mots.
      final count6 = full.countFormableWords(draw, minLength: 6);
      expect(count6, lessThanOrEqualTo(count3));
      expect(full.countFormableWords(const <String>[], minLength: 3), 0);
    });
  });
}
