import 'dart:convert';

import 'package:data/data.dart';
import 'package:flutter_test/flutter_test.dart';

String b64(String s) => base64.encode(utf8.encode(s));

void main() {
  final now = DateTime.utc(2026, 12, 4, 20);
  int sec(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;

  group('Xtream catch-up', () {
    test('day table: recorded flag, start text becomes the timeshift start', () {
      final raw = {
        'epg_listings': [
          {
            'title': b64('Match'),
            'start': '2026-12-04 17:00:00',
            'start_timestamp': sec(DateTime.utc(2026, 12, 4, 16)),
            'stop_timestamp': sec(DateTime.utc(2026, 12, 4, 18)),
            'has_archive': 1,
          },
          {
            'title': b64('News'),
            'start': '2026-12-04 21:00:00',
            'start_timestamp': sec(DateTime.utc(2026, 12, 4, 20)),
            'stop_timestamp': sec(DateTime.utc(2026, 12, 4, 21)),
            'has_archive': 0,
          },
        ],
      };
      final l = XtreamAdapter.parseDataTable(raw, now: now);
      expect(l.map((e) => e.title), ['Match', 'News']);
      expect(l[0].archived, isTrue);
      expect(l[0].ref, '2026-12-04:17-00');
      expect(l[1].archived, isFalse); // still on air
    });

    test('no flag from the panel: recorded when inside the channel archive window', () {
      final raw = {
        'epg_listings': [
          {'title': 'Old', 'start_timestamp': sec(DateTime.utc(2026, 11, 20)), 'stop_timestamp': sec(DateTime.utc(2026, 11, 20, 1))},
          {'title': 'Recent', 'start_timestamp': sec(DateTime.utc(2026, 12, 3)), 'stop_timestamp': sec(DateTime.utc(2026, 12, 3, 1))},
        ],
      };
      final l = XtreamAdapter.parseDataTable(raw, catchupDays: 3, now: now);
      expect(l.map((e) => e.archived), [false, true]);
    });

    test('timeshift link: minutes, start, stream id; credentials only in the link', () {
      final a = XtreamAdapter(const XtreamCredentials(server: 'http://panel.example:8080', username: 'u', password: 'p'));
      final p = EpgEntry(
          title: 'Match', start: DateTime.utc(2026, 12, 4, 16), end: DateTime.utc(2026, 12, 4, 17, 30), ref: '2026-12-04:17-00');
      expect(a.catchupUri('42', p).toString(), 'http://panel.example:8080/timeshift/u/p/90/2026-12-04:17-00/42.ts');
      a.dispose();
    });
  });

  group('Stalker catch-up', () {
    test('day table: mark_archive + programme id', () {
      final l = StalkerAdapter.parseDataTable([
        {
          'id': '9001',
          'name': 'Film',
          'start_timestamp': sec(DateTime.utc(2026, 12, 4, 10)),
          'stop_timestamp': sec(DateTime.utc(2026, 12, 4, 12)),
          'mark_archive': 1,
        },
        {
          'id': '9002',
          'name': 'Later',
          'start_timestamp': sec(DateTime.utc(2026, 12, 4, 22)),
          'stop_timestamp': sec(DateTime.utc(2026, 12, 4, 23)),
          'mark_archive': 1,
        },
        {'id': '9003', 'name': 'Broken', 'start_timestamp': 0, 'stop_timestamp': 0},
      ], now: now);
      expect(l.map((e) => e.ref), ['9001', '9002']);
      expect(l.map((e) => e.archived), [true, false]); // not ended yet → not watchable
    });
  });

  test('Stalker archive length is in hours', () {
    expect(StalkerAdapter.archiveDays(72), 3);
    expect(StalkerAdapter.archiveDays('24'), 1);
    expect(StalkerAdapter.archiveDays(25), 2);
    expect(StalkerAdapter.archiveDays(null), 0);
  });
}
