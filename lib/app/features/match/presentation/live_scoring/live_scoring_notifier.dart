import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../domain/entities/ball_outcome.dart';
import '../../domain/entities/match_entity.dart';
import '../../domain/entities/match_status.dart';
import '../../domain/state_machine/match_state_machine.dart';
import '../../infra/providers/match_providers.dart';
import '../../../tournament/infra/providers/tournament_providers.dart';

final liveScoringNotifierProvider =
    StateNotifierProvider.autoDispose.family<LiveScoringNotifier, AsyncValue<void>, String>(
  (ref, matchId) {
    return LiveScoringNotifier(ref, matchId);
  },
);

/// Holds one undo step: the match state *before* a ball was applied,
/// and the Firestore event document ID that was created for that ball.
typedef _UndoEntry = ({MatchEntity match, String eventId});

class LiveScoringNotifier extends StateNotifier<AsyncValue<void>> {
  LiveScoringNotifier(this._ref, this._matchId) : super(const AsyncValue.data(null));

  final Ref _ref;
  final String _matchId;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _safeSetState(AsyncValue<void> value) {
    if (!_disposed) state = value;
  }

  /// Undo history — newest entry is last.
  final _historyStack = <_UndoEntry>[];

  /// Whether there is at least one ball that can be undone.
  bool get canUndo => _historyStack.isNotEmpty;

  Future<void> recordBall(BallOutcome outcome) async {
    _safeSetState(const AsyncValue.loading());
    try {
      final match = _ref.read(matchStreamProvider(_matchId)).valueOrNull;
      if (match == null) {
        _safeSetState(AsyncValue.error(Exception('Match not found'), StackTrace.current));
        return;
      }
      if (match.battingTeamId == null || match.defendingTeamId == null) {
        _safeSetState(AsyncValue.error(Exception('Match not started'), StackTrace.current));
        return;
      }

      // Snapshot current state BEFORE applying the ball (for undo).
      final snapshotBefore = match;

      final result = applyBall(match, outcome);
      final eventId = await _ref.read(matchRepositoryProvider).recordBall(
            matchId: _matchId,
            updatedMatch: result.match,
            event: result.event,
          );

      // Push the pre-ball state + the new event ID onto the history stack.
      _historyStack.add((match: snapshotBefore, eventId: eventId));

      // If match just completed, update career stats and tournament fixture.
      // These are fire-and-forget — they must not write back to state.
      if (result.match.status.value == MatchStatusEnum.completed) {
        // A tie (clean-sweep chase) doesn't count towards anyone's record.
        if (!result.match.isTie) _updateCareerStats(result.match);
        _recordFixtureGame(result.match);
      }

      _safeSetState(const AsyncValue.data(null));
    } catch (e, st) {
      _safeSetState(AsyncValue.error(e, st));
    }
  }

  /// Updates career stats in Firestore for all registered players.
  Future<void> _updateCareerStats(MatchEntity completedMatch) async {
    try {
      final firestore = FirebaseFirestore.instanceFor(
        app: Firebase.app(),
        databaseId: 'us-central1',
      );

      Future<void> updatePlayer(String uid, bool isTeamA) async {
        final myScore =
            isTeamA ? completedMatch.teamAScore : completedMatch.teamBScore;
        final oppScore =
            isTeamA ? completedMatch.teamBScore : completedMatch.teamAScore;
        final myTeamId = isTeamA ? 'teamA' : 'teamB';
        final won = completedMatch.winnerTeamId == myTeamId;
        final docRef = firestore
            .collection('users')
            .doc(uid)
            .collection('stats')
            .doc('career');
        await docRef.set(
          {
            'matchesPlayed': FieldValue.increment(1),
            'matchesWon': FieldValue.increment(won ? 1 : 0),
            'totalPointsFor': FieldValue.increment(myScore),
            'totalPointsAgainst': FieldValue.increment(oppScore),
          },
          SetOptions(merge: true),
        );
      }

      for (final player in completedMatch.teamA.players) {
        if (player.id != null && player.id!.isNotEmpty) {
          await updatePlayer(player.id!, true);
        }
      }
      for (final player in completedMatch.teamB.players) {
        if (player.id != null && player.id!.isNotEmpty) {
          await updatePlayer(player.id!, false);
        }
      }
    } catch (_) {
      // Career stats update is best-effort; don't surface errors
    }
  }

