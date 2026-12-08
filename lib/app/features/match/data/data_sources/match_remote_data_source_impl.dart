import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/ball_event_model.dart';
import '../models/match_model.dart';
import '../models/player_model.dart';
import 'match_remote_data_source.dart';

class MatchRemoteDataSourceImpl implements MatchRemoteDataSource {
  MatchRemoteDataSourceImpl(this._firestore);

  final FirebaseFirestore _firestore;
  static const _matchesCollection = 'matches';

  CollectionReference<Map<String, dynamic>> get _matches =>
      _firestore.collection(_matchesCollection);

  @override
  Future<MatchModel> createMatch(MatchModel match) async {
    final doc = _matches.doc(match.id);
    final json = match.toJson();
    await doc.set(json, SetOptions(merge: false));
    return match;
  }

  @override
  Future<void> updateMatch(MatchModel match) async {
    await _matches.doc(match.id).update(match.toJson());
  }

  @override
  Future<void> setToss(
    String matchId,
    String tossWinnerTeamId,
    bool shootFirst, {
    List<PlayerModel>? teamAPlayers,
    List<PlayerModel>? teamBPlayers,
  }) async {
    final batting = shootFirst ? tossWinnerTeamId : (tossWinnerTeamId == 'teamA' ? 'teamB' : 'teamA');
    final defending = batting == 'teamA' ? 'teamB' : 'teamA';
    final data = <String, dynamic>{
      'status': 'innings1',
      'tossWinnerTeamId': tossWinnerTeamId,
      'tossChoiceShootFirst': shootFirst,
      'battingTeamId': batting,
      'defendingTeamId': defending,
      'innings': 1,
      'currentStrikerIndex': 0,
      'outsCount': 0,
    };
    if (teamAPlayers != null) {
      data['teamA.players'] = teamAPlayers.map((p) => p.toJson()).toList();
    }
    if (teamBPlayers != null) {
      data['teamB.players'] = teamBPlayers.map((p) => p.toJson()).toList();
    }
    await _matches.doc(matchId).update(data);
  }

  @override
  Stream<MatchModel?> watchMatch(String matchId) {
    return _matches.doc(matchId).snapshots().map((snap) {
      if (!snap.exists || snap.data() == null) return null;
      return MatchModel.fromJson({...snap.data()!, 'id': snap.id});
    });
  }

  @override
  Future<String> addEvent(String matchId, BallEventModel event) async {
    final ref = await _matches.doc(matchId).collection('events').add(event.toJson());
    return ref.id;
  }

  @override
  Future<void> deleteEvent(String matchId, String eventId) async {
    await _matches.doc(matchId).collection('events').doc(eventId).delete();
  }

  @override
  Stream<List<BallEventModel>> watchEvents(String matchId) {
    return _matches.doc(matchId).collection('events').snapshots().map((snap) {
      final list = snap.docs.map((d) {
        final data = d.data();
        Object? ts = data['timestamp'];
        if (ts is Timestamp) ts = ts.toDate().toIso8601String();
        return BallEventModel.fromJson({...data, 'timestamp': ts});
      }).toList();
      list.sort((a, b) {
        final ta = a.timestamp ?? DateTime(0);
        final tb = b.timestamp ?? DateTime(0);
        return ta.compareTo(tb);
      });
      return list;
    });
  }

  @override
  Future<List<MatchModel>> getCompletedMatches({int limit = 50}) async {
    final snap = await _matches.where('status', isEqualTo: 'completed').limit(limit).get();
    final list = snap.docs.map((d) => MatchModel.fromJson({...d.data(), 'id': d.id})).toList();
    list.sort((a, b) {
      final ta = a.createdAt ?? DateTime(0);
      final tb = b.createdAt ?? DateTime(0);
      return tb.compareTo(ta);
    });
    return list;
  }

  @override
  Future<MatchModel?> getMatch(String matchId) async {
    final snap = await _matches.doc(matchId).get();
    if (!snap.exists || snap.data() == null) return null;
    return MatchModel.fromJson({...snap.data()!, 'id': snap.id});
  }

  @override
  Stream<List<MatchModel>> watchLiveMatches() {
    return _matches
        .where('status', whereIn: ['innings1', 'innings2', 'paused'])
        .snapshots()
        .map((snap) {
          final list = snap.docs
              .map((d) => MatchModel.fromJson({...d.data(), 'id': d.id}))
              .toList();
          list.sort((a, b) {
            final ta = a.createdAt ?? DateTime(0);
            final tb = b.createdAt ?? DateTime(0);
            return tb.compareTo(ta);
          });
          return list;
        });
  }

  @override
  Stream<List<MatchModel>> watchAllMatches({int limit = 200}) {
    return _matches
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => MatchModel.fromJson({...d.data(), 'id': d.id}))
            .toList());
  }

  @override
  Future<List<MatchModel>> getTournamentMatches(String tournamentId) async {
    final snap =
        await _matches.where('tournamentId', isEqualTo: tournamentId).get();
    return snap.docs
        .map((d) => MatchModel.fromJson({...d.data(), 'id': d.id}))
        .toList();
  }

  @override
  Future<void> cancelMatch(String matchId, String reason) async {
    await _matches.doc(matchId).update({
      'status': 'cancelled',
      'cancelReason': reason,
    });
  }

  @override
  Future<void> setPublic(String matchId, bool value) async {
    await _matches.doc(matchId).update({'public': value});
  }

  @override
  Future<void> pauseMatch(String matchId) async {
    await _matches.doc(matchId).update({'status': 'paused'});
  }

  @override
  Future<void> resumeMatch(String matchId) async {
    // We need to know which innings we were in — fetch first
    final snap = await _matches.doc(matchId).get();
    if (!snap.exists) return;
    final data = snap.data()!;
    final innings = (data['innings'] as num?)?.toInt() ?? 1;
    final resumedStatus = innings >= 2 ? 'innings2' : 'innings1';
    await _matches.doc(matchId).update({'status': resumedStatus});
  }
}
