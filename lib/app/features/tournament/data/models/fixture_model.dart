import '../../domain/entities/fixture_entity.dart';

class FixtureModel {
  const FixtureModel({
    required this.id,
    required this.tournamentId,
    required this.teamAName,
    required this.teamBName,
    this.teamAId,
    this.teamBId,
    this.round = 1,
    this.slotIndex = 0,
    this.isThirdPlace = false,
    this.winnerNextFixtureId,
    this.winnerNextSide,
    this.loserNextFixtureId,
    this.loserNextSide,
    this.matchId,
    this.completed = false,
    this.winnerTeamName,
    this.teamAScore,
    this.teamBScore,
    this.scheduledAt,
    this.venue,
    this.notes,
    this.gamesWonA = 0,
    this.gamesWonB = 0,
    this.gameMatchIds = const [],
  });

  final String id;
  final String tournamentId;
  final String teamAName;
  final String teamBName;
  final String? teamAId;
  final String? teamBId;
  final int round;
  final int slotIndex;
  final bool isThirdPlace;
  final String? winnerNextFixtureId;
  final String? winnerNextSide; // "A" | "B"
  final String? loserNextFixtureId;
  final String? loserNextSide;
  final String? matchId;
  final bool completed;
  final String? winnerTeamName;
  final int? teamAScore;
  final int? teamBScore;
  final DateTime? scheduledAt;
  final String? venue;
  final String? notes;
  final int gamesWonA;
  final int gamesWonB;
  final List<String> gameMatchIds;

  static FixtureSide? _sideFromString(String? s) {
    if (s == null) return null;
    return s == 'A' ? FixtureSide.a : FixtureSide.b;
  }

  static String? _sideToString(FixtureSide? s) {
    if (s == null) return null;
    return s == FixtureSide.a ? 'A' : 'B';
  }

  factory FixtureModel.fromJson(Map<String, dynamic> json) => FixtureModel(
        id: json['id'] as String? ?? '',
        tournamentId: json['tournamentId'] as String? ?? '',
        teamAName: json['teamAName'] as String? ?? '',
        teamBName: json['teamBName'] as String? ?? '',
        teamAId: json['teamAId'] as String?,
        teamBId: json['teamBId'] as String?,
        round: (json['round'] as num?)?.toInt() ?? 1,
        slotIndex: (json['slotIndex'] as num?)?.toInt() ?? 0,
        isThirdPlace: json['isThirdPlace'] as bool? ?? false,
        winnerNextFixtureId: json['winnerNextFixtureId'] as String?,
        winnerNextSide: json['winnerNextSide'] as String?,
        loserNextFixtureId: json['loserNextFixtureId'] as String?,
        loserNextSide: json['loserNextSide'] as String?,
        matchId: json['matchId'] as String?,
        completed: json['completed'] as bool? ?? false,
        winnerTeamName: json['winnerTeamName'] as String?,
        teamAScore: (json['teamAScore'] as num?)?.toInt(),
        teamBScore: (json['teamBScore'] as num?)?.toInt(),
        scheduledAt: json['scheduledAt'] != null
            ? DateTime.tryParse(json['scheduledAt'] as String)
            : null,
        venue: json['venue'] as String?,
        notes: json['notes'] as String?,
        gamesWonA: (json['gamesWonA'] as num?)?.toInt() ?? 0,
        gamesWonB: (json['gamesWonB'] as num?)?.toInt() ?? 0,
        gameMatchIds: (json['gameMatchIds'] as List<dynamic>? ?? [])
            .map((e) => e as String)
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'tournamentId': tournamentId,
        'teamAName': teamAName,
        'teamBName': teamBName,
        if (teamAId != null) 'teamAId': teamAId,
        if (teamBId != null) 'teamBId': teamBId,
        'round': round,
        'slotIndex': slotIndex,
        'isThirdPlace': isThirdPlace,
        if (winnerNextFixtureId != null)
          'winnerNextFixtureId': winnerNextFixtureId,
        if (winnerNextSide != null) 'winnerNextSide': winnerNextSide,
        if (loserNextFixtureId != null)
          'loserNextFixtureId': loserNextFixtureId,
        if (loserNextSide != null) 'loserNextSide': loserNextSide,
        // These are written even when null so a Firestore `update()` can clear
        // them (e.g. clearing the active game between series games, or clearing
        // a schedule). Omitting a key leaves the existing field untouched.
        'matchId': matchId,
        'completed': completed,
        if (winnerTeamName != null) 'winnerTeamName': winnerTeamName,
        if (teamAScore != null) 'teamAScore': teamAScore,
        if (teamBScore != null) 'teamBScore': teamBScore,
        'scheduledAt': scheduledAt?.toIso8601String(),
        'venue': venue,
        'notes': notes,
        if (gamesWonA != 0) 'gamesWonA': gamesWonA,
        if (gamesWonB != 0) 'gamesWonB': gamesWonB,
        if (gameMatchIds.isNotEmpty) 'gameMatchIds': gameMatchIds,
      };

  FixtureEntity toEntity() => FixtureEntity(
        id: id,
        tournamentId: tournamentId,
        teamAName: teamAName,
        teamBName: teamBName,
        teamAId: teamAId,
        teamBId: teamBId,
        round: round,
        slotIndex: slotIndex,
        isThirdPlace: isThirdPlace,
        winnerNextFixtureId: winnerNextFixtureId,
        winnerNextSide: _sideFromString(winnerNextSide),
        loserNextFixtureId: loserNextFixtureId,
        loserNextSide: _sideFromString(loserNextSide),
        matchId: matchId,
        completed: completed,
        winnerTeamName: winnerTeamName,
        teamAScore: teamAScore,
        teamBScore: teamBScore,
        scheduledAt: scheduledAt,
        venue: venue,
        notes: notes,
        gamesWonA: gamesWonA,
        gamesWonB: gamesWonB,
        gameMatchIds: gameMatchIds,
      );

  static FixtureModel fromEntity(FixtureEntity e) => FixtureModel(
        id: e.id,
        tournamentId: e.tournamentId,
        teamAName: e.teamAName,
        teamBName: e.teamBName,
        teamAId: e.teamAId,
        teamBId: e.teamBId,
        round: e.round,
        slotIndex: e.slotIndex,
        isThirdPlace: e.isThirdPlace,
        winnerNextFixtureId: e.winnerNextFixtureId,
        winnerNextSide: _sideToString(e.winnerNextSide),
        loserNextFixtureId: e.loserNextFixtureId,
        loserNextSide: _sideToString(e.loserNextSide),
        matchId: e.matchId,
        completed: e.completed,
        winnerTeamName: e.winnerTeamName,
        teamAScore: e.teamAScore,
        teamBScore: e.teamBScore,
        scheduledAt: e.scheduledAt,
        venue: e.venue,
        notes: e.notes,
        gamesWonA: e.gamesWonA,
        gamesWonB: e.gamesWonB,
        gameMatchIds: e.gameMatchIds,
      );
}
