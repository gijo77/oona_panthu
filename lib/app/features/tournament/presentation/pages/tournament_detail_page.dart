import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../domain/entities/fixture_entity.dart';
import '../../domain/entities/tournament_entity.dart';
import '../../infra/providers/tournament_providers.dart';

class TournamentDetailPage extends ConsumerWidget {
  const TournamentDetailPage({super.key, required this.tournamentId});
  final String tournamentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tournamentAsync = ref.watch(tournamentDetailProvider(tournamentId));

    return tournamentAsync.when(
      loading: () => const Scaffold(
        backgroundColor: Color(0xFFF0F7F0),
        body: Center(
            child: CircularProgressIndicator(color: AppTheme.primary)),
      ),
      error: (e, _) => Scaffold(
        body: Center(child: Text('Error: $e')),
      ),
      data: (tournament) {
        if (tournament == null) {
          return Scaffold(
            body: Center(
                child: Text(AppLocalizations.of(context)!.matchNotFound)),
          );
        }
        return _TournamentDetailBody(tournament: tournament);
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _TournamentDetailBody extends ConsumerStatefulWidget {
  const _TournamentDetailBody({required this.tournament});
  final TournamentEntity tournament;

  @override
  ConsumerState<_TournamentDetailBody> createState() =>
      _TournamentDetailBodyState();
}

class _TournamentDetailBodyState
    extends ConsumerState<_TournamentDetailBody>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  bool _starting = false;

  bool get _isRoundRobin =>
      widget.tournament.format == TournamentFormat.roundRobin;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: _isRoundRobin ? 2 : 1, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _startTournament() async {
    setState(() => _starting = true);
    try {
      await ref
          .read(tournamentRepositoryProvider)
          .startTournament(widget.tournament.id);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final t = widget.tournament;
    final isOpen = t.status == TournamentStatus.open;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F0),
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ──────────────────────────────────────────
            Container(
              decoration:
                  const BoxDecoration(gradient: AppTheme.headerGradient),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${t.format == TournamentFormat.knockout ? l.knockout : l.roundRobin}  •  ${l.teamsCount(t.teamIds.length)}',
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      if (isOpen)
                        GestureDetector(
                          onTap: _starting ? null : _startTournament,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 9),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: _starting
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white),
                                  )
                                : Text(
                                    l.startTournament,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_isRoundRobin)
                    TabBar(
                      controller: _tabCtrl,
                      indicatorColor: Colors.white,
                      indicatorWeight: 3,
                      labelColor: Colors.white,
                      unselectedLabelColor: Colors.white70,
                      labelStyle: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 13),
                      tabs: [
                        const Tab(text: 'Fixtures'),
                        Tab(text: l.standings),
                      ],
                    )
                  else
                    const SizedBox(height: 8),
                ],
              ),
            ),

            // ── Content ──────────────────────────────────────────
            Expanded(
              child: _isRoundRobin
                  ? TabBarView(
                      controller: _tabCtrl,
                      children: [
                        _FixturesTab(tournamentId: t.id, tournament: t),
                        _StandingsTab(tournamentId: t.id),
                      ],
                    )
                  : _FixturesTab(tournamentId: t.id, tournament: t),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Fixtures tab
// ─────────────────────────────────────────────────────────────────────────────

class _FixturesTab extends ConsumerWidget {
  const _FixturesTab(
      {required this.tournamentId, required this.tournament});
  final String tournamentId;
  final TournamentEntity tournament;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fixturesAsync = ref.watch(fixturesProvider(tournamentId));

    return fixturesAsync.when(
      loading: () => const Center(
          child: CircularProgressIndicator(color: AppTheme.primary)),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (fixtures) {
        if (fixtures.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.sports_cricket_rounded,
                    size: 64,
                    color: AppTheme.primary.withValues(alpha: 0.3)),
                const SizedBox(height: 12),
                const Text(
                  'No fixtures yet.\nStart the tournament to generate fixtures.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Color(0xFF6B7B6B), fontSize: 14),
                ),
              ],
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: fixtures.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) => _FixtureCard(
            fixture: fixtures[i],
            tournament: tournament,
          ),
        );
      },
    );
  }
}

class _FixtureCard extends StatelessWidget {
  const _FixtureCard(
      {required this.fixture, required this.tournament});
  final FixtureEntity fixture;
  final TournamentEntity tournament;

