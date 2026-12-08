import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/simple_page_scaffold.dart';
import '../../../auth/auth.dart';
import '../../../team/infra/providers/team_providers.dart';
import '../../../tournament/domain/entities/tournament_entity.dart';
import '../../../tournament/infra/providers/tournament_providers.dart';
import '../../infra/providers/user_profile_providers.dart';

class _Honour {
  const _Honour(this.tournament, this.title, this.icon);
  final TournamentEntity tournament;
  final String title;
  final String icon;
}

const _places = ['Champions', 'Runners-up', 'Third place', 'Fourth place'];
const _medals = ['🥇', '🥈', '🥉', '🎖️'];

/// Tournament medals (your team's finishing place) and player awards.
class TrophiesPage extends ConsumerWidget {
  const TrophiesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(currentUserProvider)?.uid;
    final teams = ref.watch(allTeamsProvider).valueOrNull ?? const [];
    final tournaments = ref
            .watch(tournamentsProvider(TournamentStatus.completed))
            .valueOrNull ??
        const <TournamentEntity>[];
    final myName =
        uid == null ? null : ref.watch(userProfileProvider(uid)).valueOrNull?.playerName;

    final myTeams = {
      for (final t in teams)
        if (uid != null && t.players.any((p) => p.uid == uid)) t.name
    };

    final honours = <_Honour>[];
    for (final t in tournaments) {
      final ranking = t.finalRanking ?? const <String>[];
      for (var i = 0; i < ranking.length && i < _places.length; i++) {
        if (myTeams.contains(ranking[i])) {
          honours.add(_Honour(t, '${_places[i]} · ${ranking[i]}', _medals[i]));
        }
      }
      if (myName != null && myName.isNotEmpty) {
        for (final e in kAwardKeys.entries) {
          final v = t.awards[e.key];
          if (v != null && v.startsWith('$myName (')) {
            honours.add(_Honour(t, e.value, '🏅'));
          }
        }
      }
    }

    return SimplePageScaffold(
      title: 'Awards & Trophies',
      subtitle: 'Tournament medals and cups',
      children: [
        if (honours.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Column(children: [
              Icon(Icons.emoji_events_outlined, size: 56, color: AppTheme.faint),
              const SizedBox(height: 12),
              const Text('No trophies yet',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 6),
              Text(
                'Finish in the top places of a tournament, or be named a player award winner, and it will show up here.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.muted),
              ),
            ]),
          ),
        for (final h in honours)
          GestureDetector(
            onTap: () => context.push('/tournament/${h.tournament.id}'),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(children: [
                Text(h.icon, style: const TextStyle(fontSize: 30)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(h.title,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 15)),
                      Text(h.tournament.name,
                          style: TextStyle(color: AppTheme.muted, fontSize: 12)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ]),
            ),
          ),
      ],
    );
  }
}
