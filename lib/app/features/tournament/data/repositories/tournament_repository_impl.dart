import 'dart:math' as math;

import 'package:uuid/uuid.dart';

import '../../../../features/team/data/data_sources/team_remote_data_source.dart';
import '../../domain/bracket/bracket_plan.dart';
import '../../domain/bracket/league_knockout_plan.dart';
import '../../domain/entities/fixture_entity.dart';
import '../../domain/entities/tournament_entity.dart';
import '../../domain/repositories/tournament_repository.dart';
import '../data_sources/tournament_remote_data_source.dart';
import '../models/fixture_model.dart';
import '../models/tournament_model.dart';

class TournamentRepositoryImpl implements TournamentRepository {
  TournamentRepositoryImpl(this._dataSource, this._teamDataSource);

  final TournamentRemoteDataSource _dataSource;
  final TeamRemoteDataSource _teamDataSource;
  final _uuid = const Uuid();

  // ── Tournament CRUD ────────────────────────────────────────────────────────

  @override
  Future<TournamentEntity> createTournament(TournamentEntity tournament) async {
    final id = _uuid.v4();
    final model = TournamentModel.fromEntity(
      tournament.copyWith(id: id, createdAt: DateTime.now()),
    );
    await _dataSource.createTournament(model);
    return model.toEntity();
  }

  @override
  Future<TournamentEntity> createBracket({
    required String name,
    required String createdBy,
    required List<String> teamNames,
    Map<int, String> linkedTeamIdByIndex = const {},
    int prizeCount = 1,
    bool seriesEnabled = false,
    int seriesLength = 1,
    bool cleanSweepRule = false,
  }) async {
    final id = _uuid.v4();
    final entity = TournamentEntity(
      id: id,
      name: name,
      createdBy: createdBy,
      format: TournamentFormat.bracket,
      // Fixtures are generated up-front, so the bracket is immediately "active"
      // (consistent with knockout semantics: fixtures present ⇒ active).
      status: TournamentStatus.active,
      teamIds: linkedTeamIdByIndex.values.toList(),
      teamNames: teamNames,
      prizeCount: prizeCount,
      seriesEnabled: seriesEnabled,
      seriesLength: seriesLength,
      cleanSweepRule: cleanSweepRule,
      createdAt: DateTime.now(),
    );

    await _dataSource.createTournament(TournamentModel.fromEntity(entity));

    // name → registered-team-id, for the slots the organiser linked.
    final nameToId = <String, String>{
      for (final e in linkedTeamIdByIndex.entries)
        if (e.key < teamNames.length) teamNames[e.key]: e.value,
    };

    final fixtures = _buildKnockoutBracket(entity, teamNames, nameToId);
    for (final f in fixtures) {
      await _dataSource.addFixture(id, f);
    }

    return entity;
  }

  /// Team count that drives [BracketPlan]. Bracket-format tournaments seed from
  /// free-text [TournamentEntity.teamNames]; others use registered [teamIds].
  static int _teamCount(TournamentEntity t) =>
      t.format == TournamentFormat.bracket
          ? t.teamNames.length
          : t.teamIds.length;

  /// Whether the format uses a single-elimination bracket (knockout cascade).
  static bool _isBracketShaped(TournamentFormat f) =>
      f == TournamentFormat.knockout || f == TournamentFormat.bracket;

  @override
  Stream<List<TournamentEntity>> watchTournaments({TournamentStatus? status}) {
    String? statusStr;
    if (status != null) {
      statusStr = switch (status) {
        TournamentStatus.open => 'open',
        TournamentStatus.active => 'active',
        TournamentStatus.completed => 'completed',
      };
    }
    return _dataSource
        .watchTournaments(status: statusStr)
        .map((list) => list.map((m) => m.toEntity()).toList());
  }

  @override
  Future<void> updateTournament(TournamentEntity tournament) =>
      _dataSource.updateTournament(TournamentModel.fromEntity(tournament));

