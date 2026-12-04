import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// An adapter that fails every call: details must come from the phone.
class _Offline implements ProviderAdapter {
  int calls = 0;
  @override
  Future<ProviderMovieDetails> movieDetails(String movieId) async {
    calls++;
    throw const ProviderFailure(ProviderFailureKind.badResponse, 'movie not loaded');
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late CatalogStore store;
  setUp(() => store = CatalogStore(CatalogDb(NativeDatabase.memory())));
  tearDown(() => store.close());

  ProviderMovie mv(String id, {ProviderMovieInfo? info}) =>
      ProviderMovie(id: id, name: 'M $id', stream: StreamRef(kind: MediaKind.movie, id: id), categoryId: 'c', info: info);

  test('list details are stored with the title and come back for that title only', () async {
    await store.saveMovies('p', 'c', [
      mv('a', info: const ProviderMovieInfo(plot: 'A plot', genres: ['Drama'], cast: 'X, Y', director: 'Z', durationSec: 5400)),
      mv('b'),
    ]);
    final a = (await store.movie('p', 'a'))!.info!;
    expect(a.plot, 'A plot');
    expect(a.genres, ['Drama']);
    expect(a.cast, 'X, Y');
    expect(a.director, 'Z');
    expect(a.durationSec, 5400);
    expect((await store.movie('p', 'b'))!.info, isNull);
  });

  test('details page after a restart: from the phone, no panel request (Stalker)', () async {
    await store.saveMovies('p', 'c', [mv('a', info: const ProviderMovieInfo(plot: 'Stored plot', durationSec: 600))]);
    final adapter = _Offline();
    final repo = PanelCatalogRepository(store: store, panelId: 'p', adapter: () async => adapter);
    final info = await repo.movieInfo('a');
    expect(info?.plot, 'Stored plot');
    expect(info?.durationSec, 600);
    expect(adapter.calls, 0);
  });

  test('Stalker list rows carry plot, cast, genres and runtime', () {
    final m = StalkerAdapter.parseMovie({
      'id': '7',
      'name': 'Film',
      'description': 'About',
      'actors': 'A, B',
      'director': 'D',
      'genres_str': 'Action, Drama',
      'time': '95',
    })!;
    expect(m.info?.plot, 'About');
    expect(m.info?.genres, ['Action', 'Drama']);
    expect(m.info?.durationSec, 95 * 60);
    expect(StalkerAdapter.parseMovie({'id': '8', 'name': 'Bare'})!.info, isNull);
  });
}
