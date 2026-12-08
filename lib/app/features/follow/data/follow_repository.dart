import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/follow_entity.dart';

/// Firestore-backed follow graph.
///
/// One document per follow in `follows/{followerUid}_{targetId}` so a follow
/// is idempotent and the follower count / fan-out (Cloud Functions) can query
/// by `targetId`.
class FollowRepository {
  FollowRepository(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('follows');

  static String docId(String followerUid, String targetId) =>
      '${followerUid}_$targetId';

  Stream<List<FollowEntity>> watchMyFollows(String uid) {
    return _col.where('followerUid', isEqualTo: uid).snapshots().map((snap) {
      final list = snap.docs.map((d) {
        final j = d.data();
        return FollowEntity(
          followerUid: (j['followerUid'] as String?) ?? uid,
          targetId: (j['targetId'] as String?) ?? '',
          type: FollowType.fromString(j['type'] as String?),
          targetName: (j['targetName'] as String?) ?? '',
          createdAt: (j['createdAt'] as Timestamp?)?.toDate(),
        );
      }).toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      return list;
    });
  }

  Future<void> follow({
    required String followerUid,
    required String targetId,
    required FollowType type,
    required String targetName,
  }) {
    return _col.doc(docId(followerUid, targetId)).set({
      'followerUid': followerUid,
      'targetId': targetId,
      'type': type.name,
      'targetName': targetName,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> unfollow(String followerUid, String targetId) =>
      _col.doc(docId(followerUid, targetId)).delete();

  Future<int> followerCount(String targetId) async {
    final agg = await _col.where('targetId', isEqualTo: targetId).count().get();
    return agg.count ?? 0;
  }
}
