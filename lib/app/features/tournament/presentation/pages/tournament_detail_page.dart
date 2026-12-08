import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../../core/result/result.dart';
import '../../../auth/auth.dart';
import '../../../match/domain/entities/match_status.dart';
import '../../../match/domain/entities/player.dart';
import '../../../match/domain/entities/team.dart';
import '../../../match/infra/providers/match_providers.dart';
import '../../../team/infra/providers/team_providers.dart';
import '../../domain/bracket/bracket_plan.dart';
import '../../domain/entities/fixture_entity.dart';
import '../../domain/entities/tournament_entity.dart';
import '../../infra/providers/tournament_providers.dart';
import '../widgets/team_picker_sheet.dart';
import '../../../../core/widgets/broadcast_header.dart';
import '../../../../core/share/whatsapp_share.dart';
import '../../../follow/domain/follow_entity.dart';
import '../../../follow/presentation/follow_button.dart';
import '../widgets/tournament_extra_tabs.dart';

/// Team count that drives [BracketPlan]: bracket schedules seed from free-text
/// [TournamentEntity.teamNames]; knockout/round-robin use registered [teamIds].
int _planTeamCount(TournamentEntity t) => t.format == TournamentFormat.bracket
    ? t.teamNames.length
    : t.teamIds.length;

/// "2–1 · Best of 3" series tally, or null when the tournament isn't best-of.
String? _seriesLabel(TournamentEntity t, FixtureEntity f) {
  if (!t.seriesEnabled || t.seriesLength <= 1) return null;
  return '${f.gamesWonA}–${f.gamesWonB} · Best of ${t.seriesLength}';
}

/// 1-indexed number of the next game to play in a fixture's series.
int _nextGameNumber(FixtureEntity f) => f.gameMatchIds.length + 1;

/// Whether [fixture]'s round may be played yet: every match in every earlier
/// round must be completed first (round-by-round progression). Round 1 is
/// always open; the 3rd-place playoff is gated by its own readiness, not this.
bool _roundUnlocked(List<FixtureEntity> all, FixtureEntity fixture) {
  if (fixture.round <= 1) return true;
  for (final other in all) {
    if (other.isThirdPlace) continue;
    if (other.round < fixture.round && !other.completed) return false;
  }
  return true;
}

/// Awards a walkover: the picked team wins the whole fixture immediately
/// (used when the other team doesn't turn up). Cascades like a normal result.
///
/// Caller must keep [ref] alive for the duration (don't pop the host sheet
/// before awaiting this).
Future<void> _awardWalkover(
  BuildContext context,
  WidgetRef ref,
  TournamentEntity tournament,
  FixtureEntity fixture,
) async {
  if (!fixture.isReady) return;
  final winner = await showDialog<String>(
    context: context,
    builder: (ctx) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.flag_rounded, color: AppTheme.primary, size: 20),
                SizedBox(width: 8),
                Text(
                  'Walkover',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.ink),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'The other team forfeits. Who advances?',
              style: TextStyle(fontSize: 13, color: AppTheme.muted),
            ),
            const SizedBox(height: 16),
            _WalkoverChoice(
              name: fixture.teamAName,
              onTap: () => Navigator.pop(ctx, fixture.teamAName),
            ),
            const SizedBox(height: 10),
            _WalkoverChoice(
              name: fixture.teamBName,
              onTap: () => Navigator.pop(ctx, fixture.teamBName),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  if (winner == null) return;
  await ref.read(tournamentRepositoryProvider).updateFixture(
        fixture.copyWith(
          completed: true,
          winnerTeamName: winner,
          notes: 'Walkover',
        ),
      );
}

/// A team choice button in the walkover dialog.
class _WalkoverChoice extends StatelessWidget {
  const _WalkoverChoice({required this.name, required this.onTap});
  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.bgLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.surfaceAlt),
        ),
        child: Row(
          children: [
            Icon(Icons.emoji_events_rounded,
                size: 18, color: AppTheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                name,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
          ],
        ),
      ),
    );
  }
}

/// Compact "12/6 • 3:00 PM • Court 1" schedule label from a fixture, or null.
String? _scheduleLabel(FixtureEntity f) {
  final parts = <String>[];
  final at = f.scheduledAt;
  if (at != null) {
    parts.add('${at.day}/${at.month}');
    final h = at.hour % 12 == 0 ? 12 : at.hour % 12;
    final m = at.minute.toString().padLeft(2, '0');
    final ap = at.hour < 12 ? 'AM' : 'PM';
    parts.add('$h:$m $ap');
  }
  if (f.venue != null && f.venue!.isNotEmpty) parts.add(f.venue!);
  return parts.isEmpty ? null : parts.join(' • ');
}

/// Resolves a team name to its (players, teamId) for match creation.
///
/// Uses [fixtureTeamId] when available. If null (old fixture without stored
/// ID), scans [tournament.teamIds] and finds the team whose name matches
/// [teamName]. Returns empty players + null ID if no team can be found.
Future<(List<Player>, String?)> _resolveTeamForMatch(
  WidgetRef ref,
  TournamentEntity tournament,
  String teamName,
  String? fixtureTeamId,
) async {
  String? resolvedId = fixtureTeamId;

  if (resolvedId == null) {
    for (final id in tournament.teamIds) {
      final result = await ref.read(teamRepositoryProvider).getTeamById(id);
      if (result case Success(:final data) when data?.name == teamName) {
        resolvedId = id;
        break;
      }
    }
  }

  if (resolvedId == null) return (<Player>[], null);

  final result = await ref.read(teamRepositoryProvider).getTeamById(resolvedId);
  final players = switch (result) {
    Success(:final data) =>
      data?.players.map((p) => Player(name: p.name, id: p.uid)).toList() ??
          <Player>[],
    Failure() => <Player>[],
  };
  return (players, resolvedId);
}

class TournamentDetailPage extends ConsumerWidget {
  const TournamentDetailPage({super.key, required this.tournamentId});
  final String tournamentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tournamentAsync = ref.watch(tournamentDetailProvider(tournamentId));

