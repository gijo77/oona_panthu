import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../domain/entities/match_entity.dart';
import '../../infra/providers/match_providers.dart';

class MatchHistoryPage extends ConsumerWidget {
  const MatchHistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matchesAsync = ref.watch(completedMatchesProvider);
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ─────────────────────────────────────────────
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.fromLTRB(20, 20, 20, 22),
              decoration:
                  const BoxDecoration(gradient: AppTheme.headerGradient),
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
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.matchHistory,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        l.completedMatches,
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 13),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── List ───────────────────────────────────────────────
            Expanded(
              child: matchesAsync.when(
                data: (matches) {
                  if (matches.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.history_rounded,
                              size: 56,
                              color: Colors.grey.shade300),
                          const SizedBox(height: 12),
                          Text(
                            l.noMatchesYet,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF9EAD9E),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l.createMatchToStart,
                            style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFFB0C0B0)),
                          ),
                        ],
                      ),
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: matches.length,
                    itemBuilder: (context, i) => _MatchCard(
                      match: matches[i],
                      index: i,
                    ),
                  );
                },
                loading: () => AppShimmer(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: 5,
                    itemBuilder: (_, __) => const _MatchCardSkeleton(),
                  ),
                ),
                error: (e, _) =>
                    Center(child: Text('Error: $e')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MatchCard extends StatefulWidget {
  const _MatchCard({required this.match, required this.index});
  final MatchEntity match;
  final int index;

  @override
  State<_MatchCard> createState() => _MatchCardState();
}

class _MatchCardState extends State<_MatchCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _fadeAnim =
        CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    // Stagger by index
    Future.delayed(Duration(milliseconds: widget.index * 60), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.match;
    final winnerName = m.winnerTeamId == null
        ? null
        : (m.winnerTeamId == 'teamA' ? m.teamA.name : m.teamB.name);
    final dateStr = m.createdAt != null
        ? '${m.createdAt!.day}/${m.createdAt!.month}/${m.createdAt!.year}'
        : '';

    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: _MatchCardContent(
          match: m,
          winnerName: winnerName,
          dateStr: dateStr,
        ),
      ),
    );
  }
}

class _MatchCardContent extends StatefulWidget {
  const _MatchCardContent(
      {required this.match,
      required this.winnerName,
      required this.dateStr});
  final MatchEntity match;
  final String? winnerName;
  final String dateStr;

  @override
  State<_MatchCardContent> createState() => _MatchCardContentState();
}

class _MatchCardContentState extends State<_MatchCardContent>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressCtrl;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 100));
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.match;
    return Listener(
      onPointerDown: (_) => _pressCtrl.forward(),
      onPointerUp: (_) {
        _pressCtrl.reverse();
        context.push('/match/${m.id}/detail');
      },
      onPointerCancel: (_) => _pressCtrl.reverse(),
      child: AnimatedBuilder(
        animation: _pressCtrl,
        builder: (context, child) => Transform.scale(
          scale: 1.0 - (_pressCtrl.value * 0.02),
          child: child,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              // Team names + score
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${m.teamA.name}  vs  ${m.teamB.name}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A2E1A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _ScorePill(
                          score: m.teamAScore,
                          isWinner: m.winnerTeamId == 'teamA',
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Text('—',
                              style: TextStyle(
                                  color: Color(0xFF9EAD9E),
                                  fontSize: 14)),
                        ),
                        _ScorePill(
                          score: m.teamBScore,
                          isWinner: m.winnerTeamId == 'teamB',
                        ),
                      ],
                    ),
                    if (widget.dateStr.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        widget.dateStr,
                        style: const TextStyle(
                            fontSize: 11, color: Color(0xFFB0C0B0)),
                      ),
                    ],
                  ],
                ),
              ),

              // Winner badge + chevron
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (widget.winnerName != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F7F0),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: AppTheme.primary.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        '🏆 ${widget.winnerName!}',
                        style: const TextStyle(
                          color: AppTheme.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  const Icon(Icons.arrow_forward_ios_rounded,
                      size: 14, color: Color(0xFFB0C0B0)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MatchCardSkeleton extends StatelessWidget {
  const _MatchCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ShimmerLine(height: 16),
                const SizedBox(height: 10),
                Row(
                  children: [
                    ShimmerBox(width: 36, height: 26, radius: 20),
                    const SizedBox(width: 12),
                    ShimmerBox(width: 16, height: 14, radius: 4),
                    const SizedBox(width: 12),
                    ShimmerBox(width: 36, height: 26, radius: 20),
                  ],
                ),
                const SizedBox(height: 8),
                ShimmerLine(width: 80, height: 11),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              ShimmerBox(width: 80, height: 26, radius: 20),
              const SizedBox(height: 10),
              ShimmerBox(width: 14, height: 14, radius: 4),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScorePill extends StatelessWidget {
  const _ScorePill({required this.score, required this.isWinner});
  final int score;
  final bool isWinner;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isWinner
            ? AppTheme.primary
            : const Color(0xFFF5F7F5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$score',
        style: TextStyle(
          color: isWinner ? Colors.white : const Color(0xFF6B7B6B),
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
