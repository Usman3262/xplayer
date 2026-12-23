import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ads.dart';
import 'promo_open.dart';

/// Existing poster-rail chrome for home_rail promos. Hidden when there are none.
class HomePromoRail extends ConsumerWidget {
  const HomePromoRail({required this.copy, super.key});
  final AppCopy copy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ads = ref.watch(homeRailAdsProvider);
    if (ads.isEmpty) return const SizedBox.shrink();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AdsService.noteShown(ads);
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: copy.promotions),
        SizedBox(
          height: PosterCard.railHeightFor(),
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: ads.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final ad = ads[i];
              return PosterCard(
                title: ad.title,
                imageUrl: ad.imageUrl,
                seed: i,
                onTap: () => openPromo(context, ref, ad),
              );
            },
          ),
        ),
      ],
    );
  }
}