    return tournamentAsync.when(
      loading: () => Scaffold(
        backgroundColor: AppTheme.bgLight,
        body:
            Center(child: CircularProgressIndicator(color: AppTheme.primary)),
      ),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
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
// Body — tabs depend on format
//   knockout    : [Bracket | Matches]
//   round-robin : [Matches | Standings]
// ─────────────────────────────────────────────────────────────────────────────

class _TournamentDetailBody extends ConsumerStatefulWidget {
  const _TournamentDetailBody({required this.tournament});
  final TournamentEntity tournament;

  @override
  ConsumerState<_TournamentDetailBody> createState() =>
      _TournamentDetailBodyState();
}

class _TournamentDetailBodyState extends ConsumerState<_TournamentDetailBody>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  bool _starting = false;

  /// Knockout and bracket-schedule both render as a single-elimination tree.
  bool get _isBracketShaped =>
      widget.tournament.format == TournamentFormat.knockout ||
      widget.tournament.format == TournamentFormat.bracket;

  bool get _isBracket =>
      widget.tournament.format == TournamentFormat.bracket;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 5, vsync: this);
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
    final isCompleted = t.status == TournamentStatus.completed;
    final tabs = _isBracketShaped
        ? const [
            Tab(text: 'Bracket'),
            Tab(text: 'Matches'),
            Tab(text: 'Teams'),
            Tab(text: 'Stats'),
            Tab(text: 'Awards'),
          ]
        : [
            const Tab(text: 'Fixtures'),
            Tab(text: l.standings),
            const Tab(text: 'Teams'),
            const Tab(text: 'Stats'),
            const Tab(text: 'Awards'),
          ];

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ──────────────────────────────────────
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
                              '${_isBracket ? 'Bracket' : _isBracketShaped ? l.knockout : t.format == TournamentFormat.leagueKnockout ? 'League + Knockout' : 'League'}  •  ${l.teamsCount(_planTeamCount(t))}  •  ${t.prizeCount} prize${t.prizeCount == 1 ? '' : 's'}',
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      FollowButton(
                        targetId: t.id,
                        targetName: t.name,
                        type: FollowType.tournament,
                        onDark: true,
                      ),
                      const SizedBox(width: 8),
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
                                        strokeWidth: 2, color: Colors.white),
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
                  TabBar(
                    controller: _tabCtrl,
                    indicatorColor: Colors.white,
                    indicatorWeight: 3,
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white70,
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    labelStyle: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13),
                    tabs: tabs,
                  ),
                ],
              ),
            ),

            // ── Prize banner ────────────────────────────────
            if (isCompleted && t.finalRanking != null && t.finalRanking!.isNotEmpty)
              _PrizeBanner(ranking: t.finalRanking!),

            // ── Content ─────────────────────────────────────
            Expanded(
              child: TabBarView(
                controller: _tabCtrl,
                children: _isBracketShaped
                    ? [
                        _BracketTab(tournament: t),
                        _MatchesTab(tournament: t),
                        TournamentTeamsTab(tournament: t),
                        TournamentStatsTab(tournament: t),
                        TournamentAwardsTab(tournament: t),
                      ]
                    : [
                        _MatchesTab(tournament: t),
                        _StandingsTab(tournamentId: t.id),
                        TournamentTeamsTab(tournament: t),
                        TournamentStatsTab(tournament: t),
                        TournamentAwardsTab(tournament: t),
                      ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Prize banner (completed tournaments)
// ─────────────────────────────────────────────────────────────────────────────

class _PrizeBanner extends StatelessWidget {
  const _PrizeBanner({required this.ranking});
  final List<String> ranking;

  static final _medals = [
    (label: '1st', color: Color(0xFFFFD700), icon: Icons.emoji_events_rounded),
    (label: '2nd', color: Color(0xFFC0C0C0), icon: Icons.emoji_events_rounded),
    (label: '3rd', color: Color(0xFFCD7F32), icon: Icons.workspace_premium_rounded),
    (label: '4th', color: AppTheme.muted, icon: Icons.military_tech_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.goldTint,
            const Color(0xFFFFE0B2).withValues(alpha: 0.6),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFD700).withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.emoji_events_rounded,
                  color: Color(0xFFB7791F), size: 18),
              SizedBox(width: 6),
              Text(
                'Tournament Results',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFB7791F),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...List.generate(ranking.length, (i) {
            final medal = _medals[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: medal.color.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                      border: Border.all(color: medal.color, width: 1.5),
                    ),
                    child: Icon(medal.icon, size: 16, color: medal.color),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 32,
                    child: Text(
                      medal.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: medal.color,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      ranking[i],
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.ink,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Matches tab — grouped by round for knockout; flat for round-robin
// ─────────────────────────────────────────────────────────────────────────────

class _MatchesTab extends ConsumerWidget {
  const _MatchesTab({required this.tournament});
  final TournamentEntity tournament;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fixturesAsync = ref.watch(fixturesProvider(tournament.id));

    return fixturesAsync.when(
      loading: () =>
          Center(child: CircularProgressIndicator(color: AppTheme.primary)),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (fixtures) {
        if (fixtures.isEmpty) {
          return _EmptyState(
            icon: Icons.sports_cricket_rounded,
            text:
                'No fixtures yet.\nStart the tournament to generate fixtures.',
          );
        }
        if (tournament.format == TournamentFormat.leagueKnockout) {
          final league = fixtures.where((f) => f.round == 1).toList();
          final knockout = fixtures.where((f) => f.round >= 2).toList()
            ..sort((a, b) {
              if (a.isThirdPlace != b.isThirdPlace) return a.isThirdPlace ? 1 : -1;
              final r = a.round.compareTo(b.round);
              return r != 0 ? r : a.slotIndex.compareTo(b.slotIndex);
            });
          String stage(FixtureEntity f) {
            if (f.isThirdPlace) return '3rd-place Playoff';
            final last = knockout
                .where((k) => !k.isThirdPlace)
                .map((k) => k.round)
                .fold<int>(0, (m, r) => r > m ? r : m);
            return f.round == last ? 'Final' : 'Semi-final';
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              _StageHeader(
                title: 'League stage',
                subtitle: '${league.length} matches',
              ),
              const SizedBox(height: 10),
              for (final f in league) ...[
                _MatchCard(fixture: f, tournament: tournament, plan: null),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 10),
              _StageHeader(
                title: 'Knockout stage',
                subtitle: knockout.isEmpty
                    ? 'Starts when the league stage is complete'
                    : 'Top teams from the league table',
                highlight: true,
              ),
              const SizedBox(height: 10),
              for (final f in knockout) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 4, left: 4),
                  child: Text(stage(f),
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.muted)),
                ),
                _MatchCard(fixture: f, tournament: tournament, plan: null),
                const SizedBox(height: 10),
              ],
            ],
          );
        }
        if (tournament.format == TournamentFormat.roundRobin) {
          // Flat list — round-robin has no rounds to group by
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: fixtures.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) => _MatchCard(
              fixture: fixtures[i],
              tournament: tournament,
              plan: null,
            ),
          );
        }
        return _KnockoutGroupedMatches(
            tournament: tournament, fixtures: fixtures);
      },
    );
  }
}

/// Knockout matches grouped under stage headers. 3rd-place playoff is rendered
/// as its own final group, after the final.
class _KnockoutGroupedMatches extends StatelessWidget {
  const _KnockoutGroupedMatches({
    required this.tournament,
    required this.fixtures,
  });

  final TournamentEntity tournament;
  final List<FixtureEntity> fixtures;

