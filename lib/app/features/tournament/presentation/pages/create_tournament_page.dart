import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../../auth/infra/providers/auth_providers.dart';
import '../../../team/infra/providers/team_providers.dart';
import '../../../team/presentation/widgets/quick_create_team_sheet.dart';
import '../../domain/bracket/bracket_plan.dart';
import '../../domain/entities/tournament_entity.dart';
import '../../infra/providers/tournament_providers.dart';
import '../widgets/series_settings_card.dart';
import '../../../../core/widgets/broadcast_header.dart';
import '../../../match/domain/entities/match_format.dart';
import '../../data/tournament_image_uploader.dart';
import '../widgets/tournament_details_form.dart';

const _minTeamSelection = 8;
const _maxTeamSelection = 32;
const _maxPrizeCount = 4;

class CreateTournamentPage extends ConsumerStatefulWidget {
  const CreateTournamentPage({super.key});

  @override
  ConsumerState<CreateTournamentPage> createState() =>
      _CreateTournamentPageState();
}

class _CreateTournamentPageState extends ConsumerState<CreateTournamentPage> {
  final _nameCtrl = TextEditingController();
  TournamentFormat _format = TournamentFormat.knockout;
  final Set<String> _selectedTeamIds = {};
  int _prizeCount = 1;
  bool _seriesEnabled = false;
  int _seriesLength = 3;
  bool _cleanSweep = false;
  DateTime? _startDate;
  bool _creating = false;
  final _details = TournamentDetailsController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _details.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _startDate = picked);
  }

  /// Uploads the optional banner/logo after the tournament exists (its id is
  /// part of the Storage path), then saves the URLs. Image failures never
  /// block creating the tournament.
  Future<void> _uploadImages(TournamentEntity t, String uid) async {
    try {
      String? banner;
      String? logo;
      if (_details.bannerBytes != null) {
        banner = await uploadTournamentImage(
            ownerUid: uid,
            tournamentId: t.id,
            kind: 'banner',
            bytes: _details.bannerBytes!);
      }
      if (_details.logoBytes != null) {
        logo = await uploadTournamentImage(
            ownerUid: uid,
            tournamentId: t.id,
            kind: 'logo',
            bytes: _details.logoBytes!);
      }
      if (banner == null && logo == null) return;
      await ref
          .read(tournamentRepositoryProvider)
          .updateTournament(t.copyWith(bannerUrl: banner, logoUrl: logo));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Tournament created, but image upload failed: $e')));
      }
    }
  }

  /// First validation error, or null if the form is OK.
  String? _validationError() {
    if (_nameCtrl.text.trim().isEmpty) {
      return 'Enter a tournament name';
    }
    final teamCount = _selectedTeamIds.length;
    if (teamCount < _minTeamSelection) {
      return 'Select at least $_minTeamSelection teams '
          '(${_minTeamSelection - teamCount} more needed)';
    }
    if (_prizeCount > teamCount) {
      return 'Prize count cannot exceed team count';
    }
    if (_format == TournamentFormat.knockout &&
        _prizeCount >= 3 &&
        teamCount < 4) {
      return '3+ prizes need at least 4 teams (so a 3rd-place playoff is possible)';
    }
    return null;
  }

  Future<void> _create() async {
    final err = _validationError();
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() => _creating = true);
    try {
      final tournament = await ref
          .read(tournamentRepositoryProvider)
          .createTournament(
            TournamentEntity(
              id: '',
              name: _nameCtrl.text.trim(),
              createdBy: user.uid,
              format: _format,
              status: TournamentStatus.open,
              teamIds: _selectedTeamIds.toList(),
              prizeCount: _prizeCount,
              seriesEnabled: _seriesEnabled,
              seriesLength: _seriesEnabled ? _seriesLength : 1,
              cleanSweepRule: _cleanSweep,
              startDate: _startDate,
              endDate: _details.endDate,
              groundName: _details.groundCtrl.text.trim(),
              location: _details.locationCtrl.text.trim(),
              coordinatorName: _details.coordNameCtrl.text.trim(),
              coordinatorPhone: _details.coordPhoneCtrl.text.trim(),
              ballType: _details.ball,
              matchFormat: _details.matchFormat,
              muraiCount: _details.matchFormat == MatchFormat.murai
                  ? _details.muraiCount
                  : null,
            ),
          );
      await _uploadImages(tournament, user.uid);
      if (!mounted) return;
      context.go('/tournament/${tournament.id}');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  /// Clamp prize count down when the user reduces the team selection past the
  /// 3-prize threshold, so the form never silently holds an invalid value.
  void _onTeamToggle(String id) {
    setState(() {
      if (_selectedTeamIds.contains(id)) {
        _selectedTeamIds.remove(id);
      } else if (_selectedTeamIds.length < _maxTeamSelection) {
        _selectedTeamIds.add(id);
      }
      final teamCount = _selectedTeamIds.length;
      if (_format == TournamentFormat.knockout &&
          teamCount < 4 &&
          _prizeCount >= 3) {
        _prizeCount = 2;
      }
      if (_prizeCount > teamCount && teamCount >= 1) _prizeCount = teamCount;
    });
  }

  void _onPrizeCountChanged(int count) {
    setState(() => _prizeCount = count);
  }

  /// Open the inline team-creation sheet. If the user saves, the new team is
  /// added to the current selection so they don't have to find it again in
  /// the chip list once the stream catches up.
  Future<void> _handleCreateTeam() async {
    final created = await showQuickCreateTeamSheet(context);
    if (created == null || !mounted) return;
    setState(() {
      if (_selectedTeamIds.length < _maxTeamSelection) {
        _selectedTeamIds.add(created.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final user = ref.watch(currentUserProvider);
    final teamsAsync =
        user != null ? ref.watch(myTeamsProvider(user.uid)) : null;
    final teamCount = _selectedTeamIds.length;

    BracketPlan? plan;
    if (_format == TournamentFormat.knockout && teamCount >= 2) {
      plan = BracketPlan.compute(teamCount);
    }

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: SafeArea(
        child: Column(
          children: [
            BroadcastHeader(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 46),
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
                  Expanded(
                    child: Text(
                      l.createTournament,
                      style: const TextStyle(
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
                        const _FieldLabel('Tournament Name'),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _nameCtrl,
                          decoration: InputDecoration(
                            hintText: 'e.g. Summer Cup 2026',
                            filled: true,
                            fillColor: AppTheme.fill,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Format picker
                  _FormCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _FieldLabel(l.tournamentFormat),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _FormatChip(
                                label: l.knockout,
                                selected:
                                    _format == TournamentFormat.knockout,
                                onTap: () => setState(
                                    () => _format = TournamentFormat.knockout),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _FormatChip(
                                label: 'League',
                                selected:
                                    _format == TournamentFormat.roundRobin,
                                onTap: () => setState(() =>
                                    _format = TournamentFormat.roundRobin),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _FormatChip(
                                label: 'League + KO',
                                selected: _format ==
                                    TournamentFormat.leagueKnockout,
                                onTap: () => setState(() => _format =
                                    TournamentFormat.leagueKnockout),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Tournament profile (all optional)
                  _FormCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel('Tournament details (optional)'),
                        const SizedBox(height: 12),
                        TournamentDetailsForm(
                          controller: _details,
                          startDate: _startDate,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Prize count picker
                  _FormCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel('Prizes (Trophy count)'),
                        const SizedBox(height: 6),
                        Text(
                          '1 = Winner only • 2 = + Runner-up • 3 = + 3rd place • 4 = + 4th place',
                          style: TextStyle(
                              fontSize: 11, color: AppTheme.muted),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: List.generate(_maxPrizeCount, (i) {
                            final count = i + 1;
                            final disabled = (count > teamCount && teamCount > 0) ||
                                (_format == TournamentFormat.knockout &&
                                    count >= 3 &&
                                    teamCount < 4);
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                    right: i == _maxPrizeCount - 1 ? 0 : 8),
                                child: _PrizeCountChip(
                                  count: count,
                                  selected: _prizeCount == count,
                                  disabled: disabled,
                                  onTap: disabled
                                      ? null
                                      : () => _onPrizeCountChanged(count),
                                ),
                              ),
                            );
                          }),
                        ),
                        if (_prizeCount >= 3 &&
                            _format == TournamentFormat.knockout)
                          Padding(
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

                  // Start date
                  _FormCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _FieldLabel('Start Date (optional)'),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: _pickDate,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 14),
                            decoration: BoxDecoration(
                              color: AppTheme.fill,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.calendar_today_rounded,
                                    size: 18, color: AppTheme.primary),
                                const SizedBox(width: 10),
                                Text(
                                  _startDate == null
                                      ? 'Pick a date'
                                      : '${_startDate!.day}/${_startDate!.month}/${_startDate!.year}',
                                  style: TextStyle(
                                    color: _startDate == null
                                        ? AppTheme.muted
                                        : AppTheme.ink,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Team selection
                  _FormCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: _FieldLabel(
                                  'Select Teams (min $_minTeamSelection, max $_maxTeamSelection)'),
                            ),
                            Text(
                              '$teamCount / $_minTeamSelection',
                              style: TextStyle(
                                fontSize: 12,
                                color: teamCount >= _minTeamSelection
                                    ? AppTheme.primary
                                    : const Color(0xFFB45309),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        _SelectionProgressBar(
                          selected: teamCount,
                          required: _minTeamSelection,
                        ),
                        const SizedBox(height: 12),
                        // "+ Create Team" CTA — always available so the user
                        // can build their roster without leaving this page.
                        _CreateTeamButton(onTap: _handleCreateTeam),
                        const SizedBox(height: 12),
                        if (teamsAsync == null)
                          const Text('Sign in to see your teams')
                        else
                          teamsAsync.when(
                            loading: () =>
                                CircularProgressIndicator(
                                    color: AppTheme.primary),
                            error: (e, _) => Text('Error: $e'),
                            data: (teams) {
                              if (teams.isEmpty) {
                                return Text(
                                  'No teams yet — tap "Create Team" above to add your first one.',
                                  style: TextStyle(
                                      color: AppTheme.muted, fontSize: 13),
                                );
                              }
                              return Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: teams.map((t) {
                                  final selected = _selectedTeamIds.contains(t.id);
                                  return GestureDetector(
                                    onTap: () => _onTeamToggle(t.id),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 200),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? AppTheme.primary
                                            : AppTheme.bgLight,
                                        borderRadius:
                                            BorderRadius.circular(20),
                                        border: Border.all(
                                          color: selected
                                              ? AppTheme.primary
                                              : AppTheme.surfaceAlt,
                                        ),
                                      ),
                                      child: Text(
                                        t.name,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: selected
                                              ? Colors.white
                                              : AppTheme.muted,
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              );
                            },
                          ),
                      ],
                    ),
                  ),

                  if (plan != null) ...[
                    const SizedBox(height: 16),
                    _FormCard(child: _BracketPreview(plan: plan, prizeCount: _prizeCount)),
                  ],

                  const SizedBox(height: 32),

                  // Create button
                  GestureDetector(
                    onTap: _creating ? null : _create,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 54,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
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
                                    strokeWidth: 2.5,
                                    color: Colors.white),
                              )
                            : Text(
                                l.createTournament,
                                style: const TextStyle(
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

/// Lightweight visualisation of the knockout structure for the currently-
/// selected team count, so the organiser sees the bracket before creating.
class _BracketPreview extends StatelessWidget {
  const _BracketPreview({required this.plan, required this.prizeCount});
  final BracketPlan plan;
  final int prizeCount;

  @override
  Widget build(BuildContext context) {
    final lines = <Widget>[];
    for (int i = 0; i < plan.matchCountByRound.length; i++) {
      final round = i + 1;
      final matches = plan.matchCountByRound[i];
      lines.add(_PreviewLine(
        label: plan.roundLabel(round),
        detail: matches == 1 ? '1 match' : '$matches matches',
      ));
    }
    if (prizeCount >= 3 && plan.supportsThirdPlace) {
      lines.add(const _PreviewLine(
        label: '3rd-place playoff',
        detail: '1 match',
        highlight: true,
      ));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _FieldLabel('Bracket preview'),
        const SizedBox(height: 8),
        _PreviewLine(
          label: '${plan.teamCount} teams',
          detail: plan.byeCount > 0
              ? '${plan.byeCount} bye${plan.byeCount == 1 ? '' : 's'} (bracket size ${plan.bracketSize})'
              : 'no byes',
        ),
        const Divider(height: 16),
        ...lines,
      ],
    );
  }
}

class _PreviewLine extends StatelessWidget {
  const _PreviewLine({
    required this.label,
    required this.detail,
    this.highlight = false,
  });
  final String label;
  final String detail;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            margin: const EdgeInsets.only(right: 10),
            decoration: BoxDecoration(
              color: highlight
                  ? const Color(0xFFFFB300)
                  : AppTheme.primary.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: highlight ? FontWeight.w700 : FontWeight.w600,
                color: AppTheme.ink,
              ),
            ),
          ),
          Text(
            detail,
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _CreateTeamButton extends StatelessWidget {
  const _CreateTeamButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
        decoration: BoxDecoration(
          color: AppTheme.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppTheme.primary.withValues(alpha: 0.35),
            style: BorderStyle.solid,
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.group_add_rounded, color: AppTheme.primary, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Create Team',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: AppTheme.primary, size: 20),
          ],
        ),
      ),
    );
  }
}

class _SelectionProgressBar extends StatelessWidget {
  const _SelectionProgressBar({required this.selected, required this.required});
  final int selected;
  final int required;

  @override
  Widget build(BuildContext context) {
    final pct = (selected / required).clamp(0.0, 1.0);
    final met = selected >= required;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: pct),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        builder: (_, value, __) => LinearProgressIndicator(
          value: value,
          minHeight: 6,
          backgroundColor: AppTheme.fill,
          valueColor: AlwaysStoppedAnimation(
            met ? AppTheme.primary : const Color(0xFFFFB300),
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
        color: AppTheme.surface,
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
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppTheme.muted,
      ),
    );
  }
}

class _FormatChip extends StatelessWidget {
  const _FormatChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary : AppTheme.fill,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppTheme.primary : AppTheme.surfaceAlt,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppTheme.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class _PrizeCountChip extends StatelessWidget {
  const _PrizeCountChip({
    required this.count,
    required this.selected,
    required this.disabled,
    required this.onTap,
  });
  final int count;
  final bool selected;
  final bool disabled;
  final VoidCallback? onTap;

  static const _trophyForCount = {
    1: Icons.emoji_events_rounded,
    2: Icons.emoji_events_outlined,
    3: Icons.workspace_premium_rounded,
    4: Icons.military_tech_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final bg = disabled
        ? AppTheme.fill
        : (selected ? AppTheme.primary : AppTheme.fill);
    final fg = disabled
        ? AppTheme.faint
        : (selected ? Colors.white : AppTheme.muted);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: disabled
                ? AppTheme.fill
                : (selected ? AppTheme.primary : AppTheme.surfaceAlt),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _trophyForCount[count] ?? Icons.emoji_events_rounded,
              size: 18,
              color: disabled
                  ? AppTheme.faint
                  : (selected ? Colors.white : AppTheme.primary),
            ),
            const SizedBox(height: 4),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
