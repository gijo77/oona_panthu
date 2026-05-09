import '../models/ball_event_model.dart';
import '../models/match_model.dart';

abstract interface class MatchRemoteDataSource {
  Future<MatchModel> createMatch(MatchModel match);
  Future<void> updateMatch(MatchModel match);
  Future<void> setToss(String matchId, String tossWinnerTeamId, bool shootFirst);
  Stream<MatchModel?> watchMatch(String matchId);
  Future<void> addEvent(String matchId, BallEventModel event);
  Stream<List<BallEventModel>> watchEvents(String matchId);
  Future<List<MatchModel>> getCompletedMatches({int limit = 50});
  Future<MatchModel?> getMatch(String matchId);
}
