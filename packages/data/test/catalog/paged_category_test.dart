import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// A Stalker-like portal: category "c" has 30 movies in pages of 14.
class PagedPortal implements ProviderAdapter, PagedLists {
  final requests = <String>[];
  static const total = 30, per = 14;

  ProviderMovie _mv(int i) => ProviderMovie(
      id: 'm$i', name: 'Movie $i', stream: StreamRef(kind: MediaKind.movie, id: 'm$i'), categoryId: 'c');

  @override
  Future<ProviderPage<ProviderMovie>> moviesPage(String categoryId, int page, {bool priority = true}) async {
    requests.add('movie:$categoryId:p$page');
    if (categoryId == 'e') return ProviderPage(const [], page: page, pages: 1); // series-only category
    final from = (page - 1) * per;
    final to = (from + per).clamp(0, total);
    return ProviderPage([for (var i = from; i < to; i++) _mv(i)], page: page, pages: (total / per).ceil());
  }

  @override
  Future<ProviderPage<ProviderSeries>> seriesPage(String categoryId, int page, {bool priority = true}) async =>
      ProviderPage(const [], page: page, pages: 1);
  @override
  Future<ProviderPage<ProviderChannel>> liveChannelsPage(String categoryId, int page, {bool priority = true}) async =>
      ProviderPage(const [], page: page, pages: 1);

  @override
  Future<List<ProviderMovie>> movies({String? categoryId, bool priority = false}) async {
    requests.add('movie:$categoryId:ALL');
    return [for (var i = 0; i < total; i++) _mv(i)];
  }

  @override
  ProviderKind get kind => ProviderKind.stalker;
  @override
  ProviderCapabilities get capabilities =>
      const ProviderCapabilities(live: false, movies: true, series: false, lists: {MediaKind.movie: ListStrategy.onDemand});
  @override
  Future<List<ProviderCategory>> movieCategories() async => const [ProviderCategory(id: 'c', name: 'Action')];
  @override
  Future<List<ProviderCategory>> liveCategories() async => const [];
  @override
  Future<List<ProviderCategory>> seriesCategories() async => const [];
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late CatalogStore store;
  late PagedPortal portal;
  final now = DateTime.utc(2026, 11, 19, 12);

  setUp(() {
    store = CatalogStore(CatalogDb(NativeDatabase.memory()));
    portal = PagedPortal();
  });
  tearDown(() => store.close());

  PanelCatalogRepository repo() =>
      PanelCatalogRepository(store: store, panelId: 'p', adapter: () async => portal, clock: () => now);

  test('a category row (10 titles) asks the portal for page 1 only — never the whole category', () async {
    final page = await repo().browse(kind: MediaKind.movie, categoryId: 'c', limit: 10);
    expect(page.items.map((m) => m.id).take(3), ['m0', 'm1', 'm2']);
    expect(portal.requests, ['movie:c:p1']);
  });

  test('scrolling past what is stored fetches the next pages, in order, no duplicates', () async {
    final r = repo();
    final first = await r.browse(kind: MediaKind.movie, categoryId: 'c', limit: 10);
    final second = await r.browse(kind: MediaKind.movie, categoryId: 'c', limit: 10, cursor: first.nextCursor);
    expect(second.items.map((m) => m.id).first, 'm10');
    expect(portal.requests, ['movie:c:p1', 'movie:c:p2']);
    // The See-all grid (48): the rest at once, then nothing more to ask.
    final all = await r.browse(kind: MediaKind.movie, categoryId: 'c', limit: 48);
    expect(all.items, hasLength(30));
    expect(all.items.map((m) => m.id).toSet(), hasLength(30));
    expect(portal.requests, ['movie:c:p1', 'movie:c:p2', 'movie:c:p3']);
    await r.browse(kind: MediaKind.movie, categoryId: 'c', limit: 48);
    expect(portal.requests, hasLength(3));
  });

  test('where we are survives an app restart (new repository)', () async {
    await repo().browse(kind: MediaKind.movie, categoryId: 'c', limit: 10);
    final again = await repo().browse(kind: MediaKind.movie, categoryId: 'c', limit: 20);
    expect(again.items, hasLength(20));
    expect(portal.requests, ['movie:c:p1', 'movie:c:p2']);
  });

