import 'package:equatable/equatable.dart';

import 'match_format.dart';
import 'match_status.dart';
import 'player.dart';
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
    this.cleanSweepRuleEnabled = false,
    this.sweepClinchedTeamId,
    this.isTie = false,
    this.format = MatchFormat.pattam,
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

  /// When true, the clean-sweep rematch rule is active for this match: a first-
  /// innings shooter reaching the target before the opponent has batted does
  /// not win outright — the opponent gets one innings to chase a tie.
  final bool cleanSweepRuleEnabled;

  /// While a clean-sweep chase is in progress, the team that swept to the target
  /// (and is being chased). Null in normal play.
  final String? sweepClinchedTeamId;

  /// True when the game ended level under the clean-sweep chase — the fixture
  /// needs a rematch (this game does not count).
  final bool isTie;

  /// Pattam (first to 7) or Murai (fixed number of innings, most points wins).
  final MatchFormat format;

  /// Number of Murai each team bats (3–7). Only meaningful for [MatchFormat.murai].
  final int? muraiCount;

  final BallType? ballType;

  /// When the match is scheduled to start. Null = start now / unscheduled.
  final DateTime? scheduledAt;

  /// Reason shown when the match status is cancelled.
  final String? cancelReason;

  /// Per-player match tallies, keyed `'teamA:3'` (team key : batting-order
  /// index). Points = team points the player's streaks earned, balls = balls
  /// faced, outs = times defended. Updated by [applyBall]; matches played
  /// before these existed simply have empty maps.
  final Map<String, int> playerPoints;
  final Map<String, int> playerBalls;
  final Map<String, int> playerOuts;

  /// Murai innings the match lasts in total (both teams): 2 × [muraiCount].
  int get totalMuraiInnings => 2 * (muraiCount ?? 5);

  /// Team that is batting in [inning] (1-based). Innings alternate starting
  /// with the first shooter chosen at the toss. Null before the toss.
  String? battingTeamForInnings(int inning) {
    final winner = tossWinnerTeamId;
    final shootFirst = tossChoiceShootFirst;
    if (winner == null || shootFirst == null) return null;
    final other = winner == 'teamA' ? 'teamB' : 'teamA';
    final first = shootFirst ? winner : other;
    final second = first == 'teamA' ? 'teamB' : 'teamA';
    return inning.isOdd ? first : second;
  }

  /// The player at [playerIndex] of [teamKey] ('teamA' | 'teamB').
  Player? playerAt(String teamKey, int playerIndex) {
    final players = teamAOrB(teamKey).players;
    return playerIndex >= 0 && playerIndex < players.length
        ? players[playerIndex]
        : null;
  }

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
    bool? cleanSweepRuleEnabled,
    String? sweepClinchedTeamId,
    bool? isTie,
    MatchFormat? format,
    int? muraiCount,
    BallType? ballType,
    DateTime? scheduledAt,
    String? cancelReason,
    Map<String, int>? playerPoints,
    Map<String, int>? playerBalls,
    Map<String, int>? playerOuts,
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
      cleanSweepRuleEnabled:
          cleanSweepRuleEnabled ?? this.cleanSweepRuleEnabled,
      sweepClinchedTeamId: sweepClinchedTeamId ?? this.sweepClinchedTeamId,
      isTie: isTie ?? this.isTie,
      format: format ?? this.format,
      muraiCount: muraiCount ?? this.muraiCount,
      ballType: ballType ?? this.ballType,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      cancelReason: cancelReason ?? this.cancelReason,
      playerPoints: playerPoints ?? this.playerPoints,
      playerBalls: playerBalls ?? this.playerBalls,
      playerOuts: playerOuts ?? this.playerOuts,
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
        cleanSweepRuleEnabled,
        sweepClinchedTeamId,
        isTie,
        format,
        muraiCount,
        ballType,
        scheduledAt,
        cancelReason,
        playerPoints,
        playerBalls,
        playerOuts,
      ];
}
