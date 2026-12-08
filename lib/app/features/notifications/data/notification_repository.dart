import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/notification_entity.dart';

class NotificationRepository {
  NotificationRepository(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _db.collection('users').doc(uid).collection('notifications');

  Stream<List<NotificationEntity>> watch(String uid) {
    return _col(uid)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map((snap) => snap.docs.map((d) {
              final j = d.data();
              return NotificationEntity(
                id: d.id,
                kind: NotificationKind.fromString(j['kind'] as String?),
                title: (j['title'] as String?) ?? '',
                body: (j['body'] as String?) ?? '',
                route: j['route'] as String?,
                read: (j['read'] as bool?) ?? false,
                createdAt: (j['createdAt'] as Timestamp?)?.toDate(),
              );
            }).toList());
  }

  Future<void> markRead(String uid, String id) =>
      _col(uid).doc(id).update({'read': true});

  Future<void> markAllRead(String uid, Iterable<String> unreadIds) async {
    final batch = _db.batch();
    for (final id in unreadIds) {
      batch.update(_col(uid).doc(id), {'read': true});
    }
    await batch.commit();
  }

  Future<void> delete(String uid, String id) => _col(uid).doc(id).delete();

  /// Stores this device's FCM token so Cloud Functions can push to it.
  Future<void> saveToken(String uid, String token, String platform) {
    return _db
        .collection('users')
        .doc(uid)
        .collection('tokens')
        .doc(token)
        .set({
      'platform': platform,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
