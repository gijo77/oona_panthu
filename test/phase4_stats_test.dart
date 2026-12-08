import 'package:flutter_test/flutter_test.dart';
import 'package:oona_panthu/app/features/match/domain/entities/match_entity.dart';
import 'package:oona_panthu/app/features/match/domain/entities/match_status.dart';
import 'package:oona_panthu/app/features/match/domain/entities/player.dart';
import 'package:oona_panthu/app/features/match/domain/entities/team.dart';
import 'package:oona_panthu/app/features/match/domain/player_match_stats.dart';
import 'package:oona_panthu/app/features/tournament/domain/auto_awards.dart';
import 'package:oona_panthu/app/features/user_profile/domain/entities/user_profile_entity.dart';

Team _team(String n) => Team(
      name: n,
      players: List.generate(7, (i) => Player(name: '$n$i', id: '$n$i')),
    );

MatchEntity _done({
  required String winner,
  Map<String, int> points = const {},
  Map<String, int> outs = const {},
}) =>
    MatchEntity(
      id: 'm${points.hashCode}',
      createdBy: 'u',
      teamA: _team('A'),
      teamB: _team('B'),
      status: const MatchStatus(MatchStatusEnum.completed),
      winnerTeamId: winner,
      playerPoints: points,
      playerOuts: outs,
    );

void main() {
  test('totals add up across matches and rank by points', () {
    final totals = computePlayerTotals([
      _done(winner: 'teamA', points: {'teamA:0': 3, 'teamB:1': 4}),
      _done(winner: 'teamB', points: {'teamA:0': 2, 'teamB:1': 2}),
    ]);
    expect(totals.first.name, 'B1');
    expect(totals.first.points, 6);
    final a0 = totals.firstWhere((t) => t.uid == 'A0');
    expect((a0.points, a0.matches, a0.wins), (5, 2, 1));
  });

  test('unfinished matches and blank names are ignored', () {
    final live = _done(winner: 'teamA', points: {'teamA:0': 9}).copyWith(
        status: const MatchStatus(MatchStatusEnum.innings1));
    expect(computePlayerTotals([live]), isEmpty);
  });

  test('playerMatchLines finds a player on either side', () {
    final m = _done(winner: 'teamB', points: {'teamB:2': 6});
    final lines = playerMatchLines('B2', [m]);
    expect(lines.single.points, 6);
    expect(lines.single.won, isTrue);
    expect(playerMatchLines('nobody', [m]), isEmpty);
  });

  test('auto awards: overall best, plus best by hand / leg role', () {
    final totals = computePlayerTotals([
      _done(winner: 'teamA', points: {
        'teamA:0': 9, // A0 all-rounder
        'teamA:1': 6, // A1 hand
        'teamB:0': 7, // B0 leg
        'teamB:1': 2, // B1 leg
      }),
    ]);
    final awards = computeAutoAwards(totals, {
      'A0': PlayerRole.allRounder,
      'A1': PlayerRole.hand,
      'B0': PlayerRole.leg,
      'B1': PlayerRole.leg,
    });
    expect(awards['playerOfTournament'], contains('A0'));
    expect(awards['bestHandHitter'], contains('A1'));
    expect(awards['bestLegHitter'], contains('B0'));
    expect(awards.containsKey('bestDefender'), isFalse);
  });

  test('players with zero points never win an award', () {
    final totals = computePlayerTotals([_done(winner: 'teamA')]);
    expect(computeAutoAwards(totals, {'A0': PlayerRole.hand}), isEmpty);
  });
}
