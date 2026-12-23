// Own promos from `get_ads` (9.3). Parsed leniently: bad rows are dropped.

import '../remote/json_read.dart';
import 'home_layout.dart';
import 'json_util.dart';

enum AdPlacement {
  homeBanner('home_banner'),
  homeRail('home_rail'),
  unknown('unknown');

  const AdPlacement(this.wire);
  final String wire;
}

class PromoAd {
  const PromoAd({
    required this.id,
    required this.placement,
    required this.title,
    required this.imageUrl,
    this.imageUrlTv,
    this.cta,
    this.action = BannerAction.none,
    this.actionValue,
    this.content,
    this.priority = 0,
    this.frequencyCap = 0,
  });

  final String id;
  final AdPlacement placement;
  final String title;
  final String imageUrl;
  final String? imageUrlTv;
  final String? cta;
  final BannerAction action;
  final String? actionValue;
  final ContentRef? content;
  final int priority;

  /// Max shows per device per day. 0 = unlimited.
  final int frequencyCap;

  String imageFor({required bool tv}) => tv ? (imageUrlTv ?? imageUrl) : imageUrl;

  static PromoAd? tryParse(Map<String, dynamic> j) {
    final id = jsonStr(j['id']);
    final title = jsonStr(j['title']);
    final image = jsonStr(j['image']);
    if (id == null || title == null || image == null || !image.startsWith('https://')) return null;
    final placement = _placement(j['placement']);
    if (placement == AdPlacement.unknown) return null;
    final action = jsonEnum(j['action'], BannerAction.values, BannerAction.none);
    final value = jsonStr(j['value']);
    if (action == BannerAction.url && (value == null || !value.startsWith('https://'))) return null;
    final cap = jsonInt(j['frequency_cap']) ?? 0;
    final ref = ContentRef(
      kind: parseContentKind(j['kind']),
      panelKey: jsonStr(j['panel']),
      panelItemId: jsonStr(j['panel_id']),
      tmdbId: jsonInt(j['tmdb']),
      title: title,
    );
    return PromoAd(
      id: id,
      placement: placement,
      title: title,
      imageUrl: image,
      imageUrlTv: jsonStr(j['image_tv']),
      cta: jsonStr(j['cta']),
      action: action,
      actionValue: value,
      content: action == BannerAction.content && ref.isUsable ? ref : null,
      priority: jsonInt(j['priority']) ?? 0,
      frequencyCap: cap < 0 ? 0 : (cap > 100 ? 100 : cap),
    );
  }
}

AdPlacement _placement(Object? v) {
  final s = jsonStr(v);
  for (final e in AdPlacement.values) {
    if (e.wire == s) return e;
  }
  return AdPlacement.unknown;
}

List<PromoAd> parseAds(Object? json) {
  final raw = json is List ? json : (json is Map ? json['ads'] : null);
  return [
    for (final row in jsonMapList(raw)) ?PromoAd.tryParse(row),
  ];
}

/// Keep ads whose daily show count is still under the cap. [shownToday] is id → count.
List<PromoAd> adsWithinCap(List<PromoAd> ads, Map<String, int> shownToday) => [
      for (final a in ads)
        if (a.frequencyCap <= 0 || (shownToday[a.id] ?? 0) < a.frequencyCap) a,
    ];

List<PromoAd> adsFor(List<PromoAd> ads, AdPlacement placement) =>
    [for (final a in ads) if (a.placement == placement) a];
