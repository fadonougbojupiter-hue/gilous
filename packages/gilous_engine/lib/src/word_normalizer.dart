/// Normalisation des mots francais et verification du multiensemble (Section 2, 9 & Annexe A8).
class WordNormalizer {
  static const Map<int, String> _diacriticMap = <int, String>{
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
    0x0152: 'OE', 0x0153: 'OE', // Œ, œ
    0x00C6: 'AE', 0x00E6: 'AE', // Æ, æ
  };

  /// Normalise un mot : trim, majuscules A-Z, accents retires, œ->OE, æ->AE.
  /// Retourne null si le mot contient un caractere interdit (espace, tiret, apostrophe, chiffre...).
  static String? normalizeStrict(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final buffer = StringBuffer();
    for (final rune in trimmed.runes) {
      if (rune >= 65 && rune <= 90) {
        buffer.writeCharCode(rune);
      } else if (rune >= 97 && rune <= 122) {
        buffer.writeCharCode(rune - 32);
      } else {
        final mapped = _diacriticMap[rune];
        if (mapped == null) {
          return null; // Tiret, apostrophe, espace, chiffre, symbole => exclu (A8).
        }
        buffer.write(mapped);
      }
    }
    return buffer.toString();
  }

  /// Verifie que [normalizedWord] n'utilise aucune lettre plus de fois qu'elle
  /// n'apparait dans [availableLetters].
  static bool canFormWord(
    String normalizedWord,
    List<String> availableLetters,
  ) {
    if (normalizedWord.isEmpty) return false;
    final counts = List<int>.filled(26, 0);
    for (final letter in availableLetters) {
      if (letter.length != 1) return false;
      final idx = letter.codeUnitAt(0) - 65;
      if (idx < 0 || idx >= 26) return false;
      counts[idx]++;
    }
    for (var i = 0; i < normalizedWord.length; i++) {
      final idx = normalizedWord.codeUnitAt(i) - 65;
      if (idx < 0 || idx >= 26) return false;
      counts[idx]--;
      if (counts[idx] < 0) return false;
    }
    return true;
  }

  /// Cle anagramme (lettres triees) pour detection d'ambiguite en departage.
  static String anagramSignature(String normalizedWord) {
    final chars = normalizedWord.split('')..sort();
    return chars.join();
  }
}
