import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result/result.dart';

import '../../data/data_sources/user_profile_remote_data_source_impl.dart';
import '../../data/repositories/user_profile_repository_impl.dart';
import '../../domain/entities/user_profile_entity.dart';
import '../../domain/repositories/user_profile_repository.dart';
import '../../../match/domain/entities/team.dart';
import '../../../match/infra/providers/match_providers.dart';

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

// ─────────────────────────────────────────────────────────────────────────────
// Player Stats
// ─────────────────────────────────────────────────────────────────────────────

class PlayerStats {
  const PlayerStats({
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
// Leaderboard
// ─────────────────────────────────────────────────────────────────────────────

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.playerName,
    required this.uid,
    required this.matchesPlayed,
    required this.wins,
    this.points = 0,
    this.balls = 0,
    this.outs = 0,
  });
  final String playerName;
  final String uid;
  final int matchesPlayed;
  final int wins;

  /// Team points the player's own streaks earned (Performance ranking).
  final int points;
  final int balls;
  final int outs;
  double get winRate => matchesPlayed == 0 ? 0 : wins / matchesPlayed * 100;
}

enum LeaderPeriod { allTime, thisMonth, thisWeek }

final leaderboardPeriodProvider =
    StateProvider<LeaderPeriod>((ref) => LeaderPeriod.allTime);

final leaderboardProvider =
    FutureProvider.autoDispose<List<LeaderboardEntry>>((ref) async {
  final period = ref.watch(leaderboardPeriodProvider);
  var matches =
      await ref.read(matchRepositoryProvider).getCompletedMatches(limit: 200);
  if (period != LeaderPeriod.allTime) {
    final cutoff = DateTime.now().subtract(
      Duration(days: period == LeaderPeriod.thisWeek ? 7 : 30),
    );
    matches = matches
        .where((m) => m.createdAt != null && m.createdAt!.isAfter(cutoff))
        .toList();
  }

  // Accumulate per-uid stats
  final Map<String, LeaderboardEntry> stats = {};

  for (final m in matches) {
    void processTeam(Team team, bool isTeamA) {
      final myTeamId = isTeamA ? 'teamA' : 'teamB';
      final won = m.winnerTeamId == myTeamId;
      for (var i = 0; i < team.players.length; i++) {
        final player = team.players[i];
        final uid = player.id;
        if (uid == null || uid.isEmpty) continue;
        final statKey = '$myTeamId:$i';
        final existing = stats[uid];
        stats[uid] = LeaderboardEntry(
          playerName: existing?.playerName ?? player.name,
          uid: uid,
          matchesPlayed: (existing?.matchesPlayed ?? 0) + 1,
          wins: (existing?.wins ?? 0) + (won ? 1 : 0),
          points: (existing?.points ?? 0) + (m.playerPoints[statKey] ?? 0),
          balls: (existing?.balls ?? 0) + (m.playerBalls[statKey] ?? 0),
          outs: (existing?.outs ?? 0) + (m.playerOuts[statKey] ?? 0),
        );
      }
    }
    processTeam(m.teamA, true);
    processTeam(m.teamB, false);
  }

  return stats.values.toList();
});

// ─────────────────────────────────────────────────────────────────────────────
// Career Stats (from Firestore users/{uid}/stats/career)
// ─────────────────────────────────────────────────────────────────────────────

class CareerStats {
  const CareerStats({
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
  double get winRate =>
      matchesPlayed == 0 ? 0 : matchesWon / matchesPlayed * 100;
}

final careerStatsProvider =
    FutureProvider.autoDispose.family<CareerStats?, String>((ref, uid) async {
  final firestore = FirebaseFirestore.instanceFor(
    app: Firebase.app(),
    databaseId: 'us-central1',
  );
  final snap = await firestore
      .collection('users')
      .doc(uid)
      .collection('stats')
      .doc('career')
      .get();
  if (!snap.exists || snap.data() == null) return null;
  final d = snap.data()!;
  return CareerStats(
    matchesPlayed: (d['matchesPlayed'] as num?)?.toInt() ?? 0,
    matchesWon: (d['matchesWon'] as num?)?.toInt() ?? 0,
    totalPointsFor: (d['totalPointsFor'] as num?)?.toInt() ?? 0,
    totalPointsAgainst: (d['totalPointsAgainst'] as num?)?.toInt() ?? 0,
  );
});

/// Aggregates completed-match stats for the player identified by [uid].
final playerStatsProvider =
    FutureProvider.autoDispose.family<PlayerStats, String>((ref, uid) async {
  final matches =
      await ref.read(matchRepositoryProvider).getCompletedMatches(limit: 100);

  int played = 0;
  int won = 0;
  int ptsFor = 0;
  int ptsAgainst = 0;

  for (final m in matches) {
    final inTeamA = m.teamA.players.any((p) => p.id == uid);
    final inTeamB = m.teamB.players.any((p) => p.id == uid);
    if (!inTeamA && !inTeamB) continue;

    played++;
    final isTeamA = inTeamA;
    final myScore = isTeamA ? m.teamAScore : m.teamBScore;
    final theirScore = isTeamA ? m.teamBScore : m.teamAScore;
    ptsFor += myScore;
    ptsAgainst += theirScore;
    final myTeamId = isTeamA ? 'teamA' : 'teamB';
    if (m.winnerTeamId == myTeamId) won++;
  }

  return PlayerStats(
    matchesPlayed: played,
    matchesWon: won,
    totalPointsFor: ptsFor,
    totalPointsAgainst: ptsAgainst,
  );
});
