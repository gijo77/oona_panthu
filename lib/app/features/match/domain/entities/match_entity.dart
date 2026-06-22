import 'package:equatable/equatable.dart';

import 'match_status.dart';
import 'team.dart';

class MatchEntity extends Equatable {
  const MatchEntity({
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
  });

  final String id;
  final String createdBy;
  final Team teamA;
  final Team teamB;
  final MatchStatus status;
  final String? tossWinnerTeamId; // 'teamA' | 'teamB'
  final bool? tossChoiceShootFirst; // true = chose to shoot first
  final String? battingTeamId;
  final String? defendingTeamId;
  final int teamAScore;
  final int teamBScore;
  final int currentStrikerIndex;
  final int outsCount;
  final int innings;
  final Map<int, int> consecutiveNotDefendedByPlayerIndex;
  final Map<int, int> defendedCountByPlayerIndex;
  final Map<int, int> totalConsecutiveByPlayerIndex;
  final String? winnerTeamId;
  final DateTime? createdAt;
  final String? teamAId;
  final String? teamBId;
  /// Set when this match was created from a tournament fixture.
  final String? tournamentId;
  final String? fixtureId;

  int get pointsToWin => 7;

  Team teamAOrB(String id) => id == 'teamA' ? teamA : teamB;

  int get battingScore =>
      battingTeamId == 'teamA' ? teamAScore : teamBScore;

  int get defendingScore =>
      defendingTeamId == 'teamA' ? teamAScore : teamBScore;

  MatchEntity copyWith({
    String? id,
    String? createdBy,
    Team? teamA,
    Team? teamB,
    MatchStatus? status,
    String? tossWinnerTeamId,
    bool? tossChoiceShootFirst,
    String? battingTeamId,
    String? defendingTeamId,
    int? teamAScore,
    int? teamBScore,
    int? currentStrikerIndex,
    int? outsCount,
    int? innings,
    Map<int, int>? consecutiveNotDefendedByPlayerIndex,
    Map<int, int>? defendedCountByPlayerIndex,
    Map<int, int>? totalConsecutiveByPlayerIndex,
    String? winnerTeamId,
    DateTime? createdAt,
    String? teamAId,
    String? teamBId,
    String? tournamentId,
    String? fixtureId,
  }) {
    return MatchEntity(
      id: id ?? this.id,
      createdBy: createdBy ?? this.createdBy,
      teamA: teamA ?? this.teamA,
      teamB: teamB ?? this.teamB,
      status: status ?? this.status,
      tossWinnerTeamId: tossWinnerTeamId ?? this.tossWinnerTeamId,
      tossChoiceShootFirst: tossChoiceShootFirst ?? this.tossChoiceShootFirst,
      battingTeamId: battingTeamId ?? this.battingTeamId,
      defendingTeamId: defendingTeamId ?? this.defendingTeamId,
      teamAScore: teamAScore ?? this.teamAScore,
      teamBScore: teamBScore ?? this.teamBScore,
      currentStrikerIndex: currentStrikerIndex ?? this.currentStrikerIndex,
      outsCount: outsCount ?? this.outsCount,
      innings: innings ?? this.innings,
      consecutiveNotDefendedByPlayerIndex:
          consecutiveNotDefendedByPlayerIndex ?? this.consecutiveNotDefendedByPlayerIndex,
      defendedCountByPlayerIndex:
          defendedCountByPlayerIndex ?? this.defendedCountByPlayerIndex,
      totalConsecutiveByPlayerIndex:
          totalConsecutiveByPlayerIndex ?? this.totalConsecutiveByPlayerIndex,
      winnerTeamId: winnerTeamId ?? this.winnerTeamId,
      createdAt: createdAt ?? this.createdAt,
      teamAId: teamAId ?? this.teamAId,
      teamBId: teamBId ?? this.teamBId,
      tournamentId: tournamentId ?? this.tournamentId,
      fixtureId: fixtureId ?? this.fixtureId,
    );
  }

  @override
  List<Object?> get props => [
        id,
        createdBy,
        teamA,
        teamB,
        status,
        tossWinnerTeamId,
        tossChoiceShootFirst,
        battingTeamId,
        defendingTeamId,
        teamAScore,
        teamBScore,
        currentStrikerIndex,
        outsCount,
        innings,
        consecutiveNotDefendedByPlayerIndex,
        defendedCountByPlayerIndex,
        totalConsecutiveByPlayerIndex,
        winnerTeamId,
        createdAt,
        teamAId,
        teamBId,
        tournamentId,
        fixtureId,
      ];
}
