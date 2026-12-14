// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $ProfileRowsTable extends ProfileRows
    with TableInfo<$ProfileRowsTable, ProfileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProfileRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _pseudoMeta = const VerificationMeta('pseudo');
  @override
  late final GeneratedColumn<String> pseudo = GeneratedColumn<String>(
      'pseudo', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('Joueur 1'));
  static const VerificationMeta _avatarIdMeta =
      const VerificationMeta('avatarId');
  @override
  late final GeneratedColumn<int> avatarId = GeneratedColumn<int>(
      'avatar_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _frameIdMeta =
      const VerificationMeta('frameId');
  @override
  late final GeneratedColumn<int> frameId = GeneratedColumn<int>(
      'frame_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _titleIdMeta =
      const VerificationMeta('titleId');
  @override
  late final GeneratedColumn<int> titleId = GeneratedColumn<int>(
      'title_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _themeIdMeta =
      const VerificationMeta('themeId');
  @override
  late final GeneratedColumn<int> themeId = GeneratedColumn<int>(
      'theme_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _xpMeta = const VerificationMeta('xp');
  @override
  late final GeneratedColumn<int> xp = GeneratedColumn<int>(
      'xp', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<int> level = GeneratedColumn<int>(
      'level', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _prMeta = const VerificationMeta('pr');
  @override
  late final GeneratedColumn<int> pr = GeneratedColumn<int>(
      'pr', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _rankMeta = const VerificationMeta('rank');
  @override
  late final GeneratedColumn<String> rank = GeneratedColumn<String>(
      'rank', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('Bronze'));
  static const VerificationMeta _currentWinStreakMeta =
      const VerificationMeta('currentWinStreak');
  @override
  late final GeneratedColumn<int> currentWinStreak = GeneratedColumn<int>(
      'current_win_streak', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _bestWinStreakMeta =
      const VerificationMeta('bestWinStreak');
  @override
  late final GeneratedColumn<int> bestWinStreak = GeneratedColumn<int>(
      'best_win_streak', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _matchesPlayedMeta =
      const VerificationMeta('matchesPlayed');
  @override
  late final GeneratedColumn<int> matchesPlayed = GeneratedColumn<int>(
      'matches_played', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _matchesWonMeta =
      const VerificationMeta('matchesWon');
  @override
  late final GeneratedColumn<int> matchesWon = GeneratedColumn<int>(
      'matches_won', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _matchesLostMeta =
      const VerificationMeta('matchesLost');
  @override
  late final GeneratedColumn<int> matchesLost = GeneratedColumn<int>(
      'matches_lost', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _bestScoreMeta =
      const VerificationMeta('bestScore');
  @override
  late final GeneratedColumn<int> bestScore = GeneratedColumn<int>(
      'best_score', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _bestWordLengthMeta =
      const VerificationMeta('bestWordLength');
  @override
  late final GeneratedColumn<int> bestWordLength = GeneratedColumn<int>(
      'best_word_length', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _totalWordsFoundMeta =
      const VerificationMeta('totalWordsFound');
  @override
  late final GeneratedColumn<int> totalWordsFound = GeneratedColumn<int>(
      'total_words_found', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _totalTiebreakVictoriesMeta =
      const VerificationMeta('totalTiebreakVictories');
  @override
  late final GeneratedColumn<int> totalTiebreakVictories = GeneratedColumn<int>(
      'total_tiebreak_victories', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _winRateMeta =
      const VerificationMeta('winRate');
  @override
  late final GeneratedColumn<double> winRate = GeneratedColumn<double>(
      'win_rate', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        pseudo,
        avatarId,
        frameId,
        titleId,
        themeId,
        xp,
        level,
        pr,
        rank,
        currentWinStreak,
        bestWinStreak,
        matchesPlayed,
        matchesWon,
        matchesLost,
        bestScore,
        bestWordLength,
        totalWordsFound,
        totalTiebreakVictories,
        winRate,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'profile_rows';
  @override
  VerificationContext validateIntegrity(Insertable<ProfileRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('pseudo')) {
      context.handle(_pseudoMeta,
          pseudo.isAcceptableOrUnknown(data['pseudo']!, _pseudoMeta));
    }
    if (data.containsKey('avatar_id')) {
      context.handle(_avatarIdMeta,
          avatarId.isAcceptableOrUnknown(data['avatar_id']!, _avatarIdMeta));
    }
    if (data.containsKey('frame_id')) {
      context.handle(_frameIdMeta,
          frameId.isAcceptableOrUnknown(data['frame_id']!, _frameIdMeta));
    }
    if (data.containsKey('title_id')) {
      context.handle(_titleIdMeta,
          titleId.isAcceptableOrUnknown(data['title_id']!, _titleIdMeta));
    }
    if (data.containsKey('theme_id')) {
      context.handle(_themeIdMeta,
          themeId.isAcceptableOrUnknown(data['theme_id']!, _themeIdMeta));
    }
    if (data.containsKey('xp')) {
      context.handle(_xpMeta, xp.isAcceptableOrUnknown(data['xp']!, _xpMeta));
    }
    if (data.containsKey('level')) {
      context.handle(
          _levelMeta, level.isAcceptableOrUnknown(data['level']!, _levelMeta));
    }
    if (data.containsKey('pr')) {
      context.handle(_prMeta, pr.isAcceptableOrUnknown(data['pr']!, _prMeta));
    }
    if (data.containsKey('rank')) {
      context.handle(
          _rankMeta, rank.isAcceptableOrUnknown(data['rank']!, _rankMeta));
    }
    if (data.containsKey('current_win_streak')) {
      context.handle(
          _currentWinStreakMeta,
          currentWinStreak.isAcceptableOrUnknown(
              data['current_win_streak']!, _currentWinStreakMeta));
    }
    if (data.containsKey('best_win_streak')) {
      context.handle(
          _bestWinStreakMeta,
          bestWinStreak.isAcceptableOrUnknown(
              data['best_win_streak']!, _bestWinStreakMeta));
    }
    if (data.containsKey('matches_played')) {
      context.handle(
          _matchesPlayedMeta,
          matchesPlayed.isAcceptableOrUnknown(
              data['matches_played']!, _matchesPlayedMeta));
    }
    if (data.containsKey('matches_won')) {
      context.handle(
          _matchesWonMeta,
          matchesWon.isAcceptableOrUnknown(
              data['matches_won']!, _matchesWonMeta));
    }
    if (data.containsKey('matches_lost')) {
      context.handle(
          _matchesLostMeta,
          matchesLost.isAcceptableOrUnknown(
              data['matches_lost']!, _matchesLostMeta));
    }
    if (data.containsKey('best_score')) {
      context.handle(_bestScoreMeta,
          bestScore.isAcceptableOrUnknown(data['best_score']!, _bestScoreMeta));
    }
    if (data.containsKey('best_word_length')) {
      context.handle(
          _bestWordLengthMeta,
          bestWordLength.isAcceptableOrUnknown(
              data['best_word_length']!, _bestWordLengthMeta));
    }
    if (data.containsKey('total_words_found')) {
      context.handle(
          _totalWordsFoundMeta,
          totalWordsFound.isAcceptableOrUnknown(
              data['total_words_found']!, _totalWordsFoundMeta));
    }
    if (data.containsKey('total_tiebreak_victories')) {
      context.handle(
          _totalTiebreakVictoriesMeta,
          totalTiebreakVictories.isAcceptableOrUnknown(
              data['total_tiebreak_victories']!, _totalTiebreakVictoriesMeta));
    }
    if (data.containsKey('win_rate')) {
      context.handle(_winRateMeta,
          winRate.isAcceptableOrUnknown(data['win_rate']!, _winRateMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProfileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProfileRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      pseudo: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}pseudo'])!,
      avatarId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}avatar_id'])!,
      frameId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}frame_id'])!,
      titleId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}title_id'])!,
      themeId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}theme_id'])!,
      xp: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}xp'])!,
      level: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}level'])!,
      pr: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}pr'])!,
      rank: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}rank'])!,
      currentWinStreak: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}current_win_streak'])!,
      bestWinStreak: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}best_win_streak'])!,
      matchesPlayed: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}matches_played'])!,
      matchesWon: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}matches_won'])!,
      matchesLost: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}matches_lost'])!,
      bestScore: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}best_score'])!,
      bestWordLength: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}best_word_length'])!,
      totalWordsFound: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}total_words_found'])!,
      totalTiebreakVictories: attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}total_tiebreak_victories'])!,
      winRate: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}win_rate'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $ProfileRowsTable createAlias(String alias) {
    return $ProfileRowsTable(attachedDatabase, alias);
  }
}