  @override
  Future<TournamentEntity?> getTournament(String id) async {
    final m = await _dataSource.getTournament(id);
    return m?.toEntity();
  }

  // ── Start: generate fixtures ───────────────────────────────────────────────

  @override
  Future<void> startTournament(String id) async {
    final tournament = await getTournament(id);
    if (tournament == null) return;

    // Resolve team document IDs → display names.
    final nameMap = <String, String>{}; // id → name
    for (final teamId in tournament.teamIds) {
      final team = await _teamDataSource.getTeamById(teamId);
      nameMap[teamId] = team?.name ?? teamId; // fallback to ID if fetch fails
    }
    // Reverse map: name → id (for fixture ID storage).
    final idMap = {for (final e in nameMap.entries) e.value: e.key};

    // Replace IDs with names for fixture building.
    final resolvedNames =
        tournament.teamIds.map((id) => nameMap[id] ?? id).toList();

    final fixtures = (tournament.format == TournamentFormat.roundRobin ||
            tournament.format == TournamentFormat.leagueKnockout)
        ? _buildRoundRobinFixtures(tournament, resolvedNames, idMap)
        : _buildKnockoutBracket(tournament, resolvedNames, idMap);

    for (final f in fixtures) {
      await _dataSource.addFixture(id, f);
    }

    final updated = TournamentModel.fromEntity(
      tournament.copyWith(status: TournamentStatus.active),
    );
    await _dataSource.updateTournament(updated);
  }

  /// Round-robin: every pair plays once. All fixtures live in `round = 1`.
  List<FixtureModel> _buildRoundRobinFixtures(
    TournamentEntity t,
    List<String> teamNames,
    Map<String, String> nameToId,
  ) {
    final fixtures = <FixtureModel>[];
    var slot = 0;
    for (int i = 0; i < teamNames.length; i++) {
      for (int j = i + 1; j < teamNames.length; j++) {
        fixtures.add(FixtureModel(
          id: _uuid.v4(),
          tournamentId: t.id,
          teamAName: teamNames[i],
          teamBName: teamNames[j],
          teamAId: nameToId[teamNames[i]],
          teamBId: nameToId[teamNames[j]],
          round: 1,
          slotIndex: slot++,
        ));
      }
    }
    return fixtures;
  }

