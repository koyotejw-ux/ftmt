import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/localization/app_i18n.dart';
import 'core/localization/geo_detector.dart';
import 'core/theme/aura_painter.dart';
import 'core/theme/space_navy_theme.dart';
import 'features/economy/data/heart_wallet_repository.dart';
import 'features/profile/data/user_profile_repository.dart';
import 'features/fortune_splash_screen.dart';
import 'features/ads/ad_banner_widget.dart';
import 'features/fortune/presentation/fortune_hub_screen.dart';
import 'features/match/presentation/match_hub_screen.dart';
import 'features/economy/presentation/shop_screen.dart';
import 'features/economy/presentation/vault_screen.dart';
import 'features/settings/presentation/settings_screen.dart';
import 'features/ads/ad_manager.dart';
import 'features/economy/data/iap_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  final wallet = await HeartWalletRepository.create();
  final profileRepo = await UserProfileRepository.create();

  // Initialize Google Mobile Ads & Google Play In-App Billing in parallel
  // so Flutter draws FortuneSplashScreen immediately without native splash delay.
  unawaited(AdManager.instance.initialize(isNoAds: wallet.hasNoAds));
  unawaited(IapService.instance.initialize(wallet));

  runApp(FortuneMatchApp(wallet: wallet, profileRepo: profileRepo));
}

class FortuneMatchApp extends StatefulWidget {
  final HeartWalletRepository wallet;
  final UserProfileRepository profileRepo;

  const FortuneMatchApp({super.key, required this.wallet, required this.profileRepo});

  @override
  State<FortuneMatchApp> createState() => _FortuneMatchAppState();
}

class _FortuneMatchAppState extends State<FortuneMatchApp> with WidgetsBindingObserver {
  late SupportedRegion _currentRegion;
  bool _hasPassedColdStart = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Auto-detect country based on device locale
    _currentRegion = GeoDetector.detectRegion();
    // Show App Open ad smoothly after splash cross-fade if ready (non-VIP only)
    Future.delayed(const Duration(milliseconds: 1200), () {
      _hasPassedColdStart = true;
      if (mounted) {
        AdManager.instance.showAppOpenAdIfAvailable(isNoAds: widget.wallet.hasNoAds);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _hasPassedColdStart) {
      AdManager.instance.showAppOpenAdIfAvailable(isNoAds: widget.wallet.hasNoAds);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FortuneMatch: Zodiac & Tarot',
      debugShowCheckedModeBanner: false,
      theme: SpaceNavyTheme.darkTheme,
      home: FortuneSplashScreen(
        child: FortuneMatchMainScaffold(
          wallet: widget.wallet,
          profileRepo: widget.profileRepo,
          currentRegion: _currentRegion,
          onRegionChanged: (newRegion) {
            setState(() => _currentRegion = newRegion);
          },
        ),
      ),
    );
  }
}

class FortuneMatchMainScaffold extends StatefulWidget {
  final HeartWalletRepository wallet;
  final UserProfileRepository profileRepo;
  final SupportedRegion currentRegion;
  final ValueChanged<SupportedRegion> onRegionChanged;

  const FortuneMatchMainScaffold({
    super.key,
    required this.wallet,
    required this.profileRepo,
    required this.currentRegion,
    required this.onRegionChanged,
  });

  @override
  State<FortuneMatchMainScaffold> createState() => _FortuneMatchMainScaffoldState();
}

class _FortuneMatchMainScaffoldState extends State<FortuneMatchMainScaffold> {
  int _currentIndex = 0;
  StreamSubscription<String>? _iapSubscription;

  @override
  void initState() {
    super.initState();
    _iapSubscription = IapService.instance.onProductDelivered.listen((productId) {
      if (!mounted) return;
      String? message;
      switch (productId) {
        case IapProductCatalog.heartPack10:
          message = AppI18n.tr('hearts_charged_snack', widget.currentRegion).replaceAll('{count}', '10');
          break;
        case IapProductCatalog.heartPack30:
          message = AppI18n.tr('hearts_charged_snack', widget.currentRegion).replaceAll('{count}', '30');
          break;
        case IapProductCatalog.noAdsLifetime:
        case IapProductCatalog.lifetimeVipMaster:
          message = AppI18n.tr('vip_activated_snack', widget.currentRegion);
          break;
      }
      if (message != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      }
    });
  }

