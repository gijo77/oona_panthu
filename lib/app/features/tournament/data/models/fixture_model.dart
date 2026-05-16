import '../../domain/entities/fixture_entity.dart';

class FixtureModel {
  const FixtureModel({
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

  factory FixtureModel.fromJson(Map<String, dynamic> json) => FixtureModel(
        id: json['id'] as String? ?? '',
        tournamentId: json['tournamentId'] as String? ?? '',
        teamAName: json['teamAName'] as String? ?? '',
        teamBName: json['teamBName'] as String? ?? '',
        matchId: json['matchId'] as String?,
        completed: json['completed'] as bool? ?? false,
        winnerTeamName: json['winnerTeamName'] as String?,
        teamAScore: (json['teamAScore'] as num?)?.toInt(),
        teamBScore: (json['teamBScore'] as num?)?.toInt(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'tournamentId': tournamentId,
        'teamAName': teamAName,
        'teamBName': teamBName,
        if (matchId != null) 'matchId': matchId,
        'completed': completed,
        if (winnerTeamName != null) 'winnerTeamName': winnerTeamName,
        if (teamAScore != null) 'teamAScore': teamAScore,
        if (teamBScore != null) 'teamBScore': teamBScore,
      };

  FixtureEntity toEntity() => FixtureEntity(
        id: id,
        tournamentId: tournamentId,
        teamAName: teamAName,
        teamBName: teamBName,
        matchId: matchId,
        completed: completed,
        winnerTeamName: winnerTeamName,
        teamAScore: teamAScore,
        teamBScore: teamBScore,
      );

  static FixtureModel fromEntity(FixtureEntity e) => FixtureModel(
        id: e.id,
        tournamentId: e.tournamentId,
        teamAName: e.teamAName,
        teamBName: e.teamBName,
        matchId: e.matchId,
        completed: e.completed,
        winnerTeamName: e.winnerTeamName,
        teamAScore: e.teamAScore,
        teamBScore: e.teamBScore,
      );
}