  test('a category empty for this kind is asked once, then hidden — also after an app restart, until it is old', () async {
    await store.saveCategories('p', CatalogKind.movie,
        const [ProviderCategory(id: 'c', name: 'Action'), ProviderCategory(id: 'e', name: 'TV shows')], isAdult: (_) => false);
    final first = await repo().browse(kind: MediaKind.movie, categoryId: 'e', limit: 10);
    expect(first.items, isEmpty);
    expect(portal.requests, ['movie:e:p1']);
    final restarted = repo();
    expect((await restarted.getCategories(MediaKind.movie)).map((c) => c.id), ['c']);
    await restarted.browse(kind: MediaKind.movie, categoryId: 'e', limit: 10);
    expect(portal.requests, ['movie:e:p1']); // not asked again
    final later = PanelCatalogRepository(store: store, panelId: 'p', adapter: () async => portal,
        clock: () => now.add(const Duration(hours: 25)));
    expect((await later.getCategories(MediaKind.movie)).map((c) => c.id), ['c', 'e']);
    await later.browse(kind: MediaKind.movie, categoryId: 'e', limit: 10);
    expect(portal.requests, ['movie:e:p1', 'movie:e:p1']);
  });

  test('full download off: the background sync takes page 1 of a paged category, not every page', () async {
    final s = CatalogSyncer(store: store, clock: () => now,
        policy: const SyncPolicy(gap: Duration.zero, failureBackoff: Duration.zero, fullDownload: false));
    await s.sync('p', portal);
    expect(portal.requests, ['movie:c:p1']);
  });

  group('full download (in the app, on the device)', () {
    const policy = SyncPolicy(gap: Duration.zero, failureBackoff: Duration.zero, resyncGap: Duration.zero);

    test('every page of every category ends up in the local catalog; items counted as they arrive', () async {
      final s = CatalogSyncer(store: store, clock: () => now, policy: policy);
      final seen = <int>[];
      s.progress.addListener(() => seen.add(s.progress.value['p']?.items ?? 0));
      final r = await s.sync('p', portal);
      expect(r.phase, SyncPhase.done);
      expect(portal.requests, ['movie:c:p1', 'movie:c:p1', 'movie:c:p2', 'movie:c:p3']); // warm-up, then all pages
      expect(await store.movies('p', categoryId: 'c', limit: 100), hasLength(30));
      expect(seen.toSet().length, greaterThan(3)); // the count climbs page by page
      // Fresh: the next run asks nothing.
      portal.requests.clear();
      await CatalogSyncer(store: store, clock: () => now, policy: policy).sync('p', portal);
      expect(portal.requests, isEmpty);
    });

    test('a refresh never empties the category; titles the panel dropped are removed at the end', () async {
      await store.saveMovies('p', 'c', [
        ProviderMovie(id: 'gone', name: 'Gone', stream: const StreamRef(kind: MediaKind.movie, id: 'gone'), categoryId: 'c'),
      ]);
      final s = CatalogSyncer(store: store, clock: () => now, policy: policy);
      await s.sync('p', portal, force: true);
      final ids = (await store.movies('p', categoryId: 'c', limit: 100)).map((r) => r.$1.id).toSet();
      expect(ids, hasLength(30));
      expect(ids, isNot(contains('gone')));
    });

    test('pruneCategoryItems keeps the listed ids only', () async {
      await store.saveMovies('p', 'c', [
        for (final id in ['a', 'b', 'c'])
          ProviderMovie(id: id, name: id, stream: StreamRef(kind: MediaKind.movie, id: id), categoryId: 'c'),
      ]);
      expect(await store.pruneCategoryItems('p', CatalogKind.movie, 'c', {'a', 'c'}), 1);
      expect((await store.movies('p', categoryId: 'c')).map((r) => r.$1.id).toSet(), {'a', 'c'});
    });
  });

  group('stalker picture urls', () {
    final portal = Uri.parse('http://portal.example/stalker_portal/c/');
    test('bare logo file names go to the logo folder', () {
      expect(StalkerAdapter.absUrl('123.png', portal, logo: true), 'http://portal.example/stalker_portal/misc/logos/320/123.png');
      expect(StalkerAdapter.absUrl('misc/logos/240/1.png', portal, logo: true), 'http://portal.example/stalker_portal/misc/logos/240/1.png');
      expect(StalkerAdapter.absUrl('/x/1.png', portal, logo: true), 'http://portal.example/x/1.png');
      expect(StalkerAdapter.absUrl('https://cdn.example/1.png', portal, logo: true), 'https://cdn.example/1.png');
      expect(StalkerAdapter.absUrl('', portal, logo: true), isNull);
    });
  });
}
