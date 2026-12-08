import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/ball_event.dart';
import '../../domain/entities/match_entity.dart';
import '../../data/data_sources/match_remote_data_source_impl.dart';
import '../../data/repositories/match_repository_impl.dart';
import '../../domain/repositories/match_repository.dart';

final matchRemoteDataSourceProvider = Provider<MatchRemoteDataSourceImpl>((ref) {
  return MatchRemoteDataSourceImpl(
    FirebaseFirestore.instanceFor(
      app: Firebase.app(),
      databaseId: 'us-central1',
    ),
  );
});

final matchRepositoryProvider = Provider<MatchRepository>((ref) {
  return MatchRepositoryImpl(ref.watch(matchRemoteDataSourceProvider));
});

final matchStreamProvider = StreamProvider.autoDispose.family<MatchEntity?, String>((ref, matchId) {
  return ref.watch(matchRepositoryProvider).watchMatch(matchId);
});

final matchEventsStreamProvider = StreamProvider.autoDispose.family<List<BallEvent>, String>((ref, matchId) {
  return ref.watch(matchRepositoryProvider).watchEvents(matchId);
});

final completedMatchesProvider = FutureProvider.autoDispose<List<MatchEntity>>((ref) async {
  return ref.watch(matchRepositoryProvider).getCompletedMatches(limit: 50);
});

final liveMatchesProvider = StreamProvider.autoDispose<List<MatchEntity>>((ref) {
  return ref.watch(matchRepositoryProvider).watchLiveMatches();
});

final allMatchesProvider = StreamProvider.autoDispose<List<MatchEntity>>((ref) {
  return ref.watch(matchRepositoryProvider).watchAllMatches();
});

final tournamentMatchesProvider =
    FutureProvider.autoDispose.family<List<MatchEntity>, String>(
        (ref, tournamentId) =>
            ref.watch(matchRepositoryProvider).getTournamentMatches(tournamentId));

final matchDetailProvider = FutureProvider.autoDispose.family<MatchEntity?, String>((ref, matchId) async {
  return ref.watch(matchRepositoryProvider).getMatch(matchId);
});

// ── Spectator presence ───────────────────────────────────────────────────────

/// Registers this user's presence in the match's presence subcollection.
final spectatorPresenceProvider =
    Provider.autoDispose.family<void, String>((ref, matchId) {
  final firestore = FirebaseFirestore.instanceFor(
    app: Firebase.app(),
    databaseId: 'us-central1',
  );
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;

  final presenceRef = firestore
      .collection('matches')
      .doc(matchId)
      .collection('presence')
      .doc(user.uid);

  presenceRef.set({
    'uid': user.uid,
    'joinedAt': DateTime.now().toIso8601String(),
  });

  ref.onDispose(() {
    presenceRef.delete();
  });
});

/// Streams the number of people currently watching a match.
final spectatorCountProvider =
    StreamProvider.autoDispose.family<int, String>((ref, matchId) {
  final firestore = FirebaseFirestore.instanceFor(
    app: Firebase.app(),
    databaseId: 'us-central1',
  );
  return firestore
      .collection('matches')
      .doc(matchId)
      .collection('presence')
      .snapshots()
      .map((snap) {
    // Presence docs are deleted on dispose, but a killed app leaves its doc
    // behind. Ignore anything older than a few hours so counts don't inflate.
    final cutoff = DateTime.now().subtract(const Duration(hours: 4));
    return snap.docs.where((d) {
      final t = DateTime.tryParse((d.data()['joinedAt'] as String?) ?? '');
      return t == null || t.isAfter(cutoff);
    }).length;
  });
});
