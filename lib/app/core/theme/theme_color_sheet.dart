import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../ads/reward_ui.dart';
import '../ads/rewards.dart';
import '../coins/coins.dart';
import 'app_theme.dart';
import 'theme_mode_provider.dart';

/// Header-gradient presets (dark end, bright end).
const _presets = <ThemeColors>[
  (start: Color(0xFF08281A), end: Color(0xFF0F6B35)), // default green
  (start: Color(0xFF0B1F4A), end: Color(0xFF1E56B8)), // royal blue
  (start: Color(0xFF4A0E14), end: Color(0xFFB3202E)), // crimson
  (start: Color(0xFF2A0F4A), end: Color(0xFF6B35B8)), // purple
  (start: Color(0xFF053B3F), end: Color(0xFF0E8A8F)), // teal
  (start: Color(0xFF4A2C00), end: Color(0xFF9A5B00)), // onam gold
  (start: Color(0xFF5B1040), end: Color(0xFFC2307A)), // pink
  (start: Color(0xFF111827), end: Color(0xFF374151)), // charcoal
];

/// Coins that apply a colour change instead of watching an ad.
const _colourCoinCost = 40;

void showThemeColorSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _ThemeColorSheet(),
  );
}

class _ThemeColorSheet extends ConsumerStatefulWidget {
  const _ThemeColorSheet();

  @override
  ConsumerState<_ThemeColorSheet> createState() => _ThemeColorSheetState();
}

class _ThemeColorSheetState extends ConsumerState<_ThemeColorSheet> {
  late Color _a;
  late Color _b;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final cur = ref.read(themeColorsProvider);
    _a = cur?.start ?? _presets.first.start;
    _b = cur?.end ?? _presets.first.end;
  }

  /// Every colour change needs a rewarded ad.
  Future<void> _apply(AppLocalizations l) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final nav = Navigator.of(context);
    final choice = await askAdOrCoins(context, ref, cost: _colourCoinCost);
    if (choice == null || !mounted) return;
    if (choice == UnlockChoice.coins) {
      if (ref.read(coinsProvider.notifier).spend(_colourCoinCost)) {
        ref.read(themeColorsProvider.notifier).set(_a, _b);
        nav.pop();
      }
      return;
    }
    setState(() => _busy = true);
    final result = await showRewardedAd();
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case RewardResult.granted:
        ref.read(themeColorsProvider.notifier).set(_a, _b);
        nav.pop();
      case RewardResult.unavailable:
        messenger?.showSnackBar(SnackBar(content: Text(l.adNotAvailable)));
      case RewardResult.dismissed:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        16,
        24,
        24 + MediaQuery.of(context).viewPadding.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
            Text(
              l.themeColors,
              style: AppTheme.display(size: 26, color: AppTheme.ink),
            ),
            const SizedBox(height: 6),
            Text(
              l.themeColorsBody,
              style: TextStyle(fontSize: 13, color: AppTheme.muted),
            ),
            const SizedBox(height: 16),
            // Live preview
            Container(
              height: 64,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [_a, _b],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Text(
                'ஓணப்பந்து',
                style: AppTheme.display(size: 26, color: Colors.white),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              l.themePresets,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final p in _presets)
                  GestureDetector(
                    onTap: () => setState(() {
                      _a = p.start;
                      _b = p.end;
                    }),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [p.start, p.end],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        border: Border.all(
                          color: (p.start == _a && p.end == _b)
                              ? AppTheme.lime
                              : Colors.transparent,
                          width: 3,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            _ColorPicker(
              label: l.themeColorFirst,
              color: _a,
              enabled: true,
              onChanged: (c) => setState(() => _a = c),
            ),
            const SizedBox(height: 8),
            _ColorPicker(
              label: l.themeColorSecond,
              color: _b,
              enabled: true,
              onChanged: (c) => setState(() => _b = c),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _busy ? null : () => _apply(l),
              icon: const Icon(Icons.play_circle_outline),
              label: Text(l.themeColorsUnlock),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: _busy
                  ? null
                  : () {
                      ref.read(themeColorsProvider.notifier).reset();
                      Navigator.of(context).pop();
                    },
              child: Text(l.themeReset),
            ),
          ],
        ),
      ),
    );
  }
}

/// Hue / saturation / brightness sliders for any colour. Brightness is capped
/// so the white header text always stays readable.
class _ColorPicker extends StatelessWidget {
  const _ColorPicker({
    required this.label,
    required this.color,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final Color color;
  final bool enabled;
  final ValueChanged<Color> onChanged;

  @override
  Widget build(BuildContext context) {
    final hsv = HSVColor.fromColor(color);
    final v = hsv.value.clamp(0.12, 0.8).toDouble();
    Widget slider(
      double value,
      double min,
      double max,
      ValueChanged<double> change,
    ) {
      return SizedBox(
        height: 30,
        child: Slider(
          value: value.clamp(min, max).toDouble(),
          min: min,
          max: max,
          activeColor: color,
          onChanged: enabled ? change : null,
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          margin: const EdgeInsets.only(top: 6, right: 10),
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.muted,
                ),
              ),
              slider(
                hsv.hue,
                0,
                360,
                (x) => onChanged(hsv.withHue(x).withValue(v).toColor()),
              ),
              slider(
                hsv.saturation,
                0,
                1,
                (x) => onChanged(hsv.withSaturation(x).withValue(v).toColor()),
              ),
              slider(
                v,
                0.12,
                0.8,
                (x) => onChanged(hsv.withValue(x).toColor()),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
