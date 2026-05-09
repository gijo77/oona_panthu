import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/ball_outcome.dart';
import '../../domain/entities/match_entity.dart';
import '../../domain/entities/match_status.dart';
import '../../infra/providers/match_providers.dart';
import 'live_scoring_notifier.dart';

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
            if (context.mounted) context.go('/match/$matchId/detail');
          });
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        return _ScorerBody(match: match, matchId: matchId, notifier: notifier);
      },
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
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
        match.status.value != MatchStatusEnum.completed &&
        !notifier.isLoading;
    final battingTeam = match.battingTeamId != null
        ? match.teamAOrB(match.battingTeamId!)
        : null;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // ── Scoreboard header ───────────────────────────────────
            _ScoreboardHeader(match: match, matchId: matchId),

            // ── Scrollable content ──────────────────────────────────
            Expanded(
              child: ListView(
                padding:
                    const EdgeInsets.fromLTRB(16, 16, 16, 8),
                children: [
                  // Current striker card
                  if (battingTeam != null) ...[
                    _StrikerCard(match: match, battingTeamName: battingTeam.name),
                    const SizedBox(height: 16),
                    // All players
                    _SectionHeader(label: 'All Players — ${battingTeam.name}'),
                    const SizedBox(height: 8),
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

            // ── Scoring buttons ─────────────────────────────────────
            if (canScore) _ScoringButtons(ctrl: ctrl, notifier: notifier),
          ],
        ),
      ),
    );
  }
}

// ── Scoreboard ──────────────────────────────────────────────────────────

class _ScoreboardHeader extends StatelessWidget {
  const _ScoreboardHeader(
      {required this.match, required this.matchId});
  final MatchEntity match;
  final String matchId;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppTheme.headerGradient),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      child: Column(
        children: [
          // Top row: title + view button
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
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.visibility_outlined,
                          color: Colors.white, size: 14),
                      SizedBox(width: 4),
                      Text('Live view',
                          style:
                              TextStyle(color: Colors.white, fontSize: 12)),
                    ],
                  ),
                ),
              ),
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
                    'Innings ${match.innings}',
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
                  '${match.outsCount} / ${AppConstants.playersPerTeam} out',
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
            style: TextStyle(
              color: Colors.white.withValues(alpha: isBatting ? 1 : 0.65),
              fontSize: 44,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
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
            child: const Text(
              'Shooting',
              style: TextStyle(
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
        color: Colors.white,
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
                  color: const Color(0xFFF0F7F0),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.person_rounded,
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
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A2E1A),
                            ),
                          ),
                        ),
                        if (totalConsecutive > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF8E1),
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
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFF6B7B6B)),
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
                child: const Text(
                  '⚡ Striker',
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
              const Text(
                'Point progress',
                style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF9EAD9E),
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
                              : const Color(0xFFDDE8DD),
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
                  ? const Color(0xFFF0F7F0)
                  : const Color(0xFFF5F7F5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              _hintText(streak),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: streak > 0 ? AppTheme.primaryMid : const Color(0xFF9EAD9E),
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
            ? const Color(0xFFFFF3F3)
            : isStriker
                ? const Color(0xFFF0F7F0)
                : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isOut
              ? const Color(0xFFEF5350).withValues(alpha: 0.3)
              : isStriker
                  ? AppTheme.primary.withValues(alpha: 0.3)
                  : const Color(0xFFEEF3EE),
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
                  ? const Color(0xFFEF5350).withValues(alpha: 0.1)
                  : isStriker
                      ? AppTheme.primary
                      : const Color(0xFFEEF3EE),
            ),
            child: Center(
              child: Text(
                '$playerNumber',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isStriker ? Colors.white : const Color(0xFF6B7B6B),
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
                    ? const Color(0xFF9E9E9E)
                    : const Color(0xFF1A2E1A),
                decoration:
                    isOut ? TextDecoration.lineThrough : null,
              ),
            ),
          ),

          // Status indicators
          if (isOut)
            _Badge(label: 'OUT', color: const Color(0xFFEF5350))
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
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: Color(0xFF6B7B6B),
        letterSpacing: 0.3,
      ),
    );
  }
}

// ── Scoring buttons ─────────────────────────────────────────────────────

class _ScoringButtons extends StatelessWidget {
  const _ScoringButtons(
      {required this.ctrl, required this.notifier});
  final LiveScoringNotifier ctrl;
  final AsyncValue<void> notifier;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Record this ball:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF9EAD9E),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _BigButton(
                  label: 'NOT DEFENDED',
                  sublabel: 'Ball got through',
                  icon: Icons.check_circle_outline_rounded,
                  color: AppTheme.primary,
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
                  label: 'DEFENDED',
                  sublabel: 'Ball was blocked',
                  icon: Icons.shield_outlined,
                  color: const Color(0xFFEF5350),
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
        ],
      ),
    );
  }
}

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
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 100));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disabled = widget.loading;
    return Listener(
      onPointerDown: disabled ? null : (_) => _ctrl.forward(),
      onPointerUp: disabled
          ? null
          : (_) {
              _ctrl.reverse();
              widget.onTap();
            },
      onPointerCancel: (_) => _ctrl.reverse(),
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) => Transform.scale(
          scale: 1.0 - (_ctrl.value * 0.04),
          child: child,
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 80,
          decoration: BoxDecoration(
            color: disabled
                ? Colors.grey.shade200
                : widget.color,
            borderRadius: BorderRadius.circular(16),
            boxShadow: disabled
                ? []
                : [
                    BoxShadow(
                      color: widget.color.withValues(alpha: 0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
          ),
          child: disabled
              ? const Center(
                  child: SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: Colors.white),
                  ),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(widget.icon, color: Colors.white, size: 24),
                    const SizedBox(height: 4),
                    Text(
                      widget.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                    Text(
                      widget.sublabel,
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.75),
                          fontSize: 10),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
