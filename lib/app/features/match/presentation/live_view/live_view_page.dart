import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../sponsor/sponsor.dart';

import '../../../../../l10n/app_localizations.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/l10n/point_names.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/ball_event.dart';
import '../../domain/entities/match_entity.dart';
import '../../domain/entities/match_status.dart';
import '../../domain/entities/player.dart';
import '../../domain/point_progress.dart';
import '../../infra/providers/match_providers.dart';
import '../../../../core/share/whatsapp_share.dart';
import '../widgets/ball_grid_tab.dart';
import '../../domain/entities/match_format.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Palette
// ─────────────────────────────────────────────────────────────────────────────
const _kHdrTop = Color(0xFF071F10);
const _kHdrBot = Color(0xFF1A4D2E);
const _kGreen = Color(0xFF22C55E);
const _kGreenDk = Color(0xFF16A34A);
const _kRed = Color(0xFFEF4444);
const _kGold = Color(0xFFF59E0B);
const _kSlate = Color(0xFF94A3B8);
const _kCard = Colors.white;

// ─────────────────────────────────────────────────────────────────────────────
// Per-player stat model
// ─────────────────────────────────────────────────────────────────────────────
class _PStat {
  const _PStat({
    required this.player,
    required this.index,
    required this.ballsFaced,
    required this.notDefended,
    required this.defended,
    required this.ptsContributed,
    required this.statusLabel,
    required this.consecutive,
  });
  final Player player;
  final int index;
  final int ballsFaced;
  final int notDefended;
  final int defended;
  final int ptsContributed;
  final String statusLabel; // 'striker' | 'out' | 'waiting' | 'done'
  final int consecutive;

  bool get isStriker => statusLabel == 'striker';
  bool get isOut => statusLabel == 'out';
  bool get isWaiting => statusLabel == 'waiting';
}

