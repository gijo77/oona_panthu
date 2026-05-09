import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/press_scale.dart';
import '../../../auth/auth.dart';
import '../../domain/entities/player.dart';
import '../../domain/entities/team.dart';
import '../../infra/providers/match_providers.dart';

class CreateMatchPage extends ConsumerStatefulWidget {
  const CreateMatchPage({super.key});

  @override
  ConsumerState<CreateMatchPage> createState() => _CreateMatchPageState();
}

class _CreateMatchPageState extends ConsumerState<CreateMatchPage>
    with SingleTickerProviderStateMixin {
  int _step = 0; // 0 = Team A, 1 = Team B
  String _teamAName = '';
  final List<String> _teamAPlayers =
      List.filled(AppConstants.playersPerTeam, '');
  String _teamBName = '';
  final List<String> _teamBPlayers =
      List.filled(AppConstants.playersPerTeam, '');
  bool _creating = false;

  late final AnimationController _slideCtrl;

  @override
  void initState() {
    super.initState();
    _slideCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
    _slideCtrl.forward();
  }

  @override
  void dispose() {
    _slideCtrl.dispose();
    super.dispose();
  }

  int _filledCount(List<String> players) =>
      players.where((n) => n.trim().isNotEmpty).length;

  bool _stepAValid() =>
      _teamAName.trim().isNotEmpty &&
      _filledCount(_teamAPlayers) == AppConstants.playersPerTeam;

  bool _stepBValid() =>
      _teamBName.trim().isNotEmpty &&
      _filledCount(_teamBPlayers) == AppConstants.playersPerTeam;

  void _goToTeamB() {
    if (!_stepAValid()) {
      _showSnack(_teamAName.trim().isEmpty
          ? 'Enter a name for Team A'
          : 'Fill in all ${AppConstants.playersPerTeam} player names for Team A');
      return;
    }
    setState(() => _step = 1);
    _slideCtrl
      ..reset()
      ..forward();
  }

  Future<void> _createMatch() async {
    if (!_stepBValid()) {
      _showSnack(_teamBName.trim().isEmpty
          ? 'Enter a name for Team B'
          : 'Fill in all ${AppConstants.playersPerTeam} player names for Team B');
      return;
    }
    final user = ref.read(currentUserProvider);
    if (user == null) {
      _showSnack('Not signed in');
      return;
    }
    setState(() => _creating = true);
    try {
      final repo = ref.read(matchRepositoryProvider);
      final match = await repo.createMatch(
        createdBy: user.uid,
        teamA: Team(
          name: _teamAName.trim(),
          players: _teamAPlayers
              .where((n) => n.trim().isNotEmpty)
              .map((n) => Player(name: n.trim()))
              .toList(),
        ),
        teamB: Team(
          name: _teamBName.trim(),
          players: _teamBPlayers
              .where((n) => n.trim().isNotEmpty)
              .map((n) => Player(name: n.trim()))
              .toList(),
        ),
      );
      log('Created match: ${match.id}');
      if (!mounted) return;
      context.go('/match/${match.id}/toss');
    } catch (e) {
      if (mounted) _showSnack('Error creating match: $e');
      log(' Error creating match: $e');
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ─────────────────────────────────────────────
            Container(
              decoration:
                  const BoxDecoration(gradient: AppTheme.headerGradient),
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      if (_step == 1) {
                        setState(() => _step = 0);
                        _slideCtrl
                          ..reset()
                          ..forward();
                      } else {
                        context.pop();
                      }
                    },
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
                          'New Match',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _step == 0 ? 'Step 1 of 2 — Team A' : 'Step 2 of 2 — Team B',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Step progress bar ─────────────────────────────────
            Container(
              color: Colors.white,
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: _StepIndicator(step: _step),
            ),

            // ── Form ─────────────────────────────────────────────
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                transitionBuilder: (child, anim) => SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.15, 0),
                    end: Offset.zero,
                  ).animate(
                      CurvedAnimation(parent: anim, curve: Curves.easeOut)),
                  child: FadeTransition(opacity: anim, child: child),
                ),
                child: _step == 0
                    ? _TeamForm(
                        key: const ValueKey('teamA'),
                        teamLabel: 'Team A',
                        teamName: _teamAName,
                        players: _teamAPlayers,
                        onNameChanged: (v) =>
                            setState(() => _teamAName = v),
                        onPlayerChanged: (i, v) =>
                            setState(() => _teamAPlayers[i] = v),
                      )
                    : _TeamForm(
                        key: const ValueKey('teamB'),
                        teamLabel: 'Team B',
                        teamName: _teamBName,
                        players: _teamBPlayers,
                        onNameChanged: (v) =>
                            setState(() => _teamBName = v),
                        onPlayerChanged: (i, v) =>
                            setState(() => _teamBPlayers[i] = v),
                      ),
              ),
            ),

            // ── Bottom action ─────────────────────────────────────
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                children: [
                  // Player fill progress
                  _PlayerProgress(
                    filled: _step == 0
                        ? _filledCount(_teamAPlayers)
                        : _filledCount(_teamBPlayers),
                    total: AppConstants.playersPerTeam,
                  ),
                  const SizedBox(height: 12),
                  PressScale(
                    enabled: !_creating,
                    child: FilledButton.icon(
                      onPressed: _creating
                          ? null
                          : (_step == 0 ? _goToTeamB : _createMatch),
                      icon: _creating
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.5, color: Colors.white))
                          : Icon(_step == 0
                              ? Icons.arrow_forward_rounded
                              : Icons.check_rounded),
                      label: Text(_step == 0
                          ? 'Next: Team B'
                          : 'Create Match'),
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

// ── Step indicator ──────────────────────────────────────────────────────

class _StepIndicator extends StatelessWidget {
  const _StepIndicator({required this.step});
  final int step;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StepDot(index: 0, current: step, label: 'Team A'),
        Expanded(
          child: Container(
            height: 2,
            color: step > 0 ? AppTheme.primary : const Color(0xFFDDE8DD),
          ),
        ),
        _StepDot(index: 1, current: step, label: 'Team B'),
      ],
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot(
      {required this.index, required this.current, required this.label});
  final int index;
  final int current;
  final String label;

  @override
  Widget build(BuildContext context) {
    final done = current > index;
    final active = current == index;
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done || active ? AppTheme.primary : const Color(0xFFDDE8DD),
          ),
          child: Center(
            child: done
                ? const Icon(Icons.check_rounded, color: Colors.white, size: 16)
                : Text(
                    '${index + 1}',
                    style: TextStyle(
                      color: active ? Colors.white : const Color(0xFF9EAD9E),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: active ? FontWeight.w700 : FontWeight.normal,
            color: active ? AppTheme.primary : const Color(0xFF9EAD9E),
          ),
        ),
      ],
    );
  }
}

