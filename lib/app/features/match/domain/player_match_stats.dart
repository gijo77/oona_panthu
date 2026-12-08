import 'entities/match_entity.dart';
import 'entities/match_status.dart';

/// A player's totals across a set of matches.
class PlayerTotals {
  const PlayerTotals({
    required this.key,
    required this.name,
    this.uid,
    this.matches = 0,
    this.wins = 0,
    this.points = 0,
    this.balls = 0,
    this.outs = 0,
  });

  /// Stable id: the player's uid, or `name:<lowercase name>` for guests.
  final String key;
  final String name;
  final String? uid;
  final int matches;
  final int wins;
  final int points;
  final int balls;
  final int outs;

  PlayerTotals add({
    int matches = 0,
    int wins = 0,
    int points = 0,
    int balls = 0,
    int outs = 0,
  }) =>
      PlayerTotals(
        key: key,
        name: name,
        uid: uid,
        matches: this.matches + matches,
        wins: this.wins + wins,
        points: this.points + points,
        balls: this.balls + balls,
        outs: this.outs + outs,
      );
}

/// One player's contribution to a single match.
class PlayerMatchLine {
  const PlayerMatchLine({
    required this.match,
    required this.teamKey,
    required this.points,
    required this.balls,
    required this.outs,
  });
  final MatchEntity match;
  final String teamKey;
  final int points;
  final int balls;
  final int outs;

  bool get won => match.winnerTeamId == teamKey;
}

String _keyFor(String? uid, String name) =>
    (uid != null && uid.isNotEmpty) ? uid : 'name:${name.trim().toLowerCase()}';

/// Aggregates per-player stats over completed (non-tied) [matches].
///
/// Only matches scored after Phase 4 carry per-player tallies; older matches
/// still count towards matches played and wins but add no points.
/// Ranked by points scored (then wins, then fewer outs).
List<PlayerTotals> computePlayerTotals(Iterable<MatchEntity> matches) {
  final totals = <String, PlayerTotals>{};
  for (final m in matches) {
    if (m.status.value != MatchStatusEnum.completed) continue;
    for (final teamKey in const ['teamA', 'teamB']) {
      final players = m.teamAOrB(teamKey).players;
      for (var i = 0; i < players.length; i++) {
        final p = players[i];
        if (p.name.trim().isEmpty) continue;
        final k = _keyFor(p.id, p.name);
        final stat = '$teamKey:$i';
        final prev = totals[k] ??
            PlayerTotals(key: k, name: p.name, uid: (p.id?.isEmpty ?? true) ? null : p.id);
        totals[k] = prev.add(
          matches: 1,
          wins: m.winnerTeamId == teamKey ? 1 : 0,
          points: m.playerPoints[stat] ?? 0,
          balls: m.playerBalls[stat] ?? 0,
          outs: m.playerOuts[stat] ?? 0,
        );
      }
    }
  }
  final list = totals.values.toList()
    ..sort((a, b) {
      final byPts = b.points.compareTo(a.points);
      if (byPts != 0) return byPts;
      final byWins = b.wins.compareTo(a.wins);
      if (byWins != 0) return byWins;
      return a.outs.compareTo(b.outs);
    });
  return list;
}

/// The matches (newest first) in which [uid] played, with their tallies.
List<PlayerMatchLine> playerMatchLines(String uid, Iterable<MatchEntity> matches) {
  final lines = <PlayerMatchLine>[];
  for (final m in matches) {
    for (final teamKey in const ['teamA', 'teamB']) {
      final players = m.teamAOrB(teamKey).players;
      for (var i = 0; i < players.length; i++) {
        if (players[i].id != uid) continue;
        final stat = '$teamKey:$i';
        lines.add(PlayerMatchLine(
          match: m,
          teamKey: teamKey,
          points: m.playerPoints[stat] ?? 0,
          balls: m.playerBalls[stat] ?? 0,
          outs: m.playerOuts[stat] ?? 0,
        ));
      }
    }
  }
  lines.sort((a, b) => (b.match.createdAt ?? DateTime(0))
      .compareTo(a.match.createdAt ?? DateTime(0)));
  return lines;
}
