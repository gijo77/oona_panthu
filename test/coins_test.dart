import 'package:flutter_test/flutter_test.dart';
import 'package:oona_panthu/app/core/coins/coins.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences p;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    p = await SharedPreferences.getInstance();
  });

  test('check-in pays by streak day, once per day, resets after a gap', () {
    final n = CoinsNotifier(p);
    expect(n.claimCheckin(DateTime(2026, 12, 1)), 5); // day 1
    expect(n.claimCheckin(DateTime(2026, 12, 1)), 0); // already claimed
    expect(n.claimCheckin(DateTime(2026, 12, 2)), 5); // day 2
    expect(n.claimCheckin(DateTime(2026, 12, 3), multiplier: 2), 16); // day 3 x2
    expect(n.state.balance, 26);
    // miss a day -> back to day 1
    expect(n.claimCheckin(DateTime(2026, 12, 5)), 5);
    expect(CoinsNotifier(p).state.balance, 31); // persisted
  });

  test('day 7 pays the big reward', () {
    final n = CoinsNotifier(p);
    var total = 0;
    for (var d = 1; d <= 7; d++) {
      total = n.claimCheckin(DateTime(2026, 12, d));
    }
    expect(total, 25);
  });

  test('spending needs enough coins', () {
    final n = CoinsNotifier(p);
    n.earn(50);
    expect(n.spend(60), isFalse);
    expect(n.spend(40), isTrue);
    expect(n.state.balance, 10);
  });

  test('ad coins are capped per day', () {
    final n = CoinsNotifier(p);
    final day = DateTime(2026, 12, 1);
    for (var i = 0; i < adCoinsPerDay; i++) {
      expect(n.earnFromAd(day), isTrue);
    }
    expect(n.earnFromAd(day), isFalse);
    expect(n.state.balance, adCoinReward * adCoinsPerDay);
    expect(n.earnFromAd(DateTime(2026, 12, 2)), isTrue); // new day
  });
}
