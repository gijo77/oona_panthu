import 'package:flutter_test/flutter_test.dart';
import 'package:oona_panthu/app/features/match/domain/entities/ball_event.dart';
import 'package:oona_panthu/app/features/match/domain/point_progress.dart';

BallEvent _notDefended(int idx, {bool point = false}) => BallEvent(
      strikerPlayerIndex: idx,
      outcomeNotDefended: true,
      teamPointAwarded: point,
      out: false,
    );

BallEvent _defended(int idx) => BallEvent(
      strikerPlayerIndex: idx,
      outcomeNotDefended: false,
      teamPointAwarded: false,
      out: true,
    );

void main() {
  group('computePointProgress', () {
    test('3 not-defended balls by the same player complete point 1', () {
      final events = [
        _notDefended(0),
        _notDefended(0),
        _notDefended(0, point: true),
      ];
      final progress = computePointProgress(events);

      expect(progress[0].pointNumber, 1);
      expect(progress[0].ballInPoint, 1);
      expect(progress[1].pointNumber, 1);
      expect(progress[1].ballInPoint, 2);
      expect(progress[2].pointNumber, 1);
      expect(progress[2].ballInPoint, 3);
    });

    test('after a point is scored, the next ball starts point 2 at ball 1',
        () {
      final events = [
        _notDefended(0),
        _notDefended(0),
        _notDefended(0, point: true),
        _notDefended(0),
      ];
      final progress = computePointProgress(events);

      expect(progress[3].pointNumber, 2);
      expect(progress[3].ballInPoint, 1);
    });

    test('a defended ball has no ballInPoint and does not advance the point',
        () {
      final events = [_notDefended(0), _defended(0)];
      final progress = computePointProgress(events);

      expect(progress[0].pointNumber, 1);
      expect(progress[0].ballInPoint, 1);
      expect(progress[1].pointNumber, 1);
      expect(progress[1].ballInPoint, isNull);
    });

    test('a new striker starts their own streak from 1, independent of the '
        'previous striker', () {
      final events = [
        _notDefended(0),
        _notDefended(0),
        _defended(0), // player 0 out — their streak is moot going forward
        _notDefended(1),
      ];
      final progress = computePointProgress(events);

      expect(progress[3].pointNumber, 1); // still chasing point 1
      expect(progress[3].ballInPoint, 1); // player 1's own first ball
    });
  });

  group('groupByPoint', () {
    test('groups balls under their point and marks the winner', () {
      final events = [
        _notDefended(0),
        _notDefended(0),
        _notDefended(0, point: true), // point 1 won by player 0
        _notDefended(1),
      ];
      final groups = groupByPoint(events, ['GIJO', 'VINISH']);

      expect(groups.length, 2);
      expect(groups[0].pointNumber, 1);
      expect(groups[0].balls.length, 3);
      expect(groups[0].scored, isTrue);
      expect(groups[0].scorerName, 'GIJO');

      expect(groups[1].pointNumber, 2);
      expect(groups[1].scored, isFalse);
      expect(groups[1].scorerName, isNull);
      expect(groups[1].balls.single.playerName, 'VINISH');
    });

    test('a mid-point out keeps both strikers in the same point group', () {
      final events = [
        _notDefended(0), // GIJO, point 1 ball 1
        _defended(0), // GIJO out, still point 1
        _notDefended(1), // VINISH continues point 1
      ];
      final groups = groupByPoint(events, ['GIJO', 'VINISH']);

      expect(groups.length, 1);
      expect(groups.single.pointNumber, 1);
      expect(groups.single.balls.map((b) => b.playerName).toList(),
          ['GIJO', 'GIJO', 'VINISH']);
      expect(groups.single.balls[1].event.out, isTrue);
    });

    test('falls back to Player N when the roster is missing a name', () {
      final groups = groupByPoint([_notDefended(4)], ['GIJO']);
      expect(groups.single.balls.single.playerName, 'Player 5');
    });
  });
}
