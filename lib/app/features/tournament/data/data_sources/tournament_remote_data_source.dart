import '../models/fixture_model.dart';
import '../models/tournament_model.dart';

abstract interface class TournamentRemoteDataSource {
  Future<TournamentModel> createTournament(TournamentModel tournament);
  Future<void> updateTournament(TournamentModel tournament);
  Stream<List<TournamentModel>> watchTournaments({String? status});
  Future<TournamentModel?> getTournament(String id);
  Future<void> addFixture(String tournamentId, FixtureModel fixture);
  Stream<List<FixtureModel>> watchFixtures(String tournamentId);
  Future<void> updateFixture(String tournamentId, FixtureModel fixture);
}
