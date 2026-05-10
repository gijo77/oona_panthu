import '../models/user_profile_model.dart';

abstract interface class UserProfileRemoteDataSource {
  Future<void> saveProfile(UserProfileModel model);
  Future<UserProfileModel?> getProfile(String uid);
}
