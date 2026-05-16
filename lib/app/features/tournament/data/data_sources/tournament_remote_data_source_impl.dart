import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/fixture_model.dart';
import '../models/tournament_model.dart';
import 'tournament_remote_data_source.dart';

class TournamentRemoteDataSourceImpl implements TournamentRemoteDataSource {
  TournamentRemoteDataSourceImpl(this._firestore);

  final FirebaseFirestore _firestore;
  static const _collection = 'tournaments';

  CollectionReference<Map<String, dynamic>> get _tournaments =>
      _firestore.collection(_collection);

  @override
  Future<TournamentModel> createTournament(TournamentModel tournament) async {
    await _tournaments.doc(tournament.id).set(tournament.toJson());
    return tournament;
  }

  @override
  Future<void> updateTournament(TournamentModel tournament) async {
    await _tournaments.doc(tournament.id).update(tournament.toJson());
  }

  @override
  Stream<List<TournamentModel>> watchTournaments({String? status}) {
    Query<Map<String, dynamic>> query = _tournaments;
    if (status != null) {
      query = query.where('status', isEqualTo: status);
    }
    return query.snapshots().map((snap) => snap.docs
        .map((d) => TournamentModel.fromJson({...d.data(), 'id': d.id}))
        .toList());
  }

  @override
  Future<TournamentModel?> getTournament(String id) async {
    final snap = await _tournaments.doc(id).get();
    if (!snap.exists || snap.data() == null) return null;
    return TournamentModel.fromJson({...snap.data()!, 'id': snap.id});
  }

  @override
  Future<void> addFixture(String tournamentId, FixtureModel fixture) async {
    await _tournaments
        .doc(tournamentId)
        .collection('fixtures')
        .doc(fixture.id)
        .set(fixture.toJson());
  }

  @override
  Stream<List<FixtureModel>> watchFixtures(String tournamentId) {
    return _tournaments
        .doc(tournamentId)
        .collection('fixtures')
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => FixtureModel.fromJson({...d.data(), 'id': d.id}))
            .toList());
  }

  @override
  Future<void> updateFixture(String tournamentId, FixtureModel fixture) async {
    await _tournaments
        .doc(tournamentId)
        .collection('fixtures')
        .doc(fixture.id)
        .update(fixture.toJson());
  }
}
