import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ads/ad_banner.dart';
import '../../../../core/ads/reward_ui.dart';
import '../../../../core/ads/rewards.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../auth/infra/providers/auth_providers.dart';
import '../../domain/entities/tournament_entity.dart';
import '../../infra/providers/tournament_providers.dart';
import '../../../../core/widgets/broadcast_header.dart';

class TournamentsPage extends ConsumerStatefulWidget {
  const TournamentsPage({super.key});

  @override
  ConsumerState<TournamentsPage> createState() => _TournamentsPageState();
}

class _TournamentsPageState extends ConsumerState<TournamentsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  /// Two creation paths: a full registered-team tournament, or a quick
  /// bracket schedule (free-text / linked names + per-match date & time).
  Future<void> _showCreateSheet(BuildContext context) async {
    // Beyond the free limit, creating a tournament needs a watched rewarded ad.
    final uid = ref.read(currentUserProvider)?.uid;
    final unlocked =
        ref.read(rewardsProvider).contains(RewardKind.extraTournaments);
    if (uid != null && !unlocked) {
      try {
        final all = await ref
            .read(tournamentRepositoryProvider)
            .watchTournaments()
            .first;
        final mine = all.where((t) => t.createdBy == uid).length;
        if (mine >= freeTournamentLimit) {
          if (!context.mounted) return;
          final l = AppLocalizations.of(context)!;
          final watch = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text(l.tournamentLimitTitle),
              content: Text(l.tournamentLimitBody(freeTournamentLimit)),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(l.cancel),
                ),
                FilledButton.icon(
                  onPressed: () => Navigator.pop(ctx, true),
                  icon: const Icon(Icons.play_circle_outline),
                  label: Text(l.watchAdUnlock),
                ),
              ],
            ),
          );
          if (watch != true || !context.mounted) return;
          final ok =
              await unlockWithAd(context, ref, RewardKind.extraTournaments);
          if (!ok) return;
        }
      } catch (_) {
        // If the count can't be read, never block creation.
      }
    }
    if (!context.mounted) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceAlt,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              _CreateOptionTile(
                icon: Icons.emoji_events_rounded,
                title: 'New Tournament',
                subtitle:
                    'Knockout or round-robin with your registered teams',
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  context.push('/create-tournament');
                },
              ),
              const SizedBox(height: 10),
              _CreateOptionTile(
                icon: Icons.account_tree_rounded,
                title: 'New Bracket',
                subtitle:
                    'Generate a bracket by team count, edit names & schedule each match',
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  context.push('/create-bracket');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ────────────────────────────────────────────
            BroadcastHeader(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => context.pop(),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.arrow_back_rounded,
                              color: Colors.white, size: 20),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l.tournaments,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TabBar(
                    controller: _tabCtrl,
                    indicatorColor: Colors.white,
                    indicatorWeight: 3,
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white70,
                    labelStyle: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13),
                    tabs: [
                      Tab(text: l.openTournaments),
                      Tab(text: l.activeTournaments),
                      Tab(text: l.completedTournaments),
                    ],
                  ),
                ],
              ),
            ),

            // ── Tabs ──────────────────────────────────────────────
            Expanded(
              child: TabBarView(
                controller: _tabCtrl,
                children: [
                  _TournamentList(status: TournamentStatus.open),
                  _TournamentList(status: TournamentStatus.active),
                  _TournamentList(status: TournamentStatus.completed),
                ],
              ),
            ),
            const AdBanner(),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateSheet(context),
        backgroundColor: AppTheme.primary,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: Text(
          AppLocalizations.of(context)!.createTournament,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _TournamentList extends ConsumerWidget {
  const _TournamentList({required this.status});
  final TournamentStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(tournamentsProvider(status));

    return async.when(
      loading: () => Center(
          child: CircularProgressIndicator(color: AppTheme.primary)),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (list) {
        if (list.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.emoji_events_outlined,
                    size: 64,
                    color: AppTheme.primary.withValues(alpha: 0.3)),
                const SizedBox(height: 12),
                Text(
                  'No ${status.name} tournaments',
                  style: TextStyle(
                      color: AppTheme.muted, fontSize: 15),
                ),
              ],
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, i) =>
              _TournamentCard(tournament: list[i]),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _TournamentCard extends StatelessWidget {
  const _TournamentCard({required this.tournament});
  final TournamentEntity tournament;

  Color get _statusColor => switch (tournament.status) {
        TournamentStatus.open => const Color(0xFF4CAF50),
        TournamentStatus.active => const Color(0xFF2196F3),
        TournamentStatus.completed => AppTheme.muted,
      };

  String get _statusLabel => switch (tournament.status) {
        TournamentStatus.open => 'Open',
        TournamentStatus.active => 'Active',
        TournamentStatus.completed => 'Completed',
      };

  String get _formatLabel => switch (tournament.format) {
        TournamentFormat.knockout => 'Knockout',
        TournamentFormat.roundRobin => 'League',
        TournamentFormat.leagueKnockout => 'League + Knockout',
        TournamentFormat.bracket => 'Bracket',
      };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;

    return GestureDetector(
      onTap: () => context.push('/tournament/${tournament.id}'),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    tournament.name,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.ink,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _InfoPill(
                  icon: Icons.sports_cricket_rounded,
                  label: _formatLabel,
                ),
                const SizedBox(width: 8),
                _InfoPill(
                  icon: Icons.group_rounded,
                  label: l.teamsCount(
                    tournament.format == TournamentFormat.bracket
                        ? tournament.teamNames.length
                        : tournament.teamIds.length,
                  ),
                ),
                if (tournament.startDate != null) ...[
                  const SizedBox(width: 8),
                  _InfoPill(
                    icon: Icons.calendar_today_rounded,
                    label:
                        '${tournament.startDate!.day}/${tournament.startDate!.month}/${tournament.startDate!.year}',
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateOptionTile extends StatelessWidget {
  const _CreateOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.fill,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.surfaceAlt),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppTheme.primary, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                        fontSize: 12, color: AppTheme.muted),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: AppTheme.muted),
          ],
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.bgLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppTheme.primary),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.muted),
          ),
        ],
      ),
    );
  }
}
