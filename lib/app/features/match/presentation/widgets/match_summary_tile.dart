import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/match_entity.dart';
import '../../domain/entities/match_status.dart';
import 'spectator_badge.dart';

/// 0 = live, 1 = not started yet, 2 = finished / cancelled.
int matchRank(MatchEntity m) => switch (m.status.value) {
      MatchStatusEnum.innings1 ||
      MatchStatusEnum.innings2 ||
      MatchStatusEnum.paused =>
        0,
      MatchStatusEnum.created || MatchStatusEnum.toss => 1,
      _ => 2,
    };

/// Compact tappable row for a match (status pill, teams and score).
class MatchSummaryTile extends StatelessWidget {
  const MatchSummaryTile({super.key, required this.match});
  final MatchEntity match;

  @override
  Widget build(BuildContext context) {
    final r = matchRank(match);
    final cancelled = match.status.value == MatchStatusEnum.cancelled;
    final (label, color) = cancelled
        ? ('Cancelled', Colors.grey.shade700)
        : switch (r) {
            0 => ('LIVE', AppTheme.live),
            1 => ('Upcoming', Colors.orange.shade700),
            _ => ('Result', AppTheme.primary),
          };
    final score = (r == 1 || cancelled)
        ? 'vs'
        : '${match.teamAScore} - ${match.teamBScore}';
    return GestureDetector(
      onTap: () => context.push(r == 2 && !cancelled
          ? '/match/${match.id}/detail'
          : '/match/${match.id}/view'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(label,
                style: TextStyle(
                    color: color, fontSize: 10, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text('${match.teamA.name}  $score  ${match.teamB.name}',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          if (r == 0) SpectatorBadge(matchId: match.id),
        ]),
      ),
    );
  }
}

