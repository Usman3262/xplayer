import 'dart:async';

import 'package:flutter/foundation.dart';

import '../backend/catalog_models.dart' show CatalogKind;
import '../backend/remote_config.dart';
import '../device/device_capabilities.dart' show DeviceTier;
import '../device/device_capabilities_store.dart';
import '../diag/diag.dart';
import '../providers/network_watch.dart';
import '../providers/provider_adapter.dart';
import 'package:domain/domain.dart' show MediaKind;

import '../providers/provider_models.dart';
import 'adult.dart';
import 'catalog_store.dart';
import 'paged_category.dart';

/// How the sync behaves. Built-in defaults; admin config overrides
/// (App customization → Versions → Cache & refresh).
@immutable
class SyncPolicy {
  const SyncPolicy({
    this.ttl = const Duration(hours: 24),
    this.liveTtl = const Duration(hours: 6),
    this.parallelCategories = 1,
    this.gap = const Duration(milliseconds: 1000),
    this.maxConsecutiveFailures = 5,
    this.failureBackoff = const Duration(seconds: 5),
    this.epgRetention = const Duration(hours: 48),
    this.adultKeywords = AdultClassifier.defaultKeywords,
    this.cooldown = const Duration(minutes: 30),
    this.bulkMaxCategories = 200,
    this.parallelWholeLists = true,
    this.resyncGap = const Duration(minutes: 30),
    this.fullDownload = true,
    this.fullParallel = 1,
  });

  factory SyncPolicy.fromConfig(RemoteConfig c) {
    int clamp(int v, int lo, int hi) => v < lo ? lo : (v > hi ? hi : v);
    return SyncPolicy(
      ttl: Duration(hours: clamp(c.intSetting('cache.catalog_ttl_hours', 24), 1, 24 * 14)),
      liveTtl: Duration(hours: clamp(c.intSetting('cache.live_ttl_hours', 6), 1, 24 * 7)),
      parallelCategories: clamp(c.intSetting('cache.sync_parallel_categories', 1), 1, 6),
      gap: Duration(milliseconds: clamp(c.intSetting('cache.sync_gap_ms', 1000), 0, 5000)),
      epgRetention: Duration(hours: clamp(c.intSetting('cache.epg_retention_hours', 48), 1, 24 * 14)),
      adultKeywords: c.listSetting('content.adult_keywords', AdultClassifier.defaultKeywords),
      cooldown: Duration(minutes: clamp(c.intSetting('cache.sync_cooldown_min', 30), 1, 24 * 60)),
      bulkMaxCategories: _bulkLimitForDevice(),
      parallelWholeLists: _bulkLimitForDevice() > 200,
      resyncGap: Duration(minutes: clamp(c.intSetting('cache.resync_gap_min', 30), 0, 24 * 60)),
      fullDownload: c.boolSetting('cache.full_download', true),
      fullParallel: clamp(c.intSetting('cache.full_download_parallel', 1), 1, 6),
    );
  }

  /// Panels that list on demand (Stalker, or a panel too slow for whole
  /// lists): after the warm-up, download every category in the background
  /// too, page by page, so the whole catalog is on the phone (search, counts,
  /// rails) instead of only what was opened. Admin `cache.full_download`.
  final bool fullDownload;

  /// Categories read at the same time by that background download (admin
  /// `cache.full_download_parallel`). The panel's request cap still applies
  /// (`providers.request_concurrency`; background gets one slot less, and one
  /// slot only while the user waits on something).
  final int fullParallel;

  /// A full sync finished less than this ago ⇒ the next automatic run (app
  /// back to the foreground) is skipped: no category requests at all. Each
  /// resume re-asked the 3 category lists (≈3 s, device log 4 Dec: 4 runs in
  /// one minute). 0 = always check. Refresh (force) ignores it. Admin
  /// `cache.resync_gap_min`.
  final Duration resyncGap;

  /// Movies, series and live whole-list requests at the same time (3
  /// requests, each one reply): total ≈ the slowest instead of the sum
  /// (Neo: 4 + 7 + 2 s one after another). Off on low-end devices (three
  /// big replies in memory at once).
  final bool parallelWholeLists;

  /// Movies / series synced more recently than this are skipped (the copy
  /// on the phone is shown; admin `cache.catalog_ttl_hours`, default 24 h).
  final Duration ttl;

