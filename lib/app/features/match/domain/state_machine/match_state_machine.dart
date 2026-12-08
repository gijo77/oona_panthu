import '../../../../core/constants/app_constants.dart';
import '../entities/ball_event.dart';
import '../entities/ball_outcome.dart';
import '../entities/match_entity.dart';
import '../entities/match_format.dart';
import '../entities/match_status.dart';

/// Result of applying one ball: new match state and the event to persist.
class ApplyBallResult {
  const ApplyBallResult({required this.match, required this.event});
  final MatchEntity match;
  final BallEvent event;
}

/// Pure state machine for one ball.
///
/// Scoring:
///   - 3 consecutive not-defended by the same player = 1 team point (streak resets, cumulative keeps going)
///   - 1 defended ball = player immediately out; next player becomes striker
///   - All 7 players out → swap teams, reset player trackers, carry scores forward (innings++)
///   - Game ends only when a team reaches [AppConstants.pointsToWin] points (no innings limit)
///   - Status alternates innings1 ↔ innings2 each half so routing stays correct
ApplyBallResult applyBall(MatchEntity current, BallOutcome outcome) {
  final core = current.format == MatchFormat.murai
      ? _applyMuraiBall(current, outcome)
      : _applyPattamBall(current, outcome);

  // Per-player tallies, credited to the striker of the team that was batting.
  final e = core.event;
  final key = '${current.battingTeamId}:${e.strikerPlayerIndex}';
  Map<String, int> bump(Map<String, int> m, bool when) =>
      when ? {...m, key: (m[key] ?? 0) + 1} : m;
  return ApplyBallResult(
    match: core.match.copyWith(
      playerBalls: bump(current.playerBalls, true),
      playerPoints: bump(current.playerPoints, e.teamPointAwarded),
      playerOuts: bump(current.playerOuts, e.out),
    ),
    event: e,
  );
}

/// Murai format: each team bats [MatchEntity.muraiCount] innings (one Murai =
/// one innings, ended when all 7 players are out). There is no points target;
/// after the last innings the team with more total points wins and a level
/// score is a draw (`isTie`). Scores carry across innings.
ApplyBallResult _applyMuraiBall(MatchEntity current, BallOutcome outcome) {
  final isNotDefended = outcome.type == BallOutcomeType.notDefended;
  final battingId = current.battingTeamId!;
  final defendingId = current.defendingTeamId!;
  final strikerIdx = current.currentStrikerIndex;
  var outsCount = current.outsCount;
  var teamAScore = current.teamAScore;
  var teamBScore = current.teamBScore;
  final consecutive =
      Map<int, int>.from(current.consecutiveNotDefendedByPlayerIndex);
  final totalConsecutive =
      Map<int, int>.from(current.totalConsecutiveByPlayerIndex);
  var nextStrikerIdx = strikerIdx;
  var pointAwarded = false;
  var out = false;

  if (isNotDefended) {
    consecutive[strikerIdx] = (consecutive[strikerIdx] ?? 0) + 1;
    totalConsecutive[strikerIdx] = (totalConsecutive[strikerIdx] ?? 0) + 1;
    if (consecutive[strikerIdx]! >= AppConstants.consecutiveForPoint) {
      pointAwarded = true;
      consecutive[strikerIdx] = 0;
      if (battingId == 'teamA') {
        teamAScore += 1;
      } else {
        teamBScore += 1;
      }
    }
  } else {
    consecutive[strikerIdx] = 0;
    out = true;
    outsCount += 1;
    nextStrikerIdx = strikerIdx + 1;
  }

  final event = BallEvent(
    strikerPlayerIndex: strikerIdx,
    outcomeNotDefended: isNotDefended,
    teamPointAwarded: pointAwarded,
    out: out,
    timestamp: DateTime.now(),
    innings: current.innings,
  );

  final inningsOver = out && outsCount >= AppConstants.playersPerTeam;
  if (!inningsOver) {
    return ApplyBallResult(
      match: current.copyWith(
        teamAScore: teamAScore,
        teamBScore: teamBScore,
        currentStrikerIndex: nextStrikerIdx,
        outsCount: outsCount,
        consecutiveNotDefendedByPlayerIndex: consecutive,
        totalConsecutiveByPlayerIndex: totalConsecutive,
      ),
      event: event,
    );
  }

  // Final innings of the final Murai → decide the match.
  if (current.innings >= current.totalMuraiInnings) {
    final draw = teamAScore == teamBScore;
    return ApplyBallResult(
      match: current.copyWith(
        status: const MatchStatus(MatchStatusEnum.completed),
        teamAScore: teamAScore,
        teamBScore: teamBScore,
        currentStrikerIndex: nextStrikerIdx,
        outsCount: outsCount,
        consecutiveNotDefendedByPlayerIndex: consecutive,
        totalConsecutiveByPlayerIndex: totalConsecutive,
        winnerTeamId: draw ? null : (teamAScore > teamBScore ? 'teamA' : 'teamB'),
        isTie: draw,
      ),
      event: event,
    );
  }

  // Next Murai: teams swap, counters reset, scores carry forward.
  final nextInnings = current.innings + 1;
  return ApplyBallResult(
    match: current.copyWith(
      status: nextInnings.isOdd
          ? const MatchStatus(MatchStatusEnum.innings1)
          : const MatchStatus(MatchStatusEnum.innings2),
      innings: nextInnings,
      battingTeamId: defendingId,
      defendingTeamId: battingId,
      teamAScore: teamAScore,
      teamBScore: teamBScore,
      currentStrikerIndex: 0,
      outsCount: 0,
      consecutiveNotDefendedByPlayerIndex: {},
      defendedCountByPlayerIndex: {},
      totalConsecutiveByPlayerIndex: {},
    ),
    event: event,
  );
}

