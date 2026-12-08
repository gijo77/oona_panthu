import '../../domain/entities/match_entity.dart';
import '../../domain/entities/match_format.dart';
import '../../domain/entities/match_status.dart';
import 'team_model.dart';

class MatchModel {
  const MatchModel({
    required this.id,
    required this.createdBy,
    required this.teamA,
    required this.teamB,
    required this.status,
    this.tossWinnerTeamId,
    this.tossChoiceShootFirst,
    this.battingTeamId,
    this.defendingTeamId,
    this.teamAScore = 0,
    this.teamBScore = 0,
    this.currentStrikerIndex = 0,
    this.outsCount = 0,
    this.innings = 1,
    this.consecutiveNotDefendedByPlayerIndex = const {},
    this.defendedCountByPlayerIndex = const {},
    this.totalConsecutiveByPlayerIndex = const {},
    this.winnerTeamId,
    this.createdAt,
    this.teamAId,
    this.teamBId,
    this.tournamentId,
    this.fixtureId,
    this.cleanSweepRuleEnabled = false,
    this.sweepClinchedTeamId,
    this.isTie = false,
    this.format = 'pattam',
    this.muraiCount,
    this.ballType,
    this.scheduledAt,
    this.cancelReason,
    this.playerPoints = const {},
    this.playerBalls = const {},
    this.playerOuts = const {},
  });
  final String id;
  final String createdBy;
  final TeamModel teamA;
  final TeamModel teamB;
  final String status;
  final String? tossWinnerTeamId;
  final bool? tossChoiceShootFirst;
  final String? battingTeamId;
  final String? defendingTeamId;
  final int teamAScore;
  final int teamBScore;
  final int currentStrikerIndex;
  final int outsCount;
  final int innings;
  final Map<String, int> consecutiveNotDefendedByPlayerIndex;
  final Map<String, int> defendedCountByPlayerIndex;
  final Map<String, int> totalConsecutiveByPlayerIndex;
  final String? winnerTeamId;
  final DateTime? createdAt;
  final String? teamAId;
  final String? teamBId;
  final String? tournamentId;
  final String? fixtureId;
  final bool cleanSweepRuleEnabled;
  final String? sweepClinchedTeamId;
  final bool isTie;
  final String format;
  final int? muraiCount;
  final String? ballType;
  final DateTime? scheduledAt;
  final String? cancelReason;
  final Map<String, int> playerPoints;
  final Map<String, int> playerBalls;
  final Map<String, int> playerOuts;

  static MatchStatusEnum _statusFromString(String s) {
    switch (s) {
      case 'created':
        return MatchStatusEnum.created;
      case 'toss':
        return MatchStatusEnum.toss;
      case 'innings1':
        return MatchStatusEnum.innings1;
      case 'innings2':
        return MatchStatusEnum.innings2;
      case 'completed':
        return MatchStatusEnum.completed;
      case 'paused':
        return MatchStatusEnum.paused;
      case 'cancelled':
        return MatchStatusEnum.cancelled;
      default:
        return MatchStatusEnum.created;
    }
  }

  static String _statusToString(MatchStatusEnum e) {
    switch (e) {
      case MatchStatusEnum.created:
        return 'created';
      case MatchStatusEnum.toss:
        return 'toss';
      case MatchStatusEnum.innings1:
        return 'innings1';
      case MatchStatusEnum.innings2:
        return 'innings2';
      case MatchStatusEnum.completed:
        return 'completed';
      case MatchStatusEnum.paused:
        return 'paused';
      case MatchStatusEnum.cancelled:
        return 'cancelled';
    }
  }

  static Map<String, int> _intMap(Object? raw) => {
        for (final e in (raw as Map<String, dynamic>? ?? const {}).entries)
          e.key: (e.value as num).toInt(),
      };