  /// Knockout bracket builder.
  ///
  /// Handles arbitrary team counts (N >= 2) by giving the first `byeCount` teams
  /// a bye to round 2. Each fixture stores explicit `winnerNext` / `loserNext`
  /// pointers so the cascade in [updateFixture] is purely pointer-following —
  /// no formula has to know about bye placement.
  List<FixtureModel> _buildKnockoutBracket(
    TournamentEntity t,
    List<String> teamNames,
    Map<String, String> nameToId,
  ) {
    final teams = List<String>.from(teamNames);
    final n = teams.length;
    if (n < 2) return const [];

    final plan = BracketPlan.compute(n);
    final totalRounds = plan.totalRounds;
    final bracketSize = plan.bracketSize;
    final byeCount = plan.byeCount;
    final round1Matches = plan.round1Matches;
    final round2Slots = bracketSize ~/ 2;
    final isBye = plan.round2IsBye;

    // Pre-generate UUIDs for every fixture so we can wire pointers across rounds.
    String idFor(int round, int slot) => 'R${round}S$slot';
    final ids = <String, String>{};
    for (int r = 1; r <= totalRounds; r++) {
      final count = r == 1 ? round1Matches : bracketSize ~/ (1 << r);
      for (int s = 0; s < count; s++) {
        ids[idFor(r, s)] = _uuid.v4();
      }
    }
    String? thirdPlaceId;
    if (t.prizeCount >= 3 && plan.supportsThirdPlace) {
      thirdPlaceId = _uuid.v4();
    }

    // Build the mapping: round-1 fixture index -> (round-2 slot it feeds).
    // Walk round-2 slots in order; non-bye slots consume round-1 winners in
    // increasing fixture order.
    final r1ToR2Slot = <int, int>{};
    {
      int r1Feed = 0;
      for (int slot = 0; slot < round2Slots; slot++) {
        if (!isBye[slot]) {
          r1ToR2Slot[r1Feed] = slot;
          r1Feed++;
        }
      }
    }

    // First [byeCount] teams get byes; the remainder play in round 1.
    final byeTeams = teams.take(byeCount).toList();
    final r1Teams = teams.skip(byeCount).toList();

    final fixtures = <FixtureModel>[];

    // ── Round 1 ──────────────────────────────────────────────────────────────
    final semiRound = plan.semiFinalRound;
    for (int j = 0; j < round1Matches; j++) {
      final r2Slot = r1ToR2Slot[j]!;
      final r2FixtureIdx = r2Slot ~/ 2;
      final r2Side = r2Slot.isEven ? 'A' : 'B';

      final isSemi = (1 == semiRound); // Round 1 IS the semifinal when N is 3 or 4.
      final feedsThirdPlace =
          isSemi && thirdPlaceId != null && (j == 0 || j == 1);

      fixtures.add(FixtureModel(
        id: ids[idFor(1, j)]!,
        tournamentId: t.id,
        teamAName: r1Teams[2 * j],
        teamBName: r1Teams[2 * j + 1],
        teamAId: nameToId[r1Teams[2 * j]],
        teamBId: nameToId[r1Teams[2 * j + 1]],
        round: 1,
        slotIndex: j,
        winnerNextFixtureId: ids[idFor(2, r2FixtureIdx)],
        winnerNextSide: r2Side,
        loserNextFixtureId: feedsThirdPlace ? thirdPlaceId : null,
        loserNextSide: feedsThirdPlace ? (j == 0 ? 'A' : 'B') : null,
      ));
    }

    // ── Round 2 ──────────────────────────────────────────────────────────────
    // Pre-fill bye teams into their slots. Set pointers to round 3 (or null if
    // round 2 is the final, which happens at N=3..4).
    if (totalRounds >= 2) {
      int byeIdx = 0;
      final r2FixtureCount = round2Slots ~/ 2;
      for (int k = 0; k < r2FixtureCount; k++) {
        final slotA = 2 * k;
        final slotB = 2 * k + 1;
        final teamA = isBye[slotA] ? byeTeams[byeIdx++] : '';
        final teamB = isBye[slotB] ? byeTeams[byeIdx++] : '';

        String? nextId;
        String? nextSide;
        if (totalRounds > 2) {
          nextId = ids[idFor(3, k ~/ 2)];
          nextSide = k.isEven ? 'A' : 'B';
        }

        final isSemi = (2 == semiRound);
        final feedsThirdPlace =
            isSemi && thirdPlaceId != null && (k == 0 || k == 1);

        fixtures.add(FixtureModel(
          id: ids[idFor(2, k)]!,
          tournamentId: t.id,
          teamAName: teamA,
          teamBName: teamB,
          teamAId: teamA.isNotEmpty ? nameToId[teamA] : null,
          teamBId: teamB.isNotEmpty ? nameToId[teamB] : null,
          round: 2,
          slotIndex: k,
          winnerNextFixtureId: nextId,
          winnerNextSide: nextSide,
          loserNextFixtureId: feedsThirdPlace ? thirdPlaceId : null,
          loserNextSide: feedsThirdPlace ? (k == 0 ? 'A' : 'B') : null,
        ));
      }
    }

    // ── Rounds 3..totalRounds ───────────────────────────────────────────────
    for (int r = 3; r <= totalRounds; r++) {
      final slotsInRound = bracketSize ~/ (1 << r);
      for (int s = 0; s < slotsInRound; s++) {
        String? nextId;
        String? nextSide;
        if (r < totalRounds) {
          nextId = ids[idFor(r + 1, s ~/ 2)];
          nextSide = s.isEven ? 'A' : 'B';
        }
        final isSemi = (r == semiRound);
        final feedsThirdPlace =
            isSemi && thirdPlaceId != null && (s == 0 || s == 1);
        fixtures.add(FixtureModel(
          id: ids[idFor(r, s)]!,
          tournamentId: t.id,
          teamAName: '',
          teamBName: '',
          round: r,
          slotIndex: s,
          winnerNextFixtureId: nextId,
          winnerNextSide: nextSide,
          loserNextFixtureId: feedsThirdPlace ? thirdPlaceId : null,
          loserNextSide: feedsThirdPlace ? (s == 0 ? 'A' : 'B') : null,
        ));
      }
    }

    // ── 3rd-place playoff ────────────────────────────────────────────────────
    if (thirdPlaceId != null) {
      fixtures.add(FixtureModel(
        id: thirdPlaceId,
        tournamentId: t.id,
        teamAName: '',
        teamBName: '',
        round: totalRounds,
        slotIndex: 0,
        isThirdPlace: true,
      ));
    }

    return fixtures;
  }

