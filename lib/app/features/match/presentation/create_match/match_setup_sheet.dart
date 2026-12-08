import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/match_format.dart';

/// Match options chosen before a match is created.
class MatchSetup {
  const MatchSetup({
    this.format = MatchFormat.pattam,
    this.muraiCount = 5,
    this.ballType,
    this.scheduledAt,
  });

  final MatchFormat format;
  final int muraiCount;
  final BallType? ballType;
  final DateTime? scheduledAt;

  MatchSetup copyWith({
    MatchFormat? format,
    int? muraiCount,
    BallType? ballType,
    bool clearBall = false,
    DateTime? scheduledAt,
    bool clearSchedule = false,
  }) =>
      MatchSetup(
        format: format ?? this.format,
        muraiCount: muraiCount ?? this.muraiCount,
        ballType: clearBall ? null : (ballType ?? this.ballType),
        scheduledAt: clearSchedule ? null : (scheduledAt ?? this.scheduledAt),
      );

  String get formatLabel => format == MatchFormat.murai
      ? 'Murai × $muraiCount'
      : 'Pattam';

  String get summary {
    final parts = <String>[
      formatLabel,
      if (ballType != null) ballLabel(ballType!),
      if (scheduledAt != null)
        DateFormat('d MMM, h:mm a').format(scheduledAt!),
    ];
    return parts.join(' · ');
  }
}

String ballLabel(BallType b) => switch (b) {
      BallType.leather => 'Leather',
      BallType.cloth => 'Cloth',
      BallType.rubber => 'Rubber',
    };

Future<MatchSetup?> showMatchSetupSheet(
    BuildContext context, MatchSetup initial) {
  return showModalBottomSheet<MatchSetup>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _MatchSetupSheet(initial: initial),
  );
}

class _MatchSetupSheet extends StatefulWidget {
  const _MatchSetupSheet({required this.initial});
  final MatchSetup initial;

  @override
  State<_MatchSetupSheet> createState() => _MatchSetupSheetState();
}

class _MatchSetupSheetState extends State<_MatchSetupSheet> {
  late MatchSetup _s = widget.initial;

  Future<void> _pickSchedule() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _s.scheduledAt ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_s.scheduledAt ?? now),
    );
    if (time == null || !mounted) return;
    setState(() => _s = _s.copyWith(
        scheduledAt:
            DateTime(date.year, date.month, date.day, time.hour, time.minute)));
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Match setup',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              const _Label('Format'),
              Wrap(spacing: 8, children: [
                ChoiceChip(
                  label: const Text('Pattam (first to 7)'),
                  selected: _s.format == MatchFormat.pattam,
                  onSelected: (_) =>
                      setState(() => _s = _s.copyWith(format: MatchFormat.pattam)),
                ),
                ChoiceChip(
                  label: const Text('Murai'),
                  selected: _s.format == MatchFormat.murai,
                  onSelected: (_) =>
                      setState(() => _s = _s.copyWith(format: MatchFormat.murai)),
                ),
              ]),
              if (_s.format == MatchFormat.murai) ...[
                const SizedBox(height: 14),
                const _Label('Murai per team'),
                Wrap(spacing: 8, children: [
                  for (var n = kMinMurai; n <= kMaxMurai; n++)
                    ChoiceChip(
                      label: Text('$n'),
                      selected: _s.muraiCount == n,
                      onSelected: (_) =>
                          setState(() => _s = _s.copyWith(muraiCount: n)),
                    ),
                ]),
                const SizedBox(height: 6),
                Text(
                  'Each Murai is one innings. Most total points wins; level = draw.',
                  style: TextStyle(
                      fontSize: 12, color: Colors.black.withValues(alpha: 0.55)),
                ),
              ],
              const SizedBox(height: 14),
              const _Label('Ball'),
              Wrap(spacing: 8, children: [
                for (final b in BallType.values)
                  ChoiceChip(
                    label: Text(ballLabel(b)),
                    selected: _s.ballType == b,
                    onSelected: (sel) => setState(() => _s = sel
                        ? _s.copyWith(ballType: b)
                        : _s.copyWith(clearBall: true)),
                  ),
              ]),
              const SizedBox(height: 14),
              const _Label('Schedule (optional)'),
              Row(children: [
                OutlinedButton.icon(
                  onPressed: _pickSchedule,
                  icon: const Icon(Icons.event_rounded, size: 18),
                  label: Text(_s.scheduledAt == null
                      ? 'Pick date & time'
                      : DateFormat('d MMM yyyy, h:mm a')
                          .format(_s.scheduledAt!)),
                ),
                if (_s.scheduledAt != null)
                  IconButton(
                    tooltip: 'Clear',
                    onPressed: () =>
                        setState(() => _s = _s.copyWith(clearSchedule: true)),
                    icon: const Icon(Icons.close_rounded),
                  ),
              ]),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(_s),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      );
}
