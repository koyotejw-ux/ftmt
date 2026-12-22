import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';

class HeartWalletRepository {
  static const String _keyHearts = 'fm_heart_balance';
  static const String _keyLastFreeClaim = 'fm_last_free_claim_date';
  static const String _keyVipMasterPass = 'fm_vip_master_pass';
  static const String _keyVipPlanId = 'fm_vip_plan_id';
  static const String _keyNoAdsLifetime = 'fm_no_ads_lifetime';
  static const String _keyRewardedAdDate = 'fm_rewarded_ad_date';
  static const String _keyRewardedAdCount = 'fm_rewarded_ad_count';

  /// Initial free hearts: 2 (exactly 1 free deep reading "Aha! moment", then 0)
  static const int initialHearts = 2;

  /// Cost for 1 deep fortune or compatibility reading
  static const int readingCost = 2;

  /// Cost to unmask a blurred Secret VIP Key / Golden Harmony Key
  static const int secretUnlockCost = 3;

  /// Hearts granted per rewarded ad watch (slow-grind: 2 ads = 1 deep reading)
  static const int rewardedAdHearts = 1;

  /// Maximum free rewarded-ad heart charges per day
  static const int dailyRewardedAdLimit = 4;

  /// Maximum saved partner profiles in Vault for free users (VIP = unlimited)
  static const int freeVaultLimit = 1;

  final SharedPreferences _prefs;
  final _heartStreamController = StreamController<int>.broadcast();

  HeartWalletRepository(this._prefs);

  static Future<HeartWalletRepository> create() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey(_keyHearts)) {
      await prefs.setInt(_keyHearts, initialHearts);
    }
    return HeartWalletRepository(prefs);
  }

  String get _todayKey => DateTime.now().toIso8601String().substring(0, 10);

  int get hearts => _prefs.getInt(_keyHearts) ?? initialHearts;
  bool get hasVipPass => _prefs.getBool(_keyVipMasterPass) ?? false;
  String? get activeVipPlanId => _prefs.getString(_keyVipPlanId);
  bool get hasNoAds => hasVipPass || (_prefs.getBool(_keyNoAdsLifetime) ?? false);

  Stream<int> get heartStream => _heartStreamController.stream;

  /// Whether user can afford [cost] hearts (always true for VIP subscribers)
  bool canAfford(int cost) => hasVipPass || hearts >= cost;

  /// Remaining free rewarded-ad charges today
  int get rewardedAdRemainingToday {
    final savedDate = _prefs.getString(_keyRewardedAdDate);
    if (savedDate != _todayKey) return dailyRewardedAdLimit;
    final used = _prefs.getInt(_keyRewardedAdCount) ?? 0;
    return (dailyRewardedAdLimit - used).clamp(0, dailyRewardedAdLimit);
  }

  bool get canWatchRewardedAdToday => rewardedAdRemainingToday > 0;

  /// Record one rewarded-ad heart charge today
  Future<void> recordRewardedAdWatch() async {
    final savedDate = _prefs.getString(_keyRewardedAdDate);
    final currentUsed = savedDate == _todayKey ? (_prefs.getInt(_keyRewardedAdCount) ?? 0) : 0;
    await _prefs.setString(_keyRewardedAdDate, _todayKey);
    await _prefs.setInt(_keyRewardedAdCount, currentUsed + 1);
    _heartStreamController.add(hearts);
  }

  /// Check if user has free daily check-in left today
  bool canClaimDailyFree() {
    final lastClaim = _prefs.getString(_keyLastFreeClaim);
    return lastClaim != _todayKey;
  }

  /// Mark daily check-in as claimed
  Future<void> consumeDailyFree() async {
    await _prefs.setString(_keyLastFreeClaim, _todayKey);
  }

  /// Spend [cost] hearts (default: readingCost = 2). Free if VIP subscriber.
  Future<bool> consumeHeart({int cost = readingCost}) async {
    if (hasVipPass) return true;

    final current = hearts;
    if (current >= cost) {
      final updated = current - cost;
      await _prefs.setInt(_keyHearts, updated);
      _heartStreamController.add(updated);
      return true;
    }
    return false;
  }

  /// Add hearts from rewards (+1 heart for Rewarded Ad / daily check-in) or IAP pack (+10, +30)
  Future<void> addHearts(int amount) async {
    final updated = hearts + amount;
    await _prefs.setInt(_keyHearts, updated);
    _heartStreamController.add(updated);
  }

  /// Activate VIP Subscription (Monthly or Yearly: Unlimited hearts, all ads removed, unlimited vault & secret keys)
  Future<void> activateVipSubscription(String planId) async {
    await _prefs.setBool(_keyVipMasterPass, true);
    await _prefs.setBool(_keyNoAdsLifetime, true);
    await _prefs.setString(_keyVipPlanId, planId);
    _heartStreamController.add(999);
  }
}
