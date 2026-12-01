import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ads_ids.dart';

/// One-time SDK init: initializes the Mobile Ads SDK first (fast, local),
/// then runs the EEA/UK consent flow (UMP) without blocking startup.
///
/// To test the REAL ad units safely on your own phone, pass its test-device
/// hash at build time (printed in logcat as "setTestDeviceIds"):
///   flutter build apk --release --dart-define=AD_TEST_DEVICE=HASH
/// That device then shows labelled test ads from the real units.
const _adTestDevice = String.fromEnvironment('AD_TEST_DEVICE');

Future<void> initAds() async {
  if (_adTestDevice.isNotEmpty) {
    await MobileAds.instance.updateRequestConfiguration(
      RequestConfiguration(testDeviceIds: [_adTestDevice]),
    );
  }
  await MobileAds.instance.initialize();
  AppOpenAdManager.instance.init();
  unawaited(_runConsentFlow());
}

Future<void> _runConsentFlow() async {
  final completer = Completer<void>();
  final params = ConsentRequestParameters();
  ConsentInformation.instance.requestConsentInfoUpdate(
    params,
    () async {
      if (await ConsentInformation.instance.isConsentFormAvailable()) {
        ConsentForm.loadConsentForm(
          (form) async {
            if (await ConsentInformation.instance
                .getConsentStatus()
                .then((s) => s == ConsentStatus.required)) {
              final dismissed = Completer<void>();
              form.show((_) => dismissed.complete());
              await dismissed.future;
            }
            completer.complete();
          },
          (_) => completer.complete(),
        );
      } else {
        completer.complete();
      }
    },
    (_) => completer.complete(),
  );
  await completer.future.timeout(
    const Duration(seconds: 10),
    onTimeout: () {},
  );
}

final interstitialAdsProvider =
    StateNotifierProvider<InterstitialAds, InterstitialAd?>(
  (ref) => InterstitialAds(),
);

/// Preloads one interstitial and shows it via [maybeShow], at most once per
/// [cooldown]. Falls back to loading the next one when nothing is ready.
class InterstitialAds extends StateNotifier<InterstitialAd?> {
  InterstitialAds() : super(null) {
    _load();
  }

  static const cooldown = Duration(minutes: 4);
  DateTime? _lastShown;

  void _load() {
    InterstitialAd.load(
      adUnitId: AdsIds.interstitial,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => state = ad,
        onAdFailedToLoad: (error) {
          debugPrint('Interstitial failed to load: $error');
          state = null;
        },
      ),
    );
  }

  /// Shows the ad if one is loaded and the cooldown has passed; otherwise
  /// silently does nothing (and re-arms the loader).
  void maybeShow() {
    final ad = state;
    if (ad == null) {
      _load();
      return;
    }
    final last = _lastShown;
    if (last != null && DateTime.now().difference(last) < cooldown) {
      return;
    }
    state = null;
    _lastShown = DateTime.now();
    AppOpenAdManager.instance.noteOtherFullScreenAd();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        AppOpenAdManager.instance.noteOtherFullScreenAd();
        ad.dispose();
        _load();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Interstitial failed to show: $error');
        ad.dispose();
        _load();
      },
    );
    ad.show();
  }

  @override
  void dispose() {
    state?.dispose();
    super.dispose();
  }
}

/// App Open ad: shown once when the app cold-starts (if it has loaded within
/// [_coldStartWindow]) and when the user returns after the app was in the
/// background for at least [_minBackground]. Never shown over another ad, and
/// rate-limited by [_cooldown].
class AppOpenAdManager with WidgetsBindingObserver {
  AppOpenAdManager._();
  static final instance = AppOpenAdManager._();

  static const _coldStartWindow = Duration(seconds: 10);
  static const _minBackground = Duration(seconds: 30);
  static const _cooldown = Duration(minutes: 4);
  static const _maxAge = Duration(hours: 4);

  final DateTime _startedAt = DateTime.now();
  bool _initialized = false;
  bool _coldStartDone = false;
  bool _isShowing = false;
  bool _loading = false;
  AppOpenAd? _ad;
  DateTime? _loadedAt;
  DateTime? _lastShown;
  DateTime? _pausedAt;
  DateTime? _otherFullScreenAt;

  void init() {
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  /// Called by other full-screen ads so returning from them (which also
  /// pauses/resumes the activity) never triggers an App Open ad.
  void noteOtherFullScreenAd() => _otherFullScreenAt = DateTime.now();

  bool get _adFresh =>
      _ad != null &&
      _loadedAt != null &&
      DateTime.now().difference(_loadedAt!) < _maxAge;

  void _load() {
    if (_loading || _adFresh) return;
    _loading = true;
    AppOpenAd.load(
      adUnitId: AdsIds.appOpen,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _loading = false;
          _ad = ad;
          _loadedAt = DateTime.now();
          if (!_coldStartDone &&
              DateTime.now().difference(_startedAt) < _coldStartWindow) {
            _coldStartDone = true;
            _show();
          }
        },
        onAdFailedToLoad: (error) {
          _loading = false;
          debugPrint('App open ad failed to load: $error');
        },
      ),
    );
  }

  void _show() {
    if (_isShowing) return;
    if (!_adFresh) {
      _ad?.dispose();
      _ad = null;
      _load();
      return;
    }
    final last = _lastShown;
    if (last != null && DateTime.now().difference(last) < _cooldown) return;
    final other = _otherFullScreenAt;
    if (other != null &&
        DateTime.now().difference(other) < const Duration(seconds: 5)) {
      return;
    }
    final ad = _ad!;
    _ad = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) => _isShowing = true,
      onAdDismissedFullScreenContent: (ad) {
        _isShowing = false;
        _lastShown = DateTime.now();
        ad.dispose();
        _load();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        _isShowing = false;
        debugPrint('App open ad failed to show: $error');
        ad.dispose();
        _load();
      },
    );
    ad.show();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final paused = _pausedAt;
      _pausedAt = null;
      if (paused != null &&
          !_isShowing &&
          DateTime.now().difference(paused) >= _minBackground) {
        _show();
      }
    }
  }
}
