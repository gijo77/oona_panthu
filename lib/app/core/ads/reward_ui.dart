import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import 'rewards.dart';

/// Shows a rewarded ad for [kind]. Returns true when the reward was granted.
/// Tells the user (via SnackBar) when no ad is available or on success.
Future<bool> unlockWithAd(
  BuildContext context,
  WidgetRef ref,
  RewardKind kind,
) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l = AppLocalizations.of(context)!;
  final result = await watchAdToUnlock(ref, kind);
  switch (result) {
    case RewardResult.granted:
      messenger?.showSnackBar(SnackBar(content: Text(l.unlockedThanks)));
      return true;
    case RewardResult.unavailable:
      messenger?.showSnackBar(SnackBar(content: Text(l.adNotAvailable)));
      return false;
    case RewardResult.dismissed:
      return false;
  }
}

/// "Remove ads for 1 hour" button; shows the remaining time while active.
class RemoveAdsChip extends ConsumerWidget {
  const RemoveAdsChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final active = ref.watch(rewardsProvider).contains(RewardKind.adFree);
    final remaining =
        ref.read(rewardsProvider.notifier).remaining(RewardKind.adFree);

    final label = active && remaining != null
        ? l.adFreeActive(remaining.inMinutes + 1)
        : l.removeAdsHour;

    return Align(
      alignment: Alignment.centerLeft,
      child: ActionChip(
        avatar: Icon(
          active ? Icons.check_circle_rounded : Icons.play_circle_outline,
          size: 18,
          color: AppTheme.primary,
        ),
        label: Text(
          label,
          style: TextStyle(
            color: AppTheme.primary,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        backgroundColor: AppTheme.primary.withValues(alpha: 0.08),
        side: BorderSide(color: AppTheme.primary.withValues(alpha: 0.25)),
        onPressed: active
            ? null
            : () => unlockWithAd(context, ref, RewardKind.adFree),
      ),
    );
  }
}
