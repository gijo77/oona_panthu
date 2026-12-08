import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../follow/domain/follow_entity.dart';
import '../../../follow/infra/follow_providers.dart';
import '../../../follow/presentation/follow_button.dart';
import '../../../tournament/domain/entities/tournament_entity.dart';
import '../../../tournament/infra/providers/tournament_providers.dart';
import '../../../user_profile/infra/providers/user_profile_providers.dart';
import '../../domain/entities/match_entity.dart';
import '../../domain/entities/match_status.dart';
import '../../infra/providers/match_providers.dart';
import 'spectator_badge.dart';

enum _Tab { matches, tournaments, followers, leaderboard }

/// Home dashboard: Matches / Tournaments / Followers / Leaderboard tabs.
///
/// "Matches of your interest" = live matches, plus matches in tournaments you
/// follow or featuring players you follow.
class HomeDashboard extends ConsumerStatefulWidget {
  const HomeDashboard({super.key});

  @override
  ConsumerState<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends ConsumerState<HomeDashboard> {
  _Tab _tab = _Tab.matches;

  static const _labels = {
    _Tab.matches: 'Matches',
    _Tab.tournaments: 'Tournaments',
    _Tab.followers: 'Followers',
    _Tab.leaderboard: 'Leaderboard',
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final t in _Tab.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(_labels[t]!),
                    selected: _tab == t,
                    onSelected: (_) => setState(() => _tab = t),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        switch (_tab) {
          _Tab.matches => const _InterestMatches(),
          _Tab.tournaments => const _FollowedTournaments(),
          _Tab.followers => const _PeopleToFollow(),
          _Tab.leaderboard => const _TopPlayers(),
        },
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.onViewAll, required this.child});
  final String title;
  final VoidCallback onViewAll;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text(title,
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.ink)),
            ),
            TextButton(onPressed: onViewAll, child: const Text('View all')),
          ]),
          child,
        ],
      );
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.fill,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(text,
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.muted)),
      );
}

// ── Matches of your interest ───────────────────────────────────────────────

int _rank(MatchEntity m) => switch (m.status.value) {
      MatchStatusEnum.innings1 ||
      MatchStatusEnum.innings2 ||
      MatchStatusEnum.paused =>
        0,
      MatchStatusEnum.created || MatchStatusEnum.toss => 1,
      _ => 2,
    };

class _InterestMatches extends ConsumerWidget {
  const _InterestMatches();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(allMatchesProvider).valueOrNull ?? const <MatchEntity>[];
    final tIds = ref.watch(followedTournamentIdsProvider);
    final pIds = ref.watch(followedPlayerIdsProvider);

    bool interesting(MatchEntity m) {
      if (_rank(m) == 0) return true; // everything live
      if (m.tournamentId != null && tIds.contains(m.tournamentId)) return true;
      return [...m.teamA.players, ...m.teamB.players]
          .any((p) => p.id != null && pIds.contains(p.id));
    }

    final list = all.where(interesting).toList()
      ..sort((a, b) {
        final r = _rank(a).compareTo(_rank(b));
        if (r != 0) return r;
        return (b.scheduledAt ?? b.createdAt ?? DateTime(0))
            .compareTo(a.scheduledAt ?? a.createdAt ?? DateTime(0));
      });

    return _Section(
      title: 'Matches of your interest',
      onViewAll: () => context.push('/matches'),
      child: list.isEmpty
          ? const _Empty('No live matches. Follow players or tournaments to see more here.')
          : Column(children: [for (final m in list.take(5)) _MatchRow(match: m)]),
    );
  }
}

class _MatchRow extends StatelessWidget {
  const _MatchRow({required this.match});
  final MatchEntity match;

  @override
  Widget build(BuildContext context) {
    final r = _rank(match);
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

// ── Followed tournaments ───────────────────────────────────────────────────

class _FollowedTournaments extends ConsumerWidget {
  const _FollowedTournaments();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(followedTournamentIdsProvider);
    final all = ref.watch(tournamentsProvider(null)).valueOrNull ??
        const <TournamentEntity>[];
    final list = all.where((t) => ids.contains(t.id)).toList();
    return _Section(
      title: 'Followed tournaments',
      onViewAll: () => context.push('/tournaments'),
      child: list.isEmpty
          ? const _Empty('Follow a tournament to see it here.')
          : Column(children: [
              for (final t in list.take(5))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                      child: Icon(Icons.emoji_events_rounded)),
                  title: Text(t.name),
                  subtitle: Text(switch (t.status) {
                    TournamentStatus.open => 'Not started',
                    TournamentStatus.active => 'In progress',
                    TournamentStatus.completed => 'Completed',
                  }),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/tournament/${t.id}'),
                ),
            ]),
    );
  }
}

// ── People to follow ───────────────────────────────────────────────────────

class _PeopleToFollow extends ConsumerWidget {
  const _PeopleToFollow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(leaderboardProvider).valueOrNull ?? const [];
    final following = ref.watch(followedPlayerIdsProvider).length;
    return _Section(
      title: 'Popular players · following $following',
      onViewAll: () => context.push('/leaderboard'),
      child: board.isEmpty
          ? const _Empty('No players to show yet.')
          : Column(children: [
              for (final e in board.take(8))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                      child: Text(e.playerName.isEmpty
                          ? '?'
                          : e.playerName[0].toUpperCase())),
                  title: Text(e.playerName),
                  subtitle: Text('${e.wins} wins · ${e.matchesPlayed} played'),
                  trailing: FollowButton(
                    targetId: e.uid,
                    targetName: e.playerName,
                    type: FollowType.player,
                  ),
                  onTap: () => context.push('/player/${e.uid}'),
                ),
            ]),
    );
  }
}

// ── Leaderboard preview ────────────────────────────────────────────────────

class _TopPlayers extends ConsumerWidget {
  const _TopPlayers();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final board = ref.watch(leaderboardProvider).valueOrNull ?? const [];
    return _Section(
      title: 'Top players',
      onViewAll: () => context.push('/leaderboard'),
      child: board.isEmpty
          ? const _Empty('No completed matches yet.')
          : Column(children: [
              for (var i = 0; i < board.length && i < 5; i++)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(child: Text('${i + 1}')),
                  title: Text(board[i].playerName),
                  trailing: Text('${board[i].wins} wins',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  onTap: () => context.push('/player/${board[i].uid}'),
                ),
            ]),
    );
  }
}
