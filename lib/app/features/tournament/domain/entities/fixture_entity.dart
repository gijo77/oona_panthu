import 'package:equatable/equatable.dart';

class FixtureEntity extends Equatable {
  const FixtureEntity({
    required this.id,
    required this.tournamentId,
    required this.teamAName,
    required this.teamBName,
    this.matchId,
    this.completed = false,
    this.winnerTeamName,
    this.teamAScore,
    this.teamBScore,
  });

  final String id;
  final String tournamentId;
  final String teamAName;
  final String teamBName;
  final String? matchId;
  final bool completed;
  final String? winnerTeamName;
  final int? teamAScore;
  final int? teamBScore;

  FixtureEntity copyWith({
    String? id,
    String? tournamentId,
    String? teamAName,
    String? teamBName,
    String? matchId,
    bool? completed,
    String? winnerTeamName,
    int? teamAScore,
    int? teamBScore,
  }) {
    return FixtureEntity(
      id: id ?? this.id,
      tournamentId: tournamentId ?? this.tournamentId,
      teamAName: teamAName ?? this.teamAName,
      teamBName: teamBName ?? this.teamBName,
      matchId: matchId ?? this.matchId,
      completed: completed ?? this.completed,
      winnerTeamName: winnerTeamName ?? this.winnerTeamName,
      teamAScore: teamAScore ?? this.teamAScore,
      teamBScore: teamBScore ?? this.teamBScore,
    );
  }

  @override
  List<Object?> get props => [
        id,
        tournamentId,
        teamAName,
        teamBName,
        matchId,
        completed,
        winnerTeamName,
        teamAScore,
        teamBScore,
      ];
}
