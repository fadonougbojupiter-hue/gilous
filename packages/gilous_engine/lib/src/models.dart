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

class TiebreakState {
  const TiebreakState({
    required this.stage,
    required this.attemptNumber,
    required this.scrambledLetters,
    required this.startedAt,
    this.targetWord,
    this.suddenDeathSubmissions = const <String, Submission>{},
    this.winnerId,
  });

  final TiebreakStage stage;
  final int attemptNumber; // 1..3 pour scrambledWord
  final List<String> scrambledLetters;
  final DateTime startedAt;
  final String? targetWord; // Masque dans les snapshots clients tant que non resolu
  final Map<String, Submission> suddenDeathSubmissions;
  final String? winnerId;

  Map<String, dynamic> toJson({bool hideTarget = false}) => <String, dynamic>{
        'stage': stage.name,
        'attemptNumber': attemptNumber,
        'scrambledLetters': scrambledLetters,
        'startedAt': startedAt.toUtc().toIso8601String(),
        if (!hideTarget && targetWord != null) 'targetWord': targetWord,
        'suddenDeathSubmissions': suddenDeathSubmissions.map(
          (k, v) => MapEntry(k, v.toJson(maskWord: hideTarget && winnerId == null)),
        ),
        'winnerId': winnerId,
      };

  factory TiebreakState.fromJson(Map<String, dynamic> json) => TiebreakState(
        stage: TiebreakStage.values.byName(json['stage'] as String),
        attemptNumber: (json['attemptNumber'] as num).toInt(),
        scrambledLetters: List<String>.from(json['scrambledLetters'] as List),
        startedAt: DateTime.parse(json['startedAt'] as String).toUtc(),
        targetWord: json['targetWord'] as String?,
        suddenDeathSubmissions: json['suddenDeathSubmissions'] == null
            ? const <String, Submission>{}
            : Map<String, Submission>.from(
                (json['suddenDeathSubmissions'] as Map).map(
                  (k, v) => MapEntry(
                    k as String,
                    Submission.fromJson(Map<String, dynamic>.from(v as Map)),
                  ),
                ),
              ),
        winnerId: json['winnerId'] as String?,
      );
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
