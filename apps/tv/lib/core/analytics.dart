import 'dart:async';
import 'dart:math';

import 'package:data/data.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'backend.dart';
import 'remote_config.dart';

/// 10.1 TV analytics. Same batched events as the phone. TV screens stay as they are.
class Analytics {
  Analytics._();

  static const _maxBuffer = 80;
  static const _batch = 40;
  static const _every = Duration(seconds: 20);

  static final _buffer = <Map<String, Object?>>[];
  static Timer? _timer;
  static bool _sending = false;
  static bool _opened = false;
  static String? _deviceId;
  static String _version = '';

  static Future<void> start({required String appVersion}) async {
    _version = appVersion;
    try {
      final prefs = await SharedPreferences.getInstance();
      _deviceId = prefs.getString('xp.diag.device_id');
      if (_deviceId == null || !RegExp(r'^[a-z0-9]{8,64}$').hasMatch(_deviceId!)) {
        _deviceId = _randomId(16);
        await prefs.setString('xp.diag.device_id', _deviceId!);
      }
    } catch (_) {
      _deviceId = _randomId(16);
    }
    _timer ??= Timer.periodic(_every, (_) => flush());
    appOpen();
  }

  static bool get _enabled => RemoteConfigService.current.isEnabled('analytics');

  static void appOpen() {
    if (_opened) return;
    _opened = true;
    _add(analyticsEvent(event: 'app_open'));
  }

  static void play({required String kind, String? title, String? itemId}) {
    _add(analyticsEvent(event: 'play', kind: kind, title: title, itemId: itemId));
    unawaited(flush());
  }

  static void error(String kind, {String? playKind}) {
    _add(analyticsEvent(event: 'error', kind: playKind, error: kind));
  }

  static void _add(Map<String, Object?>? event) {
    if (event == null || !_enabled) return;
    _buffer.add(event);
    if (_buffer.length > _maxBuffer) _buffer.removeRange(0, _buffer.length - _maxBuffer);
  }

  static Future<void> flush() async {
    final client = Backend.client;
    if (_sending || client == null || _deviceId == null || _buffer.isEmpty) return;
    if (!_enabled) {
      _buffer.clear();
      return;
    }
    _sending = true;
    try {
      while (_buffer.isNotEmpty) {
        final part = _buffer.take(_batch).toList();
        await client.rpc('record_analytics_events', params: {
          'p_device': _deviceId,
          'p_platform': 'android_tv',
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

  static String _randomId(int n) {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final r = Random.secure();
    return String.fromCharCodes(List.generate(n, (_) => chars.codeUnitAt(r.nextInt(chars.length))));
  }
}
