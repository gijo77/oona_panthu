import 'package:uuid/uuid.dart';

import '../../domain/entities/fixture_entity.dart';
import '../../domain/entities/tournament_entity.dart';
import '../../domain/repositories/tournament_repository.dart';
import '../data_sources/tournament_remote_data_source.dart';
import '../models/fixture_model.dart';
import '../models/tournament_model.dart';

class TournamentRepositoryImpl implements TournamentRepository {
  TournamentRepositoryImpl(this._dataSource);

  final TournamentRemoteDataSource _dataSource;
  final _uuid = const Uuid();

  @override
  Future<TournamentEntity> createTournament(TournamentEntity tournament) async {
    final id = _uuid.v4();
    final model = TournamentModel.fromEntity(
      tournament.copyWith(id: id, createdAt: DateTime.now()),
    );
    await _dataSource.createTournament(model);
    return model.toEntity();
  }

  @override
  Stream<List<TournamentEntity>> watchTournaments({TournamentStatus? status}) {
    String? statusStr;
    if (status != null) {
      statusStr = switch (status) {
        TournamentStatus.open => 'open',
        TournamentStatus.active => 'active',
        TournamentStatus.completed => 'completed',
      };
    }
    return _dataSource
        .watchTournaments(status: statusStr)
        .map((list) => list.map((m) => m.toEntity()).toList());
  }

  @override
  Future<TournamentEntity?> getTournament(String id) async {
    final m = await _dataSource.getTournament(id);
    return m?.toEntity();
  }

  @override
  Future<void> startTournament(String id) async {
    final tournament = await getTournament(id);
    if (tournament == null) return;

    // Generate fixtures based on format
    final teams = tournament.teamIds;
    final fixtures = <FixtureModel>[];

    if (tournament.format == TournamentFormat.roundRobin) {
      // All pairs
      for (int i = 0; i < teams.length; i++) {
        for (int j = i + 1; j < teams.length; j++) {
          final fId = const Uuid().v4();
          fixtures.add(FixtureModel(
            id: fId,
            tournamentId: id,
            teamAName: teams[i],
            teamBName: teams[j],
          ));
        }
      }
    } else {
      // Knockout: sequential bracket pairs
      for (int i = 0; i < teams.length - 1; i += 2) {
        final fId = const Uuid().v4();
        fixtures.add(FixtureModel(
          id: fId,
          tournamentId: id,
          teamAName: teams[i],
          teamBName: teams[i + 1],
        ));
      }
    }

    for (final f in fixtures) {
      await _dataSource.addFixture(id, f);
    }

    // Update tournament status
    final updated = TournamentModel.fromEntity(
      tournament.copyWith(status: TournamentStatus.active),
    );
    await _dataSource.updateTournament(updated);
  }

  @override
  Stream<List<FixtureEntity>> watchFixtures(String tournamentId) {
    return _dataSource
        .watchFixtures(tournamentId)
        .map((list) => list.map((m) => m.toEntity()).toList());
  }

  @override
  Future<void> updateFixture(FixtureEntity fixture) async {
    await _dataSource.updateFixture(
        fixture.tournamentId, FixtureModel.fromEntity(fixture));
  }
}
