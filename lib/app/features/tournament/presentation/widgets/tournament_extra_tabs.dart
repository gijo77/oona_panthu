import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../auth/auth.dart';
import '../../../match/domain/entities/match_format.dart';
import '../../../team/domain/entities/team_entity.dart';
import '../../../team/infra/providers/team_providers.dart';
import '../../data/pattil_repository.dart';
import '../../domain/entities/fixture_entity.dart';
import '../../domain/entities/tournament_entity.dart';
import '../../infra/providers/tournament_providers.dart';
import '../../../match/domain/player_match_stats.dart';
import '../../../match/infra/providers/match_providers.dart';
import '../../domain/auto_awards.dart';

String _ballLabel(BallType b) => switch (b) {
      BallType.leather => 'Leather',
      BallType.cloth => 'Cloth',
      BallType.rubber => 'Rubber',
    };

Widget _card({required Widget child, EdgeInsets? padding}) => Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: padding ?? const EdgeInsets.all(16),
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );

// ─────────────────────────────────────────────────────────────────────────────
// Teams
// ─────────────────────────────────────────────────────────────────────────────

class TournamentTeamsTab extends ConsumerWidget {
  const TournamentTeamsTab({super.key, required this.tournament});
  final TournamentEntity tournament;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = tournament;
    final useNames = t.format == TournamentFormat.bracket;
    final count = useNames ? t.teamNames.length : t.teamIds.length;
    if (count == 0) {
      return Center(
          child: Text('No teams yet', style: TextStyle(color: AppTheme.muted)));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: count,
      itemBuilder: (_, i) {
        if (useNames) {
          return ListTile(
            leading: CircleAvatar(child: Text('${i + 1}')),
            title: Text(t.teamNames[i]),
          );
        }
        final team = ref.watch(teamByIdProvider(t.teamIds[i])).valueOrNull;
        if (team == null) {
          return const ListTile(title: Text('…'));
        }
        return _TeamTile(team: team);
      },
    );
  }
}

class _TeamTile extends StatelessWidget {
  const _TeamTile({required this.team});
  final TeamEntity team;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        leading: CircleAvatar(
          child: Text(team.displayShortName,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
        ),
        title: Text(team.name,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text('Captain: ${team.captain.name}'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedAlignment: Alignment.centerLeft,
        children: [
          for (var i = 0; i < team.players.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(
                  '${i + 1}. ${team.players[i].name}${i >= 7 ? ' (sub)' : ''}'),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Stats + profile
// ─────────────────────────────────────────────────────────────────────────────

class TournamentStatsTab extends ConsumerWidget {
  const TournamentStatsTab({super.key, required this.tournament});
  final TournamentEntity tournament;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = tournament;
    final fixtures =
        ref.watch(fixturesProvider(t.id)).valueOrNull ?? const <FixtureEntity>[];
    final done = fixtures.where((f) => f.completed).length;
    final live = fixtures
        .where((f) => !f.completed && (f.matchId != null || f.gameMatchIds.isNotEmpty))
        .length;
    final teams =
        t.format == TournamentFormat.bracket ? t.teamNames.length : t.teamIds.length;
    final fmt = DateFormat('d MMM yyyy');

    Widget stat(String label, int value) => Expanded(
          child: Column(children: [
            Text('$value',
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primary)),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(fontSize: 11, color: AppTheme.muted)),
          ]),
        );

    Widget info(IconData icon, String text) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            Icon(icon, size: 16, color: AppTheme.muted),
            const SizedBox(width: 8),
            Expanded(child: Text(text)),
          ]),
        );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (t.bannerUrl != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(t.bannerUrl!,
                  height: 140,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink()),
            ),
          ),
        _card(
          child: Row(children: [
            stat('Matches', fixtures.length),
            stat('Completed', done),
            stat('Live', live),
            stat('Teams', teams),
          ]),
        ),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                if (t.logoUrl != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: ClipOval(
                      child: Image.network(t.logoUrl!,
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                    ),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 16)),
                      Text('Tournament ID: ${t.shortId}',
                          style:
                              TextStyle(fontSize: 12, color: AppTheme.muted)),
                    ],
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              if ((t.groundName ?? '').isNotEmpty)
                info(Icons.stadium_rounded, t.groundName!),
              if ((t.location ?? '').isNotEmpty)
                info(Icons.location_on_rounded, t.location!),
              if ((t.coordinatorName ?? '').isNotEmpty ||
                  (t.coordinatorPhone ?? '').isNotEmpty)
                info(
                    Icons.person_rounded,
                    [
                      if ((t.coordinatorName ?? '').isNotEmpty) t.coordinatorName!,
                      if ((t.coordinatorPhone ?? '').isNotEmpty)
                        t.coordinatorPhone!,
                    ].join(' · ')),
              if (t.startDate != null || t.endDate != null)
                info(
                    Icons.event_rounded,
                    [
                      if (t.startDate != null) fmt.format(t.startDate!),
                      if (t.endDate != null) fmt.format(t.endDate!),
                    ].join(' → ')),
              info(
                  Icons.sports_baseball_rounded,
                  [
                    if (t.ballType != null) '${_ballLabel(t.ballType!)} ball',
                    t.matchFormat == MatchFormat.murai
                        ? 'Murai × ${t.muraiCount ?? '-'}'
                        : 'Pattam',
                  ].join(' · ')),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Awards + Pattil
