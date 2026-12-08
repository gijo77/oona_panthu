import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/simple_page_scaffold.dart';
import '../../../auth/auth.dart';
import '../../../match/domain/entities/match_status.dart';
import '../../../match/domain/player_match_stats.dart';
import '../../../match/infra/providers/match_providers.dart';

/// The signed-in player's record: totals plus a match-by-match breakdown.
class MyPerformancePage extends ConsumerWidget {
  const MyPerformancePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(currentUserProvider)?.uid;
    final async = ref.watch(allMatchesProvider);
    final completed = (async.valueOrNull ?? const [])
        .where((m) => m.status.value == MatchStatusEnum.completed)
        .toList();
    final lines = uid == null ? <PlayerMatchLine>[] : playerMatchLines(uid, completed);
    final totals = lines.fold<PlayerTotals>(
      PlayerTotals(key: uid ?? '', name: ''),
      (t, l) => t.add(
        matches: 1,
        wins: l.won ? 1 : 0,
        points: l.points,
        balls: l.balls,
        outs: l.outs,
      ),
    );

    Widget stat(String label, String value) => Expanded(
          child: Column(children: [
            Text(value,
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primary)),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(fontSize: 11, color: AppTheme.muted)),
          ]),
        );

    return SimplePageScaffold(
      title: 'My Performance',
      subtitle: 'Your ball-by-ball record',
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(children: [
            Row(children: [
              stat('Matches', '${totals.matches}'),
              stat('Wins', '${totals.wins}'),
              stat('Points', '${totals.points}'),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              stat('Balls', '${totals.balls}'),
              stat('Outs', '${totals.outs}'),
              stat(
                  'Pts / match',
                  totals.matches == 0
                      ? '0'
                      : (totals.points / totals.matches).toStringAsFixed(1)),
            ]),
          ]),
        ),
        const SizedBox(height: 16),
        const Text('Match by match',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        const SizedBox(height: 8),
        if (lines.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Center(
              child: Text(
                  async.isLoading ? 'Loading…' : 'No completed matches yet',
                  style: TextStyle(color: AppTheme.muted)),
            ),
          ),
        for (final l in lines)
          GestureDetector(
            onTap: () => context.push('/match/${l.match.id}/detail'),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(children: [
                Icon(l.won ? Icons.emoji_events_rounded : Icons.remove_circle_outline_rounded,
                    color: l.won ? Colors.amber.shade700 : AppTheme.faint),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${l.match.teamA.name} vs ${l.match.teamB.name}',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      if (l.match.createdAt != null)
                        Text(DateFormat('d MMM yyyy').format(l.match.createdAt!),
                            style: TextStyle(
                                fontSize: 11, color: AppTheme.muted)),
                    ],
                  ),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('${l.points} pt${l.points == 1 ? '' : 's'}',
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primary)),
                  Text('${l.balls} balls · ${l.outs} out',
                      style: TextStyle(fontSize: 11, color: AppTheme.muted)),
                ]),
              ]),
            ),
          ),
      ],
    );
  }
}
