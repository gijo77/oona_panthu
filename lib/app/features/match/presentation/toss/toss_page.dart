import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/press_scale.dart';
import '../../domain/entities/player.dart';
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

  // Squad selection: indices of selected playing players for each team
  // Initialised lazily once match data is available
  Set<int>? _teamASelected;
  Set<int>? _teamBSelected;

  void _initSquadIfNeeded(List<Player> teamAPlayers, List<Player> teamBPlayers) {
    _teamASelected ??= Set.from(
        List.generate(teamAPlayers.length.clamp(0, AppConstants.playersPerTeam), (i) => i));
    _teamBSelected ??= Set.from(
        List.generate(teamBPlayers.length.clamp(0, AppConstants.playersPerTeam), (i) => i));
  }

  bool get _squadAReady =>
      (_teamASelected?.length ?? 0) == AppConstants.playersPerTeam;
  bool get _squadBReady =>
      (_teamBSelected?.length ?? 0) == AppConstants.playersPerTeam;

  @override
  Widget build(BuildContext context) {
    final matchAsync = ref.watch(matchStreamProvider(widget.matchId));
    return matchAsync.when(
      data: (match) {
        if (match == null) {
          return const Scaffold(body: Center(child: Text('Match not found')));
        }
        // Already past toss — redirect.
        if (match.battingTeamId != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              context.pushReplacement('/match/${widget.matchId}/live');
            }
          });
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final teamAPlayers = match.teamA.players;
        final teamBPlayers = match.teamB.players;
        final teamAName = match.teamA.name;
        final teamBName = match.teamB.name;
        final teamANeedsSquad = teamAPlayers.length > AppConstants.playersPerTeam;
        final teamBNeedsSquad = teamBPlayers.length > AppConstants.playersPerTeam;
        final needsSquadSelection = teamANeedsSquad || teamBNeedsSquad;

        // Initialise selection sets on first render
        _initSquadIfNeeded(teamAPlayers, teamBPlayers);

        final squadReady = (!teamANeedsSquad || _squadAReady) &&
            (!teamBNeedsSquad || _squadBReady);

        final canStart = _tossWinner != null && _shootFirst != null && squadReady;

        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                // ── Header ─────────────────────────────────────────
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  decoration: const BoxDecoration(gradient: AppTheme.headerGradient),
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
                          child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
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
                                color: Colors.white.withValues(alpha: 0.78), fontSize: 13),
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
                                onTap: () => setState(() => _tossWinner = 'teamA'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _TeamCard(
                                teamName: teamBName,
                                selected: _tossWinner == 'teamB',
                                onTap: () => setState(() => _tossWinner = 'teamB'),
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
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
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
                                            description: 'Take the ball and score points',
                                            selected: _shootFirst == true,
                                            onTap: () => setState(() => _shootFirst = true),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: _ChoiceCard(
                                            icon: Icons.shield_rounded,
                                            label: 'Defend First',
                                            description: 'Block the opposing shooter',
                                            selected: _shootFirst == false,
                                            onTap: () => setState(() => _shootFirst = false),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                        ),

                        // Step 3: Squad selection (only when teams have >7 players)
                        AnimatedSize(
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOutCubic,
                          child: (_shootFirst == null || !needsSquadSelection)
                              ? const SizedBox.shrink()
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    const SizedBox(height: 28),
                                    _SectionLabel(
                                      step: '3',
                                      title: 'Select playing squad (7 per team)',
                                      done: squadReady,
                                    ),
                                    const SizedBox(height: 14),
                                    if (teamANeedsSquad) ...[
                                      _SquadCard(
                                        teamName: teamAName,
                                        players: teamAPlayers,
                                        selected: _teamASelected!,
                                        onToggle: (i) => setState(() {
                                          if (_teamASelected!.contains(i)) {
                                            _teamASelected!.remove(i);
                                          } else if (_teamASelected!.length <
                                              AppConstants.playersPerTeam) {
                                            _teamASelected!.add(i);
                                          }
                                        }),
                                      ),
                                      const SizedBox(height: 12),
                                    ],
                                    if (teamBNeedsSquad)
                                      _SquadCard(
                                        teamName: teamBName,
                                        players: teamBPlayers,
                                        selected: _teamBSelected!,
                                        onToggle: (i) => setState(() {
                                          if (_teamBSelected!.contains(i)) {
                                            _teamBSelected!.remove(i);
                                          } else if (_teamBSelected!.length <
                                              AppConstants.playersPerTeam) {
                                            _teamBSelected!.add(i);
                                          }
                                        }),
                                      ),
                                  ],
                                ),
                        ),

                        // Start match button
                        AnimatedSize(
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOutCubic,
                          child: !canStart
                              ? const SizedBox.shrink()
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    const SizedBox(height: 28),
                                    PressScale(
                                      enabled: !_saving,
                                      child: FilledButton.icon(
                                        onPressed: _saving
                                            ? null
                                            : () async {
                                                setState(() => _saving = true);

                                                // Build selected player lists if squads were picked
                                                List<Player>? teamAPlayers2;
                                                List<Player>? teamBPlayers2;
                                                if (teamANeedsSquad) {
                                                  final sorted = _teamASelected!.toList()
                                                    ..sort();
                                                  teamAPlayers2 = sorted
                                                      .map((i) => teamAPlayers[i])
                                                      .toList();
                                                }
                                                if (teamBNeedsSquad) {
                                                  final sorted = _teamBSelected!.toList()
                                                    ..sort();
                                                  teamBPlayers2 = sorted
                                                      .map((i) => teamBPlayers[i])
                                                      .toList();
                                                }

                                                await ref
                                                    .read(matchRepositoryProvider)
                                                    .setToss(
                                                      matchId: widget.matchId,
                                                      tossWinnerTeamId: _tossWinner!,
                                                      shootFirst: _shootFirst!,
                                                      teamAPlayers: teamAPlayers2,
                                                      teamBPlayers: teamBPlayers2,
                                                    );
                                                if (!context.mounted) return;
                                                context.pushReplacement(
                                                    '/match/${widget.matchId}/live');
                                              },
                                        icon: _saving
                                            ? const SizedBox(
                                                height: 18,
                                                width: 18,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2.5,
                                                  color: Colors.white,
                                                ))
                                            : const Icon(Icons.play_arrow_rounded),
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
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
    );
  }
}

