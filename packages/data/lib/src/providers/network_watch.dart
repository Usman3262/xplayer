import 'dart:async';
import 'dart:io' show InternetAddress;

import 'package:flutter/foundation.dart';

import '../diag/diag.dart';
import 'provider_models.dart';

/// The phone lost its connection (not the panel refusing us): seen as
/// "Failed host lookup" in the device log of 4 Dec, after which the sync
/// gave up and the user had to reopen the app.
///
/// When a request fails that way, [online] turns false and the watch checks
/// every few seconds (DNS lookup of the panel's host only — nothing is sent
/// to the panel, so no rate-limit cost). When the name resolves again,
/// [online] turns true and listeners (catalog sync, screens, player) carry on
/// in the same screen.
class NetworkWatch {
  NetworkWatch._();

  static final ValueNotifier<bool> online = ValueNotifier(true);

  /// Replaced in tests.
  static Future<bool> Function(String host) lookup = _lookup;
  static Duration firstCheck = const Duration(seconds: 3);
  static Duration maxCheck = const Duration(seconds: 20);

  static Timer? _timer;
  static String _host = 'example.com';
  static DateTime? _since;

  /// Failures that mean "this phone has no working connection".
  static bool isOfflineFailure(ProviderFailure f) {
    if (f.kind != ProviderFailureKind.network) return false;
    final d = f.detail.toLowerCase();
    return d.contains('failed host lookup') ||
        d.contains('no address associated') ||
        d.contains('network is unreachable') ||
        d.contains('software caused connection abort');
  }

  /// Called by [ProviderHttp] for every network failure.
  static void report(String host, ProviderFailure f) {
    if (!isOfflineFailure(f) || !online.value) return;
    _host = host;
    _since = DateTime.now();
    online.value = false;
    Diag.event('NET', 'phone offline (${f.detail}) → checking every few seconds; loading continues when it is back');
    _schedule(firstCheck);
  }

  /// Something failed outside [ProviderHttp] (the player reading a stream):
  /// look [host] up once; if it doesn't resolve the phone is offline and is
  /// watched as above.
  static Future<void> suspect(String host) async {
    if (!online.value || host.isEmpty) return;
    bool ok;
    try {
      ok = await lookup(host);
    } catch (_) {
      ok = false;
    }
    if (ok || !online.value) return;
    _host = host;
    _since = DateTime.now();
    online.value = false;
    Diag.event('NET', 'phone offline (stream server not reachable) → checking every few seconds; continues when it is back');
    _schedule(firstCheck);
  }

  /// App back in the foreground: check at once instead of waiting.
  static void checkNow() {
    if (!online.value) _schedule(Duration.zero);
  }

  static void _schedule(Duration wait) {
    _timer?.cancel();
    _timer = Timer(wait, () async {
      bool ok;
      try {
        ok = await lookup(_host);
      } catch (_) {
        ok = false;
      }
      if (online.value) return;
      if (ok) {
        final s = _since == null ? 0 : DateTime.now().difference(_since!).inSeconds;
        Diag.event('NET', 'back online after ${s}s → continuing');
        online.value = true;
        return;
      }
      final next = wait < firstCheck ? firstCheck : wait * 2;
      _schedule(next > maxCheck ? maxCheck : next);
    });
  }

  @visibleForTesting
  static void reset() {
    _timer?.cancel();
    _timer = null;
    _since = null;
    online.value = true;
    lookup = _lookup;
    firstCheck = const Duration(seconds: 3);
    maxCheck = const Duration(seconds: 20);
  }

  static Future<bool> _lookup(String host) async {
    try {
      final r = await InternetAddress.lookup(host).timeout(const Duration(seconds: 5));
      return r.isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}
