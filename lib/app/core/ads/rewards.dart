import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/locale_provider.dart';
import 'ads.dart';
import 'ads_ids.dart';

/// Things a user can unlock by watching a rewarded ad.
enum RewardKind {
  /// No banner ads for [RewardKind.adFree.duration].
  adFree(Duration(hours: 1), 'reward_adfree_until', 60),

  /// Extra player stats on player profiles.
  detailedStats(Duration(hours: 24), 'reward_stats_until', 80),

  /// Allows creating teams beyond the free limit.
  extraTeams(Duration(hours: 24), 'reward_teams_until', 100),

  /// Allows creating tournaments beyond the free limit.
  extraTournaments(Duration(hours: 24), 'reward_tournaments_until', 100),

  /// Weekly / monthly leaderboard filters.
  leaderboardFilters(Duration(hours: 24), 'reward_leaderboard_until', 80),

  /// Export a match as CSV (short window so one ad covers one export session).
  exportMatch(Duration(minutes: 10), 'reward_export_until', 30);

  const RewardKind(this.duration, this.prefsKey, this.coinCost);
  final Duration duration;
  final String prefsKey;

  /// Coins that buy this unlock instead of watching an ad.
  final int coinCost;
}

/// Number of teams a user can keep before an unlock is needed.
const freeTeamLimit = 5;

/// Number of tournaments a user can create before an unlock is needed.
const freeTournamentLimit = 2;

/// Persisted expiry times for each unlock. State is the set of kinds that are
/// currently active; expiries are checked on every read, and a timer clears
/// the soonest-expiring one so listeners rebuild exactly when it ends.
final rewardsProvider = StateNotifierProvider<RewardsNotifier, Set<RewardKind>>(
  (ref) {
    return RewardsNotifier(ref.watch(sharedPreferencesProvider));
  },
);

class RewardsNotifier extends StateNotifier<Set<RewardKind>> {
  RewardsNotifier(this._prefs) : super(const {}) {
    _refresh();
  }

  final SharedPreferences _prefs;

  DateTime? _expiry(RewardKind k) {
    final ms = _prefs.getInt(k.prefsKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  bool isActive(RewardKind k) {
    final e = _expiry(k);
    return e != null && e.isAfter(DateTime.now());
  }

  void _refresh() {
    final active = {
      for (final k in RewardKind.values)
        if (isActive(k)) k,
    };
    if (active.length != state.length || !active.containsAll(state)) {
      state = active;
    }
    // Re-check when the nearest unlock expires.
    DateTime? soonest;
    for (final k in active) {
      final e = _expiry(k)!;
      if (soonest == null || e.isBefore(soonest)) soonest = e;
    }
    if (soonest != null) {
      final wait =
          soonest.difference(DateTime.now()) +
          const Duration(milliseconds: 500);
      Future.delayed(wait, () {
        if (mounted) _refresh();
      });
    }
  }

  Future<void> grant(RewardKind k) async {
    final base = _expiry(k);
    final start = (base != null && base.isAfter(DateTime.now()))
        ? base
        : DateTime.now();
    await _prefs.setInt(
      k.prefsKey,
      start.add(k.duration).millisecondsSinceEpoch,
    );
    _refresh();
  }

  Duration? remaining(RewardKind k) {
    final e = _expiry(k);
    if (e == null) return null;
    final d = e.difference(DateTime.now());
    return d.isNegative ? null : d;
  }
}

enum RewardResult { granted, dismissed, unavailable }

/// Loads and shows a rewarded ad and reports whether the user earned the
/// reward. Grants nothing by itself (used for in-game rewards such as a hint
/// or an extra life). Safe to call repeatedly; never throws.
Future<RewardResult> showRewardedAd() async {
  final ad = await _loadRewarded();
  if (ad == null) return RewardResult.unavailable;

  var earned = false;
  final closed = Completer<void>();
  AppOpenAdManager.instance.noteOtherFullScreenAd();
  ad.fullScreenContentCallback = FullScreenContentCallback(
    onAdDismissedFullScreenContent: (ad) {
      AppOpenAdManager.instance.noteOtherFullScreenAd();
      ad.dispose();
      if (!closed.isCompleted) closed.complete();
    },
    onAdFailedToShowFullScreenContent: (ad, error) {
      debugPrint('Rewarded failed to show: $error');
      ad.dispose();
      if (!closed.isCompleted) closed.complete();
    },
  );
  await ad.show(onUserEarnedReward: (_, __) => earned = true);
  await closed.future;
  return earned ? RewardResult.granted : RewardResult.dismissed;
}

/// Shows a rewarded ad and, when the user earns it, records the timed unlock
/// [kind].
Future<RewardResult> watchAdToUnlock(WidgetRef ref, RewardKind kind) async {
  final result = await showRewardedAd();
  if (result == RewardResult.granted) {
    await ref.read(rewardsProvider.notifier).grant(kind);
  }
  return result;
}

Future<RewardedAd?> _loadRewarded() async {
  final result = Completer<RewardedAd?>();
  RewardedAd.load(
    adUnitId: AdsIds.rewarded,
    request: const AdRequest(),
    rewardedAdLoadCallback: RewardedAdLoadCallback(
      onAdLoaded: result.complete,
      onAdFailedToLoad: (e) {
        debugPrint('Rewarded failed to load: $e');
        result.complete(null);
      },
    ),
  );
  return result.future.timeout(
    const Duration(seconds: 12),
    onTimeout: () => null,
  );
}