  @override
  Widget build(BuildContext context) {
    final plan = BracketPlan.compute(_planTeamCount(tournament));

    final byRound = <int, List<FixtureEntity>>{};
    final thirdPlace = <FixtureEntity>[];
    for (final f in fixtures) {
      if (f.isThirdPlace) {
        thirdPlace.add(f);
      } else {
        byRound.putIfAbsent(f.round, () => []).add(f);
      }
    }
    for (final list in byRound.values) {
      list.sort((a, b) => a.slotIndex.compareTo(b.slotIndex));
    }

    final orderedRounds = byRound.keys.toList()..sort();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        for (final round in orderedRounds) ...[
          _StageHeader(
            title: plan.roundLabel(round),
            subtitle: '${byRound[round]!.length} match'
                '${byRound[round]!.length == 1 ? '' : 'es'}',
          ),
          const SizedBox(height: 10),
          for (final f in byRound[round]!) ...[
            _MatchCard(fixture: f, tournament: tournament, plan: plan),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 10),
        ],
        if (thirdPlace.isNotEmpty) ...[
          const _StageHeader(
            title: '3rd-place Playoff',
            subtitle: 'Bronze medal match',
            highlight: true,
          ),
          const SizedBox(height: 10),
          for (final f in thirdPlace)
            _MatchCard(fixture: f, tournament: tournament, plan: plan),
        ],
      ],
    );
  }
}

class _StageHeader extends StatelessWidget {
  const _StageHeader({
    required this.title,
    required this.subtitle,
    this.highlight = false,
  });
  final String title;
  final String subtitle;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final color = highlight ? const Color(0xFFB7791F) : AppTheme.primary;
    return Row(
      children: [
        Container(
          width: 4,
          height: 22,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 11,
            color: AppTheme.muted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Match card — used by both Matches tab and the Bracket tab
// ─────────────────────────────────────────────────────────────────────────────

class _MatchCard extends StatelessWidget {
  const _MatchCard({
    required this.fixture,
    required this.tournament,
    required this.plan,
  });

  final FixtureEntity fixture;
  final TournamentEntity tournament;
  final BracketPlan? plan;

  @override
  Widget build(BuildContext context) {
    final completed = fixture.completed;
    final hasMatch = fixture.matchId != null && fixture.matchId!.isNotEmpty;
    final isReady = fixture.isReady;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: completed
            ? Border.all(color: AppTheme.primary.withValues(alpha: 0.4))
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SlotRow(
            name: fixture.teamAName,
            score: fixture.teamAScore,
            isWinner: completed && fixture.winnerTeamName == fixture.teamAName,
            isReady: fixture.teamAName.isNotEmpty,
            compact: false,
            strikethrough: completed && fixture.loserTeamName == fixture.teamAName,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                    child: Divider(height: 1, color: AppTheme.fill)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    completed ? 'FT' : 'vs',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: completed
                          ? AppTheme.primary
                          : AppTheme.faint,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                Expanded(
                    child: Divider(height: 1, color: AppTheme.fill)),
              ],
            ),
          ),
          _SlotRow(
            name: fixture.teamBName,
            score: fixture.teamBScore,
            isWinner: completed && fixture.winnerTeamName == fixture.teamBName,
            isReady: fixture.teamBName.isNotEmpty,
            compact: false,
            strikethrough: completed && fixture.loserTeamName == fixture.teamBName,
          ),
          if (_seriesLabel(tournament, fixture) != null) ...[
            const SizedBox(height: 8),
            _SeriesChip(label: _seriesLabel(tournament, fixture)!),
          ],
          if (_scheduleLabel(fixture) != null ||
              (fixture.notes != null && fixture.notes!.isNotEmpty)) ...[
            const SizedBox(height: 8),
            _ScheduleLine(fixture: fixture),
          ],
          const SizedBox(height: 10),
          _MatchActionRow(
            fixture: fixture,
            tournament: tournament,
            plan: plan,
            isReady: isReady,
            hasMatch: hasMatch,
            completed: completed,
          ),
          if (tournament.format == TournamentFormat.bracket && !completed) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => showFixtureEditSheet(context, tournament, fixture),
                icon: const Icon(Icons.edit_calendar_rounded, size: 16),
                label: const Text('Edit / Schedule'),
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.primary,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Series tally pill, e.g. "2–1 · Best of 3".
class _SeriesChip extends StatelessWidget {
  const _SeriesChip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppTheme.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.repeat_rounded, size: 13, color: AppTheme.primary),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.primary),
            ),
          ],
        ),
      ),
    );
  }
}

/// One-line "calendar • time • venue" + optional note, used on match cards.
class _ScheduleLine extends StatelessWidget {
  const _ScheduleLine({required this.fixture});
  final FixtureEntity fixture;

  @override
  Widget build(BuildContext context) {
    final label = _scheduleLabel(fixture);
    final notes = fixture.notes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null)
          Row(
            children: [
              Icon(Icons.event_rounded,
                  size: 14, color: AppTheme.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.muted),
                ),
              ),
            ],
          ),
        if (notes != null && notes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              notes,
              style: TextStyle(
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                  color: AppTheme.muted),
            ),
          ),
      ],
    );
  }
}

class _SlotRow extends StatelessWidget {
  const _SlotRow({
    required this.name,
    required this.score,
    required this.isWinner,
    required this.isReady,
    required this.compact,
    this.strikethrough = false,
  });
  final String name;
  final int? score;
  final bool isWinner;
  final bool isReady;
  final bool compact;
  final bool strikethrough;

  @override
  Widget build(BuildContext context) {
    final display = isReady ? name : 'TBD';
    return Row(
      children: [
        Expanded(
          child: Text(
            display,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 12 : 14,
              fontWeight: isWinner ? FontWeight.w800 : FontWeight.w600,
              color: !isReady
                  ? AppTheme.faint
                  : isWinner
                      ? AppTheme.primary
                      : strikethrough
                          ? AppTheme.muted
                          : AppTheme.ink,
              fontStyle: !isReady ? FontStyle.italic : FontStyle.normal,
              decoration:
                  strikethrough ? TextDecoration.lineThrough : null,
              decorationColor: AppTheme.muted,
              decorationThickness: 2,
            ),
          ),
        ),
        if (score != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: isWinner
                  ? AppTheme.primary
                  : AppTheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '$score',
              style: TextStyle(
                fontSize: compact ? 12 : 14,
                fontWeight: FontWeight.w800,
                color: isWinner ? Colors.white : AppTheme.primary,
              ),
            ),
          ),
      ],
    );
  }
}

class _MatchActionRow extends ConsumerStatefulWidget {
  const _MatchActionRow({
    required this.fixture,
    required this.tournament,
    required this.plan,
    required this.isReady,
    required this.hasMatch,
    required this.completed,
  });

  final FixtureEntity fixture;
  final TournamentEntity tournament;
  final BracketPlan? plan;
  final bool isReady;
  final bool hasMatch;
  final bool completed;

  @override
  ConsumerState<_MatchActionRow> createState() => _MatchActionRowState();
}

class _MatchActionRowState extends ConsumerState<_MatchActionRow> {
  FixtureEntity get fixture => widget.fixture;
  TournamentEntity get tournament => widget.tournament;
  BracketPlan? get plan => widget.plan;
  bool get isReady => widget.isReady;
  bool get hasMatch => widget.hasMatch;
  bool get completed => widget.completed;

