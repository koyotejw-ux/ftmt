import 'dart:io';
import 'package:flutter/foundation.dart';

/// Centralized Google AdMob Ad Unit IDs and Settings
///
/// - Debug builds automatically use Google's official test ad unit IDs (`kDebugMode`)
///   to protect the publisher account from invalid-traffic policy violations.
/// - Profile / Release builds automatically serve the real production AdMob IDs below.
/// - Note: Update `android/app/src/main/AndroidManifest.xml`
///   `com.google.android.gms.ads.APPLICATION_ID` with your real AdMob App ID
///   (`ca-app-pub-1377047377548020~XXXXXXXXXX`) before Play Store release.
class AdConstants {
  /// Debug builds use test ads; Release/Profile builds use real production IDs.
  static bool get useTestAds => kDebugMode;

  static bool get isSupportedPlatform => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  // 1. 배너 광고 단위 ID (Banner)
  static const String testBannerIdAndroid = 'ca-app-pub-3940256099942544/6300978111';
  static const String testBannerIdIos = 'ca-app-pub-3940256099942544/2934735716';
  static const String realBannerIdAndroid = 'ca-app-pub-1377047377548020/5718911598';
  static const String realBannerIdIos = 'ca-app-pub-3940256099942544/2934735716';

  // 2. 전면 광고 단위 ID (Interstitial)
  static const String testInterstitialIdAndroid = 'ca-app-pub-3940256099942544/1033173712';
  static const String testInterstitialIdIos = 'ca-app-pub-3940256099942544/4411468910';
  static const String realInterstitialIdAndroid = 'ca-app-pub-1377047377548020/7581978983';
  static const String realInterstitialIdIos = 'ca-app-pub-3940256099942544/4411468910';

  // 3. 보상형 광고 단위 ID (Rewarded)
  static const String testRewardedIdAndroid = 'ca-app-pub-3940256099942544/5224354917';
  static const String testRewardedIdIos = 'ca-app-pub-3940256099942544/1712485313';
  static const String realRewardedIdAndroid = 'ca-app-pub-1377047377548020/6404628688';
  static const String realRewardedIdIos = 'ca-app-pub-3940256099942544/1712485313';

  // 4. 보상형 전면 광고 단위 ID (Rewarded Interstitial)
  static const String testRewardedInterstitialIdAndroid = 'ca-app-pub-3940256099942544/5354046379';
  static const String testRewardedInterstitialIdIos = 'ca-app-pub-3940256099942544/6978759866';
  static const String realRewardedInterstitialIdAndroid = 'ca-app-pub-1377047377548020/1622561941';
  static const String realRewardedInterstitialIdIos = 'ca-app-pub-3940256099942544/6978759866';

  // 5. 네이티브 광고 고급형 단위 ID (Native Advanced)
  static const String testNativeIdAndroid = 'ca-app-pub-3940256099942544/2247696110';
  static const String testNativeIdIos = 'ca-app-pub-3940256099942544/3986624511';
  static const String realNativeIdAndroid = 'ca-app-pub-1377047377548020/5798802645';
  static const String realNativeIdIos = 'ca-app-pub-3940256099942544/3986624511';

  // 6. 앱 오프닝 광고 단위 ID (App Open)
  static const String testAppOpenIdAndroid = 'ca-app-pub-3940256099942544/9257395921';
  static const String testAppOpenIdIos = 'ca-app-pub-3940256099942544/5575463023';
  static const String realAppOpenIdAndroid = 'ca-app-pub-1377047377548020/9466584911';
  static const String realAppOpenIdIos = 'ca-app-pub-3940256099942544/5575463023';

  static String _pick(String testAndroid, String testIos, String realAndroid, String realIos) {
    if (kIsWeb) return '';
    if (useTestAds) {
      return Platform.isAndroid ? testAndroid : testIos;
    }
    return Platform.isAndroid ? realAndroid : realIos;
  }

  static String get bannerAdUnitId => _pick(
        testBannerIdAndroid,
        testBannerIdIos,
        realBannerIdAndroid,
        realBannerIdIos,
      );

  static String get interstitialAdUnitId => _pick(
        testInterstitialIdAndroid,
        testInterstitialIdIos,
        realInterstitialIdAndroid,
        realInterstitialIdIos,
      );

  static String get rewardedAdUnitId => _pick(
        testRewardedIdAndroid,
        testRewardedIdIos,
        realRewardedIdAndroid,
        realRewardedIdIos,
      );

  static String get rewardedInterstitialAdUnitId => _pick(
        testRewardedInterstitialIdAndroid,
        testRewardedInterstitialIdIos,
        realRewardedInterstitialIdAndroid,
        realRewardedInterstitialIdIos,
      );

  static String get nativeAdUnitId => _pick(
        testNativeIdAndroid,
        testNativeIdIos,
        realNativeIdAndroid,
        realNativeIdIos,
      );

  static String get appOpenAdUnitId => _pick(
        testAppOpenIdAndroid,
        testAppOpenIdIos,
        realAppOpenIdAndroid,
        realAppOpenIdIos,
      );
}
