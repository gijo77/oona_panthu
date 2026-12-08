import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/ads/reward_ui.dart';
import '../../../../core/ads/rewards.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../domain/entities/ball_event.dart';
import '../../domain/entities/match_entity.dart';
import '../../domain/entities/team.dart';
import '../../infra/providers/match_providers.dart';
import '../../../../core/widgets/broadcast_header.dart';

class MatchDetailPage extends ConsumerWidget {
  const MatchDetailPage({super.key, required this.matchId});
  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matchAsync = ref.watch(matchDetailProvider(matchId));
    final eventsAsync = ref.watch(matchEventsStreamProvider(matchId));
    return matchAsync.when(
      data: (match) {
        if (match == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Match detail')),
            body: const Center(child: Text('Match not found')),
          );
        }
        return eventsAsync.when(
          data: (events) => _DetailBody(match: match, events: events),
          loading: () =>
              const Scaffold(body: _MatchDetailSkeleton()),
          error: (e, _) =>
              Scaffold(body: Center(child: Text('Error: $e'))),
        );
      },
      loading: () =>
          const Scaffold(body: _MatchDetailSkeleton()),
      error: (e, _) =>
          Scaffold(body: Center(child: Text('Error: $e'))),
    );
  }
}

class _DetailBody extends StatefulWidget {
  const _DetailBody({required this.match, required this.events});
  final MatchEntity match;
  final List<BallEvent> events;

  @override
  State<_DetailBody> createState() => _DetailBodyState();
}

