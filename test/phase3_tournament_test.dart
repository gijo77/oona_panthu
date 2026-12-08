import 'package:flutter_test/flutter_test.dart';
import 'package:oona_panthu/app/features/match/domain/entities/match_format.dart';
import 'package:oona_panthu/app/features/tournament/data/models/tournament_model.dart';
import 'package:oona_panthu/app/features/tournament/data/pattil_repository.dart';
import 'package:oona_panthu/app/features/tournament/domain/bracket/league_knockout_plan.dart';
import 'package:oona_panthu/app/features/tournament/domain/entities/tournament_entity.dart';

void main() {
  group('leagueKnockoutPlan', () {
    final ranking = ['A', 'B', 'C', 'D', 'E'];

    test('top 4 → semis 1v4 and 2v3, then a final', () {
      final plan = leagueKnockoutPlan(leagueRanking: ranking, withThirdPlace: false);
      expect(plan.map((s) => s.key), ['sf1', 'sf2', 'final']);
      expect((plan[0].teamA, plan[0].teamB), ('A', 'D'));
      expect((plan[1].teamA, plan[1].teamB), ('B', 'C'));
      expect(plan[0].winnerNextKey, 'final');
      expect(plan[0].winnerNextSide, 'A');
      expect(plan[1].winnerNextSide, 'B');
      expect(plan[0].loserNextKey, isNull);
      expect(plan[2].round, 3);
    });

    test('prizeCount >= 3 adds a 3rd-place playoff fed by semi losers', () {
      final plan = leagueKnockoutPlan(leagueRanking: ranking, withThirdPlace: true);
      expect(plan.map((s) => s.key), ['sf1', 'sf2', 'final', 'third']);
      expect(plan[0].loserNextKey, 'third');
      expect(plan[1].loserNextSide, 'B');
      expect(plan[3].isThirdPlace, isTrue);
    });

    test('fewer than 4 teams → top two play a final; fewer than 2 → nothing', () {
      final three = leagueKnockoutPlan(
          leagueRanking: ['A', 'B', 'C'], withThirdPlace: true);
      expect(three.single.key, 'final');
      expect((three.single.teamA, three.single.teamB), ('A', 'B'));
      expect(leagueKnockoutPlan(leagueRanking: ['A'], withThirdPlace: false),
          isEmpty);
    });
  });

  test('tournament profile fields, format and awards round-trip', () {
    final e = TournamentEntity(
      id: '2ce67e90-eed6-40cc-8476-80b701771dc9',
      name: 'KOT',
      createdBy: 'u',
      format: TournamentFormat.leagueKnockout,
      status: TournamentStatus.open,
      teamIds: const ['t1'],
      groundName: 'Midalakadu',
      coordinatorPhone: '99',
      ballType: BallType.cloth,
      matchFormat: MatchFormat.murai,
      muraiCount: 4,
      awards: const {'bestDefender': 'Ajay (KA)'},
      endDate: DateTime(2026, 12, 20),
    );
    final back = TournamentModel.fromJson(TournamentModel.fromEntity(e).toJson())
        .toEntity();
    expect(back.format, TournamentFormat.leagueKnockout);
    expect(back.groundName, 'Midalakadu');
    expect(back.ballType, BallType.cloth);
    expect(back.matchFormat, MatchFormat.murai);
    expect(back.muraiCount, 4);
    expect(back.awards['bestDefender'], 'Ajay (KA)');
    expect(back.endDate, DateTime(2026, 12, 20));
    expect(e.shortId, '#TNT-2CE67E');
  });

  test('pattilCounts ranks players by number of Pattils', () {
    PattilEntry p(String n) =>
        PattilEntry(id: n, playerName: n, teamName: 'T');
    final counts = pattilCounts([p('Sivan'), p('Ajay'), p('Sivan')]);
    expect(counts.first.key, 'Sivan');
    expect(counts.first.value, 2);
  });
}
