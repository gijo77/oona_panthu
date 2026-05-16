import '../models/team_model.dart';

abstract interface class TeamRemoteDataSource {
  Future<TeamModel> createTeam(TeamModel team);
  Stream<List<TeamModel>> watchMyTeams(String uid);
  Future<void> deleteTeam(String teamId);
  Future<void> updateTeam(TeamModel team);
  Future<TeamModel?> getTeamById(String teamId);
}
