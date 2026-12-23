import 'dart:async';
import 'dart:io' show Platform;

import 'package:data/data.dart';
import 'package:flutter/foundation.dart';

import 'backend.dart';
import 'panels.dart';
import 'remote_config.dart';
import 'remote_logs.dart';

/// 10.1 Usage analytics. Small events are buffered and sent in batches.
/// No credentials, panel logins or stream URLs. Admin flag `analytics`.
class Analytics {
  Analytics._();

  static const _maxBuffer = 80;
  static const _batch = 40;
  static const _every = Duration(seconds: 20);

  static final _buffer = <Map<String, Object?>>[];
  static Timer? _timer;
  static bool _sending = false;
  static bool _opened = false;
  static String _version = '';

  static Future<void> start({required String appVersion}) async {
    _version = appVersion;
    _timer ??= Timer.periodic(_every, (_) => flush());
    appOpen();
  }

  static bool get _enabled => RemoteConfigService.current.isEnabled('analytics');

  static String? get _panel => PanelsService.manager.primary?.kind.name;

  static void appOpen() {
    if (_opened) return;
    _opened = true;
    _add(analyticsEvent(event: 'app_open', panel: _panel));
  }

  static void play({
    required String kind,
    String? title,
    String? itemId,
  }) {
    _add(analyticsEvent(event: 'play', kind: kind, panel: _panel, title: title, itemId: itemId));
    unawaited(flush());
  }

  static void error(String kind, {String? playKind}) {
    _add(analyticsEvent(event: 'error', kind: playKind, panel: _panel, error: kind));
  }

  static void _add(Map<String, Object?>? event) {
    if (event == null || !_enabled) return;
    _buffer.add(event);
    if (_buffer.length > _maxBuffer) _buffer.removeRange(0, _buffer.length - _maxBuffer);
  }

  static Future<void> flush() async {
    final client = Backend.client;
    final device = RemoteLogs.deviceId;
    if (_sending || client == null || device == null || _buffer.isEmpty) return;
    if (!_enabled) {
      _buffer.clear();
      return;
    }
    _sending = true;
    try {
      while (_buffer.isNotEmpty) {
        final part = _buffer.take(_batch).toList();
        await client.rpc('record_analytics_events', params: {
          'p_device': device,
          'p_platform': kIsWeb ? 'web' : (Platform.isIOS ? 'ios' : 'android'),
          'p_version': _version,
          'p_events': part,
        }).timeout(const Duration(seconds: 10));
        _buffer.removeRange(0, part.length);
      }
    } catch (e) {
      if (kDebugMode) debugPrint('[ANALYTICS] upload failed, will retry: ${e.runtimeType}');
    } finally {
      _sending = false;
    }
  }
}

/// Cached `get_watch_stats` for Home / Top 10. Failures return an empty list
/// so the rail falls back to the panel's newest titles.
class WatchStatsService {
  WatchStatsService._();

  static final _cache = <String, (DateTime, List<WatchStatTitle>)>{};
  static const _ttl = Duration(minutes: 15);

  static Future<List<WatchStatTitle>> lookup(ContentKind kind, {required int limit}) async {
    final client = Backend.client;
    if (client == null || !RemoteConfigService.current.isEnabled('analytics')) return const [];
    final key = '${kind.name}:$limit';
    final hit = _cache[key];
    if (hit != null && DateTime.now().difference(hit.$1) < _ttl) return hit.$2;
    try {
      final raw = await client.rpc('get_watch_stats', params: {
        'p_kind': switch (kind) {
          ContentKind.movie => 'movie',
          ContentKind.series => 'series',
          ContentKind.live => 'live',
          _ => 'mixed',
        },
        'p_limit': limit.clamp(1, 50),
      }).timeout(const Duration(seconds: 8));
      final rows = parseWatchStats(raw);
      _cache[key] = (DateTime.now(), rows);
      return rows;
    } catch (_) {
      return hit?.$2 ?? const [];
    }
  }
}