ApplyBallResult _applyPattamBall(MatchEntity current, BallOutcome outcome) {
  final isNotDefended = outcome.type == BallOutcomeType.notDefended;
  final battingId = current.battingTeamId!;
  final defendingId = current.defendingTeamId!;
  final strikerIdx = current.currentStrikerIndex;
  var outsCount = current.outsCount;
  var teamAScore = current.teamAScore;
  var teamBScore = current.teamBScore;

  // currentStreak — resets to 0 after every 3 (point awarded)
  var consecutive = Map<int, int>.from(current.consecutiveNotDefendedByPlayerIndex);
  // totalConsecutive — cumulative for the whole innings, never resets
  var totalConsecutive = Map<int, int>.from(current.totalConsecutiveByPlayerIndex);

  var nextStrikerIdx = strikerIdx;
  var teamPointAwarded = false;
  var out = false;

  if (isNotDefended) {
    consecutive[strikerIdx] = (consecutive[strikerIdx] ?? 0) + 1;
    totalConsecutive[strikerIdx] = (totalConsecutive[strikerIdx] ?? 0) + 1;

    if (consecutive[strikerIdx]! >= AppConstants.consecutiveForPoint) {
      teamPointAwarded = true;
      consecutive[strikerIdx] = 0; // reset streak only; totalConsecutive keeps going
      if (battingId == 'teamA') {
        teamAScore += 1;
      } else {
        teamBScore += 1;
      }
    }
  } else {
    // Defended → immediately out
    consecutive[strikerIdx] = 0;
    out = true;
    outsCount += 1;
    nextStrikerIdx = strikerIdx + 1;
  }

  final target = AppConstants.pointsToWin;

  // The event describing this ball, reused by every outcome below.
  final ballEvent = BallEvent(
    strikerPlayerIndex: strikerIdx,
    outcomeNotDefended: isNotDefended,
    teamPointAwarded: teamPointAwarded,
    out: out,
    timestamp: DateTime.now(),
    innings: current.innings,
  );

  // ── Clean-sweep chase in progress ─────────────────────────────────────
  // The sweeper already holds the target; only the chasing (batting) team's
  // progress matters. Reaching the target = tie (rematch); getting all out
  // short of it = sweeper wins. (Only reachable when the rule is enabled.)
  if (current.sweepClinchedTeamId != null) {
    final chaserScore = battingId == 'teamA' ? teamAScore : teamBScore;

    if (chaserScore >= target) {
      return ApplyBallResult(
        match: current.copyWith(
          status: const MatchStatus(MatchStatusEnum.completed),
          teamAScore: teamAScore,
          teamBScore: teamBScore,
          currentStrikerIndex: nextStrikerIdx,
          outsCount: outsCount,
          consecutiveNotDefendedByPlayerIndex: consecutive,
          totalConsecutiveByPlayerIndex: totalConsecutive,
          isTie: true,
        ),
        event: ballEvent,
      );
    }
    if (out && outsCount >= AppConstants.playersPerTeam) {
      return ApplyBallResult(
        match: current.copyWith(
          status: const MatchStatus(MatchStatusEnum.completed),
          teamAScore: teamAScore,
          teamBScore: teamBScore,
          currentStrikerIndex: nextStrikerIdx,
          outsCount: outsCount,
          consecutiveNotDefendedByPlayerIndex: consecutive,
          totalConsecutiveByPlayerIndex: totalConsecutive,
          winnerTeamId: current.sweepClinchedTeamId,
        ),
        event: ballEvent,
      );
    }
    // Chase continues — sweepClinchedTeamId is preserved by copyWith.
    return ApplyBallResult(
      match: current.copyWith(
        teamAScore: teamAScore,
        teamBScore: teamBScore,
        currentStrikerIndex: nextStrikerIdx,
        outsCount: outsCount,
        consecutiveNotDefendedByPlayerIndex: consecutive,
        defendedCountByPlayerIndex: current.defendedCountByPlayerIndex,
        totalConsecutiveByPlayerIndex: totalConsecutive,
      ),
      event: ballEvent,
    );
  }

  // ── Check for winner ──────────────────────────────────────────────────
  String? winnerTeamId = current.winnerTeamId;
  if (teamAScore >= target) winnerTeamId = 'teamA';
  if (teamBScore >= target) winnerTeamId = 'teamB';

  if (winnerTeamId != null) {
    // Clean-sweep rule: the first-innings shooter reached the target before the
    // opponent had batted. Defer the win and give the opponent one innings to
    // chase a tie instead of ending the game outright.
    if (current.cleanSweepRuleEnabled && current.innings == 1) {
      return ApplyBallResult(
        match: current.copyWith(
          status: const MatchStatus(MatchStatusEnum.innings2),
          innings: current.innings + 1,
          battingTeamId: defendingId,
          defendingTeamId: battingId,
          teamAScore: teamAScore,
          teamBScore: teamBScore,
          currentStrikerIndex: 0,
          outsCount: 0,
          consecutiveNotDefendedByPlayerIndex: {},
          defendedCountByPlayerIndex: {},
          totalConsecutiveByPlayerIndex: {},
          winnerTeamId: null,
          sweepClinchedTeamId: winnerTeamId,
        ),
        event: ballEvent,
      );
    }

    // Team reached the target — game over.
    return ApplyBallResult(
      match: current.copyWith(
        status: const MatchStatus(MatchStatusEnum.completed),
        teamAScore: teamAScore,
        teamBScore: teamBScore,
        currentStrikerIndex: nextStrikerIdx,
        outsCount: outsCount,
        consecutiveNotDefendedByPlayerIndex: consecutive,
        totalConsecutiveByPlayerIndex: totalConsecutive,
        winnerTeamId: winnerTeamId,
      ),
      event: ballEvent,
    );
  }

  // ── All players out → next innings ───────────────────────────────────
  // Scores carry forward. Player counters and outs reset. Teams swap.
  // Status cycles innings1 ↔ innings2 so routing is stable.
  if (out && outsCount >= AppConstants.playersPerTeam) {
    final nextInnings = current.innings + 1;
    final nextStatus = nextInnings.isOdd
        ? const MatchStatus(MatchStatusEnum.innings1)
        : const MatchStatus(MatchStatusEnum.innings2);
    return ApplyBallResult(
      match: current.copyWith(
        status: nextStatus,
        innings: nextInnings,
        battingTeamId: defendingId,
        defendingTeamId: battingId,
        teamAScore: teamAScore,
        teamBScore: teamBScore,
        currentStrikerIndex: 0,
        outsCount: 0,
        consecutiveNotDefendedByPlayerIndex: {},
        defendedCountByPlayerIndex: {},
        totalConsecutiveByPlayerIndex: {},
        winnerTeamId: null,
      ),
      event: ballEvent,
    );
  }

  // ── Normal ball ───────────────────────────────────────────────────────
  return ApplyBallResult(
    match: current.copyWith(
      teamAScore: teamAScore,
      teamBScore: teamBScore,
      currentStrikerIndex: nextStrikerIdx,
      outsCount: outsCount,
      consecutiveNotDefendedByPlayerIndex: consecutive,
      defendedCountByPlayerIndex: current.defendedCountByPlayerIndex,
      totalConsecutiveByPlayerIndex: totalConsecutive,
    ),
    event: ballEvent,
  );
}
