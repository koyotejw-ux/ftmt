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

class ShopScreen extends StatelessWidget {
  final HeartWalletRepository wallet;
  final SupportedRegion currentRegion;

  const ShopScreen({super.key, required this.wallet, required this.currentRegion});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: wallet.heartStream,
      initialData: wallet.hearts,
      builder: (context, snapshot) {
        final currentHearts = snapshot.data ?? wallet.hearts;
        final remainingAds = wallet.rewardedAdRemainingToday;

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Current Balance Header Card
              GlassBox(
                padding: const EdgeInsets.all(18),
                backgroundColor: const Color(0xFF141B33).withValues(alpha: 0.8),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.pinkAccent.withValues(alpha: 0.15),
                        border: Border.all(color: Colors.pinkAccent.withValues(alpha: 0.3)),
                      ),
                      child: const Icon(Icons.favorite, color: Colors.pinkAccent, size: 30),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            wallet.hasVipPass
                                ? AppI18n.tr('vip_unlimited', currentRegion)
                                : AppI18n.tr('current_hearts', currentRegion),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            wallet.hasVipPass
                                ? AppI18n.tr('vip_master_desc', currentRegion)
                                : '$currentHearts Hearts Available',
                            style: const TextStyle(color: Color(0xFF9AA7C7), fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 1. HERO: Ultra-Low-Price VIP Subscription (Monthly / Yearly 50% OFF)
              VipSubscriptionCard(wallet: wallet, currentRegion: currentRegion),

              const SizedBox(height: 16),

              // 2. Free Rewarded Ad Heart Charger (Daily cap: 3/day)
              GlassBox(
                padding: const EdgeInsets.all(16),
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
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00E5FF).withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.play_circle_fill, color: Color(0xFF00E5FF), size: 26),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppI18n.tr('free_heart_station_title', currentRegion),
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${AppI18n.tr('free_heart_station_sub', currentRegion)} ($remainingAds/${HeartWalletRepository.dailyRewardedAdLimit})',
                                style: const TextStyle(color: Color(0xFF9AA7C7), fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: remainingAds > 0 ? const Color(0xFF00E5FF) : Colors.white12,
                          foregroundColor: remainingAds > 0 ? Colors.black : Colors.white54,
                          padding: const EdgeInsets.symmetric(vertical: 11),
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
                        icon: const Icon(Icons.video_collection_outlined, size: 18),
                        label: Text(
                          AppI18n.tr('watch_ad_free', currentRegion),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 3. One-Time Heart Packs (Price Anchors highlighting VIP subscription value)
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

              const SizedBox(height: 12),
              IapShopActions.buildRestoreButton(context, currentRegion: currentRegion),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildIapCard({
    required String title,
    required String price,
    required SupportedRegion currentRegion,
    required VoidCallback onBuy,
  }) {
    return GlassBox(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              title,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 4),
          Text(price, style: const TextStyle(color: Color(0xFF9AA7C7), fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: SpaceNavyTheme.goldBorder),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              ),
              onPressed: onBuy,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  AppI18n.tr('buy_button', currentRegion),
                  style: const TextStyle(color: SpaceNavyTheme.goldChampagne, fontSize: 12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
