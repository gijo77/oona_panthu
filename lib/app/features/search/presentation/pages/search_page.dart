import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../auth/auth.dart';
import '../../../team/domain/entities/team_entity.dart';
import '../../../team/infra/providers/team_providers.dart';
import '../../../tournament/domain/entities/tournament_entity.dart';
import '../../../tournament/infra/providers/tournament_providers.dart';
import '../../../user_profile/domain/entities/user_profile_entity.dart';
import '../../../follow/domain/follow_entity.dart';
import '../../../follow/presentation/follow_button.dart';

/// Global search across players, teams and tournaments.
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _ctrl = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  bool _hit(String? v) => v != null && v.toLowerCase().contains(_q);

  void _showTeam(TeamEntity t, String? uid) {
    if (t.createdBy == uid) {
      context.push('/team/${t.id}/edit');
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.name,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('Captain: ${t.captain.name}',
                  style: TextStyle(color: AppTheme.muted)),
              const SizedBox(height: 12),
              for (var i = 0; i < t.players.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                      '${i + 1}. ${t.players[i].name}${i >= 7 ? ' (sub)' : ''}'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(currentUserProvider)?.uid;
    final players = ref.watch(registeredUsersProvider).valueOrNull ??
        const <UserProfileEntity>[];
    final teams =
        ref.watch(allTeamsProvider).valueOrNull ?? const <TeamEntity>[];
    final tournaments = ref.watch(tournamentsProvider(null)).valueOrNull ??
        const <TournamentEntity>[];

    final q = _q.isNotEmpty;
    final pHits = !q
        ? const <UserProfileEntity>[]
        : players
            .where((p) => _hit(p.playerName) || _hit(p.location))
            .take(20)
            .toList();
    final tHits = !q
        ? const <TeamEntity>[]
        : teams
            .where((t) => _hit(t.name) || _hit(t.shortName))
            .take(20)
            .toList();
    final trHits = !q
        ? const <TournamentEntity>[]
        : tournaments.where((t) => _hit(t.name)).take(20).toList();
    final empty = q && pHits.isEmpty && tHits.isEmpty && trHits.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _ctrl,
          autofocus: true,
          onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
          decoration: const InputDecoration(
            hintText: 'Search players, teams, tournaments',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            fillColor: Colors.transparent,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!q)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Center(
                child: Text('Type to search',
                    style: TextStyle(color: AppTheme.muted)),
              ),
            ),
          if (empty)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Center(
                child: Text('No results for "$_q"',
                    style: TextStyle(color: AppTheme.muted)),
              ),
            ),
          if (pHits.isNotEmpty) ...[
            const _Header('Players'),
            for (final p in pHits)
              ListTile(
                leading: CircleAvatar(
                  backgroundImage:
                      p.avatarUrl != null ? NetworkImage(p.avatarUrl!) : null,
                  child: p.avatarUrl == null
                      ? Text(p.playerName.isEmpty
                          ? '?'
                          : p.playerName[0].toUpperCase())
                      : null,
                ),
                title: Text(p.playerName),
                subtitle: p.location.isEmpty ? null : Text(p.location),
                trailing: FollowButton(
                    targetId: p.uid,
                    targetName: p.playerName,
                    type: FollowType.player),
                onTap: () => context.push('/player/${p.uid}'),
              ),
          ],
          if (tHits.isNotEmpty) ...[
            const _Header('Teams'),
            for (final t in tHits)
              ListTile(
                leading: CircleAvatar(child: Text(t.displayShortName)),
                title: Text(t.name),
                subtitle: Text('Captain: ${t.captain.name}'),
                onTap: () => _showTeam(t, uid),
              ),
          ],
          if (trHits.isNotEmpty) ...[
            const _Header('Tournaments'),
            for (final t in trHits)
              ListTile(
                leading: const CircleAvatar(
                    child: Icon(Icons.emoji_events_rounded)),
                title: Text(t.name),
                trailing: FollowButton(
                    targetId: t.id,
                    targetName: t.name,
                    type: FollowType.tournament),
                onTap: () => context.push('/tournament/${t.id}'),
              ),
          ],
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Text(text.toUpperCase(),
            style: TextStyle(
                fontSize: 11,
                letterSpacing: 1,
                fontWeight: FontWeight.w700,
                color: AppTheme.muted)),
      );
}
