// Opt-in live probe: movie link order on the user's Stalker portal.
import 'package:data/data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/live_panel.dart';

void main() {
  final creds = liveStalker();
  test('PROBE stream4k: movie links, first vs later titles', () async {
    SharedPreferences.setMockInitialValues({});
    final lines = <String>[];
    Diag.remoteSink = (tag, msg) => lines.add('$tag $msg');
    final a = StalkerAdapter(creds!);
    await a.authenticate();
    final cats = await a.movieCategories();
    final page = await a.moviesPage(cats.firstWhere((c) => !c.adult).id, 0);
    for (final m in page.items.take(4)) {
      final before = lines.where((l) => l.contains('nothing_to_play')).length;
      final sw = Stopwatch()..start();
      try {
        final s = await a.resolveStream(m.stream);
        print('movie ${m.id}: ${sw.elapsedMilliseconds} ms, .${s.url.path.split('.').last}, '
            'failed create_link ${lines.where((l) => l.contains('nothing_to_play')).length - before}');
      } catch (e) {
        print('movie ${m.id}: FAILED $e');
      }
    }
    print(lines.where((l) => l.contains('tried first')).join('\n'));
    a.dispose();
  }, skip: creds == null ? liveSkip : null, timeout: const Timeout(Duration(minutes: 3)));
}
