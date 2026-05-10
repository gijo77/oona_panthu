import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/ball_outcome.dart';
import '../../domain/entities/match_entity.dart';
import '../../domain/state_machine/match_state_machine.dart';
import '../../infra/providers/match_providers.dart';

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

  /// Undo history — newest entry is last.
  final _historyStack = <_UndoEntry>[];

  /// Whether there is at least one ball that can be undone.
  bool get canUndo => _historyStack.isNotEmpty;

  Future<void> recordBall(BallOutcome outcome) async {
    state = const AsyncValue.loading();
    try {
      final match = _ref.read(matchStreamProvider(_matchId)).valueOrNull;
      if (match == null) {
        state = AsyncValue.error(Exception('Match not found'), StackTrace.current);
        return;
      }
      if (match.battingTeamId == null || match.defendingTeamId == null) {
        state = AsyncValue.error(Exception('Match not started'), StackTrace.current);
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

      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> undoBall() async {
    if (_historyStack.isEmpty) return;

    state = const AsyncValue.loading();
    try {
      final entry = _historyStack.removeLast();
      await _ref.read(matchRepositoryProvider).undoBall(
            matchId: _matchId,
            previousMatch: entry.match,
            eventId: entry.eventId,
          );
      state = const AsyncValue.data(null);
    } catch (e, st) {
      // Put the entry back so the user can retry.
      state = AsyncValue.error(e, st);
    }
  }
}
