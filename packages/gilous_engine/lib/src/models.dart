import 'package:gilous_dict/gilous_dict.dart';

enum MatchMode {
  localPassAndPlay,
  internet,
  wifiLocal,
  bluetooth,
}

enum MatchStatus {
  waiting,
  playing,
  tiebreak,
  finished,
  forfeited,
}

enum RoundPhase {
  announcing,
  picking,
  searching,
  roundSummary,
}

enum LetterCategory {
  consonant,
  vowel,
}

enum LetterSource {
  manual,
  timeout,
}

enum TiebreakStage {
  scrambledWord,
  suddenDeath,
}

class Player {
  const Player({
    required this.id,
    required this.pseudo,
    this.avatarId = 1,
  });

  final String id;
  final String pseudo;
  final int avatarId;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'pseudo': pseudo,
        'avatarId': avatarId,
      };

  factory Player.fromJson(Map<String, dynamic> json) => Player(
        id: json['id'] as String,
        pseudo: json['pseudo'] as String,
        avatarId: (json['avatarId'] as num?)?.toInt() ?? 1,
      );
}

class LetterPick {
  const LetterPick({
    required this.roundNumber,
    required this.order,
    required this.announcerId,
    required this.category,
    required this.chooserId,
    required this.letter,
    required this.source,
    required this.penalty,
  });

  final int roundNumber;
  final int order; // 1..9
  final String announcerId;
  final LetterCategory category;
  final String chooserId;
  final String letter;
  final LetterSource source;
  final int penalty;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'roundNumber': roundNumber,
        'order': order,
        'announcerId': announcerId,
        'category': category.name,
        'chooserId': chooserId,
        'letter': letter,
        'source': source.name,
        'penalty': penalty,
      };

  factory LetterPick.fromJson(Map<String, dynamic> json) => LetterPick(
        roundNumber: (json['roundNumber'] as num).toInt(),
        order: (json['order'] as num).toInt(),
        announcerId: json['announcerId'] as String,
        category: LetterCategory.values.byName(json['category'] as String),
        chooserId: json['chooserId'] as String,
        letter: json['letter'] as String,
        source: LetterSource.values.byName(json['source'] as String),
        penalty: (json['penalty'] as num).toInt(),
      );
}

class Submission {
  const Submission({
    required this.roundNumber,
    required this.playerId,
    required this.rawWord,
    required this.normalizedWord,
    required this.valid,
    required this.points,
    required this.submittedAt,
  });

  final int roundNumber;
  final String playerId;
  final String rawWord;
  final String? normalizedWord;
  final bool valid;
  final int points;
  final DateTime submittedAt;

  Map<String, dynamic> toJson({bool maskWord = false}) => <String, dynamic>{
        'roundNumber': roundNumber,
        'playerId': playerId,
        'rawWord': maskWord ? '' : rawWord,
        'normalizedWord': maskWord ? null : normalizedWord,
        'valid': maskWord ? false : valid,
        'points': maskWord ? 0 : points,
        'submittedAt': submittedAt.toUtc().toIso8601String(),
        'masked': maskWord,
      };

  factory Submission.fromJson(Map<String, dynamic> json) => Submission(
        roundNumber: (json['roundNumber'] as num).toInt(),
        playerId: json['playerId'] as String,
        rawWord: json['rawWord'] as String? ?? '',
        normalizedWord: json['normalizedWord'] as String?,
        valid: json['valid'] as bool? ?? false,
        points: (json['points'] as num?)?.toInt() ?? 0,
        submittedAt: DateTime.parse(json['submittedAt'] as String).toUtc(),
      );
}

class RoundState {
  const RoundState({
    required this.roundNumber,
    required this.starterPlayerId,
    required this.phase,
    required this.phaseStartedAt,
    required this.picks,
    required this.penaltiesByPlayer,
    required this.submissionsByPlayer,
    this.currentAnnouncerId,
    this.currentChooserId,
    this.currentCategory,
    this.bestWords = const <BestWord>[],
  });

  final int roundNumber;
  final String starterPlayerId;
  final RoundPhase phase;
  final DateTime phaseStartedAt;
  final List<LetterPick> picks;
  final Map<String, int> penaltiesByPlayer;
  final Map<String, Submission> submissionsByPlayer;
  final String? currentAnnouncerId;
  final String? currentChooserId;
  final LetterCategory? currentCategory;
  final List<BestWord> bestWords;

  List<String> get letters =>
      picks.map((p) => p.letter).toList(growable: false);

