import '../../match/domain/player_match_stats.dart';
import '../../user_profile/domain/entities/user_profile_entity.dart';

/// Player awards worked out from match stats (points scored).
///
/// * `playerOfTournament` — most points.
/// * `bestHandHitter` / `bestLegHitter` — most points among players whose
///   profile role is [PlayerRole.hand] / [PlayerRole.leg].
///
/// Best Defender is not here: defenders are not tracked individually, so it
/// stays an organiser pick. Players with 0 points never win. [totals] must
/// already be sorted best-first (as [computePlayerTotals] returns).
Map<String, String> computeAutoAwards(
  List<PlayerTotals> totals,
  Map<String, PlayerRole> roleByUid,
) {
  String label(PlayerTotals t) => '${t.name} · ${t.points} pts';

  PlayerTotals? best(bool Function(PlayerTotals) where) {
    for (final t in totals) {
      if (t.points > 0 && where(t)) return t;
    }
    return null;
  }

  final out = <String, String>{};
  final overall = best((_) => true);
  if (overall != null) out['playerOfTournament'] = label(overall);
  final hand = best((t) => roleByUid[t.uid] == PlayerRole.hand);
  if (hand != null) out['bestHandHitter'] = label(hand);
  final leg = best((t) => roleByUid[t.uid] == PlayerRole.leg);
  if (leg != null) out['bestLegHitter'] = label(leg);
  return out;
}
