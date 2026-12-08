import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth.dart';
import '../data/follow_repository.dart';
import '../domain/follow_entity.dart';

final followRepositoryProvider = Provider<FollowRepository>((ref) {
  return FollowRepository(FirebaseFirestore.instanceFor(
    app: Firebase.app(),
    databaseId: 'us-central1',
  ));
});

/// Everything the signed-in user follows (players and tournaments).
final myFollowsProvider = StreamProvider.autoDispose<List<FollowEntity>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  if (uid == null) return const Stream.empty();
  return ref.watch(followRepositoryProvider).watchMyFollows(uid);
});

final isFollowingProvider =
    Provider.autoDispose.family<bool, String>((ref, targetId) {
  final follows = ref.watch(myFollowsProvider).valueOrNull ?? const [];
  return follows.any((f) => f.targetId == targetId);
});

final followedPlayerIdsProvider = Provider.autoDispose<Set<String>>((ref) {
  final follows = ref.watch(myFollowsProvider).valueOrNull ?? const [];
  return {
    for (final f in follows)
      if (f.type == FollowType.player) f.targetId
  };
});

final followedTournamentIdsProvider = Provider.autoDispose<Set<String>>((ref) {
  final follows = ref.watch(myFollowsProvider).valueOrNull ?? const [];
  return {
    for (final f in follows)
      if (f.type == FollowType.tournament) f.targetId
  };
});

final followerCountProvider =
    FutureProvider.autoDispose.family<int, String>((ref, targetId) {
  return ref.watch(followRepositoryProvider).followerCount(targetId);
});
