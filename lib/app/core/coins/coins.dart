import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/sudoku/domain/sudoku_progress.dart';
import '../l10n/locale_provider.dart';

/// Check-in reward for each day of the 7-day cycle.
const checkinRewards = [5, 5, 8, 8, 10, 10, 25];

/// Coins for watching an optional ad, and how many times per day.
const adCoinReward = 10;
const adCoinsPerDay = 5;

class CoinsState {
  const CoinsState({
    this.balance = 0,
    this.lastCheckin = 0,
    this.streak = 0,
    this.adDay = 0,
    this.adCount = 0,
  });

  final int balance;

  /// Day key of the last claimed check-in (0 = never).
  final int lastCheckin;

  /// Consecutive check-in days (1 = first day of a cycle).
  final int streak;
  final int adDay;
  final int adCount;

  bool claimedToday(DateTime now) => lastCheckin == dayKey(now);

  /// Streak that would be showing today (resets when a day was missed).
  int currentStreak(DateTime now) =>
      visibleStreak(last: lastCheckin, streak: streak, today: dayKey(now));

  /// Index (0-6) into [checkinRewards] for today's claim.
  int todayIndex(DateTime now) =>
      claimedToday(now) ? (streak - 1) % 7 : currentStreak(now) % 7;

  int adsLeft(DateTime now) => adDay == dayKey(now)
      ? (adCoinsPerDay - adCount).clamp(0, 99)
      : adCoinsPerDay;
}

final coinsProvider = StateNotifierProvider<CoinsNotifier, CoinsState>((ref) {
  return CoinsNotifier(ref.watch(sharedPreferencesProvider));
});

class CoinsNotifier extends StateNotifier<CoinsState> {
  CoinsNotifier(this._p)
    : super(
        CoinsState(
          balance: _p.getInt('coins_balance') ?? 0,
          lastCheckin: _p.getInt('coins_last_checkin') ?? 0,
          streak: _p.getInt('coins_streak') ?? 0,
          adDay: _p.getInt('coins_ad_day') ?? 0,
          adCount: _p.getInt('coins_ad_count') ?? 0,
        ),
      );

  final SharedPreferences _p;

  void _save(CoinsState s) {
    state = s;
    _p.setInt('coins_balance', s.balance);
    _p.setInt('coins_last_checkin', s.lastCheckin);
    _p.setInt('coins_streak', s.streak);
    _p.setInt('coins_ad_day', s.adDay);
    _p.setInt('coins_ad_count', s.adCount);
  }

  CoinsState _with({
    int? balance,
    int? lastCheckin,
    int? streak,
    int? adDay,
    int? adCount,
  }) => CoinsState(
    balance: balance ?? state.balance,
    lastCheckin: lastCheckin ?? state.lastCheckin,
    streak: streak ?? state.streak,
    adDay: adDay ?? state.adDay,
    adCount: adCount ?? state.adCount,
  );

  void earn(int n) => _save(_with(balance: state.balance + n));

  bool spend(int n) {
    if (state.balance < n) return false;
    _save(_with(balance: state.balance - n));
    return true;
  }

  /// Claims today's check-in; returns the coins it is worth (before any
  /// multiplier), or 0 when already claimed. [multiplier] is 2 after an ad.
  int claimCheckin(DateTime now, {int multiplier = 1}) {
    if (state.claimedToday(now)) return 0;
    final today = dayKey(now);
    final streak = nextStreak(
      last: state.lastCheckin,
      streak: state.streak,
      today: today,
    );
    final reward = checkinRewards[(streak - 1) % 7] * multiplier;
    _save(
      _with(
        balance: state.balance + reward,
        lastCheckin: today,
        streak: streak,
      ),
    );
    return reward;
  }

  /// Records one watched ad for coins. False when today's limit is used up.
  bool earnFromAd(DateTime now) {
    final today = dayKey(now);
    final used = state.adDay == today ? state.adCount : 0;
    if (used >= adCoinsPerDay) return false;
    _save(
      _with(
        balance: state.balance + adCoinReward,
        adDay: today,
        adCount: used + 1,
      ),
    );
    return true;
  }
}
