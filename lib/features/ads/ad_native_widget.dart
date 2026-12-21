import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../../core/constants/ad_constants.dart';
import '../../core/localization/app_i18n.dart';
import '../../core/localization/geo_detector.dart';
import '../../core/theme/space_navy_theme.dart';
import '../economy/data/heart_wallet_repository.dart';
import '../economy/presentation/heart_shop_bottom_sheet.dart';

/// High-eCPM Native Advanced Ad Widget styled to blend into FortuneMatch's Space Navy theme.
/// Auto-hides reactively the moment the user activates No-Ads or VIP Master Pass.
class AdNativeWidget extends StatefulWidget {
  final HeartWalletRepository wallet;
  final SupportedRegion currentRegion;
  final EdgeInsetsGeometry margin;
  final TemplateType templateType;

  const AdNativeWidget({
    super.key,
    required this.wallet,
    this.currentRegion = SupportedRegion.korea,
    this.margin = const EdgeInsets.symmetric(vertical: 8),
    this.templateType = TemplateType.medium,
  });

  @override
  State<AdNativeWidget> createState() => _AdNativeWidgetState();
}

class _AdNativeWidgetState extends State<AdNativeWidget> {
  NativeAd? _nativeAd;
  bool _isAdLoaded = false;
  StreamSubscription<int>? _walletSub;

  @override
  void initState() {
    super.initState();
    _walletSub = widget.wallet.heartStream.listen((_) {
      if (!mounted) return;
      if (widget.wallet.hasNoAds && _nativeAd != null) {
        _nativeAd?.dispose();
        _nativeAd = null;
        setState(() => _isAdLoaded = false);
      } else {
        setState(() {});
      }
    });
    _loadNativeAd();
  }

  void _loadNativeAd() {
    if (widget.wallet.hasNoAds || !AdConstants.isSupportedPlatform) return;

    try {
      _nativeAd = NativeAd(
        adUnitId: AdConstants.nativeAdUnitId,
        request: const AdRequest(),
        nativeTemplateStyle: NativeTemplateStyle(
          templateType: widget.templateType,
          mainBackgroundColor: const Color(0xFF0F1528),
          cornerRadius: 14.0,
          callToActionTextStyle: NativeTemplateTextStyle(
            textColor: Colors.black,
            backgroundColor: SpaceNavyTheme.goldChampagne,
            style: NativeTemplateFontStyle.bold,
            size: 13.0,
          ),
          primaryTextStyle: NativeTemplateTextStyle(
            textColor: Colors.white,
            backgroundColor: Colors.transparent,
            style: NativeTemplateFontStyle.bold,
            size: 14.0,
          ),
          secondaryTextStyle: NativeTemplateTextStyle(
            textColor: const Color(0xFF9AA7C7),
            backgroundColor: Colors.transparent,
            style: NativeTemplateFontStyle.normal,
            size: 12.0,
          ),
          tertiaryTextStyle: NativeTemplateTextStyle(
            textColor: SpaceNavyTheme.goldChampagne,
            backgroundColor: Colors.transparent,
            style: NativeTemplateFontStyle.normal,
            size: 11.0,
          ),
        ),
        listener: NativeAdListener(
          onAdLoaded: (ad) {
            if (mounted && !widget.wallet.hasNoAds) {
              setState(() => _isAdLoaded = true);
            } else {
              ad.dispose();
            }
          },
          onAdFailedToLoad: (ad, error) {
            ad.dispose();
            _nativeAd = null;
            debugPrint('[AdNativeWidget] Native ad failed to load: $error');
          },
        ),
      )..load();
    } catch (e) {
      debugPrint('[AdNativeWidget] Native ad load error: $e');
    }
  }

  @override
  void dispose() {
    _walletSub?.cancel();
    _nativeAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.wallet.hasNoAds) {
      return const SizedBox.shrink();
    }

    // 1. Live AdMob Native Advanced Ad
    if (_isAdLoaded && _nativeAd != null) {
      final isMedium = widget.templateType == TemplateType.medium;
      return Container(
        margin: widget.margin,
        constraints: BoxConstraints(
          minWidth: 300,
          minHeight: isMedium ? 320 : 95,
          maxHeight: isMedium ? 380 : 120,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1528),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: SpaceNavyTheme.goldBorder.withValues(alpha: 0.45)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: AdWidget(ad: _nativeAd!),
        ),
      );
    }

    // 2. Graceful VIP House Card fallback while loading or on web/offline
    return Container(
      margin: widget.margin,
      decoration: BoxDecoration(
        color: const Color(0xFF0F1528),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SpaceNavyTheme.goldBorder.withValues(alpha: 0.45)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            HeartShopBottomSheet.show(context, widget.wallet, currentRegion: widget.currentRegion);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: SpaceNavyTheme.goldChampagne.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.workspace_premium, color: SpaceNavyTheme.goldChampagne, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: SpaceNavyTheme.goldChampagne.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              AppI18n.tr('admob_sponsored_badge', widget.currentRegion),
                              style: const TextStyle(
                                color: SpaceNavyTheme.goldChampagne,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              AppI18n.tr('vip_master_title', widget.currentRegion),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        AppI18n.tr('admob_banner_tagline', widget.currentRegion),
                        style: const TextStyle(
                          color: Color(0xFF9AA7C7),
                          fontSize: 11,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE5C07B), Color(0xFFFFB300)],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'VIP',
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