// ─────────────────────────────────────────────────────────────────────────────

class TournamentAwardsTab extends ConsumerWidget {
  const TournamentAwardsTab({super.key, required this.tournament});
  final TournamentEntity tournament;

  Future<List<_PlayerChoice>> _players(WidgetRef ref) async {
    final out = <_PlayerChoice>[];
    for (final id in tournament.teamIds) {
      final team = await ref.read(teamByIdProvider(id).future);
      if (team == null) continue;
      for (final p in team.players) {
        if (p.name.trim().isNotEmpty) out.add(_PlayerChoice(p.name, team.name));
      }
    }
    return out;
  }

  Future<void> _pickAward(
      BuildContext context, WidgetRef ref, String key) async {
    final players = await _players(ref);
    if (!context.mounted) return;
    final picked = await showModalBottomSheet<_PlayerChoice?>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PlayerSheet(
          title: kAwardKeys[key]!, players: players, allowClear: true),
    );
    // Dismissing the sheet returns null; "Clear" returns the clear sentinel.
    if (picked == null) return;
    final awards = Map<String, String>.from(tournament.awards);
    if (picked.isClear) {
      awards.remove(key);
    } else {
      awards[key] = '${picked.name} (${picked.team})';
    }
    await ref
        .read(tournamentRepositoryProvider)
        .updateTournament(tournament.copyWith(awards: awards));
    ref.invalidate(tournamentDetailProvider(tournament.id));
  }

  Future<void> _addPattil(BuildContext context, WidgetRef ref) async {
    final players = await _players(ref);
    if (!context.mounted) return;
    final picked = await showModalBottomSheet<_PlayerChoice?>(
      context: context,
      isScrollControlled: true,
      builder: (_) =>
          _PlayerSheet(title: 'Add Pattil', players: players, allowClear: false),
    );
    if (picked == null || picked.isClear) return;
    await ref.read(pattilRepositoryProvider).add(
          tournament.id,
          playerName: picked.name,
          teamName: picked.team,
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = tournament;
    final uid = ref.watch(currentUserProvider)?.uid;
    final isOrganizer = uid != null && uid == t.createdBy;
    final ranking = t.finalRanking ?? const <String>[];
    final pattil = ref.watch(pattilProvider(t.id)).valueOrNull ?? const [];
    final counts = pattilCounts(pattil);

    // Awards worked out from the tournament's matches. Organiser picks win.
    final matches =
        ref.watch(tournamentMatchesProvider(t.id)).valueOrNull ?? const [];
    final users = ref.watch(registeredUsersProvider).valueOrNull ?? const [];
    final auto = computeAutoAwards(
      computePlayerTotals(matches),
      {for (final u in users) u.uid: u.role},
    );

    Widget award(String title, String? value, {VoidCallback? onEdit}) =>
        _card(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title.toUpperCase(),
                      style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.muted)),
                  const SizedBox(height: 4),
                  Text(value ?? 'Not announced yet',
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: value == null ? AppTheme.faint : AppTheme.ink)),
                ],
              ),
            ),
            if (onEdit != null)
              IconButton(
                  onPressed: onEdit, icon: const Icon(Icons.edit_rounded, size: 18)),
          ]),
        );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        award('Tournament Champion', ranking.isNotEmpty ? ranking[0] : null),
        award('Runner-up', ranking.length > 1 ? ranking[1] : null),
        for (final e in kAwardKeys.entries)
          award(
              e.value,
              t.awards[e.key] ??
                  (auto[e.key] == null ? null : '${auto[e.key]}  (auto)'),
              onEdit: isOrganizer ? () => _pickAward(context, ref, e.key) : null),
        const SizedBox(height: 8),
        Row(children: [
          const Expanded(
            child: Text('Pattil Players',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ),
          if (isOrganizer)
            TextButton.icon(
              onPressed: () => _addPattil(context, ref),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Pattil'),
            ),
        ]),
        Text('Players who hit the Pattil spot in this tournament',
            style: TextStyle(fontSize: 12, color: AppTheme.muted)),
        const SizedBox(height: 10),
        if (pattil.isEmpty)
          _card(
              child: Text('No Pattil recorded yet',
                  style: TextStyle(color: AppTheme.muted)))
        else ...[
          for (final c in counts)
            _card(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(children: [
                Expanded(
                    child: Text(c.key,
                        style: const TextStyle(fontWeight: FontWeight.w700))),
                Text('${c.value} Pattil${c.value == 1 ? '' : 's'}'),
              ]),
            ),
          if (isOrganizer) ...[
            const SizedBox(height: 4),
            for (final e in pattil)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text('${e.playerName} · ${e.teamName}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  onPressed: () => ref
                      .read(pattilRepositoryProvider)
                      .remove(t.id, e.id),
                ),
              ),
          ],
        ],
      ],
    );
  }
}

