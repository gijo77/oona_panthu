import 'package:flutter_test/flutter_test.dart';

import 'package:oona_panthu/app/features/match/domain/entities/ball_outcome.dart';
import 'package:oona_panthu/app/features/match/domain/entities/match_entity.dart';
import 'package:oona_panthu/app/features/match/domain/entities/match_status.dart';
import 'package:oona_panthu/app/features/match/domain/entities/player.dart';
import 'package:oona_panthu/app/features/match/domain/entities/team.dart';
import 'package:oona_panthu/app/features/match/domain/state_machine/match_state_machine.dart';

void main() {
  late MatchEntity match;
  late Team teamA;
  late Team teamB;

  setUp(() {
    teamA = Team(
      name: 'Team A',
      players: List.generate(7, (i) => Player(name: 'A$i')),
    );
    teamB = Team(
      name: 'Team B',
      players: List.generate(7, (i) => Player(name: 'B$i')),
    );
    match = MatchEntity(
      id: 'test-id',
      createdBy: 'user',
      teamA: teamA,
      teamB: teamB,
      status: const MatchStatus(MatchStatusEnum.innings1),
      battingTeamId: 'teamA',
      defendingTeamId: 'teamB',
      teamAScore: 0,
      teamBScore: 0,
      currentStrikerIndex: 0,
      outsCount: 0,
      innings: 1,
    );
  });

  test('3 consecutive not defended gives 1 team point', () {
    var m = match;
    for (var i = 0; i < 3; i++) {
      final r = applyBall(m, const BallOutcome(BallOutcomeType.notDefended));
      m = r.match;
    }
    expect(m.teamAScore, 1);
    expect(m.consecutiveNotDefendedByPlayerIndex[0], 0);
  });

  test('2nd defended ball marks player out', () {
    var m = match;
    final r1 = applyBall(m, const BallOutcome(BallOutcomeType.defended));
    m = r1.match;
    expect(m.currentStrikerIndex, 0);
    final r2 = applyBall(m, const BallOutcome(BallOutcomeType.defended));
    m = r2.match;
    expect(r2.event.out, true);
    expect(m.currentStrikerIndex, 1);
    expect(m.outsCount, 1);
  });

  test('defended resets consecutive', () {
    var m = match;
    m = applyBall(m, const BallOutcome(BallOutcomeType.notDefended)).match;
    m = applyBall(m, const BallOutcome(BallOutcomeType.notDefended)).match;
    expect(m.consecutiveNotDefendedByPlayerIndex[0], 2);
    m = applyBall(m, const BallOutcome(BallOutcomeType.defended)).match;
    expect(m.consecutiveNotDefendedByPlayerIndex[0], 0);
  });
}
