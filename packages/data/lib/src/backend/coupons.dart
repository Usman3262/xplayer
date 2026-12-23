// Coupon / referral helpers (9.4). The server is the authority; this only
// normalizes what the user typed and reads the referral payload.

import 'json_util.dart';
import '../remote/json_read.dart';

/// Strip spaces and dashes, then uppercase. Empty if nothing usable remains.
String normalizeCouponCode(String raw) =>
    raw.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase();

bool isCouponCodeShape(String raw) {
  final code = normalizeCouponCode(raw);
  return code.length >= 4 && code.length <= 32;
}

class ReferralCode {
  const ReferralCode({
    required this.code,
    this.planName = '',
    this.durationDays,
    this.rewardDays = 0,
    this.redeemedCount = 0,
    this.maxRedemptions,
    this.isActive = true,
  });

  final String code;
  final String planName;
  final int? durationDays;
  final int rewardDays;
  final int redeemedCount;
  final int? maxRedemptions;
  final bool isActive;

  /// Null when referrals are off or the payload is junk.
  static ReferralCode? tryParse(Object? json) {
    final j = jsonMap(json);
    if (jsonBool(j['enabled']) != true) return null;
    final code = jsonStr(j['code']);
    if (code == null || !isCouponCodeShape(code)) return null;
    return ReferralCode(
      code: normalizeCouponCode(code),
      planName: jsonStr(j['plan_name']) ?? '',
      durationDays: jsonInt(j['duration_days']),
      rewardDays: jsonInt(j['reward_days']) ?? 0,
      redeemedCount: jsonInt(j['redeemed_count']) ?? 0,
      maxRedemptions: jsonInt(j['max_redemptions']),
      isActive: jsonBool(j['is_active']) ?? true,
    );
  }
}