List<_PStat> _buildStats({
  required List<Player> players,
  required int targetInnings,
  required List<BallEvent> events,
  required MatchEntity match,
  required bool isCurrentBatting,
}) {
  return List.generate(players.length, (idx) {
    final pe = events
        .where((e) =>
            (e.innings ?? 1) == targetInnings && e.strikerPlayerIndex == idx)
        .toList();
    final ballsFaced = pe.length;
    final notDef = pe.where((e) => e.outcomeNotDefended).length;
    final def = pe.where((e) => !e.outcomeNotDefended).length;
    final pts = pe.where((e) => e.teamPointAwarded).length;

    String statusLabel;
    int consec = 0;

    if (isCurrentBatting) {
      final dc = match.defendedCountByPlayerIndex[idx] ?? 0;
      consec = match.consecutiveNotDefendedByPlayerIndex[idx] ?? 0;
      if (dc >= AppConstants.defendedCountForOut) {
        statusLabel = 'out';
      } else if (idx == match.currentStrikerIndex) {
        statusLabel = 'striker';
      } else if (idx > match.currentStrikerIndex) {
        statusLabel = 'waiting';
      } else {
        statusLabel = 'done';
      }
    } else {
      if (ballsFaced == 0) {
        statusLabel = 'waiting';
      } else if (def >= AppConstants.defendedCountForOut) {
        statusLabel = 'out';
      } else {
        statusLabel = 'done';
      }
    }

    return _PStat(
      player: players[idx],
      index: idx,
      ballsFaced: ballsFaced,
      notDefended: notDef,
      defended: def,
      ptsContributed: pts,
      statusLabel: statusLabel,
      consecutive: consec,
    );
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Entry widget
// ─────────────────────────────────────────────────────────────────────────────
class LiveViewPage extends ConsumerWidget {
  const LiveViewPage({super.key, required this.matchId});
  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mAsync = ref.watch(matchStreamProvider(matchId));
    final eAsync = ref.watch(matchEventsStreamProvider(matchId));
    // Register presence
    ref.watch(spectatorPresenceProvider(matchId));
    return mAsync.when(
      data: (match) {
        if (match == null) {
          return const Scaffold(
              body: Center(child: Text('Match not found')));
        }
        return eAsync.when(
          data: (events) => _Body(match: match, events: events, matchId: matchId),
          loading: () => const _Loader(),
          error: (e, _) =>
              Scaffold(body: Center(child: Text('Error: $e'))),
        );
      },
      loading: () => const _Loader(),
      error: (e, _) =>
          Scaffold(body: Center(child: Text('Error: $e'))),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Main body – owns TabController
// ─────────────────────────────────────────────────────────────────────────────
class _Body extends ConsumerStatefulWidget {
  const _Body({required this.match, required this.events, required this.matchId});
  final MatchEntity match;
  final List<BallEvent> events;
  final String matchId;

  @override
  ConsumerState<_Body> createState() => _BodyState();
}

class _BodyState extends ConsumerState<_Body> with SingleTickerProviderStateMixin {
  late final TabController _tab;
  final _scorecardKey = GlobalKey();
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  /// Marks the match public and shares the read-only web live-score URL —
  /// the link anyone (no app, no sign-in) can open to watch the score update.
  Future<void> _shareLiveLink({bool whatsApp = false}) async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    final box = context.findRenderObject() as RenderBox?;
    final origin = (box != null && box.hasSize)
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    try {
      await ref.read(matchRepositoryProvider).setMatchPublic(widget.matchId);
      final url = AppConstants.liveScoreUrl(widget.matchId);
      final text =
          'Watch ${widget.match.teamA.name} vs ${widget.match.teamB.name} live:\n$url';
      if (whatsApp) {
        await shareOnWhatsApp(text);
      } else {
        await Share.share(
          text,
          subject: 'Live score',
          sharePositionOrigin: origin,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not share: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  Future<void> _shareScorecard() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    // iOS requires an anchor rect for the share sheet; compute it before any
    // awaits so we never read `context` across an async gap.
    final box = context.findRenderObject() as RenderBox?;
    final origin = (box != null && box.hasSize)
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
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
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Match scorecard',
        sharePositionOrigin: origin,
      );
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.match;
    final events = widget.events;
    final isPaused = m.status.value == MatchStatusEnum.paused;
    final isLive = m.status.value == MatchStatusEnum.innings1 ||
        m.status.value == MatchStatusEnum.innings2 ||
        isPaused;
    final isFinished = m.status.value == MatchStatusEnum.completed;
    final spectatorCount = ref.watch(spectatorCountProvider(widget.matchId)).valueOrNull ?? 0;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: SafeArea(
        child: Column(
          children: [
            _Header(
              match: m,
              events: events,
              isLive: isLive,
              isFinished: isFinished,
              isPaused: isPaused,
              spectatorCount: spectatorCount,
              onShareLink: _shareLiveLink,
              onShareWhatsApp: () => _shareLiveLink(whatsApp: true),
              onShareImage: _shareScorecard,
              isSharing: _isSharing,
              tab: _tab,
            ),
            Expanded(
              child: TabBarView(
                controller: _tab,
                children: [
                  _LiveTab(match: m, events: events),
                  RepaintBoundary(
                    key: _scorecardKey,
                    child: _ScorecardTab(match: m, events: events),
                  ),
                  BallGridTab(match: m, events: events),
                ],
              ),
            ),
            const SponsorStrip(margin: EdgeInsets.fromLTRB(12, 0, 12, 8)),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Header  (gradient + scores + tab bar)
// ─────────────────────────────────────────────────────────────────────────────
class _Header extends StatelessWidget {
  const _Header({
    required this.match,
    required this.events,
    required this.isLive,
    required this.isFinished,
    required this.isPaused,
    required this.spectatorCount,
    required this.onShareLink,
    required this.onShareWhatsApp,
    required this.onShareImage,
    required this.isSharing,
    required this.tab,
  });
  final MatchEntity match;
  final List<BallEvent> events;
  final bool isLive;
  final bool isFinished;
  final bool isPaused;
  final int spectatorCount;
  final VoidCallback onShareLink;
  final VoidCallback onShareWhatsApp;
  final VoidCallback onShareImage;
  final bool isSharing;
  final TabController tab;

  @override
  Widget build(BuildContext context) {
    final m = match;
    final isBattingA = m.battingTeamId == 'teamA';
    final battingScore = isBattingA ? m.teamAScore : m.teamBScore;
    final needsMore = (AppConstants.pointsToWin - battingScore)
        .clamp(0, AppConstants.pointsToWin);
    final totalBalls =
        events.where((e) => (e.innings ?? 1) == m.innings).length;
    // 1-indexed ball-within-the-current-point for whoever is striking now —
    // the streak resets to 0 after every scored point or a defended out.
    final currentBallInPoint = m.battingTeamId != null
        ? (m.consecutiveNotDefendedByPlayerIndex[m.currentStrikerIndex] ?? 0) +
            1
        : null;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_kHdrTop, _kHdrBot],
        ),
      ),
      child: Column(
        children: [
          // ── Nav ─────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => context.pop(),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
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
                      const Text(
                        'ஓணப்பந்து',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2,
                        ),
                      ),
                      Text(
                        isFinished
                            ? 'Match Completed'
                            : m.format == MatchFormat.murai
                                ? 'Murai ${(m.innings + 1) ~/ 2} of ${m.muraiCount ?? 5} · $totalBalls balls'
                                : 'Innings ${m.innings} · $totalBalls balls',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.55),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                // Share button — public live link, or a scorecard image.
                PopupMenuButton<String>(
                  enabled: !isSharing,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  onSelected: (val) {
                    if (val == 'link') onShareLink();
                    if (val == 'whatsapp') onShareWhatsApp();
                    if (val == 'image') onShareImage();
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'whatsapp',
                      child: Row(children: [
                        Icon(Icons.chat_rounded,
                            size: 18, color: Colors.green.shade700),
                        const SizedBox(width: 8),
                        const Text('Share on WhatsApp'),
                      ]),
                    ),
                    PopupMenuItem(
                      value: 'link',
                      child: Row(children: [
                        Icon(Icons.public_rounded,
                            size: 18, color: AppTheme.ink),
                        SizedBox(width: 8),
                        Text('Share live link'),
                      ]),
                    ),
                    PopupMenuItem(
                      value: 'image',
                      child: Row(children: [
                        Icon(Icons.image_outlined,
                            size: 18, color: AppTheme.ink),
                        SizedBox(width: 8),
                        Text('Share scorecard image'),
                      ]),
                    ),
                  ],
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: isSharing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.share_rounded,
                            color: Colors.white, size: 18),
                  ),
                ),
                const SizedBox(width: 6),
                if (spectatorCount > 0)
                  Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.remove_red_eye_rounded,
                            color: Colors.white70, size: 12),
                        const SizedBox(width: 4),
                        Text(
                          AppLocalizations.of(context)!.watchCount(spectatorCount),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (isPaused)
                  _Pill(label: 'PAUSED', color: Colors.amber)
                else if (isLive)
                  const _PulsingLiveBadge()
                else if (isFinished)
                  _Pill(label: 'FINAL', color: _kGold),
              ],
            ),
          ),

          // ── Paused banner ────────────────────────────────────────
          if (isPaused)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: Colors.amber.shade700,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.pause_circle_outline_rounded, color: Colors.white, size: 16),
                  SizedBox(width: 6),
                  Text(
                    'PAUSED',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),

          // ── Innings 2 target banner ──────────────────────────────
          if (m.innings >= 2 &&
              m.battingTeamId != null &&
              m.format != MatchFormat.murai)
            _TargetBanner(match: m),

          const SizedBox(height: 18),

          // ── Score row ────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: _ScoreBlock(
                    team: m.teamA,
                    score: m.teamAScore,
                    isBatting: m.battingTeamId == 'teamA',
                    ballInPoint: m.battingTeamId == 'teamA'
                        ? currentBallInPoint
                        : null,
                    alignRight: false,
                  ),
                ),
                _VsDivider(innings: m.innings),
                Expanded(
                  child: _ScoreBlock(
                    team: m.teamB,
                    score: m.teamBScore,
                    isBatting: m.battingTeamId == 'teamB',
                    ballInPoint: m.battingTeamId == 'teamB'
                        ? currentBallInPoint
                        : null,
                    alignRight: true,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ── Info pills ───────────────────────────────────────────
          if (m.battingTeamId != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _InfoPill(
                      icon: Icons.person_off_rounded,
                      label: '${m.outsCount}/${AppConstants.playersPerTeam} out'),
                  const SizedBox(width: 8),
                  _InfoPill(
                      icon: Icons.sports_cricket_rounded,
                      label: '$totalBalls balls'),
                  const SizedBox(width: 8),
                  _InfoPill(
                    icon: Icons.flag_rounded,
                    label: needsMore > 0
                        ? 'Need $needsMore more'
                        : '🎯 Target hit!',
                    highlight: needsMore <= 2 && needsMore > 0,
                  ),
                ],
              ),
            ),

          const SizedBox(height: 14),

          // ── Tab bar ──────────────────────────────────────────────
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TabBar(
              controller: tab,
              indicator: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white.withValues(alpha: 0.45),
              labelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              tabs: const [
                Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.bolt_rounded, size: 16),
                      SizedBox(width: 6),
                      Text('Live View'),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.table_chart_rounded, size: 16),
                      SizedBox(width: 6),
                      Text('Scorecard'),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.grid_view_rounded, size: 16),
                      SizedBox(width: 6),
                      Text('Balls'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tab 1 – Live detail
// ─────────────────────────────────────────────────────────────────────────────
class _LiveTab extends StatelessWidget {
  const _LiveTab({required this.match, required this.events});
  final MatchEntity match;
  final List<BallEvent> events;

  @override
  Widget build(BuildContext context) {
    final m = match;
    final battingId = m.battingTeamId;

    if (battingId == null) {
      return const Center(
        child: Text('Match not started yet',
            style: TextStyle(color: _kSlate, fontSize: 14)),
      );
    }

    final battingTeam = m.teamAOrB(battingId);
    final currentInningsEvents =
        events.where((e) => (e.innings ?? 1) == m.innings).toList();
    final recentBalls = currentInningsEvents.reversed.take(8).toList().reversed.toList();
    final striker = battingTeam.players[m.currentStrikerIndex];
    final consecutive =
        m.consecutiveNotDefendedByPlayerIndex[m.currentStrikerIndex] ?? 0;

    final battingStats = _buildStats(
      players: battingTeam.players,
      targetInnings: m.innings,
      events: events,
      match: m,
      isCurrentBatting: true,
    );

    // Which of the 7 named points the batting team is chasing right now.
    final l = AppLocalizations.of(context)!;
    final battingScore = battingId == 'teamA' ? m.teamAScore : m.teamBScore;
    final currentPointNumber = battingScore + 1;
    final currentPointName = chasingPointName(l, battingScore);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
      children: [
        // ── Match winner banner ──────────────────────────────────
        if (m.winnerTeamId != null) ...[
          _WinnerBanner(
              winnerName: m.teamAOrB(m.winnerTeamId!).name,
              teamAScore: m.teamAScore,
              teamBScore: m.teamBScore),
          const SizedBox(height: 16),
        ],

        // ── Current striker ──────────────────────────────────────
        _SectionLabel(
          icon: Icons.bolt_rounded,
          label: 'NOW SHOOTING',
          color: _kGreen,
          trailing: currentPointName != null
              ? 'Point $currentPointNumber · $currentPointName'
              : null,
        ),
        const SizedBox(height: 8),
        _StrikerCard(
          player: striker,
          number: m.currentStrikerIndex + 1,
          consecutive: consecutive,
          teamName: battingTeam.name,
          stats: battingStats[m.currentStrikerIndex],
          pointNumber: currentPointNumber,
          pointName: currentPointName,
        ),
        const SizedBox(height: 20),

        // ── Recent balls ─────────────────────────────────────────
        _SectionLabel(
            icon: Icons.sports_cricket_rounded,
            label: 'LAST ${recentBalls.length} BALLS'),
        const SizedBox(height: 10),
        _OverDisplay(balls: recentBalls),
        const SizedBox(height: 20),

        // ── Batting lineup ───────────────────────────────────────
        _SectionLabel(
          icon: Icons.people_rounded,
          label: '${battingTeam.name.toUpperCase()} LINEUP',
          trailing: currentPointName != null
              ? 'Chasing $currentPointName'
              : null,
        ),
        const SizedBox(height: 10),
        _LineupGrid(stats: battingStats),
        const SizedBox(height: 20),

        // ── Point-by-point breakdown ─────────────────────────────
        _SectionLabel(
            icon: Icons.timeline_rounded,
            label: 'POINT BY POINT',
            trailing: currentInningsEvents.isEmpty
                ? null
                : '${currentInningsEvents.length} balls'),
        const SizedBox(height: 10),
        if (currentInningsEvents.isEmpty)
          _EmptyFeed()
        else
          ...groupByPoint(
                  currentInningsEvents, battingTeam.players.map((p) => p.name).toList())
              .reversed
              .map((g) => _PointGroupCard(
                    group: g,
                    pointLabel: pointName(l, g.pointNumber),
                    isCurrent: g.pointNumber == currentPointNumber && !g.scored,
                  )),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tab 2 – Scorecard
// ─────────────────────────────────────────────────────────────────────────────
class _ScorecardTab extends StatelessWidget {
  const _ScorecardTab({required this.match, required this.events});
  final MatchEntity match;
  final List<BallEvent> events;

  @override
  Widget build(BuildContext context) {
    final m = match;

    // Determine batting innings per team
    int? teamAInnings;
    int? teamBInnings;
    if (m.battingTeamId == 'teamA') {
      teamAInnings = m.innings;
      if (m.innings > 1) teamBInnings = m.innings - 1;
    } else if (m.battingTeamId == 'teamB') {
      teamBInnings = m.innings;
      if (m.innings > 1) teamAInnings = m.innings - 1;
    }

    final teamAStats = teamAInnings != null
        ? _buildStats(
            players: m.teamA.players,
            targetInnings: teamAInnings,
            events: events,
            match: m,
            isCurrentBatting: m.battingTeamId == 'teamA',
          )
        : null;

    final teamBStats = teamBInnings != null
        ? _buildStats(
            players: m.teamB.players,
            targetInnings: teamBInnings,
            events: events,
            match: m,
            isCurrentBatting: m.battingTeamId == 'teamB',
          )
        : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
      children: [
        // ── Winner banner ────────────────────────────────────────
        if (m.winnerTeamId != null) ...[
          _WinnerBanner(
            winnerName: m.teamAOrB(m.winnerTeamId!).name,
            teamAScore: m.teamAScore,
            teamBScore: m.teamBScore,
          ),
          const SizedBox(height: 16),
        ],

        // ── Team A card ──────────────────────────────────────────
        _ScorecardCard(
          teamName: m.teamA.name,
          score: m.teamAScore,
          isBatting: m.battingTeamId == 'teamA',
          inningsNum: teamAInnings,
          stats: teamAStats,
        ),
        const SizedBox(height: 14),

        // ── Team B card ──────────────────────────────────────────
        _ScorecardCard(
          teamName: m.teamB.name,
          score: m.teamBScore,
          isBatting: m.battingTeamId == 'teamB',
          inningsNum: teamBInnings,
          stats: teamBStats,
        ),
        const SizedBox(height: 14),

        // ── Legend ───────────────────────────────────────────────
        _Legend(),
        // Sponsor appears in the shared scorecard image too.
        const SponsorStrip(margin: EdgeInsets.only(top: 14)),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Scorecard card  (header + table for one team)
// ─────────────────────────────────────────────────────────────────────────────
class _ScorecardCard extends StatelessWidget {
  const _ScorecardCard({
    required this.teamName,
    required this.score,
    required this.isBatting,
    required this.inningsNum,
    required this.stats,
  });
  final String teamName;
  final int score;
  final bool isBatting;
  final int? inningsNum;
  final List<_PStat>? stats;

  @override
  Widget build(BuildContext context) {
    final accentColor = isBatting ? _kGreenDk : _kSlate;
    final hasBatted = inningsNum != null;
    final totalBalls = stats?.fold(0, (s, p) => s + p.ballsFaced) ?? 0;
    final totalNd = stats?.fold(0, (s, p) => s + p.notDefended) ?? 0;
    final totalPts = stats?.fold(0, (s, p) => s + p.ptsContributed) ?? 0;
    final outsCount = stats?.where((p) => p.isOut).length ?? 0;

    return Container(
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Card header ──────────────────────────────────────────
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.07),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
              border: Border(
                bottom: BorderSide(
                  color: accentColor.withValues(alpha: 0.12),
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        accentColor,
                        accentColor.withValues(alpha: 0.6),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      teamName.isNotEmpty
                          ? teamName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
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
                      Text(
                        teamName,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.ink,
                        ),
                      ),
                      Text(
                        hasBatted
                            ? 'Innings $inningsNum · $outsCount/${AppConstants.playersPerTeam} out'
                            : isBatting
                                ? 'Currently batting'
                                : 'Yet to bat',
                        style: TextStyle(
                          fontSize: 11,
                          color: accentColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$score',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        color: accentColor,
                        height: 1,
                      ),
                    ),
                    Text(
                      '/ ${AppConstants.pointsToWin}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: _kSlate,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ── Not batted yet ───────────────────────────────────────
          if (!hasBatted)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.hourglass_empty_rounded,
                      size: 16, color: _kSlate.withValues(alpha: 0.6)),
                  const SizedBox(width: 8),
                  Text(
                    isBatting ? 'Innings in progress…' : 'This team bats next',
                    style: const TextStyle(
                      color: _kSlate,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            // ── Column header row ──────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              color: AppTheme.fill,
              child: Row(
                children: const [
                  SizedBox(
                    width: 26,
                    child: Text('#',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _kSlate)),
                  ),
                  Expanded(
                    child: Text('PLAYER',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _kSlate)),
                  ),
                  _ColHeader('STATUS', width: 70),
                  _ColHeader('BALLS', width: 42),
                  _ColHeader('N/D', width: 36),
                  _ColHeader('PTS', width: 36),
                ],
              ),
            ),

            // ── Player rows ────────────────────────────────────────
            if (stats != null)
              ...stats!.asMap().entries.map((e) => _ScorecardRow(
                    stat: e.value,
                    isLast: e.key == stats!.length - 1,
                  )),

            // ── Totals row ─────────────────────────────────────────
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.05),
                border: Border(
                  top: BorderSide(color: accentColor.withValues(alpha: 0.15)),
                ),
                borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(18)),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 26),
                  Expanded(
                    child: Text(
                      'TOTAL',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 70,
                    child: Text(
                      '$outsCount out',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: outsCount == AppConstants.playersPerTeam
                            ? _kRed
                            : _kSlate,
                      ),
                    ),
                  ),
                  _TotalCell(value: '$totalBalls', width: 42),
                  _TotalCell(value: '$totalNd', width: 36),
                  _TotalCell(value: '$totalPts', width: 36, highlight: true),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Scorecard row
// ─────────────────────────────────────────────────────────────────────────────
class _ScorecardRow extends StatelessWidget {
  const _ScorecardRow({required this.stat, required this.isLast});
  final _PStat stat;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final s = stat;
    final Color statusColor;
    final String statusText;
    final IconData statusIcon;

    if (s.isStriker) {
      statusColor = _kGreenDk;
      statusText = 'BATTING';
      statusIcon = Icons.bolt_rounded;
    } else if (s.isOut) {
      statusColor = _kRed;
      statusText = 'OUT';
      statusIcon = Icons.cancel_rounded;
    } else if (s.isWaiting) {
      statusColor = _kSlate;
      statusText = 'WAITING';
      statusIcon = Icons.schedule_rounded;
    } else {
      statusColor = AppTheme.primary;
      statusText = 'DONE';
      statusIcon = Icons.check_circle_rounded;
    }

    return Container(
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(
                bottom: BorderSide(color: AppTheme.fill)),
        color: s.isStriker
            ? _kGreenDk.withValues(alpha: 0.04)
            : Colors.transparent,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          // Number
          SizedBox(
            width: 26,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: statusColor.withValues(alpha: 0.1),
              ),
              child: Center(
                child: Text(
                  '${s.index + 1}',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ),
          ),

          // Player name
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.player.name,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: s.isStriker ? FontWeight.w700 : FontWeight.w500,
                    color: s.isWaiting
                        ? _kSlate
                        : AppTheme.ink,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                if (s.isStriker && s.consecutive > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(
                      children: List.generate(
                        AppConstants.consecutiveForPoint,
                        (i) => Padding(
                          padding: const EdgeInsets.only(right: 3),
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i < s.consecutive
                                  ? _kGreen
                                  : _kSlate.withValues(alpha: 0.3),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Status chip
          SizedBox(
            width: 70,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(statusIcon, size: 12, color: statusColor),
                const SizedBox(width: 3),
                Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ),

          // Balls
          _StatCell(
            value: s.isWaiting ? '—' : '${s.ballsFaced}',
            width: 42,
            dim: s.isWaiting,
          ),

          // N/D
          _StatCell(
            value: s.isWaiting ? '—' : '${s.notDefended}',
            width: 36,
            dim: s.isWaiting,
            color: s.notDefended > 0 && !s.isWaiting ? _kGreen : null,
          ),

          // Points
          _StatCell(
            value: s.isWaiting ? '—' : '${s.ptsContributed}',
            width: 36,
            dim: s.isWaiting,
            color: s.ptsContributed > 0 ? _kGold : null,
            bold: s.ptsContributed > 0,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Striker card (Live tab)
// ─────────────────────────────────────────────────────────────────────────────
class _StrikerCard extends StatelessWidget {
  const _StrikerCard({
    required this.player,
    required this.number,
    required this.consecutive,
    required this.teamName,
    required this.stats,
    this.pointNumber,
    this.pointName,
  });
  final Player player;
  final int number;
  final int consecutive;
  final String teamName;
  final _PStat stats;

  /// The named point (1..7) this striker's team is currently chasing.
  final int? pointNumber;
  final String? pointName;

  @override
  Widget build(BuildContext context) {
    final needMore = AppConstants.consecutiveForPoint - consecutive;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: _kGreenDk.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(color: _kGreenDk.withValues(alpha: 0.15)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [_kGreenDk, _kGreen],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Center(
                  child: Text(
                    player.name.isNotEmpty
                        ? player.name[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -2,
                right: -2,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: _kGold,
                  ),
                  child: Center(
                    child: Text(
                      '#$number',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        player.name,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.ink,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _kGreenDk,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.bolt_rounded,
                              color: Colors.white, size: 12),
                          SizedBox(width: 3),
                          Text('STRIKER',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              )),
                        ],
                      ),
                    ),
                  ],
                ),
                Text(
                  teamName,
                  style: const TextStyle(
                    fontSize: 11,
                    color: _kSlate,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (pointName != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: _kGold.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: _kGold.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      '🎯 Point $pointNumber · $pointName',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFB7791F),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),

                // Consecutive streak
                Row(
                  children: [
                    Text(
                      'Ball ${consecutive + 1}/${AppConstants.consecutiveForPoint} · ',
                      style: const TextStyle(
                          fontSize: 12,
                          color: _kSlate,
                          fontWeight: FontWeight.w600),
                    ),
                    Row(
                      children: List.generate(
                        AppConstants.consecutiveForPoint,
                        (i) => Padding(
                          padding: const EdgeInsets.only(right: 5),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i < consecutive
                                  ? _kGreen
                                  : _kSlate.withValues(alpha: 0.2),
                              boxShadow: i < consecutive
                                  ? [
                                      BoxShadow(
                                        color: _kGreen.withValues(alpha: 0.5),
                                        blurRadius: 6,
                                      )
                                    ]
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      consecutive == 0
                          ? 'Need 3 for point'
                          : needMore == 1
                              ? '1 more for point!'
                              : '$needMore more for point',
                      style: TextStyle(
                        fontSize: 11,
                        color: consecutive >= 2 ? _kGold : _kSlate,
                        fontWeight: consecutive >= 2
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Mini stats row
                Row(
                  children: [
                    _MiniStat(
                        icon: Icons.sports_cricket_rounded,
                        label: '${stats.ballsFaced} balls'),
                    const SizedBox(width: 12),
                    _MiniStat(
                        icon: Icons.check_circle_outline_rounded,
                        label: '${stats.notDefended} not def',
                        color: _kGreenDk),
                    if (stats.ptsContributed > 0) ...[
                      const SizedBox(width: 12),
                      _MiniStat(
                          icon: Icons.star_rounded,
                          label: '${stats.ptsContributed} pts',
                          color: _kGold),
                    ],
                  ],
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
// Over display  (recent balls)
// ─────────────────────────────────────────────────────────────────────────────
class _OverDisplay extends StatelessWidget {
  const _OverDisplay({required this.balls});
  final List<BallEvent> balls;

  @override
  Widget build(BuildContext context) {
    if (balls.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _kCard,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Center(
          child: Text('No balls yet',
              style: TextStyle(color: _kSlate, fontSize: 13)),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: balls.asMap().entries.map((entry) {
          final i = entry.key;
          final e = entry.value;
          return _BallDot(
            event: e,
            ballNumber: (e.ballIndex ?? i) + 1,
          );
        }).toList(),
      ),
    );
  }
}

class _BallDot extends StatelessWidget {
  const _BallDot({required this.event, required this.ballNumber});
  final BallEvent event;
  final int ballNumber;

  @override
  Widget build(BuildContext context) {
    final isNd = event.outcomeNotDefended;
    final isPt = event.teamPointAwarded;
    final isOut = event.out;

    final Color bg;
    final Color border;
    final Color text;
    final String label;

    if (isOut) {
      bg = _kRed.withValues(alpha: 0.12);
      border = _kRed.withValues(alpha: 0.5);
      text = _kRed;
      label = 'D';
    } else if (isPt) {
      bg = _kGold.withValues(alpha: 0.15);
      border = _kGold.withValues(alpha: 0.6);
      text = _kGold;
      label = '★';
    } else if (isNd) {
      bg = _kGreen.withValues(alpha: 0.12);
      border = _kGreen.withValues(alpha: 0.4);
      text = _kGreenDk;
      label = 'N';
    } else {
      bg = _kRed.withValues(alpha: 0.08);
      border = _kRed.withValues(alpha: 0.3);
      text = _kRed;
      label = 'D';
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: bg,
            border: Border.all(color: border, width: 1.5),
            boxShadow: isPt
                ? [
                    BoxShadow(
                        color: _kGold.withValues(alpha: 0.3), blurRadius: 8)
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: text,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$ballNumber',
          style: const TextStyle(
            fontSize: 9,
            color: _kSlate,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Lineup grid (7 player circles)
// ─────────────────────────────────────────────────────────────────────────────
class _LineupGrid extends StatelessWidget {
  const _LineupGrid({required this.stats});
  final List<_PStat> stats;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: stats.map((s) => _PlayerDot(stat: s)).toList(),
      ),
    );
  }
}

class _PlayerDot extends StatelessWidget {
  const _PlayerDot({required this.stat});
  final _PStat stat;

  @override
  Widget build(BuildContext context) {
    final s = stat;
    final Color bg;
    final Color border;
    final Color textColor;
    final Widget? badge;

    if (s.isStriker) {
      bg = _kGreenDk;
      border = _kGreen;
      textColor = Colors.white;
      badge = null;
    } else if (s.isOut) {
      bg = _kRed.withValues(alpha: 0.08);
      border = _kRed.withValues(alpha: 0.4);
      textColor = _kRed;
      badge = const Icon(Icons.close_rounded, size: 8, color: _kRed);
    } else if (s.isWaiting) {
      bg = _kSlate.withValues(alpha: 0.07);
      border = _kSlate.withValues(alpha: 0.25);
      textColor = _kSlate;
      badge = null;
    } else {
      bg = AppTheme.primary.withValues(alpha: 0.08);
      border = AppTheme.primary.withValues(alpha: 0.25);
      textColor = AppTheme.primary;
      badge = Icon(Icons.check_rounded, size: 8, color: AppTheme.primary);
    }

    final initials = s.player.name.isNotEmpty
        ? s.player.name[0].toUpperCase()
        : '?';
    final shortName = s.player.name.split(' ').first;
    final displayName = shortName.length > 6
        ? '${shortName.substring(0, 5)}…'
        : shortName;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: bg,
                border: Border.all(
                  color: border,
                  width: s.isStriker ? 2.5 : 1.5,
                ),
                boxShadow: s.isStriker
                    ? [
                        BoxShadow(
                          color: _kGreen.withValues(alpha: 0.4),
                          blurRadius: 10,
                          spreadRadius: 1,
                        )
                      ]
                    : null,
              ),
              child: Center(
                child: s.isStriker
                    ? const Icon(Icons.bolt_rounded,
                        size: 18, color: Colors.white)
                    : Text(
                        initials,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                          decoration: s.isOut ? TextDecoration.lineThrough : null,
                        ),
                      ),
              ),
            ),
            if (badge != null)
              Positioned(
                bottom: -1,
                right: -1,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: s.isOut ? _kRed.withValues(alpha: 0.15) : AppTheme.primary.withValues(alpha: 0.15),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: Center(child: badge),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          displayName,
          style: TextStyle(
            fontSize: 9,
            color: s.isStriker
                ? _kGreenDk
                : s.isOut
                    ? _kRed.withValues(alpha: 0.7)
                    : _kSlate,
            fontWeight:
                s.isStriker ? FontWeight.w700 : FontWeight.w400,
          ),
          textAlign: TextAlign.center,
        ),
        if (!s.isWaiting && s.isStriker)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                AppConstants.consecutiveForPoint,
                (i) => Container(
                  width: 4,
                  height: 4,
                  margin: const EdgeInsets.only(right: 1),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < s.consecutive
                        ? _kGreen
                        : _kSlate.withValues(alpha: 0.25),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Point-by-point card — every ball contested for one named point, grouped so
// viewers can see who shot, which ball of the point it was, and how it ended.
// ─────────────────────────────────────────────────────────────────────────────
class _PointGroupCard extends StatelessWidget {
  const _PointGroupCard({
    required this.group,
    required this.pointLabel,
    required this.isCurrent,
  });
  final PointGroup group;
  final String pointLabel;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final scored = group.scored;
    final accent = scored
        ? _kGold
        : isCurrent
            ? _kGreenDk
            : _kSlate;
    final statusText = scored
        ? 'WON · ${group.scorerName}'
        : isCurrent
            ? 'IN PLAY'
            : 'PLAYED';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header — point number + name + status
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.08),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration:
                      BoxDecoration(color: accent, shape: BoxShape.circle),
                  child: Center(
                    child: Text(
                      '${group.pointNumber}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Point ${group.pointNumber} · $pointLabel',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: accent),
                  ),
                ),
                Text(
                  statusText,
                  style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: accent),
                ),
              ],
            ),
          ),
          // Ball rows
          for (var i = 0; i < group.balls.length; i++)
            _PointBallRow(
                ball: group.balls[i], isLast: i == group.balls.length - 1),
        ],
      ),
    );
  }
}

class _PointBallRow extends StatelessWidget {
  const _PointBallRow({required this.ball, required this.isLast});
  final PointBall ball;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final e = ball.event;
    final Color color;
    final IconData icon;
    final String outcome;
    final String ballLbl;

    if (e.out) {
      color = _kRed;
      icon = Icons.close_rounded;
      outcome = 'Defended — OUT';
      ballLbl = 'OUT';
    } else if (e.teamPointAwarded) {
      color = _kGold;
      icon = Icons.star_rounded;
      outcome = 'Point won!';
      ballLbl = 'Ball ${ball.progress.ballInPoint}';
    } else if (e.outcomeNotDefended) {
      color = _kGreenDk;
      icon = Icons.check_circle_rounded;
      outcome = 'Not defended';
      ballLbl = 'Ball ${ball.progress.ballInPoint}';
    } else {
      color = _kRed;
      icon = Icons.shield_rounded;
      outcome = 'Defended';
      ballLbl = '—';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(bottom: BorderSide(color: AppTheme.fill)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 10),
          SizedBox(
            width: 52,
            child: Text(
              ballLbl,
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w800, color: color),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ball.playerName,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink),
                ),
                Text(
                  outcome,
                  style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w600, color: color),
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
// Score block (header)
// ─────────────────────────────────────────────────────────────────────────────
class _ScoreBlock extends StatelessWidget {
  const _ScoreBlock({
    required this.team,
    required this.score,
    required this.isBatting,
    required this.alignRight,
    this.ballInPoint,
  });
  final dynamic team;
  final int score;
  final bool isBatting;
  final bool alignRight;

  /// 1-indexed ball-within-the-current-point, set only when this team
  /// ([isBatting]) is the one currently shooting.
  final int? ballInPoint;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final alpha = isBatting ? 1.0 : 0.45;
    final crossAxis =
        alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    // Batting team: the point they're chasing (score + 1). Defending team:
    // the last point they've already completed (from their own innings).
    final chasingName = isBatting ? chasingPointName(l, score) : null;
    final completedName = !isBatting ? completedPointName(l, score) : null;
    final pointNumber = isBatting ? score + 1 : score;

    return Column(
      crossAxisAlignment: crossAxis,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!alignRight && isBatting) ...[
              const Icon(Icons.sports_cricket_rounded,
                  color: _kGreen, size: 13),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                team.name,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: alpha),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
            if (alignRight && isBatting) ...[
              const SizedBox(width: 4),
              const Icon(Icons.sports_cricket_rounded,
                  color: _kGreen, size: 13),
            ],
          ],
        ),
        const SizedBox(height: 2),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          transitionBuilder: (child, anim) => ScaleTransition(
            scale: anim,
            child: FadeTransition(opacity: anim, child: child),
          ),
          child: Text(
            '$score',
            key: ValueKey(score),
            style: TextStyle(
              color: Colors.white.withValues(alpha: alpha),
              fontSize: 44,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
        ),
        const SizedBox(height: 2),
        // Progress dots
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(AppConstants.pointsToWin, (i) {
            final filled = i < score;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: filled ? 10 : 7,
              height: filled ? 10 : 7,
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled
                    ? (isBatting ? _kGreen : _kSlate)
                    : Colors.white.withValues(alpha: 0.12),
                boxShadow: filled && isBatting
                    ? [
                        BoxShadow(
                          color: _kGreen.withValues(alpha: 0.5),
                          blurRadius: 5,
                        )
                      ]
                    : null,
              ),
            );
          }),
        ),
        const SizedBox(height: 4),
        if (chasingName != null || completedName != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            margin: const EdgeInsets.only(bottom: 4),
            decoration: BoxDecoration(
              color: (isBatting ? _kGreen : Colors.white)
                  .withValues(alpha: isBatting ? 0.2 : 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Point $pointNumber · ${chasingName ?? completedName}',
              style: TextStyle(
                color: Colors.white.withValues(alpha: alpha),
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        Text(
          isBatting
              ? (ballInPoint != null
                  ? '🏏 Ball $ballInPoint/${AppConstants.consecutiveForPoint}'
                  : '🏏 Shooting')
              : '🛡️ Defending',
          style: TextStyle(
            color: Colors.white.withValues(alpha: alpha * 0.7),
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// VS divider
// ─────────────────────────────────────────────────────────────────────────────
class _VsDivider extends StatelessWidget {
  const _VsDivider({required this.innings});
  final int innings;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'VS',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.3),
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            'INN $innings',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Winner banner
// ─────────────────────────────────────────────────────────────────────────────
class _WinnerBanner extends StatelessWidget {
  const _WinnerBanner({
    required this.winnerName,
    required this.teamAScore,
    required this.teamBScore,
  });
  final String winnerName;
  final int teamAScore;
  final int teamBScore;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: _kGold.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          const Text('🏆', style: TextStyle(fontSize: 32)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'WINNER',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
                Text(
                  winnerName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '$teamAScore – $teamBScore',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Legend
// ─────────────────────────────────────────────────────────────────────────────
class _Legend extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.fill),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'LEGEND',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: _kSlate,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: const [
              _LegendItem(color: _kGreenDk, label: 'Not Defended (N/D)'),
              _LegendItem(color: _kRed, label: 'Defended (OUT)'),
              _LegendItem(color: _kGold, label: 'Team Point (PTS)'),
              _LegendItem(color: _kSlate, label: 'Balls Faced'),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '3 consecutive N/D = 1 Point  ·  1 Defended = OUT',
            style: TextStyle(
              fontSize: 10,
              color: _kSlate.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 5),
        Text(label,
            style: TextStyle(fontSize: 11, color: AppTheme.muted)),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Small reusable widgets
// ─────────────────────────────────────────────────────────────────────────────

class _PulsingLiveBadge extends StatefulWidget {
  const _PulsingLiveBadge();

  @override
  State<_PulsingLiveBadge> createState() => _PulsingLiveBadgeState();
}

class _PulsingLiveBadgeState extends State<_PulsingLiveBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _pulse = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (_, __) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: _kRed,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: _kRed.withValues(alpha: 0.3 + 0.3 * _pulse.value),
              blurRadius: 8 + 4 * _pulse.value,
            )
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.surface,
              ),
            ),
            const SizedBox(width: 5),
            const Text(
              'LIVE',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({
    required this.icon,
    required this.label,
    this.highlight = false,
  });
  final IconData icon;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: highlight ? 0.22 : 0.1),
        borderRadius: BorderRadius.circular(20),
        border: highlight
            ? Border.all(color: _kGold.withValues(alpha: 0.5))
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              size: 12,
              color: highlight ? _kGold : Colors.white.withValues(alpha: 0.7)),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: highlight ? _kGold : Colors.white.withValues(alpha: 0.75),
              fontSize: 11,
              fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.icon,
    required this.label,
    this.color = _kSlate,
    this.trailing,
  });
  final IconData icon;
  final String label;
  final Color color;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: color,
            letterSpacing: 0.5,
          ),
        ),
        if (trailing != null) ...[
          const Spacer(),
          Text(
            trailing!,
            style: const TextStyle(
              fontSize: 11,
              color: _kSlate,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.icon,
    required this.label,
    this.color = _kSlate,
  });
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 3),
        Text(label,
            style: TextStyle(
                fontSize: 11, color: color, fontWeight: FontWeight.w500)),
      ],
    );
  }
}

class _ColHeader extends StatelessWidget {
  const _ColHeader(this.text, {required this.width});
  final String text;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
            fontSize: 10, fontWeight: FontWeight.w700, color: _kSlate),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.value,
    required this.width,
    this.dim = false,
    this.color,
    this.bold = false,
  });
  final String value;
  final double width;
  final bool dim;
  final Color? color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Text(
        value,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
          color: dim
              ? _kSlate.withValues(alpha: 0.4)
              : color ?? AppTheme.ink,
        ),
      ),
    );
  }
}

class _TotalCell extends StatelessWidget {
  const _TotalCell({
    required this.value,
    required this.width,
    this.highlight = false,
  });
  final String value;
  final double width;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Text(
        value,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: highlight ? _kGold : AppTheme.ink,
        ),
      ),
    );
  }
}

