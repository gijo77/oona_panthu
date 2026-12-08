import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import '../coins/coins.dart';
import 'rewards.dart';

enum UnlockChoice { ad, coins }

/// Asks whether to unlock by watching an ad or by spending [cost] coins.
/// Returns null when cancelled.
Future<UnlockChoice?> askAdOrCoins(
  BuildContext context,
  WidgetRef ref, {
  required int cost,
}) {
  final l = AppLocalizations.of(context)!;
  final balance = ref.read(coinsProvider).balance;
  final canPay = balance >= cost;
  return showDialog<UnlockChoice>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l.unlockChooseTitle),
      content: Text(
        canPay
            ? l.unlockChooseBody(balance)
            : l.unlockNotEnoughCoins(cost, balance),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel)),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: canPay
              ? () => Navigator.pop(ctx, UnlockChoice.coins)
              : null,
          icon: const Icon(Icons.monetization_on_rounded, size: 18),
          label: Text(l.spendCoins(cost)),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 16),
          ),
          onPressed: () => Navigator.pop(ctx, UnlockChoice.ad),
          icon: const Icon(Icons.play_circle_outline, size: 18),
          label: Text(l.watchAd),
        ),
      ],
    ),
  );
}

/// Unlocks [kind] by watching a rewarded ad or spending coins. Returns true
/// when the unlock was granted. Tells the user (via SnackBar) when no ad is
/// available or on success.
Future<bool> unlockWithAd(
  BuildContext context,
  WidgetRef ref,
  RewardKind kind,
) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l = AppLocalizations.of(context)!;
  final choice = await askAdOrCoins(context, ref, cost: kind.coinCost);
  if (choice == null) return false;
  if (choice == UnlockChoice.coins) {
    if (!ref.read(coinsProvider.notifier).spend(kind.coinCost)) return false;
    await ref.read(rewardsProvider.notifier).grant(kind);
    messenger?.showSnackBar(SnackBar(content: Text(l.unlockedThanks)));
    return true;
  }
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
    final remaining = ref
        .read(rewardsProvider.notifier)
        .remaining(RewardKind.adFree);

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
