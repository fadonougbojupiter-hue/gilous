/// Configuration centralisee des regles (Section 2 & Annexe A).
/// Aucune valeur de regle ne doit etre ecrite en dur ailleurs.
class RulesConfig {
  const RulesConfig({
    required this.rulesVersion,
    required this.lettersPerRound,
    required this.letterPickDuration,
    required this.wrongCategoryPenalty,
    required this.timeoutPenalty,
    required this.searchDuration,
    required this.letterRevealDuration,
    required this.pointsPerLetter,
    required this.nineLetterWordPoints,
    required this.allowedRoundCounts,
    required this.tiebreakTrialDuration,
    required this.tiebreakFinalTrialDuration,
    required this.tiebreakMaxTrials,
    required this.tiebreakMinValidWords,
    required this.tiebreakDrawMinWordLength,
    required this.tiebreakAttemptInterval,
    required this.tiebreakMaxInactiveTrials,
    required this.reconnectGracePeriod,
    required this.maxMissedRoundsForForfeit,
  });

  /// Valeurs provisoires de l'Annexe A (en attente d'arbitrage proprietaire).
  /// Departage v2.0 (CdC §2 et §2 bis) : epreuves de 3 minutes enchainees.
  const RulesConfig.provisional()
      : rulesVersion = 'v2.0-provisional',
        lettersPerRound = 9,
        letterPickDuration = const Duration(seconds: 15),
        wrongCategoryPenalty = -1,
        timeoutPenalty = -1,
        searchDuration = const Duration(minutes: 3),
        letterRevealDuration = const Duration(seconds: 5),
        pointsPerLetter = 1,
        nineLetterWordPoints = 18,
        allowedRoundCounts = const <int>[1, 3, 5, 7],
        tiebreakTrialDuration = const Duration(minutes: 3),
        tiebreakFinalTrialDuration = const Duration(seconds: 30),
        tiebreakMaxTrials = 3,
        tiebreakMinValidWords = 5,
        tiebreakDrawMinWordLength = 3,
        tiebreakAttemptInterval = const Duration(seconds: 1),
        tiebreakMaxInactiveTrials = 3,
        reconnectGracePeriod = const Duration(seconds: 60),
        maxMissedRoundsForForfeit = 2;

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
  final Duration letterPickDuration; // A3: 15 s
  final int wrongCategoryPenalty; // A2: -1 point
  final int timeoutPenalty; // delai expire: -1 point
  final Duration searchDuration; // Section 2: 3 min
  final Duration letterRevealDuration; // Transition 5 s: lettres en grand avant le chrono
  final int pointsPerLetter; // Section 2: 1 pt/lettre
  final int nineLetterWordPoints; // A1: 18 pts pour 9 lettres
  final List<int> allowedRoundCounts; // A4: 1, 3, 5, 7
  final Duration reconnectGracePeriod; // A9: 60 s
  final int maxMissedRoundsForForfeit; // A9: 2 manches
  // Departage v2.0 (CdC §2, §2 bis, A13) :
  final Duration tiebreakTrialDuration; // §2 : epreuve de 3 minutes
  final Duration tiebreakFinalTrialDuration; // epreuve 3: 30 s
  final int tiebreakMaxTrials; // 3 epreuves maximum
  final int tiebreakMinValidWords; // A13 : garde-fou du tirage (>= 5 mots)
  final int tiebreakDrawMinWordLength; // A13 : mots valides de 3 lettres ou plus
  final Duration tiebreakAttemptInterval; // A13 : cadence 1 tentative/s/joueur
  final int tiebreakMaxInactiveTrials; // A13 : 3 epreuves sans interaction

  static bool isAsciiLetter(String ch) {
    if (ch.length != 1) return false;
    final code = ch.codeUnitAt(0);
    return code >= 65 && code <= 90;
  }

  static bool isVowel(String letter) => vowels.contains(letter.toUpperCase());

  static bool isConsonant(String letter) =>
      consonants.contains(letter.toUpperCase());
}
