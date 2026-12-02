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

/// Dictionnaire francais hors ligne (mots normalises de 1 a 9 lettres + departage).
class FrenchDictionary {
  FrenchDictionary.fromSets({
    required Set<String> words,
    required List<String> tiebreakWords,
  })  : _words = Set<String>.unmodifiable(words),
        _tiebreakWords = List<String>.unmodifiable(tiebreakWords);

  factory FrenchDictionary.fromGzipBytes(
    List<int> dictGzipBytes, {
    List<int>? tiebreakGzipBytes,
  }) {
    final dictSet = _decodeGzipLines(dictGzipBytes).toSet();
    final tbList = tiebreakGzipBytes == null
        ? const <String>[]
        : _decodeGzipLines(tiebreakGzipBytes).toList();
    return FrenchDictionary.fromSets(words: dictSet, tiebreakWords: tbList);
  }

  static Iterable<String> _decodeGzipLines(List<int> gzipBytes) {
    final rawBytes = const GZipDecoder().decodeBytes(gzipBytes);
    final text = utf8.decode(rawBytes);
    return const LineSplitter()
        .convert(text)
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty);
  }

  final Set<String> _words;
  final List<String> _tiebreakWords;

  int get wordCount => _words.length;
  int get tiebreakCount => _tiebreakWords.length;

  bool containsNormalized(String normalizedWord) =>
      _words.contains(normalizedWord);

  bool containsRaw(String rawWord) {
    final norm = normalizeFrenchWord(rawWord);
    if (norm == null || norm.isEmpty || norm.length > 9) return false;
    return _words.contains(norm);
  }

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
}
