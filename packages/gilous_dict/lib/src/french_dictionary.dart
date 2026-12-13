import 'dart:convert';
import 'dart:math';

import 'package:archive/archive.dart';

/// Normalisation identique au pipeline Python (Section 9 & Annexe A8).
String? normalizeFrenchWord(String raw) {
  const diacriticMap = <int, String>{
    0x00C0: 'A', 0x00C1: 'A', 0x00C2: 'A', 0x00C3: 'A', 0x00C4: 'A', 0x00C5: 'A',
    0x00E0: 'A', 0x00E1: 'A', 0x00E2: 'A', 0x00E3: 'A', 0x00E4: 'A', 0x00E5: 'A',
    0x00C7: 'C', 0x00E7: 'C',
    0x00C8: 'E', 0x00C9: 'E', 0x00CA: 'E', 0x00CB: 'E',
    0x00E8: 'E', 0x00E9: 'E', 0x00EA: 'E', 0x00EB: 'E',
    0x00CC: 'I', 0x00CD: 'I', 0x00CE: 'I', 0x00CF: 'I',
    0x00EC: 'I', 0x00ED: 'I', 0x00EE: 'I', 0x00EF: 'I',
    0x00D1: 'N', 0x00F1: 'N',
    0x00D2: 'O', 0x00D3: 'O', 0x00D4: 'O', 0x00D5: 'O', 0x00D6: 'O', 0x00D8: 'O',
    0x00F2: 'O', 0x00F3: 'O', 0x00F4: 'O', 0x00F5: 'O', 0x00F6: 'O', 0x00F8: 'O',
    0x00D9: 'U', 0x00DA: 'U', 0x00DB: 'U', 0x00DC: 'U',
    0x00F9: 'U', 0x00FA: 'U', 0x00FB: 'U', 0x00FC: 'U',
    0x00DD: 'Y', 0x00FD: 'Y', 0x00FF: 'Y',
    0x0178: 'Y',
    0x0152: 'OE', 0x0153: 'OE',
    0x00C6: 'AE', 0x00E6: 'AE',
  };

  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final buffer = StringBuffer();
  for (final rune in trimmed.runes) {
    if (rune >= 65 && rune <= 90) {
      buffer.writeCharCode(rune);
    } else if (rune >= 97 && rune <= 122) {
      buffer.writeCharCode(rune - 32);
    } else {
      final mapped = diacriticMap[rune];
      if (mapped == null) return null;
      buffer.write(mapped);
    }
  }
  return buffer.toString();
}

/// Résultat d'un meilleur mot avec sa forme accentuée pour affichage et ses points.
class BestWord {
  const BestWord({
    required this.normalizedWord,
    required this.displayWord,
    required this.points,
  });

  final String normalizedWord;
  final String displayWord;
  final int points;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'normalizedWord': normalizedWord,
        'displayWord': displayWord,
        'points': points,
      };

  factory BestWord.fromJson(Map<String, dynamic> json) => BestWord(
        normalizedWord: json['normalizedWord'] as String,
        displayWord: json['displayWord'] as String,
        points: (json['points'] as num).toInt(),
      );
}

/// Dictionnaire francais hors ligne (mots normalises de 1 a 9 lettres + departage).
/// Conserve aussi la forme accentuée pour l'affichage des meilleurs mots (Section 9, A10).
class FrenchDictionary {
  FrenchDictionary.fromData({
    required Map<String, String> wordsWithDisplay,
    required List<String> tiebreakWords,
    Map<String, String>? definitions,
  })  : _words = Map<String, String>.unmodifiable(wordsWithDisplay),
        _wordSet = Set<String>.unmodifiable(wordsWithDisplay.keys),
        _tiebreakWords = List<String>.unmodifiable(tiebreakWords),
        _definitions = Map<String, String>.unmodifiable(definitions ?? const <String, String>{});

