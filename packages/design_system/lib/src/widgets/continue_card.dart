import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'remote_image.dart';

/// Continue Watching card, landscape 16:9 for movies and series alike
/// (client 24 Oct). The episode still / movie scene fills the card. Until one
/// exists the poster is cropped to fill too, keeping its upper part, never
/// boxed inside the wide card (client 2 Nov), and a failed scene image falls
/// back to the poster instead of the empty brand card.
class ContinueCard extends StatelessWidget {
  const ContinueCard({
    super.key,
    required this.title,
    this.imageUrl,
    this.wideImageUrl,
    this.imageIsWide = false,
    this.caption,
    this.progress,
    this.width = 240,
    this.focused = false,
    this.onTap,
    this.scale = 1,
    this.centeredTitle = false,
    this.showTitle = true,
  });

  final String title;

  /// Image from Continue Watching (episode still for series, poster for movies).
  final String? imageUrl;

  /// Landscape artwork (backdrop), preferred when known.
  final String? wideImageUrl;

  /// [imageUrl] is already landscape (an episode still): crop centred.
  final bool imageIsWide;

  /// "S1 E2 · 9 / 31 min", "20 / 109 min".
  final String? caption;
  final double? progress;
  final double width;
  final bool focused;
  final VoidCallback? onTap;
  final double scale;

  /// TV (client 24 Oct): larger title, up to two
  /// lines, with room above and below the line so Arabic marks are not cut.
  final bool centeredTitle;

  /// False for a picture-only thumbnail (Library list: the title is beside it).
  final bool showTitle;

  static double heightFor(double width, {bool centeredTitle = false}) =>
      width * 9 / 16 + (centeredTitle ? 50 : 30);

  @override
  Widget build(BuildContext context) {
    final h = width * 9 / 16;
    final wide = (wideImageUrl ?? '').isNotEmpty;
    final image = RemoteImage(
      url: wide ? wideImageUrl : imageUrl,
      fallbackUrl: wide ? imageUrl : null,
      fit: BoxFit.cover,
      alignment: (wide || imageIsWide) ? Alignment.center : const Alignment(0, -0.4),
      width: width,
      height: h,
    );
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: width,
              height: h,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(10 * scale),
                border: focused ? Border.all(color: Colors.white, width: 2.5) : null,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  image,
                  // Onn Player card (design 2026-12-30): play mark in the
                  // middle, caption over a soft scrim, a thin red progress
                  // line on the bottom edge.
                  Center(
                    child: Container(
                      width: 34 * scale,
                      height: 34 * scale,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.45),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 1.4),
                      ),
                      child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 22 * scale),
                    ),
                  ),
                  if ((caption ?? '').isNotEmpty)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0xCC000000)],
                          ),
                        ),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(10 * scale, 16 * scale, 10 * scale, 9 * scale),
                          child: Text(
                            caption!,
                            textDirection: TextDirection.ltr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11 * scale,
                              fontWeight: FontWeight.w600,
                              shadows: const [Shadow(blurRadius: 4, color: Colors.black)],
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (progress != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: LinearProgressIndicator(
                        value: progress!.clamp(0, 1),
                        minHeight: 3 * scale,
                        backgroundColor: Colors.white24,
                        color: AppColors.primary,
                      ),
                    ),
                ],
              ),
            ),
            if (showTitle) SizedBox(height: 6 * scale),
            if (!showTitle)
              const SizedBox.shrink()
            else if (centeredTitle)
              SizedBox(
                width: width,
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  textHeightBehavior: const TextHeightBehavior(leadingDistribution: TextLeadingDistribution.even),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14 * scale,
                    height: 1.3,
                    color: AppColors.textPrimary,
                  ),
                ),
              )
            else
              SizedBox(
                width: width,
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w500, fontSize: 12 * scale, color: AppColors.textSecondary),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
