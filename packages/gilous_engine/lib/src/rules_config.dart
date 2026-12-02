/// Configuration centralisee des regles (Section 2 & Annexe A).
/// Aucune valeur de regle ne doit etre ecrite en dur ailleurs.
class RulesConfig {
  const RulesConfig({
    required this.rulesVersion,
    required this.lettersPerRound,
    required this.letterPickDuration,
    required this.wrongCategoryPenalty,
    required this.searchDuration,
    required this.pointsPerLetter,
    required this.nineLetterWordPoints,
    required this.allowedRoundCounts,
    required this.tiebreakDuration,
    required this.maxTiebreakScrambledWords,
    required this.suddenDeathDuration,
    required this.tiebreakWordMinLength,
    required this.tiebreakWordMaxLength,
    required this.reconnectGracePeriod,
    required this.maxMissedRoundsForForfeit,
    required this.suddenDeathVowelCount,
  });

  /// Valeurs provisoires de l'Annexe A (en attente d'arbitrage proprietaire).
  const RulesConfig.provisional()
      : rulesVersion = 'v1.1-provisional',
        lettersPerRound = 9,
        letterPickDuration = const Duration(seconds: 20),
        wrongCategoryPenalty = -3,
        searchDuration = const Duration(minutes: 3),
        pointsPerLetter = 1,
        nineLetterWordPoints = 18,
        allowedRoundCounts = const <int>[1, 3, 5, 7],
        tiebreakDuration = const Duration(seconds: 30),
        maxTiebreakScrambledWords = 3,
        suddenDeathDuration = const Duration(seconds: 60),
        tiebreakWordMinLength = 6,
        tiebreakWordMaxLength = 9,
        reconnectGracePeriod = const Duration(seconds: 60),
        maxMissedRoundsForForfeit = 2,
        suddenDeathVowelCount = 4;

  static const Set<String> vowels = <String>{'A', 'E', 'I', 'O', 'U', 'Y'};
  static const List<String> vowelList = <String>['A', 'E', 'I', 'O', 'U', 'Y'];
  static const List<String> consonantList = <String>[
    'B', 'C', 'D', 'F', 'G', 'H', 'J', 'K', 'L', 'M',
    'N', 'P', 'Q', 'R', 'S', 'T', 'V', 'W', 'X', 'Z',
  ];
  static const Set<String> consonants = <String>{
    'B', 'C', 'D', 'F', 'G', 'H', 'J', 'K', 'L', 'M',
    'N', 'P', 'Q', 'R', 'S', 'T', 'V', 'W', 'X', 'Z',
  };

  final String rulesVersion;
  final int lettersPerRound;
  final Duration letterPickDuration; // A3: 20 s
  final int wrongCategoryPenalty; // A2: -3 points
  final Duration searchDuration; // Section 2: 3 min
  final int pointsPerLetter; // Section 2: 1 pt/lettre
  final int nineLetterWordPoints; // A1: 18 pts pour 9 lettres
  final List<int> allowedRoundCounts; // A4: 1, 3, 5, 7
  final Duration tiebreakDuration; // A6: 30 s
  final int maxTiebreakScrambledWords; // A6: 3 mots max
  final Duration suddenDeathDuration; // A6: 60 s
  final int tiebreakWordMinLength; // Section 9: 6
  final int tiebreakWordMaxLength; // Section 9: 9
  final Duration reconnectGracePeriod; // A9: 60 s
  final int maxMissedRoundsForForfeit; // A9: 2 manches
  final int suddenDeathVowelCount; // A6: equilibre 4 voyelles + 5 consonnes

  static bool isAsciiLetter(String ch) {
    if (ch.length != 1) return false;
    final code = ch.codeUnitAt(0);
    return code >= 65 && code <= 90;
  }

  static bool isVowel(String letter) => vowels.contains(letter.toUpperCase());

  static bool isConsonant(String letter) =>
      consonants.contains(letter.toUpperCase());
}