// ── Player progress bar ─────────────────────────────────────────────────

class _PlayerProgress extends StatelessWidget {
  const _PlayerProgress({required this.filled, required this.total});
  final int filled;
  final int total;

  @override
  Widget build(BuildContext context) {
    final complete = filled == total;
    return Row(
      children: [
        Icon(
          complete ? Icons.people_rounded : Icons.people_outline_rounded,
          size: 18,
          color: complete ? AppTheme.primary : const Color(0xFF9EAD9E),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: filled / total,
              backgroundColor: const Color(0xFFDDE8DD),
              color: complete ? AppTheme.primary : AppTheme.primaryMid,
              minHeight: 6,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$filled / $total players',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: complete ? AppTheme.primary : const Color(0xFF9EAD9E),
          ),
        ),
      ],
    );
  }
}

// ── Team form ───────────────────────────────────────────────────────────

class _TeamForm extends StatelessWidget {
  const _TeamForm({
    super.key,
    required this.teamLabel,
    required this.teamName,
    required this.players,
    required this.onNameChanged,
    required this.onPlayerChanged,
  });

  final String teamLabel;
  final String teamName;
  final List<String> players;
  final ValueChanged<String> onNameChanged;
  final void Function(int, String) onPlayerChanged;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      children: [
        Text(
          '$teamLabel Details',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2D3D2D),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          decoration: InputDecoration(
            labelText: '$teamLabel name',
            prefixIcon: const Icon(Icons.shield_outlined),
          ),
          textCapitalization: TextCapitalization.words,
          onChanged: onNameChanged,
          controller: TextEditingController(text: teamName)
            ..selection = TextSelection.collapsed(offset: teamName.length),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            const Icon(Icons.person_outline_rounded,
                size: 16, color: Color(0xFF6B7B6B)),
            const SizedBox(width: 6),
            Text(
              'Players (${AppConstants.playersPerTeam} required)',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF6B7B6B),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...List.generate(AppConstants.playersPerTeam, (i) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: players[i].trim().isNotEmpty
                        ? AppTheme.primary
                        : const Color(0xFFDDE8DD),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        color: players[i].trim().isNotEmpty
                            ? Colors.white
                            : const Color(0xFF9EAD9E),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      labelText: 'Player ${i + 1}',
                      isDense: true,
                    ),
                    textCapitalization: TextCapitalization.words,
                    textInputAction: i < AppConstants.playersPerTeam - 1
                        ? TextInputAction.next
                        : TextInputAction.done,
                    onChanged: (v) => onPlayerChanged(i, v),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
