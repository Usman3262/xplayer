import 'package:flutter_test/flutter_test.dart';
import 'package:player_mobile/core/fcm_push.dart';

void main() {
  final full = {
    'FIREBASE_PROJECT_ID': 'demo-project',
    'FIREBASE_SENDER_ID': '123',
    'FIREBASE_ANDROID_APP_ID': '1:123:android:abc',
    'FIREBASE_ANDROID_API_KEY': 'android-key',
    'FIREBASE_IOS_APP_ID': '1:123:ios:def',
    'FIREBASE_IOS_API_KEY': 'ios-key',
    'FIREBASE_IOS_BUNDLE_ID': 'com.example.app',
  };
  String env(String k) => full[k] ?? '';

  test('Firebase options per platform from env', () {
    final a = FcmPush.optionsFor(ios: false, env: env)!;
    expect([a.appId, a.apiKey, a.projectId, a.messagingSenderId, a.iosBundleId], ['1:123:android:abc', 'android-key', 'demo-project', '123', null]);
    final i = FcmPush.optionsFor(ios: true, env: env)!;
    expect([i.appId, i.apiKey, i.iosBundleId], ['1:123:ios:def', 'ios-key', 'com.example.app']);
  });

  test('missing values → no Firebase (build without push)', () {
    expect(FcmPush.optionsFor(ios: false, env: (_) => ''), isNull);
    expect(FcmPush.optionsFor(ios: true, env: (k) => k == 'FIREBASE_IOS_API_KEY' ? '' : env(k)), isNull);
  });
}
