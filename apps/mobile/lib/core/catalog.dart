import 'dart:async';
import 'dart:io' show Platform;

import 'package:data/data.dart';
import 'package:design_system/design_system.dart' show AppCopy;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'backend.dart';
import 'panels.dart';
import 'remote_config.dart';

/// The on-device catalog of the user's panels (Phase 6): the store screens
/// read from, and the background sync that fills it.
///
/// Sync runs: after the start-up panel check, right after a panel is
/// connected, and when the app comes back to the foreground (fresh
/// categories are skipped, so this is cheap). It pauses when the app goes to
/// the background and continues where it stopped.
class CatalogService {
  CatalogService._();

  static CatalogStore? _store;
  static CatalogSyncer? _syncer;
  static MetadataResolver? _metadata;
  static final _lastPhase = <String, SyncPhase>{};
  static final _halfShown = <String>{};
  static final _firstShown = <String>{};
  static final _lastItems = <String, int>{};
  static Timer? _bumpTimer;

  /// Bumped when new catalog content / artwork is ready: screens reload.
  static final ValueNotifier<int> revision = ValueNotifier(0);

  /// Posters / plots from the global catalog via `metadata-tmdb` (null
  /// without a backend: the panel's own artwork is used).
  static MetadataResolver? get metadata {
    final client = Backend.client;
    if (client == null) return null;
    return _metadata ??= MetadataResolver(
      store: store,
      fetch: (body) async => (await client.functions.invoke('metadata-tmdb', body: body)).data,
    );
  }

  /// Several signals in a short time → one reload.
  static void bumpSoon() {
    _bumpTimer?.cancel();
    _bumpTimer = Timer(const Duration(seconds: 3), () => revision.value++);
  }
  static DateTime? _lastMetaBump;
  static Timer? _metaTimer;

  /// Posters / plots arrive in many small batches: screens refresh for them
  /// at most once every 30 s (each batch reloaded Home: every 5–10 s in the
  /// device log of 15 Nov).
  static void metadataArrived() {
    const gap = Duration(seconds: 30);
    final now = DateTime.now();
    final last = _lastMetaBump;
    if (last == null || now.difference(last) >= gap) {
      _lastMetaBump = now;
      bumpSoon();
      return;
    }
    if (_metaTimer?.isActive ?? false) return;
    _metaTimer = Timer(last.add(gap).difference(now), () {
      _lastMetaBump = DateTime.now();
      bumpSoon();
    });
  }

  static final _lastDone = <String, DateTime>{};

  /// Time left before the refresh button may download again (admin
  /// `cache.refresh_cooldown_min`, default 5): three taps re-downloaded
  /// 27,746 titles three times in 2 minutes (device log 17 Nov).
  static Duration? refreshCooldownLeft(String panelId) {
    final done = _lastDone[panelId];
    if (done == null) return null;
    final gap = Duration(minutes: RemoteConfigService.current.intSetting('cache.refresh_cooldown_min', 5).clamp(0, 120));
    final left = done.add(gap).difference(DateTime.now());
    return left.isNegative || left == Duration.zero ? null : left;
  }

  /// How long this panel must be left alone: the sync cool-down after a
  /// block, or the panel host's rate-limit pause. Null = may sync now.
  static Future<Duration?> waitLeft(String panelId) async {
    final cool = await syncer.cooldownLeft(panelId);
    Duration? pause;
    final creds = await PanelsService.manager.savedCredentials(panelId);
    final host = switch (creds) {
      XtreamCredentials x => x.baseUri?.host,
      StalkerCredentials st => st.portalUri?.host,
      M3uCredentials m => m.playlistUri?.host,
      null => null,
    };
    if (host != null) pause = ProviderHttp.pausedFor(host);
    if (cool == null) return pause;
    if (pause == null) return cool;
    return cool > pause ? cool : pause;
  }

  static Set<String> _knownPanels = {};
  static bool _paused = false;

  static CatalogStore get store => _store ??= CatalogStore.open();

  static CatalogSyncer get syncer {
    final s = _syncer ??= _newSyncer();
    s.policy = SyncPolicy.fromConfig(RemoteConfigService.current); // admin changes apply
    return s;
  }

  static final _lastPeriodic = <String, DateTime>{};
  static const _periodicReload = Duration(seconds: 30);

  static CatalogSyncer _newSyncer() {
    final s = CatalogSyncer(store: store, policy: SyncPolicy.fromConfig(RemoteConfigService.current));
    // Screens refresh only 3 times per sync: categories saved, half way, end.
    s.progress.addListener(() {
      final all = s.progress.value;
      for (final e in all.entries) {
        final p = e.value;
        final prev = _lastPhase[e.key];
        if (prev != p.phase) {
          _lastPhase[e.key] = p.phase;
          _halfShown.remove(e.key);
          _firstShown.remove(e.key);
          // Any end counts: a run "stopped" by the app going to the
          // background had often saved its lists already — screens stayed
          // empty until the app was restarted (user report, 4 Dec).
          if (p.phase != SyncPhase.categories) bumpSoon();
        }
        // Whole-list plans (a few big requests): reload after each one.
        final before = _lastItems[e.key] ?? 0;
        _lastItems[e.key] = p.items;
        if (p.phase == SyncPhase.items && p.total <= 10 && p.items > before) bumpSoon();
        // First list saved (e.g. all movies): Home fills now, not at 50 %.
        if (p.phase == SyncPhase.items && p.done >= 1 && _firstShown.add(e.key)) bumpSoon();
        if (p.phase == SyncPhase.items && p.total > 0 && p.done * 2 >= p.total && _halfShown.add(e.key)) {
          bumpSoon();
        }
        // Long runs (full download of a paged panel, ~10+ min): screens pick
        // up the new titles every 30 s while they keep arriving.
        if (p.phase == SyncPhase.items && p.items > before) {
          final last = _lastPeriodic[e.key];
          final now = DateTime.now();
          if (last == null) {
            _lastPeriodic[e.key] = now;
          } else if (now.difference(last) >= _periodicReload) {
            _lastPeriodic[e.key] = now;
            bumpSoon();
          }
        }
        if (!p.running) _lastPeriodic.remove(e.key);
      }
      // Posters / plots wait until no catalog sync is running.
      final running = all.values.any((p) => p.running);
      _metadata?.paused = running;
      _keepAwake(running);
    });
    return s;
  }

