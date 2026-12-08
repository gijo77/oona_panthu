import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/press_scale.dart';
import '../../../auth/auth.dart';
import '../../../team/domain/entities/team_entity.dart';
import '../../../team/infra/providers/team_providers.dart';
import '../../../user_profile/domain/entities/user_profile_entity.dart';
import '../../domain/entities/player.dart';
import '../../domain/entities/team.dart';
import '../../infra/providers/match_providers.dart';
import '../../../../core/widgets/broadcast_header.dart';
import 'match_setup_sheet.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Page
// ─────────────────────────────────────────────────────────────────────────────

class CreateMatchPage extends ConsumerStatefulWidget {
  const CreateMatchPage({super.key});

  @override
  ConsumerState<CreateMatchPage> createState() => _CreateMatchPageState();
}

class _CreateMatchPageState extends ConsumerState<CreateMatchPage>
    with SingleTickerProviderStateMixin {
  int _step = 0; // 0 = Team A, 1 = Team B

  // ── Team A ──
  final _teamANameCtrl = TextEditingController();
  final List<TextEditingController> _teamAPlayerCtrls =
      List.generate(AppConstants.squadSize, (_) => TextEditingController());
  final List<String?> _teamAPlayerUids =
      List.filled(AppConstants.squadSize, null);
  /// ID of the saved TeamEntity currently loaded into Team A (null = manual)
  String? _teamASourceId;

  // ── Team B ──
  final _teamBNameCtrl = TextEditingController();
  final List<TextEditingController> _teamBPlayerCtrls =
      List.generate(AppConstants.squadSize, (_) => TextEditingController());
  final List<String?> _teamBPlayerUids =
      List.filled(AppConstants.squadSize, null);
  /// ID of the saved TeamEntity currently loaded into Team B (null = manual)
  String? _teamBSourceId;

  bool _creating = false;
  MatchSetup _setup = const MatchSetup();

  late final AnimationController _slideCtrl;

  @override
  void initState() {
    super.initState();
    _slideCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
    _slideCtrl.forward();

    // Rebuild on every keystroke so progress bar & validation stay live
    for (final c in [..._teamAPlayerCtrls, ..._teamBPlayerCtrls]) {
      c.addListener(() => setState(() {}));
    }
    _teamANameCtrl.addListener(() => setState(() {}));
    _teamBNameCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _slideCtrl.dispose();
    _teamANameCtrl.dispose();
    _teamBNameCtrl.dispose();
    for (final c in [..._teamAPlayerCtrls, ..._teamBPlayerCtrls]) {
      c.dispose();
    }
    super.dispose();
  }

  // ── Helpers ───────────────────────────────────────────────

  int _filledCount(List<TextEditingController> ctrls) =>
      ctrls.where((c) => c.text.trim().isNotEmpty).length;

  bool _startersFilled(List<TextEditingController> ctrls) =>
      ctrls.take(AppConstants.playersPerTeam).every((c) => c.text.trim().isNotEmpty);

  bool _stepAValid() =>
      _teamANameCtrl.text.trim().isNotEmpty &&
      _startersFilled(_teamAPlayerCtrls);

  bool _stepBValid() =>
      _teamBNameCtrl.text.trim().isNotEmpty &&
      _startersFilled(_teamBPlayerCtrls);

  /// Fill all fields from a saved [TeamEntity] and record its source ID.
  void _applyTeam(
    TeamEntity team,
    TextEditingController nameCtrl,
    List<TextEditingController> playerCtrls,
    List<String?> playerUids,
    bool isTeamA,
  ) {
    nameCtrl.text = team.name;
    for (int i = 0; i < AppConstants.squadSize && i < team.players.length; i++) {
      playerCtrls[i].text = team.players[i].name;
      playerUids[i] = team.players[i].uid;
    }
    setState(() {
      if (isTeamA) { _teamASourceId = team.id; }
      else { _teamBSourceId = team.id; }
    });
  }

  void _clearPlayer(List<TextEditingController> ctrls, List<String?> uids, int i) {
    setState(() {
      ctrls[i].clear();
      uids[i] = null;
    });
  }

  // ── Navigation ────────────────────────────────────────────

  void _goToTeamB() {
    if (!_stepAValid()) {
      _showSnack(_teamANameCtrl.text.trim().isEmpty
          ? 'Enter a name for Team A'
          : 'Fill in all ${AppConstants.playersPerTeam} starter names for Team A');
      return;
    }
    setState(() => _step = 1);
    _slideCtrl..reset()..forward();
  }

  Future<void> _createMatch() async {
    if (!_stepBValid()) {
      _showSnack(_teamBNameCtrl.text.trim().isEmpty
          ? 'Enter a name for Team B'
          : 'Fill in all ${AppConstants.playersPerTeam} starter names for Team B');
      return;
    }
    final user = ref.read(currentUserProvider);
    if (user == null) { _showSnack('Not signed in'); return; }

    setState(() => _creating = true);
    try {
      List<Player> buildSquad(List<TextEditingController> ctrls) {
        final result = <Player>[];
        for (int i = 0; i < ctrls.length; i++) {
          final name = ctrls[i].text.trim();
          if (i < AppConstants.playersPerTeam || name.isNotEmpty) {
            result.add(Player(name: name));
          }
        }
        return result;
      }

      final match = await ref.read(matchRepositoryProvider).createMatch(
        createdBy: user.uid,
        teamA: Team(
          name: _teamANameCtrl.text.trim(),
          players: buildSquad(_teamAPlayerCtrls),
        ),
        teamB: Team(
          name: _teamBNameCtrl.text.trim(),
          players: buildSquad(_teamBPlayerCtrls),
        ),
        teamAId: _teamASourceId,
        teamBId: _teamBSourceId,
        format: _setup.format,
        muraiCount: _setup.muraiCount,
        ballType: _setup.ballType,
        scheduledAt: _setup.scheduledAt,
      );
      if (!mounted) return;
      context.go('/match/${match.id}/toss');
    } catch (e) {
      if (mounted) _showSnack('Error creating match: $e');
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  // ── Pickers ───────────────────────────────────────────────

  Future<void> _openTeamPicker(bool isTeamA) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    // The OTHER side's selected team ID is excluded from this picker
    final excludeId = isTeamA ? _teamBSourceId : _teamASourceId;
    final team = await showModalBottomSheet<TeamEntity>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _TeamPickerSheet(uid: user.uid, excludeTeamId: excludeId),
    );
    if (team != null && mounted) {
      if (isTeamA) {
        _applyTeam(team, _teamANameCtrl, _teamAPlayerCtrls, _teamAPlayerUids, true);
      } else {
        _applyTeam(team, _teamBNameCtrl, _teamBPlayerCtrls, _teamBPlayerUids, false);
      }
    }
  }

  Future<void> _openPlayerPicker(
    List<TextEditingController> ctrls,
    List<String?> uids,
    int index,
  ) async {
    final picked = await showModalBottomSheet<UserProfileEntity>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PlayerPickerSheet(
        alreadyPickedUids: uids
            .asMap()
            .entries
            .where((e) => e.key != index && e.value != null)
            .map((e) => e.value!)
            .toList(),
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        ctrls[index].text = picked.playerName;
        uids[index] = picked.uid;
      });
    }
  }

  // ── Build ─────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isTeamA = _step == 0;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ─────────────────────────────────────────────
            BroadcastHeader(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 42),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      if (_step == 1) {
                        setState(() => _step = 0);
                        _slideCtrl..reset()..forward();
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
                          isTeamA
                              ? 'Step 1 of 2 — Team A'
                              : 'Step 2 of 2 — Team B',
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

            // ── Step indicator ────────────────────────────────────
            Container(
              color: AppTheme.surface,
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: _StepIndicator(step: _step),
            ),

            // ── Form ──────────────────────────────────────────────
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                transitionBuilder: (child, anim) => SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.12, 0),
                    end: Offset.zero,
                  ).animate(CurvedAnimation(
                      parent: anim, curve: Curves.easeOutCubic)),
                  child: FadeTransition(opacity: anim, child: child),
                ),
                child: isTeamA
                    ? _TeamForm(
                        key: const ValueKey('A'),
                        teamLabel: 'Team A',
                        nameCtrl: _teamANameCtrl,
                        playerCtrls: _teamAPlayerCtrls,
                        playerUids: _teamAPlayerUids,
                        onPickTeam: () => _openTeamPicker(true),
                        onPickPlayer: (i) =>
                            _openPlayerPicker(_teamAPlayerCtrls, _teamAPlayerUids, i),
                        onClearPlayer: (i) =>
                            _clearPlayer(_teamAPlayerCtrls, _teamAPlayerUids, i),
                        onChanged: () => setState(() {}),
                      )
                    : _TeamForm(
                        key: const ValueKey('B'),
                        teamLabel: 'Team B',
                        nameCtrl: _teamBNameCtrl,
                        playerCtrls: _teamBPlayerCtrls,
                        playerUids: _teamBPlayerUids,
                        onPickTeam: () => _openTeamPicker(false),
                        onPickPlayer: (i) =>
                            _openPlayerPicker(_teamBPlayerCtrls, _teamBPlayerUids, i),
                        onClearPlayer: (i) =>
                            _clearPlayer(_teamBPlayerCtrls, _teamBPlayerUids, i),
                        onChanged: () => setState(() {}),
                      ),
              ),
            ),

            // ── Bottom bar ────────────────────────────────────────
            Container(
              color: AppTheme.surface,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                children: [
                  _PlayerProgress(
                    filled: _startersFilled(isTeamA ? _teamAPlayerCtrls : _teamBPlayerCtrls)
                        ? AppConstants.playersPerTeam
                        : _filledCount(
                            (isTeamA ? _teamAPlayerCtrls : _teamBPlayerCtrls)
                                .take(AppConstants.playersPerTeam)
                                .toList()),
                    total: AppConstants.playersPerTeam,
                  ),
                  const SizedBox(height: 12),
                  if (!isTeamA) ...[
                    OutlinedButton.icon(
                      onPressed: _creating
                          ? null
                          : () async {
                              final r =
                                  await showMatchSetupSheet(context, _setup);
                              if (r != null) setState(() => _setup = r);
                            },
                      icon: const Icon(Icons.tune_rounded, size: 18),
                      label: Text('Match setup · ${_setup.summary}'),
                    ),
                    const SizedBox(height: 8),
                  ],
                  PressScale(
                    enabled: !_creating,
                    child: FilledButton.icon(
                      onPressed: _creating
                          ? null
                          : (isTeamA ? _goToTeamB : _createMatch),
                      icon: _creating
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.5, color: Colors.white))
                          : Icon(isTeamA
                              ? Icons.arrow_forward_rounded
                              : Icons.check_rounded),
                      label: Text(isTeamA ? 'Next: Team B' : 'Create Match'),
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

// ─────────────────────────────────────────────────────────────────────────────
// Team Form
// ─────────────────────────────────────────────────────────────────────────────

class _TeamForm extends StatelessWidget {
  const _TeamForm({
    super.key,
    required this.teamLabel,
    required this.nameCtrl,
    required this.playerCtrls,
    required this.playerUids,
    required this.onPickTeam,
    required this.onPickPlayer,
    required this.onClearPlayer,
    required this.onChanged,
  });

  final String teamLabel;
  final TextEditingController nameCtrl;
  final List<TextEditingController> playerCtrls;
  final List<String?> playerUids;
  final VoidCallback onPickTeam;
  final void Function(int) onPickPlayer;
  final void Function(int) onClearPlayer;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      children: [
        // ── Section title ──────────────────────────────────
        Text(
          '$teamLabel Details',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppTheme.ink,
          ),
        ),
        const SizedBox(height: 14),

        // ── Team name row: text field + "My Teams" chip ────
        _TeamNameRow(
          ctrl: nameCtrl,
          label: '$teamLabel name',
          onPickTeam: onPickTeam,
          onChanged: onChanged,
        ),
        const SizedBox(height: 20),

        // ── Players section header ─────────────────────────
        Row(
          children: [
            Icon(Icons.group_rounded,
                size: 15, color: AppTheme.muted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Players · 7 starters, 2 subs · tap 👤 to pick',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.muted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // ── Starter rows (0–6) ─────────────────────────────
        ...List.generate(AppConstants.playersPerTeam, (i) {
          return _PlayerRow(
            index: i,
            controller: playerCtrls[i],
            linkedUid: playerUids[i],
            onPickTap: () => onPickPlayer(i),
            onClear: playerCtrls[i].text.isNotEmpty
                ? () => onClearPlayer(i)
                : null,
            onChanged: (_) => onChanged(),
            isLast: false,
          );
        }),

        // ── Substitute section ─────────────────────────────
        const SizedBox(height: 16),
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

        // ── Substitute rows (7–8) ──────────────────────────
        ...List.generate(AppConstants.squadSize - AppConstants.playersPerTeam, (j) {
          final i = AppConstants.playersPerTeam + j;
          return _PlayerRow(
            index: i,
            controller: playerCtrls[i],
            linkedUid: playerUids[i],
            isSubstitute: true,
            onPickTap: () => onPickPlayer(i),
            onClear: playerCtrls[i].text.isNotEmpty
                ? () => onClearPlayer(i)
                : null,
            onChanged: (_) => onChanged(),
            isLast: j == AppConstants.squadSize - AppConstants.playersPerTeam - 1,
          );
        }),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Team Name Row  (text field + "My Teams" picker button)
// ─────────────────────────────────────────────────────────────────────────────

class _TeamNameRow extends StatefulWidget {
  const _TeamNameRow({
    required this.ctrl,
    required this.label,
    required this.onPickTeam,
    required this.onChanged,
  });
  final TextEditingController ctrl;
  final String label;
  final VoidCallback onPickTeam;
  final VoidCallback onChanged;

  @override
  State<_TeamNameRow> createState() => _TeamNameRowState();
}

class _TeamNameRowState extends State<_TeamNameRow> {
  final _focus = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (mounted) setState(() => _focused = _focus.hasFocus);
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Text field card ──
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(16),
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
                    : Colors.black.withValues(alpha: 0.04),
                blurRadius: _focused ? 16 : 6,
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
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: _focused
                          ? AppTheme.primary.withValues(alpha: 0.10)
                          : AppTheme.bgLight,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Icon(Icons.shield_rounded,
                        size: 14,
                        color: _focused
                            ? AppTheme.primary
                            : AppTheme.muted),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    widget.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      color: _focused
                          ? AppTheme.primary
                          : AppTheme.muted,
                    ),
                  ),
                ],
              ),
              TextField(
                controller: widget.ctrl,
                focusNode: _focus,
                decoration: InputDecoration(
                  hintText: 'Enter team name',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  fillColor: Colors.transparent,
                  hintStyle: TextStyle(
                      color: AppTheme.faint, fontSize: 15),
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 0, vertical: 10),
                ),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.ink,
                ),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                onChanged: (_) => widget.onChanged(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // ── "Or choose from saved teams" chip ──
        GestureDetector(
          onTap: widget.onPickTeam,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: AppTheme.primary.withValues(alpha: 0.25)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.groups_rounded,
                    size: 16, color: AppTheme.primary),
                SizedBox(width: 8),
                Text(
                  'Choose from My Teams',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
                SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded,
                    size: 16, color: AppTheme.primary),
              ],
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
    required this.onPickTap,
    required this.onChanged,
    this.onClear,
    this.isLast = false,
    this.isSubstitute = false,
  });

  final int index;
  final TextEditingController controller;
  final String? linkedUid;
  final VoidCallback onPickTap;
  final ValueChanged<String> onChanged;
  final VoidCallback? onClear;
  final bool isLast;
  final bool isSubstitute;

  @override
  State<_PlayerRow> createState() => _PlayerRowState();
}

