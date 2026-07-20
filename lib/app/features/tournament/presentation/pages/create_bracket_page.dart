import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../auth/infra/providers/auth_providers.dart';
import '../../domain/bracket/bracket_plan.dart';
import '../../infra/providers/tournament_providers.dart';
import '../widgets/series_settings_card.dart';
import '../widgets/team_picker_sheet.dart';

const _minTeams = 2;
const _maxTeams = 32;

/// Build a knockout **bracket schedule** from a chosen number of teams.
///
/// Unlike [CreateTournamentPage], slots can be free-text *or* linked to a
/// registered team, and the bracket is generated immediately so the organiser
/// can edit names and set per-match date/time/venue from the detail page.
class CreateBracketPage extends ConsumerStatefulWidget {
  const CreateBracketPage({super.key});

  @override
  ConsumerState<CreateBracketPage> createState() => _CreateBracketPageState();
}

class _CreateBracketPageState extends ConsumerState<CreateBracketPage> {
  final _nameCtrl = TextEditingController();
  int _teamCount = 8;
  int _prizeCount = 1;
  bool _seriesEnabled = false;
  int _seriesLength = 3;
  bool _cleanSweep = false;
  bool _creating = false;

  // One controller per slot; linked registered-team id by slot index (if any).
  final List<TextEditingController> _slotCtrls = [];
  final Map<int, String> _linkedIdByIndex = {};

