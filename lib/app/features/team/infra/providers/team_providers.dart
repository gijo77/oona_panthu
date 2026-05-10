import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../user_profile/domain/entities/user_profile_entity.dart';
import '../../../user_profile/data/models/user_profile_model.dart';
import '../../data/data_sources/team_remote_data_source_impl.dart';
import '../../data/repositories/team_repository_impl.dart';
import '../../domain/entities/team_entity.dart';
import '../../domain/repositories/team_repository.dart';

final _firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instanceFor(
    app: Firebase.app(),
    databaseId: 'us-central1',
  );
});

final teamDataSourceProvider = Provider<TeamRemoteDataSourceImpl>((ref) =>
    TeamRemoteDataSourceImpl(ref.watch(_firestoreProvider)));

final teamRepositoryProvider = Provider<TeamRepository>(
    (ref) => TeamRepositoryImpl(ref.watch(teamDataSourceProvider)));

/// Stream of teams created by the current user
final myTeamsProvider =
    StreamProvider.autoDispose.family<List<TeamEntity>, String>((ref, uid) {
  return ref.watch(teamRepositoryProvider).watchMyTeams(uid);
});

/// Fetches ALL registered user profiles for the player picker
final registeredUsersProvider =
    FutureProvider.autoDispose<List<UserProfileEntity>>((ref) async {
  final firestore = ref.watch(_firestoreProvider);
  final snap = await firestore
      .collection('users')
      .orderBy('playerName')
      .get();
  return snap.docs
      .map((d) => UserProfileModel.fromJson(d.id, d.data()).toEntity())
      .toList();
});