  @override
  void dispose() {
    _iapSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      FortuneHubScreen(
        currentRegion: widget.currentRegion,
        onRegionChanged: widget.onRegionChanged,
        wallet: widget.wallet,
        profileRepo: widget.profileRepo,
      ),
      MatchHubScreen(
        currentRegion: widget.currentRegion,
        wallet: widget.wallet,
        profileRepo: widget.profileRepo,
      ),
      ShopScreen(
        wallet: widget.wallet,
        currentRegion: widget.currentRegion,
      ),
      VaultScreen(
        wallet: widget.wallet,
        profileRepo: widget.profileRepo,
        currentRegion: widget.currentRegion,
        onOpenShopTab: () => setState(() => _currentIndex = 2),
      ),
      SettingsScreen(
        currentRegion: widget.currentRegion,
        onRegionChanged: widget.onRegionChanged,
      ),
    ];

    return AuraBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          titleSpacing: 16,
          title: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '✦ FortuneMatch',
                  style: TextStyle(
                    color: SpaceNavyTheme.goldChampagne,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    widget.currentRegion.countryCode,
                    style: const TextStyle(color: Color(0xFF00E5FF), fontSize: 9, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: GestureDetector(
                onTap: () {
                  setState(() => _currentIndex = 2); // Switch to Shop tab directly
                },
              child: StreamBuilder<int>(
                stream: widget.wallet.heartStream,
                initialData: widget.wallet.hearts,
                builder: (context, snapshot) {
                  final heartCount = snapshot.data ?? widget.wallet.hearts;
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF141B33),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: SpaceNavyTheme.goldBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.favorite, color: Colors.pinkAccent, size: 15),
                        const SizedBox(width: 5),
                        Text(
                          widget.wallet.hasVipPass ? 'VIP' : '$heartCount',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.add_circle, color: SpaceNavyTheme.goldChampagne, size: 13),
                      ],
                    ),
                  );
                },
              ),
              ),
            ),
          ],
        ),


        body: IndexedStack(
          index: _currentIndex,
          children: screens,
        ),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_currentIndex != 2)
              AdBannerWidget(
                wallet: widget.wallet,
                currentRegion: widget.currentRegion,
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              ),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF070A12).withValues(alpha: 0.95),
                border: const Border(
                  top: BorderSide(color: SpaceNavyTheme.goldBorder, width: 1.0),
                ),
              ),
              child: NavigationBar(
                backgroundColor: Colors.transparent,
                selectedIndex: _currentIndex,
                indicatorColor: SpaceNavyTheme.goldChampagne.withValues(alpha: 0.2),
                onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
                destinations: [
                  NavigationDestination(
                    icon: const Icon(Icons.auto_awesome_outlined, color: Colors.white60),
                    selectedIcon: const Icon(Icons.auto_awesome, color: SpaceNavyTheme.goldChampagne),
                    label: AppI18n.tr('nav_fortune', widget.currentRegion),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.favorite_border, color: Colors.white60),
                    selectedIcon: const Icon(Icons.favorite, color: Colors.pinkAccent),
                    label: AppI18n.tr('nav_match', widget.currentRegion),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.shopping_bag_outlined, color: Colors.white60),
                    selectedIcon: const Icon(Icons.shopping_bag, color: SpaceNavyTheme.goldChampagne),
                    label: AppI18n.tr('nav_shop', widget.currentRegion),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.folder_shared_outlined, color: Colors.white60),
                    selectedIcon: const Icon(Icons.folder_shared, color: Color(0xFF00E5FF)),
                    label: AppI18n.tr('nav_vault', widget.currentRegion),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.settings_outlined, color: Colors.white60),
                    selectedIcon: const Icon(Icons.settings, color: Colors.white),
                    label: AppI18n.tr('nav_settings', widget.currentRegion),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
