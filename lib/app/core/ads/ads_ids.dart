import 'package:flutter/foundation.dart';

/// Ad unit IDs. Debug builds always use Google's public test units (never
/// click real ads while developing — it can get the AdMob account banned);
/// release builds use the real AdMob units.
abstract final class AdsIds {
  static const String _testBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitial =
      'ca-app-pub-3940256099942544/1033173712';

  static const String _testAppOpen = 'ca-app-pub-3940256099942544/9257395921';

  static const String _testRewarded = 'ca-app-pub-3940256099942544/5224354917';

  static const String _liveBanner = 'ca-app-pub-7702388842063678/8907445626';
  static const String _liveInterstitial =
      'ca-app-pub-7702388842063678/7023518314';
  static const String _liveAppOpen = 'ca-app-pub-7702388842063678/6679119563';
  static const String _liveRewarded = 'ca-app-pub-7702388842063678/3994483575';

  static String get banner => kReleaseMode ? _liveBanner : _testBanner;
  static String get interstitial =>
      kReleaseMode ? _liveInterstitial : _testInterstitial;
  static String get appOpen => kReleaseMode ? _liveAppOpen : _testAppOpen;
  static String get rewarded => kReleaseMode ? _liveRewarded : _testRewarded;
}