class _PlayerRowState extends State<_PlayerRow> {
  final _focus = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(
        () { if (mounted) setState(() => _focused = _focus.hasFocus); });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  bool get _filled => widget.controller.text.trim().isNotEmpty;
  bool get _fromRegistry => widget.linkedUid != null;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _focused
              ? AppTheme.primary.withValues(alpha: 0.4)
              : Colors.transparent,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Number badge
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.isSubstitute
                  ? (_filled ? const Color(0xFFE8A020) : AppTheme.goldTint)
                  : _filled
                      ? AppTheme.primary
                      : AppTheme.surfaceAlt,
            ),
            child: Center(
              child: widget.isSubstitute
                  ? Text(
                      'S${widget.index - AppConstants.playersPerTeam + 1}',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: _filled ? Colors.white : const Color(0xFFBCA060),
                      ),
                    )
                  : Text(
                      '${widget.index + 1}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _filled ? Colors.white : AppTheme.muted,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 10),

          // Name field or registry chip
          Expanded(
            child: _fromRegistry
                ? _RegistryChip(
                    name: widget.controller.text,
                    onRemove: widget.onClear ?? () {},
                  )
                : TextField(
                    controller: widget.controller,
                    focusNode: _focus,
                    textAlignVertical: TextAlignVertical.center,
                    decoration: InputDecoration(
                      hintText: widget.isSubstitute
                          ? 'Sub ${widget.index - AppConstants.playersPerTeam + 1} (optional)'
                          : 'Player ${widget.index + 1}',
                      hintStyle: TextStyle(
                          color: AppTheme.faint, fontSize: 13),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      fillColor: Colors.transparent,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      suffixIcon: _filled
                          ? GestureDetector(
                              onTap: widget.onClear,
                              child: Icon(Icons.close_rounded,
                                  size: 15,
                                  color: AppTheme.faint),
                            )
                          : null,
                    ),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.ink,
                    ),
                    textCapitalization: TextCapitalization.words,
                    textInputAction: widget.isLast
                        ? TextInputAction.done
                        : TextInputAction.next,
                    onChanged: widget.onChanged,
                  ),
          ),

          // Pick from users button
          GestureDetector(
            onTap: widget.onPickTap,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                Icons.person_search_rounded,
                size: 20,
                color: _fromRegistry
                    ? AppTheme.primary
                    : AppTheme.faint,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Registry chip ─────────────────────────────────────────────────────────────

class _RegistryChip extends StatelessWidget {
  const _RegistryChip({required this.name, required this.onRemove});
  final String name;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: AppTheme.primary.withValues(alpha: 0.25)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.verified_user_rounded,
                    size: 11, color: AppTheme.primary),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    name,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 4),
        GestureDetector(
          onTap: onRemove,
          child: Icon(Icons.close_rounded,
              size: 15, color: AppTheme.faint),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Team Picker Bottom Sheet
// ─────────────────────────────────────────────────────────────────────────────

class _TeamPickerSheet extends ConsumerWidget {
  const _TeamPickerSheet({required this.uid, this.excludeTeamId});
  final String uid;
  /// Team ID already assigned to the other side — shown as disabled.
  final String? excludeTeamId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teamsAsync = ref.watch(myTeamsProvider(uid));

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (_, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceAlt,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Title
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Icon(Icons.groups_rounded,
                      color: AppTheme.primary, size: 22),
                  SizedBox(width: 10),
                  Text(
                    'My Teams',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.ink,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Tap a team to fill all players automatically',
                style: TextStyle(fontSize: 12, color: AppTheme.muted),
              ),
            ),
            const SizedBox(height: 14),
            Divider(height: 1, color: AppTheme.fill),

            // Teams list
            Expanded(
              child: teamsAsync.when(
                loading: () => Center(
                    child: CircularProgressIndicator(
                        color: AppTheme.primary, strokeWidth: 2.5)),
                error: (e, _) => Center(child: Text('Error: $e')),
                data: (teams) {
                  if (teams.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.groups_outlined,
                              size: 44, color: Colors.grey.shade300),
                          const SizedBox(height: 10),
                          Text(
                            'No teams yet',
                            style: TextStyle(
                                color: AppTheme.muted, fontSize: 14),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Create a team first from My Teams',
                            style: TextStyle(
                                color: AppTheme.faint, fontSize: 12),
                          ),
                        ],
                      ),
                    );
                  }
                  return ListView.separated(
                    controller: scrollCtrl,
                    padding:
                        const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    itemCount: teams.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final alreadyUsed =
                          teams[i].id == excludeTeamId;
                      return _TeamTile(
                        team: teams[i],
                        alreadyUsed: alreadyUsed,
                        onTap: alreadyUsed
                            ? null
                            : () => Navigator.of(context)
                                .pop(teams[i]),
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

class _TeamTile extends StatelessWidget {
  const _TeamTile({
    required this.team,
    required this.onTap,
    this.alreadyUsed = false,
  });
  final TeamEntity team;
  final VoidCallback? onTap;
  final bool alreadyUsed;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: alreadyUsed ? 0.45 : 1.0,
      duration: const Duration(milliseconds: 150),
      child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: alreadyUsed
              ? const Color(0xFFF2F2F2)
              : AppTheme.fill,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: alreadyUsed
                ? AppTheme.fill
                : AppTheme.fill,
          ),
        ),
        child: Row(
          children: [
            // Avatar
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: alreadyUsed
                      ? [Colors.grey.shade400, Colors.grey.shade500]
                      : [AppTheme.primary, AppTheme.primaryMid],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Center(
                child: Text(
                  team.name.isNotEmpty
                      ? team.name.substring(0, 1).toUpperCase()
                      : '?',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    team.name,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: alreadyUsed
                          ? AppTheme.muted
                          : AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Text('⭐ ',
                          style: TextStyle(fontSize: 10)),
                      Text(
                        team.captain.name,
                        style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.muted,
                            fontWeight: FontWeight.w600),
                      ),
                      Text('  ·  ',
                          style: TextStyle(
                              fontSize: 11, color: AppTheme.faint)),
                      Text(
                        '${team.players.length} players',
                        style: TextStyle(
                            fontSize: 11, color: AppTheme.muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  // Mini player chips
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: team.players
                        .take(4)
                        .map((p) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppTheme.primary
                                    .withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                p.name,
                                style: TextStyle(
                                    fontSize: 10,
                                    color: AppTheme.primary,
                                    fontWeight: FontWeight.w500),
                              ),
                            ))
                        .toList()
                      ..addAll(team.players.length > 4
                          ? [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.fill,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '+${team.players.length - 4} more',
                                  style: TextStyle(
                                      fontSize: 10,
                                      color: AppTheme.muted),
                                ),
                              )
                            ]
                          : []),
                  ),
                ],
              ),
            ),

            if (alreadyUsed)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.fill,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'In use',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.muted,
                  ),
                ),
              )
            else
              Icon(Icons.arrow_forward_ios_rounded,
                  size: 14, color: AppTheme.faint),
          ],
        ),
      ),
    ));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Player Picker Bottom Sheet