  bool _loading = false;

  /// Navigate to toss if toss not yet done, otherwise go directly to live.
  ///
  /// `battingTeamId` is the source of truth: it is only set once the toss is
  /// complete, so scoring is impossible without it.
  Future<void> _continueMatch(String matchId) async {
    setState(() => _loading = true);
    try {
      final match = await ref.read(matchRepositoryProvider).getMatch(matchId);
      if (!mounted) return;
      if (match?.status.value == MatchStatusEnum.completed) {
        // Self-heal a stuck series game: clear the finished game so the next
        // can be started instead of reopening the completed one.
        if (!fixture.completed) {
          await ref
              .read(tournamentRepositoryProvider)
              .updateFixture(fixture.copyWith(matchId: null));
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content:
                      Text('That game is finished — start the next game.')),
            );
          }
        } else if (mounted) {
          context.push('/match/$matchId/detail');
        }
      } else if (match?.battingTeamId != null) {
        context.push('/match/$matchId/live');
      } else {
        context.push('/match/$matchId/toss');
      }
    } catch (_) {
      // Fall back to toss on any error.
      if (mounted) context.push('/match/$matchId/toss');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _startTournamentMatch() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    setState(() => _loading = true);
    try {
      final (playersA, resolvedAId) = await _resolveTeamForMatch(
          ref, tournament, fixture.teamAName, fixture.teamAId);
      final (playersB, resolvedBId) = await _resolveTeamForMatch(
          ref, tournament, fixture.teamBName, fixture.teamBId);

      final match = await ref.read(matchRepositoryProvider).createMatch(
            createdBy: user.uid,
            teamA: Team(name: fixture.teamAName, players: playersA),
            teamB: Team(name: fixture.teamBName, players: playersB),
            teamAId: resolvedAId,
            teamBId: resolvedBId,
            tournamentId: tournament.id,
            fixtureId: fixture.id,
            cleanSweepRuleEnabled: tournament.cleanSweepRule,
            format: tournament.matchFormat,
            muraiCount: tournament.muraiCount,
            ballType: tournament.ballType,
          );

      // Link the new match to this fixture.
      await ref.read(tournamentRepositoryProvider).updateFixture(
            fixture.copyWith(matchId: match.id),
          );

      if (!mounted) return;
      context.push('/match/${match.id}/toss');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error starting match: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (completed) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.emoji_events_rounded,
              size: 14, color: Color(0xFFFFB300)),
          const SizedBox(width: 4),
          Text(
            'Winner: ${fixture.winnerTeamName ?? '—'}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.muted,
            ),
          ),
        ],
      );
    }

    if (!isReady) {
      // TBD fixture — disable the action and explain what's blocking it.
      final waitingFor = _awaitingLabel();
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4E5),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFFFB300).withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.schedule_rounded,
                size: 14, color: Color(0xFFB7791F)),
            const SizedBox(width: 6),
            Text(
              'Awaiting $waitingFor',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFFB7791F),
              ),
            ),
          ],
        ),
      );
    }

    // Round-by-round gate: a new match can't start until every match in the
    // earlier rounds is complete. An already-started game may still continue.
    final allFixtures =
        ref.watch(fixturesProvider(tournament.id)).valueOrNull ??
            const <FixtureEntity>[];
    if (!hasMatch && !_roundUnlocked(allFixtures, fixture)) {
      final prevLabel = plan != null && fixture.round > 1
          ? plan!.roundLabel(fixture.round - 1)
          : 'the previous round';
      return _LockedRoundBanner(prevRoundLabel: prevLabel);
    }

    final seriesOn = tournament.seriesEnabled && tournament.seriesLength > 1;
    final gameNo = _nextGameNumber(fixture);
    // A game already played but no winner yet (series in progress or a tie) →
    // the next game is a rematch/continuation, not a fresh start.
    final resuming = seriesOn && fixture.gameMatchIds.isNotEmpty;
    final startLabel = seriesOn
        ? (resuming ? 'Start Game $gameNo' : 'Start Game 1')
        : 'Start Match';
    final continueLabel = seriesOn ? 'Continue Game $gameNo' : 'Continue Match';

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: hasMatch
              ? OutlinedButton.icon(
                  onPressed: _loading
                      ? null
                      : () => _continueMatch(fixture.matchId!),
                  icon: _loading
                      ? SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppTheme.primary),
                        )
                      : const Icon(Icons.play_circle_outline, size: 16),
                  label: Text(continueLabel),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primary,
                    side: BorderSide(color: AppTheme.primary),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                )
              : ElevatedButton.icon(
                  onPressed: _loading ? null : _startTournamentMatch,
                  icon: _loading
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.sports_cricket_rounded,
                          size: 16, color: Colors.white),
                  label: Text(
                    startLabel,
                    style: const TextStyle(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                ),
        ),
        if (!hasMatch)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () =>
                  _awardWalkover(context, ref, tournament, fixture),
              icon: const Icon(Icons.flag_rounded, size: 15),
              label: const Text('Walkover'),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.muted,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
      ],
    );
  }

  String _awaitingLabel() {
    if (fixture.isThirdPlace) return 'Semi-final losers';
    if (plan == null || fixture.round <= 1) return 'previous round';
    return '${plan!.roundLabel(fixture.round - 1)} winners';
  }
}

/// Shown on a ready fixture whose round is locked until the previous round
/// finishes.
class _LockedRoundBanner extends StatelessWidget {
  const _LockedRoundBanner({required this.prevRoundLabel});
  final String prevRoundLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2F5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFD7DEE7)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lock_outline_rounded,
              size: 14, color: AppTheme.muted),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              'Finish all $prevRoundLabel matches first',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 64, color: AppTheme.primary.withValues(alpha: 0.3)),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.muted, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Bracket tab — horizontally-scrolling tree of compact match cards
// ─────────────────────────────────────────────────────────────────────────────

// Layout constants for the bracket diagram. Each card has a fixed size
// (`cardWidth` × `cardHeight`); vertical spacing in round R is
// `2^(R-1) * (cardHeight + baseGap)`, which keeps each match centered
// between its two feeders all the way up to the final.
const double _kCardWidth = 208;
const double _kCardHeight = 96;
const double _kBaseGap = 18;
const double _kColumnGap = 36;
const double _kHeaderHeight = 36;

class _BracketTab extends ConsumerStatefulWidget {
  const _BracketTab({required this.tournament});
  final TournamentEntity tournament;

  @override
  ConsumerState<_BracketTab> createState() => _BracketTabState();
}

class _BracketTabState extends ConsumerState<_BracketTab> {
  final GlobalKey _boundaryKey = GlobalKey();
  final GlobalKey _shareButtonKey = GlobalKey();
  bool _sharing = false;

  /// 0 = Full bracket; 1..totalRounds = focused window centred on that round.
  int _selectedRound = 1;

  TournamentEntity get tournament => widget.tournament;

  bool get _editable => tournament.format == TournamentFormat.bracket;