  // ── Fixtures ───────────────────────────────────────────────────────────────

  @override
  Stream<List<FixtureEntity>> watchFixtures(String tournamentId) {
    return _dataSource
        .watchFixtures(tournamentId)
        .map((list) => list.map((m) => m.toEntity()).toList());
  }

  /// Updates a fixture and runs the bracket cascade when it transitions to
  /// completed.
  ///
  /// Cascade is purely pointer-following: read `winnerNextFixtureId` /
  /// `loserNextFixtureId` from the just-completed fixture and write the
  /// winner / loser team into the referenced slot.
  @override
  Future<void> updateFixture(FixtureEntity fixture) async {
    final allBefore =
        await _dataSource.watchFixtures(fixture.tournamentId).first;
    final previous = allBefore.firstWhere(
      (f) => f.id == fixture.id,
      orElse: () => FixtureModel.fromEntity(fixture),
    );

    await _dataSource.updateFixture(
        fixture.tournamentId, FixtureModel.fromEntity(fixture));

    final justCompleted = fixture.completed && !previous.completed;
    if (!justCompleted || fixture.winnerTeamName == null) return;

    final tournament = await getTournament(fixture.tournamentId);
    if (tournament == null) return;

    if (_isBracketShaped(tournament.format)) {
      await _cascadeKnockout(tournament, fixture, allBefore);
    } else if (tournament.format == TournamentFormat.leagueKnockout) {
      if (fixture.round == 1 && !fixture.isThirdPlace) {
        await _maybeStartKnockoutStage(tournament);
      } else {
        await _cascadeKnockout(tournament, fixture, allBefore);
      }
    } else {
      await _maybeCompleteRoundRobin(tournament);
    }
  }

  Future<void> _cascadeKnockout(
    TournamentEntity tournament,
    FixtureEntity justCompleted,
    List<FixtureModel> allBefore,
  ) async {
    final winner = justCompleted.winnerTeamName!;
    final loser = winner == justCompleted.teamAName
        ? justCompleted.teamBName
        : justCompleted.teamAName;

    // Carry the team IDs along with the names.
    final winnerIsA = winner == justCompleted.teamAName;
    final winnerId = winnerIsA ? justCompleted.teamAId : justCompleted.teamBId;
    final loserId = winnerIsA ? justCompleted.teamBId : justCompleted.teamAId;

    Future<void> writeInto(
        String fixtureId, FixtureSide side, String team, String? teamId) async {
      final target = allBefore.firstWhere(
        (f) => f.id == fixtureId,
        orElse: () => throw StateError(
            'Downstream fixture $fixtureId missing from tournament ${tournament.id}'),
      );
      final updated = target.toEntity().copyWith(
            teamAName: side == FixtureSide.a ? team : target.teamAName,
            teamBName: side == FixtureSide.b ? team : target.teamBName,
            teamAId: side == FixtureSide.a ? teamId : target.teamAId,
            teamBId: side == FixtureSide.b ? teamId : target.teamBId,
          );
      await _dataSource.updateFixture(
          tournament.id, FixtureModel.fromEntity(updated));
    }

    if (justCompleted.winnerNextFixtureId != null &&
        justCompleted.winnerNextSide != null) {
      await writeInto(
        justCompleted.winnerNextFixtureId!,
        justCompleted.winnerNextSide!,
        winner,
        winnerId,
      );
    }
    if (justCompleted.loserNextFixtureId != null &&
        justCompleted.loserNextSide != null) {
      await writeInto(
        justCompleted.loserNextFixtureId!,
        justCompleted.loserNextSide!,
        loser,
        loserId,
      );
    }

    if (tournament.format == TournamentFormat.leagueKnockout) {
      await _maybeCompleteLeagueKnockout(tournament);
    } else {
      await _maybeCompleteKnockout(tournament);
    }
  }

