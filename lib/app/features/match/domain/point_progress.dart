import '../../../core/constants/app_constants.dart';
import 'entities/ball_event.dart';

/// Which of the 7 named points was being contested when a ball was thrown, and
/// which ball of that point (1..[AppConstants.consecutiveForPoint]) it was.
///
/// [ballInPoint] is null for a defended ball — a defended ball ends that
/// player's innings-turn rather than progressing a streak.
class PointProgress {
  const PointProgress({required this.pointNumber, required this.ballInPoint});

  /// 1-indexed point number (1..[AppConstants.pointsToWin]).
  final int pointNumber;

  /// 1-indexed ball-within-the-point, or null for a defended ball.
  final int? ballInPoint;
}

/// One ball inside a [PointGroup]: the raw event, its point/ball position, and
/// the resolved striker name (falls back to "Player N" when the roster is thin).
class PointBall {
  const PointBall({
    required this.event,
    required this.progress,
    required this.playerName,
  });
  final BallEvent event;
  final PointProgress progress;
  final String playerName;
}

/// All the balls contested for one of the 7 named points, in order.
class PointGroup {
  const PointGroup({required this.pointNumber, required this.balls});
  final int pointNumber;
  final List<PointBall> balls;

  /// True once this point has been won (its last ball scored it).
  bool get scored => balls.isNotEmpty && balls.last.event.teamPointAwarded;

  /// The striker who won the point, or null if not yet scored.
  String? get scorerName => scored ? balls.last.playerName : null;
}

/// Groups an innings' [events] into one [PointGroup] per contested point, in
/// point order (point 1 first). [playerNames] resolves a striker index to a
/// display name. Balls that belong to the same point stay together even across
/// a mid-point out + new striker (they share the same point number).
List<PointGroup> groupByPoint(
  List<BallEvent> events,
  List<String> playerNames,
) {
  final progress = computePointProgress(events);
  final byPoint = <int, List<PointBall>>{};
  for (var i = 0; i < events.length; i++) {
    final idx = events[i].strikerPlayerIndex;
    final name =
        idx < playerNames.length ? playerNames[idx] : 'Player ${idx + 1}';
    byPoint.putIfAbsent(progress[i].pointNumber, () => []).add(
          PointBall(
              event: events[i], progress: progress[i], playerName: name),
        );
  }
  final points = byPoint.keys.toList()..sort();
  return points
      .map((p) => PointGroup(pointNumber: p, balls: byPoint[p]!))
      .toList();
}

/// Computes [PointProgress] for each event in [events], one-to-one and in the
/// same order. [events] must be a single team's balls for one innings, in
/// chronological order (oldest first) — e.g. the events already filtered by
/// `innings` as streamed from Firestore.
///
/// Mirrors the streak rules in `applyBall`: a not-defended ball increments
/// that striker's own streak; reaching [AppConstants.consecutiveForPoint]
/// scores the point and resets every streak; a defended ball resets only the
/// striker who got out.
List<PointProgress> computePointProgress(List<BallEvent> events) {
  var pointsSoFar = 0;
  final streakByPlayer = <int, int>{};

  return events.map((e) {
    final idx = e.strikerPlayerIndex;
    if (!e.outcomeNotDefended) {
      streakByPlayer[idx] = 0;
      return PointProgress(pointNumber: pointsSoFar + 1, ballInPoint: null);
    }

    final streak = (streakByPlayer[idx] ?? 0) + 1;
    streakByPlayer[idx] = streak;
    final progress =
        PointProgress(pointNumber: pointsSoFar + 1, ballInPoint: streak);

    if (e.teamPointAwarded) {
      pointsSoFar += 1;
      streakByPlayer[idx] = 0;
    }
    return progress;
  }).toList();
}
