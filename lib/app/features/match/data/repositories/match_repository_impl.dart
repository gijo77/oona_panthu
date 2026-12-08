import 'package:uuid/uuid.dart';

import '../../domain/entities/ball_event.dart';
import '../../domain/entities/match_entity.dart';
import '../../domain/entities/match_format.dart';
import '../../domain/entities/player.dart';
import '../../domain/entities/team.dart';
import '../../domain/repositories/match_repository.dart';
import '../data_sources/match_remote_data_source.dart';
import '../models/ball_event_model.dart';
import '../models/match_model.dart';
import '../models/player_model.dart';
import '../models/team_model.dart';

class MatchRepositoryImpl implements MatchRepository {
  MatchRepositoryImpl(this._dataSource);

  final MatchRemoteDataSource _dataSource;
  final _uuid = const Uuid();

  @override
  Future<MatchEntity> createMatch({
    required String createdBy,
    required Team teamA,
    required Team teamB,
    String? teamAId,
    String? teamBId,
    String? tournamentId,
    String? fixtureId,
    bool cleanSweepRuleEnabled = false,
    MatchFormat format = MatchFormat.pattam,
    int? muraiCount,
    BallType? ballType,
    DateTime? scheduledAt,
  }) async {
    final id = _uuid.v4();
    final model = MatchModel(
      id: id,
      createdBy: createdBy,
      teamA: TeamModel.fromEntity(teamA),
      teamB: TeamModel.fromEntity(teamB),
      status: 'created',
      createdAt: DateTime.now(),
      teamAId: teamAId,
      teamBId: teamBId,
      tournamentId: tournamentId,
      fixtureId: fixtureId,
      cleanSweepRuleEnabled: cleanSweepRuleEnabled,
      format: format.name,
      muraiCount: format == MatchFormat.murai ? muraiCount : null,
      ballType: ballType?.name,
      scheduledAt: scheduledAt,
    );
    await _dataSource.createMatch(model);
    return model.toEntity();
  }

  @override
  Future<void> setToss({
    required String matchId,
    required String tossWinnerTeamId,
    required bool shootFirst,
    List<Player>? teamAPlayers,
    List<Player>? teamBPlayers,
  }) =>
      _dataSource.setToss(
        matchId,
        tossWinnerTeamId,
        shootFirst,
        teamAPlayers: teamAPlayers?.map(PlayerModel.fromEntity).toList(),
        teamBPlayers: teamBPlayers?.map(PlayerModel.fromEntity).toList(),
      );

  @override
  Future<String> recordBall({
    required String matchId,
    required MatchEntity updatedMatch,
    required BallEvent event,
  }) async {
    final model = MatchModel.fromEntity(updatedMatch);
    await _dataSource.updateMatch(model);
    final eventId = await _dataSource.addEvent(matchId, BallEventModel.fromEntity(event));
    return eventId;
  }

  @override
  Future<void> undoBall({
    required String matchId,
    required MatchEntity previousMatch,
    required String eventId,
  }) async {
    await _dataSource.updateMatch(MatchModel.fromEntity(previousMatch));
    await _dataSource.deleteEvent(matchId, eventId);
  }

  @override
  Stream<MatchEntity?> watchMatch(String matchId) =>
      _dataSource.watchMatch(matchId).map((m) => m?.toEntity());

  @override
  Stream<List<BallEvent>> watchEvents(String matchId) =>
      _dataSource.watchEvents(matchId).map((list) => list.map((e) => e.toEntity()).toList());

  @override
  Future<List<MatchEntity>> getCompletedMatches({int limit = 50}) async {
    final list = await _dataSource.getCompletedMatches(limit: limit);
    return list.map((m) => m.toEntity()).toList();
  }

  @override
  Future<MatchEntity?> getMatch(String matchId) async {
    final m = await _dataSource.getMatch(matchId);
    return m?.toEntity();
  }

  @override
  Stream<List<MatchEntity>> watchLiveMatches() =>
      _dataSource.watchLiveMatches().map((list) => list.map((m) => m.toEntity()).toList());

  @override
  Stream<List<MatchEntity>> watchAllMatches({int limit = 200}) => _dataSource
      .watchAllMatches(limit: limit)
      .map((list) => list.map((m) => m.toEntity()).toList());

  @override
  Future<List<MatchEntity>> getTournamentMatches(String tournamentId) async =>
      (await _dataSource.getTournamentMatches(tournamentId))
          .map((m) => m.toEntity())
          .toList();

  @override
  Future<void> cancelMatch(String matchId, String reason) =>
      _dataSource.cancelMatch(matchId, reason);

  @override
  Future<void> pauseMatch(String matchId) => _dataSource.pauseMatch(matchId);

  @override
  Future<void> resumeMatch(String matchId) => _dataSource.resumeMatch(matchId);

  @override
  Future<void> setMatchPublic(String matchId) =>
      _dataSource.setPublic(matchId, true);
}