// ─────────────────────────────────────────────────────────────────────────────

class _PlayerPickerSheet extends ConsumerStatefulWidget {
  const _PlayerPickerSheet({required this.alreadyPickedUids});
  final List<String> alreadyPickedUids;

  @override
  ConsumerState<_PlayerPickerSheet> createState() =>
      _PlayerPickerSheetState();
}

class _PlayerPickerSheetState
    extends ConsumerState<_PlayerPickerSheet> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(
        () => setState(() => _query = _searchCtrl.text));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(registeredUsersProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      expand: false,
      builder: (_, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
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
                  color: AppTheme.surfaceAlt,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Icon(Icons.people_rounded,
                      color: AppTheme.primary, size: 22),
                  SizedBox(width: 10),
                  Text(
                    'Registered Players',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.ink,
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
                  color: AppTheme.bgLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: 'Search players…',
                    prefixIcon: Icon(Icons.search_rounded,
                        size: 20, color: AppTheme.muted),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 13),
                    hintStyle: TextStyle(
                        color: AppTheme.faint, fontSize: 14),
                    fillColor: Colors.transparent,
                  ),
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Divider(height: 1, color: AppTheme.fill),
            Expanded(
              child: usersAsync.when(
                loading: () => Center(
                    child: CircularProgressIndicator(
                        color: AppTheme.primary, strokeWidth: 2.5)),
                error: (e, _) =>
                    Center(child: Text('Error: $e')),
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
                              size: 44,
                              color: Colors.grey.shade300),
                          const SizedBox(height: 10),
                          Text('No players found',
                              style: TextStyle(
                                  color: AppTheme.muted,
                                  fontSize: 14)),
                        ],
                      ),
                    );
                  }
                  return ListView.separated(
                    controller: scrollCtrl,
                    padding:
                        const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final u = filtered[i];
                      final picked =
                          widget.alreadyPickedUids.contains(u.uid);
                      return _UserTile(
                        user: u,
                        alreadyPicked: picked,
                        onTap: picked
                            ? null
                            : () =>
                                Navigator.of(context).pop(u),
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

// ─────────────────────────────────────────────────────────────────────────────
// User Tile
// ─────────────────────────────────────────────────────────────────────────────

class _UserTile extends StatelessWidget {
  const _UserTile(
      {required this.user,
      required this.alreadyPicked,
      required this.onTap});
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
        ? user.playerName[0].toUpperCase()
        : '?';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        opacity: alreadyPicked ? 0.45 : 1.0,
        duration: const Duration(milliseconds: 150),
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: AppTheme.fill,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.fill),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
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
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.playerName,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: alreadyPicked
                                ? AppTheme.muted
                                : AppTheme.ink)),
                    if (user.location.isNotEmpty)
                      Row(
                        children: [
                          Icon(Icons.location_on_rounded,
                              size: 10,
                              color: alreadyPicked
                                  ? AppTheme.faint
                                  : AppTheme.muted),
                          const SizedBox(width: 2),
                          Text(user.location,
                              style: TextStyle(
                                  fontSize: 11,
                                  color: alreadyPicked
                                      ? AppTheme.faint
                                      : AppTheme.muted)),
                        ],
                      ),
                  ],
                ),
              ),
              if (alreadyPicked)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.fill,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('Added',
                      style: TextStyle(
                          fontSize: 10,
                          color: AppTheme.muted,
                          fontWeight: FontWeight.w600)),
                )
              else
                Icon(Icons.add_circle_outline_rounded,
                    size: 20, color: AppTheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Step Indicator
// ─────────────────────────────────────────────────────────────────────────────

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
            color: step > 0
                ? AppTheme.primary
                : AppTheme.surfaceAlt,
          ),
        ),
        _StepDot(index: 1, current: step, label: 'Team B'),
      ],
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot(
      {required this.index,
      required this.current,
      required this.label});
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
            color: done || active
                ? AppTheme.primary
                : AppTheme.surfaceAlt,
          ),
          child: Center(
            child: done
                ? const Icon(Icons.check_rounded,
                    color: Colors.white, size: 16)
                : Text(
                    '${index + 1}',
                    style: TextStyle(
                      color: active
                          ? Colors.white
                          : AppTheme.muted,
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
            fontWeight:
                active ? FontWeight.w700 : FontWeight.normal,
            color: active
                ? AppTheme.primary
                : AppTheme.muted,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Player Progress Bar
// ─────────────────────────────────────────────────────────────────────────────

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
          complete
              ? Icons.people_rounded
              : Icons.people_outline_rounded,
          size: 18,
          color: complete ? AppTheme.primary : AppTheme.muted,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: filled / total,
              backgroundColor: AppTheme.surfaceAlt,
              color:
                  complete ? AppTheme.primary : AppTheme.primaryMid,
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
            color: complete
                ? AppTheme.primary
                : AppTheme.muted,
          ),
        ),
      ],
    );
  }
}