  int scoreForPlayer(String playerId) {
    final wordPts = submissionsByPlayer[playerId]?.points ?? 0;
    final penaltyPts = penaltiesByPlayer[playerId] ?? 0;
    return wordPts + penaltyPts;
  }

  Map<String, dynamic> toJson({String? viewerPlayerId}) {
    final maskOpponentWord =
        phase == RoundPhase.searching && viewerPlayerId != null;
    return <String, dynamic>{
      'roundNumber': roundNumber,
      'starterPlayerId': starterPlayerId,
      'phase': phase.name,
      'phaseStartedAt': phaseStartedAt.toUtc().toIso8601String(),
      'picks': picks.map((p) => p.toJson()).toList(),
      'penaltiesByPlayer': penaltiesByPlayer,
      'submissionsByPlayer': submissionsByPlayer.map(
        (pid, sub) => MapEntry(
          pid,
          sub.toJson(maskWord: maskOpponentWord && pid != viewerPlayerId),
        ),
      ),
      'currentAnnouncerId': currentAnnouncerId,
      'currentChooserId': currentChooserId,
      'currentCategory': currentCategory?.name,
      'bestWords': bestWords.map((w) => w.toJson()).toList(),
    };
  }

  factory RoundState.fromJson(Map<String, dynamic> json) => RoundState(
        roundNumber: (json['roundNumber'] as num).toInt(),
        starterPlayerId: json['starterPlayerId'] as String,
        phase: RoundPhase.values.byName(json['phase'] as String),
        phaseStartedAt:
            DateTime.parse(json['phaseStartedAt'] as String).toUtc(),
        picks: (json['picks'] as List<dynamic>)
            .map((e) => LetterPick.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        penaltiesByPlayer: Map<String, int>.from(
          (json['penaltiesByPlayer'] as Map).map(
            (k, v) => MapEntry(k as String, (v as num).toInt()),
          ),
        ),
        submissionsByPlayer: Map<String, Submission>.from(
          (json['submissionsByPlayer'] as Map).map(
            (k, v) => MapEntry(
              k as String,
              Submission.fromJson(Map<String, dynamic>.from(v as Map)),
            ),
          ),
        ),
        currentAnnouncerId: json['currentAnnouncerId'] as String?,
        currentChooserId: json['currentChooserId'] as String?,
        currentCategory: json['currentCategory'] == null
            ? null
            : LetterCategory.values.byName(json['currentCategory'] as String),
        bestWords: (json['bestWords'] as List<dynamic>?)
                ?.map((e) => BestWord.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList() ??
            const <BestWord>[],
      );
}

enum TiebreakOutcome {
  winner,
  interruptedDisconnect,
  interruptedInactivity,
}

/// Une tentative soumise pendant une épreuve de départage v2 (§2 bis) :
/// vérifiée aussitôt par l'arbitre, sans pénalité si invalide.
class TiebreakAttempt {
  const TiebreakAttempt({
    required this.playerId,
    required this.rawWord,
    this.normalizedWord,
    required this.valid,
    required this.submittedAt,
  });

  final String playerId;
  final String rawWord;
  final String? normalizedWord;
  final bool valid;
  final DateTime submittedAt;

  TiebreakAttempt masked() => TiebreakAttempt(
        playerId: playerId,
        rawWord: '',
        normalizedWord: null,
        valid: false,
        submittedAt: submittedAt,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'playerId': playerId,
        'rawWord': rawWord,
        'normalizedWord': normalizedWord,
        'valid': valid,
        'submittedAt': submittedAt.toUtc().toIso8601String(),
      };

  factory TiebreakAttempt.fromJson(Map<String, dynamic> json) =>
      TiebreakAttempt(
        playerId: json['playerId'] as String,
        rawWord: (json['rawWord'] as String?) ?? '',
        normalizedWord: json['normalizedWord'] as String?,
        valid: (json['valid'] as bool?) ?? false,
        submittedAt: DateTime.parse(json['submittedAt'] as String).toUtc(),
      );
}

/// Une épreuve de départage v2 (§2) : 9 lettres, 3 minutes, tentatives
/// vérifiées une à une, premier mot valide gagnant. L'historique de chaque
/// épreuve (tirage, tentatives, gagnant, instant) est conservé (§2 bis).
class TiebreakTrial {
  const TiebreakTrial({
    required this.number,
    required this.letters,
    required this.startedAt,
    this.endedAt,
    this.winnerId,
    this.attempts = const <TiebreakAttempt>[],
  });

  final int number;
  final List<String> letters;
  final DateTime startedAt;
  final DateTime? endedAt;
  final String? winnerId;
  final List<TiebreakAttempt> attempts;

  TiebreakTrial copyWith({
    DateTime? endedAt,
    String? winnerId,
    List<TiebreakAttempt>? attempts,
  }) =>
      TiebreakTrial(
        number: number,
        letters: letters,
        startedAt: startedAt,
        endedAt: endedAt ?? this.endedAt,
        winnerId: winnerId ?? this.winnerId,
        attempts: attempts ?? this.attempts,
      );

  Map<String, dynamic> toJson({bool maskAttempts = false}) =>
      <String, dynamic>{
        'number': number,
        'letters': letters,
        'startedAt': startedAt.toUtc().toIso8601String(),
        'endedAt': endedAt?.toUtc().toIso8601String(),
        'winnerId': winnerId,
        'attempts': attempts
            .map((a) => (maskAttempts ? a.masked() : a).toJson())
            .toList(),
      };

  factory TiebreakTrial.fromJson(Map<String, dynamic> json) => TiebreakTrial(
        number: (json['number'] as num).toInt(),
        letters: List<String>.from(json['letters'] as List),
        startedAt: DateTime.parse(json['startedAt'] as String).toUtc(),
        endedAt: json['endedAt'] == null
            ? null
            : DateTime.parse(json['endedAt'] as String).toUtc(),
        winnerId: json['winnerId'] as String?,
        attempts: json['attempts'] == null
            ? const <TiebreakAttempt>[]
            : (json['attempts'] as List)
                .map((e) =>
                    TiebreakAttempt.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList(),
      );
}

/// État du départage v2 : épreuves enchaînées de 3 minutes jusqu'à un
/// gagnant, sans match nul (§2). En cas d'interruption (déconnexion des
/// deux joueurs ou inactivité), [outcome] le précise et aucun gagnant
/// n'est désigné (§2 bis).
class TiebreakState {
  const TiebreakState({
    this.trials = const <TiebreakTrial>[],
    this.winnerId,
    this.outcome,
  });

  final List<TiebreakTrial> trials;
  final String? winnerId;
  final TiebreakOutcome? outcome;

  TiebreakTrial? get currentTrial => trials.isEmpty ? null : trials.last;
  bool get isResolved => outcome != null || winnerId != null;

  // --- Compatibilité transitoire avec l'ancien modèle (migrée en Phase 13 app) ---
  TiebreakStage get stage => TiebreakStage.suddenDeath;
  int get attemptNumber => currentTrial?.number ?? trials.length;
  List<String> get scrambledLetters =>
      currentTrial?.letters ?? const <String>[];
  DateTime? get startedAt => currentTrial?.startedAt;
  String? get targetWord => null;
  Map<String, Submission> get suddenDeathSubmissions {
    final trial = currentTrial;
    if (trial == null) return const <String, Submission>{};
    final result = <String, Submission>{};
    for (final a in trial.attempts) {
      result[a.playerId] = Submission(
        roundNumber: 0,
        playerId: a.playerId,
        rawWord: a.rawWord,
        normalizedWord: a.normalizedWord,
        valid: a.valid,
        points: 0,
        submittedAt: a.submittedAt,
      );
    }
    return result;
  }

  Map<String, dynamic> toJson({bool hideTarget = false}) {
    final lastIndex = trials.length - 1;
    return <String, dynamic>{
      'v': 2,
      'winnerId': winnerId,
      'outcome': outcome?.name,
      'trials': <Map<String, dynamic>>[
        for (var i = 0; i < trials.length; i++)
          trials[i].toJson(
            maskAttempts: hideTarget && i == lastIndex && !isResolved,
          ),
      ],
    };
  }

  factory TiebreakState.fromJson(Map<String, dynamic> json) {
    // Migration douce depuis l'ancien format v1 (mot mélangé / mort subite).
    if (json['stage'] != null && json['v'] == null) {
      final attempts = <TiebreakAttempt>[];
      final subs = json['suddenDeathSubmissions'] as Map?;
      if (subs != null) {
        for (final e in subs.values) {
          final m = Map<String, dynamic>.from(e as Map);
          attempts.add(TiebreakAttempt(
            playerId: m['playerId'] as String,
            rawWord: (m['rawWord'] as String?) ?? '',
            normalizedWord: m['normalizedWord'] as String?,
            valid: (m['valid'] as bool?) ?? false,
            submittedAt: m['submittedAt'] == null
                ? DateTime.fromMicrosecondsSinceEpoch(0, isUtc: true)
                : DateTime.parse(m['submittedAt'] as String).toUtc(),
          ));
        }
      }
      final legacyWinner = json['winnerId'] as String?;
      return TiebreakState(
        trials: <TiebreakTrial>[
          TiebreakTrial(
            number: (json['attemptNumber'] as num?)?.toInt() ?? 1,
            letters:
                List<String>.from((json['scrambledLetters'] as List?) ?? const []),
            startedAt: json['startedAt'] == null
                ? DateTime.fromMicrosecondsSinceEpoch(0, isUtc: true)
                : DateTime.parse(json['startedAt'] as String).toUtc(),
            winnerId: legacyWinner,
            attempts: attempts,
          ),
        ],
        winnerId: legacyWinner,
        outcome: legacyWinner != null ? TiebreakOutcome.winner : null,
      );
    }
    return TiebreakState(
      trials: json['trials'] == null
          ? const <TiebreakTrial>[]
          : (json['trials'] as List)
              .map((e) =>
                  TiebreakTrial.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList(),
      winnerId: json['winnerId'] as String?,
      outcome: json['outcome'] == null
          ? null
          : TiebreakOutcome.values.byName(json['outcome'] as String),
    );
  }
}

class MatchSnapshot {
  const MatchSnapshot({
    required this.matchId,
    required this.mode,
    required this.totalRounds,
    required this.status,
    required this.seed,
    required this.createdAt,
    required this.rulesVersion,
    required this.players,
    required this.firstPlayerId,
    required this.completedRounds,
    required this.totalScores,
    required this.missedRoundsByPlayer,
    this.currentRound,
    this.tiebreak,
    this.winnerId,
    this.isDraw = false,
  });

  final String matchId;
  final MatchMode mode;
  final int totalRounds;
  final MatchStatus status;
  final int seed;
  final DateTime createdAt;
  final String rulesVersion;
  final List<Player> players;
  final String? firstPlayerId;
  final List<RoundState> completedRounds;
  final RoundState? currentRound;
  final Map<String, int> totalScores;
  final Map<String, int> missedRoundsByPlayer;
  final TiebreakState? tiebreak;
  final String? winnerId;
  final bool isDraw;

  Map<String, dynamic> toJson({String? viewerPlayerId}) => <String, dynamic>{
        'matchId': matchId,
        'mode': mode.name,
        'totalRounds': totalRounds,
        'status': status.name,
        'seed': seed,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'rulesVersion': rulesVersion,
        'players': players.map((p) => p.toJson()).toList(),
        'firstPlayerId': firstPlayerId,
        'completedRounds':
            completedRounds.map((r) => r.toJson(viewerPlayerId: viewerPlayerId)).toList(),
        'currentRound': currentRound?.toJson(viewerPlayerId: viewerPlayerId),
        'totalScores': totalScores,
        'missedRoundsByPlayer': missedRoundsByPlayer,
        'tiebreak': tiebreak?.toJson(hideTarget: viewerPlayerId != null && status == MatchStatus.tiebreak),
        'winnerId': winnerId,
        'isDraw': isDraw,
      };

  factory MatchSnapshot.fromJson(Map<String, dynamic> json) => MatchSnapshot(
        matchId: json['matchId'] as String,
        mode: MatchMode.values.byName(json['mode'] as String),
        totalRounds: (json['totalRounds'] as num).toInt(),
        status: MatchStatus.values.byName(json['status'] as String),
        seed: (json['seed'] as num).toInt(),
        createdAt: DateTime.parse(json['createdAt'] as String).toUtc(),
        rulesVersion: json['rulesVersion'] as String,
        players: (json['players'] as List<dynamic>)
            .map((e) => Player.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        firstPlayerId: json['firstPlayerId'] as String?,
        completedRounds: (json['completedRounds'] as List<dynamic>)
            .map((e) => RoundState.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        currentRound: json['currentRound'] == null
            ? null
            : RoundState.fromJson(
                Map<String, dynamic>.from(json['currentRound'] as Map),
              ),
        totalScores: Map<String, int>.from(
          (json['totalScores'] as Map).map(
            (k, v) => MapEntry(k as String, (v as num).toInt()),
          ),
        ),
        missedRoundsByPlayer: Map<String, int>.from(
          (json['missedRoundsByPlayer'] as Map).map(
            (k, v) => MapEntry(k as String, (v as num).toInt()),
          ),
        ),
        tiebreak: json['tiebreak'] == null
            ? null
            : TiebreakState.fromJson(
                Map<String, dynamic>.from(json['tiebreak'] as Map),
              ),
        winnerId: json['winnerId'] as String?,
        isDraw: json['isDraw'] as bool? ?? false,
      );
}
