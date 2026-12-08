import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../team/infra/providers/team_providers.dart';
import '../../data/data_sources/tournament_remote_data_source_impl.dart';
import '../../data/pattil_repository.dart';
import '../../data/repositories/tournament_repository_impl.dart';
import '../../domain/entities/fixture_entity.dart';
import '../../domain/entities/tournament_entity.dart';
import '../../domain/repositories/tournament_repository.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Core providers
// ─────────────────────────────────────────────────────────────────────────────

final _firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instanceFor(
    app: Firebase.app(),
    databaseId: 'us-central1',
  );
});

final tournamentDataSourceProvider =
    Provider<TournamentRemoteDataSourceImpl>((ref) =>
        TournamentRemoteDataSourceImpl(ref.watch(_firestoreProvider)));

final tournamentRepositoryProvider = Provider<TournamentRepository>((ref) =>
    TournamentRepositoryImpl(
      ref.watch(tournamentDataSourceProvider),
      ref.watch(teamDataSourceProvider),
    ));

// ─────────────────────────────────────────────────────────────────────────────
// Stream/Future providers
// ─────────────────────────────────────────────────────────────────────────────

final tournamentsProvider =
    StreamProvider.autoDispose.family<List<TournamentEntity>, TournamentStatus?>(
        (ref, status) {
  return ref.watch(tournamentRepositoryProvider).watchTournaments(status: status);
});

final tournamentDetailProvider =
    StreamProvider.autoDispose.family<TournamentEntity?, String>(
        (ref, id) async* {
  final t = await ref.read(tournamentRepositoryProvider).getTournament(id);
  yield t;
});

final fixturesProvider =
    StreamProvider.autoDispose.family<List<FixtureEntity>, String>(
        (ref, tournamentId) {
  return ref
      .watch(tournamentRepositoryProvider)
      .watchFixtures(tournamentId);
});

// ─────────────────────────────────────────────────────────────────────────────
// Standings (P2-27)
// ─────────────────────────────────────────────────────────────────────────────

class StandingsRow {
  const StandingsRow({
    required this.teamName,
    required this.played,
    required this.won,
    required this.lost,
    required this.ptsScored,
    required this.ptsConceded,
    required this.points,
  });
  final String teamName;
  final int played;
  final int won;
  final int lost;
  final int ptsScored;
  final int ptsConceded;
  final int points; // win = 3 pts
}

final standingsProvider =
    FutureProvider.autoDispose.family<List<StandingsRow>, String>(
        (ref, tournamentId) async {
  final fixtures = await ref
      .read(tournamentRepositoryProvider)
      .watchFixtures(tournamentId)
      .first;

  final Map<String, StandingsRow> table = {};

  void ensure(String team) {
    table[team] ??= StandingsRow(
      teamName: team,
      played: 0,
      won: 0,
      lost: 0,
      ptsScored: 0,
      ptsConceded: 0,
      points: 0,
    );
  }

  // Only the league stage counts: knockout fixtures (round >= 2) in a
  // League + Knockout tournament must not feed the points table.
  for (final f in fixtures
      .where((f) => f.completed && f.round == 1 && !f.isThirdPlace)) {
    ensure(f.teamAName);
    ensure(f.teamBName);
    final aWon = f.winnerTeamName == f.teamAName;
    final aRow = table[f.teamAName]!;
    final bRow = table[f.teamBName]!;
    table[f.teamAName] = StandingsRow(
      teamName: aRow.teamName,
      played: aRow.played + 1,
      won: aRow.won + (aWon ? 1 : 0),
      lost: aRow.lost + (aWon ? 0 : 1),
      ptsScored: aRow.ptsScored + (f.teamAScore ?? 0),
      ptsConceded: aRow.ptsConceded + (f.teamBScore ?? 0),
      points: aRow.points + (aWon ? 3 : 0),
    );
    table[f.teamBName] = StandingsRow(
      teamName: bRow.teamName,
      played: bRow.played + 1,
      won: bRow.won + (aWon ? 0 : 1),
      lost: bRow.lost + (aWon ? 1 : 0),
      ptsScored: bRow.ptsScored + (f.teamBScore ?? 0),
      ptsConceded: bRow.ptsConceded + (f.teamAScore ?? 0),
      points: bRow.points + (aWon ? 0 : 3),
    );
  }

  final rows = table.values.toList()
    ..sort((a, b) {
      final byCmp = b.points.compareTo(a.points);
      if (byCmp != 0) return byCmp;
      return b.ptsScored.compareTo(a.ptsScored);
    });

  return rows;
});

// ─────────────────────────────────────────────────────────────────────────────
// Pattil
// ─────────────────────────────────────────────────────────────────────────────

final pattilRepositoryProvider = Provider<PattilRepository>(
    (ref) => PattilRepository(ref.watch(_firestoreProvider)));

final pattilProvider =
    StreamProvider.autoDispose.family<List<PattilEntry>, String>(
        (ref, tournamentId) =>
            ref.watch(pattilRepositoryProvider).watch(tournamentId));
