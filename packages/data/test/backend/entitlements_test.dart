import 'package:data/data.dart';
import 'package:test/test.dart';

void main() {
  test('parses a plan reply and ignores junk', () {
    final e = Entitlements.tryParse({
      'plan_key': 'basic',
      'plan_name': 'Basic',
      'status': 'active',
      'max_devices': 2,
      'max_profiles': '1',
      'max_panels': 2,
      'features': {'sports': false, 'downloads': true, 'nope': 'x'},
      'granted': true,
      'ends_at': '2027-01-01T00:00:00Z',
    })!;
    expect(e.planName, 'Basic');
    expect(e.maxDevices, 2);
    expect(e.maxProfiles, 1);
    expect(e.allows('sports'), isFalse);
    expect(e.allows('downloads'), isTrue);
    expect(e.allows('movies'), isTrue);
    expect(e.granted, isTrue);
    expect(Entitlements.tryParse({'plan_key': 'x'}), isNull);
    expect(Entitlements.unrestricted.allows('sports'), isTrue);
  });
}