class ProfileRow extends DataClass implements Insertable<ProfileRow> {
  final int id;
  final String pseudo;
  final int avatarId;
  final int frameId;
  final int titleId;
  final int themeId;
  final int xp;
  final int level;
  final int pr;
  final String rank;
  final int currentWinStreak;
  final int bestWinStreak;
  final int matchesPlayed;
  final int matchesWon;
  final int matchesLost;
  final int bestScore;
  final int bestWordLength;
  final int totalWordsFound;
  final int totalTiebreakVictories;
  final double winRate;
  final DateTime createdAt;
  final DateTime updatedAt;
  const ProfileRow(
      {required this.id,
      required this.pseudo,
      required this.avatarId,
      required this.frameId,
      required this.titleId,
      required this.themeId,
      required this.xp,
      required this.level,
      required this.pr,
      required this.rank,
      required this.currentWinStreak,
      required this.bestWinStreak,
      required this.matchesPlayed,
      required this.matchesWon,
      required this.matchesLost,
      required this.bestScore,
      required this.bestWordLength,
      required this.totalWordsFound,
      required this.totalTiebreakVictories,
      required this.winRate,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['pseudo'] = Variable<String>(pseudo);
    map['avatar_id'] = Variable<int>(avatarId);
    map['frame_id'] = Variable<int>(frameId);
    map['title_id'] = Variable<int>(titleId);
    map['theme_id'] = Variable<int>(themeId);
    map['xp'] = Variable<int>(xp);
    map['level'] = Variable<int>(level);
    map['pr'] = Variable<int>(pr);
    map['rank'] = Variable<String>(rank);
    map['current_win_streak'] = Variable<int>(currentWinStreak);
    map['best_win_streak'] = Variable<int>(bestWinStreak);
    map['matches_played'] = Variable<int>(matchesPlayed);
    map['matches_won'] = Variable<int>(matchesWon);
    map['matches_lost'] = Variable<int>(matchesLost);
    map['best_score'] = Variable<int>(bestScore);
    map['best_word_length'] = Variable<int>(bestWordLength);
    map['total_words_found'] = Variable<int>(totalWordsFound);
    map['total_tiebreak_victories'] = Variable<int>(totalTiebreakVictories);
    map['win_rate'] = Variable<double>(winRate);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ProfileRowsCompanion toCompanion(bool nullToAbsent) {
    return ProfileRowsCompanion(
      id: Value(id),
      pseudo: Value(pseudo),
      avatarId: Value(avatarId),
      frameId: Value(frameId),
      titleId: Value(titleId),
      themeId: Value(themeId),
      xp: Value(xp),
      level: Value(level),
      pr: Value(pr),
      rank: Value(rank),
      currentWinStreak: Value(currentWinStreak),
      bestWinStreak: Value(bestWinStreak),
      matchesPlayed: Value(matchesPlayed),
      matchesWon: Value(matchesWon),
      matchesLost: Value(matchesLost),
      bestScore: Value(bestScore),
      bestWordLength: Value(bestWordLength),
      totalWordsFound: Value(totalWordsFound),
      totalTiebreakVictories: Value(totalTiebreakVictories),
      winRate: Value(winRate),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ProfileRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProfileRow(
      id: serializer.fromJson<int>(json['id']),
      pseudo: serializer.fromJson<String>(json['pseudo']),
      avatarId: serializer.fromJson<int>(json['avatarId']),
      frameId: serializer.fromJson<int>(json['frameId']),
      titleId: serializer.fromJson<int>(json['titleId']),
      themeId: serializer.fromJson<int>(json['themeId']),
      xp: serializer.fromJson<int>(json['xp']),
      level: serializer.fromJson<int>(json['level']),
      pr: serializer.fromJson<int>(json['pr']),
      rank: serializer.fromJson<String>(json['rank']),
      currentWinStreak: serializer.fromJson<int>(json['currentWinStreak']),
      bestWinStreak: serializer.fromJson<int>(json['bestWinStreak']),
      matchesPlayed: serializer.fromJson<int>(json['matchesPlayed']),
      matchesWon: serializer.fromJson<int>(json['matchesWon']),
      matchesLost: serializer.fromJson<int>(json['matchesLost']),
      bestScore: serializer.fromJson<int>(json['bestScore']),
      bestWordLength: serializer.fromJson<int>(json['bestWordLength']),
      totalWordsFound: serializer.fromJson<int>(json['totalWordsFound']),
      totalTiebreakVictories:
          serializer.fromJson<int>(json['totalTiebreakVictories']),
      winRate: serializer.fromJson<double>(json['winRate']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'pseudo': serializer.toJson<String>(pseudo),
      'avatarId': serializer.toJson<int>(avatarId),
      'frameId': serializer.toJson<int>(frameId),
      'titleId': serializer.toJson<int>(titleId),
      'themeId': serializer.toJson<int>(themeId),
      'xp': serializer.toJson<int>(xp),
      'level': serializer.toJson<int>(level),
      'pr': serializer.toJson<int>(pr),
      'rank': serializer.toJson<String>(rank),
      'currentWinStreak': serializer.toJson<int>(currentWinStreak),
      'bestWinStreak': serializer.toJson<int>(bestWinStreak),
      'matchesPlayed': serializer.toJson<int>(matchesPlayed),
      'matchesWon': serializer.toJson<int>(matchesWon),
      'matchesLost': serializer.toJson<int>(matchesLost),
      'bestScore': serializer.toJson<int>(bestScore),
      'bestWordLength': serializer.toJson<int>(bestWordLength),
      'totalWordsFound': serializer.toJson<int>(totalWordsFound),
      'totalTiebreakVictories': serializer.toJson<int>(totalTiebreakVictories),
      'winRate': serializer.toJson<double>(winRate),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ProfileRow copyWith(
          {int? id,
          String? pseudo,
          int? avatarId,
          int? frameId,
          int? titleId,
          int? themeId,
          int? xp,
          int? level,
          int? pr,
          String? rank,
          int? currentWinStreak,
          int? bestWinStreak,
          int? matchesPlayed,
          int? matchesWon,
          int? matchesLost,
          int? bestScore,
          int? bestWordLength,
          int? totalWordsFound,
          int? totalTiebreakVictories,
          double? winRate,
          DateTime? createdAt,
          DateTime? updatedAt}) =>
      ProfileRow(
        id: id ?? this.id,
        pseudo: pseudo ?? this.pseudo,
        avatarId: avatarId ?? this.avatarId,
        frameId: frameId ?? this.frameId,
        titleId: titleId ?? this.titleId,
        themeId: themeId ?? this.themeId,
        xp: xp ?? this.xp,
        level: level ?? this.level,
        pr: pr ?? this.pr,
        rank: rank ?? this.rank,
        currentWinStreak: currentWinStreak ?? this.currentWinStreak,
        bestWinStreak: bestWinStreak ?? this.bestWinStreak,
        matchesPlayed: matchesPlayed ?? this.matchesPlayed,
        matchesWon: matchesWon ?? this.matchesWon,
        matchesLost: matchesLost ?? this.matchesLost,
        bestScore: bestScore ?? this.bestScore,
        bestWordLength: bestWordLength ?? this.bestWordLength,
        totalWordsFound: totalWordsFound ?? this.totalWordsFound,
        totalTiebreakVictories:
            totalTiebreakVictories ?? this.totalTiebreakVictories,
        winRate: winRate ?? this.winRate,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  ProfileRow copyWithCompanion(ProfileRowsCompanion data) {
    return ProfileRow(
      id: data.id.present ? data.id.value : this.id,
      pseudo: data.pseudo.present ? data.pseudo.value : this.pseudo,
      avatarId: data.avatarId.present ? data.avatarId.value : this.avatarId,
      frameId: data.frameId.present ? data.frameId.value : this.frameId,
      titleId: data.titleId.present ? data.titleId.value : this.titleId,
      themeId: data.themeId.present ? data.themeId.value : this.themeId,
      xp: data.xp.present ? data.xp.value : this.xp,
      level: data.level.present ? data.level.value : this.level,
      pr: data.pr.present ? data.pr.value : this.pr,
      rank: data.rank.present ? data.rank.value : this.rank,
      currentWinStreak: data.currentWinStreak.present
          ? data.currentWinStreak.value
          : this.currentWinStreak,
      bestWinStreak: data.bestWinStreak.present
          ? data.bestWinStreak.value
          : this.bestWinStreak,
      matchesPlayed: data.matchesPlayed.present
          ? data.matchesPlayed.value
          : this.matchesPlayed,
      matchesWon:
          data.matchesWon.present ? data.matchesWon.value : this.matchesWon,
      matchesLost:
          data.matchesLost.present ? data.matchesLost.value : this.matchesLost,
      bestScore: data.bestScore.present ? data.bestScore.value : this.bestScore,
      bestWordLength: data.bestWordLength.present
          ? data.bestWordLength.value
          : this.bestWordLength,
      totalWordsFound: data.totalWordsFound.present
          ? data.totalWordsFound.value
          : this.totalWordsFound,
      totalTiebreakVictories: data.totalTiebreakVictories.present
          ? data.totalTiebreakVictories.value
          : this.totalTiebreakVictories,
      winRate: data.winRate.present ? data.winRate.value : this.winRate,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProfileRow(')
          ..write('id: $id, ')
          ..write('pseudo: $pseudo, ')
          ..write('avatarId: $avatarId, ')
          ..write('frameId: $frameId, ')
          ..write('titleId: $titleId, ')
          ..write('themeId: $themeId, ')
          ..write('xp: $xp, ')
          ..write('level: $level, ')
          ..write('pr: $pr, ')
          ..write('rank: $rank, ')
          ..write('currentWinStreak: $currentWinStreak, ')
          ..write('bestWinStreak: $bestWinStreak, ')
          ..write('matchesPlayed: $matchesPlayed, ')
          ..write('matchesWon: $matchesWon, ')
          ..write('matchesLost: $matchesLost, ')
          ..write('bestScore: $bestScore, ')
          ..write('bestWordLength: $bestWordLength, ')
          ..write('totalWordsFound: $totalWordsFound, ')
          ..write('totalTiebreakVictories: $totalTiebreakVictories, ')
          ..write('winRate: $winRate, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        pseudo,
        avatarId,
        frameId,
        titleId,
        themeId,
        xp,
        level,
        pr,
        rank,
        currentWinStreak,
        bestWinStreak,
        matchesPlayed,
        matchesWon,
        matchesLost,
        bestScore,
        bestWordLength,
        totalWordsFound,
        totalTiebreakVictories,
        winRate,
        createdAt,
        updatedAt
      ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProfileRow &&
          other.id == this.id &&
          other.pseudo == this.pseudo &&
          other.avatarId == this.avatarId &&
          other.frameId == this.frameId &&
          other.titleId == this.titleId &&
          other.themeId == this.themeId &&
          other.xp == this.xp &&
          other.level == this.level &&
          other.pr == this.pr &&
          other.rank == this.rank &&
          other.currentWinStreak == this.currentWinStreak &&
          other.bestWinStreak == this.bestWinStreak &&
          other.matchesPlayed == this.matchesPlayed &&
          other.matchesWon == this.matchesWon &&
          other.matchesLost == this.matchesLost &&
          other.bestScore == this.bestScore &&
          other.bestWordLength == this.bestWordLength &&
          other.totalWordsFound == this.totalWordsFound &&
          other.totalTiebreakVictories == this.totalTiebreakVictories &&
          other.winRate == this.winRate &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ProfileRowsCompanion extends UpdateCompanion<ProfileRow> {
  final Value<int> id;
  final Value<String> pseudo;
  final Value<int> avatarId;
  final Value<int> frameId;
  final Value<int> titleId;
  final Value<int> themeId;
  final Value<int> xp;
  final Value<int> level;
  final Value<int> pr;
  final Value<String> rank;
  final Value<int> currentWinStreak;
  final Value<int> bestWinStreak;
  final Value<int> matchesPlayed;
  final Value<int> matchesWon;
  final Value<int> matchesLost;
  final Value<int> bestScore;
  final Value<int> bestWordLength;
  final Value<int> totalWordsFound;
  final Value<int> totalTiebreakVictories;
  final Value<double> winRate;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const ProfileRowsCompanion({
    this.id = const Value.absent(),
    this.pseudo = const Value.absent(),
    this.avatarId = const Value.absent(),
    this.frameId = const Value.absent(),
    this.titleId = const Value.absent(),
    this.themeId = const Value.absent(),
    this.xp = const Value.absent(),
    this.level = const Value.absent(),
    this.pr = const Value.absent(),
    this.rank = const Value.absent(),
    this.currentWinStreak = const Value.absent(),
    this.bestWinStreak = const Value.absent(),
    this.matchesPlayed = const Value.absent(),
    this.matchesWon = const Value.absent(),
    this.matchesLost = const Value.absent(),
    this.bestScore = const Value.absent(),
    this.bestWordLength = const Value.absent(),
    this.totalWordsFound = const Value.absent(),
    this.totalTiebreakVictories = const Value.absent(),
    this.winRate = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  ProfileRowsCompanion.insert({
    this.id = const Value.absent(),
    this.pseudo = const Value.absent(),
    this.avatarId = const Value.absent(),
    this.frameId = const Value.absent(),
    this.titleId = const Value.absent(),
    this.themeId = const Value.absent(),
    this.xp = const Value.absent(),
    this.level = const Value.absent(),
    this.pr = const Value.absent(),
    this.rank = const Value.absent(),
    this.currentWinStreak = const Value.absent(),
    this.bestWinStreak = const Value.absent(),
    this.matchesPlayed = const Value.absent(),
    this.matchesWon = const Value.absent(),
    this.matchesLost = const Value.absent(),
    this.bestScore = const Value.absent(),
    this.bestWordLength = const Value.absent(),
    this.totalWordsFound = const Value.absent(),
    this.totalTiebreakVictories = const Value.absent(),
    this.winRate = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  static Insertable<ProfileRow> custom({
    Expression<int>? id,
    Expression<String>? pseudo,
    Expression<int>? avatarId,
    Expression<int>? frameId,
    Expression<int>? titleId,
    Expression<int>? themeId,
    Expression<int>? xp,
    Expression<int>? level,
    Expression<int>? pr,
    Expression<String>? rank,
    Expression<int>? currentWinStreak,
    Expression<int>? bestWinStreak,
    Expression<int>? matchesPlayed,
    Expression<int>? matchesWon,
    Expression<int>? matchesLost,
    Expression<int>? bestScore,
    Expression<int>? bestWordLength,
    Expression<int>? totalWordsFound,
    Expression<int>? totalTiebreakVictories,
    Expression<double>? winRate,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pseudo != null) 'pseudo': pseudo,
      if (avatarId != null) 'avatar_id': avatarId,
      if (frameId != null) 'frame_id': frameId,
      if (titleId != null) 'title_id': titleId,
      if (themeId != null) 'theme_id': themeId,
      if (xp != null) 'xp': xp,
      if (level != null) 'level': level,
      if (pr != null) 'pr': pr,
      if (rank != null) 'rank': rank,
      if (currentWinStreak != null) 'current_win_streak': currentWinStreak,
      if (bestWinStreak != null) 'best_win_streak': bestWinStreak,
      if (matchesPlayed != null) 'matches_played': matchesPlayed,
      if (matchesWon != null) 'matches_won': matchesWon,
      if (matchesLost != null) 'matches_lost': matchesLost,
      if (bestScore != null) 'best_score': bestScore,
      if (bestWordLength != null) 'best_word_length': bestWordLength,
      if (totalWordsFound != null) 'total_words_found': totalWordsFound,
      if (totalTiebreakVictories != null)
        'total_tiebreak_victories': totalTiebreakVictories,
      if (winRate != null) 'win_rate': winRate,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  ProfileRowsCompanion copyWith(
      {Value<int>? id,
      Value<String>? pseudo,
      Value<int>? avatarId,
      Value<int>? frameId,
      Value<int>? titleId,
      Value<int>? themeId,
      Value<int>? xp,
      Value<int>? level,
      Value<int>? pr,
      Value<String>? rank,
      Value<int>? currentWinStreak,
      Value<int>? bestWinStreak,
      Value<int>? matchesPlayed,
      Value<int>? matchesWon,
      Value<int>? matchesLost,
      Value<int>? bestScore,
      Value<int>? bestWordLength,
      Value<int>? totalWordsFound,
      Value<int>? totalTiebreakVictories,
      Value<double>? winRate,
      Value<DateTime>? createdAt,
      Value<DateTime>? updatedAt}) {
    return ProfileRowsCompanion(
      id: id ?? this.id,
      pseudo: pseudo ?? this.pseudo,
      avatarId: avatarId ?? this.avatarId,
      frameId: frameId ?? this.frameId,
      titleId: titleId ?? this.titleId,
      themeId: themeId ?? this.themeId,
      xp: xp ?? this.xp,
      level: level ?? this.level,
      pr: pr ?? this.pr,
      rank: rank ?? this.rank,
      currentWinStreak: currentWinStreak ?? this.currentWinStreak,
      bestWinStreak: bestWinStreak ?? this.bestWinStreak,
      matchesPlayed: matchesPlayed ?? this.matchesPlayed,
      matchesWon: matchesWon ?? this.matchesWon,
      matchesLost: matchesLost ?? this.matchesLost,
      bestScore: bestScore ?? this.bestScore,
      bestWordLength: bestWordLength ?? this.bestWordLength,
      totalWordsFound: totalWordsFound ?? this.totalWordsFound,
      totalTiebreakVictories:
          totalTiebreakVictories ?? this.totalTiebreakVictories,
      winRate: winRate ?? this.winRate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (pseudo.present) {
      map['pseudo'] = Variable<String>(pseudo.value);
    }
    if (avatarId.present) {
      map['avatar_id'] = Variable<int>(avatarId.value);
    }
    if (frameId.present) {
      map['frame_id'] = Variable<int>(frameId.value);
    }
    if (titleId.present) {
      map['title_id'] = Variable<int>(titleId.value);
    }
    if (themeId.present) {
      map['theme_id'] = Variable<int>(themeId.value);
    }
    if (xp.present) {
      map['xp'] = Variable<int>(xp.value);
    }
    if (level.present) {
      map['level'] = Variable<int>(level.value);
    }
    if (pr.present) {
      map['pr'] = Variable<int>(pr.value);
    }
    if (rank.present) {
      map['rank'] = Variable<String>(rank.value);
    }
    if (currentWinStreak.present) {
      map['current_win_streak'] = Variable<int>(currentWinStreak.value);
    }
    if (bestWinStreak.present) {
      map['best_win_streak'] = Variable<int>(bestWinStreak.value);
    }
    if (matchesPlayed.present) {
      map['matches_played'] = Variable<int>(matchesPlayed.value);
    }
    if (matchesWon.present) {
      map['matches_won'] = Variable<int>(matchesWon.value);
    }
    if (matchesLost.present) {
      map['matches_lost'] = Variable<int>(matchesLost.value);
    }
    if (bestScore.present) {
      map['best_score'] = Variable<int>(bestScore.value);
    }
    if (bestWordLength.present) {
      map['best_word_length'] = Variable<int>(bestWordLength.value);
    }
    if (totalWordsFound.present) {
      map['total_words_found'] = Variable<int>(totalWordsFound.value);
    }
    if (totalTiebreakVictories.present) {
      map['total_tiebreak_victories'] =
          Variable<int>(totalTiebreakVictories.value);
    }
    if (winRate.present) {
      map['win_rate'] = Variable<double>(winRate.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProfileRowsCompanion(')
          ..write('id: $id, ')
          ..write('pseudo: $pseudo, ')
          ..write('avatarId: $avatarId, ')
          ..write('frameId: $frameId, ')
          ..write('titleId: $titleId, ')
          ..write('themeId: $themeId, ')
          ..write('xp: $xp, ')
          ..write('level: $level, ')
          ..write('pr: $pr, ')
          ..write('rank: $rank, ')
          ..write('currentWinStreak: $currentWinStreak, ')
          ..write('bestWinStreak: $bestWinStreak, ')
          ..write('matchesPlayed: $matchesPlayed, ')
          ..write('matchesWon: $matchesWon, ')
          ..write('matchesLost: $matchesLost, ')
          ..write('bestScore: $bestScore, ')
          ..write('bestWordLength: $bestWordLength, ')
          ..write('totalWordsFound: $totalWordsFound, ')
          ..write('totalTiebreakVictories: $totalTiebreakVictories, ')
          ..write('winRate: $winRate, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $StatRowsTable extends StatRows with TableInfo<$StatRowsTable, StatRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StatRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
      'key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _matchesMeta =
      const VerificationMeta('matches');
  @override
  late final GeneratedColumn<int> matches = GeneratedColumn<int>(
      'matches', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _victoriesMeta =
      const VerificationMeta('victories');
  @override
  late final GeneratedColumn<int> victories = GeneratedColumn<int>(
      'victories', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _defeatsMeta =
      const VerificationMeta('defeats');
  @override
  late final GeneratedColumn<int> defeats = GeneratedColumn<int>(
      'defeats', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _bestScoreMeta =
      const VerificationMeta('bestScore');
  @override
  late final GeneratedColumn<int> bestScore = GeneratedColumn<int>(
      'best_score', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns =>
      [key, matches, victories, defeats, bestScore];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stat_rows';
  @override
  VerificationContext validateIntegrity(Insertable<StatRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
          _keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('matches')) {
      context.handle(_matchesMeta,
          matches.isAcceptableOrUnknown(data['matches']!, _matchesMeta));
    }
    if (data.containsKey('victories')) {
      context.handle(_victoriesMeta,
          victories.isAcceptableOrUnknown(data['victories']!, _victoriesMeta));
    }
    if (data.containsKey('defeats')) {
      context.handle(_defeatsMeta,
          defeats.isAcceptableOrUnknown(data['defeats']!, _defeatsMeta));
    }
    if (data.containsKey('best_score')) {
      context.handle(_bestScoreMeta,
          bestScore.isAcceptableOrUnknown(data['best_score']!, _bestScoreMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  StatRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StatRow(
      key: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      matches: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}matches'])!,
      victories: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}victories'])!,
      defeats: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}defeats'])!,
      bestScore: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}best_score'])!,
    );
  }

  @override
  $StatRowsTable createAlias(String alias) {
    return $StatRowsTable(attachedDatabase, alias);
  }
}

class StatRow extends DataClass implements Insertable<StatRow> {
  final String key;
  final int matches;
  final int victories;
  final int defeats;
  final int bestScore;
  const StatRow(
      {required this.key,
      required this.matches,
      required this.victories,
      required this.defeats,
      required this.bestScore});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['matches'] = Variable<int>(matches);
    map['victories'] = Variable<int>(victories);
    map['defeats'] = Variable<int>(defeats);
    map['best_score'] = Variable<int>(bestScore);
    return map;
  }

  StatRowsCompanion toCompanion(bool nullToAbsent) {
    return StatRowsCompanion(
      key: Value(key),
      matches: Value(matches),
      victories: Value(victories),
      defeats: Value(defeats),
      bestScore: Value(bestScore),
    );
  }

  factory StatRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StatRow(
      key: serializer.fromJson<String>(json['key']),
      matches: serializer.fromJson<int>(json['matches']),
      victories: serializer.fromJson<int>(json['victories']),
      defeats: serializer.fromJson<int>(json['defeats']),
      bestScore: serializer.fromJson<int>(json['bestScore']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'matches': serializer.toJson<int>(matches),
      'victories': serializer.toJson<int>(victories),
      'defeats': serializer.toJson<int>(defeats),
      'bestScore': serializer.toJson<int>(bestScore),
    };
  }

  StatRow copyWith(
          {String? key,
          int? matches,
          int? victories,
          int? defeats,
          int? bestScore}) =>
      StatRow(
        key: key ?? this.key,
        matches: matches ?? this.matches,
        victories: victories ?? this.victories,
        defeats: defeats ?? this.defeats,
        bestScore: bestScore ?? this.bestScore,
      );
  StatRow copyWithCompanion(StatRowsCompanion data) {
    return StatRow(
      key: data.key.present ? data.key.value : this.key,
      matches: data.matches.present ? data.matches.value : this.matches,
      victories: data.victories.present ? data.victories.value : this.victories,
      defeats: data.defeats.present ? data.defeats.value : this.defeats,
      bestScore: data.bestScore.present ? data.bestScore.value : this.bestScore,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StatRow(')
          ..write('key: $key, ')
          ..write('matches: $matches, ')
          ..write('victories: $victories, ')
          ..write('defeats: $defeats, ')
          ..write('bestScore: $bestScore')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, matches, victories, defeats, bestScore);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StatRow &&
          other.key == this.key &&
          other.matches == this.matches &&
          other.victories == this.victories &&
          other.defeats == this.defeats &&
          other.bestScore == this.bestScore);
}

class StatRowsCompanion extends UpdateCompanion<StatRow> {
  final Value<String> key;
  final Value<int> matches;
  final Value<int> victories;
  final Value<int> defeats;
  final Value<int> bestScore;
  final Value<int> rowid;
  const StatRowsCompanion({
    this.key = const Value.absent(),
    this.matches = const Value.absent(),
    this.victories = const Value.absent(),
    this.defeats = const Value.absent(),
    this.bestScore = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StatRowsCompanion.insert({
    required String key,
    this.matches = const Value.absent(),
    this.victories = const Value.absent(),
    this.defeats = const Value.absent(),
    this.bestScore = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : key = Value(key);
  static Insertable<StatRow> custom({
    Expression<String>? key,
    Expression<int>? matches,
    Expression<int>? victories,
    Expression<int>? defeats,
    Expression<int>? bestScore,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (matches != null) 'matches': matches,
      if (victories != null) 'victories': victories,
      if (defeats != null) 'defeats': defeats,
      if (bestScore != null) 'best_score': bestScore,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StatRowsCompanion copyWith(
      {Value<String>? key,
      Value<int>? matches,
      Value<int>? victories,
      Value<int>? defeats,
      Value<int>? bestScore,
      Value<int>? rowid}) {
    return StatRowsCompanion(
      key: key ?? this.key,
      matches: matches ?? this.matches,
      victories: victories ?? this.victories,
      defeats: defeats ?? this.defeats,
      bestScore: bestScore ?? this.bestScore,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (matches.present) {
      map['matches'] = Variable<int>(matches.value);
    }
    if (victories.present) {
      map['victories'] = Variable<int>(victories.value);
    }
    if (defeats.present) {
      map['defeats'] = Variable<int>(defeats.value);
    }
    if (bestScore.present) {
      map['best_score'] = Variable<int>(bestScore.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StatRowsCompanion(')
          ..write('key: $key, ')
          ..write('matches: $matches, ')
          ..write('victories: $victories, ')
          ..write('defeats: $defeats, ')
          ..write('bestScore: $bestScore, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AchievementRowsTable extends AchievementRows
    with TableInfo<$AchievementRowsTable, AchievementRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AchievementRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<int> status = GeneratedColumn<int>(
      'status', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _progressMeta =
      const VerificationMeta('progress');
  @override
  late final GeneratedColumn<int> progress = GeneratedColumn<int>(
      'progress', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _unlockedAtMeta =
      const VerificationMeta('unlockedAt');
  @override
  late final GeneratedColumn<DateTime> unlockedAt = GeneratedColumn<DateTime>(
      'unlocked_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [id, status, progress, unlockedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'achievement_rows';
  @override
  VerificationContext validateIntegrity(Insertable<AchievementRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('progress')) {
      context.handle(_progressMeta,
          progress.isAcceptableOrUnknown(data['progress']!, _progressMeta));
    }
    if (data.containsKey('unlocked_at')) {
      context.handle(
          _unlockedAtMeta,
          unlockedAt.isAcceptableOrUnknown(
              data['unlocked_at']!, _unlockedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AchievementRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AchievementRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}status'])!,
      progress: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}progress'])!,
      unlockedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}unlocked_at']),
    );
  }

  @override
  $AchievementRowsTable createAlias(String alias) {
    return $AchievementRowsTable(attachedDatabase, alias);
  }
}

class AchievementRow extends DataClass implements Insertable<AchievementRow> {
  final String id;
  final int status;
  final int progress;
  final DateTime? unlockedAt;
  const AchievementRow(
      {required this.id,
      required this.status,
      required this.progress,
      this.unlockedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['status'] = Variable<int>(status);
    map['progress'] = Variable<int>(progress);
    if (!nullToAbsent || unlockedAt != null) {
      map['unlocked_at'] = Variable<DateTime>(unlockedAt);
    }
    return map;
  }

  AchievementRowsCompanion toCompanion(bool nullToAbsent) {
    return AchievementRowsCompanion(
      id: Value(id),
      status: Value(status),
      progress: Value(progress),
      unlockedAt: unlockedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(unlockedAt),
    );
  }

  factory AchievementRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AchievementRow(
      id: serializer.fromJson<String>(json['id']),
      status: serializer.fromJson<int>(json['status']),
      progress: serializer.fromJson<int>(json['progress']),
      unlockedAt: serializer.fromJson<DateTime?>(json['unlockedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'status': serializer.toJson<int>(status),
      'progress': serializer.toJson<int>(progress),
      'unlockedAt': serializer.toJson<DateTime?>(unlockedAt),
    };
  }

  AchievementRow copyWith(
          {String? id,
          int? status,
          int? progress,
          Value<DateTime?> unlockedAt = const Value.absent()}) =>
      AchievementRow(
        id: id ?? this.id,
        status: status ?? this.status,
        progress: progress ?? this.progress,
        unlockedAt: unlockedAt.present ? unlockedAt.value : this.unlockedAt,
      );
  AchievementRow copyWithCompanion(AchievementRowsCompanion data) {
    return AchievementRow(
      id: data.id.present ? data.id.value : this.id,
      status: data.status.present ? data.status.value : this.status,
      progress: data.progress.present ? data.progress.value : this.progress,
      unlockedAt:
          data.unlockedAt.present ? data.unlockedAt.value : this.unlockedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AchievementRow(')
          ..write('id: $id, ')
          ..write('status: $status, ')
          ..write('progress: $progress, ')
          ..write('unlockedAt: $unlockedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, status, progress, unlockedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AchievementRow &&
          other.id == this.id &&
          other.status == this.status &&
          other.progress == this.progress &&
          other.unlockedAt == this.unlockedAt);
}

class AchievementRowsCompanion extends UpdateCompanion<AchievementRow> {
  final Value<String> id;
  final Value<int> status;
  final Value<int> progress;
  final Value<DateTime?> unlockedAt;
  final Value<int> rowid;
  const AchievementRowsCompanion({
    this.id = const Value.absent(),
    this.status = const Value.absent(),
    this.progress = const Value.absent(),
    this.unlockedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AchievementRowsCompanion.insert({
    required String id,
    this.status = const Value.absent(),
    this.progress = const Value.absent(),
    this.unlockedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<AchievementRow> custom({
    Expression<String>? id,
    Expression<int>? status,
    Expression<int>? progress,
    Expression<DateTime>? unlockedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (status != null) 'status': status,
      if (progress != null) 'progress': progress,
      if (unlockedAt != null) 'unlocked_at': unlockedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AchievementRowsCompanion copyWith(
      {Value<String>? id,
      Value<int>? status,
      Value<int>? progress,
      Value<DateTime?>? unlockedAt,
      Value<int>? rowid}) {
    return AchievementRowsCompanion(
      id: id ?? this.id,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      unlockedAt: unlockedAt ?? this.unlockedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (status.present) {
      map['status'] = Variable<int>(status.value);
    }
    if (progress.present) {
      map['progress'] = Variable<int>(progress.value);
    }
    if (unlockedAt.present) {
      map['unlocked_at'] = Variable<DateTime>(unlockedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AchievementRowsCompanion(')
          ..write('id: $id, ')
          ..write('status: $status, ')
          ..write('progress: $progress, ')
          ..write('unlockedAt: $unlockedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UnlockRowsTable extends UnlockRows
    with TableInfo<$UnlockRowsTable, UnlockRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UnlockRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<int> kind = GeneratedColumn<int>(
      'kind', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _rewardIdMeta =
      const VerificationMeta('rewardId');
  @override
  late final GeneratedColumn<int> rewardId = GeneratedColumn<int>(
      'reward_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _unlockedMeta =
      const VerificationMeta('unlocked');
  @override
  late final GeneratedColumn<bool> unlocked = GeneratedColumn<bool>(
      'unlocked', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("unlocked" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _unlockedAtMeta =
      const VerificationMeta('unlockedAt');
  @override
  late final GeneratedColumn<DateTime> unlockedAt = GeneratedColumn<DateTime>(
      'unlocked_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns =>
      [id, kind, rewardId, unlocked, unlockedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'unlock_rows';
  @override
  VerificationContext validateIntegrity(Insertable<UnlockRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
          _kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('reward_id')) {
      context.handle(_rewardIdMeta,
          rewardId.isAcceptableOrUnknown(data['reward_id']!, _rewardIdMeta));
    } else if (isInserting) {
      context.missing(_rewardIdMeta);
    }
    if (data.containsKey('unlocked')) {
      context.handle(_unlockedMeta,
          unlocked.isAcceptableOrUnknown(data['unlocked']!, _unlockedMeta));
    }
    if (data.containsKey('unlocked_at')) {
      context.handle(
          _unlockedAtMeta,
          unlockedAt.isAcceptableOrUnknown(
              data['unlocked_at']!, _unlockedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UnlockRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UnlockRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      kind: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}kind'])!,
      rewardId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}reward_id'])!,
      unlocked: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}unlocked'])!,
      unlockedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}unlocked_at']),
    );
  }

  @override
  $UnlockRowsTable createAlias(String alias) {
    return $UnlockRowsTable(attachedDatabase, alias);
  }
}

class UnlockRow extends DataClass implements Insertable<UnlockRow> {
  final String id;
  final int kind;
  final int rewardId;
  final bool unlocked;
  final DateTime? unlockedAt;
  const UnlockRow(
      {required this.id,
      required this.kind,
      required this.rewardId,
      required this.unlocked,
      this.unlockedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['kind'] = Variable<int>(kind);
    map['reward_id'] = Variable<int>(rewardId);
    map['unlocked'] = Variable<bool>(unlocked);
    if (!nullToAbsent || unlockedAt != null) {
      map['unlocked_at'] = Variable<DateTime>(unlockedAt);
    }
    return map;
  }

  UnlockRowsCompanion toCompanion(bool nullToAbsent) {
    return UnlockRowsCompanion(
      id: Value(id),
      kind: Value(kind),
      rewardId: Value(rewardId),
      unlocked: Value(unlocked),
      unlockedAt: unlockedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(unlockedAt),
    );
  }

  factory UnlockRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UnlockRow(
      id: serializer.fromJson<String>(json['id']),
      kind: serializer.fromJson<int>(json['kind']),
      rewardId: serializer.fromJson<int>(json['rewardId']),
      unlocked: serializer.fromJson<bool>(json['unlocked']),
      unlockedAt: serializer.fromJson<DateTime?>(json['unlockedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'kind': serializer.toJson<int>(kind),
      'rewardId': serializer.toJson<int>(rewardId),
      'unlocked': serializer.toJson<bool>(unlocked),
      'unlockedAt': serializer.toJson<DateTime?>(unlockedAt),
    };
  }

  UnlockRow copyWith(
          {String? id,
          int? kind,
          int? rewardId,
          bool? unlocked,
          Value<DateTime?> unlockedAt = const Value.absent()}) =>
      UnlockRow(
        id: id ?? this.id,
        kind: kind ?? this.kind,
        rewardId: rewardId ?? this.rewardId,
        unlocked: unlocked ?? this.unlocked,
        unlockedAt: unlockedAt.present ? unlockedAt.value : this.unlockedAt,
      );
  UnlockRow copyWithCompanion(UnlockRowsCompanion data) {
    return UnlockRow(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      rewardId: data.rewardId.present ? data.rewardId.value : this.rewardId,
      unlocked: data.unlocked.present ? data.unlocked.value : this.unlocked,
      unlockedAt:
          data.unlockedAt.present ? data.unlockedAt.value : this.unlockedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UnlockRow(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('rewardId: $rewardId, ')
          ..write('unlocked: $unlocked, ')
          ..write('unlockedAt: $unlockedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, kind, rewardId, unlocked, unlockedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UnlockRow &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.rewardId == this.rewardId &&
          other.unlocked == this.unlocked &&
          other.unlockedAt == this.unlockedAt);
}

class UnlockRowsCompanion extends UpdateCompanion<UnlockRow> {
  final Value<String> id;
  final Value<int> kind;
  final Value<int> rewardId;
  final Value<bool> unlocked;
  final Value<DateTime?> unlockedAt;
  final Value<int> rowid;
  const UnlockRowsCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.rewardId = const Value.absent(),
    this.unlocked = const Value.absent(),
    this.unlockedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UnlockRowsCompanion.insert({
    required String id,
    required int kind,
    required int rewardId,
    this.unlocked = const Value.absent(),
    this.unlockedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        kind = Value(kind),
        rewardId = Value(rewardId);
  static Insertable<UnlockRow> custom({
    Expression<String>? id,
    Expression<int>? kind,
    Expression<int>? rewardId,
    Expression<bool>? unlocked,
    Expression<DateTime>? unlockedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (rewardId != null) 'reward_id': rewardId,
      if (unlocked != null) 'unlocked': unlocked,
      if (unlockedAt != null) 'unlocked_at': unlockedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UnlockRowsCompanion copyWith(
      {Value<String>? id,
      Value<int>? kind,
      Value<int>? rewardId,
      Value<bool>? unlocked,
      Value<DateTime?>? unlockedAt,
      Value<int>? rowid}) {
    return UnlockRowsCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      rewardId: rewardId ?? this.rewardId,
      unlocked: unlocked ?? this.unlocked,
      unlockedAt: unlockedAt ?? this.unlockedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<int>(kind.value);
    }
    if (rewardId.present) {
      map['reward_id'] = Variable<int>(rewardId.value);
    }
    if (unlocked.present) {
      map['unlocked'] = Variable<bool>(unlocked.value);
    }
    if (unlockedAt.present) {
      map['unlocked_at'] = Variable<DateTime>(unlockedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UnlockRowsCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('rewardId: $rewardId, ')
          ..write('unlocked: $unlocked, ')
          ..write('unlockedAt: $unlockedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ChallengeRowsTable extends ChallengeRows
    with TableInfo<$ChallengeRowsTable, ChallengeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChallengeRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _chapterIndexMeta =
      const VerificationMeta('chapterIndex');
  @override
  late final GeneratedColumn<int> chapterIndex = GeneratedColumn<int>(
      'chapter_index', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _challengeIndexMeta =
      const VerificationMeta('challengeIndex');
  @override
  late final GeneratedColumn<int> challengeIndex = GeneratedColumn<int>(
      'challenge_index', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<int> status = GeneratedColumn<int>(
      'status', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _progressMeta =
      const VerificationMeta('progress');
  @override
  late final GeneratedColumn<int> progress = GeneratedColumn<int>(
      'progress', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _completedAtMeta =
      const VerificationMeta('completedAt');
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
      'completed_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns =>
      [chapterIndex, challengeIndex, status, progress, completedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'challenge_rows';
  @override
  VerificationContext validateIntegrity(Insertable<ChallengeRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('chapter_index')) {
      context.handle(
          _chapterIndexMeta,
          chapterIndex.isAcceptableOrUnknown(
              data['chapter_index']!, _chapterIndexMeta));
    } else if (isInserting) {
      context.missing(_chapterIndexMeta);
    }
    if (data.containsKey('challenge_index')) {
      context.handle(
          _challengeIndexMeta,
          challengeIndex.isAcceptableOrUnknown(
              data['challenge_index']!, _challengeIndexMeta));
    } else if (isInserting) {
      context.missing(_challengeIndexMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('progress')) {
      context.handle(_progressMeta,
          progress.isAcceptableOrUnknown(data['progress']!, _progressMeta));
    }
    if (data.containsKey('completed_at')) {
      context.handle(
          _completedAtMeta,
          completedAt.isAcceptableOrUnknown(
              data['completed_at']!, _completedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {chapterIndex, challengeIndex};
  @override
  ChallengeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChallengeRow(
      chapterIndex: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}chapter_index'])!,
      challengeIndex: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}challenge_index'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}status'])!,
      progress: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}progress'])!,
      completedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}completed_at']),
    );
  }

  @override
  $ChallengeRowsTable createAlias(String alias) {
    return $ChallengeRowsTable(attachedDatabase, alias);
  }
}

class ChallengeRow extends DataClass implements Insertable<ChallengeRow> {
  final int chapterIndex;
  final int challengeIndex;
  final int status;
  final int progress;
  final DateTime? completedAt;
  const ChallengeRow(
      {required this.chapterIndex,
      required this.challengeIndex,
      required this.status,
      required this.progress,
      this.completedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['chapter_index'] = Variable<int>(chapterIndex);
    map['challenge_index'] = Variable<int>(challengeIndex);
    map['status'] = Variable<int>(status);
    map['progress'] = Variable<int>(progress);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    return map;
  }

  ChallengeRowsCompanion toCompanion(bool nullToAbsent) {
    return ChallengeRowsCompanion(
      chapterIndex: Value(chapterIndex),
      challengeIndex: Value(challengeIndex),
      status: Value(status),
      progress: Value(progress),
      completedAt: completedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAt),
    );
  }

  factory ChallengeRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChallengeRow(
      chapterIndex: serializer.fromJson<int>(json['chapterIndex']),
      challengeIndex: serializer.fromJson<int>(json['challengeIndex']),
      status: serializer.fromJson<int>(json['status']),
      progress: serializer.fromJson<int>(json['progress']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'chapterIndex': serializer.toJson<int>(chapterIndex),
      'challengeIndex': serializer.toJson<int>(challengeIndex),
      'status': serializer.toJson<int>(status),
      'progress': serializer.toJson<int>(progress),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
    };
  }

  ChallengeRow copyWith(
          {int? chapterIndex,
          int? challengeIndex,
          int? status,
          int? progress,
          Value<DateTime?> completedAt = const Value.absent()}) =>
      ChallengeRow(
        chapterIndex: chapterIndex ?? this.chapterIndex,
        challengeIndex: challengeIndex ?? this.challengeIndex,
        status: status ?? this.status,
        progress: progress ?? this.progress,
        completedAt: completedAt.present ? completedAt.value : this.completedAt,
      );
  ChallengeRow copyWithCompanion(ChallengeRowsCompanion data) {
    return ChallengeRow(
      chapterIndex: data.chapterIndex.present
          ? data.chapterIndex.value
          : this.chapterIndex,
      challengeIndex: data.challengeIndex.present
          ? data.challengeIndex.value
          : this.challengeIndex,
      status: data.status.present ? data.status.value : this.status,
      progress: data.progress.present ? data.progress.value : this.progress,
      completedAt:
          data.completedAt.present ? data.completedAt.value : this.completedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChallengeRow(')
          ..write('chapterIndex: $chapterIndex, ')
          ..write('challengeIndex: $challengeIndex, ')
          ..write('status: $status, ')
          ..write('progress: $progress, ')
          ..write('completedAt: $completedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(chapterIndex, challengeIndex, status, progress, completedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChallengeRow &&
          other.chapterIndex == this.chapterIndex &&
          other.challengeIndex == this.challengeIndex &&
          other.status == this.status &&
          other.progress == this.progress &&
          other.completedAt == this.completedAt);
}

class ChallengeRowsCompanion extends UpdateCompanion<ChallengeRow> {
  final Value<int> chapterIndex;
  final Value<int> challengeIndex;
  final Value<int> status;
  final Value<int> progress;
  final Value<DateTime?> completedAt;
  final Value<int> rowid;
  const ChallengeRowsCompanion({
    this.chapterIndex = const Value.absent(),
    this.challengeIndex = const Value.absent(),
    this.status = const Value.absent(),
    this.progress = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ChallengeRowsCompanion.insert({
    required int chapterIndex,
    required int challengeIndex,
    this.status = const Value.absent(),
    this.progress = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : chapterIndex = Value(chapterIndex),
        challengeIndex = Value(challengeIndex);
  static Insertable<ChallengeRow> custom({
    Expression<int>? chapterIndex,
    Expression<int>? challengeIndex,
    Expression<int>? status,
    Expression<int>? progress,
    Expression<DateTime>? completedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (chapterIndex != null) 'chapter_index': chapterIndex,
      if (challengeIndex != null) 'challenge_index': challengeIndex,
      if (status != null) 'status': status,
      if (progress != null) 'progress': progress,
      if (completedAt != null) 'completed_at': completedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ChallengeRowsCompanion copyWith(
      {Value<int>? chapterIndex,
      Value<int>? challengeIndex,
      Value<int>? status,
      Value<int>? progress,
      Value<DateTime?>? completedAt,
      Value<int>? rowid}) {
    return ChallengeRowsCompanion(
      chapterIndex: chapterIndex ?? this.chapterIndex,
      challengeIndex: challengeIndex ?? this.challengeIndex,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      completedAt: completedAt ?? this.completedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (chapterIndex.present) {
      map['chapter_index'] = Variable<int>(chapterIndex.value);
    }
    if (challengeIndex.present) {
      map['challenge_index'] = Variable<int>(challengeIndex.value);
    }
    if (status.present) {
      map['status'] = Variable<int>(status.value);
    }
    if (progress.present) {
      map['progress'] = Variable<int>(progress.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChallengeRowsCompanion(')
          ..write('chapterIndex: $chapterIndex, ')
          ..write('challengeIndex: $challengeIndex, ')
          ..write('status: $status, ')
          ..write('progress: $progress, ')
          ..write('completedAt: $completedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncEventRowsTable extends SyncEventRows
    with TableInfo<$SyncEventRowsTable, SyncEventRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncEventRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idClientMeta =
      const VerificationMeta('idClient');
  @override
  late final GeneratedColumn<String> idClient = GeneratedColumn<String>(
      'id_client', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _payloadJsonMeta =
      const VerificationMeta('payloadJson');
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
      'payload_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _syncedAtMeta =
      const VerificationMeta('syncedAt');
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
      'synced_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _attemptsMeta =
      const VerificationMeta('attempts');
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
      'attempts', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns =>
      [idClient, payloadJson, createdAt, syncedAt, attempts];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_event_rows';
  @override
  VerificationContext validateIntegrity(Insertable<SyncEventRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id_client')) {
      context.handle(_idClientMeta,
          idClient.isAcceptableOrUnknown(data['id_client']!, _idClientMeta));
    } else if (isInserting) {
      context.missing(_idClientMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
          _payloadJsonMeta,
          payloadJson.isAcceptableOrUnknown(
              data['payload_json']!, _payloadJsonMeta));
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(_syncedAtMeta,
          syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta));
    }
    if (data.containsKey('attempts')) {
      context.handle(_attemptsMeta,
          attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idClient};
  @override
  SyncEventRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncEventRow(
      idClient: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id_client'])!,
      payloadJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}payload_json'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      syncedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}synced_at']),
      attempts: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}attempts'])!,
    );
  }

  @override
  $SyncEventRowsTable createAlias(String alias) {
    return $SyncEventRowsTable(attachedDatabase, alias);
  }
}

class SyncEventRow extends DataClass implements Insertable<SyncEventRow> {
  final String idClient;
  final String payloadJson;
  final DateTime createdAt;
  final DateTime? syncedAt;
  final int attempts;
  const SyncEventRow(
      {required this.idClient,
      required this.payloadJson,
      required this.createdAt,
      this.syncedAt,
      required this.attempts});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id_client'] = Variable<String>(idClient);
    map['payload_json'] = Variable<String>(payloadJson);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    map['attempts'] = Variable<int>(attempts);
    return map;
  }

  SyncEventRowsCompanion toCompanion(bool nullToAbsent) {
    return SyncEventRowsCompanion(
      idClient: Value(idClient),
      payloadJson: Value(payloadJson),
      createdAt: Value(createdAt),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
      attempts: Value(attempts),
    );
  }

  factory SyncEventRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncEventRow(
      idClient: serializer.fromJson<String>(json['idClient']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
      attempts: serializer.fromJson<int>(json['attempts']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'idClient': serializer.toJson<String>(idClient),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
      'attempts': serializer.toJson<int>(attempts),
    };
  }

  SyncEventRow copyWith(
          {String? idClient,
          String? payloadJson,
          DateTime? createdAt,
          Value<DateTime?> syncedAt = const Value.absent(),
          int? attempts}) =>
      SyncEventRow(
        idClient: idClient ?? this.idClient,
        payloadJson: payloadJson ?? this.payloadJson,
        createdAt: createdAt ?? this.createdAt,
        syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
        attempts: attempts ?? this.attempts,
      );
  SyncEventRow copyWithCompanion(SyncEventRowsCompanion data) {
    return SyncEventRow(
      idClient: data.idClient.present ? data.idClient.value : this.idClient,
      payloadJson:
          data.payloadJson.present ? data.payloadJson.value : this.payloadJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncEventRow(')
          ..write('idClient: $idClient, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('attempts: $attempts')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(idClient, payloadJson, createdAt, syncedAt, attempts);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncEventRow &&
          other.idClient == this.idClient &&
          other.payloadJson == this.payloadJson &&
          other.createdAt == this.createdAt &&
          other.syncedAt == this.syncedAt &&
          other.attempts == this.attempts);
}

class SyncEventRowsCompanion extends UpdateCompanion<SyncEventRow> {
  final Value<String> idClient;
  final Value<String> payloadJson;
  final Value<DateTime> createdAt;
  final Value<DateTime?> syncedAt;
  final Value<int> attempts;
  final Value<int> rowid;
  const SyncEventRowsCompanion({
    this.idClient = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.attempts = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncEventRowsCompanion.insert({
    required String idClient,
    required String payloadJson,
    required DateTime createdAt,
    this.syncedAt = const Value.absent(),
    this.attempts = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : idClient = Value(idClient),
        payloadJson = Value(payloadJson),
        createdAt = Value(createdAt);
  static Insertable<SyncEventRow> custom({
    Expression<String>? idClient,
    Expression<String>? payloadJson,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? syncedAt,
    Expression<int>? attempts,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (idClient != null) 'id_client': idClient,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (createdAt != null) 'created_at': createdAt,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (attempts != null) 'attempts': attempts,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncEventRowsCompanion copyWith(
      {Value<String>? idClient,
      Value<String>? payloadJson,
      Value<DateTime>? createdAt,
      Value<DateTime?>? syncedAt,
      Value<int>? attempts,
      Value<int>? rowid}) {
    return SyncEventRowsCompanion(
      idClient: idClient ?? this.idClient,
      payloadJson: payloadJson ?? this.payloadJson,
      createdAt: createdAt ?? this.createdAt,
      syncedAt: syncedAt ?? this.syncedAt,
      attempts: attempts ?? this.attempts,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (idClient.present) {
      map['id_client'] = Variable<String>(idClient.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncEventRowsCompanion(')
          ..write('idClient: $idClient, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('attempts: $attempts, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$ProgressDatabase extends GeneratedDatabase {
  _$ProgressDatabase(QueryExecutor e) : super(e);
  $ProgressDatabaseManager get managers => $ProgressDatabaseManager(this);
  late final $ProfileRowsTable profileRows = $ProfileRowsTable(this);
  late final $StatRowsTable statRows = $StatRowsTable(this);
  late final $AchievementRowsTable achievementRows =
      $AchievementRowsTable(this);
  late final $UnlockRowsTable unlockRows = $UnlockRowsTable(this);
  late final $ChallengeRowsTable challengeRows = $ChallengeRowsTable(this);
  late final $SyncEventRowsTable syncEventRows = $SyncEventRowsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        profileRows,
        statRows,
        achievementRows,
        unlockRows,
        challengeRows,
        syncEventRows
      ];
}

typedef $$ProfileRowsTableCreateCompanionBuilder = ProfileRowsCompanion
    Function({
  Value<int> id,
  Value<String> pseudo,
  Value<int> avatarId,
  Value<int> frameId,
  Value<int> titleId,
  Value<int> themeId,
  Value<int> xp,
  Value<int> level,
  Value<int> pr,
  Value<String> rank,
  Value<int> currentWinStreak,
  Value<int> bestWinStreak,
  Value<int> matchesPlayed,
  Value<int> matchesWon,
  Value<int> matchesLost,
  Value<int> bestScore,
  Value<int> bestWordLength,
  Value<int> totalWordsFound,
  Value<int> totalTiebreakVictories,
  Value<double> winRate,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
});
typedef $$ProfileRowsTableUpdateCompanionBuilder = ProfileRowsCompanion
    Function({
  Value<int> id,
  Value<String> pseudo,
  Value<int> avatarId,
  Value<int> frameId,
  Value<int> titleId,
  Value<int> themeId,
  Value<int> xp,
  Value<int> level,
  Value<int> pr,
  Value<String> rank,
  Value<int> currentWinStreak,
  Value<int> bestWinStreak,
  Value<int> matchesPlayed,
  Value<int> matchesWon,
  Value<int> matchesLost,
  Value<int> bestScore,
  Value<int> bestWordLength,
  Value<int> totalWordsFound,
  Value<int> totalTiebreakVictories,
  Value<double> winRate,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
});

class $$ProfileRowsTableFilterComposer
    extends Composer<_$ProgressDatabase, $ProfileRowsTable> {
  $$ProfileRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get pseudo => $composableBuilder(
      column: $table.pseudo, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get avatarId => $composableBuilder(
      column: $table.avatarId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get frameId => $composableBuilder(
      column: $table.frameId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get titleId => $composableBuilder(
      column: $table.titleId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get themeId => $composableBuilder(
      column: $table.themeId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get xp => $composableBuilder(
      column: $table.xp, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get level => $composableBuilder(
      column: $table.level, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get pr => $composableBuilder(
      column: $table.pr, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get rank => $composableBuilder(
      column: $table.rank, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get currentWinStreak => $composableBuilder(
      column: $table.currentWinStreak,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get bestWinStreak => $composableBuilder(
      column: $table.bestWinStreak, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get matchesPlayed => $composableBuilder(
      column: $table.matchesPlayed, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get matchesWon => $composableBuilder(
      column: $table.matchesWon, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get matchesLost => $composableBuilder(
      column: $table.matchesLost, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get bestScore => $composableBuilder(
      column: $table.bestScore, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get bestWordLength => $composableBuilder(
      column: $table.bestWordLength,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalWordsFound => $composableBuilder(
      column: $table.totalWordsFound,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalTiebreakVictories => $composableBuilder(
      column: $table.totalTiebreakVictories,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get winRate => $composableBuilder(
      column: $table.winRate, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$ProfileRowsTableOrderingComposer
    extends Composer<_$ProgressDatabase, $ProfileRowsTable> {
  $$ProfileRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get pseudo => $composableBuilder(
      column: $table.pseudo, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get avatarId => $composableBuilder(
      column: $table.avatarId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get frameId => $composableBuilder(
      column: $table.frameId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get titleId => $composableBuilder(
      column: $table.titleId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get themeId => $composableBuilder(
      column: $table.themeId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get xp => $composableBuilder(
      column: $table.xp, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get level => $composableBuilder(
      column: $table.level, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get pr => $composableBuilder(
      column: $table.pr, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rank => $composableBuilder(
      column: $table.rank, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get currentWinStreak => $composableBuilder(
      column: $table.currentWinStreak,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get bestWinStreak => $composableBuilder(
      column: $table.bestWinStreak,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get matchesPlayed => $composableBuilder(
      column: $table.matchesPlayed,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get matchesWon => $composableBuilder(
      column: $table.matchesWon, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get matchesLost => $composableBuilder(
      column: $table.matchesLost, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get bestScore => $composableBuilder(
      column: $table.bestScore, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get bestWordLength => $composableBuilder(
      column: $table.bestWordLength,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalWordsFound => $composableBuilder(
      column: $table.totalWordsFound,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalTiebreakVictories => $composableBuilder(
      column: $table.totalTiebreakVictories,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get winRate => $composableBuilder(
      column: $table.winRate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$ProfileRowsTableAnnotationComposer
    extends Composer<_$ProgressDatabase, $ProfileRowsTable> {
  $$ProfileRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get pseudo =>
      $composableBuilder(column: $table.pseudo, builder: (column) => column);

  GeneratedColumn<int> get avatarId =>
      $composableBuilder(column: $table.avatarId, builder: (column) => column);

  GeneratedColumn<int> get frameId =>
      $composableBuilder(column: $table.frameId, builder: (column) => column);

  GeneratedColumn<int> get titleId =>
      $composableBuilder(column: $table.titleId, builder: (column) => column);

  GeneratedColumn<int> get themeId =>
      $composableBuilder(column: $table.themeId, builder: (column) => column);

  GeneratedColumn<int> get xp =>
      $composableBuilder(column: $table.xp, builder: (column) => column);

  GeneratedColumn<int> get level =>
      $composableBuilder(column: $table.level, builder: (column) => column);

  GeneratedColumn<int> get pr =>
      $composableBuilder(column: $table.pr, builder: (column) => column);

  GeneratedColumn<String> get rank =>
      $composableBuilder(column: $table.rank, builder: (column) => column);

  GeneratedColumn<int> get currentWinStreak => $composableBuilder(
      column: $table.currentWinStreak, builder: (column) => column);

  GeneratedColumn<int> get bestWinStreak => $composableBuilder(
      column: $table.bestWinStreak, builder: (column) => column);

  GeneratedColumn<int> get matchesPlayed => $composableBuilder(
      column: $table.matchesPlayed, builder: (column) => column);

  GeneratedColumn<int> get matchesWon => $composableBuilder(
      column: $table.matchesWon, builder: (column) => column);

  GeneratedColumn<int> get matchesLost => $composableBuilder(
      column: $table.matchesLost, builder: (column) => column);

  GeneratedColumn<int> get bestScore =>
      $composableBuilder(column: $table.bestScore, builder: (column) => column);

  GeneratedColumn<int> get bestWordLength => $composableBuilder(
      column: $table.bestWordLength, builder: (column) => column);

  GeneratedColumn<int> get totalWordsFound => $composableBuilder(
      column: $table.totalWordsFound, builder: (column) => column);

  GeneratedColumn<int> get totalTiebreakVictories => $composableBuilder(
      column: $table.totalTiebreakVictories, builder: (column) => column);

  GeneratedColumn<double> get winRate =>
      $composableBuilder(column: $table.winRate, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ProfileRowsTableTableManager extends RootTableManager<
    _$ProgressDatabase,
    $ProfileRowsTable,
    ProfileRow,
    $$ProfileRowsTableFilterComposer,
    $$ProfileRowsTableOrderingComposer,
    $$ProfileRowsTableAnnotationComposer,
    $$ProfileRowsTableCreateCompanionBuilder,
    $$ProfileRowsTableUpdateCompanionBuilder,
    (
      ProfileRow,
      BaseReferences<_$ProgressDatabase, $ProfileRowsTable, ProfileRow>
    ),
    ProfileRow,
    PrefetchHooks Function()> {
  $$ProfileRowsTableTableManager(_$ProgressDatabase db, $ProfileRowsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProfileRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProfileRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProfileRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> pseudo = const Value.absent(),
            Value<int> avatarId = const Value.absent(),
            Value<int> frameId = const Value.absent(),
            Value<int> titleId = const Value.absent(),
            Value<int> themeId = const Value.absent(),
            Value<int> xp = const Value.absent(),
            Value<int> level = const Value.absent(),
            Value<int> pr = const Value.absent(),
            Value<String> rank = const Value.absent(),
            Value<int> currentWinStreak = const Value.absent(),
            Value<int> bestWinStreak = const Value.absent(),
            Value<int> matchesPlayed = const Value.absent(),
            Value<int> matchesWon = const Value.absent(),
            Value<int> matchesLost = const Value.absent(),
            Value<int> bestScore = const Value.absent(),
            Value<int> bestWordLength = const Value.absent(),
            Value<int> totalWordsFound = const Value.absent(),
            Value<int> totalTiebreakVictories = const Value.absent(),
            Value<double> winRate = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
          }) =>
              ProfileRowsCompanion(
            id: id,
            pseudo: pseudo,
            avatarId: avatarId,
            frameId: frameId,
            titleId: titleId,
            themeId: themeId,
            xp: xp,
            level: level,
            pr: pr,
            rank: rank,
            currentWinStreak: currentWinStreak,
            bestWinStreak: bestWinStreak,
            matchesPlayed: matchesPlayed,
            matchesWon: matchesWon,
            matchesLost: matchesLost,
            bestScore: bestScore,
            bestWordLength: bestWordLength,
            totalWordsFound: totalWordsFound,
            totalTiebreakVictories: totalTiebreakVictories,
            winRate: winRate,
            createdAt: createdAt,
            updatedAt: updatedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> pseudo = const Value.absent(),
            Value<int> avatarId = const Value.absent(),
            Value<int> frameId = const Value.absent(),
            Value<int> titleId = const Value.absent(),
            Value<int> themeId = const Value.absent(),
            Value<int> xp = const Value.absent(),
            Value<int> level = const Value.absent(),
            Value<int> pr = const Value.absent(),
            Value<String> rank = const Value.absent(),
            Value<int> currentWinStreak = const Value.absent(),
            Value<int> bestWinStreak = const Value.absent(),
            Value<int> matchesPlayed = const Value.absent(),
            Value<int> matchesWon = const Value.absent(),
            Value<int> matchesLost = const Value.absent(),
            Value<int> bestScore = const Value.absent(),
            Value<int> bestWordLength = const Value.absent(),
            Value<int> totalWordsFound = const Value.absent(),
            Value<int> totalTiebreakVictories = const Value.absent(),
            Value<double> winRate = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
          }) =>
              ProfileRowsCompanion.insert(
            id: id,
            pseudo: pseudo,
            avatarId: avatarId,
            frameId: frameId,
            titleId: titleId,
            themeId: themeId,
            xp: xp,
            level: level,
            pr: pr,
            rank: rank,
            currentWinStreak: currentWinStreak,
            bestWinStreak: bestWinStreak,
            matchesPlayed: matchesPlayed,
            matchesWon: matchesWon,
            matchesLost: matchesLost,
            bestScore: bestScore,
            bestWordLength: bestWordLength,
            totalWordsFound: totalWordsFound,
            totalTiebreakVictories: totalTiebreakVictories,
            winRate: winRate,
            createdAt: createdAt,
            updatedAt: updatedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ProfileRowsTableProcessedTableManager = ProcessedTableManager<
    _$ProgressDatabase,
    $ProfileRowsTable,
    ProfileRow,
    $$ProfileRowsTableFilterComposer,
    $$ProfileRowsTableOrderingComposer,
    $$ProfileRowsTableAnnotationComposer,
    $$ProfileRowsTableCreateCompanionBuilder,
    $$ProfileRowsTableUpdateCompanionBuilder,
    (
      ProfileRow,
      BaseReferences<_$ProgressDatabase, $ProfileRowsTable, ProfileRow>
    ),
    ProfileRow,
    PrefetchHooks Function()>;
typedef $$StatRowsTableCreateCompanionBuilder = StatRowsCompanion Function({
  required String key,
  Value<int> matches,
  Value<int> victories,
  Value<int> defeats,
  Value<int> bestScore,
  Value<int> rowid,
});
typedef $$StatRowsTableUpdateCompanionBuilder = StatRowsCompanion Function({
  Value<String> key,
  Value<int> matches,
  Value<int> victories,
  Value<int> defeats,
  Value<int> bestScore,
  Value<int> rowid,
});

class $$StatRowsTableFilterComposer
    extends Composer<_$ProgressDatabase, $StatRowsTable> {
  $$StatRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get matches => $composableBuilder(
      column: $table.matches, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get victories => $composableBuilder(
      column: $table.victories, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get defeats => $composableBuilder(
      column: $table.defeats, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get bestScore => $composableBuilder(
      column: $table.bestScore, builder: (column) => ColumnFilters(column));
}

class $$StatRowsTableOrderingComposer
    extends Composer<_$ProgressDatabase, $StatRowsTable> {
  $$StatRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get matches => $composableBuilder(
      column: $table.matches, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get victories => $composableBuilder(
      column: $table.victories, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get defeats => $composableBuilder(
      column: $table.defeats, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get bestScore => $composableBuilder(
      column: $table.bestScore, builder: (column) => ColumnOrderings(column));
}

class $$StatRowsTableAnnotationComposer
    extends Composer<_$ProgressDatabase, $StatRowsTable> {
  $$StatRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<int> get matches =>
      $composableBuilder(column: $table.matches, builder: (column) => column);

  GeneratedColumn<int> get victories =>
      $composableBuilder(column: $table.victories, builder: (column) => column);

  GeneratedColumn<int> get defeats =>
      $composableBuilder(column: $table.defeats, builder: (column) => column);

  GeneratedColumn<int> get bestScore =>
      $composableBuilder(column: $table.bestScore, builder: (column) => column);
}

class $$StatRowsTableTableManager extends RootTableManager<
    _$ProgressDatabase,
    $StatRowsTable,
    StatRow,
    $$StatRowsTableFilterComposer,
    $$StatRowsTableOrderingComposer,
    $$StatRowsTableAnnotationComposer,
    $$StatRowsTableCreateCompanionBuilder,
    $$StatRowsTableUpdateCompanionBuilder,
    (StatRow, BaseReferences<_$ProgressDatabase, $StatRowsTable, StatRow>),
    StatRow,
    PrefetchHooks Function()> {
  $$StatRowsTableTableManager(_$ProgressDatabase db, $StatRowsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StatRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StatRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StatRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<int> matches = const Value.absent(),
            Value<int> victories = const Value.absent(),
            Value<int> defeats = const Value.absent(),
            Value<int> bestScore = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              StatRowsCompanion(
            key: key,
            matches: matches,
            victories: victories,
            defeats: defeats,
            bestScore: bestScore,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String key,
            Value<int> matches = const Value.absent(),
            Value<int> victories = const Value.absent(),
            Value<int> defeats = const Value.absent(),
            Value<int> bestScore = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              StatRowsCompanion.insert(
            key: key,
            matches: matches,
            victories: victories,
            defeats: defeats,
            bestScore: bestScore,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$StatRowsTableProcessedTableManager = ProcessedTableManager<
    _$ProgressDatabase,
    $StatRowsTable,
    StatRow,
    $$StatRowsTableFilterComposer,
    $$StatRowsTableOrderingComposer,
    $$StatRowsTableAnnotationComposer,
    $$StatRowsTableCreateCompanionBuilder,
    $$StatRowsTableUpdateCompanionBuilder,
    (StatRow, BaseReferences<_$ProgressDatabase, $StatRowsTable, StatRow>),
    StatRow,
    PrefetchHooks Function()>;
typedef $$AchievementRowsTableCreateCompanionBuilder = AchievementRowsCompanion
    Function({
  required String id,
  Value<int> status,
  Value<int> progress,
  Value<DateTime?> unlockedAt,
  Value<int> rowid,
});
typedef $$AchievementRowsTableUpdateCompanionBuilder = AchievementRowsCompanion
    Function({
  Value<String> id,
  Value<int> status,
  Value<int> progress,
  Value<DateTime?> unlockedAt,
  Value<int> rowid,
});

class $$AchievementRowsTableFilterComposer
    extends Composer<_$ProgressDatabase, $AchievementRowsTable> {
  $$AchievementRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get progress => $composableBuilder(
      column: $table.progress, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get unlockedAt => $composableBuilder(
      column: $table.unlockedAt, builder: (column) => ColumnFilters(column));
}

class $$AchievementRowsTableOrderingComposer
    extends Composer<_$ProgressDatabase, $AchievementRowsTable> {
  $$AchievementRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get progress => $composableBuilder(
      column: $table.progress, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get unlockedAt => $composableBuilder(
      column: $table.unlockedAt, builder: (column) => ColumnOrderings(column));
}

class $$AchievementRowsTableAnnotationComposer
    extends Composer<_$ProgressDatabase, $AchievementRowsTable> {
  $$AchievementRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get progress =>
      $composableBuilder(column: $table.progress, builder: (column) => column);

  GeneratedColumn<DateTime> get unlockedAt => $composableBuilder(
      column: $table.unlockedAt, builder: (column) => column);
}

class $$AchievementRowsTableTableManager extends RootTableManager<
    _$ProgressDatabase,
    $AchievementRowsTable,
    AchievementRow,
    $$AchievementRowsTableFilterComposer,
    $$AchievementRowsTableOrderingComposer,
    $$AchievementRowsTableAnnotationComposer,
    $$AchievementRowsTableCreateCompanionBuilder,
    $$AchievementRowsTableUpdateCompanionBuilder,
    (
      AchievementRow,
      BaseReferences<_$ProgressDatabase, $AchievementRowsTable, AchievementRow>
    ),
    AchievementRow,
    PrefetchHooks Function()> {
  $$AchievementRowsTableTableManager(
      _$ProgressDatabase db, $AchievementRowsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AchievementRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AchievementRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AchievementRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<int> status = const Value.absent(),
            Value<int> progress = const Value.absent(),
            Value<DateTime?> unlockedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AchievementRowsCompanion(
            id: id,
            status: status,
            progress: progress,
            unlockedAt: unlockedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            Value<int> status = const Value.absent(),
            Value<int> progress = const Value.absent(),
            Value<DateTime?> unlockedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AchievementRowsCompanion.insert(
            id: id,
            status: status,
            progress: progress,
            unlockedAt: unlockedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$AchievementRowsTableProcessedTableManager = ProcessedTableManager<
    _$ProgressDatabase,
    $AchievementRowsTable,
    AchievementRow,
    $$AchievementRowsTableFilterComposer,
    $$AchievementRowsTableOrderingComposer,
    $$AchievementRowsTableAnnotationComposer,
    $$AchievementRowsTableCreateCompanionBuilder,
    $$AchievementRowsTableUpdateCompanionBuilder,
    (
      AchievementRow,
      BaseReferences<_$ProgressDatabase, $AchievementRowsTable, AchievementRow>
    ),
    AchievementRow,
    PrefetchHooks Function()>;
typedef $$UnlockRowsTableCreateCompanionBuilder = UnlockRowsCompanion Function({
  required String id,
  required int kind,
  required int rewardId,
  Value<bool> unlocked,
  Value<DateTime?> unlockedAt,
  Value<int> rowid,
});
typedef $$UnlockRowsTableUpdateCompanionBuilder = UnlockRowsCompanion Function({
  Value<String> id,
  Value<int> kind,
  Value<int> rewardId,
  Value<bool> unlocked,
  Value<DateTime?> unlockedAt,
  Value<int> rowid,
});

class $$UnlockRowsTableFilterComposer
    extends Composer<_$ProgressDatabase, $UnlockRowsTable> {
  $$UnlockRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get kind => $composableBuilder(
      column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get rewardId => $composableBuilder(
      column: $table.rewardId, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get unlocked => $composableBuilder(
      column: $table.unlocked, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get unlockedAt => $composableBuilder(
      column: $table.unlockedAt, builder: (column) => ColumnFilters(column));
}

class $$UnlockRowsTableOrderingComposer
    extends Composer<_$ProgressDatabase, $UnlockRowsTable> {
  $$UnlockRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get kind => $composableBuilder(
      column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get rewardId => $composableBuilder(
      column: $table.rewardId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get unlocked => $composableBuilder(
      column: $table.unlocked, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get unlockedAt => $composableBuilder(
      column: $table.unlockedAt, builder: (column) => ColumnOrderings(column));
}

class $$UnlockRowsTableAnnotationComposer
    extends Composer<_$ProgressDatabase, $UnlockRowsTable> {
  $$UnlockRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get rewardId =>
      $composableBuilder(column: $table.rewardId, builder: (column) => column);

  GeneratedColumn<bool> get unlocked =>
      $composableBuilder(column: $table.unlocked, builder: (column) => column);

  GeneratedColumn<DateTime> get unlockedAt => $composableBuilder(
      column: $table.unlockedAt, builder: (column) => column);
}

class $$UnlockRowsTableTableManager extends RootTableManager<
    _$ProgressDatabase,
    $UnlockRowsTable,
    UnlockRow,
    $$UnlockRowsTableFilterComposer,
    $$UnlockRowsTableOrderingComposer,
    $$UnlockRowsTableAnnotationComposer,
    $$UnlockRowsTableCreateCompanionBuilder,
    $$UnlockRowsTableUpdateCompanionBuilder,
    (
      UnlockRow,
      BaseReferences<_$ProgressDatabase, $UnlockRowsTable, UnlockRow>
    ),
    UnlockRow,
    PrefetchHooks Function()> {
  $$UnlockRowsTableTableManager(_$ProgressDatabase db, $UnlockRowsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UnlockRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UnlockRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UnlockRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<int> kind = const Value.absent(),
            Value<int> rewardId = const Value.absent(),
            Value<bool> unlocked = const Value.absent(),
            Value<DateTime?> unlockedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              UnlockRowsCompanion(
            id: id,
            kind: kind,
            rewardId: rewardId,
            unlocked: unlocked,
            unlockedAt: unlockedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required int kind,
            required int rewardId,
            Value<bool> unlocked = const Value.absent(),
            Value<DateTime?> unlockedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              UnlockRowsCompanion.insert(
            id: id,
            kind: kind,
            rewardId: rewardId,
            unlocked: unlocked,
            unlockedAt: unlockedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$UnlockRowsTableProcessedTableManager = ProcessedTableManager<
    _$ProgressDatabase,
    $UnlockRowsTable,
    UnlockRow,
    $$UnlockRowsTableFilterComposer,
    $$UnlockRowsTableOrderingComposer,
    $$UnlockRowsTableAnnotationComposer,
    $$UnlockRowsTableCreateCompanionBuilder,
    $$UnlockRowsTableUpdateCompanionBuilder,
    (
      UnlockRow,
      BaseReferences<_$ProgressDatabase, $UnlockRowsTable, UnlockRow>
    ),
    UnlockRow,
    PrefetchHooks Function()>;
typedef $$ChallengeRowsTableCreateCompanionBuilder = ChallengeRowsCompanion
    Function({
  required int chapterIndex,
  required int challengeIndex,
  Value<int> status,
  Value<int> progress,
  Value<DateTime?> completedAt,
  Value<int> rowid,
});
typedef $$ChallengeRowsTableUpdateCompanionBuilder = ChallengeRowsCompanion
    Function({
  Value<int> chapterIndex,
  Value<int> challengeIndex,
  Value<int> status,
  Value<int> progress,
  Value<DateTime?> completedAt,
  Value<int> rowid,
});

class $$ChallengeRowsTableFilterComposer
    extends Composer<_$ProgressDatabase, $ChallengeRowsTable> {
  $$ChallengeRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get chapterIndex => $composableBuilder(
      column: $table.chapterIndex, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get challengeIndex => $composableBuilder(
      column: $table.challengeIndex,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get progress => $composableBuilder(
      column: $table.progress, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get completedAt => $composableBuilder(
      column: $table.completedAt, builder: (column) => ColumnFilters(column));
}

class $$ChallengeRowsTableOrderingComposer
    extends Composer<_$ProgressDatabase, $ChallengeRowsTable> {
  $$ChallengeRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get chapterIndex => $composableBuilder(
      column: $table.chapterIndex,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get challengeIndex => $composableBuilder(
      column: $table.challengeIndex,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get progress => $composableBuilder(
      column: $table.progress, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
      column: $table.completedAt, builder: (column) => ColumnOrderings(column));
}

class $$ChallengeRowsTableAnnotationComposer
    extends Composer<_$ProgressDatabase, $ChallengeRowsTable> {
  $$ChallengeRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get chapterIndex => $composableBuilder(
      column: $table.chapterIndex, builder: (column) => column);

  GeneratedColumn<int> get challengeIndex => $composableBuilder(
      column: $table.challengeIndex, builder: (column) => column);

  GeneratedColumn<int> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get progress =>
      $composableBuilder(column: $table.progress, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt => $composableBuilder(
      column: $table.completedAt, builder: (column) => column);
}

class $$ChallengeRowsTableTableManager extends RootTableManager<
    _$ProgressDatabase,
    $ChallengeRowsTable,
    ChallengeRow,
    $$ChallengeRowsTableFilterComposer,
    $$ChallengeRowsTableOrderingComposer,
    $$ChallengeRowsTableAnnotationComposer,
    $$ChallengeRowsTableCreateCompanionBuilder,
    $$ChallengeRowsTableUpdateCompanionBuilder,
    (
      ChallengeRow,
      BaseReferences<_$ProgressDatabase, $ChallengeRowsTable, ChallengeRow>
    ),
    ChallengeRow,
    PrefetchHooks Function()> {
  $$ChallengeRowsTableTableManager(
      _$ProgressDatabase db, $ChallengeRowsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ChallengeRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ChallengeRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ChallengeRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> chapterIndex = const Value.absent(),
            Value<int> challengeIndex = const Value.absent(),
            Value<int> status = const Value.absent(),
            Value<int> progress = const Value.absent(),
            Value<DateTime?> completedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ChallengeRowsCompanion(
            chapterIndex: chapterIndex,
            challengeIndex: challengeIndex,
            status: status,
            progress: progress,
            completedAt: completedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required int chapterIndex,
            required int challengeIndex,
            Value<int> status = const Value.absent(),
            Value<int> progress = const Value.absent(),
            Value<DateTime?> completedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ChallengeRowsCompanion.insert(
            chapterIndex: chapterIndex,
            challengeIndex: challengeIndex,
            status: status,
            progress: progress,
            completedAt: completedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ChallengeRowsTableProcessedTableManager = ProcessedTableManager<
    _$ProgressDatabase,
    $ChallengeRowsTable,
    ChallengeRow,
    $$ChallengeRowsTableFilterComposer,
    $$ChallengeRowsTableOrderingComposer,
    $$ChallengeRowsTableAnnotationComposer,
    $$ChallengeRowsTableCreateCompanionBuilder,
    $$ChallengeRowsTableUpdateCompanionBuilder,
    (
      ChallengeRow,
      BaseReferences<_$ProgressDatabase, $ChallengeRowsTable, ChallengeRow>
    ),
    ChallengeRow,
    PrefetchHooks Function()>;
typedef $$SyncEventRowsTableCreateCompanionBuilder = SyncEventRowsCompanion
    Function({
  required String idClient,
  required String payloadJson,
  required DateTime createdAt,
  Value<DateTime?> syncedAt,
  Value<int> attempts,
  Value<int> rowid,
});
typedef $$SyncEventRowsTableUpdateCompanionBuilder = SyncEventRowsCompanion
    Function({
  Value<String> idClient,
  Value<String> payloadJson,
  Value<DateTime> createdAt,
  Value<DateTime?> syncedAt,
  Value<int> attempts,
  Value<int> rowid,
});

class $$SyncEventRowsTableFilterComposer
    extends Composer<_$ProgressDatabase, $SyncEventRowsTable> {
  $$SyncEventRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get idClient => $composableBuilder(
      column: $table.idClient, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
      column: $table.syncedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get attempts => $composableBuilder(
      column: $table.attempts, builder: (column) => ColumnFilters(column));
}

class $$SyncEventRowsTableOrderingComposer
    extends Composer<_$ProgressDatabase, $SyncEventRowsTable> {
  $$SyncEventRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get idClient => $composableBuilder(
      column: $table.idClient, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
      column: $table.syncedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get attempts => $composableBuilder(
      column: $table.attempts, builder: (column) => ColumnOrderings(column));
}

class $$SyncEventRowsTableAnnotationComposer
    extends Composer<_$ProgressDatabase, $SyncEventRowsTable> {
  $$SyncEventRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get idClient =>
      $composableBuilder(column: $table.idClient, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
      column: $table.payloadJson, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);
}

class $$SyncEventRowsTableTableManager extends RootTableManager<
    _$ProgressDatabase,
    $SyncEventRowsTable,
    SyncEventRow,
    $$SyncEventRowsTableFilterComposer,
    $$SyncEventRowsTableOrderingComposer,
    $$SyncEventRowsTableAnnotationComposer,
    $$SyncEventRowsTableCreateCompanionBuilder,
    $$SyncEventRowsTableUpdateCompanionBuilder,
    (
      SyncEventRow,
      BaseReferences<_$ProgressDatabase, $SyncEventRowsTable, SyncEventRow>
    ),
    SyncEventRow,
    PrefetchHooks Function()> {
  $$SyncEventRowsTableTableManager(
      _$ProgressDatabase db, $SyncEventRowsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncEventRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncEventRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncEventRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> idClient = const Value.absent(),
            Value<String> payloadJson = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime?> syncedAt = const Value.absent(),
            Value<int> attempts = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncEventRowsCompanion(
            idClient: idClient,
            payloadJson: payloadJson,
            createdAt: createdAt,
            syncedAt: syncedAt,
            attempts: attempts,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String idClient,
            required String payloadJson,
            required DateTime createdAt,
            Value<DateTime?> syncedAt = const Value.absent(),
            Value<int> attempts = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncEventRowsCompanion.insert(
            idClient: idClient,
            payloadJson: payloadJson,
            createdAt: createdAt,
            syncedAt: syncedAt,
            attempts: attempts,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SyncEventRowsTableProcessedTableManager = ProcessedTableManager<
    _$ProgressDatabase,
    $SyncEventRowsTable,
    SyncEventRow,
    $$SyncEventRowsTableFilterComposer,
    $$SyncEventRowsTableOrderingComposer,
    $$SyncEventRowsTableAnnotationComposer,
    $$SyncEventRowsTableCreateCompanionBuilder,
    $$SyncEventRowsTableUpdateCompanionBuilder,
    (
      SyncEventRow,
      BaseReferences<_$ProgressDatabase, $SyncEventRowsTable, SyncEventRow>
    ),
    SyncEventRow,
    PrefetchHooks Function()>;

class $ProgressDatabaseManager {
  final _$ProgressDatabase _db;
  $ProgressDatabaseManager(this._db);
  $$ProfileRowsTableTableManager get profileRows =>
      $$ProfileRowsTableTableManager(_db, _db.profileRows);
  $$StatRowsTableTableManager get statRows =>
      $$StatRowsTableTableManager(_db, _db.statRows);
  $$AchievementRowsTableTableManager get achievementRows =>
      $$AchievementRowsTableTableManager(_db, _db.achievementRows);
  $$UnlockRowsTableTableManager get unlockRows =>
      $$UnlockRowsTableTableManager(_db, _db.unlockRows);
  $$ChallengeRowsTableTableManager get challengeRows =>
      $$ChallengeRowsTableTableManager(_db, _db.challengeRows);
  $$SyncEventRowsTableTableManager get syncEventRows =>
      $$SyncEventRowsTableTableManager(_db, _db.syncEventRows);
}