  /// Records a finished game against its tournament fixture.
  ///
  /// Single-game fixtures complete immediately (today's behaviour). For a
  /// best-of series, this updates the games tally and only marks the fixture
  /// completed (→ bracket cascade) once a team clinches the series. A tie
  /// (clean-sweep chase) is a void game that leaves the fixture open for a
  /// rematch. Only runs for matches created from a fixture (`fixtureId` set).
  Future<void> _recordFixtureGame(MatchEntity completedMatch) async {
    if (completedMatch.fixtureId == null ||
        completedMatch.tournamentId == null) {
      return;
    }

    try {
      final repo = _ref.read(tournamentRepositoryProvider);
      final tournament = await repo.getTournament(completedMatch.tournamentId!);
      final fixtures =
          await repo.watchFixtures(completedMatch.tournamentId!).first;
      final fixture = fixtures.firstWhere(
        (f) => f.id == completedMatch.fixtureId,
        orElse: () => throw StateError('Fixture not found'),
      );

      // Idempotency: this game has already been counted (e.g. a repeated
      // completion callback) — do nothing.
      if (fixture.gameMatchIds.contains(completedMatch.id)) return;

      final history = [...fixture.gameMatchIds, completedMatch.id];
      final winnerName = switch (completedMatch.winnerTeamId) {
        'teamA' => completedMatch.teamA.name,
        'teamB' => completedMatch.teamB.name,
        _ => null,
      };

      final seriesOn = tournament != null &&
          tournament.seriesEnabled &&
          tournament.seriesLength > 1;

      // Tie / void game (clean-sweep chase): clear the active game so a rematch
      // can be started; leave the tally and completion untouched.
      if (winnerName == null || completedMatch.isTie) {
        await repo.updateFixture(
            fixture.copyWith(matchId: null, gameMatchIds: history));
        return;
      }

      if (!seriesOn) {
        // Single game decides the fixture.
        await repo.updateFixture(fixture.copyWith(
          completed: true,
          winnerTeamName: winnerName,
          teamAScore: completedMatch.teamAScore,
          teamBScore: completedMatch.teamBScore,
          matchId: null,
          gameMatchIds: history,
        ));
        return;
      }

      // ── Best-of series ──
      final winnerIsA = winnerName == fixture.teamAName;
      final gamesA = fixture.gamesWonA + (winnerIsA ? 1 : 0);
      final gamesB = fixture.gamesWonB + (winnerIsA ? 0 : 1);
      final needed = tournament.gamesToWinSeries;
      final clinched = gamesA >= needed || gamesB >= needed;

      await repo.updateFixture(fixture.copyWith(
        gamesWonA: gamesA,
        gamesWonB: gamesB,
        // Surface the running tally through the score badges too.
        teamAScore: gamesA,
        teamBScore: gamesB,
        matchId: null,
        gameMatchIds: history,
        completed: clinched ? true : null,
        winnerTeamName: clinched
            ? (gamesA >= needed ? fixture.teamAName : fixture.teamBName)
            : null,
      ));
    } catch (_) {
      // Best-effort — don't surface errors to the scorer UI.
    }
  }

  /// Marks this match public (read-only web viewer) and returns the shareable
  /// live-score URL. Does not touch scoring state.
  Future<String> shareLiveLink() async {
    await _ref.read(matchRepositoryProvider).setMatchPublic(_matchId);
    return AppConstants.liveScoreUrl(_matchId);
  }

  Future<void> pauseMatch() async {
    _safeSetState(const AsyncValue.loading());
    try {
      await _ref.read(matchRepositoryProvider).pauseMatch(_matchId);
      _safeSetState(const AsyncValue.data(null));
    } catch (e, st) {
      _safeSetState(AsyncValue.error(e, st));
    }
  }

  Future<void> resumeMatch() async {
    _safeSetState(const AsyncValue.loading());
    try {
      await _ref.read(matchRepositoryProvider).resumeMatch(_matchId);
      _safeSetState(const AsyncValue.data(null));
    } catch (e, st) {
      _safeSetState(AsyncValue.error(e, st));
    }
  }

  Future<void> undoBall() async {
    if (_historyStack.isEmpty) return;

    _safeSetState(const AsyncValue.loading());
    try {
      final entry = _historyStack.removeLast();
      await _ref.read(matchRepositoryProvider).undoBall(
            matchId: _matchId,
            previousMatch: entry.match,
            eventId: entry.eventId,
          );
      _safeSetState(const AsyncValue.data(null));
    } catch (e, st) {
      // Put the entry back so the user can retry.
      _safeSetState(AsyncValue.error(e, st));
    }
  }
}
