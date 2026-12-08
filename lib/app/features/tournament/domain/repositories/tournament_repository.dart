import '../entities/fixture_entity.dart';
import '../entities/tournament_entity.dart';

abstract interface class TournamentRepository {
  Future<TournamentEntity> createTournament(TournamentEntity tournament);

  /// Creates a [TournamentFormat.bracket] tournament from seed team names and
  /// immediately generates its knockout fixtures so the organiser can edit
  /// slots and schedule matches right away. [linkedTeamIdByIndex] maps a seed
  /// index to a registered team id for slots the organiser linked; unlinked
  /// slots stay free-text.
  Future<TournamentEntity> createBracket({
    required String name,
    required String createdBy,
    required List<String> teamNames,
    Map<int, String> linkedTeamIdByIndex,
    int prizeCount,
    bool seriesEnabled,
    int seriesLength,
    bool cleanSweepRule,
  });

  Stream<List<TournamentEntity>> watchTournaments({TournamentStatus? status});
  Future<TournamentEntity?> getTournament(String id);

  /// Saves edits to a tournament document (profile fields, images, ...).
  Future<void> updateTournament(TournamentEntity tournament);
  Future<void> startTournament(String id);
  Stream<List<FixtureEntity>> watchFixtures(String tournamentId);
  Future<void> updateFixture(FixtureEntity fixture);
}
