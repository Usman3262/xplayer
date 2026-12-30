import 'dart:async';
import 'dart:convert';

import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:shared_preferences/shared_preferences.dart';

import '../../backend/json_util.dart';
import '../../diag/diag.dart';
import '../../remote/json_read.dart';
import '../provider_adapter.dart';
import '../provider_http.dart';
import '../provider_models.dart';

/// Stalker / Ministra portals ("MAG", login = portal URL + MAC).
/// Notes: docs/PROVIDER_PROTOCOLS.md §3. Measured on a real portal 2026-11-15:
/// endpoint `/portal.php`, 14 items per page, expiry in `account_info.phone`,
/// live `create_link` needs the `ffmpeg http://localhost/ch/{id}_` form,
/// series → seasons (`id:season`) whose `series` list holds episode numbers.
///
/// The MAC is a value sent in a cookie — not the device's network MAC — so a
/// line keeps working on any Wi-Fi / mobile data.
class StalkerAdapter implements ProviderAdapter, PagedLists, CatchupSource {
  StalkerAdapter(
    this.credentials, {
    ProviderHttp? http,
    this.timezone = 'UTC',
    this.allPagesLimit = 30,
    DateTime Function()? clock,
  })  : _http = http ?? ProviderHttp(),
        _clock = clock ?? DateTime.now {
    final portal = credentials.portalUri;
    final mac = credentials.normalizedMac;
    if (portal == null) throw const ProviderFailure(ProviderFailureKind.invalidInput, 'portal');
    if (mac == null) throw const ProviderFailure(ProviderFailureKind.invalidInput, 'mac');
    _portal = portal;
    _mac = mac;
  }

  static void register({ProviderLimits limits = const ProviderLimits(), String timezone = 'UTC'}) {
    ProviderAdapterFactory.register(
      ProviderKind.stalker,
      (c) => StalkerAdapter(c as StalkerCredentials, http: ProviderHttp(limits: limits), timezone: timezone),
    );
  }

  final StalkerCredentials credentials;

  /// IANA zone sent to the portal (EPG times, some expiry texts).
  final String timezone;

  /// "All" lists (no category) are capped to this many pages (14 items
  /// each): big portals have tens of thousands of items. Browse by category.
  final int allPagesLimit;

  final ProviderHttp _http;
  final DateTime Function() _clock;
  late final Uri _portal;
  late final String _mac;

  Uri? _api;
  String? _token;

  /// Items seen in lists, for details without another request.
  final _vod = <String, Map<String, dynamic>>{};

  static const _ua =
      'Mozilla/5.0 (QtEmbedded; U; Linux; C) AppleWebKit/533.3 (KHTML, like Gecko) MAG200 stbapp ver: 2 rev: 250 Safari/533.3';

  @override
  ProviderKind get kind => ProviderKind.stalker;

  @override
  ProviderCapabilities get capabilities => const ProviderCapabilities(
        live: true,
        movies: true,
        series: true,
        epg: true,
        catchup: true,
        linksExpire: true,
        // Pages of 14 items and a slow, huge get_all_channels (timed out on the
        // user's portal, 2026-11-15) → like the panel's own web player:
        // category lists at once, a category's items when it is opened.
        lists: {
          MediaKind.live: ListStrategy.onDemand,
          MediaKind.movie: ListStrategy.onDemand,
          MediaKind.series: ListStrategy.onDemand,
        },
      );

