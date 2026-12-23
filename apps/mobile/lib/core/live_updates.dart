import 'dart:async';
import 'dart:math';

import 'package:data/data.dart' show Diag;
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'account.dart';
import 'backend.dart';
import 'ads.dart';
import 'device_checkin.dart';
import 'entitlements.dart';
import 'library_cloud.dart';
import 'remote_config.dart';

/// 8.7 Live app: the database announces changes over Supabase Realtime broadcast
/// (migration `20261204000008_app_live`); this runs the normal cheap refresh.
///
/// * `app-config` (public): a config publish / feature override → config refresh
///   after a random 0–4 s (so thousands of apps don't hit the server at once).
/// * `user:<uid>` (private, signed-in only): library / profiles / devices changed
///   on another device or by an admin → library sync, profile reload, device
///   check-in (a signed-out device signs out within seconds).
///
/// Messages carry no data. Admin switch: `app.live_updates` (off → only the
/// periodic checks: `config.refresh_interval_s`, resume, 6 h device check-in).
/// Closed while the app is in the background; reopened on resume.
class LiveUpdates {
  LiveUpdates._();

  static RealtimeChannel? _config;
  static RealtimeChannel? _user;
  static String? _userId;
  static bool _paused = false;
  static Timer? _configLater;
  static final _rand = Random();

  /// Bumped on a 'profiles' / 'devices' message; the session controller listens.
  static final ValueNotifier<int> profilesChanged = ValueNotifier(0);
  static final ValueNotifier<int> devicesChanged = ValueNotifier(0);

  static bool get _enabled => RemoteConfigService.current.boolSetting('app.live_updates', true);

  static void init() {
    if (Backend.client == null) return;
    AccountService.user.addListener(_sync);
    RemoteConfigService.listenable.addListener(_sync);
    _sync();
  }

  static void pause() {
    _paused = true;
    _sync();
  }

  static void resume() {
    _paused = false;
    _sync();
  }

  /// Opens / closes the two channels to match: backend, admin switch, foreground, account.
  static void _sync() {
    final client = Backend.client;
    if (client == null) return;
    final on = _enabled && !_paused;

    if (on && _config == null) {
      _config = client
          .channel('app-config')
          .onBroadcast(event: 'changed', callback: (_) => _onConfig())
          .subscribe();
    } else if (!on && _config != null) {
      unawaited(client.removeChannel(_config!));
      _config = null;
    }

    final uid = on ? AccountService.user.value?.id : null;
    if (uid != _userId) {
      if (_user != null) unawaited(client.removeChannel(_user!));
      _user = null;
      _userId = uid;
      if (uid != null) {
        _user = client
            .channel('user:$uid', opts: const RealtimeChannelConfig(private: true))
            .onBroadcast(event: 'changed', callback: (p) => onUserMessage(p))
            .subscribe((status, error) {
          if (status == RealtimeSubscribeStatus.channelError) {
            Diag.event('LIVE', 'account channel refused: ${error.runtimeType}');
          }
        });
      }
    }
  }

  static void _onConfig() {
    _configLater?.cancel();
    _configLater = Timer(Duration(milliseconds: _rand.nextInt(4000)), () {
      Diag.event('LIVE', 'config changed → refresh');
      unawaited(RemoteConfigService.refresh());
      unawaited(AdsService.refresh());
    });
  }

  /// Broadcast payload `{event, payload: {kind}}` (or just `{kind}`).
  @visibleForTesting
  static String? kindOf(Map<String, dynamic> message) {
    final inner = message['payload'];
    final kind = inner is Map ? inner['kind'] : message['kind'];
    return kind is String ? kind : null;
  }

  @visibleForTesting
  static void onUserMessage(Map<String, dynamic> message) {
    switch (kindOf(message)) {
      case 'library':
        LibraryCloud.syncSoon(const Duration(seconds: 1));
      case 'profiles':
        profilesChanged.value++;
      case 'devices':
        devicesChanged.value++;
        unawaited(DeviceCheckin.run(force: true));
      case 'entitlements':
        unawaited(EntitlementsService.refresh());
    }
  }
}
