import '../entities/ball_event.dart';
import '../entities/match_entity.dart';
import '../entities/team.dart';

abstract interface class MatchRepository {
  Future<MatchEntity> createMatch({
    required String createdBy,
    required Team teamA,
    required Team teamB,
  });
  Future<void> setToss({
    required String matchId,
    required String tossWinnerTeamId,
    required bool shootFirst,
  });
  Future<void> recordBall({
    required String matchId,
    required MatchEntity updatedMatch,
    required BallEvent event,
  });
  Stream<MatchEntity?> watchMatch(String matchId);
  Stream<List<BallEvent>> watchEvents(String matchId);
  Future<List<MatchEntity>> getCompletedMatches({int limit = 50});
  Future<MatchEntity?> getMatch(String matchId);
}