class _EmptyFeed extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.fill),
      ),
      child: const Center(
        child: Text(
          'No balls recorded yet\nWaiting for first ball…',
          textAlign: TextAlign.center,
          style: TextStyle(color: _kSlate, fontSize: 13, height: 1.6),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Target banner (innings 2)
// ─────────────────────────────────────────────────────────────────────────────
class _TargetBanner extends StatefulWidget {
  const _TargetBanner({required this.match});
  final MatchEntity match;

  @override
  State<_TargetBanner> createState() => _TargetBannerState();
}

class _TargetBannerState extends State<_TargetBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _slide = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.match;
    final l = AppLocalizations.of(context)!;
    final battingScore = m.battingScore;
    final needed = AppConstants.pointsToWin - battingScore;
    final chasingTeamName = m.battingTeamId != null
        ? m.teamAOrB(m.battingTeamId!).name
        : '';

    return SlideTransition(
      position: _slide,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1565C0), Color(0xFF1976D2)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1565C0).withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.flag_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.chasingTeam(chasingTeamName),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    needed <= 0
                        ? 'Target reached!'
                        : l.targetBanner(needed),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'INN 2',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Loader extends StatelessWidget {
  const _Loader();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppTheme.primary),
            const SizedBox(height: 16),
            Text(
              'Loading live score…',
              style: TextStyle(color: _kSlate, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
