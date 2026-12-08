import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/ball_event.dart';
import '../../domain/entities/match_entity.dart';
import '../../domain/entities/match_format.dart';

/// Which team batted in [inning]. Innings alternate every time, so counting
/// back from the current innings works for every format (and clean-sweep).
String? teamBattingInInnings(MatchEntity m, int inning) {
  final batting = m.battingTeamId;
  final defending = m.defendingTeamId;
  if (batting == null || defending == null) return null;
  return (m.innings - inning).isEven ? batting : defending;
}

/// Every ball each player faced, grouped by innings (Murai).
///
/// Green dot = not defended, gold = that ball completed a team point,
/// red ✗ = defended (out).
class BallGridTab extends StatelessWidget {
  const BallGridTab({super.key, required this.match, required this.events});
  final MatchEntity match;
  final List<BallEvent> events;

  @override
  Widget build(BuildContext context) {
    final m = match;
    if (m.battingTeamId == null) {
      return Center(
        child: Text('The match has not started yet',
            style: TextStyle(color: AppTheme.muted)),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
      children: [
        _TeamGrid(match: m, events: events, teamKey: 'teamA'),
        const SizedBox(height: 14),
        _TeamGrid(match: m, events: events, teamKey: 'teamB'),
        const SizedBox(height: 14),
        const _GridLegend(),
      ],
    );
  }
}

class _TeamGrid extends StatelessWidget {
  const _TeamGrid(
      {required this.match, required this.events, required this.teamKey});
  final MatchEntity match;
  final List<BallEvent> events;
  final String teamKey;

  @override
  Widget build(BuildContext context) {
    final m = match;
    final team = m.teamAOrB(teamKey);
    final score = teamKey == 'teamA' ? m.teamAScore : m.teamBScore;
    final isMurai = m.format == MatchFormat.murai;

    // innings this team has batted in, oldest first
    final inningsBatted = <int>[
      for (var n = 1; n <= m.innings; n++)
        if (teamBattingInInnings(m, n) == teamKey) n,
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text(team.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 15)),
            ),
            Text('$score pts',
                style: TextStyle(
                    fontWeight: FontWeight.w800, color: AppTheme.primary)),
          ]),
          const SizedBox(height: 10),
          for (var i = 0; i < team.players.length; i++)
            if (i < 7) ...[
              _PlayerRow(
                index: i,
                name: team.players[i].name,
                points: m.playerPoints['$teamKey:$i'] ?? 0,
                balls: [
                  for (final n in inningsBatted)
                    (
                      innings: n,
                      events: events
                          .where((e) =>
                              (e.innings ?? 1) == n &&
                              e.strikerPlayerIndex == i)
                          .toList(),
                    ),
                ],
                showInnings: isMurai && inningsBatted.length > 1,
              ),
              if (i < 6) const Divider(height: 14),
            ],
        ],
      ),
    );
  }
}

typedef _InningsBalls = ({int innings, List<BallEvent> events});

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({
    required this.index,
    required this.name,
    required this.points,
    required this.balls,
    required this.showInnings,
  });
  final int index;
  final String name;
  final int points;
  final List<_InningsBalls> balls;
  final bool showInnings;

  @override
  Widget build(BuildContext context) {
    final any = balls.any((b) => b.events.isNotEmpty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Text('${index + 1}  ',
              style: TextStyle(color: AppTheme.muted, fontSize: 12)),
          Expanded(
            child: Text(name.isEmpty ? 'Player ${index + 1}' : name,
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          if (points > 0)
            Text('$points pt${points == 1 ? '' : 's'}',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary)),
        ]),
        const SizedBox(height: 6),
        if (!any)
          Text('Yet to bat',
              style: TextStyle(fontSize: 12, color: AppTheme.faint))
        else
          Wrap(
            spacing: 5,
            runSpacing: 5,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (var g = 0; g < balls.length; g++)
                if (balls[g].events.isNotEmpty) ...[
                  if (showInnings)
                    Padding(
                      padding: const EdgeInsets.only(right: 2),
                      child: Text('M${g + 1}',
                          style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.muted)),
                    ),
                  for (final e in balls[g].events) _BallDot(event: e),
                  if (showInnings) const SizedBox(width: 6),
                ],
            ],
          ),
      ],
    );
  }
}

class _BallDot extends StatelessWidget {
  const _BallDot({required this.event});
  final BallEvent event;

  @override
  Widget build(BuildContext context) {
    final Color color;
    final Widget child;
    if (event.out) {
      color = const Color(0xFFEF4444);
      child = const Icon(Icons.close_rounded, size: 14, color: Colors.white);
    } else if (event.teamPointAwarded) {
      color = const Color(0xFFF59E0B);
      child = const Icon(Icons.star_rounded, size: 14, color: Colors.white);
    } else {
      color = const Color(0xFF22C55E);
      child = const Icon(Icons.check_rounded, size: 14, color: Colors.white);
    }
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Center(child: child),
    );
  }
}

class _GridLegend extends StatelessWidget {
  const _GridLegend();

  @override
  Widget build(BuildContext context) {
    Widget item(Color c, IconData i, String t) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(color: c, shape: BoxShape.circle),
              child: Icon(i, size: 11, color: Colors.white),
            ),
            const SizedBox(width: 5),
            Text(t, style: TextStyle(fontSize: 11, color: AppTheme.muted)),
          ],
        );
    return Wrap(spacing: 14, runSpacing: 6, children: [
      item(const Color(0xFF22C55E), Icons.check_rounded, 'Not defended'),
      item(const Color(0xFFF59E0B), Icons.star_rounded, 'Point scored'),
      item(const Color(0xFFEF4444), Icons.close_rounded, 'Defended (out)'),
    ]);
  }
}
