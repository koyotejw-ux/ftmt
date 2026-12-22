import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/localization/app_i18n.dart';
import '../../../core/localization/geo_detector.dart';
import '../../../core/theme/glass_box.dart';
import '../../../core/theme/space_navy_theme.dart';
import '../../ads/ad_manager.dart';
import '../data/heart_wallet_repository.dart';
import '../data/iap_service.dart';
import 'iap_shop_actions.dart';
import 'vip_subscription_card.dart';

class HeartShopBottomSheet extends StatefulWidget {
  final HeartWalletRepository wallet;
  final SupportedRegion currentRegion;

  const HeartShopBottomSheet({
    super.key,
    required this.wallet,
    this.currentRegion = SupportedRegion.korea,
  });

  static bool _isShowing = false;

  static void show(
    BuildContext context,
    HeartWalletRepository wallet, {
    SupportedRegion currentRegion = SupportedRegion.korea,
  }) {
    if (_isShowing) return;
    _isShowing = true;
    showModalBottomSheet(
      context: context,
      useRootNavigator: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => HeartShopBottomSheet(wallet: wallet, currentRegion: currentRegion),
    ).whenComplete(() => _isShowing = false);
  }

  @override
  State<HeartShopBottomSheet> createState() => _HeartShopBottomSheetState();
}

class _HeartShopBottomSheetState extends State<HeartShopBottomSheet> {
  StreamSubscription<String>? _iapSubscription;

  @override
  void initState() {
    super.initState();
    _iapSubscription = IapService.instance.onProductDelivered.listen((_) {
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    });
  }

  @override
  void dispose() {
    _iapSubscription?.cancel();
    super.dispose();
  }

  HeartWalletRepository get wallet => widget.wallet;
  SupportedRegion get currentRegion => widget.currentRegion;

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom + MediaQuery.of(context).padding.bottom + 28.0;
    final remainingAds = wallet.rewardedAdRemainingToday;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: bottomPadding,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF0D1224),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: SpaceNavyTheme.goldChampagne, width: 1.5),
        ),
      ),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppI18n.tr('shop_title', currentRegion),
                    style: const TextStyle(
                      color: SpaceNavyTheme.goldChampagne,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: SpaceNavyTheme.goldBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.favorite, color: Colors.pinkAccent, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        wallet.hasVipPass ? 'VIP' : '${wallet.hearts} ❤️',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // 1. HERO: Subscription Card (Yearly 50% OFF / Monthly)
            VipSubscriptionCard(wallet: wallet, currentRegion: currentRegion),

            const SizedBox(height: 14),

            // 2. Free Rewarded Ad Heart Charger (Daily cap: 3/day)
            GlassBox(
              padding: const EdgeInsets.all(14),
              backgroundColor: const Color(0xFF00E5FF).withValues(alpha: 0.08),
              border: Border.all(color: const Color(0xFF00E5FF).withValues(alpha: 0.4)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00E5FF).withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.play_circle_fill, color: Color(0xFF00E5FF), size: 24),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppI18n.tr('free_heart_station_title', currentRegion),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${AppI18n.tr('free_heart_station_sub', currentRegion)} ($remainingAds/${HeartWalletRepository.dailyRewardedAdLimit})',
                              style: const TextStyle(color: Color(0xFF9AA7C7), fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: remainingAds > 0 ? const Color(0xFF00E5FF) : Colors.white12,
                        foregroundColor: remainingAds > 0 ? Colors.black : Colors.white54,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        elevation: remainingAds > 0 ? 2 : 0,
                      ),
                      onPressed: () async {
                        if (!wallet.canWatchRewardedAdToday) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(AppI18n.tr('rewarded_limit_reached', currentRegion))),
                          );
                          return;
                        }
                        Navigator.of(context).pop();
                        final rewarded = await AdManager.instance.showRewardedAd(context, region: currentRegion);
                        if (rewarded) {
                          await wallet.addHearts(HeartWalletRepository.rewardedAdHearts);
                          await wallet.recordRewardedAdWatch();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  AppI18n.tr('hearts_charged_snack', currentRegion)
                                      .replaceAll('{count}', '${HeartWalletRepository.rewardedAdHearts}'),
                                ),
                              ),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.video_collection_outlined, size: 17),
                      label: Text(
                        AppI18n.tr('watch_ad_free', currentRegion),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // 3. One-Time Heart Packs (Price Anchors)
            Row(
              children: [
                Expanded(
                  child: _buildIapCard(
                    title: AppI18n.tr('heart_pack_10', currentRegion),
                    price: IapService.instance.getDisplayPrice(
                      IapProductCatalog.heartPack10,
                      currentRegion == SupportedRegion.korea ? '₩1,500' : '\$0.99',
                    ),
                    currentRegion: currentRegion,
                    onBuy: () => IapShopActions.launchPurchase(
                      context,
                      productId: IapProductCatalog.heartPack10,
                      currentRegion: currentRegion,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildIapCard(
                    title: AppI18n.tr('heart_pack_30', currentRegion),
                    price: IapService.instance.getDisplayPrice(
                      IapProductCatalog.heartPack30,
                      currentRegion == SupportedRegion.korea ? '₩3,300' : '\$2.49',
                    ),
                    currentRegion: currentRegion,
                    onBuy: () => IapShopActions.launchPurchase(
                      context,
                      productId: IapProductCatalog.heartPack30,
                      currentRegion: currentRegion,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),
            IapShopActions.buildRestoreButton(context, currentRegion: currentRegion),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildIapCard({
    required String title,
    required String price,
    required SupportedRegion currentRegion,
    required VoidCallback onBuy,
  }) {
    return GlassBox(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              title,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 4),
          Text(price, style: const TextStyle(color: Color(0xFF9AA7C7), fontSize: 11, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: SpaceNavyTheme.goldBorder),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              ),
              onPressed: onBuy,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  AppI18n.tr('buy_button', currentRegion),
                  style: const TextStyle(color: SpaceNavyTheme.goldChampagne, fontSize: 11),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
