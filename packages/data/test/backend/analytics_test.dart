import 'package:data/data.dart';
import 'package:test/test.dart';

void main() {
  test('builds a play event and drops a stream URL title', () {
    final ok = analyticsEvent(
      event: 'play',
      kind: 'movie',
      panel: 'xtream',
      title: '  Dune  ',
      itemId: '42',
    );
    expect(ok, isNotNull);
    expect(ok!['title'], 'Dune');
    expect(ok['item'], '42');
    expect(analyticsEvent(event: 'play', kind: 'movie', title: 'http://panel/stream'), isNotNull);
    expect(analyticsEvent(event: 'play', kind: 'movie', title: 'http://panel/stream')!['title'], isNull);
    expect(analyticsEvent(event: 'nope'), isNull);
  });

  test('parses watch stats and skips junk', () {
    final rows = parseWatchStats([
      {'kind': 'movie', 'title': 'Dune', 'plays': 4, 'tmdb_id': 438631, 'panel_item_id': '9'},
      {'kind': 'movie', 'title': 'x'},
      {'kind': 'ad', 'title': 'Nope', 'plays': 1},
      'bad',
    ]);
    expect(rows, hasLength(1));
    expect(rows.single.title, 'Dune');
    expect(rows.single.plays, 4);
    expect(rows.single.tmdbId, 438631);
  });
}