  @override
  Widget build(BuildContext context) {
    final completed = fixture.completed;
    final hasMatch = fixture.matchId != null && fixture.matchId!.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  fixture.teamAName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: fixture.winnerTeamName == fixture.teamAName
                        ? AppTheme.primary
                        : const Color(0xFF1A2E1A),
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: completed
                      ? const Color(0xFFF0F7F0)
                      : const Color(0xFFFFF8E1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: completed
                    ? Text(
                        '${fixture.teamAScore ?? 0}  –  ${fixture.teamBScore ?? 0}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: Color(0xFF1A2E1A),
                        ),
                      )
                    : const Text(
                        'vs',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: Color(0xFF9EAD9E),
                        ),
                      ),
              ),
              Expanded(
                child: Text(
                  fixture.teamBName,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: fixture.winnerTeamName == fixture.teamBName
                        ? AppTheme.primary
                        : const Color(0xFF1A2E1A),
                  ),
                ),
              ),
            ],
          ),
          if (!completed) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: hasMatch
                  ? OutlinedButton.icon(
                      onPressed: () => context
                          .push('/match/${fixture.matchId}/live'),
                      icon: const Icon(Icons.play_circle_outline,
                          size: 16),
                      label: const Text('Continue Match'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primary,
                        side: const BorderSide(color: AppTheme.primary),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    )
                  : ElevatedButton.icon(
                      onPressed: () => context.push(
                        '/create-match?teamA=${Uri.encodeComponent(fixture.teamAName)}'
                        '&teamB=${Uri.encodeComponent(fixture.teamBName)}'
                        '&tournamentId=${fixture.tournamentId}'
                        '&fixtureId=${fixture.id}',
                      ),
                      icon: const Icon(Icons.sports_cricket_rounded,
                          size: 16, color: Colors.white),
                      label: const Text(
                        'Start Match',
                        style: TextStyle(color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        elevation: 0,
                      ),
                    ),
            ),
          ],
          if (completed && fixture.winnerTeamName != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.emoji_events_rounded,
                      size: 14, color: Color(0xFFFFB300)),
                  const SizedBox(width: 4),
                  Text(
                    'Winner: ${fixture.winnerTeamName}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF6B7B6B),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Standings tab (P2-27)
// ─────────────────────────────────────────────────────────────────────────────

class _StandingsTab extends ConsumerWidget {
  const _StandingsTab({required this.tournamentId});
  final String tournamentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final async = ref.watch(standingsProvider(tournamentId));

    return async.when(
      loading: () => const Center(
          child: CircularProgressIndicator(color: AppTheme.primary)),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (rows) {
        if (rows.isEmpty) {
          return const Center(
            child: Text(
              'No standings yet.\nComplete some fixtures first.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF6B7B6B), fontSize: 14),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Table header
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 28),
                  const Expanded(
                    flex: 3,
                    child: Text('Team',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12)),
                  ),
                  _HeaderCell(l.played),
                  _HeaderCell('W'),
                  _HeaderCell('L'),
                  _HeaderCell(l.points),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ...rows.asMap().entries.map((e) {
              final rank = e.key + 1;
              final row = e.value;
              final isTop = rank == 1;
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color:
                      isTop ? AppTheme.primary.withValues(alpha: 0.08) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: isTop
                      ? Border.all(
                          color: AppTheme.primary.withValues(alpha: 0.3))
                      : null,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 6,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 28,
                      child: Text(
                        '#$rank',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isTop
                              ? AppTheme.primary
                              : const Color(0xFF9EAD9E),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        row.teamName,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: isTop
                              ? AppTheme.primary
                              : const Color(0xFF1A2E1A),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    _DataCell('${row.played}'),
                    _DataCell('${row.won}'),
                    _DataCell('${row.lost}'),
                    _DataCell(
                      '${row.points}',
                      bold: true,
                      color: isTop ? AppTheme.primary : null,
                    ),
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

class _HeaderCell extends StatelessWidget {
  const _HeaderCell(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
            color: Colors.white70,
            fontWeight: FontWeight.w700,
            fontSize: 11),
      ),
    );
  }
}

class _DataCell extends StatelessWidget {
  const _DataCell(this.text, {this.bold = false, this.color});
  final String text;
  final bool bold;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 13,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
          color: color ?? const Color(0xFF4A6A4A),
        ),
      ),
    );
  }
}
