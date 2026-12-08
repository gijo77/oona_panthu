import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result/result.dart';
import '../../../user_profile/domain/entities/user_profile_entity.dart';
import '../../../user_profile/data/models/user_profile_model.dart';
import '../../../match/infra/providers/match_providers.dart';
import '../../data/data_sources/team_remote_data_source_impl.dart';
import '../../data/models/team_model.dart';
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

/// All teams (for global search). Teams are readable by any signed-in user.
final allTeamsProvider =
    FutureProvider.autoDispose<List<TeamEntity>>((ref) async {
  final snap =
      await ref.watch(_firestoreProvider).collection('teams').limit(500).get();
  final teams = snap.docs.map((d) => TeamModel.fromDoc(d).toEntity()).toList();
  teams.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return teams;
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

// ─────────────────────────────────────────────────────────────────────────────
// Head-to-Head
// ─────────────────────────────────────────────────────────────────────────────

class TeamH2HStats {
  const TeamH2HStats({
    required this.teamAName,
    required this.teamBName,
    required this.matchesPlayed,
    required this.aWins,
    required this.bWins,
    required this.avgScoreA,
    required this.avgScoreB,
    required this.last5,
  });
  final String teamAName;
  final String teamBName;
  final int matchesPlayed;
  final int aWins;
  final int bWins;
  final double avgScoreA;
  final double avgScoreB;
  /// 'A' = team A won, 'B' = team B won
  final List<String> last5;
}

typedef _H2HParams = ({String teamA, String teamB});

final teamH2HProvider =
    FutureProvider.autoDispose.family<TeamH2HStats, _H2HParams>((ref, params) async {
  final matches =
      await ref.read(matchRepositoryProvider).getCompletedMatches(limit: 200);

  final relevant = matches.where((m) =>
      (m.teamA.name == params.teamA && m.teamB.name == params.teamB) ||
      (m.teamA.name == params.teamB && m.teamB.name == params.teamA));

  int aWins = 0;
  int bWins = 0;
  int totalA = 0;
  int totalB = 0;
  final results = <String>[];

  for (final m in relevant) {
    final isATeamA = m.teamA.name == params.teamA;
    final scoreA = isATeamA ? m.teamAScore : m.teamBScore;
    final scoreB = isATeamA ? m.teamBScore : m.teamAScore;
    final aTeamId = isATeamA ? 'teamA' : 'teamB';
    totalA += scoreA;
    totalB += scoreB;
    if (m.winnerTeamId == aTeamId) {
      aWins++;
      results.add('A');
    } else {
      bWins++;
      results.add('B');
    }
  }

  final played = relevant.length;
  return TeamH2HStats(
    teamAName: params.teamA,
    teamBName: params.teamB,
    matchesPlayed: played,
    aWins: aWins,
    bWins: bWins,
    avgScoreA: played == 0 ? 0 : totalA / played,
    avgScoreB: played == 0 ? 0 : totalB / played,
    last5: results.reversed.take(5).toList().reversed.toList(),
  );
});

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
