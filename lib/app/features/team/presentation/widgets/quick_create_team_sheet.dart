import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result/result.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/infra/providers/auth_providers.dart';
import '../../domain/entities/team_entity.dart';
import '../../infra/providers/team_providers.dart';
import 'player_picker_sheet.dart';

const _kPlayersPerTeam = 7;

/// Opens a modal bottom sheet for creating a team without leaving the current
/// route. Resolves to the created team on success, or null if the user closed
/// the sheet without saving.
///
/// Each player slot accepts either a typed name or a registered user picked
/// via [showPlayerPickerSheet]. Linked users have their UID preserved on the
/// resulting [TeamPlayer], matching the full /create-team flow.
Future<TeamEntity?> showQuickCreateTeamSheet(BuildContext context) {
  return showModalBottomSheet<TeamEntity>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _QuickCreateTeamSheet(),
  );
}

class _QuickCreateTeamSheet extends ConsumerStatefulWidget {
  const _QuickCreateTeamSheet();

  @override
  ConsumerState<_QuickCreateTeamSheet> createState() =>
      _QuickCreateTeamSheetState();
}

class _QuickCreateTeamSheetState extends ConsumerState<_QuickCreateTeamSheet> {
  final _teamNameCtrl = TextEditingController();
  final List<TextEditingController> _playerCtrls = List.generate(
    _kPlayersPerTeam,
    (_) => TextEditingController(),
  );
  // null = manually typed name; non-null = linked registered user UID
  final List<String?> _playerUids = List.filled(_kPlayersPerTeam, null);
  int _captainIndex = 0;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _teamNameCtrl.addListener(() => setState(() {}));
    for (final c in _playerCtrls) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _teamNameCtrl.dispose();
    for (final c in _playerCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  int get _filledCount =>
      _playerCtrls.where((c) => c.text.trim().isNotEmpty).length;

  bool get _isValid =>
      _teamNameCtrl.text.trim().isNotEmpty && _filledCount == _kPlayersPerTeam;

  Future<void> _openPicker(int index) async {
    final selected = await showPlayerPickerSheet(
      context,
      alreadyPickedUids: _playerUids
          .asMap()
          .entries
          .where((e) => e.key != index && e.value != null)
          .map((e) => e.value!)
          .toList(),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _playerCtrls[index].text = selected.playerName;
      _playerUids[index] = selected.uid;
    });
  }

  void _clearPlayer(int index) {
    setState(() {
      _playerCtrls[index].clear();
      _playerUids[index] = null;
      if (_captainIndex == index) _captainIndex = 0;
    });
  }