  /// Same for live channel lists (admin `cache.live_ttl_hours`, default 6 h).
  final Duration liveTtl;

  /// Categories fetched at the same time (panels ban bursts; keep low).
  final int parallelCategories;

  /// Pause between two category requests of one worker. Real panels
  /// IP-block clients that sync too fast (user's line, 2026-11-15).
  final Duration gap;

  /// After a failed category, wait this × failures-in-a-row before the next.
  final Duration failureBackoff;

  /// This many failed categories in a row ⇒ the panel is down; stop.
  final int maxConsecutiveFailures;
  final Duration epgRetention;

  /// Category-name words that mark 18+ (admin `content.adult_keywords`).
  final List<String> adultKeywords;

  /// After the panel stopped answering / blocked us: no background sync for
  /// this long, even across app restarts (admin `cache.sync_cooldown_min`).
  final Duration cooldown;

  /// "bulkIfSmall": one request for the whole kind when the panel has at
  /// most this many categories of it (else category by category).
  final int bulkMaxCategories;

  /// A whole huge panel in one reply (e.g. 187k movies ≈ 77 MB of JSON) is
  /// fine on a phone with memory to spare, not on a low-end TV box.
  static int _bulkLimitForDevice() => switch (DeviceCapabilitiesStore.instance.current?.tier) {
        DeviceTier.low => 200,
        null => 200,
        _ => 5000,
      };
}

enum SyncPhase { idle, categories, items, done, stopped, failed }

@immutable
class SyncProgress {
  const SyncProgress({
    required this.panelId,
    required this.phase,
    this.done = 0,
    this.total = 0,
    this.items = 0,
    this.skipped = 0,
    this.failedCategories = 0,
    this.failure,
  });

  final String panelId;
  final SyncPhase phase;

  /// Categories finished / to do in the current phase.
  final int done;
  final int total;

  /// Items saved so far in this run.
  final int items;

  /// Categories skipped because they were still fresh.
  final int skipped;
  final int failedCategories;

  /// Why the run failed (auth / expired / panel down).
  final ProviderFailure? failure;

  bool get running => phase == SyncPhase.categories || phase == SyncPhase.items;

  SyncProgress copyWith({SyncPhase? phase, int? done, int? total, int? items, int? skipped, int? failedCategories, ProviderFailure? failure}) =>
      SyncProgress(
        panelId: panelId,
        phase: phase ?? this.phase,
        done: done ?? this.done,
        total: total ?? this.total,
        items: items ?? this.items,
        skipped: skipped ?? this.skipped,
        failedCategories: failedCategories ?? this.failedCategories,
        failure: failure ?? this.failure,
      );

  @override
  String toString() => 'sync $panelId ${phase.name} $done/$total items=$items skipped=$skipped failed=$failedCategories'
      '${failure == null ? '' : ' (${failure!.kind.name})'}';
}

