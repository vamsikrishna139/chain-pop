import 'package:chain_pop/services/ads/ad_placements.dart';
import 'package:chain_pop/services/ads/google_mobile_ad_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// A second caller joining an in-flight load must not receive its failure:
/// those calls are mostly `unawaited`, so the error reached the zone handler
/// and Crashlytics recorded a failed ad load as a fatal crash.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final failure = LoadAdError(
    0,
    'com.google.android.gms.ads',
    'Unable to obtain a JavascriptEngine.',
    null,
  );

  test('rewarded: joiners of a failing load complete normally', () async {
    final callbacks = <RewardedAdLoadCallback>[];
    final service = GoogleMobileAdService(
      rewardedLoader: ({
        required adUnitId,
        required request,
        required rewardedAdLoadCallback,
      }) async =>
          callbacks.add(rewardedAdLoadCallback),
    );

    final first = service.preloadRewarded(AdPlacements.hint);
    final joiner = service.preloadRewarded(AdPlacements.hint);
    final show = service.showRewarded(placement: AdPlacements.hint);
    expect(callbacks, hasLength(1));

    final results = Future.wait<Object?>([first, joiner, show]);
    callbacks.single.onAdFailedToLoad(failure);

    expect((await results).last, isFalse);
  });

  test('interstitial: joiners of a failing load complete normally', () async {
    final callbacks = <InterstitialAdLoadCallback>[];
    final service = GoogleMobileAdService(
      interstitialLoader: ({
        required adUnitId,
        required request,
        required adLoadCallback,
      }) async =>
          callbacks.add(adLoadCallback),
    );

    final first = service.preloadInterstitial();
    final joiner = service.preloadInterstitial();
    expect(callbacks, hasLength(1));

    final results = Future.wait([first, joiner]);
    callbacks.single.onAdFailedToLoad(failure);

    await expectLater(results, completes);
  });
}
