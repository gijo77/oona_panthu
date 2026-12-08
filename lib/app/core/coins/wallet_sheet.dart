import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../ads/rewards.dart';
import '../theme/app_theme.dart';
import 'coins.dart';

void showWalletSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _WalletSheet(),
  );
}

/// Small pill showing the coin balance; opens the wallet.
class CoinChip extends ConsumerWidget {
  const CoinChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(coinsProvider);
    final canClaim = !c.claimedToday(DateTime.now());
    return ActionChip(
      avatar: Icon(
        Icons.monetization_on_rounded,
        size: 18,
        color: AppTheme.goldText,
      ),
      label: Text(
        '${c.balance}',
        style: TextStyle(
          color: AppTheme.goldText,
          fontWeight: FontWeight.w800,
          fontSize: 13,
        ),
      ),
      backgroundColor: AppTheme.goldTint,
      side: BorderSide.none,
      onPressed: () => showWalletSheet(context),
      // A dot shows when today's check-in is waiting.
      shape: canClaim
          ? StadiumBorder(side: BorderSide(color: AppTheme.live, width: 1.5))
          : null,
    );
  }
}

class _WalletSheet extends ConsumerStatefulWidget {
  const _WalletSheet();

  @override
  ConsumerState<_WalletSheet> createState() => _WalletSheetState();
}

class _WalletSheetState extends ConsumerState<_WalletSheet> {
  bool _busy = false;

  void _toast(String m) => ScaffoldMessenger.maybeOf(
    context,
  )?.showSnackBar(SnackBar(content: Text(m)));

  Future<void> _claim({required bool doubled}) async {
    final l = AppLocalizations.of(context)!;
    final notifier = ref.read(coinsProvider.notifier);
    if (doubled) {
      setState(() => _busy = true);
      final r = await showRewardedAd();
      if (!mounted) return;
      setState(() => _busy = false);
      if (r == RewardResult.unavailable) return _toast(l.adNotAvailable);
      if (r != RewardResult.granted) return;
    }
    final n = notifier.claimCheckin(
      DateTime.now(),
      multiplier: doubled ? 2 : 1,
    );
    if (n > 0) _toast(l.coinsEarned(n));
  }

  Future<void> _watchForCoins() async {
    final l = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    final r = await showRewardedAd();
    if (!mounted) return;
    setState(() => _busy = false);
    if (r == RewardResult.unavailable) return _toast(l.adNotAvailable);
    if (r == RewardResult.granted &&
        ref.read(coinsProvider.notifier).earnFromAd(DateTime.now())) {
      _toast(l.coinsEarned(adCoinReward));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = ref.watch(coinsProvider);
    final now = DateTime.now();
    final claimed = c.claimedToday(now);
    final today = c.todayIndex(now);
    final left = c.adsLeft(now);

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
            Row(
              children: [
                Icon(
                  Icons.monetization_on_rounded,
                  color: AppTheme.goldText,
                  size: 34,
                ),
                const SizedBox(width: 10),
                Text(
                  '${c.balance}',
                  style: AppTheme.display(size: 44, color: AppTheme.ink),
                ),
                const SizedBox(width: 8),
                Text(
                  l.walletTitle,
                  style: TextStyle(
                    color: AppTheme.muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              l.dailyCheckin,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color:
                            (claimed && i <= today) || (!claimed && i < today)
                            ? AppTheme.lime
                            : (i == today && !claimed
                                  ? AppTheme.goldTint
                                  : AppTheme.fill),
                        borderRadius: BorderRadius.circular(10),
                        border: i == today && !claimed
                            ? Border.all(color: AppTheme.goldText, width: 1.5)
                            : null,
                      ),
                      child: Column(
                        children: [
                          Text(
                            '${i + 1}',
                            style: TextStyle(
                              fontSize: 10,
                              color: i < today || (claimed && i == today)
                                  ? AppTheme.onLime
                                  : AppTheme.muted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${checkinRewards[i]}',
                            style: AppTheme.display(
                              size: 18,
                              color: i < today || (claimed && i == today)
                                  ? AppTheme.onLime
                                  : AppTheme.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (claimed)
              OutlinedButton(onPressed: null, child: Text(l.claimedToday))
            else ...[
              FilledButton(
                onPressed: _busy ? null : () => _claim(doubled: false),
                child: Text(l.claimCoins(checkinRewards[today])),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _claim(doubled: true),
                icon: const Icon(Icons.play_circle_outline),
                label: Text(l.claimDouble(checkinRewards[today] * 2)),
              ),
            ],
            const SizedBox(height: 18),
            Text(
              l.moreCoins,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: (_busy || left == 0) ? null : _watchForCoins,
              icon: _busy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.play_circle_outline),
              label: Text(
                '${l.watchForCoins(adCoinReward)}  ·  ${l.adsLeftToday(left)}',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l.coinsEarnHint,
              style: TextStyle(fontSize: 12, color: AppTheme.muted),
            ),
          ],
        ),
      ),
    );
  }
}