/// Fills [CatalogStore] from a panel, category by category (Phase 6.2).
///
/// * categories first (Home can show rails at once), then live → movies →
///   series, a few categories at a time;
/// * resumable: every category records when it was synced; fresh ones are
///   skipped, so a run cut short continues where it stopped;
/// * login refused / expired / banned ⇒ stop at once; one bad category ⇒
///   skip it; many failures in a row ⇒ the panel is down, stop;
/// * categories the panel removed disappear with their items;
/// * cancellable at any point (app sent to background, panel removed).
class CatalogSyncer {
  CatalogSyncer({required this.store, this.policy = const SyncPolicy(), DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final CatalogStore store;

  /// Replaced when a new admin config arrives (used from the next category on).
  SyncPolicy policy;
  final DateTime Function() _clock;

  /// Latest progress per panel (screens listen).
  final ValueNotifier<Map<String, SyncProgress>> progress = ValueNotifier(const {});

  final _cancelled = <String, String>{};
  final _running = <String, Future<SyncProgress>>{};

  bool isRunning(String panelId) => _running.containsKey(panelId);

  /// Takes back a [cancel] with this [reason] (app back in the foreground
  /// while its sync still runs): the run carries on and ends "done" instead
  /// of "stopped" — a whole list already downloading is saved either way.
  void resume({required String reason}) => _cancelled.removeWhere((_, r) => r == reason);

  /// Stops a running sync after the categories in flight.
  void cancel(String panelId, {String reason = 'cancelled'}) {
    if (_running.containsKey(panelId)) _cancelled[panelId] = reason;
  }

  void cancelAll({String reason = 'cancelled'}) {
    for (final id in _running.keys) {
      _cancelled[id] = reason;
    }
  }

  /// Syncs one panel. A second call while it runs returns the same run.
  /// [force] ignores freshness (pull-to-refresh). [maxCategoriesPerKind]
  /// limits the run (tests / live checks only).
  /// Time left in the "panel blocked / stopped answering" wait, or null.
  /// Refresh shows it instead of starting a sync that would only extend it.
  Future<Duration?> cooldownLeft(String panelId) async {
    final cool = await store.syncInfo(panelId, _cooldownScope);
    if (cool == null) return null;
    final left = policy.cooldown - _clock().difference(cool.syncedAt);
    return left > Duration.zero ? left : null;
  }

  /// Per run: page gap multiplier after failures (1, 2, 4, 8).
  final _slow = <String, int>{};

  Future<SyncProgress> sync(String panelId, ProviderAdapter adapter, {bool force = false, int? maxCategoriesPerKind}) {
    return _running[panelId] ??= _run(panelId, adapter, force, maxCategoriesPerKind).whenComplete(() {
      _running.remove(panelId);
      _cancelled.remove(panelId);
    });
  }

  Future<SyncProgress> _run(String panelId, ProviderAdapter adapter, bool force, int? limit) async {
    final sw = Stopwatch()..start();
    var p = SyncProgress(panelId: panelId, phase: SyncPhase.categories);
    void emit(SyncProgress next) {
      p = next;
      progress.value = {...progress.value, panelId: next};
    }

    if (!force && policy.resyncGap > Duration.zero) {
      final last = await store.syncInfo(panelId, _lastDoneScope);
      if (last != null && _clock().difference(last.syncedAt) < policy.resyncGap) {
        Diag.panelQuiet('sync $panelId skipped: full sync ${_clock().difference(last.syncedAt).inMinutes} min ago');
        return SyncProgress(panelId: panelId, phase: SyncPhase.done);
      }
    }
    emit(p);
    // Refresh too: after the panel blocked / cut us off, a refresh restarted
    // the whole download and kept the block going (device log 30 Dec).
    final cool = await store.syncInfo(panelId, _cooldownScope);
    if (cool != null && _clock().difference(cool.syncedAt) < policy.cooldown) {
      final left = policy.cooldown - _clock().difference(cool.syncedAt);
      _cancelled[panelId] = 'panel stopped answering earlier, waiting ${left.inMinutes + 1} more min before syncing again';
      return _finish(emit, p, SyncPhase.stopped, sw);
    }
    Diag.event('SYNC', 'sync $panelId start${force ? ' (forced)' : ''}');
    _slow.remove(panelId);
    final caps = adapter.capabilities;
    final kinds = [
      if (caps.live) CatalogKind.live,
      if (caps.movies) CatalogKind.movie,
      if (caps.series) CatalogKind.series,
    ];

    try {
      // 1. Category lists (cheap; screens can show category rails right away).
      final cats = <CatalogKind, List<ProviderCategory>>{};
      for (final kind in kinds) {
        if (_stop(panelId)) return _finish(emit, p, SyncPhase.stopped, sw);
        final list = await _categories(adapter, kind);
        cats[kind] = list;
        final adult = AdultClassifier(policy.adultKeywords);
        bool isAdult(ProviderCategory c) => adult.isAdultCategory(c.name, panelFlag: c.adult);
        await store.saveCategories(panelId, kind, list, isAdult: isAdult);
        final adultCount = list.where(isAdult).length;
        if (adultCount > 0) Diag.event('SYNC', 'sync $panelId ${kind.name}: $adultCount adult (18+) categories, hidden behind the PIN');
        final removed = await store.pruneMissingCategories(panelId, kind, {for (final c in list) c.id});
        await store.markSynced(panelId, '${kind.name}:categories', at: _clock(), count: list.length);
        Diag.event('SYNC', 'sync $panelId ${kind.name}: ${list.length} categories${removed > 0 ? ', $removed old items removed' : ''}');
      }

      // 2. Items (titles; details come later / when opened), with the fewest
      //    requests the panel allows:
      //   a. Home warm-up: bulk kinds in ONE request each; per-category /
      //      on-demand kinds: their first categories;
      //   b. the rest of the per-category kinds: movies, series, live.
      //   On-demand kinds (Stalker VOD) stop after the warm-up; other
      //   categories load when the user opens them (priority lane).
      const warmUp = {CatalogKind.movie: 2, CatalogKind.series: 2, CatalogKind.live: 1};
      MediaKind mk(CatalogKind k) => switch (k) {
            CatalogKind.live => MediaKind.live,
            CatalogKind.movie => MediaKind.movie,
            CatalogKind.series => MediaKind.series,
          };
      final order = [
        for (final k in const [CatalogKind.movie, CatalogKind.series, CatalogKind.live])
          if (kinds.contains(k)) k,
      ];
      final lists = {
        for (final k in order)
          k: () {
            final l = cats[k] ?? const <ProviderCategory>[];
            return limit != null && l.length > limit ? l.sublist(0, limit) : l;
          }(),
      };
      // Kinds whose whole-list request timed out / came back empty on this
      // panel recently: their categories load when opened (like Stalker).
      final slowBulk = <CatalogKind>{};
      for (final k in order) {
        final info = force ? null : await store.syncInfo(panelId, _slowBulkScope(k));
        if (info != null && _clock().difference(info.syncedAt) < _slowBulkFor) slowBulk.add(k);
      }
      bool onDemand(CatalogKind k) => slowBulk.contains(k) || caps.listsFor(mk(k)) == ListStrategy.onDemand;
      bool bulk(CatalogKind k) => slowBulk.contains(k) ? false : switch (caps.listsFor(mk(k))) {
            ListStrategy.bulk => limit == null,
            ListStrategy.bulkIfSmall => limit == null && (cats[k]?.length ?? 0) <= policy.bulkMaxCategories,
            _ => false,
          };
      // A null category = "the whole kind in one request".
      final work = <(CatalogKind, ProviderCategory?)>[
        for (final k in order)
          if (bulk(k)) (k, null) else ...lists[k]!.take(warmUp[k]!).map((c) => (k, c)),
        for (final k in order)
          if (!bulk(k) && !onDemand(k))
            ...lists[k]!.skip(warmUp[k]!).map((c) => (k, c)),
      ];
      final bulkKinds = [for (final k in order) if (bulk(k)) k.name];
      final onDemandKinds = [for (final k in order) if (onDemand(k)) k.name];
      Diag.event('SYNC', 'sync $panelId plan: ${work.length} requests'
          '${bulkKinds.isEmpty ? '' : ' (${bulkKinds.join('/')} in one request each)'}'
          '${onDemandKinds.isEmpty ? '' : '; ${onDemandKinds.join('/')}: warm-up now, other categories when opened'}');
      // c. Full download (after a, b): on-demand kinds, every category,
      //    every page, in the background lane. Live first (small), then
      //    movies and series interleaved (series-in-VOD portals share pages).
      final paged = adapter is PagedLists;
      final full = <(CatalogKind, ProviderCategory)>[];
      if (policy.fullDownload && limit == null) {
        List<(CatalogKind, ProviderCategory)> rest(CatalogKind k) => !kinds.contains(k) || !onDemand(k) || bulk(k)
            ? const []
            : [for (final c in (paged ? lists[k]! : lists[k]!.skip(warmUp[k]!))) (k, c)];
        final mv = rest(CatalogKind.movie), sr = rest(CatalogKind.series);
        full
          ..addAll(rest(CatalogKind.live))
          ..addAll([
            for (var i = 0; i < (mv.length > sr.length ? mv.length : sr.length); i++) ...[
              if (i < mv.length) mv[i],
              if (i < sr.length) sr[i],
            ],
          ]);
      }
      if (full.isNotEmpty) {
        Diag.event('SYNC', 'sync $panelId full download after the warm-up: ${full.length} categories'
            '${paged ? ' page by page' : ''}, ${paged ? policy.fullParallel : policy.parallelCategories} at a time');
      }
      emit(p.copyWith(phase: SyncPhase.items, done: 0, total: work.length + full.length));

      var next = 0;
      var interrupted = false;
      var consecutiveFailures = 0;
      ProviderFailure? fatal;

      // [wholeListsOnly]: an extra worker for the parallel whole-list
      // requests; it stops at the first per-category item (those keep the
      // admin's parallel limit).
      Future<void> worker({bool wholeListsOnly = false}) async {
        while (fatal == null) {
          if (wholeListsOnly && (next >= work.length || work[next].$2 != null)) return;
          if (next >= work.length) return;
          if (_stop(panelId)) {
            interrupted = true;
            return;
          }
          final i = next++;
          final (kind, cat) = work[i];
          final scope = cat == null ? '${kind.name}:all' : '${kind.name}:cat:${cat.id}';
          final info = force ? null : await store.syncInfo(panelId, scope);
          final ttl = kind == CatalogKind.live ? policy.liveTtl : policy.ttl;
          if (info != null && _clock().difference(info.syncedAt) < ttl) {
            emit(p.copyWith(done: p.done + 1, skipped: p.skipped + 1));
            continue;
          }
          if (policy.gap > Duration.zero) await Future<void>.delayed(policy.gap);
          if (_stop(panelId)) {
            interrupted = true;
            return;
          }
          try {
            final n = cat == null
                ? await _syncAll(panelId, adapter, kind, cats[kind] ?? const [], scope)
                : await _syncCategory(panelId, adapter, kind, cat.id, scope);
            consecutiveFailures = 0;
            emit(p.copyWith(done: p.done + 1, items: p.items + n));
            if (p.done % 100 == 0) {
              Diag.event('SYNC', 'sync $panelId: ${p.done}/${p.total} categories, '
                  '${p.items} items so far (${(sw.elapsedMilliseconds / 1000).toStringAsFixed(0)}s)');
            }
          } on ProviderFailure catch (f) {
            // Phone offline: not the panel's fault and not a bad category.
            // Stop here; the run continues where it stopped when the
            // connection is back (NetworkWatch → CatalogService).
            if (NetworkWatch.isOfflineFailure(f)) {
              _cancelled[panelId] ??= 'phone offline';
              interrupted = true;
              return;
            }
            if (_isFatal(f)) {
              fatal = f;
              return;
            }
            consecutiveFailures++;
            Diag.event('SYNC', 'sync $panelId $scope failed: ${f.kind.name} (${f.detail}) — skipped');
            if (cat == null && (f.kind == ProviderFailureKind.timeout || f.kind == ProviderFailureKind.badResponse)) {
              // The whole list is too big / slow for this panel: don't ask
              // for it again for a week; categories load when opened.
              await store.markSynced(panelId, _slowBulkScope(kind), at: _clock());
              Diag.event('SYNC', 'sync $panelId ${kind.name}: whole-list request too slow for this panel → '
                  'categories load when opened (for ${_slowBulkFor.inDays} days)');
            }
            emit(p.copyWith(done: p.done + 1, failedCategories: p.failedCategories + 1));
            if (consecutiveFailures >= policy.maxConsecutiveFailures) {
              fatal = ProviderFailure(f.kind, 'panel not answering: $consecutiveFailures categories failed in a row');
              return;
            }
            // Panel struggling: slow down before asking again.
            await Future<void>.delayed(policy.failureBackoff * consecutiveFailures);
          }
        }
      }

      final wholeLists = work.where((w) => w.$2 == null).length;
      final extra = policy.parallelWholeLists ? (wholeLists - policy.parallelCategories).clamp(0, 2) : 0;
      await Future.wait([
        for (var w = 0; w < policy.parallelCategories; w++) worker(),
        for (var w = 0; w < extra; w++) worker(wholeListsOnly: true),
      ]);

      // c. The full download (same stop / failure rules as above).
      var nextFull = 0;
      // Big categories (hundreds of pages) finish rarely: a line at least
      // once a minute shows the download is alive.
      var lastLog = sw.elapsed;
      void itemsArrived(int n) {
        emit(p.copyWith(items: p.items + n));
        if (sw.elapsed - lastLog >= const Duration(minutes: 1)) {
          lastLog = sw.elapsed;
          Diag.event('SYNC', 'sync $panelId: ${p.done}/${p.total} categories, '
              '${p.items} items so far (${(sw.elapsedMilliseconds / 1000).toStringAsFixed(0)}s)');
        }
      }

      Future<void> fullWorker() async {
        while (fatal == null && nextFull < full.length) {
          if (_stop(panelId)) {
            interrupted = true;
            return;
          }
          final (kind, cat) = full[nextFull++];
          final scope = '${kind.name}:cat:${cat.id}';
          final ttl = kind == CatalogKind.live ? policy.liveTtl : policy.ttl;
          final doneScope = paged ? '$scope:full' : scope;
          // Refresh re-reads a category only if it was not finished in the
          // last `resyncGap` (each refresh used to restart all 538).
          final info = await store.syncInfo(panelId, doneScope);
          final fresh = force ? policy.resyncGap : ttl;
          if (info != null && _clock().difference(info.syncedAt) < fresh) {
            emit(p.copyWith(done: p.done + 1, skipped: p.skipped + 1));
            continue;
          }
          try {
            if (paged) {
              final r = await _fullCategory(panelId, adapter as PagedLists, kind, cat.id, scope, force: force,
                  onItems: itemsArrived);
              if (r == null) {
                interrupted = true;
                return;
              }
            } else {
              if (policy.gap > Duration.zero) await Future<void>.delayed(policy.gap);
              final n = await _syncCategory(panelId, adapter, kind, cat.id, scope);
              emit(p.copyWith(items: p.items + n));
            }
            consecutiveFailures = 0;
            emit(p.copyWith(done: p.done + 1));
            if (p.done % 25 == 0) {
              lastLog = sw.elapsed;
              Diag.event('SYNC', 'sync $panelId: ${p.done}/${p.total} categories, '
                  '${p.items} items so far (${(sw.elapsedMilliseconds / 1000).toStringAsFixed(0)}s)');
            }
          } on ProviderFailure catch (f) {
            if (NetworkWatch.isOfflineFailure(f)) {
              _cancelled[panelId] ??= 'phone offline';
              interrupted = true;
              return;
            }
            if (_isFatal(f)) {
              fatal = f;
              return;
            }
            consecutiveFailures++;
            // First warning (connection cut, timeout…): slow the rest of this
            // run down at once, not only after several failures.
            final slow = (_slow[panelId] ?? 1) * 2;
            _slow[panelId] = slow > 8 ? 8 : slow;
            Diag.event('SYNC', 'sync $panelId $scope (full) failed: ${f.kind.name} (${f.detail}) — skipped, continues next run; '
                'slowing down ×${_slow[panelId]}');
            emit(p.copyWith(done: p.done + 1, failedCategories: p.failedCategories + 1));
            if (consecutiveFailures >= policy.maxConsecutiveFailures) {
              fatal = ProviderFailure(f.kind, 'panel not answering: $consecutiveFailures categories failed in a row');
              return;
            }
            await Future<void>.delayed(policy.failureBackoff * consecutiveFailures);
          }
        }
      }

      if (fatal == null && !interrupted && full.isNotEmpty) {
        final fsw = Stopwatch()..start();
        final before = p.items;
        await Future.wait([
          for (var w = 0; w < (paged ? policy.fullParallel : policy.parallelCategories); w++) fullWorker(),
        ]);
        Diag.event('SYNC', 'sync $panelId full download ${interrupted || fatal != null ? 'paused' : 'finished'}: '
            '${p.items - before} titles in ${(fsw.elapsedMilliseconds / 1000).toStringAsFixed(0)}s');
      }
      if (fatal != null) {
        if (_blocksUs(fatal!)) {
          await store.markSynced(panelId, _cooldownScope, at: _clock());
          Diag.event('SYNC', 'sync $panelId: panel not answering or blocking, no background sync for '
              '${policy.cooldown.inMinutes} min (also after app restarts)');
        }
        emit(p.copyWith(phase: SyncPhase.failed, failure: fatal));
        Diag.event('SYNC', 'sync $panelId FAILED in ${sw.elapsedMilliseconds}ms: ${fatal!.kind.name} (${fatal!.detail}) — $p');
        return p;
      }
      // Stopped only if work was left: a cancel that came after the last
      // list (app sent to background while it was saved) is a finished run.
      if (interrupted) return _finish(emit, p, SyncPhase.stopped, sw);

      if (kinds.contains(CatalogKind.live)) {
        final rec = await store.catchupChannelCount(panelId);
        Diag.event('SYNC', 'sync $panelId live: $rec channels with catch-up (recorded programmes)');
      }
      await store.pruneEpg(panelId, _clock().subtract(policy.epgRetention));
      await store.clearSync(panelId, _cooldownScope);
      if (limit == null) await store.markSynced(panelId, _lastDoneScope, at: _clock());
      return _finish(emit, p, SyncPhase.done, sw);
    } on ProviderFailure catch (f) {
      if (NetworkWatch.isOfflineFailure(f)) {
        _cancelled[panelId] ??= 'phone offline';
        return _finish(emit, p, SyncPhase.stopped, sw);
      }
      emit(p.copyWith(phase: SyncPhase.failed, failure: f));
      Diag.event('SYNC', 'sync $panelId FAILED in ${sw.elapsedMilliseconds}ms: ${f.kind.name} (${f.detail})');
      return p;
    }
  }

  SyncProgress _finish(void Function(SyncProgress) emit, SyncProgress p, SyncPhase phase, Stopwatch sw) {
    final out = p.copyWith(phase: phase);
    emit(out);
    final why = phase == SyncPhase.stopped ? ' (${_cancelled[p.panelId] ?? 'cancelled'})' : '';
    Diag.event('SYNC', 'sync ${p.panelId} ${phase.name}$why in ${(sw.elapsedMilliseconds / 1000).toStringAsFixed(1)}s: '
        '${out.items} items, ${out.skipped} fresh categories skipped, ${out.failedCategories} failed');
    return out;
  }

  bool _stop(String panelId) => _cancelled.containsKey(panelId);

  static const _cooldownScope = 'panel:cooldown';
  static const _lastDoneScope = 'panel:last_done';
  static String _slowBulkScope(CatalogKind k) => 'panel:slow_bulk:${k.name}';
  static const _slowBulkFor = Duration(days: 7);

  /// A whole-list answer with no titles while the panel has categories is a
  /// failed answer (an overloaded panel answered `[]` after 22 s, device
  /// log 15 Nov) — never "this panel has no movies": saving it emptied all
  /// 447 categories and marked them synced, so Movies stayed blank.
  static void _requireItems(int count, List<ProviderCategory> cats, CatalogKind kind) {
    if (count == 0 && cats.isNotEmpty) {
      throw ProviderFailure(ProviderFailureKind.badResponse, 'empty ${kind.name} list for ${cats.length} categories');
    }
  }

  /// The panel stopped answering us or refuses us now (not a subscription
  /// problem): back off for a while instead of hammering it on every start.
  static bool _blocksUs(ProviderFailure f) =>
      (f.kind == ProviderFailureKind.network && !NetworkWatch.isOfflineFailure(f)) ||
      f.kind == ProviderFailureKind.timeout ||
      f.kind == ProviderFailureKind.rateLimited ||
      f.kind == ProviderFailureKind.server ||
      (f.kind == ProviderFailureKind.unauthorized && f.detail.startsWith('HTTP'));

  /// One request for the whole kind, split into its categories here.
  Future<int> _syncAll(String panelId, ProviderAdapter a, CatalogKind kind, List<ProviderCategory> cats, String scope) async {
    final sw = Stopwatch()..start();
    final known = {for (final c in cats) c.id};
    Map<String, List<T>> group<T>(List<T> items, String? Function(T) cat) {
      final out = <String, List<T>>{for (final id in known) id: <T>[]};
      for (final x in items) {
        final c = cat(x);
        if (c != null) (out[c] ??= <T>[]).add(x);
      }
      return out;
    }

    int count;
    int? newest;
    switch (kind) {
      case CatalogKind.live:
        final items = await a.liveChannels();
        _requireItems(items.length, cats, kind);
        await store.inTransaction(() async {
          for (final e in group(items, (x) => x.categoryId).entries) {
            await store.saveChannels(panelId, e.key, e.value);
          }
        });
        count = items.length;
        newest = _max(items.map((x) => x.addedSec));
      case CatalogKind.movie:
        final items = await a.movies();
        _requireItems(items.length, cats, kind);
        await store.inTransaction(() async {
          for (final e in group(items, (x) => x.categoryId).entries) {
            await store.saveMovies(panelId, e.key, e.value);
          }
        });
        count = items.length;
        newest = _max(items.map((x) => x.addedSec));
      case CatalogKind.series:
        final items = await a.series();
        _requireItems(items.length, cats, kind);
        await store.inTransaction(() async {
          for (final e in group(items, (x) => x.categoryId).entries) {
            await store.saveSeries(panelId, e.key, e.value);
          }
        });
        count = items.length;
        newest = _max(items.map((x) => x.addedSec));
    }
    final at = _clock();
    for (final c in cats) {
      await store.markSynced(panelId, '${kind.name}:cat:${c.id}', at: at);
    }
    await store.markSynced(panelId, scope, at: at, count: count, maxAddedSec: newest);
    Diag.event('SYNC', 'sync $panelId ${kind.name}: all $count titles in one request (${sw.elapsedMilliseconds}ms), '
        'saved into ${cats.length} categories');
    return count;
  }

  static int? _max(Iterable<int?> xs) {
    int? m;
    for (final x in xs) {
      if (x != null && (m == null || x > m)) m = x;
    }
    return m;
  }

  /// Login / subscription problems end the run; anything else is per category.
  static bool _isFatal(ProviderFailure f) =>
      // "Too many requests": stop the whole run now (the next categories
      // would only hit the same limit) — the cooldown starts below.
      f.kind == ProviderFailureKind.rateLimited ||
      f.kind == ProviderFailureKind.unauthorized ||
      f.kind == ProviderFailureKind.expired ||
      f.kind == ProviderFailureKind.banned ||
      f.kind == ProviderFailureKind.unsupported;

  static Future<List<ProviderCategory>> _categories(ProviderAdapter a, CatalogKind kind) => switch (kind) {
        CatalogKind.live => a.liveCategories(),
        CatalogKind.movie => a.movieCategories(),
        CatalogKind.series => a.seriesCategories(),
      };

  /// Every page of one paged category, in the background lane. Resumes a
  /// run cut short (scope `<scope>:full:at` = last page stored, less than
  /// the TTL ago). Rows are updated in place (the category never empties);
  /// after a complete read in one go, titles the panel dropped are removed.
  /// Returns the titles stored, or null when the run was stopped.
  Future<int?> _fullCategory(String panelId, PagedLists a, CatalogKind kind, String catId, String scope,
      {required bool force, required void Function(int) onItems}) async {
    final atScope = '$scope:full:at';
    final ttl = kind == CatalogKind.live ? policy.liveTtl : policy.ttl;
    final resume = force ? null : await store.syncInfo(panelId, atScope);
    var page = resume != null && _clock().difference(resume.syncedAt) < ttl ? resume.itemCount + 1 : 1;
    final fromStart = page == 1;
    final ids = <String>{};
    var pages = page;
    var total = 0;
    while (page <= pages) {
      if (_stop(panelId)) return null;
      if (policy.gap > Duration.zero) await Future<void>.delayed(policy.gap * (_slow[panelId] ?? 1));
      final r = await PagedCategory.fetchPage(store, panelId, a, kind, catId, page,
          now: _clock(), replace: false, priority: false);
      ids.addAll(r.ids);
      total += r.count;
      onItems(r.count);
      await store.markSynced(panelId, atScope, at: _clock(), count: page, maxAddedSec: r.pages);
      if (r.count == 0) break;
      pages = r.pages;
      page++;
    }
    if (fromStart && ids.isNotEmpty) await store.pruneCategoryItems(panelId, kind, catId, ids);
    await store.markSynced(panelId, '$scope:full', at: _clock(), count: total);
    await store.clearSync(panelId, atScope);
    return total;
  }

  Future<int> _syncCategory(String panelId, ProviderAdapter a, CatalogKind kind, String catId, String scope) async {
    int? maxAdded(Iterable<int?> xs) {
      int? m;
      for (final x in xs) {
        if (x != null && (m == null || x > m)) m = x;
      }
      return m;
    }

    // Paged panels (Stalker): page 1 only; more pages when the user scrolls.
    if (a is PagedLists) return PagedCategory.fetch(store, panelId, a as PagedLists, kind, catId, 1, now: _clock());

    final int count;
    final int? newest;
    switch (kind) {
      case CatalogKind.live:
        final items = await a.liveChannels(categoryId: catId);
        await store.saveChannels(panelId, catId, items);
        count = items.length;
        newest = maxAdded(items.map((x) => x.addedSec));
      case CatalogKind.movie:
        final items = await a.movies(categoryId: catId);
        await store.saveMovies(panelId, catId, items);
        count = items.length;
        newest = maxAdded(items.map((x) => x.addedSec));
      case CatalogKind.series:
        final items = await a.series(categoryId: catId);
        await store.saveSeries(panelId, catId, items);
        count = items.length;
        newest = maxAdded(items.map((x) => x.addedSec));
    }
    await store.markSynced(panelId, scope, at: _clock(), count: count, maxAddedSec: newest);
    return count;
  }
}