class _DetailBodyState extends State<_DetailBody>
    with SingleTickerProviderStateMixin {
  late final AnimationController _winnerCtrl;
  final _scorecardKey = GlobalKey();
  final _shareButtonKey = GlobalKey();
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _winnerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _winnerCtrl.forward();
  }

  @override
  void dispose() {
    _winnerCtrl.dispose();
    super.dispose();
  }

  Future<void> _shareScorecard() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    try {
      final boundary = _scorecardKey.currentContext
          ?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final bytes = byteData.buffer.asUint8List();
      final temp = await getTemporaryDirectory();
      final file = File('${temp.path}/scorecard.png');
      await file.writeAsBytes(bytes);
      // iOS requires sharePositionOrigin for the share-sheet popover anchor.
      final box = _shareButtonKey.currentContext?.findRenderObject() as RenderBox?;
      final origin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : const Rect.fromLTWH(0, 0, 1, 1);
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Match scorecard',
        sharePositionOrigin: origin,
      );
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  String _csvEscape(String v) =>
      (v.contains(',') || v.contains('"') || v.contains('\n'))
          ? '"${v.replaceAll('"', '""')}"'
          : v;

  /// Builds a CSV of the match summary, rosters and every recorded ball.
  Future<void> _exportCsv() async {
    final m = widget.match;
    final rows = <List<String>>[
      ['Match', '${m.teamA.name} vs ${m.teamB.name}'],
      ['Score', '${m.teamA.name} ${m.teamAScore} - ${m.teamBScore} ${m.teamB.name}'],
      [
        'Winner',
        m.winnerTeamId == null
            ? ''
            : (m.winnerTeamId == 'teamA' ? m.teamA.name : m.teamB.name)
      ],
      if (m.createdAt != null) ['Date', m.createdAt!.toIso8601String()],
      [],
      ['Team', 'Player #', 'Player'],
      for (final entry in [(m.teamA, m.teamA.name), (m.teamB, m.teamB.name)])
        for (var i = 0; i < entry.$1.players.length; i++)
          [entry.$2, '${i + 1}', entry.$1.players[i].name],
      [],
      ['Ball #', 'Innings', 'Striker #', 'Outcome', 'Out', 'Team point', 'Time'],
      for (var i = 0; i < widget.events.length; i++)
        [
          '${widget.events[i].ballIndex ?? i + 1}',
          '${widget.events[i].innings ?? ''}',
          '${widget.events[i].strikerPlayerIndex + 1}',
          widget.events[i].outcomeNotDefended ? 'not defended' : 'defended',
          widget.events[i].out ? 'yes' : 'no',
          widget.events[i].teamPointAwarded ? 'yes' : 'no',
          widget.events[i].timestamp?.toIso8601String() ?? '',
        ],
    ];
    final csv = rows.map((r) => r.map(_csvEscape).join(',')).join('\n');
    final temp = await getTemporaryDirectory();
    final file = File('${temp.path}/match_${m.id}.csv');
    await file.writeAsString(csv);
    await Share.shareXFiles([XFile(file.path)], text: 'Match export');
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.match;
    final winnerName = m.winnerTeamId == null
        ? null
        : (m.winnerTeamId == 'teamA' ? m.teamA.name : m.teamB.name);

    return Scaffold(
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
                        const Text(
                          'Match Result',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${m.teamA.name} vs ${m.teamB.name}',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.72),
                              fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  // Export as CSV — needs a watched rewarded ad.
                  Consumer(
                    builder: (ctx, ref, _) => Tooltip(
                      message: AppLocalizations.of(ctx)!.exportCsv,
                      child: GestureDetector(
                        onTap: () async {
                          final ok = ref
                                  .read(rewardsProvider)
                                  .contains(RewardKind.exportMatch) ||
                              await unlockWithAd(
                                  ctx, ref, RewardKind.exportMatch);
                          if (ok && mounted) await _exportCsv();
                        },
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.download_rounded,
                              color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                  ),
                  GestureDetector(
                    key: _shareButtonKey,
                    onTap: _isSharing ? null : _shareScorecard,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: _isSharing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.share_rounded,
                              color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ),

            // ── Scrollable ─────────────────────────────────────────
            Expanded(
              child: RepaintBoundary(
              key: _scorecardKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Tie (clean-sweep chase) — a rematch is needed.
                  if (m.isTie) _TieBanner(match: m),

                  // Winner banner
                  if (winnerName != null)
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.6, end: 1.0),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.elasticOut,
                      builder: (context, scale, child) =>
                          Transform.scale(scale: scale, child: child),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFFF59E0B),
                              Color(0xFFFFCA28)
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFF59E0B)
                                  .withValues(alpha: 0.4),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('🏆',
                                style: TextStyle(fontSize: 32)),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Winner!',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  winnerName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 16),

                  // Score comparison
                  Row(
                    children: [
                      Expanded(
                        child: _FinalScoreCard(
                          team: m.teamA,
                          score: m.teamAScore,
                          isWinner: m.winnerTeamId == 'teamA',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _FinalScoreCard(
                          team: m.teamB,
                          score: m.teamBScore,
                          isWinner: m.winnerTeamId == 'teamB',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Players
                  _SectionHeader(label: 'Teams'),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _TeamRoster(
                          team: m.teamA,
                          playerPoints: _playerPoints(m, widget.events, 'teamA'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _TeamRoster(
                          team: m.teamB,
                          playerPoints: _playerPoints(m, widget.events, 'teamB'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Ball-by-ball
                  _SectionHeader(
                    label: 'Ball-by-ball (${widget.events.length} balls)',
                  ),
                  const SizedBox(height: 10),
                  if (widget.events.isEmpty)
                    Text('No events recorded',
                        style: TextStyle(
                            color: AppTheme.muted, fontSize: 13))
                  else
                    ...widget.events.map((e) => _BallRow(event: e, match: m)),
                ],
              ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Helpers ─────────────────────────────────────────────────────────────

/// Returns true if Team A was batting during [inningsNum], working backwards
/// from the final match state.
bool _teamAWasBatting(MatchEntity match, int inningsNum) {
  final diff = match.innings - inningsNum;
  final teamABattingNow = match.battingTeamId == 'teamA';
  return diff.isEven ? teamABattingNow : !teamABattingNow;
}

/// Points scored by each player index of [teamId], derived from events.
Map<int, int> _playerPoints(
    MatchEntity match, List<BallEvent> events, String teamId) {
  final result = <int, int>{};
  for (final e in events) {
    if (!e.teamPointAwarded) continue;
    final innings = e.innings ?? 1;
    final teamABatting = _teamAWasBatting(match, innings);
    if ((teamABatting ? 'teamA' : 'teamB') == teamId) {
      result[e.strikerPlayerIndex] =
          (result[e.strikerPlayerIndex] ?? 0) + 1;
    }
  }
  return result;
}

/// Player name for a ball event.
String _playerName(BallEvent event, MatchEntity match) {
  final innings = event.innings ?? 1;
  final team =
      _teamAWasBatting(match, innings) ? match.teamA : match.teamB;
  final idx = event.strikerPlayerIndex;
  return idx < team.players.length ? team.players[idx].name : 'Player ${idx + 1}';
}

/// Team name for a ball event.
String _teamNameForEvent(BallEvent event, MatchEntity match) {
  final innings = event.innings ?? 1;
  return _teamAWasBatting(match, innings) ? match.teamA.name : match.teamB.name;
}

// ── Widgets ──────────────────────────────────────────────────────────────

/// Shown when a game ended level under the clean-sweep chase. Standalone
/// matches get a "Play Rematch" button; tournament games are restarted from
/// the bracket (the tie game doesn't count towards the series).
class _TieBanner extends ConsumerStatefulWidget {
  const _TieBanner({required this.match});
  final MatchEntity match;

  @override
  ConsumerState<_TieBanner> createState() => _TieBannerState();
}

class _TieBannerState extends ConsumerState<_TieBanner> {
  bool _loading = false;

  Future<void> _rematch() async {
    final m = widget.match;
    setState(() => _loading = true);
    try {
      final match = await ref.read(matchRepositoryProvider).createMatch(
            createdBy: m.createdBy,
            teamA: m.teamA,
            teamB: m.teamB,
            teamAId: m.teamAId,
            teamBId: m.teamBId,
            cleanSweepRuleEnabled: m.cleanSweepRuleEnabled,
          );
      if (!mounted) return;
      context.pushReplacement('/match/${match.id}/toss');
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTournament = widget.match.fixtureId != null;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E5),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFB300).withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('🤝', style: TextStyle(fontSize: 26)),
              SizedBox(width: 10),
              Text(
                'Match Tied — Rematch',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFB7791F)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            isTournament
                ? 'The clean-sweep chase levelled the scores. Start the rematch from the tournament bracket — this game doesn’t count.'
                : 'The clean-sweep chase levelled the scores. Play a rematch to decide it.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: AppTheme.muted),
          ),
          if (!isTournament) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _loading ? null : _rematch,
                icon: _loading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.replay_rounded, color: Colors.white),
                label: const Text('Play Rematch',
                    style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB7791F),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FinalScoreCard extends StatelessWidget {
  const _FinalScoreCard(
      {required this.team,
      required this.score,
      required this.isWinner});
  final Team team;
  final int score;
  final bool isWinner;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isWinner ? AppTheme.primary : AppTheme.surface,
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
        children: [
          Text(
            team.name,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isWinner ? Colors.white : AppTheme.ink,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          Text(
            '$score',
            style: TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w900,
              color: isWinner ? Colors.white : AppTheme.ink,
              height: 1,
            ),
          ),
          Text(
            '/ ${AppConstants.pointsToWin}',
            style: TextStyle(
              fontSize: 13,
              color: isWinner
                  ? Colors.white.withValues(alpha: 0.65)
                  : AppTheme.muted,
            ),
          ),
          if (isWinner) ...[
            const SizedBox(height: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                '🏆 Winner',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TeamRoster extends StatelessWidget {
  const _TeamRoster({
    required this.team,
    required this.playerPoints,
  });
  final Team team;
  final Map<int, int> playerPoints;

  @override
  Widget build(BuildContext context) {
    final totalPts = playerPoints.values.fold(0, (a, b) => a + b);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.shield_outlined,
                  size: 14, color: AppTheme.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  team.name,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$totalPts pts',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...team.players.asMap().entries.map((e) {
            final pts = playerPoints[e.key] ?? 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 18,
                    child: Text(
                      '${e.key + 1}.',
                      style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.muted,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      e.value.name,
                      style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.ink,
                          fontWeight: FontWeight.w500),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (pts > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: const Color(0xFFF59E0B)
                                .withValues(alpha: 0.4)),
                      ),
                      child: Text(
                        '★ $pts',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFF59E0B),
                        ),
                      ),
                    )
                  else
                    const SizedBox(width: 28),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _BallRow extends StatelessWidget {
  const _BallRow({required this.event, required this.match});
  final BallEvent event;
  final MatchEntity match;

  @override
  Widget build(BuildContext context) {
    final nd = event.outcomeNotDefended;
    final name = _playerName(event, match);
    final team = _teamNameForEvent(event, match);
    final inningsNum = event.innings;

    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: nd
              ? AppTheme.surfaceAlt
              : const Color(0xFFFFCDD2),
        ),
      ),
      child: Row(
        children: [
          // Outcome icon
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: nd
                  ? AppTheme.primary.withValues(alpha: 0.1)
                  : AppTheme.live.withValues(alpha: 0.1),
            ),
            child: Center(
              child: Icon(
                nd ? Icons.check_rounded : Icons.shield_rounded,
                size: 17,
                color: nd ? AppTheme.primary : AppTheme.live,
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Player name + team + outcome
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 1),
                Text(
                  '$team  ·  ${nd ? 'Not defended' : 'Defended'}',
                  style: TextStyle(
                    fontSize: 11,
                    color: nd
                        ? AppTheme.primaryMid
                        : AppTheme.live,
                  ),
                ),
              ],
            ),
          ),

          // Badges
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (inningsNum != null)
                _MiniTag(
                  label: 'I$inningsNum',
                  color: AppTheme.muted,
                ),
              if (event.teamPointAwarded) ...[
                const SizedBox(width: 5),
                const _MiniTag(label: '★ Point', color: Color(0xFFF59E0B)),
              ],
              if (event.out) ...[
                const SizedBox(width: 5),
                _MiniTag(label: 'OUT', color: AppTheme.live),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  const _MiniTag({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(label,
          style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700)),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppTheme.muted,
        letterSpacing: 0.3,
      ),
    );
  }
}

// ── Match detail skeleton ─────────────────────────────────────────────────

class _MatchDetailSkeleton extends StatelessWidget {
  const _MatchDetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              height: 130,
              color: AppTheme.primary.withValues(alpha: 0.15),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Winner banner placeholder
                  ShimmerBox(
                      width: double.infinity, height: 56, radius: 14),
                  const SizedBox(height: 20),
                  // Section header
                  ShimmerLine(width: 80, height: 13),
                  const SizedBox(height: 12),
                  // Team card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: List.generate(
                        4,
                        (i) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              ShimmerBox(
                                  width: 26, height: 26, radius: 13),
                              const SizedBox(width: 10),
                              const Expanded(
                                  child: ShimmerLine(height: 14)),
                              const SizedBox(width: 10),
                              ShimmerBox(
                                  width: 28, height: 22, radius: 20),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ShimmerLine(width: 100, height: 13),
                  const SizedBox(height: 12),
                  // Ball rows
                  ...List.generate(
                    6,
                    (_) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          ShimmerBox(width: 32, height: 32, radius: 8),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: const [
                                ShimmerLine(height: 13),
                                SizedBox(height: 6),
                                ShimmerLine(width: 140, height: 11),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          ShimmerBox(width: 40, height: 20, radius: 20),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
