import 'package:equatable/equatable.dart';

/// Which slot of a downstream fixture a winner/loser feeds into.
enum FixtureSide { a, b }

// Sentinel so copyWith can distinguish "pass null explicitly" from "keep existing".
const Object _sentinel = Object();

class FixtureEntity extends Equatable {
  const FixtureEntity({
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

  /// Team in slot A. Empty string `""` means TBD (winner of an earlier fixture not yet played).
  final String teamAName;

  /// Team in slot B. Empty string `""` means TBD.
  final String teamBName;

  /// Firestore document IDs of the teams. Populated for fixtures where teams
  /// are known at bracket-creation time; null for future-round TBD slots.
  final String? teamAId;
  final String? teamBId;

  /// 1-indexed knockout round. Round-robin fixtures all use `round = 1`.
  final int round;

  /// 0-indexed position within the round.
  final int slotIndex;

  /// True for the 3rd-place playoff (parallel to the final).
  final bool isThirdPlace;

  /// Fixture this winner should be written into. Null for the final, the
  /// 3rd-place playoff, and round-robin fixtures.
  final String? winnerNextFixtureId;
  final FixtureSide? winnerNextSide;

  /// Fixture this loser should be written into. Set only for semi-finals when
  /// a 3rd-place playoff exists; null otherwise.
  final String? loserNextFixtureId;
  final FixtureSide? loserNextSide;

  /// The currently-active game for this fixture (in progress or awaiting toss).
  /// Cleared to null between games of a series. For single-game fixtures it is
  /// the one and only match.
  final String? matchId;
  final bool completed;
  final String? winnerTeamName;
  final int? teamAScore;
  final int? teamBScore;

  /// Best-of series tally: games won by each slot. Both 0 for single-game
  /// fixtures (which use [completed] + [winnerTeamName] directly).
  final int gamesWonA;
  final int gamesWonB;

  /// Match ids of every game played in this series, in order (history).
  final List<String> gameMatchIds;

  /// When this match is scheduled to be played. Used by the bracket-schedule
  /// view to print a date/time next to each pairing. Null = unscheduled.
  final DateTime? scheduledAt;

  /// Ground / court the match is played at. Null = unspecified.
  final String? venue;

  /// Free-text organiser note (e.g. "walkover", "rescheduled"). Null = none.
  final String? notes;

  /// True when both slots are filled (i.e., both feeder fixtures are completed).
  bool get isReady => teamAName.isNotEmpty && teamBName.isNotEmpty;

  String? get loserTeamName {
    if (!completed || winnerTeamName == null) return null;
    return winnerTeamName == teamAName ? teamBName : teamAName;
  }

  FixtureEntity copyWith({
    String? id,
    String? tournamentId,
    String? teamAName,
    String? teamBName,
    Object? teamAId = _sentinel,
    Object? teamBId = _sentinel,
    int? round,
    int? slotIndex,
    bool? isThirdPlace,
    String? winnerNextFixtureId,
    FixtureSide? winnerNextSide,
    String? loserNextFixtureId,
    FixtureSide? loserNextSide,
    Object? matchId = _sentinel,
    bool? completed,
    String? winnerTeamName,
    int? teamAScore,
    int? teamBScore,
    Object? scheduledAt = _sentinel,
    Object? venue = _sentinel,
    Object? notes = _sentinel,
    int? gamesWonA,
    int? gamesWonB,
    List<String>? gameMatchIds,
  }) {
    return FixtureEntity(
      id: id ?? this.id,
      tournamentId: tournamentId ?? this.tournamentId,
      teamAName: teamAName ?? this.teamAName,
      teamBName: teamBName ?? this.teamBName,
      teamAId: teamAId == _sentinel ? this.teamAId : teamAId as String?,
      teamBId: teamBId == _sentinel ? this.teamBId : teamBId as String?,
      round: round ?? this.round,
      slotIndex: slotIndex ?? this.slotIndex,
      isThirdPlace: isThirdPlace ?? this.isThirdPlace,
      winnerNextFixtureId: winnerNextFixtureId ?? this.winnerNextFixtureId,
      winnerNextSide: winnerNextSide ?? this.winnerNextSide,
      loserNextFixtureId: loserNextFixtureId ?? this.loserNextFixtureId,
      loserNextSide: loserNextSide ?? this.loserNextSide,
      matchId: matchId == _sentinel ? this.matchId : matchId as String?,
      completed: completed ?? this.completed,
      winnerTeamName: winnerTeamName ?? this.winnerTeamName,
      teamAScore: teamAScore ?? this.teamAScore,
      teamBScore: teamBScore ?? this.teamBScore,
      scheduledAt:
          scheduledAt == _sentinel ? this.scheduledAt : scheduledAt as DateTime?,
      venue: venue == _sentinel ? this.venue : venue as String?,
      notes: notes == _sentinel ? this.notes : notes as String?,
      gamesWonA: gamesWonA ?? this.gamesWonA,
      gamesWonB: gamesWonB ?? this.gamesWonB,
      gameMatchIds: gameMatchIds ?? this.gameMatchIds,
    );
  }

  @override
  List<Object?> get props => [
        id,
        tournamentId,
        teamAName,
        teamBName,
        teamAId,
        teamBId,
        round,
        slotIndex,
        isThirdPlace,
        winnerNextFixtureId,
        winnerNextSide,
        loserNextFixtureId,
        loserNextSide,
        matchId,
        completed,
        winnerTeamName,
        teamAScore,
        teamBScore,
        scheduledAt,
        venue,
        notes,
        gamesWonA,
        gamesWonB,
        gameMatchIds,
      ];
}
