import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/simple_page_scaffold.dart';
import '../../../auth/auth.dart';
import '../../../match/domain/entities/match_entity.dart';
import '../../../match/infra/providers/match_providers.dart';
import '../../../match/presentation/widgets/match_summary_tile.dart';

/// Matches the signed-in user plays in or created: live, upcoming, recent.
class MyGamesPage extends ConsumerWidget {
  const MyGamesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(currentUserProvider)?.uid;
    final async = ref.watch(allMatchesProvider);
    final all = async.valueOrNull ?? const <MatchEntity>[];
    final mine = all.where((m) {
      if (uid == null) return false;
      return m.createdBy == uid ||
          [...m.teamA.players, ...m.teamB.players].any((p) => p.id == uid);
    }).toList();

    List<MatchEntity> bucket(int rank) =>
        mine.where((m) => matchRank(m) == rank).toList();

    Widget section(String title, List<MatchEntity> list) => list.isEmpty
        ? const SizedBox.shrink()
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 0, 8),
                child: Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 15)),
              ),
              for (final m in list) MatchSummaryTile(match: m),
            ],
          );

    return SimplePageScaffold(
      title: 'My Games',
      subtitle: 'Recent and upcoming matches',
      children: [
        if (async.isLoading && all.isEmpty)
          const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: CircularProgressIndicator()))
        else if (mine.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Center(
              child: Text('You have no matches yet',
                  style: TextStyle(color: AppTheme.muted)),
            ),
          )
        else ...[
          section('Live', bucket(0)),
          section('Upcoming', bucket(1)),
          section('Recent', bucket(2)),
        ],
      ],
    );
  }
}
