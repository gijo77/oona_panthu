import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_profile_model.dart';
import 'user_profile_remote_data_source.dart';

class UserProfileRemoteDataSourceImpl
    implements UserProfileRemoteDataSource {
  UserProfileRemoteDataSourceImpl(this._firestore);

  final FirebaseFirestore _firestore;
  static const _collection = 'users';

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(_collection);

  @override
  Future<void> saveProfile(UserProfileModel model) async {
    await _users.doc(model.uid).set(model.toJson(), SetOptions(merge: true));
  }

  @override
  Future<UserProfileModel?> getProfile(String uid) async {
    final snap = await _users.doc(uid).get();
    if (!snap.exists || snap.data() == null) return null;
    return UserProfileModel.fromJson(uid, snap.data()!);
  }
}
