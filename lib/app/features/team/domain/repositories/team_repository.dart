import '../../../../core/result/result.dart';
import '../entities/team_entity.dart';

abstract interface class TeamRepository {
  Future<Result<TeamEntity>> createTeam(TeamEntity team);
  Stream<List<TeamEntity>> watchMyTeams(String uid);
  Future<Result<void>> deleteTeam(String teamId);
  Future<Result<void>> updateTeam(TeamEntity team);
  Future<Result<TeamEntity?>> getTeamById(String teamId);
}