  factory FrenchDictionary.fromGzipBytes(
    List<int> dictGzipBytes, {
    List<int>? tiebreakGzipBytes,
    List<int>? displayWordsGzipBytes,
    List<int>? definitionsGzipBytes,
  }) {
    final wordsWithDisplay = <String, String>{};
    if (displayWordsGzipBytes != null) {
      final lines = _decodeGzipLines(displayWordsGzipBytes);
      for (final line in lines) {
        final parts = line.split('\t');
        if (parts.length == 2) {
          wordsWithDisplay[parts[0]] = parts[1];
        }
      }
    } else {
      // Fallback: utilise la forme normalisée comme forme d'affichage.
      for (final w in _decodeGzipLines(dictGzipBytes)) {
        wordsWithDisplay[w] = w;
      }
    }
    final tbList = tiebreakGzipBytes == null
        ? const <String>[]
        : _decodeGzipLines(tiebreakGzipBytes).toList();
    final defs = <String, String>{};
    if (definitionsGzipBytes != null) {
      for (final line in _decodeGzipLines(definitionsGzipBytes)) {
        final parts = line.split('\t');
        if (parts.length == 2) {
          defs[parts[0]] = parts[1];
        }
      }
    }
    return FrenchDictionary.fromData(
      wordsWithDisplay: wordsWithDisplay,
      tiebreakWords: tbList,
      definitions: defs,
    );
  }