  /// Admin `cache.sync_in_background` (default on): a running sync carries
  /// on when the app is minimized (Android: foreground "data sync" service
  /// with a small notification). Off = old behaviour, stop on minimize.
  static bool get _backgroundAllowed => RemoteConfigService.current.boolSetting('cache.sync_in_background', true);

  /// Localized notification text (set by the app with the user's language).
  static AppCopy Function() copy = () => AppCopy.ofLanguage(null);

  static const _device = MethodChannel('app/device');
  static bool _serviceOn = false;

  static void _keepAwake(bool running) {
    if (kIsWeb || !Platform.isAndroid) return;
    final want = running && _backgroundAllowed;
    if (want == _serviceOn) return;
    _serviceOn = want;
    final c = copy();
    unawaited(_device
        .invokeMethod<bool>(want ? 'syncServiceStart' : 'syncServiceStop', {
          if (want) 'title': c.syncNotificationTitle,
          if (want) 'text': c.syncNotificationText,
        })
        .catchError((Object _) => false));
  }

  /// Test hooks (in-memory database).
  @visibleForTesting
  static void useStore(CatalogStore s) {
    _store = s;
    _syncer = null;
    _metadata = null;
  }

  /// A removed panel's catalog goes with it (any running sync stops first).
  static Future<void> clearPanel(String panelId) async {
    _syncer?.cancel(panelId, reason: 'panel removed');
    await store.clearPanel(panelId);
  }

  /// Watches the panel list: a newly connected panel is synced at once.
  static void init() {
    // Connection back (phone was offline): continue loading in the same
    // screen — no need to reopen the app (user report 4 Dec).
    NetworkWatch.online.addListener(() {
      if (!NetworkWatch.online.value) return;
      bumpSoon();
      if (!_paused) unawaited(syncAll());
    });
    final conns = PanelsService.manager.connections;
    _knownPanels = {for (final c in conns.value) c.id};
    conns.addListener(() {
      final now = {for (final c in conns.value) c.id};
      final added = now.difference(_knownPanels);
      _knownPanels = now;
      for (final id in added) {
        syncPanel(id);
      }
    });
  }

  /// Syncs every switched-on, working panel, main panel first, one after
  /// another (panels each get their own polite request budget).
  static Future<void> syncAll({bool force = false}) async {
    if (_paused) return;
    final panels = PanelsService.manager.connections.value
        .where((c) => c.enabled && c.status.isUsable)
        .toList()
      ..sort((a, b) => a.isPrimary == b.isPrimary ? 0 : (a.isPrimary ? -1 : 1));
    for (final c in panels) {
      if (_paused) return;
      await syncPanel(c.id, force: force);
    }
  }

  static Future<void> syncPanel(String panelId, {bool force = false}) async {
    if (_paused) return;
    final m = PanelsService.manager;
    final adapter = await m.adapterFor(panelId);
    if (adapter == null) return;
    final r = await syncer.sync(panelId, adapter, force: force);
    if (r.phase == SyncPhase.done) {
      _lastDone[panelId] = DateTime.now();
      await m.markSynced(panelId);
    }
    if (r.phase == SyncPhase.failed && r.failure != null) {
      // Login / expiry problems show on the panel (My panels) right away.
      await m.recheck(panelId);
    }
  }

  /// App to background: stop downloading; resumes later where it stopped.
  static void pause() {
    _paused = true; // no new runs while minimized
    // A running sync carries on (foreground service keeps the app awake);
    // admin can switch that off.
    if (!_backgroundAllowed) _syncer?.cancelAll(reason: 'app in background');
  }

  static void resume() {
    _paused = false;
    // A sync still running (e.g. a whole list downloading) carries on.
    _syncer?.resume(reason: 'app in background');
    NetworkWatch.checkNow();
    syncAll();
  }
}

/// Sync progress per panel, for screens (e.g. a small "updating…" hint).
final catalogSyncProvider = Provider<Map<String, SyncProgress>>((ref) {
  final l = CatalogService.syncer.progress;
  void listener() => ref.invalidateSelf();
  l.addListener(listener);
  ref.onDispose(() => l.removeListener(listener));
  return l.value;
});

/// Changes when catalog content / artwork arrived (screens reload).
final catalogRevisionProvider = Provider<int>((ref) {
  final l = CatalogService.revision;
  void listener() => ref.invalidateSelf();
  l.addListener(listener);
  ref.onDispose(() => l.removeListener(listener));
  return l.value;
});
