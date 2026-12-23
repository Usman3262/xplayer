import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:data/data.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'account.dart';
import 'backend.dart';
import 'entitlements.dart';
import 'remote_config.dart';

/// 9.3 Own promos. Cached on device; frequency cap counted locally (no per-show writes).
class AdsService {
  AdsService._();

  static const _cacheKey = 'xp.ads.cache';
  static const _dayKey = 'xp.ads.day';
  static const _countsKey = 'xp.ads.counts';

  static final ValueNotifier<List<PromoAd>> current = ValueNotifier(const []);
  static Map<String, int> _shownToday = {};
  static final Set<String> _sessionShown = {};

  static Future<void> init() async {
    AccountService.user.addListener(() => unawaited(refresh()));
    RemoteConfigService.listenable.addListener(_touch);
    EntitlementsService.current.addListener(_touch);
    await _loadCaps();
    await _loadCache();
    unawaited(refresh());
  }

  static List<PromoAd> visible(AdPlacement placement) {
    if (!RemoteConfigService.current.isEnabled('ads')) return const [];
    if (!EntitlementsService.current.value.allows('ads')) return const [];
    return adsFor(adsWithinCap(current.value, _shownToday), placement);
  }

  static Future<void> refresh() async {
    final client = Backend.client;
    if (client == null) return;
    try {
      final raw = await client.rpc('get_ads', params: {
        'p_platform': _platform,
        'p_country': PlatformDispatcher.instance.locale.countryCode,
      }).timeout(const Duration(seconds: 12));
      final ads = parseAds(raw);
      current.value = ads;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(raw is List ? raw : const []));
      Diag.event('ADS', '${ads.length} promo(s)');
    } catch (e) {
      Diag.event('ADS', 'refresh failed: ${e.runtimeType}');
    }
  }

  /// Count one show per ad per home visit, then persist the daily total.
  static Future<void> noteShown(Iterable<PromoAd> ads) async {
    var changed = false;
    for (final a in ads) {
      if (!_sessionShown.add(a.id)) continue;
      _shownToday[a.id] = (_shownToday[a.id] ?? 0) + 1;
      changed = true;
    }
    if (!changed) return;
    current.value = List<PromoAd>.of(current.value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_dayKey, _today());
    await prefs.setString(_countsKey, jsonEncode(_shownToday));
  }

  static Future<void> _loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return;
      current.value = parseAds(jsonDecode(raw));
    } catch (_) {}
  }

  static Future<void> _loadCaps() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString(_dayKey) != _today()) {
        _shownToday = {};
        return;
      }
      final raw = prefs.getString(_countsKey);
      if (raw == null) return;
      final map = jsonDecode(raw);
      if (map is! Map) return;
      _shownToday = {
        for (final e in map.entries)
          if (e.value is num) '${e.key}': (e.value as num).toInt(),
      };
    } catch (_) {
      _shownToday = {};
    }
  }

  static void _touch() {
    current.value = List<PromoAd>.of(current.value);
  }

  static String _today() {
    final n = DateTime.now();
    return '${n.year.toString().padLeft(4, '0')}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  static String get _platform {
    if (kIsWeb) return 'android';
    return Platform.isIOS ? 'ios' : 'android';
  }
}

final adsProvider = Provider<List<PromoAd>>((ref) {
  final l = AdsService.current;
  void listener() => ref.invalidateSelf();
  l.addListener(listener);
  ref.onDispose(() => l.removeListener(listener));
  ref.watch(featureEnabledProvider('ads'));
  return l.value;
});

final homeBannerAdsProvider = Provider<List<PromoAd>>((ref) {
  ref.watch(adsProvider);
  return AdsService.visible(AdPlacement.homeBanner);
});

final homeRailAdsProvider = Provider<List<PromoAd>>((ref) {
  ref.watch(adsProvider);
  return AdsService.visible(AdPlacement.homeRail);
});
