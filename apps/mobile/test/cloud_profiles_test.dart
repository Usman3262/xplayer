import 'package:flutter_test/flutter_test.dart';
import 'package:player_mobile/core/cloud_profiles.dart';

void main() {
  test('profiles_list row → ViewingProfile (and back for the offline cache)', () {
    final p = CloudProfiles.fromJson({
      'id': 'a1',
      'name': 'Sam Tester',
      'avatar': 'app:avatar/fox',
      'main': true,
      'kids': false,
      'locked': true,
    });
    expect(p.id, 'a1');
    expect(p.initials, 'ST');
    expect(p.avatar, 'app:avatar/fox');
    expect(p.isMain, isTrue);
    expect(p.hasPin, isTrue);
    expect(p.isKids, isFalse);

    final again = CloudProfiles.fromJson(CloudProfiles.toJson(p));
    expect([again.id, again.name, again.avatar, again.isMain, again.hasPin], [p.id, p.name, p.avatar, true, true]);
  });

  test('initials', () {
    expect(CloudProfiles.initialsFor('kids'), 'K');
    expect(CloudProfiles.initialsFor('  '), 'P');
    expect(CloudProfiles.initialsFor('ana maria lopez'), 'AL');
  });
}