// ── Squad Selection Card ──────────────────────────────────────────────────────

class _SquadCard extends StatelessWidget {
  const _SquadCard({
    required this.teamName,
    required this.players,
    required this.selected,
    required this.onToggle,
  });

  final String teamName;
  final List<Player> players;
  final Set<int> selected;
  final void Function(int) onToggle;

  @override
  Widget build(BuildContext context) {
    final remaining = AppConstants.playersPerTeam - selected.length;
    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F7F0),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                const Icon(Icons.shield_rounded,
                    size: 16, color: AppTheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    teamName,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A2E1A),
                    ),
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: remaining == 0
                        ? AppTheme.primary
                        : const Color(0xFFDDE8DD),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    remaining == 0
                        ? '7 / 7 selected'
                        : 'Select $remaining more',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: remaining == 0
                          ? Colors.white
                          : const Color(0xFF5A7A5A),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Player list
          ...players.asMap().entries.map((e) {
            final i = e.key;
            final player = e.value;
            final isSelected = selected.contains(i);
            final isDisabled =
                !isSelected && selected.length >= AppConstants.playersPerTeam;
            final isSub = i >= AppConstants.playersPerTeam;

            return GestureDetector(
              onTap: isDisabled ? null : () => onToggle(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppTheme.primary.withValues(alpha: 0.07)
                      : Colors.white,
                  border: Border(
                    bottom: i < players.length - 1
                        ? BorderSide(
                            color: const Color(0xFFEEF3EE), width: 1)
                        : BorderSide.none,
                  ),
                  borderRadius: i == players.length - 1
                      ? const BorderRadius.vertical(
                          bottom: Radius.circular(16))
                      : null,
                ),
                child: Row(
                  children: [
                    // Checkbox
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected
                            ? AppTheme.primary
                            : isDisabled
                                ? const Color(0xFFEEF3EE)
                                : Colors.white,
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.primary
                              : const Color(0xFFCCDACC),
                          width: 1.5,
                        ),
                      ),
                      child: isSelected
                          ? const Icon(Icons.check_rounded,
                              size: 13, color: Colors.white)
                          : null,
                    ),
                    const SizedBox(width: 12),
                    // Number badge
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSub
                            ? const Color(0xFFF5E8CC)
                            : const Color(0xFFDDE8DD),
                      ),
                      child: Center(
                        child: Text(
                          isSub
                              ? 'S${i - AppConstants.playersPerTeam + 1}'
                              : '${i + 1}',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isSub
                                ? const Color(0xFFBCA060)
                                : const Color(0xFF5A7A5A),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        player.name,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isDisabled
                              ? const Color(0xFFB0C0B0)
                              : const Color(0xFF1A2E1A),
                        ),
                      ),
                    ),
                    if (isSub)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5E8CC),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'SUB',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFE8A020),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ── Section label ─────────────────────────────────────────────────────────────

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
                ? const Icon(Icons.check_rounded, color: Colors.white, size: 14)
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

// ── Team card ─────────────────────────────────────────────────────────────────

class _TeamCard extends StatelessWidget {
  const _TeamCard(
      {required this.teamName, required this.selected, required this.onTap});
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

// ── Choice card ───────────────────────────────────────────────────────────────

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
                color:
                    selected ? AppTheme.primary : const Color(0xFF9EAD9E),
                size: 28,
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color:
                      selected ? AppTheme.primary : const Color(0xFF2D3D2D),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 11, color: Color(0xFF9EAD9E), height: 1.3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
