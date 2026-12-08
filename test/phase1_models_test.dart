import 'package:flutter_test/flutter_test.dart';
import 'package:oona_panthu/app/features/match/data/models/match_model.dart';
import 'package:oona_panthu/app/features/match/domain/entities/match_entity.dart';
import 'package:oona_panthu/app/features/match/domain/entities/match_format.dart';
import 'package:oona_panthu/app/features/match/domain/entities/match_status.dart';
import 'package:oona_panthu/app/features/match/domain/entities/team.dart';
import 'package:oona_panthu/app/features/team/domain/entities/team_entity.dart';
import 'package:oona_panthu/app/features/user_profile/domain/entities/user_profile_entity.dart';

void main() {
  test('match format, ball, schedule and cancel reason round-trip', () {
    final when = DateTime(2026, 12, 11, 8);
    final m = MatchEntity(
      id: 'm1',
      createdBy: 'u',
      teamA: const Team(name: 'A', players: []),
      teamB: const Team(name: 'B', players: []),
      status: const MatchStatus(MatchStatusEnum.cancelled),
      format: MatchFormat.murai,
      muraiCount: 5,
      ballType: BallType.leather,
      scheduledAt: when,
      cancelReason: 'Rain / weather',
    );
    final back = MatchModel.fromJson(MatchModel.fromEntity(m).toJson()).toEntity();
    expect(back.format, MatchFormat.murai);
    expect(back.muraiCount, 5);
    expect(back.ballType, BallType.leather);
    expect(back.scheduledAt, when);
    expect(back.cancelReason, 'Rain / weather');
    expect(back.status.value, MatchStatusEnum.cancelled);
  });

  test('old match documents default to Pattam with no ball type', () {
    final json = MatchModel.fromEntity(MatchEntity(
      id: 'm2',
      createdBy: 'u',
      teamA: const Team(name: 'A', players: []),
      teamB: const Team(name: 'B', players: []),
      status: const MatchStatus(MatchStatusEnum.created),
    )).toJson();
    expect(json.containsKey('format'), isFalse);
    final e = MatchModel.fromJson(json).toEntity();
    expect(e.format, MatchFormat.pattam);
    expect(e.ballType, isNull);
  });

  test('team short name falls back to initials', () {
    const t = TeamEntity(
      id: '1',
      name: 'Kattapuli A',
      players: [TeamPlayer(name: 'x')],
      captainIndex: 0,
      createdBy: 'u',
    );
    expect(t.displayShortName, 'KA');
    expect(t.copyWith(shortName: 'kat').displayShortName, 'kat');
  });

  test('player role parsing defaults to all rounder', () {
    expect(PlayerRole.fromString('leg'), PlayerRole.leg);
    expect(PlayerRole.fromString(null), PlayerRole.allRounder);
  });
}
