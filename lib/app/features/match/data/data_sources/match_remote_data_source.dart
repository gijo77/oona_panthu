import '../models/ball_event_model.dart';
import '../models/match_model.dart';
import '../models/player_model.dart';

abstract interface class MatchRemoteDataSource {
  Future<MatchModel> createMatch(MatchModel match);
  Future<void> updateMatch(MatchModel match);
  Future<void> setToss(
    String matchId,
    String tossWinnerTeamId,
    bool shootFirst, {
    List<PlayerModel>? teamAPlayers,
    List<PlayerModel>? teamBPlayers,
  });
  Stream<MatchModel?> watchMatch(String matchId);
  /// Adds an event document and returns its Firestore document ID.
  Future<String> addEvent(String matchId, BallEventModel event);
  Future<void> deleteEvent(String matchId, String eventId);
  Stream<List<BallEventModel>> watchEvents(String matchId);
  Future<List<MatchModel>> getCompletedMatches({int limit = 50});
  Future<MatchModel?> getMatch(String matchId);
  Stream<List<MatchModel>> watchLiveMatches();
  Stream<List<MatchModel>> watchAllMatches({int limit = 200});
  Future<List<MatchModel>> getTournamentMatches(String tournamentId);
  Future<void> cancelMatch(String matchId, String reason);
  Future<void> pauseMatch(String matchId);
  Future<void> resumeMatch(String matchId);

  /// Toggles the `public` flag that opens read-only web access to this match.
  Future<void> setPublic(String matchId, bool value);
}
