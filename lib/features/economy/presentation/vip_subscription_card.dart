import 'package:flutter/material.dart';
import '../../../core/localization/app_i18n.dart';
import '../../../core/localization/geo_detector.dart';
import '../../../core/theme/glass_box.dart';
import '../../../core/theme/space_navy_theme.dart';
import '../data/heart_wallet_repository.dart';
import '../data/iap_service.dart';
import 'iap_shop_actions.dart';

/// Subscription-First Hero Card: Monthly ($1.99/mo) vs Yearly ($11.99/yr = $0.99/mo, 50% OFF).
/// Designed to anchor against single heart packs so subscribing is an obvious no-brainer.
class VipSubscriptionCard extends StatefulWidget {
  final HeartWalletRepository wallet;
  final SupportedRegion currentRegion;

  const VipSubscriptionCard({
    super.key,
    required this.wallet,
    required this.currentRegion,
  });

  @override
  State<VipSubscriptionCard> createState() => _VipSubscriptionCardState();
}

class _VipSubscriptionCardState extends State<VipSubscriptionCard> {
  // Default to Yearly VIP (lowest monthly equivalent: $0.99/mo · 50% OFF)
  bool _isYearlySelected = true;

  String get _selectedProductId =>
      _isYearlySelected ? IapProductCatalog.vipYearlyPass : IapProductCatalog.vipMonthlyPass;

  String _yearlyPriceLabel() {
    final fallback = widget.currentRegion == SupportedRegion.korea ? '₩14,900/년' : '\$11.99/yr';
    return IapService.instance.getDisplayPrice(IapProductCatalog.vipYearlyPass, fallback);
  }

  String _monthlyPriceLabel() {
    final fallback = widget.currentRegion == SupportedRegion.korea ? '₩2,900/월' : '\$1.99/mo';
    return IapService.instance.getDisplayPrice(IapProductCatalog.vipMonthlyPass, fallback);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.currentRegion;
    final isVip = widget.wallet.hasVipPass;

    return GlassBox(
      padding: const EdgeInsets.all(18),
      backgroundColor: const Color(0xFFE5C07B).withValues(alpha: 0.11),
      border: Border.all(color: SpaceNavyTheme.goldChampagne, width: 1.6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: SpaceNavyTheme.goldChampagne.withValues(alpha: 0.2),
                ),
                child: const Icon(Icons.workspace_premium, color: SpaceNavyTheme.goldChampagne, size: 24),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppI18n.tr('vip_master_title', r),
                      style: const TextStyle(
                        color: SpaceNavyTheme.goldChampagne,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppI18n.tr('vip_master_desc', r),
                      style: const TextStyle(color: Colors.white70, fontSize: 11, height: 1.3),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // 4 Compelling Subscription-Only Benefits
          _buildBenefitRow(AppI18n.tr('vip_benefit_1', r)),
          const SizedBox(height: 6),
          _buildBenefitRow(AppI18n.tr('vip_benefit_2', r)),
          const SizedBox(height: 6),
          _buildBenefitRow(AppI18n.tr('vip_benefit_3', r)),
          const SizedBox(height: 6),
          _buildBenefitRow(AppI18n.tr('vip_benefit_4', r)),

          const SizedBox(height: 16),

          if (isVip)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: SpaceNavyTheme.goldChampagne.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: SpaceNavyTheme.goldChampagne),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.verified, color: SpaceNavyTheme.goldChampagne, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    AppI18n.tr('vip_unlimited', r),
                    style: const TextStyle(
                      color: SpaceNavyTheme.goldChampagne,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            // Plan Selector: Yearly (50% OFF) vs Monthly
            _buildPlanOption(
              selected: _isYearlySelected,
              badge: 'BEST · 50% OFF',
              title: AppI18n.tr('vip_plan_yearly', r),
              subtitle: AppI18n.tr('vip_plan_yearly_sub', r),
              price: _yearlyPriceLabel(),
              onTap: () => setState(() => _isYearlySelected = true),
            ),
            const SizedBox(height: 8),
            _buildPlanOption(
              selected: !_isYearlySelected,
              title: AppI18n.tr('vip_plan_monthly', r),
              subtitle: AppI18n.tr('vip_plan_monthly_sub', r),
              price: _monthlyPriceLabel(),
              onTap: () => setState(() => _isYearlySelected = false),
            ),

            const SizedBox(height: 14),

            // High-Contrast Subscribe CTA
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: SpaceNavyTheme.goldChampagne,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 4,
                ),
                onPressed: () => IapShopActions.launchPurchase(
                  context,
                  productId: _selectedProductId,
                  currentRegion: r,
                ),
                child: Text(
                  '${AppI18n.tr('vip_subscribe_cta', r)} (${_isYearlySelected ? _yearlyPriceLabel() : _monthlyPriceLabel()})',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                ),
              ),
            ),

            const SizedBox(height: 8),
            Center(
              child: Text(
                AppI18n.tr('vip_cancel_anytime', r),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white54, fontSize: 10),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBenefitRow(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: Color(0xFFE6ECF8),
        fontSize: 12,
        height: 1.35,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _buildPlanOption({
    required bool selected,
    String? badge,
    required String title,
    required String subtitle,
    required String price,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? SpaceNavyTheme.goldChampagne.withValues(alpha: 0.16)
              : const Color(0xFF0D1224).withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? SpaceNavyTheme.goldChampagne : Colors.white24,
            width: selected ? 1.6 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: selected ? SpaceNavyTheme.goldChampagne : Colors.white38,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: TextStyle(
                            color: selected ? SpaceNavyTheme.goldChampagne : Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: SpaceNavyTheme.goldChampagne,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            badge,
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Color(0xFF9AA7C7), fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              price,
              style: TextStyle(
                color: selected ? SpaceNavyTheme.goldChampagne : Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