  Future<void> _save() async {
    if (!_isValid || _saving) return;
    FocusScope.of(context).unfocus();

    final user = ref.read(currentUserProvider);
    if (user == null) {
      setState(() => _error = 'Session expired. Please sign in again.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final team = TeamEntity(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: _teamNameCtrl.text.trim(),
      players: List.generate(
        _kPlayersPerTeam,
        (i) => TeamPlayer(
          name: _playerCtrls[i].text.trim(),
          uid: _playerUids[i],
        ),
      ),
      captainIndex: _captainIndex,
      createdBy: user.uid,
      createdAt: DateTime.now(),
    );

    final result = await ref.read(teamRepositoryProvider).createTeam(team);
    if (!mounted) return;

    switch (result) {
      case Success(:final data):
        Navigator.of(context).pop(data);
      case Failure(:final message):
        setState(() {
          _saving = false;
          _error = message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFFF0F7F0),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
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
            const SizedBox(height: 6),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
              child: Row(
                children: [
                  const Icon(Icons.group_add_rounded,
                      color: AppTheme.primary, size: 22),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Create Team',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A2E1A),
                      ),
                    ),
                  ),
                  Text(
                    '$_filledCount / $_kPlayersPerTeam',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _filledCount == _kPlayersPerTeam
                          ? AppTheme.primary
                          : const Color(0xFF9EAD9E),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                children: [
                  if (_error != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 11),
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
                            child: Text(_error!,
                                style: const TextStyle(
                                    color: Colors.redAccent, fontSize: 13)),
                          ),
                        ],
                      ),
                    ),

                  _LabeledCard(
                    label: 'Team name',
                    child: TextField(
                      controller: _teamNameCtrl,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        hintText: 'e.g. Royal Strikers',
                        hintStyle: TextStyle(color: Color(0xFFB0C0B0)),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 8),
                      ),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A2E1A),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      'Players (⭐ captain · 🔍 pick registered user)',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF6B7B6B)),
                    ),
                  ),
                  const SizedBox(height: 8),

                  ...List.generate(_kPlayersPerTeam, (i) {
                    return _PlayerRow(
                      index: i,
                      controller: _playerCtrls[i],
                      linkedUid: _playerUids[i],
                      isCaptain: _captainIndex == i,
                      onCaptainTap: () => setState(() => _captainIndex = i),
                      onPickTap: () => _openPicker(i),
                      onClear: _playerCtrls[i].text.isNotEmpty
                          ? () => _clearPlayer(i)
                          : null,
                      isLast: i == _kPlayersPerTeam - 1,
                    );
                  }),
                ],
              ),
            ),

            Container(
              padding: EdgeInsets.fromLTRB(
                  20, 12, 20, MediaQuery.paddingOf(context).bottom + 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F7F0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: AnimatedOpacity(
                opacity: _isValid && !_saving ? 1.0 : 0.5,
                duration: const Duration(milliseconds: 200),
                child: GestureDetector(
                  onTap: _isValid && !_saving ? _save : null,
                  child: Container(
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppTheme.primary, AppTheme.primaryMid],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: _isValid && !_saving
                          ? [
                              BoxShadow(
                                color:
                                    AppTheme.primary.withValues(alpha: 0.3),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                            ]
                          : [],
                    ),
                    child: Center(
                      child: _saving
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.5, color: Colors.white),
                            )
                          : const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check_circle_rounded,
                                    color: Colors.white, size: 20),
                                SizedBox(width: 8),
                                Text(
                                  'Save Team',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LabeledCard extends StatelessWidget {
  const _LabeledCard({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: Color(0xFF9EAD9E),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({
    required this.index,
    required this.controller,
    required this.linkedUid,
    required this.isCaptain,
    required this.onCaptainTap,
    required this.onPickTap,
    required this.onClear,
    required this.isLast,
  });

  final int index;
  final TextEditingController controller;
  final String? linkedUid;
  final bool isCaptain;
  final VoidCallback onCaptainTap;
  final VoidCallback onPickTap;
  final VoidCallback? onClear;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final filled = controller.text.trim().isNotEmpty;
    final fromRegistry = linkedUid != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCaptain
              ? const Color(0xFFF59E0B).withValues(alpha: 0.7)
              : Colors.transparent,
          width: 1.6,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isCaptain
                  ? const Color(0xFFF59E0B)
                  : filled
                      ? AppTheme.primary
                      : const Color(0xFFDDE8DD),
            ),
            child: Center(
              child: isCaptain
                  ? const Text('⭐', style: TextStyle(fontSize: 13))
                  : Text(
                      '${index + 1}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color:
                            filled ? Colors.white : const Color(0xFF9EAD9E),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: fromRegistry
                ? _RegistryChip(name: controller.text, onRemove: onClear ?? () {})
                : TextField(
                    controller: controller,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: isLast
                        ? TextInputAction.done
                        : TextInputAction.next,
                    decoration: InputDecoration(
                      hintText: 'Player ${index + 1}',
                      hintStyle: const TextStyle(
                          color: Color(0xFFB0C0B0), fontSize: 14),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      suffixIcon: filled
                          ? GestureDetector(
                              onTap: onClear,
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
                  ),
          ),
          GestureDetector(
            onTap: onCaptainTap,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                isCaptain ? Icons.star_rounded : Icons.star_border_rounded,
                size: 22,
                color: isCaptain
                    ? const Color(0xFFF59E0B)
                    : const Color(0xFFB0C0B0),
              ),
            ),
          ),
          GestureDetector(
            onTap: onPickTap,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                Icons.person_search_rounded,
                size: 22,
                color: fromRegistry
                    ? AppTheme.primary
                    : const Color(0xFFB0C0B0),
              ),
            ),
          ),
        ],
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
        Flexible(
          child: Container(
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
                Flexible(
                  child: Text(
                    name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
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
          child: const Icon(Icons.close_rounded,
              size: 16, color: Color(0xFFB0C0B0)),
        ),
      ],
    );
  }
}
