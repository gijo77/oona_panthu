import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Reusable settings block for the two optional match rules, shared by the
/// tournament and bracket create pages:
///  - **Best-of series**: each fixture is decided by N games (first to majority).
///  - **Clean-sweep rematch rule**: a first-innings sweep gives the opponent
///    one chance to tie (tie → rematch, else the sweeper wins).
///
/// Renders inner content only; wrap it in the page's own card container.
class SeriesSettingsCard extends StatelessWidget {
  const SeriesSettingsCard({
    super.key,
    required this.seriesEnabled,
    required this.seriesLength,
    required this.cleanSweep,
    required this.onSeriesToggle,
    required this.onLengthChanged,
    required this.onSweepToggle,
  });

  final bool seriesEnabled;
  final int seriesLength;
  final bool cleanSweep;
  final ValueChanged<bool> onSeriesToggle;
  final ValueChanged<int> onLengthChanged;
  final ValueChanged<bool> onSweepToggle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Match Rules',
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF6B7B6B)),
        ),
        const SizedBox(height: 8),

        _ToggleRow(
          title: 'Best-of series',
          subtitle: 'Decide each fixture over multiple games',
          value: seriesEnabled,
          onChanged: onSeriesToggle,
        ),
        if (seriesEnabled) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              for (final n in const [3, 5, 7]) ...[
                Expanded(
                  child: _LengthChip(
                    n: n,
                    selected: seriesLength == n,
                    onTap: () => onLengthChanged(n),
                  ),
                ),
                if (n != 7) const SizedBox(width: 8),
              ],
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Best of $seriesLength — first to ${seriesLength ~/ 2 + 1} game-wins advances.',
              style: const TextStyle(fontSize: 11, color: Color(0xFF6B7B6B)),
            ),
          ),
        ],

        const Divider(height: 24, color: Color(0xFFEEF2EE)),

        _ToggleRow(
          title: 'Clean-sweep rematch rule',
          subtitle:
              'If the first shooter takes all points before the opponent bats, '
              'the opponent gets one chance to tie (tie → rematch).',
          value: cleanSweep,
          onChanged: onSweepToggle,
        ),
      ],
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A2E1A)),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: Color(0xFF6B7B6B)),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Switch(
          value: value,
          activeThumbColor: AppTheme.primary,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _LengthChip extends StatelessWidget {
  const _LengthChip(
      {required this.n, required this.selected, required this.onTap});
  final int n;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary : const Color(0xFFF5F7F5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppTheme.primary : const Color(0xFFDDE8DD),
          ),
        ),
        child: Center(
          child: Text(
            'Best of $n',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : const Color(0xFF4A6A4A),
            ),
          ),
        ),
      ),
    );
  }
}
