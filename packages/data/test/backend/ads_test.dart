import 'package:data/data.dart';
import 'package:test/test.dart';

void main() {
  test('parses a promo and drops junk', () {
    final ads = parseAds([
      {
        'id': 'a1',
        'placement': 'home_banner',
        'title': 'Weekend offer',
        'image': 'https://cdn.example/a.webp',
        'action': 'url',
        'value': 'https://example.com/offer',
        'frequency_cap': 2,
        'priority': 5,
      },
      {'id': 'bad', 'placement': 'home_banner', 'title': 'No image'},
      {
        'id': 'http',
        'placement': 'home_rail',
        'title': 'Cleartext',
        'image': 'http://cdn.example/a.webp',
      },
      {
        'id': 'slot',
        'placement': 'splash',
        'title': 'Wrong slot',
        'image': 'https://cdn.example/b.webp',
      },
    ]);
    expect(ads, hasLength(1));
    expect(ads.first.title, 'Weekend offer');
    expect(ads.first.action, BannerAction.url);
    expect(ads.first.frequencyCap, 2);
    expect(adsFor(ads, AdPlacement.homeBanner), hasLength(1));
    expect(adsFor(ads, AdPlacement.homeRail), isEmpty);
  });

  test('frequency cap hides an ad after the daily limit', () {
    final ad = PromoAd.tryParse({
      'id': 'a1',
      'placement': 'home_rail',
      'title': 'Rail',
      'image': 'https://cdn.example/r.webp',
      'frequency_cap': 1,
    })!;
    expect(adsWithinCap([ad], {}), hasLength(1));
    expect(adsWithinCap([ad], {'a1': 1}), isEmpty);
    final open = PromoAd.tryParse({
      'id': 'a2',
      'placement': 'home_rail',
      'title': 'Open',
      'image': 'https://cdn.example/o.webp',
      'frequency_cap': 0,
    })!;
    expect(adsWithinCap([open], {'a2': 99}), hasLength(1));
  });
}