  /// Vertical geometry keys off a column's *level* (its depth within the set
  /// being rendered) so a focused window packs tightly instead of inheriting
  /// the full bracket's height. Level 1 = the widest (leftmost) column.
  double _firstCardTop(int level) {
    final spacing = 1 << (level - 1);
    final raw =
        (spacing * (_kCardHeight + _kBaseGap) - _kCardHeight) / 2 + _kBaseGap;
    return math.max(raw, _kHeaderHeight);
  }

  double _cardCenterY(int level, int index) {
    final step = (1 << (level - 1)) * (_kCardHeight + _kBaseGap);
    return _firstCardTop(level) + index * step + _kCardHeight / 2;
  }

  double _columnLeftAt(int colIndex) => colIndex * (_kCardWidth + _kColumnGap);

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      final boundary = _boundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 2.5);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) return;
      final dir = await getTemporaryDirectory();
      final file = File(
          '${dir.path}/bracket_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(bytes.buffer.asUint8List());
      // iOS requires sharePositionOrigin for the share-sheet popover anchor.
      final box =
          _shareButtonKey.currentContext?.findRenderObject() as RenderBox?;
      final origin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : const Rect.fromLTWH(0, 0, 1, 1);
      await Share.shareXFiles(
        [XFile(file.path)],
        text: tournament.name,
        sharePositionOrigin: origin,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not share: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fixturesAsync = ref.watch(fixturesProvider(tournament.id));

    return fixturesAsync.when(
      loading: () =>
          Center(child: CircularProgressIndicator(color: AppTheme.primary)),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (fixtures) {
        if (fixtures.isEmpty) {
          return _EmptyState(
            icon: Icons.account_tree_rounded,
            text:
                'No bracket yet.\nStart the tournament to generate fixtures.',
          );
        }
        final plan = BracketPlan.compute(_planTeamCount(tournament));
        final total = plan.totalRounds;

        final byRound = <int, List<FixtureEntity>>{};
        FixtureEntity? thirdPlace;
        for (final f in fixtures) {
          if (f.isThirdPlace) {
            thirdPlace = f;
          } else {
            byRound.putIfAbsent(f.round, () => []).add(f);
          }
        }
        for (final list in byRound.values) {
          list.sort((a, b) => a.slotIndex.compareTo(b.slotIndex));
        }

        // Which rounds to render: the full tree, or a focused window of
        // [prev · selected · next] centred on the selected round.
        final sel = _selectedRound.clamp(0, total);
        final List<int> rounds;
        if (sel == 0) {
          rounds = [for (int r = 1; r <= total; r++) r];
        } else {
          final from = math.max(1, sel - 1);
          final to = math.min(total, sel + 1);
          rounds = [for (int r = from; r <= to; r++) r];
        }
        final base = rounds.first;
        // 3rd-place shows in the full view and alongside the final.
        final showThird = thirdPlace != null && (sel == 0 || sel == total);
        final finalLevel = total - base + 1;

        // Position of every rendered fixture (column index + depth-level), so
        // connectors can be drawn from each feeder to its winner's slot.
        final place = <String, ({int colIndex, int level, int index})>{};
        for (int ci = 0; ci < rounds.length; ci++) {
          final list = byRound[rounds[ci]] ?? [];
          for (int i = 0; i < list.length; i++) {
            place[list[i].id] =
                (colIndex: ci, level: rounds[ci] - base + 1, index: i);
          }
        }

        final connectors = <({Offset from, Offset to})>[];
        for (final r in rounds) {
          for (final f in byRound[r] ?? <FixtureEntity>[]) {
            final src = place[f.id];
            final dstId = f.winnerNextFixtureId;
            if (src == null || dstId == null) continue;
            final dst = place[dstId];
            if (dst == null) continue;
            connectors.add((
              from: Offset(_columnLeftAt(src.colIndex) + _kCardWidth,
                  _cardCenterY(src.level, src.index)),
              to: Offset(_columnLeftAt(dst.colIndex),
                  _cardCenterY(dst.level, dst.index)),
            ));
          }
        }

        // Height keyed off the widest (leftmost) rendered column.
        final baseCount = byRound[base]?.length ?? 0;
        final diagramHeight = _kHeaderHeight +
            baseCount * _kCardHeight +
            (baseCount + 1) * _kBaseGap;

        var diagramWidth =
            rounds.length * _kCardWidth + (rounds.length - 1) * _kColumnGap;
        if (showThird) diagramWidth += _kColumnGap + _kCardWidth;

        return Column(
          children: [
            // ── Round selector ──────────────────────────────
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  _RoundChip(
                    label: 'Full',
                    selected: sel == 0,
                    onTap: () => setState(() => _selectedRound = 0),
                  ),
                  for (int r = 1; r <= total; r++)
                    _RoundChip(
                      label: plan.roundLabel(r),
                      selected: sel == r,
                      onTap: () => setState(() => _selectedRound = r),
                    ),
                ],
              ),
            ),
            // ── Hint + share ────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _editable
                          ? 'Tap a match to edit teams & set date/time'
                          : 'Tap a ready match to start it',
                      style: TextStyle(
                          fontSize: 12, color: AppTheme.muted),
                    ),
                  ),
                  TextButton.icon(
                    key: _shareButtonKey,
                    onPressed: _sharing ? null : _share,
                    icon: _sharing
                        ? SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: AppTheme.primary),
                          )
                        : const Icon(Icons.ios_share_rounded, size: 16),
                    label: const Text('Share'),
                    style: TextButton.styleFrom(
                        foregroundColor: AppTheme.primary),
                  ),
                  TextButton.icon(
                    onPressed: () => shareOnWhatsApp(
                        'Follow ${tournament.name} on Onapanthu.'),
                    icon: const Icon(Icons.chat_rounded, size: 16),
                    label: const Text('WhatsApp'),
                    style: TextButton.styleFrom(
                        foregroundColor: Colors.green.shade700),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.vertical,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                  child: RepaintBoundary(
                    key: _boundaryKey,
                    child: Container(
                      color: AppTheme.bgLight,
                      child: SizedBox(
                        width: diagramWidth,
                        height: diagramHeight,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _BracketLinesPainter(connectors),
                              ),
                            ),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (int ci = 0; ci < rounds.length; ci++) ...[
                                  _BracketColumn(
                                    title: plan.roundLabel(rounds[ci]),
                                    fixtures: byRound[rounds[ci]] ?? [],
                                    tournament: tournament,
                                    plan: plan,
                                    level: rounds[ci] - base + 1,
                                    cardWidth: _kCardWidth,
                                    cardHeight: _kCardHeight,
                                    baseGap: _kBaseGap,
                                    headerHeight: _kHeaderHeight,
                                    editable: _editable,
                                  ),
                                  if (ci < rounds.length - 1)
                                    const SizedBox(width: _kColumnGap),
                                ],
                                if (showThird) ...[
                                  const SizedBox(width: _kColumnGap),
                                  _BracketColumn(
                                    title: '3rd-place',
                                    fixtures: [thirdPlace],
                                    tournament: tournament,
                                    plan: plan,
                                    level: finalLevel,
                                    cardWidth: _kCardWidth,
                                    cardHeight: _kCardHeight,
                                    baseGap: _kBaseGap,
                                    headerHeight: _kHeaderHeight,
                                    isThirdPlace: true,
                                    editable: _editable,
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Pill used in the bracket round selector.
class _RoundChip extends StatelessWidget {
  const _RoundChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? AppTheme.primary : AppTheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected
                    ? AppTheme.primary
                    : AppTheme.surfaceAlt,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppTheme.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws elbow connector lines between each feeder card and the fixture its
/// winner advances to.
class _BracketLinesPainter extends CustomPainter {
  _BracketLinesPainter(this.connectors);
  final List<({Offset from, Offset to})> connectors;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.faint
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    for (final c in connectors) {
      final midX = (c.from.dx + c.to.dx) / 2;
      final path = Path()
        ..moveTo(c.from.dx, c.from.dy)
        ..lineTo(midX, c.from.dy)
        ..lineTo(midX, c.to.dy)
        ..lineTo(c.to.dx, c.to.dy);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_BracketLinesPainter oldDelegate) =>
      oldDelegate.connectors != connectors;
}

class _BracketColumn extends StatelessWidget {
  const _BracketColumn({
    required this.title,
    required this.fixtures,
    required this.tournament,
    required this.plan,
    required this.level,
    required this.cardWidth,
    required this.cardHeight,
    required this.baseGap,
    required this.headerHeight,
    this.isThirdPlace = false,
    this.editable = false,
  });

  final String title;
  final List<FixtureEntity> fixtures;
  final TournamentEntity tournament;
  final BracketPlan plan;

  /// Depth of this column within the currently-rendered set (1 = widest,
  /// leftmost). Drives the triangular vertical spacing so a focused window
  /// packs tightly instead of inheriting the full bracket's height.
  final int level;
  final double cardWidth;
  final double cardHeight;
  final double baseGap;
  final double headerHeight;
  final bool isThirdPlace;
  final bool editable;

  /// Vertical offset (from the top of the column) of the first card, spacing
  /// cards `2^(level-1) * (cardHeight + baseGap)` apart so each sits centred
  /// between its two feeders.
  double get _firstCardTop {
    if (isThirdPlace) {
      // Place the 3rd-place card just below the final's slot.
      final finalSpacing = 1 << (level - 1);
      final finalFirstTop =
          (finalSpacing * (cardHeight + baseGap) - cardHeight) / 2 + baseGap;
      return finalFirstTop + (cardHeight + baseGap) * 0.6;
    }
    final spacing = 1 << (level - 1);
    final raw = (spacing * (cardHeight + baseGap) - cardHeight) / 2 + baseGap;
    return math.max(raw, headerHeight);
  }

  double get _betweenCards {
    final spacing = 1 << (level - 1);
    return spacing * (cardHeight + baseGap) - cardHeight;
  }

  @override
  Widget build(BuildContext context) {
    final headerColor =
        isThirdPlace ? const Color(0xFFB7791F) : AppTheme.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: headerHeight,
          child: Row(
            children: [
              Container(
                width: 4,
                height: 16,
                color: headerColor,
              ),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: headerColor,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: _firstCardTop - headerHeight),
        for (int i = 0; i < fixtures.length; i++) ...[
          SizedBox(
            width: cardWidth,
            height: cardHeight,
            child: _BracketCard(
              fixture: fixtures[i],
              tournament: tournament,
              plan: plan,
              editable: editable,
            ),
          ),
          if (i < fixtures.length - 1) SizedBox(height: _betweenCards),
        ],
      ],
    );
  }
}

class _BracketCard extends ConsumerStatefulWidget {
  const _BracketCard({
    required this.fixture,
    required this.tournament,
    required this.plan,
    this.editable = false,
  });
  final FixtureEntity fixture;
  final TournamentEntity tournament;
  final BracketPlan plan;
  final bool editable;

  @override
  ConsumerState<_BracketCard> createState() => _BracketCardState();
}

class _BracketCardState extends ConsumerState<_BracketCard> {
  FixtureEntity get fixture => widget.fixture;
  TournamentEntity get tournament => widget.tournament;

  bool _loading = false;

  Future<void> _continueMatch(String matchId) async {
    setState(() => _loading = true);
    try {
      final match = await ref.read(matchRepositoryProvider).getMatch(matchId);
      if (!mounted) return;
      if (match == null || match.tossWinnerTeamId == null) {
        context.push('/match/$matchId/toss');
      } else {
        context.push('/match/$matchId/live');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _startMatch() async {
    final hasMatch = fixture.matchId != null && fixture.matchId!.isNotEmpty;
    if (hasMatch) {
      await _continueMatch(fixture.matchId!);
      return;
    }

    final user = ref.read(currentUserProvider);
    if (user == null) return;
    setState(() => _loading = true);
    try {
      final (playersA, resolvedAId) = await _resolveTeamForMatch(
          ref, tournament, fixture.teamAName, fixture.teamAId);
      final (playersB, resolvedBId) = await _resolveTeamForMatch(
          ref, tournament, fixture.teamBName, fixture.teamBId);

      final match = await ref.read(matchRepositoryProvider).createMatch(
            createdBy: user.uid,
            teamA: Team(name: fixture.teamAName, players: playersA),
            teamB: Team(name: fixture.teamBName, players: playersB),
            teamAId: resolvedAId,
            teamBId: resolvedBId,
            tournamentId: tournament.id,
            fixtureId: fixture.id,
            cleanSweepRuleEnabled: tournament.cleanSweepRule,
            format: tournament.matchFormat,
            muraiCount: tournament.muraiCount,
            ballType: tournament.ballType,
          );

      await ref.read(tournamentRepositoryProvider).updateFixture(
            fixture.copyWith(matchId: match.id),
          );

      if (!mounted) return;
      context.push('/match/${match.id}/toss');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), behavior: SnackBarBehavior.floating),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _onTap() async {
    // Bracket schedules: tapping always opens the edit/schedule sheet (which
    // itself offers "Start Match"). Knockout: tap starts/continues the match.
    if (widget.editable) {
      await showFixtureEditSheet(context, tournament, fixture);
      return;
    }

    final completed = fixture.completed;
    final isReady = fixture.isReady;
    if (completed || !isReady) return;

    // Round-by-round gate: block starting a new match while an earlier round
    // is unfinished (a game already in progress may still continue).
    final hasMatch = fixture.matchId != null && fixture.matchId!.isNotEmpty;
    final all = ref.read(fixturesProvider(tournament.id)).valueOrNull ??
        const <FixtureEntity>[];
    if (!hasMatch && !_roundUnlocked(all, fixture)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Finish all ${widget.plan.roundLabel(fixture.round - 1)} matches first'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    await _startMatch();
  }

  @override
  Widget build(BuildContext context) {
    final completed = fixture.completed;
    final isReady = fixture.isReady;
    final scheduleLabel = _scheduleLabel(fixture);

    return GestureDetector(
      onTap: _loading ? null : _onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: completed
                ? AppTheme.primary.withValues(alpha: 0.5)
                : !isReady
                    ? const Color(0xFFFFE0B2)
                    : AppTheme.surfaceAlt,
            width: completed ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _SlotRow(
              name: fixture.teamAName,
              score: fixture.teamAScore,
              isWinner:
                  completed && fixture.winnerTeamName == fixture.teamAName,
              isReady: fixture.teamAName.isNotEmpty,
              compact: true,
              strikethrough:
                  completed && fixture.loserTeamName == fixture.teamAName,
            ),
            Divider(height: 6, color: AppTheme.fill),
            _SlotRow(
              name: fixture.teamBName,
              score: fixture.teamBScore,
              isWinner:
                  completed && fixture.winnerTeamName == fixture.teamBName,
              isReady: fixture.teamBName.isNotEmpty,
              compact: true,
              strikethrough:
                  completed && fixture.loserTeamName == fixture.teamBName,
            ),
            _BracketScheduleChip(
              label: scheduleLabel,
              editable: widget.editable && !completed,
            ),
          ],
        ),
      ),
    );
  }
}

/// Tiny date/time/venue footer on a bracket card (or a "set time" hint when
/// editable and unscheduled).
class _BracketScheduleChip extends StatelessWidget {
  const _BracketScheduleChip({required this.label, required this.editable});
  final String? label;
  final bool editable;

  @override
  Widget build(BuildContext context) {
    if (label == null && !editable) return const SizedBox(height: 2);
    final scheduled = label != null;
    return Row(
      children: [
        Icon(scheduled ? Icons.event_rounded : Icons.add_alarm_rounded,
            size: 12,
            color: scheduled ? AppTheme.primary : AppTheme.faint),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            label ?? 'Set date / time',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: scheduled ? FontWeight.w700 : FontWeight.w500,
              color: scheduled
                  ? AppTheme.muted
                  : AppTheme.faint,
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Fixture edit & schedule sheet (bracket format)
// ─────────────────────────────────────────────────────────────────────────────

/// Opens the edit/schedule sheet for [fixture]. Lets the organiser rename
/// either slot (free-text or linked registered team), set date/time/venue/notes,
/// and start the match — the hybrid bracket behaviour.
Future<void> showFixtureEditSheet(
  BuildContext context,
  TournamentEntity tournament,
  FixtureEntity fixture,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppTheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _FixtureEditSheet(
      tournament: tournament,
      fixture: fixture,
      parentContext: context,
    ),
  );
}

class _FixtureEditSheet extends ConsumerStatefulWidget {
  const _FixtureEditSheet({
    required this.tournament,
    required this.fixture,
    required this.parentContext,
  });
  final TournamentEntity tournament;
  final FixtureEntity fixture;
  final BuildContext parentContext;

  @override
  ConsumerState<_FixtureEditSheet> createState() => _FixtureEditSheetState();
}

class _FixtureEditSheetState extends ConsumerState<_FixtureEditSheet> {
  late final TextEditingController _aCtrl;
  late final TextEditingController _bCtrl;
  late final TextEditingController _venueCtrl;
  late final TextEditingController _notesCtrl;
  DateTime? _date;
  TimeOfDay? _time;
  String? _aId;
  String? _bId;
  bool _saving = false;
  bool _starting = false;

  FixtureEntity get fixture => widget.fixture;

  @override
  void initState() {
    super.initState();
    _aCtrl = TextEditingController(text: fixture.teamAName);
    _bCtrl = TextEditingController(text: fixture.teamBName);
    _venueCtrl = TextEditingController(text: fixture.venue ?? '');
    _notesCtrl = TextEditingController(text: fixture.notes ?? '');
    _aId = fixture.teamAId;
    _bId = fixture.teamBId;
    final at = fixture.scheduledAt;
    if (at != null) {
      _date = DateTime(at.year, at.month, at.day);
      _time = TimeOfDay(hour: at.hour, minute: at.minute);
    }
  }

  @override
  void dispose() {
    _aCtrl.dispose();
    _bCtrl.dispose();
    _venueCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  DateTime? _combined() {
    if (_date == null) return null;
    return DateTime(_date!.year, _date!.month, _date!.day,
        _time?.hour ?? 0, _time?.minute ?? 0);
  }

  FixtureEntity _edited() => fixture.copyWith(
        teamAName: _aCtrl.text.trim(),
        teamBName: _bCtrl.text.trim(),
        teamAId: _aId,
        teamBId: _bId,
        scheduledAt: _combined(),
        venue: _venueCtrl.text.trim().isEmpty ? null : _venueCtrl.text.trim(),
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      );

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? TimeOfDay.now(),
    );
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _link(bool isA) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final picked = await showTeamPicker(context, user.uid);
    if (picked == null) return;
    setState(() {
      if (isA) {
        _aCtrl.text = picked.name;
        _aId = picked.id;
      } else {
        _bCtrl.text = picked.name;
        _bId = picked.id;
      }
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(tournamentRepositoryProvider).updateFixture(_edited());
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _startMatch() async {
    final f = _edited();
    if (f.teamAName.isEmpty || f.teamBName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Both teams are needed to start a match')),
      );
      return;
    }
    // Round-by-round gate: can't start a new match while an earlier round is
    // unfinished (an already-active game may still continue).
    final hasActive = f.matchId != null && f.matchId!.isNotEmpty;
    final all = ref.read(fixturesProvider(widget.tournament.id)).valueOrNull ??
        const <FixtureEntity>[];
    if (!hasActive && !_roundUnlocked(all, f)) {
      final label = BracketPlan.compute(_planTeamCount(widget.tournament))
          .roundLabel(f.round - 1);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Finish all $label matches first')),
      );
      return;
    }
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    setState(() => _starting = true);
    try {
      // Persist any name/schedule edits first.
      await ref.read(tournamentRepositoryProvider).updateFixture(f);

      final hasMatch = f.matchId != null && f.matchId!.isNotEmpty;
      if (hasMatch) {
        final match =
            await ref.read(matchRepositoryProvider).getMatch(f.matchId!);
        if (!mounted) return;
        // Self-heal: the linked game is already finished but the fixture isn't
        // resolved (a series still in progress). Clear the stale game so the
        // next one can be started, rather than reopening a completed match.
        if (match?.status.value == MatchStatusEnum.completed &&
            !f.completed) {
          await ref
              .read(tournamentRepositoryProvider)
              .updateFixture(f.copyWith(matchId: null));
          if (mounted) Navigator.of(context).pop();
          if (widget.parentContext.mounted) {
            ScaffoldMessenger.of(widget.parentContext).showSnackBar(
              const SnackBar(
                  content: Text('That game is finished — start the next game.')),
            );
          }
          return;
        }
        Navigator.of(context).pop();
        final route = (match == null || match.tossWinnerTeamId == null)
            ? '/match/${f.matchId}/toss'
            : '/match/${f.matchId}/live';
        if (widget.parentContext.mounted) widget.parentContext.push(route);
        return;
      }

      final (playersA, resolvedAId) = await _resolveTeamForMatch(
          ref, widget.tournament, f.teamAName, f.teamAId);
      final (playersB, resolvedBId) = await _resolveTeamForMatch(
          ref, widget.tournament, f.teamBName, f.teamBId);

      final match = await ref.read(matchRepositoryProvider).createMatch(
            createdBy: user.uid,
            teamA: Team(name: f.teamAName, players: playersA),
            teamB: Team(name: f.teamBName, players: playersB),
            teamAId: resolvedAId,
            teamBId: resolvedBId,
            tournamentId: widget.tournament.id,
            fixtureId: f.id,
            cleanSweepRuleEnabled: widget.tournament.cleanSweepRule,
            format: widget.tournament.matchFormat,
            muraiCount: widget.tournament.muraiCount,
            ballType: widget.tournament.ballType,
          );
      await ref
          .read(tournamentRepositoryProvider)
          .updateFixture(f.copyWith(matchId: match.id));
      if (!mounted) return;
      Navigator.of(context).pop();
      if (widget.parentContext.mounted) {
        widget.parentContext.push('/match/${match.id}/toss');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
        setState(() => _starting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasMatch =
        fixture.matchId != null && fixture.matchId!.isNotEmpty;
    final ready = _aCtrl.text.trim().isNotEmpty && _bCtrl.text.trim().isNotEmpty;

    // Can't start a new match while an earlier round is unfinished.
    final allFixtures =
        ref.watch(fixturesProvider(widget.tournament.id)).valueOrNull ??
            const <FixtureEntity>[];
    final roundLocked = !hasMatch && !_roundUnlocked(allFixtures, fixture);

    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceAlt,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text('Edit Match',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.ink)),
              const SizedBox(height: 14),

              _SheetLabel('Team 1'),
              _TeamField(
                controller: _aCtrl,
                linked: _aId != null,
                onLink: () => _link(true),
                onChanged: () => setState(() => _aId = null),
              ),
              const SizedBox(height: 12),
              _SheetLabel('Team 2'),
              _TeamField(
                controller: _bCtrl,
                linked: _bId != null,
                onLink: () => _link(false),
                onChanged: () => setState(() => _bId = null),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: _PickerTile(
                      icon: Icons.calendar_today_rounded,
                      label: _date == null
                          ? 'Pick date'
                          : '${_date!.day}/${_date!.month}/${_date!.year}',
                      onTap: _pickDate,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _PickerTile(
                      icon: Icons.access_time_rounded,
                      label: _time == null
                          ? 'Pick time'
                          : _time!.format(context),
                      onTap: _pickTime,
                    ),
                  ),
                ],
              ),
              if (_date != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => setState(() {
                      _date = null;
                      _time = null;
                    }),
                    child: const Text('Clear schedule'),
                  ),
                ),
              const SizedBox(height: 8),

              _SheetLabel('Venue'),
              TextField(
                controller: _venueCtrl,
                decoration: _sheetInput('e.g. Court 1 / Main ground'),
              ),
              const SizedBox(height: 12),
              _SheetLabel('Notes'),
              TextField(
                controller: _notesCtrl,
                decoration: _sheetInput('e.g. walkover, rescheduled'),
              ),
              const SizedBox(height: 18),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : _save,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primary,
                        side: BorderSide(color: AppTheme.primary),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: _saving
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: AppTheme.primary),
                            )
                          : const Text('Save'),
                    ),
                  ),
                  if (!fixture.completed) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: (_starting || !ready || roundLocked)
                            ? null
                            : _startMatch,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          disabledBackgroundColor: AppTheme.surfaceAlt,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        child: _starting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : Text(
                                hasMatch ? 'Continue Match' : 'Start Match',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700),
                              ),
                      ),
                    ),
                  ],
                ],
              ),
              if (roundLocked && ready)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lock_outline_rounded,
                          size: 14, color: AppTheme.muted),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Finish all ${BracketPlan.compute(_planTeamCount(widget.tournament)).roundLabel(fixture.round - 1)} matches before starting this round',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.muted),
                        ),
                      ),
                    ],
                  ),
                ),
              if (!fixture.completed && ready && !roundLocked)
                Align(
                  alignment: Alignment.center,
                  child: TextButton.icon(
                    onPressed: () async {
                      // Keep this sheet (and its ref) alive while the walkover
                      // dialog is open; close only after it resolves.
                      await _awardWalkover(
                          context, ref, widget.tournament, fixture);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.flag_rounded, size: 16),
                    label: const Text('Walkover (opponent didn’t show)'),
                    style: TextButton.styleFrom(
                        foregroundColor: AppTheme.muted),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

InputDecoration _sheetInput(String hint) => InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppTheme.fill,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );

class _SheetLabel extends StatelessWidget {
  const _SheetLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.muted)),
      );
}