  Map<String, String> get _headers => {
        'User-Agent': _ua,
        'X-User-Agent': 'Model: MAG250; Link: WiFi',
        'Referer': _portal.toString().endsWith('/') ? '$_portal' : '$_portal/',
        'Cookie': 'mac=${Uri.encodeComponent(_mac)}; stb_lang=en; timezone=${Uri.encodeComponent(timezone)}',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  /// Where the API lives, most likely first. `…/c/` is the web UI.
  List<Uri> get endpointCandidates {
    var path = _portal.path;
    while (path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    if (path.endsWith('/c')) path = path.substring(0, path.length - 2);
    final root = _portal.replace(path: '');
    final out = <Uri>[
      _portal.replace(path: '$path/portal.php'),
      _portal.replace(path: '$path/server/load.php'),
      root.replace(path: '/stalker_portal/server/load.php'),
      root.replace(path: '/portal.php'),
    ];
    final seen = <String>{};
    return [for (final u in out) if (seen.add('$u')) u];
  }

  // ── Session ──────────────────────────────────────────────────────────────

  Future<Object?> _get(Uri api, Map<String, String> params, {bool auth = false, bool priority = false}) async {
    final text = await _http.getText(
      api.replace(queryParameters: {...params, 'JsHttpRequest': '1-xml'}),
      headers: _headers,
      auth: auth,
      priority: priority,
      wholeList: params['action'] == 'get_all_channels',
    );
    if (text.contains('Authorization failed')) {
      throw const ProviderFailure(ProviderFailureKind.unauthorized, 'token');
    }
    final body = await _http.decodeJson(text);
    return body is Map ? body['js'] : null;
  }

  /// Prefs key of the API address that answered last time (per portal; the
  /// portal address hash, never the MAC). Each start used to try two wrong
  /// paths first (404s) — on a rate-limited portal that is 3 requests per try.
  String get _apiKey => '$_filesFirstKey.api';

  Future<Uri?> _savedApi() async {
    try {
      final v = (await SharedPreferences.getInstance()).getString(_apiKey);
      final u = v == null ? null : Uri.tryParse(v);
      return u != null && endpointCandidates.any((c) => '$c' == '$u') ? u : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _handshake() async {
    ProviderFailure? last;
    final saved = _api == null ? await _savedApi() : null;
    final candidates = _api != null
        ? [_api!]
        : [if (saved != null) saved, for (final c in endpointCandidates) if ('$c' != '$saved') c];
    for (final api in candidates) {
      try {
        _token = null;
        final js = jsonMap(await _get(api, {'type': 'stb', 'action': 'handshake', 'token': ''}, auth: true));
        final token = jsonStr(js['token'])?.trim();
        if (token != null && token.isNotEmpty) {
          Diag.panel('stalker endpoint ${Diag.panelUrl(api)} → handshake OK');
          _api = api;
          _token = token;
          if ('$api' != '$saved') {
            unawaited(() async {
              try {
                await (await SharedPreferences.getInstance()).setString(_apiKey, '$api');
              } catch (_) {}
            }());
          }
          return;
        }
        Diag.panel('stalker endpoint ${Diag.panelUrl(api)} → no token in reply');
      } on ProviderFailure catch (f) {
        Diag.panel('stalker endpoint ${Diag.panelUrl(api)} → ${f.kind.name}, trying next');
        last = f;
        // Wrong path answers 404/HTML: try the next one. Network errors,
        // timeouts and "too many requests" / "banned" are about the portal
        // itself, not the path: stop (trying more paths only extended a
        // Cloudflare rate limit, device log 30 Dec).
        if (f.kind == ProviderFailureKind.network ||
            f.kind == ProviderFailureKind.timeout ||
            f.kind == ProviderFailureKind.rateLimited ||
            f.kind == ProviderFailureKind.banned) {
          rethrow;
        }
      }
    }
    throw last ?? const ProviderFailure(ProviderFailureKind.badResponse, 'no portal endpoint');
  }

  Future<Map<String, dynamic>> _profile() async => jsonMap(await _get(_api!, {
        'type': 'stb',
        'action': 'get_profile',
        'hd': '1',
        'stb_type': 'MAG250',
        'auth_second_step': '1',
      }, auth: true));

  /// Calls the API; on an expired token, handshakes again once and retries.
  Future<Object?> _call(Map<String, String> params, {bool priority = false}) async {
    if (_token == null) await _login();
    final used = _token;
    try {
      return await _get(_api!, params, priority: priority);
    } on ProviderFailure catch (f) {
      if (f.kind != ProviderFailureKind.unauthorized) rethrow;
      // Session expired: one new login for all requests that hit it (4 at
      // once logged in 4 times, device log 4 Dec); a request whose token
      // was already replaced just retries.
      if (_token == used) {
        _noteSessionLost();
        await _login();
      }
      return _get(_api!, params, priority: priority);
    }
  }

  /// The portal's parental password (`parent_password`, set on the panel
  /// for the account) — the adult PIN, as on a MAG box. Null until login.
  String? get parentalPin => _parentalPin;
  String? _parentalPin;

  Future<Map<String, dynamic>>? _loginRunning;

  Future<Map<String, dynamic>> _login() =>
      _loginRunning ??= _doLogin().whenComplete(() => _loginRunning = null);

  // ── Login limits (device log 30 Dec: 5 logins in 60 s → Cloudflare 429) ──
  //
  // Portals allow one session per MAC. Another device (or a second app) on
  // the same MAC throws our session out; logging straight back in throws
  // theirs out, and the two keep logging in until the portal blocks the
  // network. Two lost sessions within 2 minutes ⇒ "MAC in use elsewhere":
  // no login for 2 minutes. Any portal: at most 3 logins a minute.
  static const macInUseDetail = 'mac in use';
  final _sessionLost = <DateTime>[];
  final _logins = <DateTime>[];
  DateTime? _holdLoginsUntil;

  void _noteSessionLost() {
    final now = ProviderHttp.clock();
    _sessionLost
      ..removeWhere((t) => now.difference(t) > const Duration(minutes: 2))
      ..add(now);
    if (_sessionLost.length >= 2) {
      _holdLoginsUntil = now.add(const Duration(minutes: 2));
      _sessionLost.clear();
      Diag.panel('stalker: session thrown out twice in 2 min — this MAC is in use on another device; '
          'no login for 2 min');
    }
  }

  void _checkLoginAllowed() {
    final now = ProviderHttp.clock();
    final hold = _holdLoginsUntil;
    if (hold != null && now.isBefore(hold)) {
      throw const ProviderFailure(ProviderFailureKind.unauthorized, macInUseDetail);
    }
    _logins.removeWhere((t) => now.difference(t) > const Duration(minutes: 1));
    if (_logins.length >= 3) {
      Diag.panel('stalker: 3 logins in the last minute — waiting before the next one');
      throw const ProviderFailure(ProviderFailureKind.rateLimited, 'login limit (3 a minute)');
    }
    _logins.add(now);
  }

  Future<Map<String, dynamic>> _doLogin() async {
    _checkLoginAllowed();
    await _handshake();
    final p = await _profile();
    final pin = jsonStr(p['parent_password'])?.trim();
    _parentalPin = (pin == null || pin.isEmpty) ? null : pin;
    Diag.panel('stalker profile: status=${p['status']}, blocked=${p['blocked']}, has id ${p['id'] != null}');
    checkProfile(p);
    return p;
  }

  /// MAC refused / blocked → failure. Portals use `status` 0 = OK.
  static void checkProfile(Map<String, dynamic> p) {
    if (p.isEmpty) throw const ProviderFailure(ProviderFailureKind.unauthorized, 'no profile');
    if (jsonBool(p['blocked']) == true) throw const ProviderFailure(ProviderFailureKind.banned, 'blocked');
    final status = jsonInt(p['status']) ?? 0;
    if (status != 0) throw ProviderFailure(ProviderFailureKind.unauthorized, 'status $status');
  }

  @override
  Future<ProviderAccount> authenticate() async {
    final profile = await _login();
    Map<String, dynamic> info = const {};
    try {
      info = jsonMap(await _get(_api!, {'type': 'account_info', 'action': 'get_main_info'}));
    } on ProviderFailure {
      // Not every portal has account_info; the profile is enough to connect.
    }
    final expires = parseExpiry(info, profile, now: _clock());
    if (expires != null && expires.isBefore(_clock())) {
      throw const ProviderFailure(ProviderFailureKind.expired, 'expired');
    }
    return ProviderAccount(status: ConnectionStatus.active, expiresAt: expires, serverTimezone: timezone);
  }

  /// Expiry lives in different fields per portal: `phone` ("November 16,
  /// 2026, 9:29 am"), `end_date`, or the profile's billing dates.
  ///
  /// Dotted dates like "12.07.2026" are ambiguous (day.month or month.day —
  /// stream4k sends month.day). Such a value only wins when no other field
  /// gives an unambiguous date; then a "(3 days)" hint picks the reading,
  /// else day.month as before.
  static DateTime? parseExpiry(Map<String, dynamic> info, Map<String, dynamic> profile, {DateTime? now}) {
    String? ambiguous;
    for (final v in [info['end_date'], info['phone'], profile['expire_billing_date'], profile['tariff_expired_date']]) {
      final s = jsonStr(v);
      final d = _parseLooseDate(s);
      if (d == null) continue;
      if (_ambiguousDmy(s!) == null) return d;
      ambiguous ??= s;
    }
    if (ambiguous == null) return null;
    final (dmy, mdy) = _ambiguousDmy(ambiguous)!;
    final days = RegExp(r'\((\d+)\s*day', caseSensitive: false).firstMatch(ambiguous);
    if (days != null) {
      final target = (now ?? DateTime.now()).add(Duration(days: int.parse(days.group(1)!)));
      return (mdy.difference(target).abs() < dmy.difference(target).abs()) ? mdy : dmy;
    }
    return dmy;
  }

  /// "a.b.yyyy" where both a and b could be the month (and differ) →
  /// (day.month reading, month.day reading); otherwise null.
  static (DateTime, DateTime)? _ambiguousDmy(String s) {
    final m = RegExp(r'^(\d{1,2})[./-](\d{1,2})[./-](\d{4})').firstMatch(s.trim());
    if (m == null) return null;
    final a = int.parse(m.group(1)!), b = int.parse(m.group(2)!), y = int.parse(m.group(3)!);
    if (a > 12 || b > 12 || a == b) return null;
    return (DateTime(y, b, a), DateTime(y, a, b));
  }

  // ── Categories & lists ───────────────────────────────────────────────────

  List<ProviderCategory> _cats(Object? raw) => [
        for (final c in jsonMapList(raw))
          if (_id(c['id']) case final id? when id != '*')
            ProviderCategory(id: id, name: (jsonStr(c['title']) ?? '').trim(), adult: jsonBool(c['censored']) ?? false),
      ];

  @override
  Future<List<ProviderCategory>> liveCategories() async =>
      _cats(await _call({'type': 'itv', 'action': 'get_genres'}));

  @override
  Future<List<ProviderCategory>> movieCategories() async =>
      _cats(await _call({'type': 'vod', 'action': 'get_categories'}));

  @override
  Future<List<ProviderCategory>> seriesCategories() async {
    final own = _cats(await _call({'type': 'series', 'action': 'get_categories'}));
    _seriesInVod = own.isEmpty;
    if (own.isNotEmpty) return own; // portal with its own series section (most portals)
    // Older Ministra portals keep series inside the movie categories
    // (entries with is_series = 1): the same categories, series only.
    Diag.event('PANEL', 'stalker: no series section on this portal → series are read from the movie categories');
    return movieCategories();
  }

  /// null = not checked yet; true = series live inside the VOD lists.
  bool? _seriesInVod;

  Future<bool> _seriesFromVod() async {
    if (_seriesInVod == null) await seriesCategories();
    return _seriesInVod ?? false;
  }

  /// A series entry of a VOD list → its seasons / episodes (the entry
  /// carries `cmd` and the episode numbers in `series`).
  ProviderSeriesDetails? _vodSeriesDetails(Map<String, dynamic> raw) {
    final s = parseSeries(raw, portal: _portal);
    if (s == null || _nonEmpty(raw['cmd']) == null || raw['series'] is! List || (raw['series'] as List).isEmpty) return null;
    // One entry = one season; its title ("Dune 2", "24") is not a season.
    return parseSeasons([{...raw, 'name': ''}], s.id, s);
  }

  /// Page 1, then the remaining pages in parallel (ProviderHttp caps it).
  Future<List<Map<String, dynamic>>> _paged(Map<String, String> params, {int? maxPages, bool priority = false}) async {
    final first = jsonMap(await _call({...params, 'p': '1'}, priority: priority));
    final items = [...jsonMapList(first['data'])];
    final total = jsonInt(first['total_items']) ?? items.length;
    final per = jsonInt(first['max_page_items']) ?? (items.isEmpty ? 1 : items.length);
    var pages = per <= 0 ? 1 : (total / per).ceil();
    if (maxPages != null && pages > maxPages) pages = maxPages;
    // One page after another: firing every page at once (~100 requests for
    // a big category) made portals answer HTTP 429.
    for (var p = 2; p <= pages; p++) {
      items.addAll(jsonMapList(jsonMap(await _call({...params, 'p': '$p'}, priority: priority))['data']));
    }
    return items;
  }

  /// One page (the user is waiting: priority lane; the background full
  /// download asks with [priority] false).
  Future<(List<Map<String, dynamic>>, int)> _onePage(Map<String, String> params, int page, {bool priority = true}) async {
    final js = jsonMap(await _call({...params, 'p': '$page'}, priority: priority));
    final items = jsonMapList(js['data']);
    final total = jsonInt(js['total_items']) ?? items.length;
    final per = jsonInt(js['max_page_items']) ?? (items.isEmpty ? 1 : items.length);
    final pages = per <= 0 || total <= 0 ? 1 : (total / per).ceil();
    return (items, pages < page ? page : pages);
  }

  @override
  Future<ProviderPage<ProviderChannel>> liveChannelsPage(String categoryId, int page, {bool priority = true}) async {
    final (raw, pages) = await _onePage({'type': 'itv', 'action': 'get_ordered_list', 'genre': categoryId, 'sortby': 'number'}, page,
        priority: priority);
    _logLogoShape(raw);
    return ProviderPage(parseChannels(raw, portal: _portal), page: page, pages: pages);
  }

  /// Series-inside-VOD portals: Movies and Series read the SAME pages
  /// (movie entries vs series entries). A page read for one tab is kept a
  /// few minutes for the other: half the requests (stream4k, 24 Nov log:
  /// ~70 category pages in 15 s).
  final _vodPages = <String, (DateTime, List<Map<String, dynamic>>, int)>{};
  static const _vodPageKeep = Duration(minutes: 10);

  Future<(List<Map<String, dynamic>>, int)> _vodPage(String categoryId, int page, {bool priority = true}) async {
    final key = '$categoryId|$page';
    final hit = _vodPages[key];
    if (_seriesInVod == true && hit != null && _clock().difference(hit.$1) < _vodPageKeep) return (hit.$2, hit.$3);
    final r = await _onePage({'type': 'vod', 'action': 'get_ordered_list', 'category': categoryId, 'sortby': 'added'}, page,
        priority: priority);
    if (_seriesInVod == true) {
      if (_vodPages.length >= 300) _vodPages.remove(_vodPages.keys.first);
      _vodPages[key] = (_clock(), r.$1, r.$2);
    }
    return r;
  }

  @override
  Future<ProviderPage<ProviderMovie>> moviesPage(String categoryId, int page, {bool priority = true}) async {
    final (raw, pages) = await _vodPage(categoryId, page, priority: priority);
    final movies = _movies(raw);
    // Series-inside-VOD portals only: a page of series only = a series
    // category; don't page through it under Movies. Other portals: as before.
    final stop = _seriesInVod == true && movies.isEmpty && raw.isNotEmpty;
    return ProviderPage(movies, page: page, pages: stop ? page : pages);
  }

  @override
  Future<ProviderPage<ProviderSeries>> seriesPage(String categoryId, int page, {bool priority = true}) async {
    if (await _seriesFromVod()) {
      final (raw, pages) = await _vodPage(categoryId, page, priority: priority);
      final entries = [for (final m in raw) if (jsonBool(m['is_series']) == true) m];
      // No series on this page of a movie category: stop here (portals
      // keep series together; scanning every page would hammer the panel).
      return ProviderPage(_series(entries), page: page, pages: entries.isEmpty ? page : pages,
          details: [for (final m in entries) ?_vodSeriesDetails(m)]);
    }
    final (raw, pages) = await _onePage({'type': 'series', 'action': 'get_ordered_list', 'category': categoryId, 'sortby': 'added'}, page,
        priority: priority);
    return ProviderPage(_series(raw), page: page, pages: pages);
  }

  @override
  Future<List<ProviderChannel>> liveChannels({String? categoryId, bool priority = false}) async {
    final all = categoryId == null || categoryId.isEmpty;
    final raw = all
        ? jsonMapList(jsonMap(await _call({'type': 'itv', 'action': 'get_all_channels'}, priority: priority))['data'])
        : await _paged({'type': 'itv', 'action': 'get_ordered_list', 'genre': categoryId, 'sortby': 'number'}, priority: priority);
    return parseChannels(raw, portal: _portal);
  }

  static List<ProviderChannel> parseChannels(List<Map<String, dynamic>> raw, {Uri? portal}) => [
        for (final c in raw)
          if (_id(c['id']) case final id?)
            if (!isProviderAdOrHeaderChannel(jsonStr(c['name']) ?? ''))
              ProviderChannel(
                id: id,
                name: (jsonStr(c['name']) ?? '').trim(),
                stream: StreamRef(kind: MediaKind.live, id: id, command: _nonEmpty(c['cmd'])),
                number: jsonInt(c['number']),
                logoUrl: _absUrl(c['logo'], portal, logo: true),
                categoryId: _id(c['tv_genre_id']),
                epgId: _nonEmpty(c['xmltv_id']),
                catchupDays: (jsonBool(c['archive']) ?? false) || (jsonBool(c['enable_tv_archive']) ?? false)
                    ? archiveDays(c['tv_archive_duration'])
                    : 0,
                adult: jsonBool(c['censored']) ?? false,
              ),
      ];

  @override
  Future<List<ProviderMovie>> movies({String? categoryId, bool priority = false}) async {
    final raw = await _paged(
      {'type': 'vod', 'action': 'get_ordered_list', 'category': _catOrAll(categoryId), 'sortby': 'added'},
      maxPages: _isAll(categoryId) ? allPagesLimit : null,
      priority: priority,
    );
    return _movies(raw);
  }

  List<ProviderMovie> _movies(List<Map<String, dynamic>> raw) {
    final out = <ProviderMovie>[];
    for (final m in raw) {
      if (jsonBool(m['is_series']) == true) continue;
      final mv = parseMovie(m, portal: _portal);
      if (mv == null) continue;
      _vod[mv.id] = m;
      out.add(mv);
    }
    return out;
  }

  /// [portal]: makes relative poster paths full addresses (some portals
  /// send "/stalker_portal/screenshots/…": no image showed).
  static ProviderMovie? parseMovie(Map<String, dynamic> m, {Uri? portal}) {
    final id = _id(m['id']);
    if (id == null) return null;
    final name = (jsonStr(m['name']) ?? jsonStr(m['o_name']) ?? '').trim();
    return ProviderMovie(
      id: id,
      name: name,
      stream: StreamRef(kind: MediaKind.movie, id: id, command: _nonEmpty(m['cmd'])),
      posterUrl: _absUrl(m['screenshot_uri'], portal) ?? _nonEmpty(m['screenshot_uri']),
      rating: jsonDouble(m['rating_imdb']) ?? jsonDouble(m['rating_kinopoisk']),
      year: _year(m['year']) ?? _yearInName(name),
      categoryId: _id(m['category_id']),
      addedSec: _dateSec(m['added']),
      tmdbId: _tmdb(m['tmdb_id']),
      adult: jsonBool(m['censored']) ?? false,
      info: _info(m),
    );
  }

  /// Plot / cast / runtime from the list row (stored with the title).
  static ProviderMovieInfo? _info(Map<String, dynamic> m) {
    final minutes = jsonInt(m['time']);
    final i = ProviderMovieInfo(
      plot: _nonEmpty(m['description']),
      genres: _genres(m['genres_str']),
      cast: _nonEmpty(m['actors']),
      director: _nonEmpty(m['director']),
      durationSec: (minutes == null || minutes <= 0) ? null : minutes * 60,
    );
    return i.isEmpty ? null : i;
  }

  @override
  Future<List<ProviderSeries>> series({String? categoryId, bool priority = false}) async {
    if (await _seriesFromVod()) {
      final raw = await _paged(
        {'type': 'vod', 'action': 'get_ordered_list', 'category': _catOrAll(categoryId), 'sortby': 'added'},
        maxPages: _isAll(categoryId) ? allPagesLimit : null,
        priority: priority,
      );
      return _series([for (final m in raw) if (jsonBool(m['is_series']) == true) m]);
    }
    final raw = await _paged(
      {'type': 'series', 'action': 'get_ordered_list', 'category': _catOrAll(categoryId), 'sortby': 'added'},
      maxPages: _isAll(categoryId) ? allPagesLimit : null,
      priority: priority,
    );
    return _series(raw);
  }

  List<ProviderSeries> _series(List<Map<String, dynamic>> raw) {
    final out = <ProviderSeries>[];
    for (final s in raw) {
      final p = parseSeries(s, portal: _portal);
      if (p == null) continue;
      _vod[p.id] = s;
      out.add(p);
    }
    return out;
  }

  static ProviderSeries? parseSeries(Map<String, dynamic> s, {Uri? portal}) {
    final id = _id(s['id']);
    if (id == null) return null;
    final name = (jsonStr(s['name']) ?? '').trim();
    return ProviderSeries(
      id: id,
      name: name,
      posterUrl: _absUrl(s['screenshot_uri'], portal) ?? _nonEmpty(s['screenshot_uri']),
      plot: _nonEmpty(s['description']),
      genres: _genres(s['genres_str']),
      rating: jsonDouble(s['rating_imdb']) ?? jsonDouble(s['rating_kinopoisk']),
      year: _year(s['year']) ?? _yearInName(name),
      categoryId: _id(s['category_id']),
      addedSec: _dateSec(s['added']),
      tmdbId: _tmdb(s['tmdb_id']),
      adult: jsonBool(s['censored']) ?? false,
    );
  }

  // ── Details ──────────────────────────────────────────────────────────────

  /// Stalker lists already carry the details; built from the item seen in
  /// [movies] (open a category first).
  @override
  Future<ProviderMovieDetails> movieDetails(String movieId) async {
    final m = _vod[movieId];
    if (m == null) throw const ProviderFailure(ProviderFailureKind.badResponse, 'movie not loaded');
    return parseMovieDetails(m)!;
  }

  static ProviderMovieDetails? parseMovieDetails(Map<String, dynamic> m) {
    final movie = parseMovie(m);
    if (movie == null) return null;
    final i = movie.info;
    return ProviderMovieDetails(
      movie: movie,
      plot: i?.plot,
      genres: i?.genres ?? const [],
      cast: i?.cast,
      director: i?.director,
      durationSec: i?.durationSec,
    );
  }

  /// Seasons (`movie_id`, `season_id=0`); each season lists its episode
  /// numbers in `series` and plays through its own `cmd` + episode number.
  @override
  Future<ProviderSeriesDetails> seriesDetails(String seriesId) async {
    final entry = _vod[seriesId];
    if (entry != null && jsonBool(entry['is_series']) == true) {
      final d = _vodSeriesDetails(entry);
      if (d != null) return d; // series inside the VOD lists: no request
    }
    // Series inside the VOD lists: their seasons come from the vod module.
    final vodMode = _seriesInVod == true || (entry != null && jsonBool(entry['is_series']) == true);
    final seasons = await _paged({
      'type': vodMode ? 'vod' : 'series',
      'action': 'get_ordered_list',
      'movie_id': seriesId,
      'season_id': '0',
      'episode_id': '0',
      'sortby': 'added',
    }, priority: true);
    final cached = _vod[seriesId];
    final info = (cached == null ? null : parseSeries(cached, portal: _portal)) ??
        ProviderSeries(id: seriesId, name: (jsonStr(seasons.firstOrNull?['name']) ?? '').trim());
    var d = parseSeasons(seasons, seriesId, info);
    if (vodMode && d.episodes.isEmpty && seasons.isNotEmpty) {
      // Newer Ministra: seasons carry no episode numbers, so each season's
      // episodes are asked separately (one request per season, in order).
      d = await _episodesPerSeason(seriesId, seasons, info);
    }
    if (d.episodes.isEmpty) {
      Diag.panel('stalker series $seriesId: no episodes understood: ${seasons.length} rows, '
          'fields ${seasons.firstOrNull?.keys.take(14).toList()}');
    }
    return d;
  }

  /// (series, season, episode) ids behind an episode stream id, for the
  /// files lookup when the portal says "nothing_to_play".
  final _episodeIds = <String, (String, String, String)>{};

  /// Set once the file list gave the link after the usual commands failed
  /// (newer Ministra): later titles go to the file list first, skipping
  /// create_link calls that only answer "nothing_to_play". Portals where the
  /// usual commands work never set it.
  bool _filesFirst = false;
  bool _liveClassicFirst = false;

  /// Set once a file row's own cmd answered nothing and the
  /// `/media/file_<id>.mpg` form gave the link (stream4k, device log 30 Dec:
  /// every movie paid one failing create_link ≈ 3 s). Later files try that
  /// form first.
  bool _fileIdFirst = false;
  bool _filesFirstLoaded = false;

  /// Remembered across app restarts per portal (each restart paid three
  /// failing create_link calls ≈ 8 s before the first movie played, device
  /// log 4 Dec). Key: a stable hash of the portal address, never the MAC.
  String get _filesFirstKey {
    var h = 0x811c9dc5;
    for (final c in '${_portal.host}${_portal.path}'.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xffffffff;
    }
    return 'xp.stalker.files_first.${h.toRadixString(16)}';
  }

  Future<void> _loadFilesFirst() async {
    if (_filesFirstLoaded) return;
    _filesFirstLoaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_filesFirstKey) == true) _filesFirst = true;
      if (prefs.getBool('$_filesFirstKey.live') == true) _liveClassicFirst = true;
      if (prefs.getBool('$_filesFirstKey.fileid') == true) _fileIdFirst = true;
    } catch (_) {} // tests / no plugin: learn again this session
  }

  void _learnFilesFirst() => _learn(classicLive: false);

  /// Remembers a learned link route for this portal (in memory + prefs).
  void _learn({required bool classicLive, bool fileId = false}) {
    if (fileId) {
      _fileIdFirst = true;
    } else if (classicLive) {
      _liveClassicFirst = true;
    } else {
      _filesFirst = true;
    }
    final key = fileId ? '$_filesFirstKey.fileid' : classicLive ? '$_filesFirstKey.live' : _filesFirstKey;
    unawaited(() async {
      try {
        await (await SharedPreferences.getInstance()).setBool(key, true);
      } catch (_) {}
    }());
  }

  static const _seasonsAtOnce = 3;

  Future<ProviderSeriesDetails> _episodesPerSeason(
      String seriesId, List<Map<String, dynamic>> seasons, ProviderSeries info) async {
    final episodes = <int, List<ProviderEpisode>>{};
    // Seasons a few at a time (one after another took 10 × 3 s on a slow
    // portal: past the 30 s limit, "episodes unavailable", device log 4 Dec).
    Future<void> one(int index) async {
      final s = seasons[index];
      final sid = _id(s['id']);
      if (sid == null) return;
      final season = jsonInt(s['season_number']) ?? _seasonNumber(sid, jsonStr(s['name'])) ?? index + 1;
      final rows = await _paged({
        'type': 'vod',
        'action': 'get_ordered_list',
        'movie_id': seriesId,
        'season_id': sid,
        'episode_id': '0',
      }, priority: true);
      var i = 0;
      for (final e in rows) {
        i++;
        final eid = _id(e['id']);
        if (eid == null) continue;
        final n = jsonInt(e['series_number']) ?? jsonInt(e['episode_number']) ?? i;
        final id = '$sid#$n';
        _episodeIds[id] = (seriesId, sid, eid);
        (episodes[season] ??= []).add(ProviderEpisode(
          id: id,
          seriesId: seriesId,
          season: season,
          number: n,
          title: (jsonStr(e['name']) ?? '').trim(),
          stream: StreamRef(kind: MediaKind.series, id: id, command: _nonEmpty(e['cmd'])),
          plot: _nonEmpty(e['description']),
          stillUrl: _absUrl(e['screenshot_uri'], _portal),
        ));
      }
    }

    for (var i = 0; i < seasons.length; i += _seasonsAtOnce) {
      await Future.wait([
        for (var j = i; j < i + _seasonsAtOnce && j < seasons.length; j++) one(j),
      ]);
    }
    for (final l in episodes.values) {
      l.sort((a, b) => a.number.compareTo(b.number));
    }
    return ProviderSeriesDetails(series: info, episodes: episodes);
  }

  /// Newer Ministra: the playable command sits in the title's file list.
  Future<Uri?> _linkFromFiles(String movieId, {String seasonId = '0', String episodeId = '0', String series = ''}) async {
    final files = await _paged({
      'type': 'vod',
      'action': 'get_ordered_list',
      'movie_id': movieId,
      'season_id': seasonId,
      'episode_id': episodeId,
    }, priority: true);
    for (final f in files.take(3)) {
      // File rows (newer Ministra) have no cmd: the file command is
      // "/media/file_<id>.mpg"; some portals give a direct url as well.
      final fileId = _id(f['id']);
      final own = _nonEmpty(f['cmd']);
      final byId = fileId == null ? null : '/media/file_$fileId.mpg';
      final tried = <String>{};
      for (final cmd in _fileIdFirst ? [byId, own] : [own, byId]) {
        if (cmd == null || !tried.add(cmd)) continue;
        final url = await _createLink('vod', cmd, series: series);
        if (url != null) {
          if (cmd == byId && own != null && own != byId && !_fileIdFirst) {
            _learn(classicLive: false, fileId: true);
            Diag.panel('stalker: file links use the file id form on this portal → tried first from now on');
          }
          return url;
        }
      }
      final direct = cleanLink(_nonEmpty(f['url']));
      if (direct != null && !hasEmptyStreamParam(direct)) {
        Diag.panel('stalker files of $movieId: playing the file\'s own address (${f['protocol'] ?? '?'})');
        return _http.effective(direct);
      }
    }
    Diag.panel('stalker files of $movieId: no playable file: ${files.length} rows, '
        'fields ${files.firstOrNull?.keys.take(14).toList()}');
    return null;
  }

  static ProviderSeriesDetails parseSeasons(List<Map<String, dynamic>> seasons, String seriesId, ProviderSeries series) {
    final episodes = <int, List<ProviderEpisode>>{};
    var fallbackSeason = 0;
    for (final s in seasons) {
      fallbackSeason++;
      final seasonId = _id(s['id']);
      final cmd = _nonEmpty(s['cmd']);
      if (seasonId == null || cmd == null) continue;
      final season = _seasonNumber(seasonId, jsonStr(s['name'])) ?? fallbackSeason;
      final numbers = (s['series'] is List ? (s['series'] as List) : const [])
          .map(jsonInt)
          .whereType<int>()
          .toList()
        ..sort();
      final list = episodes.putIfAbsent(season, () => []);
      for (final n in numbers) {
        final id = '$seasonId#$n';
        list.add(ProviderEpisode(
          id: id,
          seriesId: seriesId,
          season: season,
          number: n,
          title: '', // portals send no episode titles; the app labels "Episode n"
          stream: StreamRef(kind: MediaKind.series, id: id, command: cmd),
          plot: _nonEmpty(s['description']),
          stillUrl: _nonEmpty(s['screenshot_uri']),
        ));
      }
    }
    episodes.removeWhere((_, l) => l.isEmpty);
    return ProviderSeriesDetails(series: series, episodes: episodes);
  }

  // ── EPG ──────────────────────────────────────────────────────────────────

  @override
  Future<List<EpgEntry>> shortEpg(ProviderChannel channel, {int limit = 4}) async =>
      parseShortEpg(await _call({'type': 'itv', 'action': 'get_short_epg', 'ch_id': channel.id, 'size': '$limit'}, priority: true));

  static List<EpgEntry> parseShortEpg(Object? raw) {
    final out = <EpgEntry>[];
    for (final e in jsonMapList(raw)) {
      final start = _unix(e['start_timestamp']);
      final end = _unix(e['stop_timestamp']);
      if (start == null || end == null || !end.isAfter(start)) continue;
      out.add(EpgEntry(
        title: (jsonStr(e['name']) ?? '').trim(),
        description: _nonEmpty(e['descr']),
        start: start,
        end: end,
      ));
    }
    out.sort((a, b) => a.start.compareTo(b.start));
    return out;
  }

  // ── Catch-up (TV archive) ────────────────────────────────────────────────

  /// One day of a channel's guide (`get_simple_data_table`, 10 a page; a day
  /// is 2–5 pages, read one after another, at most [_maxGuidePages]).
  @override
  Future<List<EpgEntry>> dayGuide(ProviderChannel channel, DateTime day) async {
    String two(int n) => n.toString().padLeft(2, '0');
    final date = '${day.year}-${two(day.month)}-${two(day.day)}';
    final out = <EpgEntry>[];
    var pages = 1;
    for (var p = 1; p <= pages && p <= _maxGuidePages; p++) {
      final js = await _guidePage(channel.id, date, p);
      final items = jsonMapList(js['data']);
      final parsed = parseDataTable(items, now: DateTime.now());
      if (parsed.isEmpty && p == 1 && !_emptyGuideLogged) {
        _emptyGuideLogged = true;
        Diag.event('PANEL', 'stalker day guide empty: total_items ${js['total_items']}, ${items.length} rows, '
            'reply keys ${js.keys.take(8).toList()}, row fields ${items.firstOrNull?.keys.take(16).toList()}');
      }
      out.addAll(parsed);
      final total = jsonInt(js['total_items']) ?? items.length;
      final per = jsonInt(js['max_page_items']) ?? (items.isEmpty ? 1 : items.length);
      pages = per <= 0 ? 1 : (total / per).ceil();
      if (items.isEmpty) break;
    }
    final seen = <String>{};
    return [
      for (final e in out..sort((a, b) => a.start.compareTo(b.start)))
        if (seen.add('${e.start.millisecondsSinceEpoch}')) e,
    ];
  }

  static const _maxGuidePages = 8;

  /// Which module answers the day guide: Ministra's is `epg` (stream4k:
  /// `itv` answers `false`, device check 4 Dec); `itv` kept as the fallback.
  /// Learned once per session.
  String? _guideType;

  Future<Map<String, dynamic>> _guidePage(String channelId, String date, int page) async {
    for (final type in [?_guideType, if (_guideType == null) ...['epg', 'itv']]) {
      final raw = await _call(
          {'type': type, 'action': 'get_simple_data_table', 'ch_id': channelId, 'date': date, 'p': '$page'},
          priority: true);
      if (raw is Map) {
        if (_guideType == null) {
          _guideType = type;
          Diag.panel('stalker day guide comes from the "$type" module on this portal');
        }
        return jsonMap(raw);
      }
    }
    return const {};
  }

  /// Ministra keeps `tv_archive_duration` in HOURS (72 = 3 days; it showed
  /// as "keeps 72 days", device log 4 Dec). Xtream's is in days.
  static int archiveDays(Object? hours) {
    final h = jsonInt(hours) ?? 0;
    return h <= 0 ? 0 : (h / 24).ceil();
  }

  /// Once per session: what an empty day guide looked like (no titles, ids
  /// or links — counts and field names only).
  static bool _emptyGuideLogged = false;

  static List<EpgEntry> parseDataTable(List<Map<String, dynamic>> items, {required DateTime now}) {
    final out = <EpgEntry>[];
    for (final e in items) {
      final start = _unix(e['start_timestamp']);
      final end = _unix(e['stop_timestamp']);
      if (start == null || end == null || !end.isAfter(start)) continue;
      out.add(EpgEntry(
        title: (jsonStr(e['name']) ?? '').trim(),
        description: _nonEmpty(e['descr']),
        start: start,
        end: end,
        archived: end.isBefore(now) && (jsonBool(e['mark_archive']) ?? false),
        ref: _id(e['id']),
      ));
    }
    return out;
  }

  /// `tv_archive` link for the programme id ("auto /media/<id>.mpg").
  @override
  Future<ResolvedStream> resolveCatchup(ProviderChannel channel, EpgEntry programme) async {
    final id = programme.ref;
    if (id == null) throw const ProviderFailure(ProviderFailureKind.badResponse, 'no programme id');
    final url = await _createLink('tv_archive', 'auto /media/$id.mpg');
    if (url == null) throw const ProviderFailure(ProviderFailureKind.badResponse, 'no archive link');
    return ResolvedStream(url: url, headers: {'User-Agent': _ua});
  }

  // ── Playback ─────────────────────────────────────────────────────────────

  /// Asks the portal for a fresh, short-lived link right before playing.
  @override
  Future<ResolvedStream> resolveStream(StreamRef ref) async {
    switch (ref.kind) {
      case MediaKind.live:
      case MediaKind.sports:
        // The list `cmd` often yields a link with an empty `stream=` (seen
        // live); the classic `localhost/ch/{id}_` form always works.
        await _loadFilesFirst();
        final classic = 'ffmpeg http://localhost/ch/${ref.id}_';
        // Portals whose list cmd never works (empty `stream=`, every channel
        // on one portal, device log 4 Dec): the classic form first.
        final order = _liveClassicFirst ? [classic, ref.command] : [ref.command, classic];
        for (final cmd in order) {
          if (cmd == null) continue;
          final url = await _createLink('itv', cmd);
          if (url != null && !hasEmptyStreamParam(url)) {
            if (cmd == classic && ref.command != null && ref.command != classic && !_liveClassicFirst) {
              _learn(classicLive: true);
              Diag.panel('stalker: live links come from the classic form on this portal → tried first from now on');
            }
            return ResolvedStream(url: url, headers: {'User-Agent': _ua});
          }
        }
        throw const ProviderFailure(ProviderFailureKind.badResponse, 'no live link');
      case MediaKind.movie:
        await _loadFilesFirst();
        if (_filesFirst) {
          final fromFiles = await _linkFromFiles(ref.id);
          if (fromFiles != null) return ResolvedStream(url: fromFiles, headers: {'User-Agent': _ua});
        }
        // The movie's own cmd first (as before); then the standard Ministra
        // form — some portals send no / an unusable cmd in their lists.
        for (final cmd in [ref.command, '/media/${ref.id}.mpg']) {
          if (cmd == null) continue;
          final url = await _createLink('vod', cmd);
          if (url != null && !hasEmptyStreamParam(url)) return ResolvedStream(url: url, headers: {'User-Agent': _ua});
        }
        // "nothing_to_play": newer Ministra keeps the command in the file list.
        if (!_filesFirst) {
          final fromFiles = await _linkFromFiles(ref.id);
          if (fromFiles != null) {
            _learnFilesFirst();
            Diag.panel('stalker: links come from the file list on this portal → tried first from now on');
            return ResolvedStream(url: fromFiles, headers: {'User-Agent': _ua});
          }
        }
        throw const ProviderFailure(ProviderFailureKind.badResponse, 'no movie link');
      case MediaKind.series:
        final hash = ref.id.lastIndexOf('#');
        final episode = hash < 0 ? '' : ref.id.substring(hash + 1);
        final entry = hash < 0 ? ref.id : ref.id.substring(0, hash);
        final ids = _episodeIds[ref.id];
        await _loadFilesFirst();
        if (_filesFirst && ids != null) {
          final fromFiles = await _linkFromFiles(ids.$1, seasonId: ids.$2, episodeId: ids.$3);
          if (fromFiles != null) return ResolvedStream(url: fromFiles, headers: {'User-Agent': _ua});
        }
        // The season's / entry's own cmd first (as before), then the
        // standard Ministra form for this entry.
        for (final cmd in [ref.command, if (RegExp(r'^\d+$').hasMatch(entry)) '/media/$entry.mpg']) {
          if (cmd == null) continue;
          final url = await _createLink('vod', cmd, series: episode);
          if (url != null) return ResolvedStream(url: url, headers: {'User-Agent': _ua});
        }
        if (ids != null && !_filesFirst) {
          final fromFiles = await _linkFromFiles(ids.$1, seasonId: ids.$2, episodeId: ids.$3);
          if (fromFiles != null) {
            _learnFilesFirst();
            return ResolvedStream(url: fromFiles, headers: {'User-Agent': _ua});
          }
        }
        throw const ProviderFailure(ProviderFailureKind.badResponse, 'no episode link');
    }
  }

  Future<Uri?> _createLink(String type, String cmd, {String series = ''}) async {
    final js = jsonMap(await _call(priority: true, {
      'type': type,
      'action': 'create_link',
      'cmd': cmd,
      'series': series,
      'forced_storage': 'undefined',
      'disable_ad': '0',
      'download': '0',
    }));
    final raw = jsonStr(js['cmd']);
    final link = cleanLink(raw);
    if (link == null || hasEmptyStreamParam(link)) {
      // Shape only (never the link): what did the portal send?
      final shape = raw == null || raw.trim().isEmpty
          ? 'no cmd (reply keys ${js.keys.take(6).toList()}${js['error'] != null ? ', error "${Diag.panelText('${js['error']}')}"' : ''})'
          : link == null
              ? 'no http address (starts "${Diag.panelText(raw.trim().split(' ').first)}", ${raw.length} chars)'
              : 'empty stream id (${link.path})';
      Diag.panel('stalker create_link $type${series.isEmpty ? '' : ' (episode $series)'}: unusable reply — $shape');
      return null;
    }
    return _http.effective(link);
  }

  /// "ffmpeg http://…" / "auto http://…" → the URL.
  static Uri? cleanLink(String? cmd) {
    final s = cmd?.trim() ?? '';
    if (s.isEmpty) return null;
    final i = s.indexOf(RegExp(r'(https?|rtmp|rtsp)://'));
    if (i < 0) return null;
    return Uri.tryParse(s.substring(i).split(' ').first);
  }

  static bool hasEmptyStreamParam(Uri u) =>
      u.queryParameters.containsKey('stream') && u.queryParameters['stream']!.isEmpty;

  @override
  void dispose() => _http.close();

  // ── Lenient helpers ──────────────────────────────────────────────────────

  static bool _isAll(String? c) => c == null || c.isEmpty || c == '*';
  static String _catOrAll(String? c) => _isAll(c) ? '*' : c!;

  static String? _id(Object? v) {
    final s = jsonStr(v)?.trim();
    return (s == null || s.isEmpty || s == 'null') ? null : s;
  }

  static String? _nonEmpty(Object? v) {
    final s = jsonStr(v)?.trim();
    return (s == null || s.isEmpty) ? null : s;
  }

  /// Logos / pictures may be relative to the portal ("misc/logos/…"). A bare
  /// file name ("1234.png", most Ministra channel lists) lives in the logo
  /// folder: `/stalker_portal/misc/logos/320/` (it went to
  /// `/stalker_portal/1234.png` before — no channel logos, user report 4 Dec).
  @visibleForTesting
  static String? absUrl(Object? v, Uri? portal, {bool logo = false}) => _absUrl(v, portal, logo: logo);

  static String? _absUrl(Object? v, Uri? portal, {bool logo = false}) {
    final s = _nonEmpty(v);
    if (s == null) return null;
    if (s.startsWith('http://') || s.startsWith('https://')) return s;
    if (s.startsWith('//')) return '${portal?.scheme ?? 'http'}:$s';
    if (portal == null) return null;
    if (s.startsWith('/')) return portal.resolve(s).toString();
    if (logo && !s.contains('/')) return portal.resolve('/stalker_portal/misc/logos/320/$s').toString();
    return portal.resolve('/stalker_portal/$s').toString();
  }

  /// Once per session: what shape the channel logos have (no hosts / names).
  static bool _logoShapeLogged = false;
  static void _logLogoShape(List<Map<String, dynamic>> raw) {
    if (_logoShapeLogged || raw.isEmpty) return;
    _logoShapeLogged = true;
    var full = 0, rooted = 0, rel = 0, bare = 0, none = 0;
    for (final c in raw) {
      final s = _nonEmpty(c['logo']);
      if (s == null) {
        none++;
      } else if (s.startsWith('http')) {
        full++;
      } else if (s.startsWith('/')) {
        rooted++;
      } else if (s.contains('/')) {
        rel++;
      } else {
        bare++;
      }
    }
    Diag.event('PANEL', 'stalker channel logos: $full full urls, $rooted /paths, $rel relative, $bare file names, $none none');
  }

  static int? _tmdb(Object? v) {
    final n = jsonInt(v);
    return (n == null || n <= 0) ? null : n;
  }

  static List<String> _genres(Object? v) => (_nonEmpty(v) ?? '')
      .split(RegExp(r'\s*[/,|]\s*'))
      .map((g) => g.trim())
      .where((g) => g.isNotEmpty)
      .toSet()
      .toList();

  static int? _year(Object? v) {
    final m = RegExp(r'(19|20)\d{2}').firstMatch(jsonStr(v) ?? '');
    return m == null ? null : int.parse(m.group(0)!);
  }

  static int? _yearInName(String name) {
    final m = RegExp(r'\((19|20)\d{2}\)').firstMatch(name);
    return m == null ? null : int.parse(m.group(0)!.substring(1, 5));
  }

  /// "2026-11-14 19:06:00" → unix seconds.
  static int? _dateSec(Object? v) {
    final s = jsonStr(v)?.trim();
    if (s == null || s.isEmpty || s.startsWith('0000')) return null;
    final d = DateTime.tryParse(s.replaceFirst(' ', 'T'));
    return d == null ? null : d.millisecondsSinceEpoch ~/ 1000;
  }

  static DateTime? _unix(Object? v) {
    final n = jsonInt(v);
    return (n == null || n <= 0) ? null : DateTime.fromMillisecondsSinceEpoch(n * 1000, isUtc: true);
  }

  /// "49938:2" or "Season 2" → 2.
  static int? _seasonNumber(String seasonId, String? name) {
    final colon = seasonId.lastIndexOf(':');
    if (colon >= 0) {
      final n = int.tryParse(seasonId.substring(colon + 1));
      if (n != null) return n;
    }
    final m = RegExp(r'(\d+)').firstMatch(name ?? '');
    return m == null ? null : int.parse(m.group(1)!);
  }

  static const _months = {
    'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
    'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
  };

  /// "November 16, 2026, 9:29 am", "2026-11-16 09:29:00", "16.11.2026",
  /// unix seconds. Unlimited / zero dates → null.
  static DateTime? _parseLooseDate(String? raw) {
    final s = raw?.trim() ?? '';
    if (s.isEmpty || s.startsWith('0000') || s.toLowerCase().contains('unlimit')) return null;
    if (RegExp(r'^\d{9,11}$').hasMatch(s)) {
      return DateTime.fromMillisecondsSinceEpoch(int.parse(s) * 1000, isUtc: true);
    }
    final iso = DateTime.tryParse(s.replaceFirst(' ', 'T'));
    if (iso != null) return iso;
    final m = RegExp(r'([A-Za-z]{3})[a-z]*\.?\s+(\d{1,2}),?\s+(\d{4})(?:,?\s+(\d{1,2}):(\d{2})\s*([ap]m)?)?', caseSensitive: false)
        .firstMatch(s);
    if (m != null) {
      final month = _months[m.group(1)!.toLowerCase()];
      if (month == null) return null;
      var hour = int.tryParse(m.group(4) ?? '') ?? 0;
      final ampm = m.group(6)?.toLowerCase();
      if (ampm == 'pm' && hour < 12) hour += 12;
      if (ampm == 'am' && hour == 12) hour = 0;
      return DateTime(int.parse(m.group(3)!), month, int.parse(m.group(2)!), hour, int.tryParse(m.group(5) ?? '') ?? 0);
    }
    final dmy = RegExp(r'^(\d{1,2})[./-](\d{1,2})[./-](\d{4})').firstMatch(s);
    if (dmy != null) {
      return DateTime(int.parse(dmy.group(3)!), int.parse(dmy.group(2)!), int.parse(dmy.group(1)!));
    }
    return null;
  }

  /// Decodes the base64 JSON some portals put in VOD `cmd` (for diagnostics).
  static Map<String, dynamic>? decodeVodCmd(String cmd) {
    try {
      return jsonMap(jsonDecode(utf8.decode(base64.decode(base64.normalize(cmd.trim())))));
    } catch (_) {
      return null;
    }
  }
}