class _PlayerChoice {
  const _PlayerChoice(this.name, this.team) : isClear = false;
  const _PlayerChoice.clear()
      : name = '',
        team = '',
        isClear = true;
  final String name;
  final String team;
  final bool isClear;
}

class _PlayerSheet extends StatefulWidget {
  const _PlayerSheet(
      {required this.title, required this.players, required this.allowClear});
  final String title;
  final List<_PlayerChoice> players;
  final bool allowClear;

  @override
  State<_PlayerSheet> createState() => _PlayerSheetState();
}

class _PlayerSheetState extends State<_PlayerSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final list = widget.players
        .where((p) => p.name.toLowerCase().contains(_q.toLowerCase()))
        .toList();
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.7,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(children: [
                Expanded(
                  child: Text(widget.title,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w800)),
                ),
                if (widget.allowClear)
                  TextButton(
                    onPressed: () =>
                        Navigator.pop(context, const _PlayerChoice.clear()),
                    child: const Text('Clear'),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                onChanged: (v) => setState(() => _q = v),
                decoration: const InputDecoration(
                    hintText: 'Search players',
                    prefixIcon: Icon(Icons.search_rounded)),
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? Center(
                      child: Text('No players found',
                          style: TextStyle(color: AppTheme.muted)))
                  : ListView.builder(
                      itemCount: list.length,
                      itemBuilder: (_, i) => ListTile(
                        title: Text(list[i].name),
                        subtitle: Text(list[i].team),
                        onTap: () => Navigator.pop(context, list[i]),
                      ),
                    ),
            ),
          ]),
        ),
      ),
    );
  }
}