  // ── League + Knockout ─────────────────────────────────────────────────────

  /// Once every league (round 1) fixture is done, seeds the knockout stage
  /// from the league table: top 4 → semi-finals (1v4, 2v3) + final (+ 3rd-place
  /// playoff when `prizeCount >= 3`); with fewer than 4 teams, top 2 → final.
  Future<void> _maybeStartKnockoutStage(TournamentEntity tournament) async {
    final fresh = await _dataSource.watchFixtures(tournament.id).first;
    if (fresh.any((f) => f.round >= 2)) return; // already generated
    final league = fresh.where((f) => f.round == 1 && !f.isThirdPlace).toList();
    if (league.isEmpty || league.any((f) => !f.completed)) return;

    final plan = leagueKnockoutPlan(
      leagueRanking: _rankFromStandings(league, 4),
      withThirdPlace: tournament.prizeCount >= 3,
    );
    if (plan.isEmpty) {
      await _maybeCompleteLeagueKnockout(tournament);
      return;
    }

    final idByName = <String, String?>{};
    for (final f in league) {
      idByName[f.teamAName] = f.teamAId;
      idByName[f.teamBName] = f.teamBId;
    }
    final ids = {for (final s in plan) s.key: _uuid.v4()};
    for (final s in plan) {
      await _dataSource.addFixture(
        tournament.id,
        FixtureModel(
          id: ids[s.key]!,
          tournamentId: tournament.id,
          teamAName: s.teamA ?? '',
          teamBName: s.teamB ?? '',
          teamAId: s.teamA == null ? null : idByName[s.teamA],
          teamBId: s.teamB == null ? null : idByName[s.teamB],
          round: s.round,
          slotIndex: s.slot,
          isThirdPlace: s.isThirdPlace,
          winnerNextFixtureId: s.winnerNextKey == null ? null : ids[s.winnerNextKey],
          winnerNextSide: s.winnerNextSide,
          loserNextFixtureId: s.loserNextKey == null ? null : ids[s.loserNextKey],
          loserNextSide: s.loserNextSide,
        ),
      );
    }
  }

  Future<void> _maybeCompleteLeagueKnockout(TournamentEntity tournament) async {
    final fresh = await _dataSource.watchFixtures(tournament.id).first;
    final knockout = fresh.where((f) => f.round >= 2).toList();
    if (knockout.isEmpty) return;
    final maxRound = knockout.map((f) => f.round).reduce(math.max);
    final finalFixture =
        knockout.firstWhere((f) => f.round == maxRound && !f.isThirdPlace);
    if (!finalFixture.completed) return;
    final thirdPlace = knockout.where((f) => f.isThirdPlace).toList();
    if (thirdPlace.isNotEmpty && !thirdPlace.first.completed) return;

    final league = fresh.where((f) => f.round == 1 && !f.isThirdPlace).toList();
    final ranking = <String>[];
    String loserOf(FixtureModel f) =>
        f.winnerTeamName == f.teamAName ? f.teamBName : f.teamAName;
    ranking
      ..add(finalFixture.winnerTeamName!)
      ..add(loserOf(finalFixture));
    if (thirdPlace.isNotEmpty) {
      ranking
        ..add(thirdPlace.first.winnerTeamName!)
        ..add(loserOf(thirdPlace.first));
    }
    // Fill any remaining prize places from the league table.
    for (final team in _rankFromStandings(league, 1 << 20)) {
      if (!ranking.contains(team)) ranking.add(team);
    }
    final completed = tournament.copyWith(
      status: TournamentStatus.completed,
      finalRanking: ranking.take(math.max(1, tournament.prizeCount)).toList(),
    );
    await _dataSource.updateTournament(TournamentModel.fromEntity(completed));
  }

