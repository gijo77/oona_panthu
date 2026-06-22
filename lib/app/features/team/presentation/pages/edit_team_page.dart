import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/result/result.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../user_profile/domain/entities/user_profile_entity.dart';
import '../../domain/entities/team_entity.dart';
import '../../infra/providers/team_providers.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Constants
// ─────────────────────────────────────────────────────────────────────────────

const _kPlayersPerTeam = AppConstants.playersPerTeam;
const _kSquadSize = AppConstants.squadSize;

// ─────────────────────────────────────────────────────────────────────────────
// Entry widget — loads team then shows the form
// ─────────────────────────────────────────────────────────────────────────────

class EditTeamPage extends ConsumerWidget {
  const EditTeamPage({super.key, required this.teamId});
  final String teamId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teamAsync = ref.watch(teamByIdProvider(teamId));
    return teamAsync.when(
      loading: () => const Scaffold(
        backgroundColor: Color(0xFFF0F7F0),
        body: Center(
            child: CircularProgressIndicator(color: AppTheme.primary)),
      ),
      error: (e, _) => Scaffold(
        body: Center(child: Text('Error loading team: $e')),
      ),
      data: (team) {
        if (team == null) {
          return Scaffold(
            body: Center(
              child: Text('Team not found',
                  style: TextStyle(color: Colors.grey.shade500)),
            ),
          );
        }
        return _EditTeamForm(team: team);
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Edit Team Form
// ─────────────────────────────────────────────────────────────────────────────

class _EditTeamForm extends ConsumerStatefulWidget {
  const _EditTeamForm({required this.team});
  final TeamEntity team;

  @override
  ConsumerState<_EditTeamForm> createState() => _EditTeamFormState();
}

class _EditTeamFormState extends ConsumerState<_EditTeamForm>
    with TickerProviderStateMixin {
  late final TextEditingController _teamNameCtrl;
  late final FocusNode _teamNameFocus;
  late final List<TextEditingController> _playerCtrls;
  late final List<String?> _playerUids;
  late int _captainIndex;
  bool _saving = false;
  String? _error;

  late final AnimationController _headerCtrl;
  late final Animation<double> _headerAnim;
  late final List<AnimationController> _rowCtrls;

  @override
  void initState() {
    super.initState();

    final t = widget.team;
    _teamNameCtrl = TextEditingController(text: t.name);
    _teamNameFocus = FocusNode();
    _captainIndex = t.captainIndex;

    _playerCtrls = List.generate(
      _kSquadSize,
      (i) => TextEditingController(
          text: i < t.players.length ? t.players[i].name : ''),
    );
    _playerUids = List.generate(
      _kSquadSize,
      (i) => i < t.players.length ? t.players[i].uid : null,
    );

    _headerCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450));
    _headerAnim =
        CurvedAnimation(parent: _headerCtrl, curve: Curves.easeOut);

    _rowCtrls = List.generate(_kSquadSize, (_) {
      return AnimationController(
          vsync: this, duration: const Duration(milliseconds: 350));
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _headerCtrl.forward();
      for (int i = 0; i < _kSquadSize; i++) {
        await Future.delayed(Duration(milliseconds: 60 + i * 55));
        if (mounted) _rowCtrls[i].forward();
      }
    });

    for (final ctrl in _playerCtrls) {
      ctrl.addListener(() => setState(() {}));
    }
    _teamNameCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _headerCtrl.dispose();
    for (final c in _rowCtrls) {
      c.dispose();
    }
    _teamNameCtrl.dispose();
    _teamNameFocus.dispose();
    for (final c in _playerCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  int get _filledCount =>
      _playerCtrls.where((c) => c.text.trim().isNotEmpty).length;

  bool get _startersFilled =>
      _playerCtrls.take(_kPlayersPerTeam).every((c) => c.text.trim().isNotEmpty);

  bool get _isValid =>
      _teamNameCtrl.text.trim().isNotEmpty && _startersFilled;

  Future<void> _openPlayerPicker(int index) async {
    final selected = await showModalBottomSheet<UserProfileEntity>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PlayerPickerSheet(
        alreadyPickedUids: _playerUids
            .asMap()
            .entries
            .where((e) => e.key != index && e.value != null)
            .map((e) => e.value!)
            .toList(),
      ),
    );
    if (selected != null && mounted) {
      setState(() {
        _playerCtrls[index].text = selected.playerName;
        _playerUids[index] = selected.uid;
      });
    }
  }

  void _clearPlayer(int index) {
    setState(() {
      _playerCtrls[index].clear();
      _playerUids[index] = null;
      if (_captainIndex == index) _captainIndex = 0;
    });
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_isValid) {
      setState(
          () => _error = AppLocalizations.of(context)!.fillAllPlayers);
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });

    // Include starters + any filled substitute slots
    final players = <TeamPlayer>[];
    for (int i = 0; i < _kSquadSize; i++) {
      final name = _playerCtrls[i].text.trim();
      if (i < _kPlayersPerTeam || name.isNotEmpty) {
        players.add(TeamPlayer(name: name, uid: _playerUids[i]));
      }
    }

    final updatedTeam = widget.team.copyWith(
      name: _teamNameCtrl.text.trim(),
      players: players,
      captainIndex: _captainIndex,
    );

    final result =
        await ref.read(teamRepositoryProvider).updateTeam(updatedTeam);

    if (!mounted) return;
    setState(() => _saving = false);

    switch (result) {
      case Success():
        ref.invalidate(myTeamsProvider(widget.team.createdBy));
        ref.invalidate(teamByIdProvider(widget.team.id));
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.saveTeam),
            backgroundColor: AppTheme.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
          ),
        );
        context.pop();
      case Failure(:final message):
        setState(() => _error = message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F0),
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ─────────────────────────────────────
            FadeTransition(
              opacity: _headerAnim,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, -0.3),
                  end: Offset.zero,
                ).animate(_headerAnim),
                child: _EditTeamHeader(title: l.editTeam),
              ),
            ),

            // ── Scrollable body ────────────────────────────
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, anim) =>
                        SizeTransition(sizeFactor: anim, child: child),
                    child: _error != null
                        ? _ErrorBanner(
                            key: const ValueKey('err'), message: _error!)
                        : const SizedBox.shrink(key: ValueKey('no-err')),
                  ),

                  // Team name card
                  FadeTransition(
                    opacity: _headerAnim,
                    child: _TeamNameCard(
                      controller: _teamNameCtrl,
                      focusNode: _teamNameFocus,
                      hint: l.teamNameHint,
                      label: l.teamNameLabel,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Progress bar
                  _ProgressBar(filled: _filledCount, total: _kPlayersPerTeam),
                  const SizedBox(height: 16),

                  // Section label
                  Row(
                    children: [
                      const Icon(Icons.group_rounded,
                          size: 16, color: Color(0xFF6B7B6B)),
                      const SizedBox(width: 6),
                      Text(
                        '${l.selectCaptain} · tap ⭐ to set',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF6B7B6B),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Starter rows (0–6)
                  ...List.generate(_kPlayersPerTeam, (i) {
                    return FadeTransition(
                      opacity: CurvedAnimation(
                          parent: _rowCtrls[i], curve: Curves.easeOut),
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.08, 0),
                          end: Offset.zero,
                        ).animate(CurvedAnimation(
                            parent: _rowCtrls[i],
                            curve: Curves.easeOutCubic)),
                        child: _PlayerRow(
                          index: i,
                          controller: _playerCtrls[i],
                          linkedUid: _playerUids[i],
                          isCaptain: _captainIndex == i,
                          onCaptainTap: () =>
                              setState(() => _captainIndex = i),
                          onPickTap: () => _openPlayerPicker(i),
                          onClear: _playerCtrls[i].text.isNotEmpty
                              ? () => _clearPlayer(i)
                              : null,
                          onChanged: (_) => setState(() {}),
                          onNext: i < _kPlayersPerTeam - 1
                              ? () => FocusScope.of(context).nextFocus()
                              : null,
                        ),
                      ),
                    );
                  }),

                  // Substitute section header
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Container(
                        width: 3,
                        height: 14,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8A020),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Substitutes (optional)',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFFE8A020),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Substitute rows (7–8)
                  ...List.generate(_kSquadSize - _kPlayersPerTeam, (j) {
                    final i = _kPlayersPerTeam + j;
                    return FadeTransition(
                      opacity: CurvedAnimation(
                          parent: _rowCtrls[i], curve: Curves.easeOut),
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.08, 0),
                          end: Offset.zero,
                        ).animate(CurvedAnimation(
                            parent: _rowCtrls[i],
                            curve: Curves.easeOutCubic)),
                        child: _PlayerRow(
                          index: i,
                          controller: _playerCtrls[i],
                          linkedUid: _playerUids[i],
                          isCaptain: false,
                          onCaptainTap: null,
                          isSubstitute: true,
                          onPickTap: () => _openPlayerPicker(i),
                          onClear: _playerCtrls[i].text.isNotEmpty
                              ? () => _clearPlayer(i)
                              : null,
                          onChanged: (_) => setState(() {}),
                          onNext: j < _kSquadSize - _kPlayersPerTeam - 1
                              ? () => FocusScope.of(context).nextFocus()
                              : null,
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 24),
                ],
              ),
            ),

            // ── Sticky save button ─────────────────────────
            _SaveBar(
              enabled: _isValid && !_saving,
              loading: _saving,
              label: l.saveTeam,
              onTap: _save,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Header
// ─────────────────────────────────────────────────────────────────────────────

class _EditTeamHeader extends StatelessWidget {
  const _EditTeamHeader({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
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
              child: const Icon(Icons.arrow_back,
                  color: Colors.white, size: 20),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Team name card
// ─────────────────────────────────────────────────────────────────────────────

class _TeamNameCard extends StatefulWidget {
  const _TeamNameCard({
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.label,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final String label;

  @override
  State<_TeamNameCard> createState() => _TeamNameCardState();
}

class _TeamNameCardState extends State<_TeamNameCard> {
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(() {
      if (mounted) setState(() => _focused = widget.focusNode.hasFocus);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _focused
              ? AppTheme.primary.withValues(alpha: 0.5)
              : Colors.transparent,
          width: 1.8,
        ),
        boxShadow: [
          BoxShadow(
            color: _focused
                ? AppTheme.primary.withValues(alpha: 0.10)
                : Colors.black.withValues(alpha: 0.05),
            blurRadius: _focused ? 18 : 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: _focused
                      ? AppTheme.primary.withValues(alpha: 0.12)
                      : const Color(0xFFF0F7F0),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.shield_rounded,
                    size: 16,
                    color: _focused
                        ? AppTheme.primary
                        : const Color(0xFF9EAD9E)),
              ),
              const SizedBox(width: 10),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color:
                      _focused ? AppTheme.primary : const Color(0xFF9EAD9E),
                ),
              ),
            ],
          ),
          TextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            decoration: InputDecoration(
              hintText: widget.hint,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              fillColor: Colors.transparent,
              hintStyle:
                  const TextStyle(color: Color(0xFFB0C0B0), fontSize: 15),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 0, vertical: 10),
            ),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A2E1A),
            ),
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Progress bar
// ─────────────────────────────────────────────────────────────────────────────

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.filled, required this.total});
  final int filled;
  final int total;

  @override
  Widget build(BuildContext context) {
    final pct = filled / total;
    final complete = filled == total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '$filled / $total players',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color:
                    complete ? AppTheme.primary : const Color(0xFF6B7B6B),
              ),
            ),
            if (complete)
              const Row(
                children: [
                  Icon(Icons.check_circle_rounded,
                      size: 14, color: AppTheme.primary),
                  SizedBox(width: 4),
                  Text('Ready!',
                      style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w700)),
                ],
              ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: pct),
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutCubic,
            builder: (_, val, __) => LinearProgressIndicator(
              value: val,
              minHeight: 8,
              backgroundColor: const Color(0xFFDDE8DD),
              valueColor: AlwaysStoppedAnimation(
                complete ? AppTheme.primary : AppTheme.primaryMid,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Player Row
// ─────────────────────────────────────────────────────────────────────────────

class _PlayerRow extends StatefulWidget {
  const _PlayerRow({
    required this.index,
    required this.controller,
    required this.linkedUid,
    required this.isCaptain,
    required this.onCaptainTap,
    required this.onPickTap,
    required this.onChanged,
    this.isSubstitute = false,
    this.onClear,
    this.onNext,
  });

  final int index;
  final TextEditingController controller;
  final String? linkedUid;
  final bool isCaptain;
  final VoidCallback? onCaptainTap;
  final VoidCallback onPickTap;
  final ValueChanged<String> onChanged;
  final bool isSubstitute;
  final VoidCallback? onClear;
  final VoidCallback? onNext;

  @override
  State<_PlayerRow> createState() => _PlayerRowState();
}

class _PlayerRowState extends State<_PlayerRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressCtrl;
  bool _focused = false;
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 80));
    _focusNode.addListener(() {
      if (mounted) setState(() => _focused = _focusNode.hasFocus);
    });
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  bool get _filled => widget.controller.text.trim().isNotEmpty;
  bool get _fromRegistry => widget.linkedUid != null;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.isCaptain
              ? const Color(0xFFF59E0B).withValues(alpha: 0.7)
              : _focused
                  ? AppTheme.primary.withValues(alpha: 0.4)
                  : Colors.transparent,
          width: 1.8,
        ),
        boxShadow: [
          BoxShadow(
            color: widget.isCaptain
                ? const Color(0xFFF59E0B).withValues(alpha: 0.12)
                : _focused
                    ? AppTheme.primary.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.04),
            blurRadius: widget.isCaptain || _focused ? 14 : 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.isCaptain
                    ? const Color(0xFFF59E0B)
                    : widget.isSubstitute
                        ? (_filled
                            ? const Color(0xFFE8A020)
                            : const Color(0xFFF5E8CC))
                        : _filled
                            ? AppTheme.primary
                            : const Color(0xFFDDE8DD),
              ),
              child: Center(
                child: widget.isCaptain
                    ? const Text('⭐', style: TextStyle(fontSize: 14))
                    : widget.isSubstitute
                        ? Text(
                            'S${widget.index - _kPlayersPerTeam + 1}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _filled
                                  ? Colors.white
                                  : const Color(0xFFBCA060),
                            ),
                          )
                        : Text(
                            '${widget.index + 1}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _filled
                                  ? Colors.white
                                  : const Color(0xFF9EAD9E),
                            ),
                          ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _fromRegistry
                  ? _RegistryChip(
                      name: widget.controller.text,
                      onRemove: widget.onClear ?? () {},
                    )
                  : TextField(
                      controller: widget.controller,
                      focusNode: _focusNode,
                      decoration: InputDecoration(
                        hintText: widget.isSubstitute
                            ? 'Sub ${widget.index - _kPlayersPerTeam + 1} (optional)'
                            : 'Player ${widget.index + 1}',
                        hintStyle: const TextStyle(
                            color: Color(0xFFB0C0B0), fontSize: 14),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        fillColor: Colors.transparent,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        suffixIcon: _filled
                            ? GestureDetector(
                                onTap: widget.onClear,
                                child: const Icon(Icons.close_rounded,
                                    size: 16, color: Color(0xFFB0C0B0)),
                              )
                            : null,
                      ),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A2E1A),
                      ),
                      textCapitalization: TextCapitalization.words,
                      textInputAction: widget.onNext != null
                          ? TextInputAction.next
                          : TextInputAction.done,
                      onSubmitted: (_) => widget.onNext?.call(),
                      onChanged: widget.onChanged,
                    ),
            ),
            if (!widget.isSubstitute)
              _IconBtn(
                onTap: widget.onCaptainTap,
                tooltip: 'Set captain',
                icon: widget.isCaptain
                    ? Icons.star_rounded
                    : Icons.star_border_rounded,
                color: widget.isCaptain
                    ? const Color(0xFFF59E0B)
                    : const Color(0xFFB0C0B0),
              ),
            _IconBtn(
              onTap: widget.onPickTap,
              tooltip: 'Choose from registered players',
              icon: Icons.person_search_rounded,
              color: _fromRegistry
                  ? AppTheme.primary
                  : const Color(0xFFB0C0B0),
            ),
          ],
        ),
      ),
    );
  }
}

