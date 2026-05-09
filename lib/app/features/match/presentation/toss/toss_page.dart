import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/press_scale.dart';
import '../../infra/providers/match_providers.dart';

class TossPage extends ConsumerStatefulWidget {
  const TossPage({super.key, required this.matchId});
  final String matchId;

  @override
  ConsumerState<TossPage> createState() => _TossPageState();
}

class _TossPageState extends ConsumerState<TossPage> {
  String? _tossWinner;
  bool? _shootFirst;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final matchAsync = ref.watch(matchStreamProvider(widget.matchId));
    return matchAsync.when(
      data: (match) {
        if (match == null) {
          return const Scaffold(
              body: Center(child: Text('Match not found')));
        }
        // Already past toss — redirect
        final status = match.status.value;
        if (status.name == 'innings1' || status.name == 'innings2') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              context.go('/match/${widget.matchId}/live');
            }
          });
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }

        final teamAName = match.teamA.name;
        final teamBName = match.teamB.name;

        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                // ── Header ─────────────────────────────────────────
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  decoration: const BoxDecoration(
                      gradient: AppTheme.headerGradient),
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
                          const Text(
                            'Toss',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '$teamAName  vs  $teamBName',
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 13),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // ── Body ───────────────────────────────────────────
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 8),

                        // Step 1: Who won the toss?
                        _SectionLabel(
                          step: '1',
                          title: 'Who won the toss?',
                          done: _tossWinner != null,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _TeamCard(
                                teamName: teamAName,
                                selected: _tossWinner == 'teamA',
                                onTap: () =>
                                    setState(() => _tossWinner = 'teamA'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _TeamCard(
                                teamName: teamBName,
                                selected: _tossWinner == 'teamB',
                                onTap: () =>
                                    setState(() => _tossWinner = 'teamB'),
                              ),
                            ),
                          ],
                        ),

                        // Step 2: What did they choose?
                        AnimatedSize(
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOutCubic,
                          child: _tossWinner == null
                              ? const SizedBox.shrink()
                              : Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const SizedBox(height: 28),
                                    _SectionLabel(
                                      step: '2',
                                      title:
                                          'What did ${_tossWinner == 'teamA' ? teamAName : teamBName} choose?',
                                      done: _shootFirst != null,
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _ChoiceCard(
                                            icon: Icons.sports_cricket_rounded,
                                            label: 'Shoot First',
                                            description:
                                                'Take the ball and score points',
                                            selected: _shootFirst == true,
                                            onTap: () => setState(
                                                () => _shootFirst = true),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: _ChoiceCard(
                                            icon: Icons.shield_rounded,
                                            label: 'Defend First',
                                            description:
                                                'Block the opposing shooter',
                                            selected: _shootFirst == false,
                                            onTap: () => setState(
                                                () => _shootFirst = false),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                        ),

                        // Start match
                        AnimatedSize(
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOutCubic,
                          child: (_tossWinner == null || _shootFirst == null)
                              ? const SizedBox.shrink()
                              : Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const SizedBox(height: 28),
                                    PressScale(
                                      enabled: !_saving,
                                      child: FilledButton.icon(
                                        onPressed: _saving
                                            ? null
                                            : () async {
                                                setState(
                                                    () => _saving = true);
                                                await ref
                                                    .read(
                                                        matchRepositoryProvider)
                                                    .setToss(
                                                      matchId: widget.matchId,
                                                      tossWinnerTeamId:
                                                          _tossWinner!,
                                                      shootFirst: _shootFirst!,
                                                    );
                                                if (!context.mounted) return;
                                                context.go(
                                                    '/match/${widget.matchId}/live');
                                              },
                                        icon: _saving
                                            ? const SizedBox(
                                                height: 18,
                                                width: 18,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2.5,
                                                  color: Colors.white,
                                                ))
                                            : const Icon(
                                                Icons.play_arrow_rounded),
                                        label: const Text('Start Match'),
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
      loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator())),
      error: (e, _) =>
          Scaffold(body: Center(child: Text('Error: $e'))),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(
      {required this.step, required this.title, required this.done});
  final String step;
  final String title;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? AppTheme.primary : const Color(0xFFDDE8DD),
          ),
          child: Center(
            child: done
                ? const Icon(Icons.check_rounded,
                    color: Colors.white, size: 14)
                : Text(step,
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF9EAD9E))),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2D3D2D),
            ),
          ),
        ),
      ],
    );
  }
}

class _TeamCard extends StatelessWidget {
  const _TeamCard(
      {required this.teamName,
      required this.selected,
      required this.onTap});
  final String teamName;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected ? AppTheme.primary : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppTheme.primary : const Color(0xFFDDE8DD),
              width: selected ? 2 : 1.5,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppTheme.primary.withValues(alpha: 0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    )
                  ]
                : [],
          ),
          child: Column(
            children: [
              Icon(
                Icons.shield_rounded,
                color: selected ? Colors.white : const Color(0xFF9EAD9E),
                size: 28,
              ),
              const SizedBox(height: 8),
              Text(
                teamName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : const Color(0xFF2D3D2D),
                ),
              ),
              if (selected) ...[
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Won toss ✓',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.icon,
    required this.label,
    required this.description,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFF0F7F0) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppTheme.primary : const Color(0xFFDDE8DD),
              width: selected ? 2 : 1.5,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: selected ? AppTheme.primary : const Color(0xFF9EAD9E),
                size: 28,
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? AppTheme.primary
                      : const Color(0xFF2D3D2D),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF9EAD9E),
                    height: 1.3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
