import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../domain/entities/ball_outcome.dart';
import '../../domain/entities/match_entity.dart';
import '../../domain/entities/match_status.dart';
import '../../infra/providers/match_providers.dart';
import 'live_scoring_notifier.dart';
import '../../../../core/widgets/broadcast_header.dart';
import '../../domain/entities/match_format.dart';

class LiveScoringPage extends ConsumerWidget {
  const LiveScoringPage({super.key, required this.matchId});
  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matchAsync = ref.watch(matchStreamProvider(matchId));
    final notifier = ref.watch(liveScoringNotifierProvider(matchId));
    return matchAsync.when(
      data: (match) {
        if (match == null) {
          return const Scaffold(body: Center(child: Text('Match not found')));
        }
        if (match.status.value == MatchStatusEnum.completed) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) context.pushReplacement('/match/$matchId/detail');
          });
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        return _ScorerBody(match: match, matchId: matchId, notifier: notifier);
      },
      loading: () => const Scaffold(body: _LiveScoringLoadingSkeleton()),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
    );
  }
}

/// Explains why a clean-sweep game hasn't ended: the sweeper holds the target,
/// and the chasing team gets one innings to match it (tie → rematch).
class _SweepChaseBanner extends StatelessWidget {
  const _SweepChaseBanner({
    required this.sweeperName,
    required this.chaserName,
    required this.target,
  });
  final String sweeperName;
  final String chaserName;
  final int target;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: const Color(0xFFB7791F),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      child: Row(
        children: [
          const Icon(Icons.bolt_rounded, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Clean sweep by $sweeperName! $chaserName needs $target to force a rematch, else $sweeperName wins.',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Main scorer body ────────────────────────────────────────────────────

class _ScorerBody extends ConsumerWidget {
  const _ScorerBody(
      {required this.match,
      required this.matchId,
      required this.notifier});
  final MatchEntity match;
  final String matchId;
  final AsyncValue<void> notifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctrl =
        ref.read(liveScoringNotifierProvider(matchId).notifier);
    final canScore = match.battingTeamId != null &&
        match.status.value != MatchStatusEnum.completed;
    final battingTeam = match.battingTeamId != null
        ? match.teamAOrB(match.battingTeamId!)
        : null;

    final isPaused = match.status.value == MatchStatusEnum.paused;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // ── Scoreboard header ───────────────────────────────────
            _ScoreboardHeader(match: match, matchId: matchId, ctrl: ctrl),

            // ── Clean-sweep chase banner ────────────────────────────
            if (match.sweepClinchedTeamId != null && battingTeam != null)
              _SweepChaseBanner(
                sweeperName:
                    match.teamAOrB(match.sweepClinchedTeamId!).name,
                chaserName: battingTeam.name,
                target: match.pointsToWin,
              ),

            // ── Scrollable content ──────────────────────────────────
            Expanded(
              child: ListView(
                padding:
                    const EdgeInsets.fromLTRB(16, 16, 16, 8),
                children: [
                  // Toss not completed yet — guide the user instead of showing
                  // an empty body.
                  if (battingTeam == null)
                    _TossPendingCard(matchId: matchId),

                  // Current striker card
                  if (battingTeam != null) ...[
                    _StrikerCard(match: match, battingTeamName: battingTeam.name),
                    const SizedBox(height: 16),
                    // All players
                    _SectionHeader(label: 'All Players — ${battingTeam.name}'),
                    const SizedBox(height: 8),
                    if (battingTeam.players.isEmpty)
                      // Match was created without a player roster (e.g. from
                      // tournament fixture before roster linking was added).
                      // Show numbered placeholders so scoring still works.
                      ...List.generate(AppConstants.playersPerTeam, (idx) {
                        final isOut = idx < match.currentStrikerIndex ||
                            (match.defendedCountByPlayerIndex[idx] ?? 0) >=
                                AppConstants.defendedCountForOut;
                        final isStriker = match.currentStrikerIndex == idx;
                        final totalConsecutive =
                            match.totalConsecutiveByPlayerIndex[idx] ?? 0;
                        return _PlayerRow(
                          playerName: 'Player ${idx + 1}',
                          playerNumber: idx + 1,
                          isStriker: isStriker,
                          isOut: isOut,
                          totalConsecutive: totalConsecutive,
                        );
                      })
                    else
                      ...battingTeam.players.asMap().entries.map((e) {
                        final idx = e.key;
                        final player = e.value;
                        final isOut = idx < match.currentStrikerIndex ||
                            (match.defendedCountByPlayerIndex[idx] ?? 0) >=
                                AppConstants.defendedCountForOut;
                        final isStriker = match.currentStrikerIndex == idx;
                        final totalConsecutive =
                            match.totalConsecutiveByPlayerIndex[idx] ?? 0;
                        return _PlayerRow(
                          playerName: player.name,
                          playerNumber: idx + 1,
                          isStriker: isStriker,
                          isOut: isOut,
                          totalConsecutive: totalConsecutive,
                        );
                      }),
                  ],

                  // Error
                  if (notifier.hasError) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        notifier.error.toString(),
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontSize: 13),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // ── Paused banner ───────────────────────────────────────
            if (isPaused)
              Container(
                width: double.infinity,
                color: Colors.amber.shade700,
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.pause_circle_filled, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      AppLocalizations.of(context)!.matchPaused,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),

            // ── Scoring buttons ─────────────────────────────────────
            if (canScore && !isPaused)
              _ScoringButtons(
                ctrl: ctrl,
                notifier: notifier,
                canUndo: ctrl.canUndo,
              ),
          ],
        ),
      ),
    );
  }
}

// ── Toss-pending state ───────────────────────────────────────────────────

/// Shown in the scorer body when the match has no batting team yet, i.e. the
/// toss has not been completed. Guides the user to the toss page instead of
/// leaving a blank screen.
class _TossPendingCard extends StatelessWidget {
  const _TossPendingCard({required this.matchId});
  final String matchId;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 32),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.surfaceAlt),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.bgLight,
            ),
            child: Icon(Icons.casino_rounded,
                color: AppTheme.primary, size: 32),
          ),
          const SizedBox(height: 16),
          Text(
            'Toss not done yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Complete the toss to choose who shoots first and start scoring.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => context.pushReplacement('/match/$matchId/toss'),
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: const Text('Go to Toss'),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Loading skeleton ─────────────────────────────────────────────────────

class _LiveScoringLoadingSkeleton extends StatelessWidget {
  const _LiveScoringLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return AppShimmer(
      child: Column(
        children: [
          // Header placeholder
          Container(
            height: 180,
            color: AppTheme.primary.withValues(alpha: 0.15),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Striker card skeleton
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ShimmerBox(width: 44, height: 44, radius: 12),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ShimmerLine(height: 16),
                                  SizedBox(height: 6),
                                  ShimmerLine(width: 120, height: 12),
                                ],
                              ),
                            ),
                            ShimmerBox(width: 64, height: 26, radius: 20),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            ShimmerLine(width: 90, height: 12),
                            const SizedBox(width: 12),
                            ...List.generate(
                              3,
                              (_) => const Padding(
                                padding: EdgeInsets.only(right: 7),
                                child: ShimmerBox(
                                    width: 24, height: 24, radius: 12),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ShimmerBox(width: double.infinity, height: 36, radius: 10),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  ShimmerLine(width: 140, height: 13),
                  const SizedBox(height: 10),
                  // Player rows
                  ...List.generate(
                    5,
                    (_) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          ShimmerBox(width: 26, height: 26, radius: 13),
                          const SizedBox(width: 10),
                          const Expanded(child: ShimmerLine(height: 14)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Button bar placeholder
          Container(
            color: AppTheme.surface,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Row(
              children: [
                Expanded(
                    child: ShimmerBox(
                        width: double.infinity, height: 80, radius: 16)),
                const SizedBox(width: 12),
                Expanded(
                    child: ShimmerBox(
                        width: double.infinity, height: 80, radius: 16)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Scoreboard ──────────────────────────────────────────────────────────

class _ScoreboardHeader extends StatelessWidget {
  const _ScoreboardHeader(
      {required this.match, required this.matchId, required this.ctrl});
  final MatchEntity match;
  final String matchId;
  final LiveScoringNotifier ctrl;

  Future<void> _shareLiveLink(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    // iOS requires an anchor rect for the share sheet; compute it before await.
    final box = context.findRenderObject() as RenderBox?;
    final origin = (box != null && box.hasSize)
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    try {
      final url = await ctrl.shareLiveLink();
      await Share.share(
        'Watch ${match.teamA.name} vs ${match.teamB.name} live:\n$url',
        subject: 'Live score',
        sharePositionOrigin: origin,
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Could not share: $e')));
    }
  }

  Widget _buildPauseMenu(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final isPaused = match.status.value == MatchStatusEnum.paused;
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert, color: Colors.white, size: 20),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: (val) {
        if (val == 'pause') ctrl.pauseMatch();
        if (val == 'resume') ctrl.resumeMatch();
        if (val == 'share') _shareLiveLink(context);
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 'share',
          child: Row(children: [
            Icon(Icons.public_rounded, size: 18, color: AppTheme.ink),
            SizedBox(width: 8),
            Text('Share live link'),
          ]),
        ),
        if (!isPaused)
          PopupMenuItem(
            value: 'pause',
            child: Row(children: [
              Icon(Icons.pause_rounded, size: 18, color: AppTheme.ink),
              const SizedBox(width: 8),
              Text(l.pauseMatch),
            ]),
          ),
        if (isPaused)
          PopupMenuItem(
            value: 'resume',
            child: Row(children: [
              Icon(Icons.play_arrow_rounded, size: 18, color: AppTheme.ink),
              const SizedBox(width: 8),
              Text(l.resumeMatch),
            ]),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return BroadcastHeader(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      child: Column(
        children: [
          // Top row: title + view button + pause menu
          Row(
            children: [
              Expanded(
                child: Text(
                  '${match.teamA.name}  vs  ${match.teamB.name}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              GestureDetector(
                onTap: () => context.push('/match/$matchId/view'),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.visibility_outlined,
                          color: Colors.white, size: 14),
                      const SizedBox(width: 4),
                      Text(AppLocalizations.of(context)!.liveView,
                          style: const TextStyle(color: Colors.white, fontSize: 12)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _buildPauseMenu(context),
            ],
          ),
          const SizedBox(height: 16),

          // Scores
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ScoreBlock(
                teamName: match.teamA.name,
                score: match.teamAScore,
                isBatting: match.battingTeamId == 'teamA',
              ),
              Column(
                children: [
                  const Text('—',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w300)),
                  Text(
                    match.format == MatchFormat.murai
                        ? 'Murai ${(match.innings + 1) ~/ 2}/${match.muraiCount ?? 5}'
                        : AppLocalizations.of(context)!.innings(match.innings),
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 11),
                  ),
                ],
              ),
              _ScoreBlock(
                teamName: match.teamB.name,
                score: match.teamBScore,
                isBatting: match.battingTeamId == 'teamB',
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Outs indicator
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.person_off_rounded,
                    color: Colors.white, size: 14),
                const SizedBox(width: 6),
                Text(
                  AppLocalizations.of(context)!.outsCount(match.outsCount, AppConstants.playersPerTeam),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreBlock extends StatelessWidget {
  const _ScoreBlock(
      {required this.teamName,
      required this.score,
      required this.isBatting});
  final String teamName;
  final int score;
  final bool isBatting;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          teamName,
          style: TextStyle(
            color: Colors.white.withValues(alpha: isBatting ? 1 : 0.65),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          transitionBuilder: (child, anim) => ScaleTransition(
            scale: anim,
            child: FadeTransition(opacity: anim, child: child),
          ),
          child: Text(
            '$score',
            key: ValueKey(score),
            style: AppTheme.display(
              size: 64,
              color: isBatting
                  ? AppTheme.lime
                  : Colors.white.withValues(alpha: 0.75),
            ).copyWith(height: 1),
          ),
        ),
        Text(
          '/ ${AppConstants.pointsToWin}',
          style: TextStyle(
              color: Colors.white.withValues(alpha: 0.55), fontSize: 13),
        ),
        if (isBatting) ...[
          const SizedBox(height: 4),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              AppLocalizations.of(context)!.shooting,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ],
    );
  }
}

// ── Striker card ────────────────────────────────────────────────────────

class _StrikerCard extends StatefulWidget {
  const _StrikerCard(
      {required this.match, required this.battingTeamName});
  final MatchEntity match;
  final String battingTeamName;

  @override
  State<_StrikerCard> createState() => _StrikerCardState();
}

class _StrikerCardState extends State<_StrikerCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseAnim;
  int _prevBattingScore = 0;

  int _battingScore(MatchEntity m) =>
      m.battingTeamId == 'teamA' ? m.teamAScore : m.teamBScore;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _pulseAnim = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 1.0, end: 1.35), weight: 35),
      TweenSequenceItem(
          tween: Tween(begin: 1.35, end: 1.0), weight: 65),
    ]).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    _prevBattingScore = _battingScore(widget.match);
  }

  @override
  void didUpdateWidget(_StrikerCard old) {
    super.didUpdateWidget(old);
    final newScore = _battingScore(widget.match);
    if (newScore > _prevBattingScore) {
      _pulseCtrl.forward(from: 0);
    }
    _prevBattingScore = newScore;
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  String _hintText(int streak) {
    if (streak == 0) {
      return '${AppConstants.consecutiveForPoint} not-defended in a row = 1 point';
    }
    final remaining = AppConstants.consecutiveForPoint - streak;
    return '🔥  $remaining more not-defended = Point!';
  }

  @override
  Widget build(BuildContext context) {
    final battingTeam = widget.match.teamAOrB(widget.match.battingTeamId!);
    final idx = widget.match.currentStrikerIndex;

    if (idx >= battingTeam.players.length) return const SizedBox.shrink();

    final player = battingTeam.players[idx];
    final streak = widget.match.consecutiveNotDefendedByPlayerIndex[idx] ?? 0;
    final totalConsecutive =
        widget.match.totalConsecutiveByPlayerIndex[idx] ?? 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: AppTheme.primary.withValues(alpha: 0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Player identity row ─────────────────────────────────
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.bgLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.person_rounded,
                    color: AppTheme.primary, size: 22),
              ),
              const SizedBox(width: 12),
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
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.ink,
                            ),
                          ),
                        ),
                        if (totalConsecutive > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.goldTint,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: const Color(0xFFF59E0B)
                                      .withValues(alpha: 0.4)),
                            ),
                            child: Text(
                              '$totalConsecutive 🔥',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFF59E0B),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${widget.battingTeamName} · Now Shooting',
                      style: TextStyle(
                          fontSize: 12, color: AppTheme.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  AppLocalizations.of(context)!.striker,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Point progress dots ─────────────────────────────────
          Row(
            children: [
              Text(
                AppLocalizations.of(context)!.pointProgress,
                style: TextStyle(
                    fontSize: 11,
                    color: AppTheme.muted,
                    fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 10),
              AnimatedBuilder(
                animation: _pulseAnim,
                builder: (context, child) => Transform.scale(
                  scale: _pulseAnim.value,
                  child: child,
                ),
                child: Row(
                  children: List.generate(
                    AppConstants.consecutiveForPoint,
                    (i) => Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < streak
                              ? AppTheme.primary
                              : AppTheme.surfaceAlt,
                          boxShadow: i < streak
                              ? [
                                  BoxShadow(
                                    color: AppTheme.primary
                                        .withValues(alpha: 0.35),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : [],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ── Hint ─────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: streak > 0
                  ? AppTheme.bgLight
                  : AppTheme.fill,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              _hintText(streak),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: streak > 0 ? AppTheme.primaryMid : AppTheme.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Player row ──────────────────────────────────────────────────────────

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({
    required this.playerName,
    required this.playerNumber,
    required this.isStriker,
    required this.isOut,
    required this.totalConsecutive,
  });
  final String playerName;
  final int playerNumber;
  final bool isStriker;
  final bool isOut;
  final int totalConsecutive;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isOut
            ? AppTheme.dangerTint
            : isStriker
                ? AppTheme.bgLight
                : AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isOut
              ? AppTheme.live.withValues(alpha: 0.3)
              : isStriker
                  ? AppTheme.primary.withValues(alpha: 0.3)
                  : AppTheme.fill,
        ),
      ),
      child: Row(
        children: [
          // Number badge
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isOut
                  ? AppTheme.live.withValues(alpha: 0.1)
                  : isStriker
                      ? AppTheme.primary
                      : AppTheme.fill,
            ),
            child: Center(
              child: Text(
                '$playerNumber',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isStriker ? Colors.white : AppTheme.muted,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Name
          Expanded(
            child: Text(
              playerName,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isStriker ? FontWeight.w700 : FontWeight.w500,
                color: isOut
                    ? AppTheme.muted
                    : AppTheme.ink,
                decoration:
                    isOut ? TextDecoration.lineThrough : null,
              ),
            ),
          ),

          // Status indicators
          if (isOut)
            _Badge(label: 'OUT', color: AppTheme.live)
          else if (totalConsecutive > 0)
            _Badge(
              label: '🔥 $totalConsecutive',
              color: AppTheme.primary,
            ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
            color: color, fontSize: 11, fontWeight: FontWeight.w700),
      ),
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

// ── Scoring buttons ─────────────────────────────────────────────────────

class _ScoringButtons extends StatelessWidget {
  const _ScoringButtons({
    required this.ctrl,
    required this.notifier,
    required this.canUndo,
  });
  final LiveScoringNotifier ctrl;
  final AsyncValue<void> notifier;
  final bool canUndo;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Container(
      color: AppTheme.surface,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.recordThisBall,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.muted,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _BigButton(
                  label: l.notDefended,
                  sublabel: l.ballGotThrough,
                  icon: Icons.check_circle_outline_rounded,
                  color: AppTheme.lime,
                  loading: notifier.isLoading,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    ctrl.recordBall(
                        const BallOutcome(BallOutcomeType.notDefended));
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _BigButton(
                  label: l.defended,
                  sublabel: l.ballWasBlocked,
                  icon: Icons.shield_outlined,
                  color: AppTheme.live,
                  loading: notifier.isLoading,
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    ctrl.recordBall(
                        const BallOutcome(BallOutcomeType.defended));
                  },
                ),
              ),
            ],
          ),

          // ── Undo last ball ──────────────────────────────────────
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            child: canUndo
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: _UndoButton(
                      loading: notifier.isLoading,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ctrl.undoBall();
                      },
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

// ── Undo button ─────────────────────────────────────────────────────────

class _UndoButton extends StatefulWidget {
  const _UndoButton({required this.loading, required this.onTap});
  final bool loading;
  final VoidCallback onTap;

  @override
  State<_UndoButton> createState() => _UndoButtonState();
}

class _UndoButtonState extends State<_UndoButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressCtrl;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 120));
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final disabled = widget.loading;
    return GestureDetector(
      onTap: disabled ? null : widget.onTap,
      onTapDown: disabled ? null : (_) => _pressCtrl.forward(),
      onTapUp: disabled ? null : (_) => _pressCtrl.reverse(),
      onTapCancel: () => _pressCtrl.reverse(),
      child: AnimatedBuilder(
        animation: _pressCtrl,
        builder: (context, child) => Transform.scale(
          scale: 1.0 - (_pressCtrl.value * 0.03),
          child: child,
        ),
        child: AnimatedOpacity(
          opacity: disabled ? 0.5 : 1.0,
          duration: const Duration(milliseconds: 200),
          child: Container(
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.fill,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.fill,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.undo_rounded,
                  size: 18,
                  color: Color(0xFF757575),
                ),
                const SizedBox(width: 8),
                Text(
                  l.undoLastBall,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF757575),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '· ${l.undoLastBallSublabel}',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Big scoring button ───────────────────────────────────────────────────

class _BigButton extends StatefulWidget {
  const _BigButton({
    required this.label,
    required this.sublabel,
    required this.icon,
    required this.color,
    required this.loading,
    required this.onTap,
  });
  final String label;
  final String sublabel;
  final IconData icon;
  final Color color;
  final bool loading;
  final VoidCallback onTap;

  @override
  State<_BigButton> createState() => _BigButtonState();
}

class _BigButtonState extends State<_BigButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressCtrl;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 120));
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loading = widget.loading;
    // Lime buttons take dark ink text; the red "defended" button stays white.
    final fg =
        widget.color == AppTheme.lime ? AppTheme.onLime : Colors.white;
    return GestureDetector(
      onTap: loading ? null : widget.onTap,
      onTapDown: loading ? null : (_) => _pressCtrl.forward(),
      onTapUp: loading ? null : (_) => _pressCtrl.reverse(),
      onTapCancel: () => _pressCtrl.reverse(),
      child: AnimatedBuilder(
        animation: _pressCtrl,
        builder: (context, child) => Transform.scale(
          scale: 1.0 - (_pressCtrl.value * 0.04),
          child: child,
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          height: 92,
          decoration: BoxDecoration(
            color: loading
                ? widget.color.withValues(alpha: 0.75)
                : widget.color,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: loading ? 0.2 : 0.35),
                blurRadius: loading ? 6 : 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              children: [
                // ── Button content ──────────────────────────────
                Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, anim) => ScaleTransition(
                      scale: anim,
                      child: FadeTransition(opacity: anim, child: child),
                    ),
                    child: loading
                        ? _LoadingDots(
                            key: const ValueKey('loading'),
                            color: fg,
                          )
                        : _ButtonContent(
                            key: const ValueKey('content'),
                            foreground: fg,
                            icon: widget.icon,
                            label: widget.label,
                            sublabel: widget.sublabel,
                          ),
                  ),
                ),

                // ── Bottom progress bar ─────────────────────────
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: AnimatedOpacity(
                    opacity: loading ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: const _SweepProgressBar(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ButtonContent extends StatelessWidget {
  const _ButtonContent({
    super.key,
    required this.icon,
    required this.label,
    required this.sublabel,
    this.foreground = Colors.white,
  });
  final IconData icon;
  final String label;
  final String sublabel;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: foreground, size: 28),
        const SizedBox(height: 4),
        Text(
          label.toUpperCase(),
          style: AppTheme.display(size: 22, color: foreground),
        ),
        Text(
          sublabel,
          style: TextStyle(
            color: foreground.withValues(alpha: 0.8),
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Three dots that scale up one by one — clean modern loading indicator.
class _LoadingDots extends StatefulWidget {
  const _LoadingDots({super.key, this.color = Colors.white});
  final Color color;

  @override
  State<_LoadingDots> createState() => _LoadingDotsState();
}

class _LoadingDotsState extends State<_LoadingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            // Each dot peaks at a different phase
            final phase = ((_ctrl.value * 3) - i).clamp(0.0, 1.0);
            final scale = 0.6 + (0.8 * (phase < 0.5 ? phase * 2 : (1 - phase) * 2));
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Transform.scale(
                scale: scale,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: widget.color.withValues(alpha: 0.4 + 0.6 * scale - 0.6),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

/// A thin bar at the bottom of the button that sweeps left → right.
class _SweepProgressBar extends StatefulWidget {
  const _SweepProgressBar();

  @override
  State<_SweepProgressBar> createState() => _SweepProgressBarState();
}

class _SweepProgressBarState extends State<_SweepProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        return LayoutBuilder(builder: (context, constraints) {
          final barWidth = constraints.maxWidth;
          final segW = barWidth * 0.45;
          final pos = _ctrl.value * (barWidth + segW) - segW;
          return SizedBox(
            height: 3,
            child: Stack(
              children: [
                Positioned(
                  left: pos - segW / 2,
                  child: Container(
                    width: segW,
                    height: 3,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          Colors.white.withValues(alpha: 0.7),
                          Colors.transparent,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ],
            ),
          );
        });
      },
    );
  }
}