class _TeamField extends StatelessWidget {
  const _TeamField({
    required this.controller,
    required this.linked,
    required this.onLink,
    required this.onChanged,
  });
  final TextEditingController controller;
  final bool linked;
  final VoidCallback onLink;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            onChanged: (_) => onChanged(),
            decoration: _sheetInput('Team name').copyWith(
              prefixIcon: linked
                  ? Icon(Icons.link_rounded,
                      size: 18, color: AppTheme.primary)
                  : null,
              prefixIconConstraints:
                  const BoxConstraints(minWidth: 34, minHeight: 0),
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onLink,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.groups_rounded,
                size: 20, color: AppTheme.primary),
          ),
        ),
      ],
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.fill,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppTheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 13, color: AppTheme.ink)),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Standings tab (round-robin)
// ─────────────────────────────────────────────────────────────────────────────

class _StandingsTab extends ConsumerWidget {
  const _StandingsTab({required this.tournamentId});
  final String tournamentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final async = ref.watch(standingsProvider(tournamentId));

    return async.when(
      loading: () =>
          Center(child: CircularProgressIndicator(color: AppTheme.primary)),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (rows) {
        if (rows.isEmpty) {
          return _EmptyState(
            icon: Icons.leaderboard_rounded,
            text: 'No standings yet.\nComplete some fixtures first.',
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isTop
                      ? AppTheme.primary.withValues(alpha: 0.08)
                      : AppTheme.surface,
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
                              : AppTheme.muted,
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
                              : AppTheme.ink,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    _DataCell('${row.played}'),
                    _DataCell('${row.won}'),
                    _DataCell('${row.lost}'),
                    _DataCell('${row.points}',
                        bold: true, color: isTop ? AppTheme.primary : null),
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
            color: Colors.white70, fontWeight: FontWeight.w700, fontSize: 11),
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
          color: color ?? AppTheme.muted,
        ),
      ),
    );
  }
}