class _RegistryChip extends StatelessWidget {
  const _RegistryChip({required this.name, required this.onRemove});
  final String name;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppTheme.primary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(20),
            border:
                Border.all(color: AppTheme.primary.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.verified_user_rounded,
                  size: 12, color: AppTheme.primary),
              const SizedBox(width: 5),
              Text(
                name,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        GestureDetector(
          onTap: onRemove,
          child: const Icon(Icons.close_rounded,
              size: 16, color: Color(0xFFB0C0B0)),
        ),
      ],
    );
  }
}

class _IconBtn extends StatelessWidget {
  const _IconBtn({
    required this.onTap,
    required this.icon,
    required this.color,
    required this.tooltip,
  });
  final VoidCallback? onTap;
  final IconData icon;
  final Color color;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 22, color: color),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sticky Save Bar
// ─────────────────────────────────────────────────────────────────────────────

class _SaveBar extends StatelessWidget {
  const _SaveBar({
    required this.enabled,
    required this.loading,
    required this.label,
    required this.onTap,
  });
  final bool enabled;
  final bool loading;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, MediaQuery.paddingOf(context).bottom + 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F7F0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: AnimatedOpacity(
        opacity: enabled ? 1.0 : 0.55,
        duration: const Duration(milliseconds: 200),
        child: GestureDetector(
          onTap: enabled ? onTap : null,
          child: Container(
            height: 56,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primary, AppTheme.primaryMid],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: enabled
                  ? [
                      BoxShadow(
                        color: AppTheme.primary.withValues(alpha: 0.35),
                        blurRadius: 18,
                        offset: const Offset(0, 7),
                      )
                    ]
                  : [],
            ),
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2.5),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.save_rounded,
                            color: Colors.white, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Player Picker Bottom Sheet (copied from create_team_page)
// ─────────────────────────────────────────────────────────────────────────────

class _PlayerPickerSheet extends ConsumerStatefulWidget {
  const _PlayerPickerSheet({required this.alreadyPickedUids});
  final List<String> alreadyPickedUids;