  @override
  void initState() {
    super.initState();
    _resizeSlots(_teamCount);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    for (final c in _slotCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  /// Grow/shrink the slot controller list, preserving existing entries.
  void _resizeSlots(int count) {
    while (_slotCtrls.length < count) {
      _slotCtrls.add(TextEditingController());
    }
    while (_slotCtrls.length > count) {
      _slotCtrls.removeLast().dispose();
      _linkedIdByIndex.remove(_slotCtrls.length);
    }
  }

  void _setCount(int count) {
    final clamped = count.clamp(_minTeams, _maxTeams);
    setState(() {
      _resizeSlots(clamped);
      _teamCount = clamped;
      final maxPrize = BracketPlan.compute(clamped).maxPrizeCount;
      if (_prizeCount > maxPrize) _prizeCount = maxPrize;
    });
  }

  Future<void> _pickTeamForSlot(int index) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final picked = await showTeamPicker(context, user.uid);
    if (picked == null) return;
    setState(() {
      _slotCtrls[index].text = picked.name;
      _linkedIdByIndex[index] = picked.id;
    });
  }

  String? _validationError() {
    if (_nameCtrl.text.trim().isEmpty) return 'Enter a bracket name';
    for (int i = 0; i < _teamCount; i++) {
      if (_slotCtrls[i].text.trim().isEmpty) {
        return 'Enter a name for team ${i + 1}';
      }
    }
    return null;
  }

  Future<void> _create() async {
    final err = _validationError();
    if (err != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() => _creating = true);
    try {
      final names =
          List.generate(_teamCount, (i) => _slotCtrls[i].text.trim());
      // Only keep links whose typed name still matches the picked team, so an
      // organiser who edited the text after linking gets a free-text slot.
      final tournament =
          await ref.read(tournamentRepositoryProvider).createBracket(
                name: _nameCtrl.text.trim(),
                createdBy: user.uid,
                teamNames: names,
                linkedTeamIdByIndex: Map.of(_linkedIdByIndex),
                prizeCount: _prizeCount,
                seriesEnabled: _seriesEnabled,
                seriesLength: _seriesEnabled ? _seriesLength : 1,
                cleanSweepRule: _cleanSweep,
              );
      if (!mounted) return;
      context.go('/tournament/${tournament.id}');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = BracketPlan.compute(_teamCount);

    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F0),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              decoration:
                  const BoxDecoration(gradient: AppTheme.headerGradient),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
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
                      child: const Icon(Icons.arrow_back_rounded,
                          color: Colors.white, size: 20),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'New Bracket',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _FormCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel('Bracket Name'),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _nameCtrl,
                          decoration: _inputDecoration('e.g. Summer Cup 2026'),
                          onChanged: (_) => setState(() {}),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Team count
                  _FormCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel('Number of Teams'),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _StepperButton(
                              icon: Icons.remove_rounded,
                              onTap: _teamCount > _minTeams
                                  ? () => _setCount(_teamCount - 1)
                                  : null,
                            ),
                            Expanded(
                              child: Center(
                                child: Text(
                                  '$_teamCount',
                                  style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.primary,
                                  ),
                                ),
                              ),
                            ),
                            _StepperButton(
                              icon: Icons.add_rounded,
                              onTap: _teamCount < _maxTeams
                                  ? () => _setCount(_teamCount + 1)
                                  : null,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          plan.byeCount > 0
                              ? '${plan.totalRounds} rounds • ${plan.byeCount} bye${plan.byeCount == 1 ? '' : 's'} (bracket size ${plan.bracketSize})'
                              : '${plan.totalRounds} rounds • no byes',
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xFF6B7B6B)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Prizes
                  _FormCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel('Prizes (Trophy count)'),
                        const SizedBox(height: 10),
                        Row(
                          children: List.generate(4, (i) {
                            final count = i + 1;
                            final disabled = count > plan.maxPrizeCount;
                            return Expanded(
                              child: Padding(
                                padding:
                                    EdgeInsets.only(right: i == 3 ? 0 : 8),
                                child: _PrizeChip(
                                  count: count,
                                  selected: _prizeCount == count,
                                  disabled: disabled,
                                  onTap: disabled
                                      ? null
                                      : () =>
                                          setState(() => _prizeCount = count),
                                ),
                              ),
                            );
                          }),
                        ),
                        if (_prizeCount >= 3 && plan.supportsThirdPlace)
                          const Padding(
                            padding: EdgeInsets.only(top: 10),
                            child: Text(
                              'A 3rd-place playoff will be added between the semi-final losers.',
                              style: TextStyle(
                                  fontSize: 11,
                                  fontStyle: FontStyle.italic,
                                  color: AppTheme.primary),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Match series + rules
                  _FormCard(
                    child: SeriesSettingsCard(
                      seriesEnabled: _seriesEnabled,
                      seriesLength: _seriesLength,
                      cleanSweep: _cleanSweep,
                      onSeriesToggle: (v) =>
                          setState(() => _seriesEnabled = v),
                      onLengthChanged: (v) =>
                          setState(() => _seriesLength = v),
                      onSweepToggle: (v) => setState(() => _cleanSweep = v),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Team names
                  _FormCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel('Team Names'),
                        const SizedBox(height: 6),
                        const Text(
                          'Type a name, or tap the people icon to pick a registered team.',
                          style: TextStyle(
                              fontSize: 11, color: Color(0xFF6B7B6B)),
                        ),
                        const SizedBox(height: 12),
                        for (int i = 0; i < _teamCount; i++) ...[
                          _SlotRow(
                            index: i,
                            controller: _slotCtrls[i],
                            linked: _linkedIdByIndex.containsKey(i),
                            onPick: () => _pickTeamForSlot(i),
                            onChanged: () {
                              // Editing the text breaks the registered link.
                              if (_linkedIdByIndex.containsKey(i)) {
                                setState(() => _linkedIdByIndex.remove(i));
                              }
                            },
                          ),
                          if (i < _teamCount - 1) const SizedBox(height: 10),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  GestureDetector(
                    onTap: _creating ? null : _create,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 54,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppTheme.primary, AppTheme.primaryMid],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primary.withValues(alpha: 0.3),
                            blurRadius: 14,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Center(
                        child: _creating
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.5, color: Colors.white),
                              )
                            : const Text(
                                'Generate Bracket',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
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

InputDecoration _inputDecoration(String hint) => InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF5F7F5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );

class _SlotRow extends StatelessWidget {
  const _SlotRow({
    required this.index,
    required this.controller,
    required this.linked,
    required this.onPick,
    required this.onChanged,
  });

  final int index;
  final TextEditingController controller;
  final bool linked;
  final VoidCallback onPick;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 26,
          child: Text(
            '${index + 1}.',
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF9EAD9E)),
          ),
        ),
        Expanded(
          child: TextField(
            controller: controller,
            onChanged: (_) => onChanged(),
            decoration: _inputDecoration('Team ${index + 1}').copyWith(
              prefixIcon: linked
                  ? const Icon(Icons.link_rounded,
                      size: 18, color: AppTheme.primary)
                  : null,
              prefixIconConstraints:
                  const BoxConstraints(minWidth: 34, minHeight: 0),
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onPick,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.groups_rounded,
                size: 20, color: AppTheme.primary),
          ),
        ),
      ],
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: enabled
              ? AppTheme.primary.withValues(alpha: 0.1)
              : const Color(0xFFF0F0F0),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon,
            color: enabled ? AppTheme.primary : const Color(0xFFB0B0B0)),
      ),
    );
  }
}

class _PrizeChip extends StatelessWidget {
  const _PrizeChip({
    required this.count,
    required this.selected,
    required this.disabled,
    required this.onTap,
  });
  final int count;
  final bool selected;
  final bool disabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bg = disabled
        ? const Color(0xFFF0F0F0)
        : (selected ? AppTheme.primary : const Color(0xFFF5F7F5));
    final fg = disabled
        ? const Color(0xFFB0B0B0)
        : (selected ? Colors.white : const Color(0xFF4A6A4A));
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            '$count',
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w800, color: fg),
          ),
        ),
      ),
    );
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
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
      child: child,
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: Color(0xFF6B7B6B),
      ),
    );
  }
}
