import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/media_nav.dart';
import '../../core/providers.dart';

const _screens = {
  '/home',
  '/movies',
  '/series',
  '/live',
  '/sports',
  '/search',
  '/my-list',
  '/library',
  '/new',
  '/kids',
  '/clips',
  '/downloads',
  '/settings',
  '/settings/subscription',
  '/inbox',
  '/my-account',
};

MediaKind? _kind(ContentKind k) => switch (k) {
      ContentKind.movie => MediaKind.movie,
      ContentKind.series => MediaKind.series,
      ContentKind.live => MediaKind.live,
      _ => null,
    };

/// Open a promo using existing screens only. Unknown or unmatched targets do nothing.
Future<void> openPromo(BuildContext context, WidgetRef ref, PromoAd ad) async {
  switch (ad.action) {
    case BannerAction.none:
      return;
    case BannerAction.url:
      final uri = Uri.tryParse(ad.actionValue ?? '');
      if (uri == null || uri.scheme != 'https') return;
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    case BannerAction.screen:
      final path = ad.actionValue ?? '';
      if (_screens.contains(path) && context.mounted) context.push(path);
    case BannerAction.category:
      if (context.mounted) context.push('/search');
    case BannerAction.content:
      final repo = ref.read(catalogRepositoryProvider);
      MediaItem? item;
      final panelId = ad.content?.panelItemId;
      final tmdb = ad.content?.tmdbId;
      final kind = _kind(ad.content?.kind ?? ContentKind.unknown);
      if (panelId != null && panelId.isNotEmpty) {
        item = await repo.getById(panelId, kind: kind);
      }
      if (item == null && tmdb != null && repo is PanelCatalogRepository) {
        item = await repo.findByTmdb(tmdb, kind: kind);
      }
      if (item != null && context.mounted) openMediaBrowse(context, item);
  }
}
