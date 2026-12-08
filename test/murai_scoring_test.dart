import 'package:flutter_test/flutter_test.dart';
import 'package:oona_panthu/app/features/match/domain/entities/ball_outcome.dart';
import 'package:oona_panthu/app/features/match/domain/entities/match_entity.dart';
import 'package:oona_panthu/app/features/match/domain/entities/match_format.dart';
import 'package:oona_panthu/app/features/match/domain/entities/match_status.dart';
import 'package:oona_panthu/app/features/match/domain/entities/player.dart';
import 'package:oona_panthu/app/features/match/domain/entities/team.dart';
import 'package:oona_panthu/app/features/match/domain/state_machine/match_state_machine.dart';

Team _team(String n) => Team(
      name: n,
      players: List.generate(7, (i) => Player(name: '$n$i', id: '$n-uid$i')),
    );

MatchEntity _murai({int murai = 3}) => MatchEntity(
      id: 'm',
      createdBy: 'u',
      teamA: _team('A'),
      teamB: _team('B'),
      status: const MatchStatus(MatchStatusEnum.innings1),
      battingTeamId: 'teamA',
      defendingTeamId: 'teamB',
      tossWinnerTeamId: 'teamA',
      tossChoiceShootFirst: true,
      format: MatchFormat.murai,
      muraiCount: murai,
    );

MatchEntity _ball(MatchEntity m, BallOutcomeType t) =>
    applyBall(m, BallOutcome(t)).match;

/// Current striker scores [points] team points (3 not-defended balls each),
/// then every player is defended in turn so the innings ends.
MatchEntity _playInnings(MatchEntity m, {required int points}) {
  var cur = m;
  for (var i = 0; i < points * 3; i++) {
    cur = _ball(cur, BallOutcomeType.notDefended);
  }
  for (var i = 0; i < 7; i++) {
    cur = _ball(cur, BallOutcomeType.defended);
  }
  return cur;
}

void main() {
  test('Murai has no 7-point target: scoring past 7 does not end the match', () {
    var m = _murai();
    for (var i = 0; i < 8 * 3; i++) {
      m = _ball(m, BallOutcomeType.notDefended);
    }
    expect(m.teamAScore, 8);
    expect(m.status.value, MatchStatusEnum.innings1);
    expect(m.winnerTeamId, isNull);
  });

  test('a Murai ends when all 7 are out, then the teams swap with scores kept', () {
    final m = _playInnings(_murai(), points: 2);
    expect(m.innings, 2);
    expect(m.battingTeamId, 'teamB');
    expect(m.teamAScore, 2);
    expect(m.outsCount, 0);
    expect(m.status.value, MatchStatusEnum.innings2);
  });

  test('after muraiCount Murai each, higher total wins', () {
    var m = _murai(murai: 3);
    // 6 innings: A scores 2 each time, B scores 1 each time → A 6, B 3.
    for (var i = 1; i <= 6; i++) {
      m = _playInnings(m, points: i.isOdd ? 2 : 1);
    }
    expect(m.status.value, MatchStatusEnum.completed);
    expect(m.teamAScore, 6);
    expect(m.teamBScore, 3);
    expect(m.winnerTeamId, 'teamA');
    expect(m.isTie, isFalse);
  });

  test('level totals after the last Murai is a draw', () {
    var m = _murai(murai: 3);
    for (var i = 1; i <= 6; i++) {
      m = _playInnings(m, points: 1);
    }
    expect(m.status.value, MatchStatusEnum.completed);
    expect(m.winnerTeamId, isNull);
    expect(m.isTie, isTrue);
  });

  test('match does not finish before the final Murai', () {
    var m = _murai(murai: 3);
    for (var i = 1; i <= 5; i++) {
      m = _playInnings(m, points: 1);
    }
    expect(m.status.value, isNot(MatchStatusEnum.completed));
    expect(m.innings, 6);
  });

  test('per-player points, balls and outs are tallied by team and index', () {
    var m = _murai();
    for (var i = 0; i < 3; i++) {
      m = _ball(m, BallOutcomeType.notDefended); // player 0 scores 1 point
    }
    m = _ball(m, BallOutcomeType.defended); // player 0 out
    expect(m.playerPoints['teamA:0'], 1);
    expect(m.playerBalls['teamA:0'], 4);
    expect(m.playerOuts['teamA:0'], 1);
    expect(m.playerAt('teamA', 0)?.id, 'A-uid0');
  });

  test('battingTeamForInnings alternates from the toss choice', () {
    final m = _murai();
    expect(m.battingTeamForInnings(1), 'teamA');
    expect(m.battingTeamForInnings(2), 'teamB');
    expect(m.battingTeamForInnings(3), 'teamA');
    final defendFirst = m.copyWith(tossChoiceShootFirst: false);
    expect(defendFirst.battingTeamForInnings(1), 'teamB');
  });

  test('Pattam matches still end at 7 points and also tally players', () {
    var m = _murai().copyWith(format: MatchFormat.pattam);
    for (var i = 0; i < 7 * 3; i++) {
      m = _ball(m, BallOutcomeType.notDefended);
    }
    expect(m.status.value, MatchStatusEnum.completed);
    expect(m.winnerTeamId, 'teamA');
    expect(m.playerPoints['teamA:0'], 7);
  });
}