  @override
  ConsumerState<_PlayerPickerSheet> createState() =>
      _PlayerPickerSheetState();
}

class _PlayerPickerSheetState extends ConsumerState<_PlayerPickerSheet> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() => setState(() => _query = _searchCtrl.text));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final usersAsync = ref.watch(registeredUsersProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      expand: false,
      builder: (_, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFDDE8DD),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Icon(Icons.people_rounded,
                      color: AppTheme.primary, size: 22),
                  const SizedBox(width: 10),
                  Text(
                    l.registeredUsers,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A2E1A),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F7F0),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: l.searchPlayers,
                    prefixIcon: const Icon(Icons.search_rounded,
                        size: 20, color: Color(0xFF9EAD9E)),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding:
                        const EdgeInsets.symmetric(vertical: 13),
                    hintStyle: const TextStyle(
                        color: Color(0xFFB0C0B0), fontSize: 14),
                    fillColor: Colors.transparent,
                  ),
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: Color(0xFFF0F0F0)),
            Expanded(
              child: usersAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(
                      color: AppTheme.primary, strokeWidth: 2.5),
                ),
                error: (e, _) => Center(
                  child: Text('Error loading users',
                      style: TextStyle(color: Colors.grey.shade400)),
                ),
                data: (users) {
                  final filtered = _query.trim().isEmpty
                      ? users
                      : users
                          .where((u) => u.playerName
                              .toLowerCase()
                              .contains(_query.toLowerCase()))
                          .toList();

                  if (filtered.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.search_off_rounded,
                              size: 44, color: Colors.grey.shade300),
                          const SizedBox(height: 10),
                          Text(l.noUsersFound,
                              style: const TextStyle(
                                  color: Color(0xFF9EAD9E), fontSize: 14)),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final user = filtered[i];
                      final alreadyPicked =
                          widget.alreadyPickedUids.contains(user.uid);
                      return _UserTile(
                        user: user,
                        alreadyPicked: alreadyPicked,
                        onTap: alreadyPicked
                            ? null
                            : () => Navigator.of(context).pop(user),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({
    required this.user,
    required this.alreadyPicked,
    required this.onTap,
  });
  final UserProfileEntity user;
  final bool alreadyPicked;
  final VoidCallback? onTap;

  String get _initials {
    final parts =
        user.playerName.split(' ').where((s) => s.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
    }
    return user.playerName.isNotEmpty
        ? user.playerName.substring(0, 1).toUpperCase()
        : '?';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: alreadyPicked ? 0.45 : 1.0,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: alreadyPicked
                ? const Color(0xFFF5F7F5)
                : const Color(0xFFF8FBF8),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: alreadyPicked
                  ? Colors.transparent
                  : const Color(0xFFE8F0E8),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: alreadyPicked
                        ? [Colors.grey.shade300, Colors.grey.shade400]
                        : [AppTheme.primary, AppTheme.primaryMid],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Center(
                  child: Text(_initials,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.playerName,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: alreadyPicked
                            ? const Color(0xFF9EAD9E)
                            : const Color(0xFF1A2E1A),
                      ),
                    ),
                    if (user.location.isNotEmpty)
                      Row(
                        children: [
                          Icon(Icons.location_on_rounded,
                              size: 10,
                              color: alreadyPicked
                                  ? const Color(0xFFB0C0B0)
                                  : const Color(0xFF9EAD9E)),
                          const SizedBox(width: 2),
                          Text(
                            user.location,
                            style: TextStyle(
                              fontSize: 11,
                              color: alreadyPicked
                                  ? const Color(0xFFB0C0B0)
                                  : const Color(0xFF9EAD9E),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              if (alreadyPicked)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8E8E8),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('Added',
                      style: TextStyle(
                          fontSize: 10,
                          color: Color(0xFF9EAD9E),
                          fontWeight: FontWeight.w600)),
                )
              else
                const Icon(Icons.add_circle_outline_rounded,
                    size: 20, color: AppTheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Error Banner
// ─────────────────────────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEBEB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: Colors.redAccent, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message,
                style: const TextStyle(
                    color: Colors.redAccent, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
