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
  })  : _words = Map<String, String>.unmodifiable(wordsWithDisplay),
        _wordSet = Set<String>.unmodifiable(wordsWithDisplay.keys),
        _tiebreakWords = List<String>.unmodifiable(tiebreakWords);

  factory FrenchDictionary.fromGzipBytes(
    List<int> dictGzipBytes, {
    List<int>? tiebreakGzipBytes,
    List<int>? displayWordsGzipBytes,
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
    return FrenchDictionary.fromData(wordsWithDisplay: wordsWithDisplay, tiebreakWords: tbList);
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

  int get wordCount => _words.length;
  int get tiebreakCount => _tiebreakWords.length;

  bool containsNormalized(String normalizedWord) =>
      _wordSet.contains(normalizedWord);

  bool containsRaw(String rawWord) {
    final norm = normalizeFrenchWord(rawWord);
    if (norm == null || norm.isEmpty || norm.length > 9) return false;
    return _words.containsKey(norm);
  }

  String? getDisplayWord(String normalizedWord) => _words[normalizedWord];

  String? pickTiebreakWord(
    Random rng, {
    required int minLength,
    required int maxLength,
    Set<String> exclude = const <String>{},
  }) {
    final candidates = _tiebreakWords
        .where(
          (w) =>
              w.length >= minLength &&
              w.length <= maxLength &&
              !exclude.contains(w),
        )
        .toList();
    if (candidates.isEmpty) return null;
    return candidates[rng.nextInt(candidates.length)];
  }

  /// Retourne les 5 meilleurs mots possibles avec les lettres données (Section 9, A10).
  /// Trie par points décroissants, puis ordre alphabétique sur la forme normalisée.
  List<BestWord> findBestWords(
    List<String> letters, {
    required int nineLetterBonusPoints,
    required int pointsPerLetter,
    int maxResults = 5,
  }) {
    if (letters.length != 9) return const <BestWord>[];

    final counts = List<int>.filled(26, 0);
    for (final letter in letters) {
      if (letter.length != 1) continue;
      final idx = letter.codeUnitAt(0) - 65;
      if (idx >= 0 && idx < 26) counts[idx]++;
    }

    final candidates = <BestWord>[];
    for (final entry in _words.entries) {
      final normWord = entry.key;
      if (normWord.isEmpty || normWord.length > 9) continue;

      var ok = true;
      final wordCounts = List<int>.filled(26, 0);
      for (var i = 0; i < normWord.length; i++) {
        final idx = normWord.codeUnitAt(i) - 65;
        if (idx < 0 || idx >= 26) { ok = false; break; }
        wordCounts[idx]++;
        if (wordCounts[idx] > counts[idx]) { ok = false; break; }
      }
      if (!ok) continue;

      final points = normWord.length == 9
          ? nineLetterBonusPoints
          : normWord.length * pointsPerLetter;
      candidates.add(BestWord(
        normalizedWord: normWord,
        displayWord: entry.value,
        points: points,
      ));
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

  /// Choisit le mot du bot pour un niveau 1..5 (Section 8 bis, A11).
  /// Reutilise findBestWords; le tirage est reproductible a partir de [rng].
  BestWord? pickBotWord({
    required List<String> letters,
    required int level,
    required Random rng,
    required int nineLetterBonusPoints,
    required int pointsPerLetter,
  }) {
    if (level < 1 || level > 5) return null;
    final all = findBestWords(
      letters,
      nineLetterBonusPoints: nineLetterBonusPoints,
      pointsPerLetter: pointsPerLetter,
      maxResults: 1 << 20,
    );
    if (all.isEmpty) return null;
    final targets = <int>{};
    switch (level) {
      case 1:
        targets.addAll(<int>[3, 4]);
        break;
      case 2:
        targets.addAll(<int>[4, 5]);
        break;
      case 3:
        targets.addAll(<int>[5, 6]);
        break;
      case 4:
        targets.addAll(<int>[7, 8]);
        break;
      default:
        targets.add(9);
        break;
    }
    final inRange =
        all.where((w) => targets.contains(w.normalizedWord.length)).toList();
    if (inRange.isNotEmpty) {
      return inRange[rng.nextInt(inRange.length)];
    }
    final minLen = targets.reduce((a, b) => a < b ? a : b);
    final below =
        all.where((w) => w.normalizedWord.length < minLen).toList();
    if (below.isEmpty) return null;
    below.sort((a, b) {
      final d = b.normalizedWord.length.compareTo(a.normalizedWord.length);
      if (d != 0) return d;
      return a.normalizedWord.compareTo(b.normalizedWord);
    });
    return below.first;
  }
}
