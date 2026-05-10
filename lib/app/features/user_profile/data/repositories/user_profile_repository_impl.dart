import 'dart:developer';
import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

import '../../../../core/result/result.dart';
import '../../domain/entities/user_profile_entity.dart';
import '../../domain/repositories/user_profile_repository.dart';
import '../data_sources/user_profile_remote_data_source.dart';
import '../models/user_profile_model.dart';

class UserProfileRepositoryImpl implements UserProfileRepository {
  UserProfileRepositoryImpl(this._dataSource);

  final UserProfileRemoteDataSource _dataSource;

  @override
  Future<Result<UserProfileEntity>> saveProfile(
      UserProfileEntity profile) async {
    try {
      final model = UserProfileModel.fromEntity(profile);
      await _dataSource.saveProfile(model);
      return Success(profile);
    } catch (e, st) {
      log(e.toString());
      return Failure(_message(e, st));
    }
  }

  @override
  Future<Result<UserProfileEntity?>> getProfile(String uid) async {
    try {
      final model = await _dataSource.getProfile(uid);
      return Success(model?.toEntity());
    } catch (e, st) {
      return Failure(_message(e, st));
    }
  }

  @override
  Future<Result<String>> uploadAvatar({
    required String uid,
    required Uint8List bytes,
  }) async {
    try {
      final ref = FirebaseStorage.instance.ref('user_avatars/$uid.jpg');
      await ref.putData(
        bytes,
        SettableMetadata(contentType: 'image/jpeg'),
      );
      final url = await ref.getDownloadURL();
      return Success(url);
    } catch (e, st) {
      log(e.toString());
      return Failure(_message(e, st));
    }
  }

  static String _message(Object e, StackTrace st) {
    final msg = e.toString();
    if (msg.contains('permission-denied')) {
      return 'Permission denied. Please sign in again.';
    }
    if (msg.contains('network-request-failed')) {
      return 'No internet connection. Please check your network.';
    }
    return 'Something went wrong. Please try again.';
  }
}
