import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result/result.dart';

import '../../data/data_sources/user_profile_remote_data_source_impl.dart';
import '../../data/repositories/user_profile_repository_impl.dart';
import '../../domain/entities/user_profile_entity.dart';
import '../../domain/repositories/user_profile_repository.dart';

final _firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instanceFor(
    app: Firebase.app(),
    databaseId: 'us-central1',
  );
});

final userProfileDataSourceProvider =
    Provider<UserProfileRemoteDataSourceImpl>((ref) {
  return UserProfileRemoteDataSourceImpl(ref.watch(_firestoreProvider));
});

final userProfileRepositoryProvider = Provider<UserProfileRepository>((ref) {
  return UserProfileRepositoryImpl(ref.watch(userProfileDataSourceProvider));
});

/// Checks whether a Firestore profile exists for [uid].
/// Returns null while loading, true if profile exists, false if not.
final profileExistsProvider =
    FutureProvider.autoDispose.family<bool, String>((ref, uid) async {
  final repo = ref.watch(userProfileRepositoryProvider);
  final result = await repo.getProfile(uid);
  return switch (result) {
    Success(:final data) => data != null,
    Failure() => false,
  };
});

/// Fetches the full [UserProfileEntity] for [uid].
/// Returns null if the profile doesn't exist or on error.
final userProfileProvider =
    FutureProvider.autoDispose.family<UserProfileEntity?, String>((ref, uid) async {
  final repo = ref.watch(userProfileRepositoryProvider);
  final result = await repo.getProfile(uid);
  return switch (result) {
    Success(:final data) => data,
    Failure() => null,
  };
});
