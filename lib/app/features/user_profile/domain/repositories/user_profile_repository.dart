import 'dart:typed_data';

import '../../../../core/result/result.dart';
import '../entities/user_profile_entity.dart';

abstract interface class UserProfileRepository {
  Future<Result<UserProfileEntity>> saveProfile(UserProfileEntity profile);
  Future<Result<UserProfileEntity?>> getProfile(String uid);

  /// Uploads [bytes] to Firebase Storage at `user_avatars/{uid}.jpg`.
  /// Returns the HTTPS download URL on success.
  Future<Result<String>> uploadAvatar({
    required String uid,
    required Uint8List bytes,
  });
}
