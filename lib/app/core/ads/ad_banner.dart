import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ads_ids.dart';
import 'rewards.dart';

/// Anchored adaptive banner sized to the current screen width. Renders as
/// zero-height empty space until the ad loads (or forever, on failure), so
/// pages can place it as the last child of a Column without layout jumps.
class AdBanner extends ConsumerStatefulWidget {
  const AdBanner({super.key});

  @override
  ConsumerState<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends ConsumerState<AdBanner> {
  static const _maxAttempts = 3;
  static const _retryDelay = Duration(seconds: 15);

  BannerAd? _ad;
  bool _isLoaded = false;
  int _attempts = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _attempts = 0;
    _initAd();
  }

  Future<void> _initAd() async {
    final width = MediaQuery.of(context).size.width.truncate();
    final size = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(
      width,
    );
    if (!mounted || size == null) return;
    _ad?.dispose();
    _isLoaded = false;
    _ad = BannerAd(
      adUnitId: AdsIds.banner,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _isLoaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (!mounted) return;
          _attempts++;
          if (_attempts < _maxAttempts) {
            Future.delayed(_retryDelay, _initAd);
          }
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // A watched rewarded ad hides banners for a while.
    if (ref.watch(rewardsProvider).contains(RewardKind.adFree)) {
      return const SizedBox.shrink();
    }
    final ad = _ad;
    if (ad == null || !_isLoaded) return const SizedBox.shrink();
    return SizedBox(
      width: ad.size.width.toDouble(),
      height: ad.size.height.toDouble(),
      child: AdWidget(ad: ad),
    );
  }
}
