import 'dart:async';
import 'dart:io' show Platform;

import 'package:data/data.dart' show Diag, PushMessage;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'account.dart';
import 'backend.dart';
import 'push_notifications.dart';
import 'remote_config.dart';
import 'remote_logs.dart';

/// 8.8 Push through Firebase Cloud Messaging. Guests get pushes too.
///
/// * Firebase is set up from the env file (FIREBASE_* app ids, public values), so
///   no google-services.json is needed and a build without them simply has no push.
/// * The token is registered with Supabase (`push_register`): on start (≤1/day),
///   when Firebase rotates it, and on sign-in / sign-out (links / unlinks the account).
/// * Admin switch `push.enabled` off → the token is dropped here and on the server.
/// * Shown by the system in the background; in the foreground through the app's own
///   tray notification. A tap opens the page the admin chose (`route`) or a link.
/// Never logs the token.
///
/// Uses the classic FCM registration token (getToken / onTokenRefresh): it is what
/// the HTTP v1 send API (Edge Function `push-send`) targets. firebase_messaging 17
/// marks it deprecated in favour of installation ids; switch when the sender does.
// ignore_for_file: deprecated_member_use
class FcmPush {
  FcmPush._();

  static bool _started = false;
  static String? _token;
  static const _lastKey = 'xp.push.registered'; // "<token hash>|<user id>|<yyyy-mm-dd>"

  static bool get _enabled => RemoteConfigService.current.boolSetting('push.enabled', true);

  @visibleForTesting
  static FirebaseOptions? optionsFor({required bool ios, required String Function(String) env}) {
    final project = env('FIREBASE_PROJECT_ID'), sender = env('FIREBASE_SENDER_ID');
    final appId = env(ios ? 'FIREBASE_IOS_APP_ID' : 'FIREBASE_ANDROID_APP_ID');
    final apiKey = env(ios ? 'FIREBASE_IOS_API_KEY' : 'FIREBASE_ANDROID_API_KEY');
    if ([project, sender, appId, apiKey].any((v) => v.isEmpty)) return null;
    final bundle = env('FIREBASE_IOS_BUNDLE_ID');
    return FirebaseOptions(
      apiKey: apiKey,
      appId: appId,
      messagingSenderId: sender,
      projectId: project,
      iosBundleId: ios && bundle.isNotEmpty ? bundle : null,
    );
  }

  /// After the first frame (PushNotifications.start has the router). Never throws.
  static Future<void> init() async {
    if (_started || kIsWeb || Backend.client == null) return;
    final options = optionsFor(ios: Platform.isIOS, env: Backend.env);
    if (options == null) {
      Diag.event('PUSH', 'Firebase not configured in this build (FIREBASE_* in env/app.json): no push');
      return;
    }
    _started = true;
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: options);
      final fm = FirebaseMessaging.instance;
      FirebaseMessaging.onMessage.listen((m) {
        final n = m.notification;
        if (n == null) return;
        unawaited(PushNotifications.show(
          PushMessage(id: m.messageId, title: n.title ?? '', body: n.body ?? '', data: m.data),
        ));
      });
      FirebaseMessaging.onMessageOpenedApp.listen((m) => unawaited(PushNotifications.openFromPush(m.data)));
      fm.onTokenRefresh.listen((t) {
        _token = t;
        unawaited(_register(force: true));
      });
      AccountService.user.addListener(() => unawaited(_register(force: true)));
      RemoteConfigService.listenable.addListener(() => unawaited(_register()));

      final opened = await fm.getInitialMessage();
      if (opened != null) unawaited(PushNotifications.openFromPush(opened.data));
      if (Platform.isIOS) await fm.requestPermission();
      await _register();
    } catch (e) {
      Diag.event('PUSH', 'Firebase start failed: ${e.runtimeType}');
    }
  }

  static Future<void> _register({bool force = false}) async {
    final client = Backend.client;
    final device = RemoteLogs.deviceId;
    if (client == null || device == null || !_started) return;
    final prefs = await SharedPreferences.getInstance();
    try {
      if (!_enabled) {
        if (prefs.getString(_lastKey) == null) return;
        await client.rpc('push_unregister', params: {'p_device': device});
        await FirebaseMessaging.instance.deleteToken();
        _token = null;
        await prefs.remove(_lastKey);
        Diag.event('PUSH', 'switched off by admin: token removed');
        return;
      }
      _token ??= await FirebaseMessaging.instance.getToken();
      final token = _token;
      if (token == null) return;
      final uid = AccountService.user.value?.id ?? '';
      final day = DateTime.now().toUtc().toIso8601String().substring(0, 10);
      final mark = '${token.hashCode}|$uid|$day';
      if (!force && prefs.getString(_lastKey) == mark) return;
      final locale = PlatformDispatcher.instance.locale;
      await client.rpc('push_register', params: {
        'p_device': device,
        'p_token': token,
        'p_platform': Platform.isIOS ? 'ios' : 'android',
        'p_locale': locale.languageCode,
        'p_country': ?locale.countryCode,
        'p_app': RemoteLogs.appVersion,
      }).timeout(const Duration(seconds: 12));
      await prefs.setString(_lastKey, mark);
      Diag.event('PUSH', 'registered (${uid.isEmpty ? 'guest' : 'account'})');
    } catch (e) {
      // Offline / APNs not ready yet: next start or token refresh tries again.
      Diag.event('PUSH', 'register failed: ${e.runtimeType}');
    }
  }
}
