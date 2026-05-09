import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/ball_outcome.dart';
import '../../domain/state_machine/match_state_machine.dart';
import '../../infra/providers/match_providers.dart';

final liveScoringNotifierProvider =
    StateNotifierProvider.autoDispose.family<LiveScoringNotifier, AsyncValue<void>, String>(
  (ref, matchId) {
    return LiveScoringNotifier(ref, matchId);
  },
);

class LiveScoringNotifier extends StateNotifier<AsyncValue<void>> {
  LiveScoringNotifier(this._ref, this._matchId) : super(const AsyncValue.data(null));

  final Ref _ref;
  final String _matchId;

  Future<void> recordBall(BallOutcome outcome) async {
    state = const AsyncValue.loading();
    try {
      // Read current match from the already-live stream — no extra Firestore round-trip.
      final match = _ref.read(matchStreamProvider(_matchId)).valueOrNull;
      if (match == null) {
        state = AsyncValue.error(Exception('Match not found'), StackTrace.current);
        return;
      }
      if (match.battingTeamId == null || match.defendingTeamId == null) {
        state = AsyncValue.error(Exception('Match not started'), StackTrace.current);
        return;
      }
      final result = applyBall(match, outcome);
      await _ref.read(matchRepositoryProvider).recordBall(
            matchId: _matchId,
            updatedMatch: result.match,
            event: result.event,
          );
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}