  Future<void> _maybeCompleteKnockout(TournamentEntity tournament) async {
    final n = _teamCount(tournament);
    final plan = BracketPlan.compute(n);
    final totalRounds = plan.totalRounds;
    final fresh = await _dataSource.watchFixtures(tournament.id).first;

    final finalFixture = fresh.firstWhere(
      (f) => f.round == totalRounds && !f.isThirdPlace,
      orElse: () => throw StateError('No final fixture'),
    );
    if (!finalFixture.completed) return;

    final needsThirdPlace =
        tournament.prizeCount >= 3 && plan.supportsThirdPlace;
    FixtureModel? thirdPlaceFixture;
    if (needsThirdPlace) {
      thirdPlaceFixture = fresh.firstWhere((f) => f.isThirdPlace,
          orElse: () => throw StateError('No 3rd-place fixture'));
      if (!thirdPlaceFixture.completed) return;
    }

    final ranking = <String>[];
    final finalWinner = finalFixture.winnerTeamName!;
    final finalLoser = finalWinner == finalFixture.teamAName
        ? finalFixture.teamBName
        : finalFixture.teamAName;
    ranking.add(finalWinner);
    if (tournament.prizeCount >= 2) ranking.add(finalLoser);
    if (needsThirdPlace) {
      final tpWinner = thirdPlaceFixture!.winnerTeamName!;
      final tpLoser = tpWinner == thirdPlaceFixture.teamAName
          ? thirdPlaceFixture.teamBName
          : thirdPlaceFixture.teamAName;
      ranking.add(tpWinner);
      if (tournament.prizeCount >= 4) ranking.add(tpLoser);
    }

    final completed = tournament.copyWith(
      status: TournamentStatus.completed,
      finalRanking: ranking,
    );
    await _dataSource.updateTournament(TournamentModel.fromEntity(completed));
  }

  Future<void> _maybeCompleteRoundRobin(TournamentEntity tournament) async {
    final fresh = await _dataSource.watchFixtures(tournament.id).first;
    if (fresh.any((f) => !f.completed)) return;

    final ranking = _rankFromStandings(fresh, tournament.prizeCount);
    final completed = tournament.copyWith(
      status: TournamentStatus.completed,
      finalRanking: ranking,
    );
    await _dataSource.updateTournament(TournamentModel.fromEntity(completed));
  }

  List<String> _rankFromStandings(List<FixtureModel> fixtures, int topN) {
    final pts = <String, int>{};
    final scored = <String, int>{};
    for (final f in fixtures) {
      if (!f.completed) continue;
      final aWon = f.winnerTeamName == f.teamAName;
      pts[f.teamAName] = (pts[f.teamAName] ?? 0) + (aWon ? 3 : 0);
      pts[f.teamBName] = (pts[f.teamBName] ?? 0) + (aWon ? 0 : 3);
      scored[f.teamAName] = (scored[f.teamAName] ?? 0) + (f.teamAScore ?? 0);
      scored[f.teamBName] = (scored[f.teamBName] ?? 0) + (f.teamBScore ?? 0);
    }
    final teams = pts.keys.toList()
      ..sort((a, b) {
        final byPts = (pts[b] ?? 0).compareTo(pts[a] ?? 0);
        if (byPts != 0) return byPts;
        return (scored[b] ?? 0).compareTo(scored[a] ?? 0);
      });
    return teams.take(math.min(topN, teams.length)).toList();
  }
}
