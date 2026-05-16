import '../entities/fixture_entity.dart';
import '../entities/tournament_entity.dart';

abstract interface class TournamentRepository {
  Future<TournamentEntity> createTournament(TournamentEntity tournament);
  Stream<List<TournamentEntity>> watchTournaments({TournamentStatus? status});
  Future<TournamentEntity?> getTournament(String id);
  Future<void> startTournament(String id);
  Stream<List<FixtureEntity>> watchFixtures(String tournamentId);
  Future<void> updateFixture(FixtureEntity fixture);
}
