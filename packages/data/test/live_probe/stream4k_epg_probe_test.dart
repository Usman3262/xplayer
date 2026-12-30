// Opt-in live probe (not part of the normal suite: needs XPLAYER_LIVE_TESTS=1).
import 'package:data/data.dart';
import 'package:flutter_test/flutter_test.dart';

import '../providers/live_panel.dart';

void main() {
  final creds = liveStalker();
  test('PROBE stream4k: channels with guide / archive', () async {
    final a = StalkerAdapter(creds!);
    final acc = await a.authenticate();
    print('login: ${acc.status} expires ${acc.expiresAt}');
    final cats = await a.liveCategories();
    print('live categories: ${cats.length}');
    final all = await a.liveChannels();
    final withEpgId = all.where((c) => c.epgId != null).length;
    final withArchive = all.where((c) => c.catchupDays > 0).length;
    print('channels: ${all.length}, with xmltv id: $withEpgId, with archive: $withArchive');
    final sample = [...all.where((c) => c.catchupDays > 0).take(4), ...all.where((c) => c.catchupDays == 0).take(4)];
    for (final c in sample) {
      final s = await a.shortEpg(c, limit: 3);
      List<EpgEntry> day = const [];
      try { day = await a.dayGuide(c, DateTime.now()); } catch (e) { print('  dayGuide error ${e.runtimeType}'); }
      print('  ch ${c.id} "${c.name}" archive=${c.catchupDays}d epgId=${c.epgId != null} short=${s.length} '
          'day=${day.length} recorded=${day.where((e) => e.archived).length} '
          'now="${s.isEmpty ? '' : s.first.title}"');
    }
    final arch = all.where((c) => c.catchupDays > 0).firstOrNull;
    if (arch != null) {
      final day = await a.dayGuide(arch, DateTime.now());
      final rec = day.where((e) => e.archived && e.end.isBefore(DateTime.now())).lastOrNull;
      if (rec != null) {
        final link = await a.resolveCatchup(arch, rec);
        print('catch-up link host ${link.url.host} ext ${link.url.path.split('.').last}');
      }
      final live = await a.resolveStream(arch.stream);
      print('live link host ${live.url.host} ext ${live.url.path.split('.').last}');
    }
    a.dispose();
  }, skip: creds == null ? liveSkip : null, timeout: const Timeout(Duration(minutes: 5)));
}
