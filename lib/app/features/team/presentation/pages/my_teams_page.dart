import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ads/reward_ui.dart';
import '../../../../core/ads/rewards.dart';
import '../../../../core/result/result.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../auth/infra/providers/auth_providers.dart';
import '../../domain/entities/team_entity.dart';
import '../../infra/providers/team_providers.dart';
import '../../../../core/widgets/broadcast_header.dart';

class MyTeamsPage extends ConsumerWidget {
  const MyTeamsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final user = ref.watch(currentUserProvider);

    if (user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final teamsAsync = ref.watch(myTeamsProvider(user.uid));

    // Creating a team beyond the free limit needs a watched rewarded ad
    // (unlocks more teams for 24 hours).
    Future<void> openCreate() async {
      final count = teamsAsync.valueOrNull?.length ?? 0;
      final unlocked =
          ref.read(rewardsProvider).contains(RewardKind.extraTeams);
      if (count >= freeTeamLimit && !unlocked) {
        final watch = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(l.teamLimitTitle),
            content: Text(l.teamLimitBody(freeTeamLimit)),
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
        final ok = await unlockWithAd(context, ref, RewardKind.extraTeams);
        if (!ok || !context.mounted) return;
      }
      if (context.mounted) context.push('/create-team');
    }

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ─────────────────────────────────────────────
            BroadcastHeader(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 44),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.arrow_back,
                          color: Colors.white, size: 20),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.myTeams,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            )),
                        Text(l.myTeamsSubtitle,
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.72),
                                fontSize: 13)),
                      ],
                    ),
                  ),
                  // FAB in header
                  GestureDetector(
                    onTap: openCreate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.add_rounded,
                              color: Colors.white, size: 18),
                          SizedBox(width: 4),
                          Text('New',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              )),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── List ───────────────────────────────────────────────
            Expanded(
              child: teamsAsync.when(
                loading: () => AppShimmer(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: 4,
                    itemBuilder: (_, __) => const _TeamCardSkeleton(),
                  ),
                ),
                error: (e, _) => Center(child: Text('Error: $e')),
                data: (teams) {
                  if (teams.isEmpty) {
                    return _EmptyState(
                      onCreateTap: openCreate,
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: teams.length,
                    itemBuilder: (_, i) => _TeamCard(
                      team: teams[i],
                      index: i,
                      onDelete: () =>
                          _confirmDelete(context, ref, teams[i], l),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    TeamEntity team,
    AppLocalizations l,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(l.deleteTeam),
        content: Text('${l.confirmDelete}\n"${team.name}"'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      final result =
          await ref.read(teamRepositoryProvider).deleteTeam(team.id);
      if (result is Failure && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text((result).message),
              backgroundColor: Colors.red),
        );
      }
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Team Card (P2-06: stats, P2-07: inline rename/captain)
// ─────────────────────────────────────────────────────────────────────────────

class _TeamCard extends ConsumerStatefulWidget {
  const _TeamCard({
    required this.team,
    required this.index,
    required this.onDelete,
  });
  final TeamEntity team;
  final int index;
  final VoidCallback onDelete;

  @override
  ConsumerState<_TeamCard> createState() => _TeamCardState();
}

class _TeamCardState extends ConsumerState<_TeamCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  // P2-07: inline edit state
  bool _inlineEditing = false;
  late TextEditingController _renameCtrl;
  late int _newCaptainIndex;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 380));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    Future.delayed(
        Duration(milliseconds: widget.index * 55),
        () {
          if (mounted) _ctrl.forward();
        });

    _renameCtrl = TextEditingController(text: widget.team.name);
    _newCaptainIndex = widget.team.captainIndex;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _renameCtrl.dispose();
    super.dispose();
  }

  void _enterEdit() {
    _renameCtrl.text = widget.team.name;
    _newCaptainIndex = widget.team.captainIndex;
    setState(() => _inlineEditing = true);
  }

  void _cancelEdit() => setState(() => _inlineEditing = false);

  Future<void> _saveInline() async {
    final name = _renameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() => _saving = true);
    final updated = widget.team.copyWith(
      name: name,
      captainIndex: _newCaptainIndex,
    );
    final result = await ref.read(teamRepositoryProvider).updateTeam(updated);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _inlineEditing = false;
    });
    if (result is Failure && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text((result).message),
            backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _showH2HPicker(BuildContext context, WidgetRef ref) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final teams = ref.read(myTeamsProvider(user.uid)).valueOrNull ?? [];
    final otherTeams = teams.where((t) => t.id != widget.team.id).toList();
    if (otherTeams.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No other teams to compare with')),
        );
      }
      return;
    }
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Pick opponent',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            ...otherTeams.map((t) => ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.primary.withValues(alpha: 0.12),
                    child: Text(t.name[0].toUpperCase(),
                        style: TextStyle(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w800)),
                  ),
                  title: Text(t.name),
                  onTap: () => Navigator.pop(context, t.name),
                )),
          ],
        ),
      ),
    );
    if (picked != null && context.mounted) {
      context.push('/team-h2h?a=${Uri.encodeComponent(widget.team.name)}&b=${Uri.encodeComponent(picked)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.team;
    final captain = t.captain;
    final l = AppLocalizations.of(context)!;
    final statsAsync = ref.watch(teamStatsProvider(t.name));

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Card header ───────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
                child: Row(
                  children: [
                    // Team avatar
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [AppTheme.primary, AppTheme.primaryMid],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          t.name.isNotEmpty
                              ? t.name.substring(0, 1).toUpperCase()
                              : '?',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // P2-07: team name field or text
                          _inlineEditing
                              ? TextField(
                                  controller: _renameCtrl,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.ink,
                                  ),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 6),
                                    filled: true,
                                    fillColor: AppTheme.bgLight,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                  autofocus: true,
                                )
                              : Row(
                                  children: [
                                    Text(
                                      t.name,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.ink,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    // P2-07: small pencil icon to enter edit mode
                                    GestureDetector(
                                      onTap: _enterEdit,
                                      child: Icon(
                                        Icons.edit_rounded,
                                        size: 14,
                                        color: AppTheme.muted,
                                      ),
                                    ),
                                  ],
                                ),
                          Row(
                            children: [
                              const Text('⭐ ',
                                  style: TextStyle(fontSize: 11)),
                              Text(
                                captain.name,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Edit (pencil) button + Delete button
                    if (!_inlineEditing) ...[
                      GestureDetector(
                        onTap: () =>
                            context.push('/team/${t.id}/edit'),
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          margin: const EdgeInsets.only(right: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.primary
                                .withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.edit_rounded,
                            size: 16,
                            color: AppTheme.primary,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: widget.onDelete,
                        child: Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(Icons.delete_outline_rounded,
                              size: 18, color: Colors.red.shade300),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              Divider(height: 1, color: AppTheme.fill),

              // ── Players grid ──────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                child: _inlineEditing
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.tapToSetCaptain,
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 7,
                            runSpacing: 7,
                            children: t.players.asMap().entries.map((e) {
                              final isCap = e.key == _newCaptainIndex;
                              return GestureDetector(
                                onTap: () => setState(
                                    () => _newCaptainIndex = e.key),
                                child: _PlayerChip(
                                  name: e.value.name,
                                  isCaptain: isCap,
                                  fromRegistry: e.value.uid != null,
                                  highlighted: isCap,
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      )
                    : Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: t.players.asMap().entries.map((e) {
                          final isCap = e.key == t.captainIndex;
                          final uid = e.value.uid;
                          Widget chip = _PlayerChip(
                            name: e.value.name,
                            isCaptain: isCap,
                            fromRegistry: uid != null,
                          );
                          if (uid != null) {
                            chip = GestureDetector(
                              onTap: () =>
                                  context.push('/player/$uid'),
                              child: chip,
                            );
                          }
                          return chip;
                        }).toList(),
                      ),
              ),

              // P2-07: Inline save/cancel row
              if (_inlineEditing)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: _saving ? null : _cancelEdit,
                        child: Text(l.cancel,
                            style: TextStyle(
                                color: AppTheme.muted)),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          minimumSize: Size.zero,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          textStyle: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                        onPressed: _saving ? null : _saveInline,
                        child: _saving
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : Text(l.saveTeam),
                      ),
                    ],
                  ),
                )
              else
                const SizedBox(height: 10),

              // ── H2H button ───────────────────────────────
              if (!_inlineEditing)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
                  child: GestureDetector(
                    onTap: () => _showH2HPicker(context, ref),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppTheme.bgLight,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: AppTheme.primary.withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.compare_arrows_rounded,
                              size: 14, color: AppTheme.primary),
                          const SizedBox(width: 6),
                          Text(
                            AppLocalizations.of(context)!.headToHead,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // ── P2-06: Team stats section ─────────────────
              Divider(height: 1, color: AppTheme.fill),
              statsAsync.when(
                loading: () => Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                  child: AppShimmer(
                    child: Row(
                      children: List.generate(
                        4,
                        (_) => Expanded(
                          child: Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 4),
                            child: ShimmerBox(
                                width: null, height: 38, radius: 8),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                error: (_, __) => const SizedBox(height: 12),
                data: (stats) => Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                  child: Row(
                    children: [
                      _MiniStatBox(
                          label: 'M', value: '${stats.matchesPlayed}'),
                      _MiniStatBox(
                          label: 'W', value: '${stats.matchesWon}'),
                      _MiniStatBox(
                          label: 'L', value: '${stats.matchesLost}'),
                      _MiniStatBox(
                        label: 'Win%',
                        value:
                            '${stats.winRate.toStringAsFixed(0)}%',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Mini stat box (P2-06)
// ─────────────────────────────────────────────────────────────────────────────

class _MiniStatBox extends StatelessWidget {
  const _MiniStatBox({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.primary.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppTheme.primary,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                color: AppTheme.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Player chip on team card
// ─────────────────────────────────────────────────────────────────────────────

class _PlayerChip extends StatelessWidget {
  const _PlayerChip({
    required this.name,
    required this.isCaptain,
    required this.fromRegistry,
    this.highlighted = false,
  });
  final String name;
  final bool isCaptain;
  final bool fromRegistry;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: isCaptain
            ? AppTheme.goldTint
            : fromRegistry
                ? AppTheme.primary.withValues(alpha: 0.07)
                : AppTheme.bgLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: highlighted
              ? AppTheme.primary
              : isCaptain
                  ? const Color(0xFFF59E0B).withValues(alpha: 0.5)
                  : fromRegistry
                      ? AppTheme.primary.withValues(alpha: 0.2)
                      : AppTheme.surfaceAlt,
          width: highlighted ? 2.0 : 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isCaptain)
            const Text('⭐ ', style: TextStyle(fontSize: 10))
          else if (fromRegistry)
            Padding(
              padding: EdgeInsets.only(right: 4),
              child: Icon(Icons.verified_user_rounded,
                  size: 10, color: AppTheme.primary),
            ),
          Text(
            name,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isCaptain
                  ? const Color(0xFFB7791F)
                  : fromRegistry
                      ? AppTheme.primary
                      : AppTheme.muted,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Skeleton
// ─────────────────────────────────────────────────────────────────────────────

class _TeamCardSkeleton extends StatelessWidget {
  const _TeamCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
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
              ShimmerBox(width: 44, height: 44, radius: 22),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerLine(width: 120, height: 14),
                  const SizedBox(height: 6),
                  ShimmerLine(width: 80, height: 11),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: List.generate(
                7,
                (_) => ShimmerBox(
                    width: 64, height: 24, radius: 20)),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Empty state
// ─────────────────────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onCreateTap});
  final VoidCallback onCreateTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.07),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.groups_rounded,
                size: 52, color: AppTheme.primary),
          ),
          const SizedBox(height: 16),
          Text(
            l.noTeamsYet,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l.createFirstTeam,
            style:
                TextStyle(fontSize: 13, color: AppTheme.muted),
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: onCreateTap,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 24, vertical: 13),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.primary, AppTheme.primaryMid],
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primary.withValues(alpha: 0.30),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.group_add_rounded,
                      color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    l.createTeam,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
