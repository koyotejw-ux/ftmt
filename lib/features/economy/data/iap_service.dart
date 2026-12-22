import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'heart_wallet_repository.dart';

/// Pre-configured In-App Purchase & Subscription definitions matching Google Play Store Console
///
/// Subscription-First Low-Price Funnel (No Lifetime Pass):
/// - Anchor consumables: Heart Pack 10 ($0.99 / ₩1,500), Heart Pack 30 ($2.49 / ₩3,300)
/// - Hero subscriptions:
///   1) Monthly VIP (`vip_monthly_pass`): $1.99/mo (₩2,900/월) — cheaper than 30 hearts!
///   2) Yearly VIP (`vip_yearly_pass`): $11.99/yr (₩14,900/년 → $0.99/mo · 월 ₩1,240, 50% OFF!)
class IapProductCatalog {
  // 1. 소모성 아이템 (가격 앵커): 하트 10개 팩 ($0.99 / ₩1,500)
  static const String heartPack10 = 'heart_pack_10';

  // 2. 소모성 아이템 (가격 앵커): 하트 30개 팩 ($2.49 / ₩3,300)
  static const String heartPack30 = 'heart_pack_30';

  // 3. 정기구독: VIP 월간 패스 ($1.99/월 / ₩2,900/월)
  static const String vipMonthlyPass = 'vip_monthly_pass';

  // 4. 정기구독 (BEST VALUE - 50% 할인): VIP 연간 패스 ($11.99/년 / ₩14,900/년 -> 월 ₩1,240)
  static const String vipYearlyPass = 'vip_yearly_pass';

  static const Set<String> allProductIds = {
    heartPack10,
    heartPack30,
    vipMonthlyPass,
    vipYearlyPass,
  };

  static bool isSubscription(String productId) =>
      productId == vipMonthlyPass || productId == vipYearlyPass;
}

/// Production Google Play In-App Billing & Subscription Service
class IapService {
  static final IapService instance = IapService._();
  IapService._();

  InAppPurchase? _iapInstance;
  InAppPurchase get _iap => _iapInstance ??= InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  HeartWalletRepository? _wallet;

  bool _isAvailable = false;
  bool get isAvailable => _isAvailable;

  final Map<String, ProductDetails> _products = {};
  Map<String, ProductDetails> get products => _products;

  final _deliveredController = StreamController<String>.broadcast();
  Stream<String> get onProductDelivered => _deliveredController.stream;

  bool _isInitialized = false;

  /// Return localized Google Play store price if loaded, otherwise fallback label
  String getDisplayPrice(String productId, String fallbackPrice) {
    return _products[productId]?.price ?? fallbackPrice;
  }

  /// Initialize Google Play Billing and setup purchase listener
  Future<void> initialize(HeartWalletRepository wallet) async {
    if (_isInitialized) return;
    _wallet = wallet;

    try {
      _isAvailable = await _iap.isAvailable();
      if (_isAvailable) {
        _subscription = _iap.purchaseStream.listen(
          _handlePurchaseUpdates,
          onDone: () => _subscription?.cancel(),
          onError: (error) => debugPrint('[IapService] Purchase stream error: $error'),
        );
        await queryProducts();
      }
    } catch (e) {
      debugPrint('[IapService] Initialize error: $e');
    }

    _isInitialized = true;
  }

  /// Query registered products & subscriptions from Google Play Console
  Future<void> queryProducts() async {
    try {
      final response = await _iap.queryProductDetails(IapProductCatalog.allProductIds);
      if (response.notFoundIDs.isNotEmpty) {
        debugPrint('[IapService] Not found product IDs in Play Console: ${response.notFoundIDs}');
      }
      for (final p in response.productDetails) {
        _products[p.id] = p;
      }
    } catch (e) {
      debugPrint('[IapService] Query products failed: $e');
    }
  }

  /// Process purchase & subscription events from Google Play Store
  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> purchaseDetailsList) async {
    for (final purchaseDetails in purchaseDetailsList) {
      if (purchaseDetails.status == PurchaseStatus.pending) {
        // Pending transaction (e.g. parental approval)
      } else {
        if (purchaseDetails.status == PurchaseStatus.error) {
          debugPrint('[IapService] Purchase error: ${purchaseDetails.error}');
        } else if (purchaseDetails.status == PurchaseStatus.purchased ||
            purchaseDetails.status == PurchaseStatus.restored) {
          await _deliverProduct(purchaseDetails);
        }

        if (purchaseDetails.pendingCompletePurchase) {
          await _iap.completePurchase(purchaseDetails);
        }
      }
    }
  }

  /// Deliver purchased in-app goods or activate VIP subscription
  Future<void> _deliverProduct(PurchaseDetails purchase) async {
    if (_wallet == null) return;
    final productId = purchase.productID;

    switch (productId) {
      case IapProductCatalog.heartPack10:
        await _wallet!.addHearts(10);
        _deliveredController.add(productId);
        break;
      case IapProductCatalog.heartPack30:
        await _wallet!.addHearts(30);
        _deliveredController.add(productId);
        break;
      case IapProductCatalog.vipMonthlyPass:
      case IapProductCatalog.vipYearlyPass:
        await _wallet!.activateVipSubscription(productId);
        _deliveredController.add(productId);
        break;
    }
  }

  /// Initiate in-app purchase or subscription flow (debug-only fallback when products are not yet active)
  Future<bool> buyProduct(String productId) async {
    if (_wallet == null) return false;

    if (_products.isEmpty && _isAvailable) {
      await queryProducts();
    }

    // 1. If Google Play Store product / subscription is loaded
    if (_products.containsKey(productId)) {
      final productDetails = _products[productId]!;
      final purchaseParam = PurchaseParam(productDetails: productDetails);

      if (productId == IapProductCatalog.heartPack10 || productId == IapProductCatalog.heartPack30) {
        return await _iap.buyConsumable(purchaseParam: purchaseParam);
      } else {
        // Subscriptions use buyNonConsumable in Flutter's in_app_purchase plugin
        return await _iap.buyNonConsumable(purchaseParam: purchaseParam);
      }
    }

    // 2. Never grant free IAP items in release builds when store catalog is unavailable
    if (!kDebugMode) {
      debugPrint('[IapService] Product $productId unavailable in Play Console.');
      return false;
    }

    // 3. Debug-only fallback for local development testing
    debugPrint('[IapService] Product $productId not yet active in Console. Using debug fallback.');
    switch (productId) {
      case IapProductCatalog.heartPack10:
        await _wallet!.addHearts(10);
        _deliveredController.add(productId);
        return true;
      case IapProductCatalog.heartPack30:
        await _wallet!.addHearts(30);
        _deliveredController.add(productId);
        return true;
      case IapProductCatalog.vipMonthlyPass:
      case IapProductCatalog.vipYearlyPass:
        await _wallet!.activateVipSubscription(productId);
        _deliveredController.add(productId);
        return true;
      default:
        return false;
    }
  }

  /// Restore active subscriptions (Google Play / App Store requirement)
  Future<bool> restorePurchases() async {
    if (_isAvailable) {
      await _iap.restorePurchases();
      return true;
    }
    return false;
  }

  void dispose() {
    _subscription?.cancel();
  }
}
