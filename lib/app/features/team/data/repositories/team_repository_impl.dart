import '../../../../core/result/result.dart';
import '../../domain/entities/team_entity.dart';
import '../../domain/repositories/team_repository.dart';
import '../data_sources/team_remote_data_source.dart';
import '../models/team_model.dart';

class TeamRepositoryImpl implements TeamRepository {
  TeamRepositoryImpl(this._dataSource);

  final TeamRemoteDataSource _dataSource;

  @override
  Future<Result<TeamEntity>> createTeam(TeamEntity team) async {
    try {
      final model = TeamModel.fromEntity(team);
      final saved = await _dataSource.createTeam(model);
      return Success(saved.toEntity());
    } catch (e) {
      return Failure(_msg(e));
    }
  }

  @override
  Stream<List<TeamEntity>> watchMyTeams(String uid) {
    return _dataSource
        .watchMyTeams(uid)
        .map((list) => list.map((m) => m.toEntity()).toList());
  }

  @override
  Future<Result<void>> deleteTeam(String teamId) async {
    try {
      await _dataSource.deleteTeam(teamId);
      return const Success(null);
    } catch (e) {
      return Failure(_msg(e));
    }
  }

  @override
  Future<Result<void>> updateTeam(TeamEntity team) async {
    try {
      final model = TeamModel.fromEntity(team);
      await _dataSource.updateTeam(model);
      return const Success(null);
    } catch (e) {
      return Failure(_msg(e));
    }
  }

  @override
  Future<Result<TeamEntity?>> getTeamById(String teamId) async {
    try {
      final model = await _dataSource.getTeamById(teamId);
      return Success(model?.toEntity());
    } catch (e) {
      return Failure(_msg(e));
    }
  }

  static String _msg(Object e) {
    final s = e.toString();
    if (s.contains('permission-denied')) return 'Permission denied. Please sign in again.';
    if (s.contains('network-request-failed')) return 'No internet connection.';
    return 'Something went wrong. Please try again.';
  }
}