  static Iterable<String> _decodeGzipLines(List<int> gzipBytes) {
    final rawBytes = const GZipDecoder().decodeBytes(gzipBytes);
    final text = utf8.decode(rawBytes);
    return const LineSplitter()
        .convert(text)
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty);
  }

  final Map<String, String> _words; // normalized -> display (accented) form
  final Set<String> _wordSet; // for fast contains checks
  final List<String> _tiebreakWords;
  final Map<String, String> _definitions; // normalized -> definition

  List<String>? _sigKeys;
  List<List<String>>? _sigBuckets;

  int get wordCount => _words.length;
  int get tiebreakCount => _tiebreakWords.length;

  /// Mots de departage de la longueur donnee (epreuves v3 : 9 lettres).
  List<String> tiebreakWordsOfLength(int length) =>
      _tiebreakWords.where((w) => w.length == length).toList(growable: false);

  /// Mots du dictionnaire principal de la longueur donnee (repli departage).
  List<String> wordsOfLength(int length) =>
      _wordSet.where((w) => w.length == length).toList(growable: false);
  int get signatureCount {
    _ensureSignatureIndex();
    return _sigKeys!.length;
  }

  /// Construit l'index trié par signature de lettres et effectue un réchauffage (Section 8 bis & 9).
  void warmUp() {
    _ensureSignatureIndex();
    containsNormalized('CHAT');
  }

  static String _signatureOf(String word) {
    if (word.length <= 1) return word;
    final units = List<int>.from(word.codeUnits, growable: false)..sort();
    return String.fromCharCodes(units);
  }

  void _ensureSignatureIndex() {
    if (_sigKeys != null) return;
    final map = <String, List<String>>{};
    for (final normWord in _wordSet) {
      if (normWord.isEmpty || normWord.length > 9) continue;
      final sig = _signatureOf(normWord);
      (map[sig] ??= <String>[]).add(normWord);
    }
    final keys = map.keys.toList(growable: false)..sort();
    final buckets = List<List<String>>.generate(
      keys.length,
      (i) => map[keys[i]]!..sort(),
      growable: false,
    );
    _sigKeys = keys;
    _sigBuckets = buckets;
  }

  List<String>? _lookupSignature(String signature) {
    final keys = _sigKeys!;
    var lo = 0;
    var hi = keys.length - 1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      final cmp = keys[mid].compareTo(signature);
      if (cmp == 0) return _sigBuckets![mid];
      if (cmp < 0) {
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    return null;
  }

  /// Génère les signatures distinctes des sous-ensembles non vides d'un tirage (<= 511),
  /// regroupées par longueur 1..9 (Section 8 bis).
  static List<List<String>> _subsetSignaturesByLength(List<String> letters) {
    final cleaned = <int>[];
    for (final letter in letters) {
      if (letter.length == 1) {
        final code = letter.toUpperCase().codeUnitAt(0);
        if (code >= 65 && code <= 90) {
          cleaned.add(code);
        }
      }
    }
    cleaned.sort();
    final byLen = List<List<String>>.generate(
      10,
      (_) => <String>[],
      growable: false,
    );
    final buf = <int>[];
    void dfs(int start) {
      if (buf.isNotEmpty && buf.length <= 9) {
        byLen[buf.length].add(String.fromCharCodes(buf));
      }
      if (buf.length == 9) return;
      for (var i = start; i < cleaned.length; i++) {
        if (i > start && cleaned[i] == cleaned[i - 1]) continue;
        buf.add(cleaned[i]);
        dfs(i + 1);
        buf.removeLast();
      }
    }

    dfs(0);
    return byLen;
  }

  bool containsNormalized(String normalizedWord) =>
      _wordSet.contains(normalizedWord);

  bool containsRaw(String rawWord) {
    final norm = normalizeFrenchWord(rawWord);
    if (norm == null || norm.isEmpty || norm.length > 9) return false;
    return _words.containsKey(norm);
  }

  String? getDisplayWord(String normalizedWord) => _words[normalizedWord];

  /// Retourne la/les définitions (séparées par " | ") pour un mot normalisé.
  /// Retourne null si le mot n'a pas de définition.
  String? getDefinition(String normalizedWord) => _definitions[normalizedWord];

  /// Retourne les meilleurs mots possibles avec les lettres données via l'index par signature (Section 9, A10).
  /// Trie par points décroissants, puis ordre alphabétique sur la forme normalisée.
  List<BestWord> findBestWords(
    List<String> letters, {
    required int nineLetterBonusPoints,
    required int pointsPerLetter,
    int maxResults = 5,
  }) {
    if (letters.length != 9) return const <BestWord>[];
    _ensureSignatureIndex();
    final byLen = _subsetSignaturesByLength(letters);

    final candidates = <BestWord>[];
    for (var len = 9; len >= 1; len--) {
      for (final sig in byLen[len]) {
        final words = _lookupSignature(sig);
        if (words == null) continue;
        for (final normWord in words) {
          final points = normWord.length == 9
              ? nineLetterBonusPoints
              : normWord.length * pointsPerLetter;
          candidates.add(BestWord(
            normalizedWord: normWord,
            displayWord: _words[normWord] ?? normWord,
            points: points,
          ));
        }
      }
    }

    candidates.sort((a, b) {
      final ptsDiff = b.points.compareTo(a.points);
      if (ptsDiff != 0) return ptsDiff;
      return a.normalizedWord.compareTo(b.normalizedWord);
    });

      if (candidates.length > maxResults) {
      return candidates.sublist(0, maxResults);
    }
    return candidates;
  }

  /// Retourne TOUS les mots formables avec les lettres données,
  /// triés par points décroissants puis ordre alphabétique (Section 9, A10).
  /// Contrairement à [findBestWords], cette méthode retourne la liste complète
  /// sans limite de résultats (utile pour l'écran de fin de manche).
  List<BestWord> findAllWords(
    List<String> letters, {
    required int nineLetterBonusPoints,
    required int pointsPerLetter,
  }) {
    if (letters.length != 9) return const <BestWord>[];
    _ensureSignatureIndex();
    final byLen = _subsetSignaturesByLength(letters);

    final allCandidates = <BestWord>[];
    for (var len = 9; len >= 1; len--) {
      for (final sig in byLen[len]) {
        final words = _lookupSignature(sig);
        if (words == null) continue;
        for (final normWord in words) {
          final points = normWord.length == 9
              ? nineLetterBonusPoints
              : normWord.length * pointsPerLetter;
          allCandidates.add(BestWord(
            normalizedWord: normWord,
            displayWord: _words[normWord] ?? normWord,
            points: points,
          ));
        }
      }
    }

    allCandidates.sort((a, b) {
      final ptsDiff = b.points.compareTo(a.points);
      if (ptsDiff != 0) return ptsDiff;
      return a.normalizedWord.compareTo(b.normalizedWord);
    });

    return allCandidates;
  }

  /// Nombre de mots distincts formables avec le multiensemble de lettres,
  /// de longueur au moins [minLength]. Sert au garde-fou du tirage de
  /// départage v2 (CdC §2 bis, A13 : au moins 5 mots valides).
  int countFormableWords(List<String> letters, {int minLength = 3}) {
    if (letters.isEmpty || minLength < 1) return 0;
    _ensureSignatureIndex();
    final byLen = _subsetSignaturesByLength(letters);
    final counted = <String>{};
    for (var len = minLength; len <= letters.length; len++) {
      final sigs = byLen[len];
      for (final sig in sigs) {
        final words = _lookupSignature(sig);
        if (words == null) continue;
        counted.addAll(words);
      }
    }
    return counted.length;
  }

  BestWord _makeBestWord(
    String normWord, {
    required int nineLetterBonusPoints,
    required int pointsPerLetter,
  }) {
    final points = normWord.length == 9
        ? nineLetterBonusPoints
        : normWord.length * pointsPerLetter;
    return BestWord(
      normalizedWord: normWord,
      displayWord: _words[normWord] ?? normWord,
      points: points,
    );
  }

  /// Choisit rapidement le mot du bot pour un niveau 1..5 grâce à l'index par signature
  /// (<= 511 sous-ensembles, recherche dichotomique, sans construire la liste complète, Section 8 bis).
  BestWord? motPourNiveau({
    required List<String> letters,
    required int level,
    required Random rng,
    int nineLetterBonusPoints = 18,
    int pointsPerLetter = 1,
  }) {
    if (level < 1 || level > 5 || letters.length != 9) return null;
    _ensureSignatureIndex();
    final byLen = _subsetSignaturesByLength(letters);

    if (level == 5) {
      for (var len = 9; len >= 1; len--) {
        final matches = <String>[];
        for (final sig in byLen[len]) {
          final words = _lookupSignature(sig);
          if (words != null) matches.addAll(words);
        }
        if (matches.isNotEmpty) {
          matches.sort();
          final picked = matches[rng.nextInt(matches.length)];
          return _makeBestWord(
            picked,
            nineLetterBonusPoints: nineLetterBonusPoints,
            pointsPerLetter: pointsPerLetter,
          );
        }
      }
      return null;
    }

    final targets = switch (level) {
      1 => const <int>[3, 4],
      2 => const <int>[4, 5],
      3 => const <int>[5, 6],
      _ => const <int>[7, 8],
    };

    final targetMatches = <String>[];
    for (final len in targets) {
      for (final sig in byLen[len]) {
        final words = _lookupSignature(sig);
        if (words != null) targetMatches.addAll(words);
      }
    }
    if (targetMatches.isNotEmpty) {
      targetMatches.sort();
      final picked = targetMatches[rng.nextInt(targetMatches.length)];
      return _makeBestWord(
        picked,
        nineLetterBonusPoints: nineLetterBonusPoints,
        pointsPerLetter: pointsPerLetter,
      );
    }

    // Repli : longueur la plus proche strictement inférieure à la plage visée.
    for (var len = targets.first - 1; len >= 1; len--) {
      final fallbackMatches = <String>[];
      for (final sig in byLen[len]) {
        final words = _lookupSignature(sig);
        if (words != null) fallbackMatches.addAll(words);
      }
      if (fallbackMatches.isNotEmpty) {
        fallbackMatches.sort();
        return _makeBestWord(
          fallbackMatches.first,
          nineLetterBonusPoints: nineLetterBonusPoints,
          pointsPerLetter: pointsPerLetter,
        );
      }
    }
    return null;
  }

  /// Alias compatible avec les appels existants (délègue à [motPourNiveau]).
  BestWord? pickBotWord({
    required List<String> letters,
    required int level,
    required Random rng,
    required int nineLetterBonusPoints,
    required int pointsPerLetter,
  }) =>
      motPourNiveau(
        letters: letters,
        level: level,
        rng: rng,
        nineLetterBonusPoints: nineLetterBonusPoints,
        pointsPerLetter: pointsPerLetter,
      );
}
