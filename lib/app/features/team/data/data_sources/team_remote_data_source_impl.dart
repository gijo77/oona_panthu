import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/team_model.dart';
import 'team_remote_data_source.dart';

class TeamRemoteDataSourceImpl implements TeamRemoteDataSource {
  TeamRemoteDataSourceImpl(this._firestore);

  final FirebaseFirestore _firestore;
  static const _col = 'teams';

  CollectionReference<Map<String, dynamic>> get _teams =>
      _firestore.collection(_col);

  @override
  Future<TeamModel> createTeam(TeamModel team) async {
    final doc = _teams.doc(team.id);
    await doc.set(team.toJson());
    return team;
  }

  @override
  Stream<List<TeamModel>> watchMyTeams(String uid) {
    return _teams
        .where('createdBy', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => TeamModel.fromDoc(d)).toList());
  }

  @override
  Future<void> deleteTeam(String teamId) async {
    await _teams.doc(teamId).delete();
  }

  @override
  Future<void> updateTeam(TeamModel team) async {
    await _teams.doc(team.id).update(team.toJson());
  }

  @override
  Future<TeamModel?> getTeamById(String teamId) async {
    final doc = await _teams.doc(teamId).get();
    if (!doc.exists) return null;
    return TeamModel.fromDoc(doc);
  }
}
