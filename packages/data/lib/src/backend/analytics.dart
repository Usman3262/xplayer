// 10.1 analytics payloads. Bad rows are dropped; invalid data never throws.

import '../remote/json_read.dart';
import 'json_util.dart';

const analyticsEvents = {'app_open', 'play', 'error'};
const analyticsKinds = {'movie', 'series', 'live', 'episode'};
const analyticsPanels = {'xtream', 'm3u', 'stalker'};

/// One event ready to send. Unknown fields are left out.
Map<String, Object?>? analyticsEvent({
  required String event,
  String? kind,
  String? panel,
  String? title,
  int? tmdbId,
  String? itemId,
  String? error,
  DateTime? at,
}) {
  if (!analyticsEvents.contains(event)) return null;
  final cleanTitle = _cleanTitle(title);
  final cleanItem = _cleanItem(itemId);
  return {
    'e': event,
    't': (at ?? DateTime.now().toUtc()).toIso8601String(),
    if (kind != null && analyticsKinds.contains(kind)) 'kind': kind,
    if (panel != null && analyticsPanels.contains(panel)) 'panel': panel,
    'title': ?cleanTitle,
    if (tmdbId != null && tmdbId > 0) 'tmdb': tmdbId,
    'item': ?cleanItem,
    if (error != null && error.trim().isNotEmpty) 'error': _cleanError(error),
  };
}

class WatchStatTitle {
  const WatchStatTitle({
    required this.kind,
    required this.title,
    required this.plays,
    this.tmdbId,
    this.panelItemId,
  });

  final String kind;
  final String title;
  final int plays;
  final int? tmdbId;
  final String? panelItemId;
}

/// Parses `get_watch_stats`. Junk rows are skipped.
List<WatchStatTitle> parseWatchStats(Object? json) {
  final rows = json is List ? json : const [];
  final out = <WatchStatTitle>[];
  for (final row in rows) {
    final m = jsonMap(row);
    final kind = jsonStr(m['kind']);
    final title = _cleanTitle(jsonStr(m['title']));
    if (kind == null || !const {'movie', 'series', 'live'}.contains(kind) || title == null) continue;
    out.add(WatchStatTitle(
      kind: kind,
      title: title,
      plays: jsonInt(m['plays']) ?? 0,
      tmdbId: jsonInt(m['tmdb_id']),
      panelItemId: _cleanItem(jsonStr(m['panel_item_id'])),
    ));
  }
  return out;
}

String? _cleanTitle(String? title) {
  if (title == null) return null;
  final t = title.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (t.length < 2 || t.length > 200) return t.length > 200 ? t.substring(0, 200) : null;
  if (RegExp(r'https?://', caseSensitive: false).hasMatch(t)) return null;
  return t;
}

String? _cleanItem(String? item) {
  if (item == null) return null;
  final t = item.trim();
  if (t.isEmpty || t.length > 80) return null;
  if (RegExp(r'https?://', caseSensitive: false).hasMatch(t)) return null;
  return t;
}

String _cleanError(String error) {
  final t = error.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]+'), '');
  return t.isEmpty ? 'other' : (t.length > 40 ? t.substring(0, 40) : t);
}
