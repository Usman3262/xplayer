import 'package:data/data.dart';
import 'package:test/test.dart';

void main() {
  test('normalizes typed codes', () {
    expect(normalizeCouponCode(' ab-12 cd '), 'AB12CD');
    expect(isCouponCodeShape('ab-12'), isTrue);
    expect(isCouponCodeShape('ab'), isFalse);
    expect(isCouponCodeShape('x' * 33), isFalse);
  });

  test('parses a referral payload and drops junk', () {
    final ok = ReferralCode.tryParse({
      'enabled': true,
      'code': 'ab12cd34ef',
      'plan_name': 'Basic',
      'duration_days': 7,
      'reward_days': 3,
      'redeemed_count': 1,
    });
    expect(ok, isNotNull);
    expect(ok!.code, 'AB12CD34EF');
    expect(ok.planName, 'Basic');
    expect(ok.durationDays, 7);
    expect(ReferralCode.tryParse({'enabled': false, 'code': 'ABCD'}), isNull);
    expect(ReferralCode.tryParse({'enabled': true, 'code': 'x'}), isNull);
  });
}
