import 'package:flutter_test/flutter_test.dart';
import 'package:player_mobile/core/live_updates.dart';

void main() {
  test('broadcast kind from either payload shape', () {
    expect(LiveUpdates.kindOf({'event': 'changed', 'payload': {'kind': 'library', 'id': 'x'}}), 'library');
    expect(LiveUpdates.kindOf({'kind': 'devices'}), 'devices');
    expect(LiveUpdates.kindOf({'payload': 'junk'}), isNull);
    expect(LiveUpdates.kindOf({}), isNull);
  });

  test('profiles message bumps the notifier; unknown kinds are ignored', () {
    final before = LiveUpdates.profilesChanged.value;
    LiveUpdates.onUserMessage({'payload': {'kind': 'profiles'}});
    LiveUpdates.onUserMessage({'payload': {'kind': 'something-new'}});
    expect(LiveUpdates.profilesChanged.value, before + 1);
  });
}
