import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result/result.dart';
import '../../../user_profile/domain/entities/user_profile_entity.dart';
import '../../../user_profile/data/models/user_profile_model.dart';
import '../../../match/infra/providers/match_providers.dart';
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

/// Fetches a single team by ID
final teamByIdProvider =
    FutureProvider.autoDispose.family<TeamEntity?, String>((ref, teamId) async {
  final result = await ref.read(teamRepositoryProvider).getTeamById(teamId);
  return switch (result) {
    Success(:final data) => data,
    Failure() => null,
  };
});

// ─────────────────────────────────────────────────────────────────────────────
// Team Stats
// ─────────────────────────────────────────────────────────────────────────────

class TeamStats {
  const TeamStats({
    required this.matchesPlayed,
    required this.matchesWon,
    required this.totalPointsFor,
    required this.totalPointsAgainst,
  });

  final int matchesPlayed;
  final int matchesWon;
  final int totalPointsFor;
  final int totalPointsAgainst;

  int get matchesLost => matchesPlayed - matchesWon;
  double get winRate => matchesPlayed == 0 ? 0 : matchesWon / matchesPlayed * 100;
}

/// Aggregates completed-match stats for a team identified by [teamName].
final teamStatsProvider =
    FutureProvider.autoDispose.family<TeamStats, String>((ref, teamName) async {
  final matches =
      await ref.read(matchRepositoryProvider).getCompletedMatches(limit: 100);

  final relevant = matches.where((m) =>
      m.teamA.name == teamName || m.teamB.name == teamName);

  int played = 0;
  int won = 0;
  int ptsFor = 0;
  int ptsAgainst = 0;

  for (final m in relevant) {
    played++;
    final isTeamA = m.teamA.name == teamName;
    final myScore = isTeamA ? m.teamAScore : m.teamBScore;
    final theirScore = isTeamA ? m.teamBScore : m.teamAScore;
    ptsFor += myScore;
    ptsAgainst += theirScore;
    final myTeamId = isTeamA ? 'teamA' : 'teamB';
    if (m.winnerTeamId == myTeamId) won++;
  }

  return TeamStats(
    matchesPlayed: played,
    matchesWon: won,
    totalPointsFor: ptsFor,
    totalPointsAgainst: ptsAgainst,
  );
});
