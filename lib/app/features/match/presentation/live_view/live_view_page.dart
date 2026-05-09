import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/ball_event.dart';
import '../../domain/entities/match_entity.dart';
import '../../infra/providers/match_providers.dart';

class LiveViewPage extends ConsumerWidget {
  const LiveViewPage({super.key, required this.matchId});
  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matchAsync = ref.watch(matchStreamProvider(matchId));
    final eventsAsync = ref.watch(matchEventsStreamProvider(matchId));
    return matchAsync.when(
      data: (match) {
        if (match == null) {
          return const Scaffold(body: Center(child: Text('Match not found')));
        }
        return eventsAsync.when(
          data: (events) =>
              _ViewBody(match: match, events: events, matchId: matchId),
          loading: () => Scaffold(
            appBar: AppBar(title: const Text('Live score')),
            body: const Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) =>
              Scaffold(body: Center(child: Text('Error: $e'))),
        );
      },
      loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator())),
      error: (e, _) =>
          Scaffold(body: Center(child: Text('Error: $e'))),
    );
  }
}

class _ViewBody extends StatelessWidget {
  const _ViewBody(
      {required this.match,
      required this.events,
      required this.matchId});
  final MatchEntity match;
  final List<BallEvent> events;
  final String matchId;

  @override
  Widget build(BuildContext context) {
    final battingTeam = match.battingTeamId != null
        ? match.teamAOrB(match.battingTeamId!)
        : null;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // ── Scoreboard ────────────────────────────────────────
            Container(
              decoration:
                  const BoxDecoration(gradient: AppTheme.headerGradient),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
              child: Column(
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
                          child: const Icon(Icons.close,
                              color: Colors.white, size: 18),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Live Score',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.circle, color: Colors.white, size: 8),
                            SizedBox(width: 4),
                            Text('LIVE',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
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
                                  fontSize: 30,
                                  fontWeight: FontWeight.w300)),
                          Text(
                            'Innings ${match.innings}',
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.6),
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
                  const SizedBox(height: 10),
                  Text(
                    '${match.outsCount} / ${AppConstants.playersPerTeam} out',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 12),
                  ),
                ],
              ),
            ),

            // ── Scrollable body ──────────────────────────────────
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Currently shooting
                  if (battingTeam != null) ...[
                    _SectionHeader(label: 'Currently Shooting'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: battingTeam.players.asMap().entries.map((e) {
                        final idx = e.key;
                        final p = e.value;
                        final isOut = idx < match.currentStrikerIndex ||
                            (match.defendedCountByPlayerIndex[idx] ?? 0) >=
                                AppConstants.defendedCountForOut;
                        final isStriker = match.currentStrikerIndex == idx;
                        return _PlayerChip(
                          name: p.name,
                          isStriker: isStriker,
                          isOut: isOut,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Ball log
                  _SectionHeader(
                    label: 'Ball-by-ball${events.isEmpty ? '' : ' (${events.length} balls)'}',
                  ),
                  const SizedBox(height: 10),
                  if (events.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'No balls recorded yet',
                        style: TextStyle(
                            color: Color(0xFF9EAD9E), fontSize: 13),
                      ),
                    )
                  else
                    ...events.reversed.take(40).map((e) => _BallEventRow(
                          event: e,
                          battingTeam: battingTeam,
                        )),
                ],
              ),
            ),
          ],
        ),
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
            color: Colors.white.withValues(alpha: isBatting ? 1 : 0.6),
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
              color: Colors.white.withValues(alpha: isBatting ? 1 : 0.6),
              fontSize: 40,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
        ),
        Text(
          '/ ${AppConstants.pointsToWin}',
          style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5), fontSize: 12),
        ),
      ],
    );
  }
}

class _PlayerChip extends StatelessWidget {
  const _PlayerChip(
      {required this.name,
      required this.isStriker,
      required this.isOut});
  final String name;
  final bool isStriker;
  final bool isOut;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: isOut
            ? const Color(0xFFFFEBEE)
            : isStriker
                ? AppTheme.primary
                : Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: isOut
              ? const Color(0xFFEF5350).withValues(alpha: 0.4)
              : isStriker
                  ? AppTheme.primary
                  : const Color(0xFFDDE8DD),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isStriker) ...[
            const Text('⚡',
                style: TextStyle(fontSize: 12)),
            const SizedBox(width: 4),
          ] else if (isOut) ...[
            const Text('✗',
                style: TextStyle(
                    color: Color(0xFFEF5350), fontSize: 12)),
            const SizedBox(width: 4),
          ],
          Text(
            name,
            style: TextStyle(
              fontSize: 13,
              fontWeight:
                  isStriker ? FontWeight.w700 : FontWeight.w500,
              color: isOut
                  ? const Color(0xFFEF5350)
                  : isStriker
                      ? Colors.white
                      : const Color(0xFF2D3D2D),
              decoration: isOut ? TextDecoration.lineThrough : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _BallEventRow extends StatelessWidget {
  const _BallEventRow({required this.event, this.battingTeam});
  final BallEvent event;
  final dynamic battingTeam;

  @override
  Widget build(BuildContext context) {
    final notDefended = event.outcomeNotDefended;
    final playerLabel = 'Player ${event.strikerPlayerIndex + 1}';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEEF3EE)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: notDefended
                  ? AppTheme.primary.withValues(alpha: 0.12)
                  : const Color(0xFFEF5350).withValues(alpha: 0.1),
            ),
            child: Center(
              child: Icon(
                notDefended
                    ? Icons.check_rounded
                    : Icons.shield_rounded,
                size: 18,
                color: notDefended
                    ? AppTheme.primary
                    : const Color(0xFFEF5350),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  playerLabel,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A2E1A),
                  ),
                ),
                Text(
                  notDefended ? 'Not defended' : 'Defended',
                  style: TextStyle(
                    fontSize: 11,
                    color: notDefended
                        ? AppTheme.primaryMid
                        : const Color(0xFFEF5350),
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (event.teamPointAwarded)
                const _EventBadge(
                    label: '★ Point',
                    color: Color(0xFFF59E0B)),
              if (event.out)
                const Padding(
                  padding: EdgeInsets.only(left: 6),
                  child: _EventBadge(
                      label: 'OUT',
                      color: Color(0xFFEF5350)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EventBadge extends StatelessWidget {
  const _EventBadge({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w700),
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
