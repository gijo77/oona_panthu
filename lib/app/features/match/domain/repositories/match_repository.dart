import '../entities/ball_event.dart';
import '../entities/match_entity.dart';
import '../entities/match_format.dart';
import '../entities/player.dart';
import '../entities/team.dart';

abstract interface class MatchRepository {
  Future<MatchEntity> createMatch({
    required String createdBy,
    required Team teamA,
    required Team teamB,
    String? teamAId,
    String? teamBId,
    String? tournamentId,
    String? fixtureId,
    bool cleanSweepRuleEnabled,
    MatchFormat format,
    int? muraiCount,
    BallType? ballType,
    DateTime? scheduledAt,
  });
  Future<void> setToss({
    required String matchId,
    required String tossWinnerTeamId,
    required bool shootFirst,
    List<Player>? teamAPlayers,
    List<Player>? teamBPlayers,
  });
  /// Writes the updated match state and the new ball event.
  /// Returns the Firestore document ID of the created event (used for undo).
  Future<String> recordBall({
    required String matchId,
    required MatchEntity updatedMatch,
    required BallEvent event,
  });

  /// Reverts the match to [previousMatch] and deletes the event with [eventId].
  Future<void> undoBall({
    required String matchId,
    required MatchEntity previousMatch,
    required String eventId,
  });
  Stream<MatchEntity?> watchMatch(String matchId);
  Stream<List<BallEvent>> watchEvents(String matchId);
  Future<List<MatchEntity>> getCompletedMatches({int limit = 50});
  Future<MatchEntity?> getMatch(String matchId);
  Stream<List<MatchEntity>> watchLiveMatches();

  /// Most recent matches of every status, newest first (for the Matches list).
  Stream<List<MatchEntity>> watchAllMatches({int limit = 200});

  /// Every match created from a fixture of [tournamentId].
  Future<List<MatchEntity>> getTournamentMatches(String tournamentId);

  /// Marks a not-yet-finished match as cancelled with a reason.
  Future<void> cancelMatch(String matchId, String reason);
  Future<void> pauseMatch(String matchId);
  Future<void> resumeMatch(String matchId);

  /// Marks the match publicly viewable (read-only) via the web live-score page.
  Future<void> setMatchPublic(String matchId);
}