  factory MatchModel.fromJson(Map<String, dynamic> json) {
    final con = json['consecutiveNotDefendedByPlayerIndex'] as Map<String, dynamic>? ?? {};
    final def = json['defendedCountByPlayerIndex'] as Map<String, dynamic>? ?? {};
    final tot = json['totalConsecutiveByPlayerIndex'] as Map<String, dynamic>? ?? {};
    final createdAt = json['createdAt'];
    return MatchModel(
      id: json['id'] as String,
      createdBy: json['createdBy'] as String,
      teamA: TeamModel.fromJson(json['teamA'] as Map<String, dynamic>),
      teamB: TeamModel.fromJson(json['teamB'] as Map<String, dynamic>),
      status: json['status'] as String,
      tossWinnerTeamId: json['tossWinnerTeamId'] as String?,
      tossChoiceShootFirst: json['tossChoiceShootFirst'] as bool?,
      battingTeamId: json['battingTeamId'] as String?,
      defendingTeamId: json['defendingTeamId'] as String?,
      teamAScore: (json['teamAScore'] as num?)?.toInt() ?? 0,
      teamBScore: (json['teamBScore'] as num?)?.toInt() ?? 0,
      currentStrikerIndex: (json['currentStrikerIndex'] as num?)?.toInt() ?? 0,
      outsCount: (json['outsCount'] as num?)?.toInt() ?? 0,
      innings: (json['innings'] as num?)?.toInt() ?? 1,
      consecutiveNotDefendedByPlayerIndex: con.map((k, v) => MapEntry(k, (v is int) ? v : (v as num).toInt())),
      defendedCountByPlayerIndex: def.map((k, v) => MapEntry(k, (v is int) ? v : (v as num).toInt())),
      totalConsecutiveByPlayerIndex: tot.map((k, v) => MapEntry(k, (v is int) ? v : (v as num).toInt())),
      winnerTeamId: json['winnerTeamId'] as String?,
      createdAt: createdAt != null ? DateTime.tryParse(createdAt as String) : null,
      teamAId: json['teamAId'] as String?,
      teamBId: json['teamBId'] as String?,
      tournamentId: json['tournamentId'] as String?,
      fixtureId: json['fixtureId'] as String?,
      cleanSweepRuleEnabled: json['cleanSweepRuleEnabled'] as bool? ?? false,
      sweepClinchedTeamId: json['sweepClinchedTeamId'] as String?,
      isTie: json['isTie'] as bool? ?? false,
      format: (json['format'] as String?) ?? 'pattam',
      muraiCount: (json['muraiCount'] as num?)?.toInt(),
      ballType: json['ballType'] as String?,
      scheduledAt: json['scheduledAt'] != null
          ? DateTime.tryParse(json['scheduledAt'] as String)
          : null,
      cancelReason: json['cancelReason'] as String?,
      playerPoints: _intMap(json['playerPoints']),
      playerBalls: _intMap(json['playerBalls']),
      playerOuts: _intMap(json['playerOuts']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'createdBy': createdBy,
      'teamA': teamA.toJson(),
      'teamB': teamB.toJson(),
      'status': status,
      if (tossWinnerTeamId != null) 'tossWinnerTeamId': tossWinnerTeamId,
      if (tossChoiceShootFirst != null) 'tossChoiceShootFirst': tossChoiceShootFirst,
      if (battingTeamId != null) 'battingTeamId': battingTeamId,
      if (defendingTeamId != null) 'defendingTeamId': defendingTeamId,
      'teamAScore': teamAScore,
      'teamBScore': teamBScore,
      'currentStrikerIndex': currentStrikerIndex,
      'outsCount': outsCount,
      'innings': innings,
      'consecutiveNotDefendedByPlayerIndex': consecutiveNotDefendedByPlayerIndex.map((k, v) => MapEntry(k.toString(), v)),
      'defendedCountByPlayerIndex': defendedCountByPlayerIndex.map((k, v) => MapEntry(k.toString(), v)),
      'totalConsecutiveByPlayerIndex': totalConsecutiveByPlayerIndex.map((k, v) => MapEntry(k.toString(), v)),
      if (winnerTeamId != null) 'winnerTeamId': winnerTeamId,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      if (teamAId != null) 'teamAId': teamAId,
      if (teamBId != null) 'teamBId': teamBId,
      if (tournamentId != null) 'tournamentId': tournamentId,
      if (fixtureId != null) 'fixtureId': fixtureId,
      if (cleanSweepRuleEnabled) 'cleanSweepRuleEnabled': cleanSweepRuleEnabled,
      if (sweepClinchedTeamId != null)
        'sweepClinchedTeamId': sweepClinchedTeamId,
      if (isTie) 'isTie': isTie,
      if (format != 'pattam') 'format': format,
      if (muraiCount != null) 'muraiCount': muraiCount,
      if (ballType != null) 'ballType': ballType,
      if (scheduledAt != null) 'scheduledAt': scheduledAt!.toIso8601String(),
      if (cancelReason != null) 'cancelReason': cancelReason,
      if (playerPoints.isNotEmpty) 'playerPoints': playerPoints,
      if (playerBalls.isNotEmpty) 'playerBalls': playerBalls,
      if (playerOuts.isNotEmpty) 'playerOuts': playerOuts,
    };
  }

  MatchEntity toEntity() {
    final conMap = consecutiveNotDefendedByPlayerIndex.map((k, v) => MapEntry(int.tryParse(k) ?? 0, v));
    final defMap = defendedCountByPlayerIndex.map((k, v) => MapEntry(int.tryParse(k) ?? 0, v));
    final totMap = totalConsecutiveByPlayerIndex.map((k, v) => MapEntry(int.tryParse(k) ?? 0, v));
    return MatchEntity(
      id: id,
      createdBy: createdBy,
      teamA: teamA.toEntity(),
      teamB: teamB.toEntity(),
      status: MatchStatus(_statusFromString(status)),
      tossWinnerTeamId: tossWinnerTeamId,
      tossChoiceShootFirst: tossChoiceShootFirst,
      battingTeamId: battingTeamId,
      defendingTeamId: defendingTeamId,
      teamAScore: teamAScore,
      teamBScore: teamBScore,
      currentStrikerIndex: currentStrikerIndex,
      outsCount: outsCount,
      innings: innings,
      consecutiveNotDefendedByPlayerIndex: conMap,
      defendedCountByPlayerIndex: defMap,
      totalConsecutiveByPlayerIndex: totMap,
      winnerTeamId: winnerTeamId,
      createdAt: createdAt,
      teamAId: teamAId,
      teamBId: teamBId,
      tournamentId: tournamentId,
      fixtureId: fixtureId,
      cleanSweepRuleEnabled: cleanSweepRuleEnabled,
      sweepClinchedTeamId: sweepClinchedTeamId,
      isTie: isTie,
      format: MatchFormat.fromString(format),
      muraiCount: muraiCount,
      ballType: BallType.fromString(ballType),
      scheduledAt: scheduledAt,
      cancelReason: cancelReason,
      playerPoints: playerPoints,
      playerBalls: playerBalls,
      playerOuts: playerOuts,
    );
  }

  static MatchModel fromEntity(MatchEntity e) {
    final con = e.consecutiveNotDefendedByPlayerIndex.map((k, v) => MapEntry(k.toString(), v));
    final def = e.defendedCountByPlayerIndex.map((k, v) => MapEntry(k.toString(), v));
    final tot = e.totalConsecutiveByPlayerIndex.map((k, v) => MapEntry(k.toString(), v));
    return MatchModel(
      id: e.id,
      createdBy: e.createdBy,
      teamA: TeamModel.fromEntity(e.teamA),
      teamB: TeamModel.fromEntity(e.teamB),
      status: _statusToString(e.status.value),
      tossWinnerTeamId: e.tossWinnerTeamId,
      tossChoiceShootFirst: e.tossChoiceShootFirst,
      battingTeamId: e.battingTeamId,
      defendingTeamId: e.defendingTeamId,
      teamAScore: e.teamAScore,
      teamBScore: e.teamBScore,
      currentStrikerIndex: e.currentStrikerIndex,
      outsCount: e.outsCount,
      innings: e.innings,
      consecutiveNotDefendedByPlayerIndex: con,
      defendedCountByPlayerIndex: def,
      totalConsecutiveByPlayerIndex: tot,
      winnerTeamId: e.winnerTeamId,
      createdAt: e.createdAt,
      teamAId: e.teamAId,
      teamBId: e.teamBId,
      tournamentId: e.tournamentId,
      fixtureId: e.fixtureId,
      cleanSweepRuleEnabled: e.cleanSweepRuleEnabled,
      sweepClinchedTeamId: e.sweepClinchedTeamId,
      isTie: e.isTie,
      format: e.format.name,
      muraiCount: e.muraiCount,
      ballType: e.ballType?.name,
      scheduledAt: e.scheduledAt,
      cancelReason: e.cancelReason,
      playerPoints: e.playerPoints,
      playerBalls: e.playerBalls,
      playerOuts: e.playerOuts,
    );
  }
}
