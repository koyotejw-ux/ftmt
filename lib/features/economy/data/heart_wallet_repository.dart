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

  /// Maximum free rewarded-ad heart charges per day (balances ad eCPM & subscription conversion)
  static const int dailyRewardedAdLimit = 3;

  /// Maximum saved partner profiles in Vault for free users (VIP = unlimited)
  static const int freeVaultLimit = 2;

  final SharedPreferences _prefs;
  final _heartStreamController = StreamController<int>.broadcast();

  HeartWalletRepository(this._prefs);

  static Future<HeartWalletRepository> create() async {
    final prefs = await SharedPreferences.getInstance();
    // Default initial hearts: 3
    if (!prefs.containsKey(_keyHearts)) {
      await prefs.setInt(_keyHearts, 3);
    }
    return HeartWalletRepository(prefs);
  }

  String get _todayKey => DateTime.now().toIso8601String().substring(0, 10);

  int get hearts => _prefs.getInt(_keyHearts) ?? 3;
  bool get hasVipPass => _prefs.getBool(_keyVipMasterPass) ?? false;
  String? get activeVipPlanId => _prefs.getString(_keyVipPlanId);
  bool get hasNoAds => hasVipPass || (_prefs.getBool(_keyNoAdsLifetime) ?? false);

  Stream<int> get heartStream => _heartStreamController.stream;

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

  /// Check if user has free daily reading left today
  bool canClaimDailyFree() {
    final lastClaim = _prefs.getString(_keyLastFreeClaim);
    return lastClaim != _todayKey;
  }

  /// Mark daily free reading as used
  Future<void> consumeDailyFree() async {
    await _prefs.setString(_keyLastFreeClaim, _todayKey);
  }

  /// Spend 1 heart for deep fortune/match report. Free if VIP subscriber.
  Future<bool> consumeHeart() async {
    if (hasVipPass) return true;

    final current = hearts;
    if (current > 0) {
      final updated = current - 1;
      await _prefs.setInt(_keyHearts, updated);
      _heartStreamController.add(updated);
      return true;
    }
    return false;
  }

  /// Add hearts from rewards (e.g. +2 hearts for Rewarded Ad) or IAP pack (+10, +30)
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
