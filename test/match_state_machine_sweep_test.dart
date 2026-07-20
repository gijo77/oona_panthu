import 'package:flutter_test/flutter_test.dart';
import 'package:oona_panthu/app/features/match/domain/entities/ball_outcome.dart';
import 'package:oona_panthu/app/features/match/domain/entities/match_entity.dart';
import 'package:oona_panthu/app/features/match/domain/entities/match_status.dart';
import 'package:oona_panthu/app/features/match/domain/entities/player.dart';
import 'package:oona_panthu/app/features/match/domain/entities/team.dart';
import 'package:oona_panthu/app/features/match/domain/state_machine/match_state_machine.dart';

/// 7 not-defended balls per point ×3 → reaching 7 points needs 21 not-defended
/// balls by the same striker (streak resets on each point, striker stays until
/// out).
const _ballsToWin = 21; // 7 points × 3 consecutive

Team _team(String n) => Team(
      name: n,
      players: List.generate(7, (i) => Player(name: '$n$i')),
    );

MatchEntity _match({required bool sweepRule}) => MatchEntity(
      id: 'm',
      createdBy: 'u',
      teamA: _team('A'),
      teamB: _team('B'),
      status: const MatchStatus(MatchStatusEnum.innings1),
      battingTeamId: 'teamA',
      defendingTeamId: 'teamB',
      cleanSweepRuleEnabled: sweepRule,
    );

MatchEntity _apply(MatchEntity m, BallOutcomeType t) =>
    applyBall(m, BallOutcome(t)).match;

MatchEntity _applyN(MatchEntity m, int n, BallOutcomeType t) {
  var cur = m;
  for (var i = 0; i < n; i++) {
    cur = _apply(cur, t);
  }
  return cur;
}

void main() {
  group('clean-sweep rule', () {
    test('first-innings sweep defers the win and starts the chase', () {
      final m = _applyN(
          _match(sweepRule: true), _ballsToWin, BallOutcomeType.notDefended);

      expect(m.status.value, MatchStatusEnum.innings2,
          reason: 'sweep should NOT complete the game');
      expect(m.sweepClinchedTeamId, 'teamA');
      expect(m.teamAScore, 7);
      expect(m.battingTeamId, 'teamB', reason: 'opponent now bats to chase');
      expect(m.winnerTeamId, isNull);
    });

    test('chaser reaching the target ties the game → rematch', () {
      var m = _applyN(
          _match(sweepRule: true), _ballsToWin, BallOutcomeType.notDefended);
      // Opponent (teamB) chases to the full target.
      m = _applyN(m, _ballsToWin, BallOutcomeType.notDefended);

      expect(m.status.value, MatchStatusEnum.completed);
      expect(m.isTie, isTrue);
      expect(m.winnerTeamId, isNull);
      expect(m.teamBScore, 7);
    });

    test('chaser all out short of the target → sweeper wins', () {
      var m = _applyN(
          _match(sweepRule: true), _ballsToWin, BallOutcomeType.notDefended);
      // Opponent gets all 7 out without scoring.
      m = _applyN(m, 7, BallOutcomeType.defended);

      expect(m.status.value, MatchStatusEnum.completed);
      expect(m.winnerTeamId, 'teamA');
      expect(m.isTie, isFalse);
    });

    test('rule OFF → first-innings target wins outright (unchanged behaviour)',
        () {
      final m = _applyN(
          _match(sweepRule: false), _ballsToWin, BallOutcomeType.notDefended);

      expect(m.status.value, MatchStatusEnum.completed);
      expect(m.winnerTeamId, 'teamA');
      expect(m.sweepClinchedTeamId, isNull);
      expect(m.isTie, isFalse);
    });
  });
}
